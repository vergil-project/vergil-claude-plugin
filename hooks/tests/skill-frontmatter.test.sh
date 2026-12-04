#!/usr/bin/env bash
# skill-frontmatter.test.sh — tests for validate-custom's frontmatter
# check (vergil-project/vergil-claude-plugin#1676).
#
# Each case builds a scratch root with skills/*/SKILL.md and agents/*.md,
# runs check_skill_frontmatter on it (sourced from
# scripts/bin/validate-custom) and asserts the exit status and the file
# and rule each error names. The eight real descriptions of
# hooks/tests/fixtures/skill-descriptions/ are copied verbatim from
# origin/develop before they were quoted: three do not parse and five are
# cut at ' #'. bash 3.2-compatible; needs yq. Run from anywhere.
#
# Usage: bash hooks/tests/skill-frontmatter.test.sh
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VALIDATE_CUSTOM="$SCRIPT_DIR/../../scripts/bin/validate-custom"
FIXTURES="$SCRIPT_DIR/fixtures/skill-descriptions"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

# new_root <name> — an empty scratch root with skills/ and agents/.
new_root() {
	local root="$TMP/$1"
	mkdir -p "$root/skills" "$root/agents"
	printf '%s\n' "$root"
}

# put <root> <relative path> <frontmatter line>... — write a file whose
# frontmatter is the given lines, verbatim, then a body.
put() {
	local root="$1" rel="$2" line
	shift 2
	mkdir -p "$root/$(dirname "$rel")"
	{
		printf -- '---\n'
		for line in "$@"; do
			printf '%s\n' "$line"
		done
		printf -- '---\n\n# body\n'
	} >"$root/$rel"
}

# skill <root> <name> <frontmatter line>... — put skills/<name>/SKILL.md.
skill() {
	local root="$1" name="$2"
	shift 2
	put "$root" "skills/$name/SKILL.md" "$@"
}

# agent <root> <name> <frontmatter line>... — put agents/<name>.md.
agent() {
	local root="$1" name="$2"
	shift 2
	put "$root" "agents/$name.md" "$@"
}

# rep <text> <count> — <text> repeated <count> times, no newline.
rep() {
	local i out=""
	for ((i = 0; i < $2; i++)); do
		out="$out$1"
	done
	printf '%s' "$out"
}

# dq <text> — <text> as a YAML double-quoted scalar.
dq() {
	local s="${1//\\/\\\\}"
	s="${s//\"/\\\"}"
	printf '"%s"' "$s"
}

