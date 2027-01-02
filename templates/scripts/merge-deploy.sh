#!/usr/bin/env bash
# merge-deploy.sh — the executable merge -> deploy node (B-060).
#
# The full suite is the MANDATORY FIRST STEP of merging. This script is the
# single sanctioned path from a green-reviewed PR to a deployed `main`: it runs
# the full suite against the PR's CLEAN-REVIEWED head and, ONLY if that is
# green, merges (bound to that exact head) and deploys — synchronously, inline,
# right here. A red suite halts the script before any merge and prints the
# failing output for the caller to propose fixes against (B-049); nothing is
# merged.
#
# It merges ONLY the head the CALLER has already verified clean-reviewed
# (B-054: zero findings at every severity, per-commit coverage, the latest
# overall review bound to the tip). That verified SHA is a REQUIRED argument —
# the script does not re-derive the clean-review predicate (that is the review
# skill's job, and reviewer-shaped). It resolves the PR's live head and REFUSES
# to run the suite or merge if the live head differs from the verified SHA: a
# push that landed after the review cleared, or an invocation on a head that was
# never reviewed, would otherwise let an UNREVIEWED head be tested and merged
# (`--match-head-commit` only rejects a push that lands LATER, during the final
# window — it does not establish that the starting head was reviewed at all).
#
# This is a LOCAL EXECUTABLE gate, not a server-side required status check: a
# human merging through the GitHub UI bypasses it. That residual bypass is the
# accepted trade-off for keeping merge -> deploy SYNCHRONOUS (D-043) — GitHub's
# only server-side "run the suite at merge" mechanism is the merge queue, which
# makes merges ASYNCHRONOUS and breaks this inline `merge -> git pull -> deploy`
# flow. The companion guard is the `protect-main` ruleset (require-PR, block
# direct push — B-055). (An earlier `merge-queue.yml`, kit v1.62.0 / A-018, took
# the server-side route; it was withdrawn for exactly this incompatibility.)
#
# DEPLOY IS THE NODE'S OPTIONAL TAIL (D-044). The full suite gates the MERGE,
# not the deploy, so the two are separable: pass --no-deploy to merge + sync
# `main` and STOP before `scripts/deploy.sh` -- for a docs change, or to hold /
# batch the deploy and run `scripts/deploy.sh` yourself later. The mandatory
# part -- suite -> head-binding -> merge -> pull -- is IDENTICAL either way;
# only the final deploy is skipped. It is an EXPLICIT flag, never diff-
# detection: "this is docs" and "I want to wait" are caller intent, not
# readable off the diff, and guessing would skip a wanted deploy (or run an
# unwanted one). The B-054 clean-review auto-advance stays deploy-on -- there
# is no human in that path to hold it; --no-deploy is for a hand-run merge you
# mean to hold.
#
# INERT (DOCS/SPEC-ONLY) DIFFS SCOPE THE SUITE AND SKIP DEPLOY (B-061). The full
# suite exists to catch regressions in CODE. If the branch's NET DIFF (base...head)
# touches only INERT paths -- prose that changes neither a test outcome nor the
# deployed artifact (docs, spec, CHANGELOG, README) -- the code suite is pointless
# and there is nothing to deploy. Step 1b classifies the net diff against the
# INERT_PATHS set (below): if EVERY changed file is inert it runs the lighter
# doc_suite() instead of full_suite() and force-skips deploy. This is diff-
# DETERMINED (unlike --no-deploy's intent), so auto-detection is sound -- AND it
# is FAIL-CLOSED: any file outside INERT_PATHS, an empty/unavailable diff, or any
# error -> the FULL suite + deploy. The suite is scoped, never skipped to nothing
# (doc_suite still runs); the gate is not weakened. NOTE: "docs are inert" is NOT
# universal -- for a DOCS-SITE repo docs are the deployed product, so NARROW
# INERT_PATHS to truly-inert files (LICENSE, internal notes) there.
#
# Usage: scripts/merge-deploy.sh <PR#> <reviewed-head-sha> [--require-clean-review] [--no-deploy]
#   <reviewed-head-sha> is the SHA the caller established as clean-reviewed
#   (the review skill passes the headRefOid its B-054 clean verdict was bound
#   to). The script merges that SHA and no other.
#   --require-clean-review  AUTO-ADVANCE mode: also re-verify the reviewer's
#                clean-review status (issuer + this PR + reviewed base) at the
#                merge boundary; requires PHX_REVIEWER_LOGIN. The B-054
#                auto-advance passes it; a human-gated merge omits it (the human
#                reviewed the findings) and keeps the base + main-only + suite
#                checks without the status gate (PR #36 :231).
#   --no-deploy  merge + sync main, but SKIP scripts/deploy.sh (hold the deploy).
# Exit codes: 0 merged (deployed unless --no-deploy or an inert diff) · 2 suite
#             red (full or doc suite; not merged) · 3 live head is not the
#             reviewed SHA (stale/unreviewed, or moved during the suite) --
#             re-review, nothing merged · 64 bad usage (unknown argument)
set -euo pipefail

