#!/usr/bin/env bash
# frontmatter.sh — a YAML frontmatter parser on yq, sourced by
# scripts/bin/validate-custom. No awk or line matching decides what a
# field holds: only the `---` delimiters are found by line, and yq
# parses everything between them.
#
# Needs yq (mikefarah, v4), which the dev container and the
# `quality / custom` CI job both carry.

# frontmatter_parse <file> <display path>
#
# Parse the `---` delimited block at the top of <file> into FM_BLOCK.
# Returns 1, with one `ERROR: <display path>: <rule>` line on stderr,
# when the file has no delimited block, the block is not YAML, its top
# level is not a mapping, or any top-level key appears twice. yq accepts
# a duplicated key silently and keeps the last value, so a second
# `tools:` line could override a restricted agent's tool set; the check
# lives here so every caller inherits it.
FM_BLOCK=""
frontmatter_parse() {
	local file="$1" display="$2" closing err keys unique
	FM_BLOCK=""
	if [[ "$(head -n 1 "$file")" != "---" ]]; then
		echo "ERROR: $display: no YAML frontmatter (must open and close with ---)" >&2
		return 1
	fi
	closing="$(tail -n +2 "$file" | grep -n -m 1 '^---[[:space:]]*$' | cut -d: -f1 || true)"
	if [[ -z "$closing" ]]; then
		echo "ERROR: $display: no YAML frontmatter (must open and close with ---)" >&2
		return 1
	fi
	FM_BLOCK="$(tail -n +2 "$file" | head -n "$((closing - 1))")"
	if ! err="$(printf '%s\n' "$FM_BLOCK" | yq '.' 2>&1 >/dev/null)"; then
		echo "ERROR: $display: frontmatter does not parse as YAML: ${err//$'\n'/ }" >&2
		return 1
	fi
	if [[ "$(printf '%s\n' "$FM_BLOCK" | yq 'tag')" != "!!map" ]]; then
		echo "ERROR: $display: frontmatter is not a YAML mapping" >&2
		return 1
	fi
	keys="$(printf '%s\n' "$FM_BLOCK" | yq '[keys | .[]] | length')"
	unique="$(printf '%s\n' "$FM_BLOCK" | yq '[keys | unique | .[]] | length')"
	if [[ "$keys" != "$unique" ]]; then
		echo "ERROR: $display: frontmatter has a duplicated top-level key" >&2
		return 1
	fi
}

# frontmatter_field <key> <expression>
#
# Evaluate the yq <expression> against the top-level key <key> of
# FM_BLOCK, as `.[$key] | <expression>`. For an absent key the
# expression sees null.
frontmatter_field() {
	printf '%s\n' "$FM_BLOCK" | FM_KEY="$1" yq ".[strenv(FM_KEY)] | $2"
}

# frontmatter_list_field <key>
#
# Print the top-level key <key> of FM_BLOCK as a normalised list,
# `A, B, C`, whether it is written as a comma-separated string or as a
# YAML list (flow or block). Returns 1, printing nothing, when the key is
# absent or holds anything else.
frontmatter_list_field() {
	local tag
	tag="$(frontmatter_field "$1" tag)"
	case "$tag" in
	'!!str' | '!!seq') ;;
	*) return 1 ;;
	esac
	frontmatter_field "$1" '((select(tag == "!!seq") | join(",")) // .) | split(",") | map(trim) | join(", ")'
}

# frontmatter_check_file <file> <display path> <expected name>
#
# The rules for one skill or agent file: it parses (frontmatter_parse),
# `name` is a non-empty string equal to <expected name>, `description`
# is a non-empty string of at most 1024 characters (counted in
# characters, not bytes) and is not a plain scalar. A ` #` cuts a plain
# scalar short and a `: ` inside one does not parse, so requiring a
# quoted or block scalar is the truncation check. One `ERROR:` line per
# broken rule on stderr; returns 1 if any.
frontmatter_check_file() {
	local file="$1" display="$2" expected="$3" rc=0 tag value style length
	frontmatter_parse "$file" "$display" || return 1

	tag="$(frontmatter_field name tag)"
	value="$(frontmatter_field name '.')"
	if [[ "$tag" == "!!null" ]] || { [[ "$tag" == "!!str" ]] && [[ -z "$value" ]]; }; then
		echo "ERROR: $display: frontmatter 'name' is missing or empty" >&2
		rc=1
	elif [[ "$tag" != "!!str" ]]; then
		echo "ERROR: $display: frontmatter 'name' is not a string" >&2
		rc=1
	elif [[ "$value" != "$expected" ]]; then
		echo "ERROR: $display: frontmatter name '$value' does not match '$expected'" >&2
		rc=1
	fi

	tag="$(frontmatter_field description tag)"
	value="$(frontmatter_field description '.')"
	if [[ "$tag" == "!!null" ]] || { [[ "$tag" == "!!str" ]] && [[ -z "$value" ]]; }; then
		echo "ERROR: $display: frontmatter 'description' is missing or empty" >&2
		return 1
	elif [[ "$tag" != "!!str" ]]; then
		echo "ERROR: $display: frontmatter 'description' is not a string" >&2
		return 1
	fi
	style="$(frontmatter_field description style)"
	if [[ -z "$style" ]]; then
		echo "ERROR: $display: frontmatter 'description' is a plain scalar; quote it or use a block scalar (a plain scalar is cut at ' #')" >&2
		rc=1
	fi
	length="$(frontmatter_field description 'split("") | length')"
	if [[ "$length" -gt 1024 ]]; then
		echo "ERROR: $display: frontmatter 'description' is $length characters (limit 1024)" >&2
		rc=1
	fi
	return "$rc"
}
