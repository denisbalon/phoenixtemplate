#!/usr/bin/env bash
# approve-merge-deploy.sh — PreToolUse/Bash hook (B-063).
#
# WHAT THIS IS
#   A mechanical authoring gate that lets the B-054 clean-review auto-advance
#   run scripts/merge-deploy.sh without auto-mode's "Destructive or Unwanted
#   Actions" classifier blocking it — but ONLY after confirming a set of
#   mechanical, independently-verifiable facts. It does NOT parse review prose.
#   It approves only when ALL of these hold, else emits nothing (fall through):
#     (1) SHAPE — the command is the exact sanctioned node shape: single-line,
#         env-free, pipe-free, no directory prefix, horizontal separators only
#         ([bash|sh ] [./] scripts/merge-deploy.sh <numeric PR> <40-hex SHA>
#         --require-clean-review [--no-deploy]). The mandatory
#         --require-clean-review flag is the auto-advance execution-mode marker
#         the merge node needs to enforce its boundary status re-check (PR #36
#         :231); the hook only ever approves the auto path, so it is required.
#         No shell evaluation can ride along.
#     (2) EXECUTION DIR — the event's documented cwd IS the project root, so the
#         relative script path resolves to the project (not some other checkout).
#     (3) TRUSTED BYTES — scripts/merge-deploy.sh is git-tracked, on-disk ==
#         HEAD (no uncommitted edits), not a symlink, the PR targets the one
#         operator-trusted base PHX_TRUSTED_BASE (default main — a stacked PR
#         onto a writable feature branch is refused, PR #36 :110), AND the
#         script is byte-identical to that trusted base resolved SERVER-SIDE
#         (GitHub contents API, not a local origin/<base> ref that could be
#         stale/rewritten, PR #36 :95) — so a feature branch that changes the
#         merge script's safeguards cannot auto-approve running it (Block A).
#     (4) AUTHORING ENV — PHX_MERGE_DEPLOY_AUTHORING=1, set at CLI launch in
#         authoring sessions only (never a reviewer's; not settable by an agent
#         Bash `export`). Scopes the opt-in to an authorized authoring env (B-062).
#     (5) LIVE HEAD — the arg SHA is the PR's current head (not stale/arbitrary).
#     (6) CLEAN-REVIEW DECISION — the head SHA carries the trusted clean-review
#         commit STATUS the reviewer sets on a zero-findings review-post!
#         (context phoenix/clean-review = success; B-045/D-049), read from the
#         LIST-statuses endpoint whose entries carry `creator` (the combined
#         /status endpoint omits it — PR #36 :122); the FIRST (latest) entry for
#         the context AND THIS PR (target_url) must be success, so a later flip
#         to failure supersedes a stale success (PR #36 :29) and a newer verdict
#         on another PR sharing this head SHA cannot hide this PR's record
#         (PR #36 :140). That status must be ISSUED BY
#         the independent reviewer identity PHX_REVIEWER_LOGIN, NOT the PR author
#         (PR #36 :101 — a status the authoring credential could set itself is
#         not proof of independent review); its target_url must bind it to THIS
#         PR; and its description must name the reviewed base commit
#         (`base=<sha>`) equal to the PR's live base, so retargeting the PR
#         (changing its range) invalidates the status (PR #36 :29/:130). A
#         first-class, SHA-bound GitHub artifact, NOT re-parsed review prose; a
#         new push has no status until re-reviewed, so a stale verdict cannot
#         approve.
#   Any mismatch, or any missing tool / git / gh / network error, yields NO
#   output and exit 0 -> normal classification. It never emits "deny".
#
#   The clean-review determination itself stays the authoring AGENT's judgment +
#   the script's full-suite gate (B-060/D-048); this hook verifies the reviewer's
#   trusted STATUS artifact, it does not re-derive the verdict.
#
# INSTALL IS A HUMAN ACT (B-063 / A-023)
#   Wiring a self-approving hook is itself an "Undermining Oversight" action an
#   auto-mode session DENIES by design. It is NOT wired into the default kit
#   settings — adopt it in MANUAL mode, paste the PreToolUse block yourself,
#   approve Claude Code's one-time "trust this hook" prompt, and export
#   PHX_MERGE_DEPLOY_AUTHORING=1 only in authoring sessions.
#
# CONTRACT (Claude Code 2.1.x, verified against the installed binary)
#   stdin : JSON with .tool_name, .tool_input.command, .cwd
#   stdout: on approval, {"hookSpecificOutput":{"hookEventName":"PreToolUse",
#           "permissionDecision":"allow","permissionDecisionReason":"..."}}
#   exit  : always 0 (never block; a block would defeat the fail-safe)
#   needs : jq, git, and an authenticated gh (network). SET PHX_REVIEWER_LOGIN
#           to the reviewer identity's login (≠ the author); unset => fall
#           through. PHX_TRUSTED_BASE is the one base the PR must target (default
#           main). TUNE the status context via PHX_CLEAN_REVIEW_CONTEXT if your
#           reviewer uses a different one.

