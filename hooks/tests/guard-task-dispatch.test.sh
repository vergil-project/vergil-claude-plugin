#!/usr/bin/env bash
# guard-task-dispatch.test.sh — tests for the PreToolUse hook that keeps
# every task run on the vergil:task-runner agent and its pinned model
# (vergil-project/vergil-claude-plugin#1431).
#
# Each case feeds the hook a realistic Agent-tool PreToolUse payload,
# with its cwd in a scratch managed repo (or an unmanaged directory),
# and asserts the verdict: deny (a permissionDecision "deny" JSON
# response, exit 0) or allow (exit 0, no output). Malformed input is
# covered by hook-input.test.sh. A stub vrg-repo-steering first on PATH
# stands in for the tooling command the steering step runs. bash
# 3.2-compatible.
#
# Usage: bash hooks/tests/guard-task-dispatch.test.sh
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK="$SCRIPT_DIR/../scripts/guard-task-dispatch.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

MANAGED="$TMP/managed"
mkdir -p "$MANAGED"
git -C "$MANAGED" init --quiet
printf '[project]\n' >"$MANAGED/vergil.toml"

UNMANAGED="$TMP/unmanaged"
mkdir -p "$UNMANAGED"

# The stub vrg-repo-steering: records its arguments to $STUB_LOG, then
# prints $STUB_OUT on stdout and $STUB_ERR on stderr and exits $STUB_RC.
# Unless a case sets them, it prints nothing and exits 0.
STUBDIR="$TMP/stub"
mkdir -p "$STUBDIR"
cat >"$STUBDIR/vrg-repo-steering" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$STUB_LOG"
printf '%s' "${STUB_OUT:-}"
[ -z "${STUB_ERR:-}" ] || printf '%s\n' "$STUB_ERR" >&2
exit "${STUB_RC:-0}"
STUB
chmod +x "$STUBDIR/vrg-repo-steering"
export PATH="$STUBDIR:$PATH"
export STUB_LOG="$TMP/stub.log"
export CLAUDE_PROJECT_DIR="$TMP/session"
mkdir -p "$CLAUDE_PROJECT_DIR"
: >"$STUB_LOG"

RUNNER=vergil:task-runner

pass=0
fail=0

# agent_payload <cwd> <description> [<subagent_type>] [<model>]
# A realistic Claude Code Agent payload. An empty <subagent_type> or
# <model> leaves the field out; the literal EMPTY gives it the value "".
agent_payload() {
	jq -cn --arg cwd "$1" --arg d "$2" --arg t "${3:-}" --arg m "${4:-}" '{
		session_id: "s", transcript_path: "/dev/null", cwd: $cwd,
		permission_mode: "default", hook_event_name: "PreToolUse",
		tool_name: "Agent",
		tool_input: ({description: $d, prompt: "Run the skill."}
			+ (if $t == "" then {} elif $t == "EMPTY" then {subagent_type: ""} else {subagent_type: $t} end)
			+ (if $m == "" then {} elif $m == "EMPTY" then {model: ""} else {model: $m} end))}'
}

# run <cwd> <description> [<subagent_type>] [<model>] — sets OUT, ERR, RC.
run() {
	: >"$STUB_LOG"
	OUT=$( (cd "$1" && agent_payload "$@" | bash "$HOOK" 2>"$TMP/stderr"))
	RC=$?
	ERR=$(cat "$TMP/stderr")
}

# run_raw <cwd> <description> <subagent_type> <model-json> — as run, but
# the model is spliced in as raw JSON (null, 5, true, an object…).
run_raw() {
	OUT=$( (cd "$1" && jq -cn --arg cwd "$1" --arg d "$2" --arg t "$3" --argjson m "$4" '{
		session_id: "s", transcript_path: "/dev/null", cwd: $cwd,
		permission_mode: "default", hook_event_name: "PreToolUse",
		tool_name: "Agent",
		tool_input: {description: $d, prompt: "Run the skill.", subagent_type: $t, model: $m}}' |
		bash "$HOOK" 2>"$TMP/stderr"))
	RC=$?
	ERR=$(cat "$TMP/stderr")
}

verdict() {
	if [ "$RC" -ne 0 ] || [ -n "$ERR" ]; then
		echo error
	elif [ -z "$OUT" ]; then
		echo allow
	elif printf '%s' "$OUT" | jq -e '.hookSpecificOutput.updatedInput | type == "object"' >/dev/null 2>&1; then
		echo rewrite
	elif printf '%s' "$OUT" | jq -e '.hookSpecificOutput.hookEventName == "PreToolUse"
		and .hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1; then
		echo deny
	else
		echo error
	fi
}

