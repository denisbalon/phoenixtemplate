#!/usr/bin/env bash
# approve-merge-deploy.sh — PreToolUse/Bash hook (B-063).
#
# WHAT THIS IS
#   A MECHANICAL authoring-environment gate. It lets the B-054 clean-review
#   auto-advance run scripts/merge-deploy.sh without auto-mode's "Destructive
#   or Unwanted Actions" classifier blocking it — but ONLY after confirming a
#   set of mechanical facts. It does NOT re-derive the clean-review verdict:
#   by the same boundary as B-060 ("the script does not re-derive the clean-
#   review predicate — that is the review skill's job") and D-048, clean-review
#   determination stays the authoring AGENT's judgment, and scripts/merge-
#   deploy.sh re-runs the full suite and binds the head. This hook verifies
#   only what an executable gate can verify soundly:
#     (1) the command is the exact sanctioned node shape — strict, env-free,
#         pipe-free, single-line, no directory prefix (no shell evaluation can
#         ride along, no same-named script elsewhere can match);
#     (2) the execution dir is the project root, and the script is the
#         project's git-TRACKED, UNMODIFIED, non-symlink scripts/merge-deploy.sh
#         (the bytes Bash runs are the committed revision);
#     (3) the session is an operator-AUTHORIZED AUTHORING environment
#         (PHX_MERGE_DEPLOY_AUTHORING=1, set at CLI launch — never in a
#         reviewer's environment, and NOT settable by an agent's Bash `export`);
#     (4) the arg SHA is the PR's LIVE head (not stale or arbitrary).
#   All four hold -> approve. Anything else, or any tool/gh/git error -> NO
#   output, exit 0 -> normal classification. It never emits "deny".
#
# INSTALL IS A HUMAN ACT (B-063 / A-023)
#   Wiring a self-approving hook is itself an "Undermining Oversight" action an
#   auto-mode session DENIES by design. It is NOT wired into the default kit
#   settings — adopt it deliberately in MANUAL mode, paste the PreToolUse block
#   yourself, approve Claude Code's one-time "trust this hook" prompt, and set
#   PHX_MERGE_DEPLOY_AUTHORING=1 only in authoring sessions.
#
# CONTRACT (Claude Code 2.1.x, verified against the installed binary)
#   stdin : JSON with .tool_name and .tool_input.command
#   stdout: on approval, {"hookSpecificOutput":{"hookEventName":"PreToolUse",
#           "permissionDecision":"allow","permissionDecisionReason":"..."}}
#   exit  : always 0 (never block; a block would defeat the fail-safe)
#   needs : jq, and an authenticated gh (network) for the live-head check;
#           without them the hook simply falls through.

# ---- read the event; any failure -> fall through silently -------------------
payload="$(cat 2>/dev/null)" || exit 0
[ -n "$payload" ] || exit 0
tool="$(printf '%s' "$payload" | jq -r '.tool_name // empty' 2>/dev/null)" || exit 0
cmd="$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null)" || exit 0
[ "$tool" = "Bash" ] || exit 0
[ -n "$cmd" ] || exit 0

# ---- (Block 1) reject multiline; a newline is a command boundary to Bash -----
case $cmd in *$'\n'*) exit 0 ;; esac

# ---- (Block 4) operator-authorized authoring environment only ---------------
# Set at CLI launch in authoring sessions; absent in reviewer sessions. An
# agent cannot set it for the hook (the hook inherits the launch env, not a
# Bash-tool `export`). Do NOT inject it via committed settings `env`.
[ "${PHX_MERGE_DEPLOY_AUTHORING:-}" = "1" ] || exit 0

# ---- (Block 1) strict shape; HORIZONTAL separators only ([[:blank:]]) --------
# Exactly: [bash|sh ] [./] scripts/merge-deploy.sh <numeric PR> <40-hex SHA>
#          [--no-deploy]  — no env assignments, quotes, $(...), backticks,
# pipes, redirections, newlines, or a directory prefix.
re='^((bash|sh)[[:blank:]]+)?(\./)?scripts/merge-deploy\.sh[[:blank:]]+([0-9]+)[[:blank:]]+([0-9a-f]{40})([[:blank:]]+--no-deploy)?[[:blank:]]*$'
[[ $cmd =~ $re ]] || exit 0
pr="${BASH_REMATCH[4]}"
sha="${BASH_REMATCH[5]}"

# ---- (Block 2) bind the bytes Bash will run to the committed revision --------
proj="${CLAUDE_PROJECT_DIR:-}"
[ -n "$proj" ] || exit 0
# the relative `scripts/merge-deploy.sh` resolves against the execution dir, so
# require it to BE the project root.
[ "$(realpath "$PWD" 2>/dev/null)" = "$(realpath "$proj" 2>/dev/null)" ] || exit 0
script="$proj/scripts/merge-deploy.sh"
[ -f "$script" ] || exit 0
[ -L "$script" ] && exit 0                                    # no symlink
git -C "$proj" ls-files --error-unmatch scripts/merge-deploy.sh >/dev/null 2>&1 || exit 0   # tracked
git -C "$proj" diff --quiet HEAD -- scripts/merge-deploy.sh 2>/dev/null || exit 0            # unmodified vs HEAD

# ---- (Block 3, scoped) the arg SHA must be the PR's LIVE head ----------------
# Mechanical freshness check only — NOT a clean-review re-derivation (that is
# the agent's job, B-060/D-048). Any gh/network error -> fall through.
command -v gh >/dev/null 2>&1 || exit 0
repo="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null)" || exit 0
[ -n "$repo" ] || exit 0
livehead="$(timeout 10 gh api "repos/$repo/pulls/$pr" --jq '.head.sha' 2>/dev/null)" || exit 0
[ "$livehead" = "$sha" ] || exit 0

# ---- all mechanical facts hold: approve this one command --------------------
jq -nc --arg pr "$pr" --arg sha "${sha:0:12}" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "allow",
    permissionDecisionReason: ("Sanctioned merge-deploy node (B-063), mechanical checks passed: strict env-free command; project-local tracked and unmodified scripts/merge-deploy.sh run from the project root; authorized authoring environment; arg SHA " + $sha + " equals the live head of PR #" + $pr + ". Clean-review determination stays the authoring agent plus the script full-suite gate (B-060/D-048). Approved so the B-054 auto-advance is not blocked by the auto-mode destructive classifier.")
  }
}' 2>/dev/null
exit 0