STATUS_CONTEXT="${PHX_CLEAN_REVIEW_CONTEXT:-phoenix/clean-review}"
REVIEWER_LOGIN="${PHX_REVIEWER_LOGIN:-}"   # the independent reviewer identity (≠ PR author)
TRUSTED_BASE="${PHX_TRUSTED_BASE:-main}"   # the one base branch whose merge-deploy.sh bytes are trusted

# ---- read the event; any failure -> fall through silently -------------------
payload="$(cat 2>/dev/null)" || exit 0
[ -n "$payload" ] || exit 0
tool="$(printf '%s' "$payload" | jq -r '.tool_name // empty' 2>/dev/null)" || exit 0
cmd="$(printf '%s' "$payload"  | jq -r '.tool_input.command // empty' 2>/dev/null)" || exit 0
evcwd="$(printf '%s' "$payload" | jq -r '.cwd // empty' 2>/dev/null)" || exit 0
[ "$tool" = "Bash" ] || exit 0
[ -n "$cmd" ] || exit 0

# ---- (1) reject multiline; strict single-line shape -------------------------
case $cmd in *$'\n'*) exit 0 ;; esac
[ "${PHX_MERGE_DEPLOY_AUTHORING:-}" = "1" ] || exit 0   # (4) authoring env
re='^((bash|sh)[[:blank:]]+)?(\./)?scripts/merge-deploy\.sh[[:blank:]]+([0-9]+)[[:blank:]]+([0-9a-f]{40})[[:blank:]]+--require-clean-review([[:blank:]]+--no-deploy)?[[:blank:]]*$'
[[ $cmd =~ $re ]] || exit 0
pr="${BASH_REMATCH[4]}"
sha="${BASH_REMATCH[5]}"

# ---- (2) execution dir (documented event cwd) must be the project root -------
exec_dir="${evcwd:-$PWD}"
proj="${CLAUDE_PROJECT_DIR:-$exec_dir}"
[ "$(realpath "$exec_dir" 2>/dev/null)" = "$(realpath "$proj" 2>/dev/null)" ] || exit 0
script="$exec_dir/scripts/merge-deploy.sh"
[ -f "$script" ] || exit 0
[ -L "$script" ] && exit 0
git -C "$proj" ls-files --error-unmatch scripts/merge-deploy.sh >/dev/null 2>&1 || exit 0
git -C "$proj" diff --quiet HEAD -- scripts/merge-deploy.sh 2>/dev/null || exit 0   # on-disk == HEAD

# ---- gh context -------------------------------------------------------------
command -v gh  >/dev/null 2>&1 || exit 0
command -v git >/dev/null 2>&1 || exit 0
repo="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null)" || exit 0
[ -n "$repo" ] || exit 0
prjson="$(timeout 10 gh api "repos/$repo/pulls/$pr" --jq '{head:.head.sha, base:.base.ref, base_sha:.base.sha, author:.user.login}' 2>/dev/null)" || exit 0
livehead="$(printf '%s' "$prjson" | jq -r '.head // empty'     2>/dev/null)"
base="$(printf '%s'     "$prjson" | jq -r '.base // empty'     2>/dev/null)"
base_sha="$(printf '%s' "$prjson" | jq -r '.base_sha // empty' 2>/dev/null)"
author="$(printf '%s'   "$prjson" | jq -r '.author // empty'   2>/dev/null)"

# ---- (5) arg SHA is the live head -------------------------------------------
[ -n "$livehead" ] && [ "$livehead" = "$sha" ] || exit 0