# expect <name> <allow|deny> [<reason substring>]
expect() {
	local name="$1" want="$2" needle="${3:-}" got reason="" with=""
	got=$(verdict)
	if [ "$got" = deny ]; then
		reason=$(printf '%s' "$OUT" | jq -r '.hookSpecificOutput.permissionDecisionReason')
	fi
	if [ "$got" = "$want" ] &&
		{ [ -z "$needle" ] || printf '%s' "$reason" | grep -qF -- "$needle"; }; then
		echo "PASS $name"
		pass=$((pass + 1))
	else
		if [ -n "$needle" ]; then
			with=" with '$needle'"
		fi
		echo "FAIL $name — expected $want$with, got $got (rc=$RC)"
		printf '%s\n' "$OUT" "$ERR" | head -5 | sed 's/^/       /'
		fail=$((fail + 1))
	fi
}

FORMS=(
	"Task 6b vergil-project/vergil-tooling#4931"
	"Batch 6b/6c/9 vergil-project/vergil-tooling#4917 #4918 #4926"
	"Task vergil-project/vergil-tooling#5012"
	"Batch vergil-project/vergil-tooling#5012 #5013"
	"Batch 6b vergil-project/vergil-tooling#4917"
)

test_each_form_refused_as_general_purpose() {
	local d
	for d in "${FORMS[@]}"; do
		run "$MANAGED" "$d" general-purpose
		expect "'$d' as general-purpose is refused" deny \
			"task run '$d' must be dispatched as vergil:task-runner, not general-purpose"
	done
}

test_each_form_allowed_as_task_runner() {
	local d
	for d in "${FORMS[@]}"; do
		run "$MANAGED" "$d" "$RUNNER"
		expect "'$d' as vergil:task-runner is allowed" allow
	done
}

test_non_digit_id_is_a_task_run() {
	run "$MANAGED" "Task D2 vergil-project/vergil-tooling#5012" general-purpose
	expect "a D2 task ID as general-purpose is refused" deny "must be dispatched as vergil:task-runner"
	run "$MANAGED" "Task D2 vergil-project/vergil-tooling#5012" "$RUNNER"
	expect "a D2 task ID as vergil:task-runner is allowed" allow
	run "$MANAGED" "Batch 6/D2 vergil-project/vergil-tooling#4917 #5012" "$RUNNER"
	expect "a batch with a D2 ID as vergil:task-runner is allowed" allow
}

test_id_with_hash_is_not_an_id() {
	# An ID token may not hold '#': a '#' ends the ID, so the form is off.
	run "$MANAGED" "Batch 6#4917 vergil-project/vergil-tooling#4918" "$RUNNER"
	expect "a batch whose ID holds '#' is refused as malformed" deny "matches none of the task-run forms"
	run "$MANAGED" "Batch 6#4917 vergil-project/vergil-tooling#4918" general-purpose
	expect "a batch whose ID holds '#' as general-purpose is refused as malformed" deny \
		"starts like a task run but matches none of the task-run forms"
}

test_bare_batch_forms_refused_as_malformed() {
	# The old bare-ref batch forms name no repo, so they are malformed task runs.
	local d
	for d in "Batch #5012 #5013" "Batch 6b #4917"; do
		run "$MANAGED" "$d" general-purpose
		expect "'$d' as general-purpose is refused as malformed" deny \
			"description '$d' starts like a task run but matches none of the task-run forms"
		run "$MANAGED" "$d" "$RUNNER"
		expect "'$d' as vergil:task-runner is refused as malformed" deny "matches none of the task-run forms"
	done
	run "$MANAGED" "Batch #5012 #5013" "$RUNNER"
	expect "the malformed batch message lists the new forms" deny \
		"Batch <id>/<id>… <owner>/<repo>#<N1> #<N2>…, Batch <owner>/<repo>#<N1> #<N2>…"
}

test_missing_subagent_type_refused_for_task_run() {
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931"
	expect "a task run with no subagent_type is refused" deny "must be dispatched as vergil:task-runner"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" EMPTY
	expect "a task run with an empty subagent_type is refused" deny "must be dispatched as vergil:task-runner"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" vergil:task-runner-x
	expect "a task run as a near-miss agent type is refused" deny "must be dispatched as vergil:task-runner"
}

test_writer_dispatch_naming_task_allowed() {
	run "$MANAGED" "Write vergil-project/vergil-tooling#4931 (Task 6b)" vergil:implementer
	expect "a writer dispatch that names its task is allowed" allow
	run "$MANAGED" "Review vergil-project/vergil-tooling#4931 (Task 6b)" vergil:merge-reviewer
	expect "a reviewer dispatch that names its task is allowed" allow
}

test_short_ref_refused_as_malformed() {
	run "$MANAGED" "Task 6b #4931" general-purpose
	expect "'Task 6b #4931' as general-purpose is refused as malformed" deny \
		"description 'Task 6b #4931' starts like a task run but matches none of the task-run forms"
	run "$MANAGED" "Task 6b #4931" "$RUNNER"
	expect "'Task 6b #4931' as vergil:task-runner is refused as malformed" deny \
		"matches none of the task-run forms"
}