# run_case <name> <root> <expected status> <expected error>...
# Each expected error is <path> or <path>|<rule text>: an ERROR line for
# the path, holding the rule text if one is given. With none expected, no
# ERROR line may appear.
run_case() {
	local name="$1" root="$2" expect="$3" out rc item path rule line ok=1
	shift 3
	out="$( (
		# shellcheck source=/dev/null
		source "$VALIDATE_CUSTOM"
		check_skill_frontmatter "$root"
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
	for item in "$@"; do
		path="${item%%|*}"
		rule=""
		if [[ "$item" == *"|"* ]]; then
			rule="${item#*|}"
		fi
		line="$(grep -F "ERROR: $path: " <<<"$out" | grep -F -- "$rule" || true)"
		if [[ -z "$line" ]]; then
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

fixture() {
	cat "$FIXTURES/$1.txt"
}

# --- failing cases -------------------------------------------------------

test_no_frontmatter_fails() {
	local root
	root=$(new_root no-frontmatter)
	mkdir -p "$root/skills/a"
	printf '# no frontmatter\n' >"$root/skills/a/SKILL.md"
	run_case "a skill with no frontmatter fails" "$root" 1 \
		"skills/a/SKILL.md|no YAML frontmatter"
}

test_unclosed_frontmatter_fails() {
	local root
	root=$(new_root unclosed)
	mkdir -p "$root/skills/a"
	printf -- '---\nname: a\ndescription: "x"\n' >"$root/skills/a/SKILL.md"
	run_case "frontmatter that never closes fails" "$root" 1 \
		"skills/a/SKILL.md|no YAML frontmatter"
}

test_real_unparseable_descriptions_fail() {
	local root s
	for s in epic-create hoshin pr-repair; do
		root=$(new_root "unparseable-$s")
		skill "$root" "$s" "name: $s" "description: $(fixture "$s")"
		run_case "the real unquoted $s description does not parse" "$root" 1 \
			"skills/$s/SKILL.md|does not parse"
	done
}

test_missing_name_fails() {
	local root
	root=$(new_root no-name)
	skill "$root" a 'description: "A skill."'
	run_case "a skill with no name fails" "$root" 1 \
		"skills/a/SKILL.md|'name' is missing"
}

test_missing_description_fails() {
	local root
	root=$(new_root no-description)
	skill "$root" a "name: a"
	run_case "a skill with no description fails" "$root" 1 \
		"skills/a/SKILL.md|'description' is missing"
}

test_skill_name_mismatch_fails() {
	local root
	root=$(new_root skill-mismatch)
	skill "$root" a "name: b" 'description: "A skill."'
	run_case "a skill name that is not its directory fails" "$root" 1 \
		"skills/a/SKILL.md|does not match"
}

test_agent_name_mismatch_fails() {
	local root
	root=$(new_root agent-mismatch)
	skill "$root" a "name: a" 'description: "A skill."'
	agent "$root" b "name: c" 'description: "An agent."'
	run_case "an agent name that is not its file's basename fails" "$root" 1 \
		"agents/b.md|does not match"
}

test_duplicated_key_fails() {
	local root
	root=$(new_root dup-skill-name)
	skill "$root" a "name: a" "name: a" 'description: "A skill."'
	run_case "a skill with name given twice fails" "$root" 1 \
		"skills/a/SKILL.md|duplicated top-level key"

	root=$(new_root dup-skill-description)
	skill "$root" a "name: a" 'description: "A skill."' 'description: "Another."'
	run_case "a skill with description given twice fails" "$root" 1 \
		"skills/a/SKILL.md|duplicated top-level key"

	root=$(new_root dup-agent-tools)
	skill "$root" a "name: a" 'description: "A skill."'
	agent "$root" b "name: b" 'description: "An agent."' "tools: Read, Glob, Grep" "tools: Read, Glob, Grep, Bash, Write"
	run_case "an agent with two tools lines fails" "$root" 1 \
		"agents/b.md|duplicated top-level key"

	root=$(new_root dup-agent-model)
	skill "$root" a "name: a" 'description: "A skill."'
	agent "$root" b "name: b" 'description: "An agent."' "model: haiku" "model: opus"
	run_case "an agent with two model lines fails" "$root" 1 \
		"agents/b.md|duplicated top-level key"

	root=$(new_root dup-agent-name)
	agent "$root" b "name: b" "name: b" 'description: "An agent."'
	skill "$root" a "name: a" 'description: "A skill."'
	run_case "an agent with name given twice fails" "$root" 1 \
		"agents/b.md|duplicated top-level key"
}

test_description_too_long_fails() {
	local root desc
	root=$(new_root long-ascii)
	desc="$(rep a 1025)"
	skill "$root" a "name: a" "description: $(dq "$desc")"
	run_case "a description of 1025 ASCII characters fails" "$root" 1 \
		"skills/a/SKILL.md|1025 characters"

	root=$(new_root long-multibyte)
	desc="$(rep a 1001)$(rep '—→' 12)"
	skill "$root" a "name: a" "description: $(dq "$desc")"
	run_case "a description of 1025 characters with multibyte ones fails" "$root" 1 \
		"skills/a/SKILL.md|1025 characters"
}

test_plain_scalar_fails() {
	local root
	root=$(new_root plain)
	skill "$root" a "name: a" "description: A plain description that parses in full"
	run_case "a plain-scalar description that parses in full fails" "$root" 1 \
		"skills/a/SKILL.md|plain scalar"
}

test_real_cut_descriptions_fail() {
	local root s
	for s in issue-implement epic-implement issue-coordinated-release issue-deploy issue-validate; do
		root=$(new_root "cut-$s")
		skill "$root" "$s" "name: $s" "description: $(fixture "$s")"
		run_case "the real $s description cut at ' #' fails" "$root" 1 \
			"skills/$s/SKILL.md|plain scalar"
	done
}

# --- passing cases -------------------------------------------------------

# Each real description, quoted. Three are over 1024 characters as
# written, and the check must say so and nothing else.
test_real_descriptions_quoted() {
	local root s text length
	for s in epic-create hoshin pr-repair issue-implement epic-implement issue-coordinated-release issue-deploy issue-validate; do
		root=$(new_root "quoted-$s")
		text="$(fixture "$s")"
		skill "$root" "$s" "name: $s" "description: $(dq "$text")"
		length="$(T="$text" yq -n 'strenv(T) | split("") | length')"
		if [[ "$length" -gt 1024 ]]; then
			run_case "the real $s description, quoted, is only too long" "$root" 1 \
				"skills/$s/SKILL.md|$length characters"
			if grep -q 'plain scalar\|does not parse' < <(
				(
					# shellcheck source=/dev/null
					source "$VALIDATE_CUSTOM"
					check_skill_frontmatter "$root"
				) 2>&1
			); then
				fail=$((fail + 1))
				echo "FAIL: the real $s description, quoted, still has a parse or plain-scalar error"
			fi
		else
			run_case "the real $s description, quoted, passes" "$root" 0
		fi
	done
}

test_exact_limit_passes() {
	local root desc
	root=$(new_root exact-escaped)
	desc="$(rep 'say "hi" ' 113)$(rep a 7)"
	skill "$root" a "name: a" "description: $(dq "$desc")"
	run_case "1024 characters, double-quoted with escaped quotes, passes" "$root" 0

	root=$(new_root exact-multibyte)
	desc="$(rep a 1000)$(rep '—→' 12)"
	skill "$root" a "name: a" "description: $(dq "$desc")"
	run_case "1024 characters with multibyte ones (over 1024 bytes) passes" "$root" 0
}

test_block_scalar_agent_passes() {
	local root
	root=$(new_root block-agent)
	skill "$root" a "name: a" "description: 'A single-quoted skill.'"
	agent "$root" b "name: b" "description: >-" "  An agent whose description" "  is a block scalar." "tools: Read, Glob, Grep" "model: haiku"
	run_case "a block-scalar agent description passes" "$root" 0
}

test_no_frontmatter_fails
test_unclosed_frontmatter_fails
test_real_unparseable_descriptions_fail
test_missing_name_fails
test_missing_description_fails
test_skill_name_mismatch_fails
test_agent_name_mismatch_fails
test_duplicated_key_fails
test_description_too_long_fails
test_plain_scalar_fails
test_real_cut_descriptions_fail
test_real_descriptions_quoted
test_exact_limit_passes
test_block_scalar_agent_passes

echo "skill-frontmatter: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
