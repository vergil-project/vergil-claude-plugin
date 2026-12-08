#!/usr/bin/env bash
# command-match.sh — shared quote-stripping helper for the plugin's
# command matchers (#450).
#
# Tool-name matchers scan the Bash tool's raw command string. A tool
# name at the start of a line inside a quoted multi-line argument
# (vrg-commit --body, vrg-gh issue create --body) is
# indistinguishable from a tool name in command position, producing
# false denies. Stripping quoted spans first removes argument
# content from the matcher's view; what remains is command
# structure.
#
# Canonical rule and accepted gaps:
#   docs/specs/2026-06-05-450-command-matcher-quoting-design.md §2
#
# This file is meant to be `source`d, not executed directly.
#
# Usage:
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
#   source "$SCRIPT_DIR/lib/command-match.sh"
#   stripped=$(strip_quoted_segments "$command")
#   if echo "$stripped" | grep -qE '(^|[;&|({]\s*)git\s+commit(\s|$)'; then

# strip_quoted_segments <command-text>
#
# Prints the command text with single- and double-quoted spans
# replaced by the placeholder "" in one left-to-right pass (leftmost
# match wins, mirroring how the shell scans). Double-quoted spans
# honor backslash escapes; single-quoted spans do not (shell
# semantics). Multi-line spans are handled: jq's gsub operates on
# the whole string, unlike line-oriented sed/grep. jq is already a
# hard dependency of every hook script.
#
# Unbalanced quotes leave the remainder unstripped — a
# false-positive (over-blocking) direction only; see spec §2.1.
strip_quoted_segments() {
	printf '%s' "$1" | jq -Rsr 'gsub("\"(\\\\.|[^\"\\\\])*\"|'\''[^'\'']*'\''"; "\"\"")'
}

# gh_api_targets <command-text> <url-regex>
#
# Succeeds when the command runs `gh api` outside any quoted span and
# its raw text names a URL matching <url-regex> (an ERE), followed by
# whitespace, a quote, a query string or the end of the text. The URL
# is read from the raw command, not the stripped one, so a quoted URL
# is still seen.
gh_api_targets() {
	local command="$1" url_regex="$2" stripped
	stripped=$(strip_quoted_segments "$command")
	printf '%s' "$stripped" | grep -qE 'gh\s+api(\s|$)' || return 1
	printf '%s' "$command" | grep -qE "${url_regex}([\"'[:space:]?]|\$)"
}

# gh_api_segments <command-text>
#
# Prints, one per line, the text of every `gh api` call in the command,
# from `gh api` to the next separator (`;`, `&`, `|`, a newline, a
# backtick or a parenthesis), read from the quote-stripped command. A
# method or field flag is attributed to the call it sits in, never to
# another command of the same line.
gh_api_segments() {
	local stripped
	stripped=$(strip_quoted_segments "$1")
	printf '%s' "$stripped" | jq -Rsr 'gsub("[;&|`()]"; "\n")' \
		| grep -E '(^|[[:space:]])gh[[:space:]]+api([[:space:]]|$)' || true
}

# gh_api_sends_method <command-text> <METHOD>
#
# Succeeds when the command's `gh api` call sends <METHOD>: a method
# flag names it (-X M, -XM, -X=M, --method M or --method=M, quoted or
# not, in any case), or <METHOD> is POST, no method flag is given in the
# same `gh api` call and a field or input flag is (-f, -F, --raw-field,
# --field, --input), since gh api then defaults to POST. A flag in a
# different command of the line (`gh api ... -f a=b; echo -X`) is not
# the call's own and never hides the POST (#1698).
gh_api_sends_method() {
	local command="$1" method="$2" segment
	if printf '%s' "$command" \
		| grep -qiE "(^|\s)(-X\s*=?\s*|--method(\s+|=))[\"']?${method}([\"'[:space:]]|\$)"; then
		return 0
	fi
	[ "$method" = POST ] || return 1
	while IFS= read -r segment; do
		[ -n "$segment" ] || continue
		if printf '%s' "$segment" | grep -qE '(^|[[:space:]])(-X|--method)'; then
			continue
		fi
		if printf '%s' "$segment" \
			| grep -qE '(^|[[:space:]])(-[fF]|--raw-field([[:space:]]|=|$)|--field([[:space:]]|=|$)|--input([[:space:]]|=|$))'; then
			return 0
		fi
	done < <(gh_api_segments "$command")
	return 1
}