PR="${1:?usage: scripts/merge-deploy.sh <PR#> <reviewed-head-sha> [--no-deploy]}"
REVIEWED="${2:?usage: scripts/merge-deploy.sh <PR#> <reviewed-head-sha> [--no-deploy] (SHA the caller verified clean-reviewed)}"
shift 2
# Optional flags. --no-deploy holds the deploy: merge + sync main, then stop
# before scripts/deploy.sh (docs work, or a deploy you mean to run later). The
# suite + merge are unaffected -- deploy is the node's separable tail (D-044).
DEPLOY=1
# --require-clean-review is the AUTO-ADVANCE execution-mode flag (PR #36 :231):
# only then does the node require + re-verify the reviewer's clean-review status
# at the mutation boundary. A human-gated merge omits it and keeps the base +
# main-only + suite checks but NOT the status gate, so a human who reviewed the
# findings can still merge. Mode is this flag, NOT whether PHX_REVIEWER_LOGIN
# happens to be exported in the shell.
REQUIRE_CLEAN_REVIEW=0
for arg in "$@"; do
  case "$arg" in
    --no-deploy) DEPLOY=0 ;;
    --require-clean-review) REQUIRE_CLEAN_REVIEW=1 ;;
    *) echo "x unknown argument: $arg" >&2
       echo "  usage: scripts/merge-deploy.sh <PR#> <reviewed-head-sha> [--require-clean-review] [--no-deploy]" >&2
       exit 64 ;;
  esac
done
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null)"
[[ -n "$REPO" ]] || { echo "x cannot resolve the GitHub repo" >&2; exit 3; }

# --- the full suite -------------------------------------------------------
# The single pre-merge net — edit this to your stack. For a code project it is
# the whole test suite + the diff-wide linters; for a docs-only repo it is all
# linters + the smoke test. It runs against a clean checkout of the reviewed
# head (below), NEVER the dispatcher's working tree.
#
# IMPORTANT: this runs inside `if ! ( ... )` (step 2), a condition context where
# Bash SUPPRESSES `errexit` (set -e) — so a bare command sequence would return
# only the LAST command's status, letting an early pytest/ruff failure be masked
# by a passing mypy (PR #36 :225). EVERY check must propagate its own failure
# with `|| return 1`, so the function returns non-zero if ANY check fails.
full_suite() {
  uv sync --frozen >/dev/null 2>&1 || return 1
  TEST_DATABASE_URL="${TEST_DATABASE_URL:-}" uv run pytest -q || return 1
  uv run ruff check . || return 1
  uv run mypy src || return 1
}

