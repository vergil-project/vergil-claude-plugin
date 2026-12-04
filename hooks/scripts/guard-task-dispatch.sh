#!/usr/bin/env bash
# guard-task-dispatch.sh — PreToolUse hook for the Agent tool.
# Keeps every task run on the vergil:task-runner agent and its pinned
# model (vergil-project/vergil-claude-plugin#1431, epic
# vergil-project/.github#1823). A dispatch is a task run when its whole
# description matches one of epic-implement's four task-run forms. The
# hook denies:
#   - a task run whose subagent_type is not exactly vergil:task-runner
#     (absent included), so it never falls back to an inheriting agent;
#   - a vergil:task-runner dispatch with a non-empty model, which would
#     outrank the agent definition's pin;
#   - a vergil:implementer dispatch whose model is anything but absent
#     or "sonnet" (vergil-project/vergil-claude-plugin#1467). A first
#     try passes no model and the one escalation retry passes
#     model: "sonnet"; any other per-invocation model would outrank the
#     Haiku pin. A non-string model is refused too;
#   - a description whose first word is Task or Batch, followed by a
#     space, that matches none of the forms (a malformed task run);
#   - a description that matches none of the forms, sent to
#     vergil:task-runner, whatever else it contains. vergil:task-runner
#     exists only for task runs, so any other description is refused.
#     Such a run would escape the guard and the agent row labels
#     (vergil-project/vergil-claude-plugin#1468, #1473);
#   - a description that matches none of the forms but carries a full
#     issue reference (<owner>/<repo>#<N>), sent to general-purpose or
#     with no subagent_type. Such an agent could run a task on the
#     session's model, so the description is refused. Any other agent
#     type (Explore, paad:*, vergil:implementer, vergil:merge-reviewer,
#     and so on) passes, as does a description with only a bare #<N>
#     (vergil-project/vergil-claude-plugin#1472). The runner rule above
#     does not depend on an issue reference.
# A description that only names a task among other words (a writer or
# reviewer dispatch, say) is not a task run.
#
# Once every refusal above has passed, the hook appends the task repo's
# own steering to the prompt of every task run and every writer
# (vergil:implementer) dispatch (epic vergil-project/.github#1985, spec
# 6.3). The repo is the task form's full reference, a batch form's first
# full reference, or the repo a writer's description names; a writer
# description other than "Write <owner>/<repo>#<N>[ ...]" is denied. The
# block is printed by `vrg-repo-steering --task-repo <owner>/<repo>
# --project-dir "$CLAUDE_PROJECT_DIR"` (vergil-tooling), run in the
# foreground under its own 20-second deadline, inside the 30-second
# timeout hooks.json sets. The output is updatedInput: tool_input with only
# prompt changed. It sets no permissionDecision, so the dispatch keeps the
# permission handling it would have had; empty steering means no output.
# The hook denies the dispatch when CLAUDE_PROJECT_DIR is unset or empty or
# the command exits non-zero (127: the command is missing); a prompt that
# is not a string fails closed. Any other dispatch is untouched.
#
# Gated on managed-repo detection (#87): no-op in repos that lack
# vergil.toml. Input that cannot be parsed, or that has no
# tool_input.description string, fails closed (exit 2, #776).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/lib/managed-repo-check.sh"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/lib/hook-input.sh"

RUNNER="vergil:task-runner"
WRITER="vergil:implementer"
WRITER_RETRY_MODEL="sonnet"

hook_input_read gated
hook_input_scope_dir
cwd="$HOOK_SCOPE_DIR"
if ! is_managed_repo "$cwd"; then
  exit 0
fi

description=$(printf '%s' "$HOOK_INPUT" | jq -r \
  'if (.tool_input | type) != "object" then error("no tool_input object")
   elif (.tool_input.description | type) != "string" then error("no description")
   else .tool_input.description end' 2>/dev/null) ||
  hook_input_fail_closed "the hook input has no tool_input.description string"

# subagent_type as it is when a string, empty when absent or null, and
# its JSON text otherwise (which never equals the runner's name).
subagent_type=$(printf '%s' "$HOOK_INPUT" | jq -r \
  '.tool_input.subagent_type | if . == null then "" elif type == "string" then . else tojson end') ||
  hook_input_fail_closed "could not read tool_input.subagent_type from the hook input"

# model as it is when a string, empty when absent, null or "", and its
# JSON text otherwise (so a non-string never equals a model name).
model=$(printf '%s' "$HOOK_INPUT" | jq -r \
  '.tool_input.model | if . == null or . == "" then "" elif type == "string" then . else tojson end') ||
  hook_input_fail_closed "could not read tool_input.model from the hook input"

deny() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}

# An issue reference in full, <owner>/<repo>#<N> (POSIX ERE). Every task
# run names its repo through one, and a full issue reference anywhere in a
# description is one.
REPO_REF='[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+#[0-9]+'
REPO_NAME='[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+'
# The four task-run forms of epic-implement's task-description table,
# matched against the whole description (POSIX ERE). A batch names its
# repo once, on its first member's full reference; the rest are bare. The
# first group of each form is the task's full reference, which names its
# repo for the steering step.
FORM_TASK='^Task [^ ]+ ('"$REPO_REF"')$'
FORM_TASK_NO_ID='^Task ('"$REPO_REF"')$'
FORM_BATCH='^Batch [^ #][^ #]* ('"$REPO_REF"')( #[0-9]+)*$'
FORM_BATCH_NO_ID='^Batch ('"$REPO_REF"')( #[0-9]+)*$'
# A writer's description: "Write <owner>/<repo>#<N>", then anything after a
# space. The first group is the repo.
FORM_WRITER='^Write ('"$REPO_NAME"')#[0-9]+( .*)?$'
FORM_WRITER_LIST='Write <owner>/<repo>#<N>'
TASK_LIKE='^(Task|Batch)[ ]'
# The task-run forms as the deny messages list them.
FORM_LIST='Task <id> <owner>/<repo>#<N>, Task <owner>/<repo>#<N>, Batch <id>/<id>… <owner>/<repo>#<N1> #<N2>…, Batch <owner>/<repo>#<N1> #<N2>…'
GENERAL="general-purpose"