test_trailing_word_refused_as_malformed() {
	local d
	for d in "Task 6b vergil-project/vergil-tooling#4931 retry" \
		"Batch 6b/6c vergil-project/vergil-tooling#4917 #4918 again" \
		"Task vergil-project/vergil-tooling#5012 (resume)"; do
		run "$MANAGED" "$d" "$RUNNER"
		expect "'$d' is refused as malformed" deny "matches none of the task-run forms"
	done
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931 retry"
	expect "a malformed task run with no subagent_type is refused" deny "matches none of the task-run forms"
}

test_task_word_mid_description_allowed() {
	run "$MANAGED" "Run Task 6b checks" general-purpose
	expect "'Run Task 6b checks' is allowed" allow
}

test_tasks_word_allowed() {
	run "$MANAGED" "Tasks overview" general-purpose
	expect "'Tasks overview' is allowed" allow
	run "$MANAGED" "Batching plan" general-purpose
	expect "'Batching plan' is allowed" allow
}

test_task_runner_with_model_refused() {
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER" opus
	expect "a task run as vergil:task-runner with a model is refused" deny \
		"vergil:task-runner must not be dispatched with a model; its pin is in the agent definition"
	run "$MANAGED" "Batch vergil-project/vergil-tooling#5012 #5013" "$RUNNER" haiku
	expect "any vergil:task-runner dispatch with a model is refused" deny "must not be dispatched with a model"
}

test_task_runner_with_empty_model_allowed() {
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER" EMPTY
	expect "a task run as vergil:task-runner with an empty model is allowed" allow
}

test_writer_first_try_without_model_allowed() {
	local d="Write vergil-project/vergil-claude-plugin#1467"
	run "$MANAGED" "$d" vergil:implementer
	expect "a writer first try with no model is allowed" allow
	run "$MANAGED" "$d" vergil:implementer EMPTY
	expect "a writer first try with an empty model is allowed" allow
	run_raw "$MANAGED" "$d" vergil:implementer null
	expect "a writer first try with a null model is allowed" allow
}

test_writer_retry_sonnet_allowed() {
	run "$MANAGED" "Write vergil-project/vergil-claude-plugin#1467" vergil:implementer sonnet
	expect "a writer retry with model sonnet is allowed" allow
}

test_writer_other_model_refused() {
	local m d="Write vergil-project/vergil-claude-plugin#1467"
	for m in haiku opus Sonnet "claude-sonnet-4-5" "sonnet " "inherit"; do
		run "$MANAGED" "$d" vergil:implementer "$m"
		expect "a writer dispatch with model '$m' is refused" deny \
			'may be dispatched only with no model (a first try) or model "sonnet"'
	done
}

test_writer_non_string_model_refused() {
	local j d="Write vergil-project/vergil-claude-plugin#1467"
	for j in 5 true false '{"name":"sonnet"}' '["sonnet"]'; do
		run_raw "$MANAGED" "$d" vergil:implementer "$j"
		expect "a writer dispatch with non-string model $j is refused" deny \
			'may be dispatched only with no model (a first try) or model "sonnet"'
	done
}

test_writer_model_rule_unmanaged_noop() {
	run "$UNMANAGED" "Write vergil-project/vergil-claude-plugin#1467" vergil:implementer haiku
	expect "a writer dispatch with model haiku outside a managed repo is allowed" allow
}

test_other_dispatches_unchanged() {
	run "$MANAGED" "Explore the epic" general-purpose haiku
	expect "a general-purpose helper with model haiku is allowed" allow
	run "$MANAGED" "Review vergil-project/vergil-tooling#4931 (Task 6b)" vergil:merge-reviewer opus
	expect "a reviewer with model opus is allowed" allow
	run_raw "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER" null
	expect "a task run as vergil:task-runner with a null model is allowed" allow
	run_raw "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER" 5
	expect "a task run as vergil:task-runner with a non-string model is refused" deny \
		"must not be dispatched with a model"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" vergil:implementer
	expect "a task run as vergil:implementer is still refused as not task-runner" deny \
		"must be dispatched as vergil:task-runner, not vergil:implementer"
}

test_unmanaged_repo_noop() {
	run "$UNMANAGED" "Task 6b vergil-project/vergil-tooling#4931" general-purpose
	expect "a task run as general-purpose outside a managed repo is allowed" allow
	run "$UNMANAGED" "Task 6b #4931" general-purpose
	expect "a malformed task run outside a managed repo is allowed" allow
}