# --- the doc/spec suite (inert diffs) -------------------------------------
# Runs INSTEAD of full_suite() when the net diff is INERT (docs/spec only, per
# INERT_PATHS — B-061). Put here whatever validates your PROSE: a link checker, a
# docs build (`mkdocs build --strict`), a markdown linter. It MUST NOT run the
# code test suite — skipping that is the whole point. Default: a no-op note; add
# your prose checks. Never leave it silently passing if you have checks worth
# running. Runs in the same clean worktree checkout of the reviewed head. Like
# full_suite() it runs in an errexit-suppressed context, so each prose check you
# add MUST propagate its own failure with `|| return 1`.
doc_suite() {
  echo "   (inert diff — code suite skipped; add prose checks to doc_suite() if any)"
}

# Paths whose changes affect NEITHER a test outcome NOR the deployed artifact.
# A net diff (base...head) touching ONLY these runs doc_suite() and skips deploy
# (B-061). Edit for your project. Matching (see classify_diff): a SLASHED pattern
# ('docs/*') matches the full path and '*' crosses '/', so 'docs/*' covers nested
# files; a BARE-BASENAME pattern ('*.md', 'LICENSE') matches ONLY a ROOT-LEVEL
# file — so '*.md' is root Markdown (README.md, CHANGELOG.md), NOT a deployable
# src/terms.md. FAIL-CLOSED: anything NOT listed forces the full suite + deploy.
# For a DOCS-SITE repo docs ARE the product — narrow this to LICENSE / internal
# notes only. To mark a nested docs tree inert, add its prefix (e.g. 'handbook/*').
INERT_PATHS=( 'docs/*' '*.md' '*.rst' 'LICENSE' )

# Classify the net diff (base...head). Returns 0 (inert) ONLY if EVERY changed
# file matches INERT_PATHS; returns 1 (non-inert) otherwise AND on any error or
# empty diff — FAIL-CLOSED toward the full suite + deploy (B-061).
classify_diff() {
  local head="${1:?}" base files f pat matched
  base="$(gh pr view "$PR" --json baseRefName -q .baseRefName 2>/dev/null)" || return 1
  [[ -n "$base" ]] || return 1
  git fetch -q origin "$base" 2>/dev/null || return 1
  files="$(git diff --name-only "origin/$base...$head" 2>/dev/null)" || return 1
  [[ -n "$files" ]] || return 1
  while IFS= read -r f; do
    [[ -n "$f" ]] || continue
    matched=0
    for pat in "${INERT_PATHS[@]}"; do
      # A SLASHED pattern (e.g. docs/*) matches the full path. A BARE-BASENAME
      # pattern (e.g. *.md, LICENSE) matches ONLY a ROOT-LEVEL file — a path with
      # no '/' — because Bash case-globs let '*' cross '/', so an unanchored
      # '*.md' would otherwise match a deployable src/terms.md and wrongly skip
      # the code suite + deploy (fail-closed violation; addresses PR #33 Block).
      # shellcheck disable=SC2254
      if [[ "$pat" == */* ]]; then
        case "$f" in $pat) matched=1; break ;; esac
      elif [[ "$f" != */* ]]; then
        case "$f" in $pat) matched=1; break ;; esac
      fi
    done
    if [[ $matched -eq 0 ]]; then
      echo "   non-inert file: $f" >&2
      return 1
    fi
  done <<< "$files"
  return 0
}

# 1. Bind to the CALLER-VERIFIED clean-reviewed SHA. Resolve the PR's live head
#    (B-053/B-056 — never a transcript SHA or a stale local branch) and REFUSE
#    if it is not the verified SHA: that means a push landed after the review
#    cleared, or this PR was never reviewed at $REVIEWED. Do this BEFORE the
#    suite — an unreviewed head must not even be tested-then-merged here.
HEAD="$(gh pr view "$PR" --json headRefOid -q .headRefOid)"
if [[ "$HEAD" != "$REVIEWED" ]]; then
  echo "x PR #$PR live head $HEAD != reviewed $REVIEWED." >&2
  echo "  The reviewed head is stale or this PR was not reviewed at that SHA." >&2
  echo "  Re-review the live head; NOT merging." >&2
  exit 3
fi
echo "-> PR #$PR clean-reviewed head: $REVIEWED"