# gh_api_names_mutation <command-text>
#
# Succeeds when the command runs `gh api` (any spelling of the
# endpoint, quoted or not) and its raw text names a GraphQL mutation
# that merges a PR or approves one. The endpoint is not matched on the
# stripped text: `gh api 'graphql'` strips to `gh api ""` (#1698). A
# query read from a file or from standard input is not visible here,
# an accepted gap; the hard credential gates cover it.
gh_api_names_mutation() {
	local command="$1" stripped
	stripped=$(strip_quoted_segments "$command")
	printf '%s' "$stripped" | grep -qE 'gh[[:space:]]+api([[:space:]]|$)' || return 1
	printf '%s' "$command" \
		| grep -qiE 'mergePullRequest|addPullRequestReview|submitPullRequestReview'
}

# command_invokes <command-text> <program> <rest-ERE>
#
# Succeeds when the command runs <program> in command position with
# <rest-ERE> following (for git and gh, after any global options), read
# from the quote-stripped command. Command position is the start of a
# line, a separator (`;`, `&`, `|`, a parenthesis, a brace, a backtick,
# `!`, `$(`) or a shell keyword (`then`, `do`, `else`, `elif`, `while`,
# `until`, `if`), then any environment assignments, then optionally a
# wrapper (env, command, builtin, exec, sudo, doas, time, nice, nohup,
# setsid, stdbuf, timeout, xargs) and its arguments, then an optional
# backslash and an optional path to the program (`\git`, `/usr/bin/git`).
# An empty <rest-ERE> matches the bare program. A backslash-newline is
# joined first. When the command runs a shell or `eval`, its quoted
# string is a command too, so it is checked again with the quote
# characters turned into separators (#1698). Accepted gaps: a command
# name built at run time (`$g commit`, `g''it`), a script read from a
# file or standard input, and `eval "$var"`.
command_invokes() {
	local command="$1" program="$2" rest="$3"
	local joined stripped pos assign wrapper path opts tail re
	joined=$(printf '%s' "$command" | jq -Rsr 'gsub("\\\\\n"; " ")')
	pos='(^|[;&|({`!]|(^|[[:space:]])(then|do|else|elif|while|until|if)[[:space:]])[[:space:]]*'
	assign='([A-Za-z_][A-Za-z0-9_]*=[^[:space:];&|]*[[:space:]]+)*'
	wrapper='((env|command|builtin|exec|sudo|doas|time|nice|nohup|setsid|stdbuf|timeout|xargs)[[:space:]]+([^;&|`()]*[[:space:]])?)?'
	path='\\?([^[:space:];&|]*/)?'
	opts=""
	case "$program" in
	git | gh) opts='([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*' ;;
	esac
	if [ -n "$rest" ]; then
		tail="[[:space:]]+${rest}([^[:alnum:]_./-]|\$)"
	else
		tail='([^[:alnum:]_./-]|$)'
	fi
	re="${pos}${assign}${wrapper}${path}${program}${opts}${tail}"
	stripped=$(strip_quoted_segments "$joined")
	if printf '%s' "$stripped" | grep -qE -- "$re"; then
		return 0
	fi
	if printf '%s' "$stripped" \
		| grep -qE '(^|[;&|({`[:space:]/])(eval|sh|bash|zsh|dash|ksh|fish)([[:space:]]|$)'; then
		if printf '%s' "$joined" | tr "\"'" ';;' | grep -qE -- "$re"; then
			return 0
		fi
	fi
	return 1
}
