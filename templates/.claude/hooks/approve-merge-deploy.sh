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
#   classifier. This hook is that decision, scoped to EXACTLY the canonical
#   merge-deploy node invocation and nothing else.
#
# INSTALL IS A HUMAN ACT (B-063)
#   Authoring or installing this hook is itself an "Undermining Oversight"
#   action: an auto-mode session will DENY writing it, by design. Adopt it in
#   MANUAL mode so a human approves the install, and approve Claude Code's
#   one-time "trust this hook" prompt. Only then does auto mode honour it.
#
# SAFETY MODEL
#   This hook can only ever LOOSEN, and only on a strict, anchored match of
#   the node's own command shape. Every other command — and any malformed,
#   compound, or surprising invocation — produces NO output and exit 0, which
#   falls through to normal classification. Any internal error likewise emits
#   nothing (fail-safe: the classifier still guards). It never emits "deny".
#   The real gates (B-054 clean logic, the script's exit-2/3 self-checks,
#   inert scoping B-061) are untouched; this removes only the redundant one.
#
# CONTRACT (Claude Code 2.1.x, verified against the installed binary)
#   stdin : JSON with .tool_name and .tool_input.command
#   stdout: on match, {"hookSpecificOutput":{"hookEventName":"PreToolUse",
#           "permissionDecision":"allow","permissionDecisionReason":"..."}}
#   exit  : always 0 (never block; a block would defeat the fail-safe)

# Read the event. Any failure -> fall through silently.
payload="$(cat 2>/dev/null)" || exit 0
[ -n "$payload" ] || exit 0

tool="$(printf '%s' "$payload" | jq -r '.tool_name // empty' 2>/dev/null)" || exit 0
cmd="$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null)" || exit 0

# Only Bash commands are in scope.
[ "$tool" = "Bash" ] || exit 0
[ -n "$cmd" ] || exit 0

# Canonical merge-deploy node grammar, anchored start-to-end so NOTHING can
# ride along (no &&, ;, ||, a second pipe, backticks, or $(...)):
#
#   [VAR=val ...] [bash|sh |./] (path/)?scripts/merge-deploy.sh \
#       <numeric PR> <40-hex SHA> [--no-deploy] [2>&1] [| (tail|head) -N]
#
env_asgn='[A-Za-z_][A-Za-z0-9_]*=("[^"]*"|'\''[^'\'']*'\''|[^[:space:]]*)[[:space:]]+'
re="^(${env_asgn})*((bash|sh)[[:space:]]+|\./)?([A-Za-z0-9._/-]+/)?scripts/merge-deploy\.sh[[:space:]]+[0-9]+[[:space:]]+[0-9a-f]{40}([[:space:]]+--no-deploy)?([[:space:]]+2>&1)?([[:space:]]*\|[[:space:]]*(tail|head)[[:space:]]+-[0-9]+)?[[:space:]]*$"

if [[ $cmd =~ $re ]]; then
  jq -nc '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "allow",
      permissionDecisionReason: "Canonical merge-deploy node (B-063): scripts/merge-deploy.sh with a numeric PR and a 40-hex reviewed SHA, anchored with no chained commands. The script re-verifies the full suite, the reviewed head, and --match-head-commit, or refuses. Approved so the B-054 clean-review auto-advance is not blocked by the auto-mode destructive classifier."
    }
  }' 2>/dev/null
  exit 0
fi

# Not the node — say nothing, let normal classification apply.
exit 0