# The subagent_type as the deny messages name it.
shown_subagent_type() {
  if [ -z "$subagent_type" ]; then
    printf '%s' "an unset subagent_type"
  else
    printf '%s' "$subagent_type"
  fi
}

# A task run's repo, from the first form that matches ("" when none does).
task_repo=""
for form in "$FORM_TASK" "$FORM_TASK_NO_ID" "$FORM_BATCH" "$FORM_BATCH_NO_ID"; do
  if [[ "$description" =~ $form ]]; then
    task_repo="${BASH_REMATCH[1]%#*}"
    break
  fi
done
is_task_run=false
if [ -n "$task_repo" ]; then
  is_task_run=true
fi

if [ "$is_task_run" = true ] && [ "$subagent_type" != "$RUNNER" ]; then
  shown=$(shown_subagent_type)
  deny "task run '$description' must be dispatched as $RUNNER, not $shown"
fi

if [ "$is_task_run" = false ] && [[ "$description" =~ $TASK_LIKE ]]; then
  deny "description '$description' starts like a task run but matches none of the task-run forms; use one of: $FORM_LIST"
fi

# Any off-form description sent to the runner is refused, whatever it
# names: the runner exists only for task runs.
if [ "$is_task_run" = false ] && [ "$subagent_type" = "$RUNNER" ]; then
  deny "$RUNNER's description '$description' matches none of the task-run forms; a $RUNNER dispatch's description must be one of: $FORM_LIST"
fi

# A full issue reference in an off-form description is refused for an
# agent that could run a task (general-purpose, or unset).
if [ "$is_task_run" = false ] && { [ -z "$subagent_type" ] || [ "$subagent_type" = "$GENERAL" ]; } &&
  [[ "$description" =~ $REPO_REF ]]; then
  shown=$(shown_subagent_type)
  deny "description '$description' carries a full issue reference (<owner>/<repo>#<N>) and is dispatched as $shown, which could run a task on the session's model; a task run must be one of the task-run forms dispatched as $RUNNER: $FORM_LIST; a helper must not name an issue by its full reference"
fi

if [ "$subagent_type" = "$RUNNER" ] && [ -n "$model" ]; then
  deny "$RUNNER must not be dispatched with a model; its pin is in the agent definition"
fi

if [ "$subagent_type" = "$WRITER" ] && [ -n "$model" ] && [ "$model" != "$WRITER_RETRY_MODEL" ]; then
  deny "$WRITER may be dispatched only with no model (a first try) or model \"$WRITER_RETRY_MODEL\" (the one retry), not model $model"
fi

# --- The steering step: every refusal has passed ---

steering_repo=""
if [ "$is_task_run" = true ]; then
  steering_repo="$task_repo"
elif [ "$subagent_type" = "$WRITER" ]; then
  if [[ "$description" =~ $FORM_WRITER ]]; then
    steering_repo="${BASH_REMATCH[1]}"
  else
    deny "$WRITER's description '$description' must be '$FORM_WRITER_LIST' (optionally followed by a space and more words), so the hook can name the repo whose steering it appends"
  fi
fi
if [ -z "$steering_repo" ]; then
  exit 0
fi

# A repo whose owner or name is . or .. is no repo: the command rejects it
# too, but it never reaches a path from here.
steering_owner="${steering_repo%%/*}"
steering_name="${steering_repo#*/}"
if [ "$steering_owner" = "." ] || [ "$steering_owner" = ".." ] ||
  [ "$steering_name" = "." ] || [ "$steering_name" = ".." ]; then
  deny "cannot deliver the steering for $steering_repo: the owner and the repo must each be a plain name, not . or .."
fi

# The prompt is rewritten, so it must be a string.
printf '%s' "$HOOK_INPUT" | jq -e '.tool_input.prompt | type == "string"' >/dev/null 2>&1 ||
  hook_input_fail_closed "tool_input.prompt is not a string, so the steering cannot be appended to it"

if [ -z "${CLAUDE_PROJECT_DIR:-}" ]; then
  deny "cannot deliver the steering for $steering_repo: CLAUDE_PROJECT_DIR is not set, so the projects root cannot be found"
fi

# Run in the foreground: the command bounds itself (20 seconds), under the
# registration's 30-second timeout. Any non-zero exit denies.
errfile=$(mktemp)
trap 'rm -f "$errfile"' EXIT
rc=0
steering=$(vrg-repo-steering --task-repo "$steering_repo" --project-dir "$CLAUDE_PROJECT_DIR" 2>"$errfile") || rc=$?
first_error=""
IFS= read -r first_error <"$errfile" || true
if [ "$rc" -ne 0 ]; then
  if [ "$rc" -eq 127 ]; then
    reason="vrg-repo-steering is not installed or not on PATH (exit 127)${first_error:+: $first_error}"
  elif [ -n "$first_error" ]; then
    reason="$first_error"
  else
    reason="vrg-repo-steering exited $rc with no message"
  fi
  deny "cannot deliver the steering for $steering_repo: $reason"
fi

# Empty steering (the session's own repo, say): the dispatch passes as it is.
if [ -z "$steering" ]; then
  exit 0
fi

printf '%s' "$HOOK_INPUT" | jq --arg block "$steering" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    updatedInput: (.tool_input + {prompt: (.tool_input.prompt + "\n\n" + $block)})
  }
}'
exit 0
