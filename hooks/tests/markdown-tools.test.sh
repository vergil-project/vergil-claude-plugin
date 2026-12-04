#!/usr/bin/env bash
# markdown-tools.test.sh — tests for tools/check_markdown_links.py and
# tools/check_skill_restructure.py (#1682).
#
# Each case builds a scratch tree with copies of the two scripts under
# tools (they take their root from their own location), runs one of
# them and asserts the exit status and the text of its errors. Run from
# anywhere.
#
# Usage: bash hooks/tests/markdown-tools.test.sh
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$SCRIPT_DIR/../../tools"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

# new_tree <name> — a scratch tree holding the scripts. Prints its path.
new_tree() {
	local root="$TMP/$1"
	mkdir -p "$root/tools" "$root/skills/demo/references"
	cp "$BIN/check_markdown_links.py" "$BIN/check_skill_restructure.py" "$root/tools/"
	printf '%s\n' "$root"
}

# expect <name> <expected status> <expected text or ""> <command>...
expect() {
	local name="$1" want="$2" text="$3" out status
	shift 3
	out="$("$@" 2>&1)"
	status=$?
	if [[ "$status" -ne "$want" ]]; then
		echo "FAIL: $name: exit $status, want $want: $out"
		fail=$((fail + 1))
	elif [[ -n "$text" && "$out" != *"$text"* ]]; then
		echo "FAIL: $name: output lacks '$text': $out"
		fail=$((fail + 1))
	else
		echo "ok: $name"
		pass=$((pass + 1))
	fi
}

URL="https://github.com/vergil-project/vergil-claude-plugin/blob/develop"

# --- check_markdown_links.py
t="$(new_tree links-ok)"
printf '# A\n\n## Sub head\n\n[x](#sub-head) [y](b.md#b-title) [z](%s/b.md#b-title)\n' "$URL" >"$t/a.md"
printf '# B title\n' >"$t/b.md"
expect "links: every link resolves" 0 "OK" python3 -I "$t/tools/check_markdown_links.py"

t="$(new_tree links-missing-file)"
printf '# A\n\n[x](gone.md)\n' >"$t/a.md"
expect "links: a missing file fails" 1 "a.md:3: gone.md: no such file" python3 -I "$t/tools/check_markdown_links.py"

t="$(new_tree links-bad-anchor)"
printf '# A\n\n[x](b.md#nope)\n' >"$t/a.md"
printf '# B\n' >"$t/b.md"
expect "links: a missing anchor fails" 1 "no heading with that anchor" python3 -I "$t/tools/check_markdown_links.py"

t="$(new_tree links-bad-url-anchor)"
printf '# A\n\n[x](%s/b.md#nope)\n' "$URL" >"$t/a.md"
printf '# B\n' >"$t/b.md"
expect "links: a develop URL anchor that is gone fails" 1 "no heading with that anchor" python3 -I "$t/tools/check_markdown_links.py"

t="$(new_tree links-code)"
bt=$(printf '\140')
printf '# A\n\n%s%s%s\n[x](gone.md)\n%s%s%s\n\n%s[y](gone.md)%s\n' "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" >"$t/a.md"
expect "links: code blocks and spans are skipped" 0 "OK" python3 -I "$t/tools/check_markdown_links.py"

t="$(new_tree links-dup)"
printf '# A\n\n## Same\n\n## Same\n\n[x](#same-1)\n' >"$t/a.md"
expect "links: a duplicate heading gets a -1 anchor" 0 "OK" python3 -I "$t/tools/check_markdown_links.py"

# --- check_skill_restructure.py
old="$TMP/old.md"
printf '# Skill\n\n## One\n\nalpha [l](#two)\n\n## Two\n\nbeta\n' >"$old"

t="$(new_tree restructure-ok)"
printf '# Skill\n\n## One\n\nalpha [l](references/r.md#two)\n\n## Two\n\nSee [Two](references/r.md#two).\n' >"$t/skills/demo/SKILL.md"
printf '# Details\n\n## Two\n\nbeta\n' >"$t/skills/demo/references/r.md"
expect "restructure: moved prose, link and title lines only" 0 "prose unchanged" \
	python3 -I "$t/tools/check_skill_restructure.py" demo "$old" --stub "Two"

t="$(new_tree restructure-lost)"
printf '# Skill\n\n## One\n\nalpha [l](#two)\n\n## Two\n\nSee [Two](references/r.md#two).\n' >"$t/skills/demo/SKILL.md"
printf '# Details\n\n## Two\n\n' >"$t/skills/demo/references/r.md"
expect "restructure: a lost line fails" 1 "lost x1: beta" \
	python3 -I "$t/tools/check_skill_restructure.py" demo "$old" --stub "Two"

t="$(new_tree restructure-reworded)"
printf '# Skill\n\n## One\n\nalpha [l](#two)\n\n## Two\n\nSee [Two](references/r.md#two).\n' >"$t/skills/demo/SKILL.md"
printf '# Details\n\n## Two\n\nbeta, reworded\n' >"$t/skills/demo/references/r.md"
expect "restructure: a reworded line fails" 1 "added x1: beta, reworded" \
	python3 -I "$t/tools/check_skill_restructure.py" demo "$old" --stub "Two"

echo "$pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