test_pr_repair_reentry_form_allowed_as_task_runner() {
	# A re-entry is a task run of issue-implement, dispatched in a task-run
	# form: for a reported-ready task with an open PR (pr-repair resumes it)
	# and for one lost before submit (no PR yet).
	run "$MANAGED" "Task 3 vergil-project/vergil-claude-plugin#1431" "$RUNNER"
	expect "an open-PR re-entry as vergil:task-runner is allowed" allow
	run "$MANAGED" "Task vergil-project/vergil-claude-plugin#1431" "$RUNNER"
	expect "a no-PR re-entry as vergil:task-runner is allowed" allow
	run "$MANAGED" "Task 3 vergil-project/vergil-claude-plugin#1431" general-purpose
	expect "a re-entry as general-purpose is refused" deny "must be dispatched as vergil:task-runner"
}

test_off_form_issue_ref_refused_as_task_runner() {
	# A task run in a wording outside the four forms, with an issue ref,
	# must not pass the guard as vergil:task-runner (the row labels miss it).
	run "$MANAGED" "Implement vergil-claude-plugin#1409" "$RUNNER"
	expect "'Implement vergil-claude-plugin#1409' as vergil:task-runner is refused" deny \
		"matches none of the task-run forms"
	run "$MANAGED" "Fixture change python-app#88" "$RUNNER"
	expect "'Fixture change python-app#88' as vergil:task-runner is refused" deny \
		"must be one of: Task <id> <owner>/<repo>#<N>"
	run "$MANAGED" "Fixture change python-app#88 (retry)" "$RUNNER"
	expect "'Fixture change python-app#88 (retry)' as vergil:task-runner is refused" deny \
		"matches none of the task-run forms"
	run "$MANAGED" "Fixture change python-app#88" "$RUNNER" haiku
	expect "an off-form task-runner dispatch with a model is refused" deny "matches none of the task-run forms"
}

test_off_form_without_issue_ref_refused_as_task_runner() {
	# #1473: the runner takes only task runs, so an off-form description with
	# no issue reference at all is refused too.
	local d
	for d in "Fixture change" "Implement the plugin task" "Explore the epic" "Tasks overview" "Run Task 6b checks"; do
		run "$MANAGED" "$d" "$RUNNER"
		expect "'$d' as vergil:task-runner is refused" deny "matches none of the task-run forms"
	done
	run "$MANAGED" "" "$RUNNER"
	expect "an empty description as vergil:task-runner is refused" deny "matches none of the task-run forms"
	run "$MANAGED" "   " "$RUNNER"
	expect "a blank description as vergil:task-runner is refused" deny "matches none of the task-run forms"
	run "$MANAGED" "Fixture change" "$RUNNER" haiku
	expect "'Fixture change' as vergil:task-runner with a model is refused" deny "matches none of the task-run forms"
	run "$MANAGED" "Fixture change" "$RUNNER" EMPTY
	expect "'Fixture change' as vergil:task-runner with an empty model is refused" deny \
		"matches none of the task-run forms"
	run "$MANAGED" "Task overview" "$RUNNER"
	expect "a Task-like description without a form as vergil:task-runner is refused" deny \
		"starts like a task run but matches none of the task-run forms"
}

test_off_form_without_issue_ref_still_allowed_for_helpers() {
	# #1473 narrows only the runner: the same descriptions pass for other agents.
	local d t
	for d in "Fixture change" "Implement the plugin task" "Explore the epic" ""; do
		run "$MANAGED" "$d" general-purpose
		expect "'$d' as general-purpose is allowed" allow
		run "$MANAGED" "$d" vergil:implementer
		expect "'$d' as vergil:implementer is refused as an off-form writer" deny \
			"Write <owner>/<repo>#<N>"
		for t in Explore paad:paad-delegate vergil:merge-reviewer; do
			run "$MANAGED" "$d" "$t"
			expect "'$d' as $t is allowed" allow
		done
	done
}

test_full_ref_off_form_refused_for_task_capable_helpers() {
	# A full owner/repo#N reference in an off-form description, sent to an
	# agent that could run a task, is refused. Narrowed by #1472: a bare
	# #N to these agents now passes (see test_bare_issue_ref_helpers_allowed).
	local d="Fixture change vergil-project/vergil-fixture-python-lib#88"
	run "$MANAGED" "$d" general-purpose
	expect "'$d' as general-purpose is refused" deny \
		"carries a full issue reference (<owner>/<repo>#<N>) and is dispatched as general-purpose"
	run "$MANAGED" "$d"
	expect "'$d' with no subagent_type is refused" deny \
		"is dispatched as an unset subagent_type, which could run a task"
	run "$MANAGED" "$d" EMPTY
	expect "'$d' with an empty subagent_type is refused" deny "is dispatched as an unset subagent_type"
	run "$MANAGED" "$d" general-purpose haiku
	expect "'$d' as general-purpose with model haiku is refused" deny "carries a full issue reference"
	run "$MANAGED" "Fixture change vergil-project/vergil-fixture-python-lib#88 (retry)" general-purpose
	expect "a retry-suffixed full-ref off-form description as general-purpose is refused" deny \
		"carries a full issue reference"
	run "$MANAGED" "Investigate vergil-project/vergil-claude-plugin#1234" general-purpose
	expect "a general-purpose helper naming a full ref is refused" deny "carries a full issue reference"
}