# Capture the authorization context as it stands BEFORE the (minutes-long) suite,
# so step 3 can prove it did not drift before the irreversible merge (PR #36 :157).
# This node syncs + deploys `main`, so it supports only main-based PRs: refuse a
# non-main base rather than merge into one branch and deploy another (PR #36 :110,
# ADOPTION A-024 — PHX_TRUSTED_BASE must stay main until the node deploys the base).
read -r BASE_REF_0 BASE_SHA_0 <<<"$(gh api "repos/$REPO/pulls/$PR" --jq '"\(.base.ref) \(.base.sha)"' 2>/dev/null)"
[[ -n "$BASE_REF_0" && -n "$BASE_SHA_0" ]] || { echo "x cannot resolve PR #$PR base" >&2; exit 3; }
if [[ "$BASE_REF_0" != "main" ]]; then
  echo "x PR #$PR targets '$BASE_REF_0', not 'main'; this node deploys main only — NOT merging." >&2
  exit 3
fi

# 1b. Classify the net diff (B-061). An INERT diff — docs/spec/prose only, per
#     INERT_PATHS — means the code suite is pointless and there is nothing to
#     deploy: run doc_suite() instead of full_suite() and force-skip deploy. Any
#     non-inert file, or any error, falls through to the full suite + deploy
#     (fail-closed). --no-deploy (DEPLOY already 0) is never re-raised here.
SUITE=full_suite
if classify_diff "$REVIEWED"; then
  SUITE=doc_suite
  DEPLOY=0
  echo "-> net diff is INERT (docs/spec only) — code suite skipped, deploy skipped (B-061)"
else
  echo "-> net diff touches code/product — full suite + deploy"
fi

# 2. Run the selected suite against the reviewed head in a throwaway worktree, so
#    the right code is tested and the dispatcher's own branch is untouched.
git fetch -q origin
WT="$(mktemp -d)"
git worktree add -q --detach "$WT" "$REVIEWED"
echo "-> running $SUITE against $REVIEWED"
if ! ( cd "$WT" && "$SUITE" ); then
  git worktree remove --force "$WT"
  echo "x $SUITE RED on $REVIEWED — NOT merging. Fix, push, re-review, re-run." >&2
  exit 2
fi
git worktree remove --force "$WT"
echo "ok $SUITE green on $REVIEWED"

# 3. Mutation-boundary revalidation, IMMEDIATELY before the merge (PR #36 :157/:238/:261):
#    a push, a retarget, or a clean-status revocation during the (minutes-long)
#    suite leaves the head or base changed with the verdict stale, and
#    --match-head-commit pins only the head — so the node re-verifies head + base
#    here (fail-fast after the suite), then re-confirms them in a final snapshot
#    and (auto path) reads the clean-review verdict LAST, as the final request
#    before the merge. The base re-check is reviewer-agnostic and always runs;
#    the clean-review status gate runs ONLY with --require-clean-review
#    (auto-advance mode), so a human-gated merge keeps the base + suite checks
#    but not the status gate.
read -r HEAD_NOW BASE_REF_1 BASE_SHA_1 <<<"$(gh api "repos/$REPO/pulls/$PR" --jq '"\(.head.sha) \(.base.ref) \(.base.sha)"' 2>/dev/null)"
if [[ "$HEAD_NOW" != "$REVIEWED" ]]; then
  echo "x head moved $REVIEWED -> $HEAD_NOW during the suite — halt, re-review." >&2
  exit 3
fi
if [[ "$BASE_REF_1" != "$BASE_REF_0" || "$BASE_SHA_1" != "$BASE_SHA_0" ]]; then
  echo "x PR #$PR base changed ($BASE_REF_0@${BASE_SHA_0:0:12} -> $BASE_REF_1@${BASE_SHA_1:0:12}) — halt." >&2
  exit 3
