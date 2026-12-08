#!/usr/bin/env bash
# Claude Code PreToolUse hook shim.
# Delegates to vrg-hook-guard if available; when vergil-tooling is not
# installed it falls back to refusing every Bash command.
#
# The fallback fails closed, like vrg-hook-guard. It does not try to parse
# shell: a first-word check misses a compound command, an assignment or
# wrapper prefix, a subshell and a nested shell, so it would let raw git/gh
# through while looking as if it checked. Instead every Bash command is
# denied, with no allowance, until vergil-tooling is installed from a
# terminal outside the agent session. Input it cannot check (empty stdin,
# invalid JSON, or no tool_input.command string), or a missing jq, is
# refused with Claude Code's blocking exit code 2 and a stderr message.
# A well-formed payload for a tool other than Bash passes through.
set -euo pipefail

if command -v vrg-hook-guard &>/dev/null; then
  exec vrg-hook-guard
fi

fail_closed() {
  printf 'guard.sh: blocked: %s. The hook guard cannot check this call for raw git/gh, so it fails closed and refuses it.\n' "$1" >&2
  exit 2
}

command -v jq &>/dev/null || fail_closed "neither vrg-hook-guard nor jq is installed"

input=$(cat)
[ -n "${input//[[:space:]]/}" ] || fail_closed "the hook input on stdin is empty"

# A well-formed payload for a tool other than Bash passes through; a Bash
# payload with a command string is denied, whatever the command is.
filter='if type != "object" then error("the hook input is not a JSON object")
  elif (.tool_name | type) == "string" and .tool_name != "Bash" then "pass"
  elif (.tool_input | type) != "object" then error("the hook input has no tool_input object")
  elif (.tool_input.command | type) != "string" then error("the hook input has no tool_input.command string")
  else "deny" end'
verdict=$(printf '%s' "$input" | jq -r "$filter" 2>/dev/null) \
  || fail_closed "the hook input is not valid JSON or has no tool_input.command string"

if [ "$verdict" = "deny" ]; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "vrg-hook-guard is not installed, so this hook cannot check the command for raw git/gh and refuses every Bash command. Install vergil-tooling from a terminal outside this session, then retry."
    }
  }'
fi

exit 0
