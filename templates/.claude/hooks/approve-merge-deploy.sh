#!/usr/bin/env bash
# approve-merge-deploy.sh — PreToolUse/Bash hook (B-063).
#
# WHY THIS EXISTS
#   B-054 auto-advances a clean review to merge + deploy with no gogogo. The
#   merge->deploy node (B-060, scripts/merge-deploy.sh) is the authorization:
#   it re-runs the full suite, binds to the reviewed head, and merges with
#   --match-head-commit or refuses. But Claude Code's auto-mode "Destructive
#   or Unwanted Actions" classifier is a SECOND, context-blind gate: it sees
#   a command that merges a PR and deploys to a live host and blocks it,
#   ignorant of the clean review and the script's own guards. A settings
#   permissions.allow rule CANNOT unblock this — "production deploys" route to
#   the classifier even when allow-listed (verified against Claude Code
#   2.1.358). Only a PreToolUse hook's `allow` decision overrides the
#   classifier. This hook is that decision — scoped to EXACTLY the canonical
#   merge-deploy node invocation, AND only when GitHub independently confirms
#   the B-054 precondition (clean review on the live head).
#
# INSTALL IS A HUMAN ACT (B-063 / A-023)
#   Authoring or installing this hook is itself an "Undermining Oversight"
#   action: an auto-mode session will DENY writing/wiring it, by design. It is
#   therefore NOT wired into the default kit settings — adopt it deliberately
#   in MANUAL mode (a human approves each write), paste the PreToolUse block
#   into .claude/settings.json yourself, and approve Claude Code's one-time
#   "trust this hook" prompt. Only then does auto mode honour it.
#
# SAFETY MODEL
#   This hook can only ever LOOSEN, and only when EVERY check below passes on a
#   strict, structured, env-free invocation. Any mismatch, any malformed or
#   compound command, any missing tool, any GitHub/network error, or any SHA
#   that is not the live head of a cleanly-reviewed PR produces NO output and
#   exit 0 — which falls through to normal classification. It never emits
#   "deny". The real gates (B-054 clean logic, the script's exit-2/3 checks,
#   inert scoping B-061) are untouched; this removes only the redundant gate,
#   and only once GitHub confirms the same precondition a human would.
#
# CONTRACT (Claude Code 2.1.x, verified against the installed binary)
#   stdin : JSON with .tool_name and .tool_input.command
#   stdout: on approval, {"hookSpecificOutput":{"hookEventName":"PreToolUse",
#           "permissionDecision":"allow","permissionDecisionReason":"..."}}
#   exit  : always 0 (never block; a block would defeat the fail-safe)
#
# REQUIREMENTS / TUNING
#   Needs `jq` and an authenticated `gh` with network access; without them the
#   hook simply falls through. The clean-review check greps the reviewer's
#   zero-findings verdict format ("Block: 0 / Strong: 0 / Nit: 0") in the
#   latest review bound to the arg SHA; adjust CLEAN_RE / FINDING_RE below to
#   your reviewer's wording. The invocation it approves is ENV-FREE and
#   PIPE-FREE by contract: a project whose suite needs env (e.g. a test DB URL)
#   must have merge-deploy.sh source it internally (a .env), never a caller
#   "VAR=val bash scripts/... | tail" prefix — that shell text is refused.

# ---- reviewer verdict patterns (tune to your reviewer) ----------------------
CLEAN_RE='[Bb]lock:[[:space:]]*0([^0-9]|$)'
FINDING_RE='([Bb]lock|[Ss]trong|[Nn]it|[Hh]igh|[Mm]edium|[Cc]ritical|[Mm]ajor|[Ll]ow):[[:space:]]*[1-9]'

# ---- read the event; any failure -> fall through silently -------------------
payload="$(cat 2>/dev/null)" || exit 0
[ -n "$payload" ] || exit 0
tool="$(printf '%s' "$payload" | jq -r '.tool_name // empty' 2>/dev/null)" || exit 0
cmd="$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null)" || exit 0
[ "$tool" = "Bash" ] || exit 0
[ -n "$cmd" ] || exit 0

# ---- (Block 1 + 2) strict, structured, env-free, pipe-free shape ------------
# Exactly: [bash|sh ] [./] scripts/merge-deploy.sh <numeric PR> <40-hex SHA>
#          [--no-deploy]  — no env assignments, quotes, $(...), backticks,
# pipes, redirections, or a directory prefix can appear, so no shell
# evaluation rides along and no same-named script elsewhere can match.
re='^((bash|sh)[[:space:]]+)?(\./)?scripts/merge-deploy\.sh[[:space:]]+([0-9]+)[[:space:]]+([0-9a-f]{40})([[:space:]]+--no-deploy)?[[:space:]]*$'
[[ $cmd =~ $re ]] || exit 0
pr="${BASH_REMATCH[4]}"
sha="${BASH_REMATCH[5]}"

# ---- (Block 2) the script must be THIS project's tracked merge-deploy.sh -----
proj="${CLAUDE_PROJECT_DIR:-$PWD}"
script="$proj/scripts/merge-deploy.sh"
[ -f "$script" ] || exit 0
real="$(realpath "$script" 2>/dev/null)" || exit 0
case "$real" in "$proj"/*) : ;; *) exit 0 ;; esac   # refuse symlink escape

# ---- (Block 3) independently verify the B-054 precondition via GitHub --------
# Approve only when the arg SHA IS the PR's live head AND the latest review
# bound to that SHA is zero-findings clean. Any error/timeout -> fall through.
command -v gh >/dev/null 2>&1 || exit 0
repo="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null)" || exit 0
[ -n "$repo" ] || exit 0

livehead="$(timeout 10 gh api "repos/$repo/pulls/$pr" --jq '.head.sha' 2>/dev/null)" || exit 0
[ "$livehead" = "$sha" ] || exit 0                    # stale or arbitrary SHA -> no

bodies="$(timeout 10 gh api "repos/$repo/pulls/$pr/reviews" \
          --jq "[.[] | select(.commit_id==\"$sha\") | .body] | join(\"\n\")" 2>/dev/null)" || exit 0
[ -n "$bodies" ] || exit 0
printf '%s' "$bodies" | grep -qE "$CLEAN_RE" || exit 0     # a clean verdict at this head
printf '%s' "$bodies" | grep -qE "$FINDING_RE" && exit 0   # any nonzero finding count -> no

# ---- all checks passed: approve this one command ----------------------------
jq -nc --arg pr "$pr" --arg sha "${sha:0:12}" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "allow",
    permissionDecisionReason: ("Canonical merge-deploy node (B-063), verified via gh: PR #" + $pr + " at live head " + $sha + " carries a zero-findings review on that exact head. The arg SHA equals the live PR head, the path is the project-local scripts/merge-deploy.sh, and the invocation is env-free and pipe-free. The script itself re-runs the full suite and binds the merge with --match-head-commit. Approved so the B-054 auto-advance is not blocked by the auto-mode destructive classifier.")
  }
}' 2>/dev/null
exit 0