fi
# Final authorization snapshot, collapsing the window to the gh pr merge call.
# Re-confirm head + base FIRST, then (auto path) read the clean-review verdict
# LAST, so the verdict is the final network request before the merge — the
# verdict window (a revocation) is the more security-relevant one to minimize.
#
# ACCEPTED IRREDUCIBLE RESIDUAL (D-050): GitHub's merge API pins only the head
# (--match-head-commit); there is NO base-pin or verdict-pin. So a window remains
# between the last read and the merge — the script enforces NO time bound on it —
# in which the base can advance (another PR merging into main) or the reviewer
# can revoke the verdict (possible even in a single-operator workflow). A
# server-side close (a required `phoenix/clean-review` check + require-up-to-date)
# does not bind here because the merger is a repo ADMIN who bypasses branch
# protection (same single-identity limit as the shared-root caveat). Ordering the
# reads only moves the window between base and verdict; it cannot remove it.
# --match-head-commit still closes the head side atomically. This repo ACCEPTS the
# residual (D-050). A server-side rule (a required `phoenix/clean-review` check +
# require-up-to-date, under a merge identity subject to the rules) only REDUCES it
# — GitHub verifies the context state on the commit, NOT the target_url/description
# PR+base binding the node reads (display metadata), so it is a mitigation, not a
# full close. No native-GitHub rule verifies PR + reviewed-base + verdict together
# (see ADOPTION A-024).
read -r HEAD_2 BASE_REF_2 BASE_SHA_2 <<<"$(gh api "repos/$REPO/pulls/$PR" --jq '"\(.head.sha) \(.base.ref) \(.base.sha)"' 2>/dev/null)"
if [[ "$HEAD_2" != "$REVIEWED" || "$BASE_REF_2" != "$BASE_REF_1" || "$BASE_SHA_2" != "$BASE_SHA_1" ]]; then
  echo "x PR #$PR head/base changed at the merge boundary — halt, re-review." >&2
  exit 3
fi
if [[ "$REQUIRE_CLEAN_REVIEW" -eq 1 ]]; then
  [[ -n "${PHX_REVIEWER_LOGIN:-}" ]] || { echo "x --require-clean-review needs PHX_REVIEWER_LOGIN set — halt." >&2; exit 3; }
  CTX="${PHX_CLEAN_REVIEW_CONTEXT:-phoenix/clean-review}"
  ST="$(gh api "repos/$REPO/commits/$REVIEWED/statuses" \
        --jq "[ .[] | select(.context==\"$CTX\" and ((.target_url // \"\") | test(\"/pull/$PR([/?#]|\$)\"))) ][0] | \"\(.state // \"\")\t\(.creator.login // \"\")\t\(.description // \"\")\"" 2>/dev/null)"
  IFS=$'\t' read -r ST_STATE ST_CREATOR ST_DESC <<EOF
$ST
EOF
  if [[ "$ST_STATE" != "success" || "$ST_CREATOR" != "$PHX_REVIEWER_LOGIN" || "$ST_DESC" != *"base=$BASE_SHA_2"* ]]; then
    echo "x PR #$PR clean-review status not valid at merge boundary (state=$ST_STATE by=$ST_CREATOR) — halt, re-review." >&2
    exit 3
  fi
fi

# 4. Merge, BOUND to the verified SHA — GitHub also rejects the merge if the
#    head moves in the final window, closing the head-side TOCTOU (B-054 / v1.59.2).
echo "-> merging #$PR at $REVIEWED"
gh pr merge --rebase --delete-branch --match-head-commit "$REVIEWED" "$PR"

# 5. Sync main, then deploy -- synchronous, inline. Deploy is the node's
#    OPTIONAL tail: held by --no-deploy (D-044, operator intent) OR auto-skipped
#    for an inert diff (B-061, nothing deployable changed). The merge above
#    already happened; only this final step is conditional (the reason it was
#    skipped was printed earlier).
git checkout -q main
git pull --ff-only -q origin main
if [[ "$DEPLOY" -eq 1 ]]; then
  echo "-> deploying"
  "$ROOT/scripts/deploy.sh"
  echo "ok merged + deployed #$PR"
else
  echo "ok merged #$PR -- deploy HELD; run scripts/deploy.sh when ready"
fi