test_full_ref_off_form_refused_as_task_runner() {
	run "$MANAGED" "Fixture change vergil-project/vergil-fixture-python-lib#88" "$RUNNER"
	expect "a full-ref off-form description as vergil:task-runner is refused" deny \
		"matches none of the task-run forms"
}

test_full_ref_helpers_of_other_types_allowed() {
	# Only general-purpose and an unset subagent_type are refused for a full
	# ref; every other agent type passes.
	local t d="Investigate vergil-project/vergil-claude-plugin#1234"
	for t in Explore paad:paad-delegate paad:paad-analyst vergil:merge-reviewer; do
		run "$MANAGED" "$d" "$t"
		expect "'$d' as $t is allowed" allow
	done
	run "$MANAGED" "$d" vergil:implementer
	expect "'$d' as vergil:implementer is refused as an off-form writer" deny \
		"Write <owner>/<repo>#<N>"
}

test_bare_issue_ref_helpers_allowed() {
	# A bare #N, or a colour such as #333, in a helper's description passes,
	# whatever the agent type (other than the runner, see below).
	local t d
	run "$MANAGED" "Investigate #1234" general-purpose
	expect "'Investigate #1234' as general-purpose is allowed" allow
	run "$MANAGED" "Investigate #1234"
	expect "'Investigate #1234' with no subagent_type is allowed" allow
	run "$MANAGED" "Investigate #1234" EMPTY
	expect "'Investigate #1234' with an empty subagent_type is allowed" allow
	run "$MANAGED" "Investigate #1234" general-purpose haiku
	expect "'Investigate #1234' as general-purpose with model haiku is allowed" allow
	for t in Explore paad:paad-delegate paad:paad-analyst; do
		run "$MANAGED" "Investigate #1234" "$t"
		expect "'Investigate #1234' as $t is allowed" allow
	done
	run "$MANAGED" "Fixture change python-app#88" general-purpose
	expect "a bare-#N off-form description as general-purpose is allowed" allow
	run "$MANAGED" "Fixture change python-app#88" Explore
	expect "a bare-#N off-form description as Explore is allowed" allow
	run "$MANAGED" "Fixture change python-app#88 (retry)" Explore
	expect "a retry-suffixed bare-#N off-form description as Explore is allowed" allow
	for d in "Check the #333 colour" "Set the border to #333"; do
		run "$MANAGED" "$d" general-purpose
		expect "'$d' as general-purpose is allowed" allow
		run "$MANAGED" "$d" Explore
		expect "'$d' as Explore is allowed" allow
	done
}

test_paad_helpers_naming_planning_issue_allowed() {
	local t
	for t in paad:paad-delegate paad:paad-analyst; do
		run "$MANAGED" "Plan vergil-project/vergil-claude-plugin#1472 (#1234)" "$t"
		expect "a $t helper naming its planning issue is allowed" allow
	done
}

test_bare_issue_ref_to_task_runner_still_refused() {
	# The runner refuses any off-form description (#1473), bare or full
	# issue reference or none.
	run "$MANAGED" "Implement #1234" "$RUNNER"
	expect "'Implement #1234' as vergil:task-runner is refused" deny \
		"matches none of the task-run forms"
}

test_issue_ref_writer_and_reviewer_allowed() {
	run "$MANAGED" "Write vergil-project/vergil-claude-plugin#1441" vergil:implementer
	expect "a writer 'Write <ref>' dispatch is allowed" allow
	run "$MANAGED" "Merge review vergil-project/vergil-claude-plugin#1467 review" vergil:merge-reviewer
	expect "a merge-review description with a ref is allowed" allow
	run "$MANAGED" "Implement vergil-claude-plugin#1409" vergil:implementer
	expect "an off-form description with a ref to the writer is refused" deny \
		"Write <owner>/<repo>#<N>"
}

test_no_issue_ref_not_widened() {
	run "$MANAGED" "Search the hooks for guards" general-purpose
	expect "a general-purpose helper with no #N is allowed" allow
	run "$MANAGED" "Search the hooks for guards" general-purpose haiku
	expect "a general-purpose helper with no #N and model haiku is allowed" allow
	run "$MANAGED" "Survey the hooks for guards" Explore
	expect "an Explore helper with no #N is allowed" allow
	run "$MANAGED" "Look at issue number seven" general-purpose
	expect "a description with 'number' but no #N is allowed" allow
	run "$MANAGED" "Check the # sign handling" general-purpose
	expect "a description with a bare # and no digits is allowed" allow
	run "$MANAGED" "Explore the epic" "$RUNNER"
	expect "a non-form description with no #N as vergil:task-runner is refused" deny \
		"matches none of the task-run forms"
}

