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
#         [--no-deploy]). No shell evaluation can ride along.
#     (2) EXECUTION DIR — the event's documented cwd IS the project root, so the
#         relative script path resolves to the project (not some other checkout).
#     (3) TRUSTED BYTES — scripts/merge-deploy.sh is git-tracked, on-disk ==
#         HEAD (no uncommitted edits), not a symlink, AND byte-identical to the
#         PR's BASE branch version resolved SERVER-SIDE (GitHub contents API,
#         not a local origin/<base> ref that could be stale/rewritten, PR #36
#         :95) — so a feature branch that changes the merge script's safeguards
#         cannot auto-approve running it (Block A, PR #36).
#     (4) AUTHORING ENV — PHX_MERGE_DEPLOY_AUTHORING=1, set at CLI launch in
#         authoring sessions only (never a reviewer's; not settable by an agent
#         Bash `export`). Scopes the opt-in to an authorized authoring env (B-062).
#     (5) LIVE HEAD — the arg SHA is the PR's current head (not stale/arbitrary).
#     (6) CLEAN-REVIEW DECISION — the head SHA carries the trusted clean-review
#         commit STATUS the reviewer sets on a zero-findings review-post!
#         (context phoenix/clean-review = success; B-045/D-049) AND that status
#         is ISSUED BY the independent reviewer identity PHX_REVIEWER_LOGIN,
#         NOT the PR author (PR #36 :101 — a status the authoring credential
#         could set itself is not proof of independent review), AND its
#         target_url binds it to THIS PR so a clean status on a SHA shared with
#         another PR cannot approve here (PR #36 :29). The combined-status
#         endpoint returns the latest status per context, so a later reviewer
#         flip to failure supersedes a stale success. A first-class, SHA-bound
#         GitHub artifact, NOT re-parsed review prose; a new push has no status
#         until re-reviewed, so a stale clean verdict cannot approve.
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
#           through. TUNE the status context via PHX_CLEAN_REVIEW_CONTEXT if your
#           reviewer uses a different one.

STATUS_CONTEXT="${PHX_CLEAN_REVIEW_CONTEXT:-phoenix/clean-review}"
REVIEWER_LOGIN="${PHX_REVIEWER_LOGIN:-}"   # the independent reviewer identity (≠ PR author)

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
re='^((bash|sh)[[:blank:]]+)?(\./)?scripts/merge-deploy\.sh[[:blank:]]+([0-9]+)[[:blank:]]+([0-9a-f]{40})([[:blank:]]+--no-deploy)?[[:blank:]]*$'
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
prjson="$(timeout 10 gh api "repos/$repo/pulls/$pr" --jq '{head:.head.sha, base:.base.ref, author:.user.login}' 2>/dev/null)" || exit 0
livehead="$(printf '%s' "$prjson" | jq -r '.head // empty'   2>/dev/null)"
base="$(printf '%s'     "$prjson" | jq -r '.base // empty'   2>/dev/null)"
author="$(printf '%s'   "$prjson" | jq -r '.author // empty' 2>/dev/null)"

# ---- (5) arg SHA is the live head -------------------------------------------
[ -n "$livehead" ] && [ "$livehead" = "$sha" ] || exit 0

# ---- (3) bytes bound to the PR BASE branch revision, resolved SERVER-SIDE ----
# The base blob sha comes from GitHub (authoritative), not a local origin/<base>
# ref that a feature checkout could hold stale or rewrite (PR #36 :95). Git blob
# shas are content hashes, so an equal sha means byte-identical bytes.
[ -n "$base" ] || exit 0
base_blob="$(timeout 10 gh api "repos/$repo/contents/scripts/merge-deploy.sh?ref=$base" --jq '.sha // empty' 2>/dev/null)" || exit 0
head_blob="$(git -C "$proj" rev-parse "HEAD:scripts/merge-deploy.sh" 2>/dev/null)" || exit 0
[ -n "$base_blob" ] && [ "$base_blob" = "$head_blob" ] || exit 0

# ---- (6) trusted clean-review STATUS: issuer + PR binding + success ----------
# The combined-status endpoint returns the LATEST status per context, so a later
# reviewer flip to failure supersedes a stale success (PR #36 :29). The status
# must be ISSUED BY the independent reviewer identity and NOT the PR author
# (PR #36 :101), and its target_url must bind it to THIS PR so a clean status on
# a SHA shared with another PR cannot approve here (PR #36 :29).
[ -n "$REVIEWER_LOGIN" ] || exit 0
stinfo="$(timeout 10 gh api "repos/$repo/commits/$sha/status" \
         --jq "((.statuses // [])[] | select(.context==\"$STATUS_CONTEXT\") | [.state, (.creator.login // \"\"), (.target_url // \"\")] | @tsv)" 2>/dev/null)" || exit 0
IFS=$'\t' read -r st_state st_creator st_target <<EOF
$stinfo
EOF
[ "$st_state" = "success" ] || exit 0                                   # clean verdict
[ -n "$st_creator" ] && [ "$st_creator" = "$REVIEWER_LOGIN" ] || exit 0 # issued by the reviewer identity
[ -n "$author" ] && [ "$st_creator" != "$author" ] || exit 0           # never the PR author
case "$st_target" in
  *"/pull/$pr"|*"/pull/$pr/"|*"/pull/$pr/"*) ;;                         # bound to THIS PR
  *) exit 0 ;;
esac

# ---- all facts hold: approve this one command -------------------------------
jq -nc --arg pr "$pr" --arg sha "${sha:0:12}" --arg ctx "$STATUS_CONTEXT" --arg rv "$st_creator" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "allow",
    permissionDecisionReason: ("Sanctioned merge-deploy node (B-063): strict env-free command; project-root execution; scripts/merge-deploy.sh tracked, unmodified, and byte-identical to the PR base branch (server-resolved); authorized authoring environment; arg SHA " + $sha + " is the live head of PR #" + $pr + "; and the head carries the trusted clean-review status " + $ctx + "=success, issued by the independent reviewer " + $rv + " (≠ PR author) and bound to this PR (D-049/D-050). The script re-runs the full suite and binds the merge. Approved so the B-054 auto-advance is not blocked by the auto-mode destructive classifier.")
  }
}' 2>/dev/null
exit 0