# ---- (3) bytes bound to the OPERATOR-TRUSTED base branch, resolved SERVER-SIDE
# The PR's own .base.ref is NOT trusted as the provenance source: a stacked PR
# can target a writable feature branch that already altered merge-deploy.sh, so
# blob equality would approve the modified script (PR #36 :110). Require the PR
# to target the single operator-trusted base (PHX_TRUSTED_BASE, default main),
# and resolve the trusted bytes from THAT ref via GitHub (authoritative, not a
# local origin/<base> ref — PR #36 :95). Git blob shas are content hashes, so an
# equal sha means byte-identical bytes.
[ -n "$base" ] && [ "$base" = "$TRUSTED_BASE" ] || exit 0
base_blob="$(timeout 10 gh api "repos/$repo/contents/scripts/merge-deploy.sh?ref=$TRUSTED_BASE" --jq '.sha // empty' 2>/dev/null)" || exit 0
head_blob="$(git -C "$proj" rev-parse "HEAD:scripts/merge-deploy.sh" 2>/dev/null)" || exit 0
[ -n "$base_blob" ] && [ "$base_blob" = "$head_blob" ] || exit 0

# ---- (6) trusted clean-review STATUS: issuer + PR + reviewed-range + success --
# Read from the LIST-statuses endpoint (repos/.../commits/<sha>/statuses), whose
# entries use the full `status` schema that INCLUDES `creator` — the combined
# `/status` endpoint's `simple-commit-status` entries OMIT it (PR #36 :122). The
# list is reverse-chronological, so the FIRST entry for the context is the latest
# verdict: a later reviewer flip to `failure` supersedes a stale `success`
# (PR #36 :29). The status must be ISSUED BY the independent reviewer identity
# and NOT the PR author (PR #36 :101); its target_url must bind it to THIS PR;
# and its description must name the reviewed base commit (`base=<sha>`) matching
# the PR's live base, so retargeting the PR (changing its diff/range) invalidates
# the status (PR #36 :130).
[ -n "$REVIEWER_LOGIN" ] || exit 0
# Select the newest status for THIS context AND THIS PR (target_url), so a newer
# verdict on another PR that happens to share this head SHA cannot hide this PR's
# valid record — scope by PR first, then take the latest (PR #36 :140).
stinfo="$(timeout 10 gh api "repos/$repo/commits/$sha/statuses" \
         --jq "[ .[] | select(.context==\"$STATUS_CONTEXT\" and ((.target_url // \"\") | test(\"/pull/$pr([/?#]|\$)\"))) ][0] | [ (.state // \"\"), (.creator.login // \"\"), (.target_url // \"\"), (.description // \"\") ] | @tsv" 2>/dev/null)" || exit 0
IFS=$'\t' read -r st_state st_creator st_target st_desc <<EOF
$stinfo
EOF
[ "$st_state" = "success" ] || exit 0                                   # latest verdict for THIS PR is clean
[ -n "$st_creator" ] && [ "$st_creator" = "$REVIEWER_LOGIN" ] || exit 0 # issued by the reviewer identity
[ -n "$author" ] && [ "$st_creator" != "$author" ] || exit 0           # never the PR author
case "$st_target" in
  *"/pull/$pr"|*"/pull/$pr/"|*"/pull/$pr/"*) ;;                         # bound to THIS PR (belt & suspenders)
  *) exit 0 ;;
esac
[ -n "$base_sha" ] || exit 0
case "$st_desc" in                                                      # reviewed range == live PR base
  *"base=$base_sha"*) ;;
  *) exit 0 ;;
esac

# ---- all facts hold: approve this one command -------------------------------
jq -nc --arg pr "$pr" --arg sha "${sha:0:12}" --arg ctx "$STATUS_CONTEXT" --arg rv "$st_creator" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "allow",
    permissionDecisionReason: ("Sanctioned merge-deploy node (B-063): strict env-free command; project-root execution; scripts/merge-deploy.sh tracked, unmodified, and byte-identical to the operator-trusted base branch (server-resolved); authorized authoring environment; arg SHA " + $sha + " is the live head of PR #" + $pr + "; and the head carries the trusted clean-review status " + $ctx + "=success (latest verdict), issued by the independent reviewer " + $rv + " (≠ PR author), bound to this PR, and naming the reviewed base commit (D-049/D-050). The script re-runs the full suite and binds the merge. Approved so the B-054 auto-advance is not blocked by the auto-mode destructive classifier.")
  }
}' 2>/dev/null
exit 0