# --- The steering step (vergil-project/.github#1985, spec 6.3) ---

BLOCK=$'Repo steering for the task repo.\n\n- Rule one.'

# run_input <cwd> <json tool_input> — as run, with the tool_input given whole.
run_input() {
	: >"$STUB_LOG"
	OUT=$( (cd "$1" && jq -cn --arg cwd "$1" --argjson ti "$2" '{
		session_id: "s", transcript_path: "/dev/null", cwd: $cwd,
		permission_mode: "default", hook_event_name: "PreToolUse",
		tool_name: "Agent", tool_input: $ti}' | bash "$HOOK" 2>"$TMP/stderr"))
	RC=$?
	ERR=$(cat "$TMP/stderr")
}

stub_calls() { grep -c . "$STUB_LOG" || true; }

# check <name> <condition exit status> — counts one PASS or FAIL.
check() {
	if [ "$2" -eq 0 ]; then
		echo "PASS $1"
		pass=$((pass + 1))
	else
		echo "FAIL $1 — rc=$RC out=$OUT err=$ERR"
		fail=$((fail + 1))
	fi
}

# check_no_calls <name> — the stub was never run since the last run.
check_no_calls() {
	[ "$(stub_calls)" = 0 ]
	check "$1" $?
}

# expect_rewrite <name> <repo> — the output is a rewrite whose prompt is
# the original, a blank line and $BLOCK, with no permissionDecision, and the
# stub got <repo>.
expect_rewrite() {
	local name="$1" repo="$2" want_args ok=1
	want_args="--task-repo $repo --project-dir $CLAUDE_PROJECT_DIR"
	if [ "$(verdict)" = rewrite ] &&
		[ "$(printf '%s' "$OUT" | jq -r '.hookSpecificOutput.updatedInput.prompt')" = "Run the skill."$'\n\n'"$BLOCK" ] &&
		printf '%s' "$OUT" | jq -e '.hookSpecificOutput | has("permissionDecision") | not' >/dev/null &&
		[ "$(cat "$STUB_LOG")" = "$want_args" ]; then
		ok=0
	fi
	check "$name" "$ok"
}

test_task_run_gets_block() {
	export STUB_OUT="$BLOCK"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	expect_rewrite "a task run gets the block appended" vergil-project/vergil-tooling
	run "$MANAGED" "Task vergil-project/vergil-tooling#5012" "$RUNNER"
	expect_rewrite "a task run with no ID gets the block appended" vergil-project/vergil-tooling
	run "$MANAGED" "Task x/y#1 vergil-project/vergil-tooling#5012" "$RUNNER"
	expect_rewrite "an ID that looks like a ref does not name the repo" vergil-project/vergil-tooling
	unset STUB_OUT
}

test_batch_run_uses_first_ref() {
	export STUB_OUT="$BLOCK"
	run "$MANAGED" "Batch 6b/6c/9 vergil-project/vergil-tooling#4917 #4918 #4926" "$RUNNER"
	expect_rewrite "a batch run uses the first ref's repo" vergil-project/vergil-tooling
	run "$MANAGED" "Batch vergil-project/vergil-tooling#5012 #5013" "$RUNNER"
	expect_rewrite "a batch run with no ID uses the first ref's repo" vergil-project/vergil-tooling
	unset STUB_OUT
}

test_writer_gets_block() {
	export STUB_OUT="$BLOCK"
	run "$MANAGED" "Write vergil-project/vergil-claude-plugin#1467" vergil:implementer
	expect_rewrite "a writer gets the block appended" vergil-project/vergil-claude-plugin
	run "$MANAGED" "Write vergil-project/vergil-claude-plugin#1467 (Task 6b)" vergil:implementer
	expect_rewrite "a writer whose description names its task gets it" vergil-project/vergil-claude-plugin
	run "$MANAGED" "Write vergil-project/vergil-claude-plugin#1467" vergil:implementer sonnet
	expect_rewrite "an escalated writer (model sonnet) gets it too" vergil-project/vergil-claude-plugin
	unset STUB_OUT
}

test_rewrite_keeps_other_fields() {
	export STUB_OUT="$BLOCK"
	local ti ok
	ti='{"description":"Task 6b vergil-project/vergil-tooling#4931","prompt":"P","subagent_type":"vergil:task-runner","run_in_background":true,"extra":{"a":[1,2.50,null]}}'
	run_input "$MANAGED" "$ti"
	ok=1
	if [ "$(printf '%s' "$OUT" | jq -c '.hookSpecificOutput.updatedInput | del(.prompt)')" = "$(printf '%s' "$ti" | jq -c 'del(.prompt)')" ] &&
		[ "$(printf '%s' "$OUT" | jq -c '.hookSpecificOutput | keys')" = '["hookEventName","updatedInput"]' ] &&
		[ "$(printf '%s' "$OUT" | jq -r '.hookSpecificOutput.hookEventName')" = PreToolUse ]; then
		ok=0
	fi
	check "the rewrite keeps every other field of a task run" "$ok"
	ti='{"description":"Write vergil-project/vergil-tooling#4931","prompt":"P","subagent_type":"vergil:implementer","model":"sonnet"}'
	run_input "$MANAGED" "$ti"
	ok=1
	if [ "$(printf '%s' "$OUT" | jq -c '.hookSpecificOutput.updatedInput | del(.prompt)')" = "$(printf '%s' "$ti" | jq -c 'del(.prompt)')" ]; then
		ok=0
	fi
	check "an escalated writer's model survives the rewrite" "$ok"
	unset STUB_OUT
}

test_empty_steering_passes_unchanged() {
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	expect "a session repo (empty steering) passes with no output" allow
	[ "$(stub_calls)" = 1 ]
	check "the command ran once" $?
}

test_other_dispatches_never_call_the_command() {
	export STUB_OUT="$BLOCK"
	local t
	for t in Explore paad:paad-analyst vergil:merge-reviewer; do
		run "$MANAGED" "Investigate vergil-project/vergil-tooling#4931" "$t"
		expect "a $t dispatch is untouched" allow
		check_no_calls "$t: the command never ran"
	done
	run "$MANAGED" "Investigate vergil-project/vergil-tooling#4931" general-purpose
	expect "a full-ref general-purpose helper is refused" deny
	check_no_calls "general-purpose: the command never ran"
	unset STUB_OUT
}

test_off_form_writer_denied() {
	export STUB_OUT="$BLOCK"
	run "$MANAGED" "Fixture change" vergil:implementer
	expect "an off-form writer description is denied, naming the form" deny "Write <owner>/<repo>#<N>"
	check_no_calls "off-form: the command never ran"
	run "$MANAGED" "Write vergil-project/vergil-tooling#abc" vergil:implementer
	expect "a writer with a non-numeric issue is denied" deny "Write <owner>/<repo>#<N>"
	run "$MANAGED" "Write ../x#1" vergil:implementer
	expect "a writer with a traversal repo is denied" deny "must each be a plain name"
	run "$MANAGED" "Task 1 a/.#1" "$RUNNER"
	expect "a task run with a dot repo is denied" deny "must each be a plain name"
	check_no_calls "traversal: the command never ran"
	unset STUB_OUT
}

# fail_case <name> <rc> <stderr> <needle> — a stub failure denies a task run
# and a writer alike.
fail_case() {
	export STUB_RC="$2" STUB_ERR="$3"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	expect "$1" deny "$4"
	run "$MANAGED" "Write vergil-project/vergil-tooling#4931" vergil:implementer
	expect "$1 (writer)" deny "$4"
	unset STUB_RC STUB_ERR
}

test_command_failures_deny() {
	fail_case "stub exit 4 denies with its message" 4 "vrg-repo-steering: vergil-project/vergil-tooling: broken markers" \
		"cannot deliver the steering for vergil-project/vergil-tooling: vrg-repo-steering: vergil-project/vergil-tooling: broken markers"
	fail_case "stub exit 5 denies with its message" 5 "vrg-repo-steering: vergil-project/vergil-tooling: timed out after 20s" \
		"timed out after 20s"
	fail_case "stub exit 127 denies, saying the command is missing" 127 "" "vrg-repo-steering is not installed"
	fail_case "a failure with no message still denies" 1 "" "cannot deliver the steering for vergil-project/vergil-tooling"
	export STUB_RC=1 STUB_ERR=$'first line\nsecond line' STUB_OUT="$BLOCK"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	expect "only stderr's first line is quoted" deny "for vergil-project/vergil-tooling: first line"
	case "$OUT" in
	*"second line"* | *"Rule one"*)
		check "the reason carries only the first line" 1
		;;
	*) check "the reason carries only the first line" 0 ;;
	esac
	unset STUB_RC STUB_ERR STUB_OUT
}

