#!/usr/bin/env bash
# agent-tools.test.sh — tests for validate-custom's agent tools check
# (vergil-project/vergil-claude-plugin#1679).
#
# Each case builds a scratch root with agents/*.md, runs check_agent_tools
# on it (sourced from scripts/bin/validate-custom) and asserts the exit
# status and the file each error names. A second `tools:` line must fail
# whatever value it holds: it could widen a restricted agent's tool set.
# bash 3.2-compatible; needs yq. Run from anywhere.
#
# Usage: bash hooks/tests/agent-tools.test.sh
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VALIDATE_CUSTOM="$SCRIPT_DIR/../../scripts/bin/validate-custom"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

# new_root <name> — an empty scratch root with agents/. Prints its path.
new_root() {
	local root="$TMP/$1"
	mkdir -p "$root/agents"
	printf '%s\n' "$root"
}

# agent <root> <name> <frontmatter line>... — write agents/<name>.md whose
# frontmatter is the given lines, verbatim.
agent() {
	local root="$1" name="$2" line
	shift 2
	{
		printf -- '---\n'
		for line in "$@"; do
			printf '%s\n' "$line"
		done
		printf -- '---\n\n# %s\n' "$name"
	} >"$root/agents/$name.md"
}

# run_case <name> <root> <expected tools> <expected status>
# <expected error file>...
# Checks agent `a`. Each expected file must appear on an ERROR line; with
# none expected, no ERROR line may appear.
run_case() {
	local name="$1" root="$2" tools="$3" expect="$4" out rc path ok=1
	shift 4
	out="$( (
		# shellcheck source=/dev/null
		source "$VALIDATE_CUSTOM"
		check_agent_tools a "$tools" "$root"
	) 2>&1)"
	rc=$?
	if [[ "$rc" -ne "$expect" ]]; then
		ok=0
	fi
	if [[ "$#" -eq 0 ]]; then
		if grep -q '^ERROR:' <<<"$out"; then
			ok=0
		fi
	fi
	for path in "$@"; do
		if ! grep -qF "ERROR: $path: " <<<"$out"; then
			ok=0
		fi
	done
	if [[ "$ok" -eq 1 ]]; then
		pass=$((pass + 1))
		echo "PASS: $name"
	else
		fail=$((fail + 1))
		echo "FAIL: $name (exit $rc, expected $expect)"
		printf '%s\n' "$out" | sed 's/^/    /'
	fi
}

test_string_tools_pass() {
	local root
	root=$(new_root string)
	agent "$root" a "name: a" 'description: "x"' "tools: Read, Glob, Grep"
	run_case "a tools string equal to the expected set passes" "$root" "Read, Glob, Grep" 0
}

test_flow_list_tools_pass() {
	local root
	root=$(new_root flow)
	agent "$root" a "name: a" 'description: "x"' "tools: [Read, Glob, Grep]"
	run_case "a flow-list tools value equals the same set as a string" "$root" "Read, Glob, Grep" 0
}

test_block_list_tools_pass() {
	local root
	root=$(new_root block)
	agent "$root" a "name: a" 'description: "x"' "tools:" "  - Read" "  - Glob" "  - Grep"
	run_case "a block-list tools value equals the same set as a string" "$root" "Read, Glob, Grep" 0
}

test_trailing_comment_tools_pass() {
	local root
	root=$(new_root comment)
	agent "$root" a "name: a" 'description: "x"' "tools: Read, Glob, Grep # read only"
	run_case "a tools value with a trailing comment passes" "$root" "Read, Glob, Grep" 0
}

test_wider_tools_fail() {
	local root
	root=$(new_root wider)
	agent "$root" a "name: a" 'description: "x"' "tools: [Read, Glob, Grep, Bash]"
	run_case "a wider tool set fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_missing_tools_fail() {
	local root
	root=$(new_root none)
	agent "$root" a "name: a" 'description: "x"'
	run_case "an agent with no tools key fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_two_tools_lines_fail() {
	local root
	root=$(new_root two-tools)
	agent "$root" a "name: a" 'description: "x"' "tools: Read, Glob, Grep" "tools: Read, Glob, Grep, Bash"
	run_case "two tools lines fail" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_two_tools_lines_same_value_fail() {
	local root
	root=$(new_root two-tools-same)
	agent "$root" a "name: a" 'description: "x"' "tools: Read, Glob, Grep" "tools: Read, Glob, Grep"
	run_case "two tools lines fail even with the same value" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_two_name_lines_fail() {
	local root
	root=$(new_root two-name)
	agent "$root" a "name: a" "name: b" 'description: "x"' "tools: Read, Glob, Grep"
	run_case "a duplicated name key fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_two_description_lines_fail() {
	local root
	root=$(new_root two-desc)
	agent "$root" a "name: a" 'description: "x"' 'description: "y"' "tools: Read, Glob, Grep"
	run_case "a duplicated description key fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_two_model_lines_fail() {
	local root
	root=$(new_root two-model)
	agent "$root" a "name: a" 'description: "x"' "model: sonnet" "model: opus" "tools: Read, Glob, Grep"
	run_case "a duplicated model key fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_missing_agent_fails() {
	local root
	root=$(new_root missing)
	run_case "a missing agent file fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_no_frontmatter_fails() {
	local root
	root=$(new_root nofm)
	printf '# a\n' >"$root/agents/a.md"
	run_case "an agent with no frontmatter fails" "$root" "Read, Glob, Grep" 1 agents/a.md
}

test_string_tools_pass
test_flow_list_tools_pass
test_block_list_tools_pass
test_trailing_comment_tools_pass
test_wider_tools_fail
test_missing_tools_fail
test_two_tools_lines_fail
test_two_tools_lines_same_value_fail
test_two_name_lines_fail
test_two_description_lines_fail
test_two_model_lines_fail
test_missing_agent_fails
test_no_frontmatter_fails

echo "agent-tools: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