test_missing_command_denies() {
	local saved="$PATH" jqdir
	jqdir=$(dirname "$(command -v jq)")
	PATH="$jqdir:/usr/bin:/bin"
	if command -v vrg-repo-steering >/dev/null 2>&1; then
		PATH="$saved"
		echo "SKIP the command is on the host PATH outside the stub dir"
		return
	fi
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	PATH="$saved"
	expect "a command not on PATH denies" deny "vrg-repo-steering is not installed"
}

test_project_dir_unset_denies() {
	export STUB_OUT="$BLOCK"
	local saved="$CLAUDE_PROJECT_DIR"
	unset CLAUDE_PROJECT_DIR
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	expect "CLAUDE_PROJECT_DIR unset denies" deny "CLAUDE_PROJECT_DIR"
	export CLAUDE_PROJECT_DIR=""
	run "$MANAGED" "Write vergil-project/vergil-tooling#4931" vergil:implementer
	expect "CLAUDE_PROJECT_DIR empty denies" deny "CLAUDE_PROJECT_DIR"
	check_no_calls "the command never ran with no project dir"
	export CLAUDE_PROJECT_DIR="$saved"
	unset STUB_OUT
}

test_non_string_prompt_fails_closed() {
	export STUB_OUT="$BLOCK"
	local p ok
	for p in 5 null '["x"]' '{"a":1}'; do
		run_input "$MANAGED" '{"description":"Task 6b vergil-project/vergil-tooling#4931","subagent_type":"vergil:task-runner","prompt":'"$p"'}'
		ok=1
		if [ "$RC" -eq 2 ] && [ -z "$OUT" ] && printf '%s' "$ERR" | grep -q "prompt"; then
			ok=0
		fi
		check "a prompt of $p fails closed" "$ok"
	done
	run_input "$MANAGED" '{"description":"Write vergil-project/vergil-tooling#4931","subagent_type":"vergil:implementer"}'
	[ "$RC" -eq 2 ]
	check "an absent prompt fails closed (writer)" $?
	check_no_calls "the command never ran"
	unset STUB_OUT
}

test_existing_refusal_wins() {
	export STUB_OUT="$BLOCK"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" general-purpose
	expect "a task run sent to general-purpose is still denied" deny "must be dispatched as vergil:task-runner"
	run "$MANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER" opus
	expect "a task runner with a model is still denied" deny "must not be dispatched with a model"
	run "$MANAGED" "Write vergil-project/vergil-tooling#4931" vergil:implementer opus
	expect "a writer with another model is still denied" deny "may be dispatched only with no model"
	check_no_calls "no refused dispatch called the command"
	unset STUB_OUT
}

test_unmanaged_steering_noop() {
	export STUB_OUT="$BLOCK"
	run "$UNMANAGED" "Task 6b vergil-project/vergil-tooling#4931" "$RUNNER"
	expect "an unmanaged cwd is a no-op" allow
	check_no_calls "the command never ran outside a managed repo"
	unset STUB_OUT
}

test_prompt_text_survives() {
	export STUB_OUT="$BLOCK"
	local ok=1
	# shellcheck disable=SC2016 # the JSON text holds a literal $HOME and backtick
	run_input "$MANAGED" '{"description":"Task 6b vergil-project/vergil-tooling#4931","subagent_type":"vergil:task-runner","prompt":"line\n\"quoted\" $HOME `x`"}'
	if [ "$(printf '%s' "$OUT" | jq -r '.hookSpecificOutput.updatedInput.prompt')" = $'line\n"quoted" $HOME `x`\n\n'"$BLOCK" ]; then
		ok=0
	fi
	check "a prompt with quotes and shell characters survives" "$ok"
	unset STUB_OUT
}

test_each_form_refused_as_general_purpose
test_each_form_allowed_as_task_runner
test_off_form_issue_ref_refused_as_task_runner
test_off_form_without_issue_ref_refused_as_task_runner
test_off_form_without_issue_ref_still_allowed_for_helpers
test_full_ref_off_form_refused_for_task_capable_helpers
test_full_ref_off_form_refused_as_task_runner
test_full_ref_helpers_of_other_types_allowed
test_bare_issue_ref_helpers_allowed
test_paad_helpers_naming_planning_issue_allowed
test_bare_issue_ref_to_task_runner_still_refused
test_issue_ref_writer_and_reviewer_allowed
test_no_issue_ref_not_widened
test_non_digit_id_is_a_task_run
test_missing_subagent_type_refused_for_task_run
test_writer_dispatch_naming_task_allowed
test_short_ref_refused_as_malformed
test_bare_batch_forms_refused_as_malformed
test_id_with_hash_is_not_an_id
test_trailing_word_refused_as_malformed
test_task_word_mid_description_allowed
test_tasks_word_allowed
test_task_runner_with_model_refused
test_task_runner_with_empty_model_allowed
test_unmanaged_repo_noop
test_pr_repair_reentry_form_allowed_as_task_runner
test_writer_first_try_without_model_allowed
test_writer_retry_sonnet_allowed
test_writer_other_model_refused
test_writer_non_string_model_refused
test_writer_model_rule_unmanaged_noop
test_other_dispatches_unchanged
test_task_run_gets_block
test_batch_run_uses_first_ref
test_writer_gets_block
test_rewrite_keeps_other_fields
test_empty_steering_passes_unchanged
test_other_dispatches_never_call_the_command
test_off_form_writer_denied
test_command_failures_deny
test_missing_command_denies
test_project_dir_unset_denies
test_non_string_prompt_fails_closed
test_existing_refusal_wins
test_unmanaged_steering_noop
test_prompt_text_survives

echo "----------------------------------------"
echo "guard-task-dispatch: $pass passed, $fail failed, $((pass + fail)) total"
[ "$fail" -eq 0 ]
