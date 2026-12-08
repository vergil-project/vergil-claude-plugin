#!/usr/bin/env bash
# command-matchers.test.sh — table-driven allow/deny tests for the
# hook command matchers (#450).
#
# Encodes the canonical case table from
# docs/specs/2026-06-05-450-command-matcher-quoting-design.md §6.1
# (rows 11-12 excluded: the bash -c recheck lives in vrg-hook-guard,
# not the plugin scripts), plus per-script cases. bash
# 3.2-compatible: parallel indexed arrays.
#
# Usage: bash hooks/tests/command-matchers.test.sh
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS="$SCRIPT_DIR/../scripts"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

NL='
'

# block-raw-git-commit.sh delegates to vrg-hook-guard when it is on
# PATH; mask it so the fallback regex path is what's tested.
MASK_DIR=$(mktemp -d)
trap 'rm -rf "$MASK_DIR"' EXIT
# shellcheck source=/dev/null
source "$SCRIPT_DIR/lib/mask-hook-guard.sh"
mask_hook_guard_path "$MASK_DIR"

# Parallel arrays: one case per index.
#   T_NAME     — label
#   T_SCRIPT   — hook script under hooks/scripts/
#   T_COMMAND  — tool_input.command payload value
#   T_RESPONSE — tool_response payload value ("" = omit)
#   T_EXPECT   — deny | allow | context
T_NAME=(
  "rgc row 1: plain invocation"
  "rgc row 2: separator"
  "rgc row 3: subshell separator"
  "rgc row 4: brace-group separator"
  "rgc row 5: multi-line quoted body (#450 repro)"
  "rgc row 6: dot-git path"
  "rgc row 7: double-quoted span"
  "rgc row 8: single quotes nesting double quotes"
  "rgc row 9: escaped double quotes"
  "rgc row 10: unbalanced quote, separator in span (accepted FP)"
  "rgc row 13: keyword position (closed gap, #1698)"
  "rgc row 14: unbalanced quote, no separator"
  "pr-create: plain invocation"
  "pr-create: quoted body prose (#450 shape)"
  "pr-create: gh api POST to /pulls"
  "agent-merge: gh pr merge"
  "agent-merge: gh pr review --approve"
  "agent-merge: quoted body prose (#450 shape)"
  "agent-merge: gh api PUT merge"
  "host-split: wrapped host tool allowed"
  "host-split: quoted body mentioning wrapped host tool (#450 shape)"
  "host-split: bare container tool warns"
  "host-split: wrapped container tool allowed"
  "host-split: bare container tool after a separator warns"
  "host-split: quoted body mentioning container tool (#450 shape)"
  "deprecation: pytest with warning in output"
  "deprecation: quoted body mentioning pytest (#450 shape)"
  "deprecation: pytest with clean output"
  "deprecation: cargo test with warning in output"
  "deprecation: go test with warning in output"
  "deprecation: uv run pytest with warning in output"
  "autoclose: forbidden linkage keyword"
  "autoclose: Ref linkage allowed"
  "autoclose: quoted body mentioning the rule (#450 shape)"
  "assoc: declare -A denied"
  "assoc: indexed array allowed"
  "assoc: quoted body citing the rule (#450 shape)"
)
T_SCRIPT=(
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-git-commit.sh"
  "block-raw-gh-pr-create.sh"
  "block-raw-gh-pr-create.sh"
  "block-raw-gh-pr-create.sh"
  "block-agent-merge.sh"
  "block-agent-merge.sh"
  "block-agent-merge.sh"
  "block-agent-merge.sh"
  "enforce-host-container-split.sh"
  "enforce-host-container-split.sh"
  "enforce-host-container-split.sh"
  "enforce-host-container-split.sh"
  "enforce-host-container-split.sh"
  "enforce-host-container-split.sh"
  "detect-deprecation-warnings.sh"
  "detect-deprecation-warnings.sh"
  "detect-deprecation-warnings.sh"
  "detect-deprecation-warnings.sh"
  "detect-deprecation-warnings.sh"
  "detect-deprecation-warnings.sh"
  "block-autoclose-linkage.sh"
  "block-autoclose-linkage.sh"
  "block-autoclose-linkage.sh"
  "block-associative-arrays.sh"
  "block-associative-arrays.sh"
  "block-associative-arrays.sh"
)
T_COMMAND=(
  'git commit -m x'
  'cd foo && git commit'
  "x=\$(git commit -m x)"
  '{ git commit -m x; }'
  "vrg-commit --type docs --scope x --message y --body \"line one${NL}git commit mentioned here\""
  'find . -path ./.git -prune'
  'echo "git commit"'
  "echo 'say \"git commit\"'"
  'echo "he said \"git commit\""'
  'echo "; git commit'
  'if git commit; then :; fi'
  'echo "git commit'
  'gh pr create --title x'
  "vrg-commit --type docs --scope x --message y --body \"docs say${NL}gh pr create is blocked\""
  'gh api repos/o/r/pulls -X POST'
  'gh pr merge 5'
  'gh pr review 5 --approve'
  "vrg-gh issue create --title t --body \"policy:${NL}gh pr merge 5 is forbidden\""
  'gh api repos/o/r/pulls/5/merge -X PUT'
  'vrg-container-run -- git status'
  "vrg-commit --type docs --scope x --message y --body \"never do this:${NL}vrg-container-run -- gh pr list\""
  'shellcheck hooks/scripts/lib/command-match.sh'
  'vrg-container-run -- shellcheck hooks/scripts/lib/command-match.sh'
  'vrg-container-run -- ruff check . && ruff format .'
  "vrg-commit --type docs --scope x --message y --body \"container tools:${NL}shellcheck runs in the container\""
  'pytest -q'
  "vrg-commit --type docs --scope x --message y --body \"test notes:${NL}pytest emitted warnings\""
  'pytest -q'
  'cargo test'
  'go test ./...'
  'uv run pytest -q'
  'vrg-submit-pr --issue 450 --linkage Fixes'
  'vrg-submit-pr --issue 450 --linkage Ref'
  "vrg-commit --type docs --scope x --message y --body \"policy reminder:${NL}vrg-submit-pr --linkage Fixes is forbidden\""
  'declare -A map'
  'declare -a list'
  "vrg-commit --type docs --scope x --message y --body \"bash policy:${NL}declare -A needs bash 4 and is blocked\""
)
T_RESPONSE=(
  "" "" "" "" "" "" "" "" "" "" "" ""
  "" "" ""
  "" "" "" ""
  "" "" "" "" "" ""
  "DeprecationWarning: old API"
  "DeprecationWarning: old API"
  "2 passed"
  "DeprecationWarning: old API"
  "DeprecationWarning: old API"
  "DeprecationWarning: old API"
  "" "" ""
  "" "" ""
)
T_EXPECT=(
  "deny"
  "deny"
  "deny"
  "deny"
  "allow"
  "allow"
  "allow"
  "allow"
  "allow"
  "deny"
  "deny"
  "allow"
  "deny"
  "allow"
  "deny"
  "deny"
  "deny"
  "allow"
  "deny"
  "allow"
  "allow"
  "context"
  "allow"
  "context"
  "allow"
  "context"
  "allow"
  "allow"
  "context"
  "context"
  "context"
  "deny"
  "allow"
  "allow"
  "deny"
  "allow"
  "allow"
)

pass=0
fail=0
i=0
total=${#T_NAME[@]}

while [ "$i" -lt "$total" ]; do
  name="${T_NAME[$i]}"
  script="${T_SCRIPT[$i]}"
  cmd="${T_COMMAND[$i]}"
  resp="${T_RESPONSE[$i]}"
  expect="${T_EXPECT[$i]}"

  payload=$(jq -n --arg cmd "$cmd" --arg cwd "$ROOT" --arg resp "$resp" \
    '{tool_input: {command: $cmd, cwd: $cwd}, cwd: $cwd}
     + (if $resp == "" then {} else {tool_response: $resp} end)')

  out=$(printf '%s' "$payload" \
    | PATH="$CLEAN_PATH" bash "$SCRIPTS/$script" 2>&1) || true

  verdict="allow"
  if printf '%s' "$out" | grep -q '"permissionDecision": "deny"'; then
    verdict="deny"
  elif printf '%s' "$out" | grep -q '"additionalContext"'; then
    verdict="context"
  elif [ -n "$out" ]; then
    # Any other output (errors, partial JSON) is a test failure.
    verdict="error"
  fi

  if [ "$verdict" = "$expect" ]; then
    echo "PASS [$i] $name"
    pass=$((pass + 1))
  else
    echo "FAIL [$i] $name — expected $expect, got $verdict"
    if [ -n "$out" ]; then
      printf '%s\n' "$out" | head -5 | sed 's/^/       /'
    fi
    fail=$((fail + 1))
  fi
  i=$((i + 1))
done

# List coverage for host-container-tools.sh (#936, #993): every
# CONTAINER_TOOLS entry warns when bare and passes silently when
# wrapped in vrg-container-run, and no entry carries the retired
# pre-vrg CLI prefix (the old name of vergil-tooling CLIs).
# shellcheck source=/dev/null
source "$SCRIPTS/lib/host-container-tools.sh"

# split_case <name> <command> <expect>
split_case() {
  local name="$1" cmd="$2" expect="$3" payload out verdict
  payload=$(jq -n --arg cmd "$cmd" --arg cwd "$ROOT" \
    '{tool_input: {command: $cmd, cwd: $cwd}, cwd: $cwd}')
  out=$(printf '%s' "$payload" \
    | PATH="$CLEAN_PATH" bash "$SCRIPTS/enforce-host-container-split.sh" 2>&1) || true
  verdict="allow"
  if printf '%s' "$out" | grep -q '"permissionDecision": "deny"'; then
    verdict="deny"
  elif printf '%s' "$out" | grep -q '"additionalContext"'; then
    verdict="context"
  elif [ -n "$out" ]; then
    verdict="error"
  fi
  total=$((total + 1))
  if [ "$verdict" = "$expect" ]; then
    echo "PASS [list] $name"
    pass=$((pass + 1))
  else
    echo "FAIL [list] $name — expected $expect, got $verdict"
    fail=$((fail + 1))
  fi
}

for tool in "${CONTAINER_TOOLS[@]}"; do
  split_case "host-split list: bare $tool warns" "$tool --version" context
  split_case "host-split list: wrapped $tool is allowed" \
    "vrg-container-run -- $tool --version" allow
done

total=$((total + 1))
retired=""
old_prefix="st"
for tool in "${CONTAINER_TOOLS[@]}"; do
  case "$tool" in
  "$old_prefix"-*) retired="$retired $tool" ;;
  esac
done
if [ -z "$retired" ]; then
  echo "PASS [list] host-split list: no entries with the retired pre-vrg prefix"
  pass=$((pass + 1))
else
  echo "FAIL [list] host-split list: entries with the retired pre-vrg prefix:$retired"
  fail=$((fail + 1))
fi

# gh api write calls (#1404): gh api sends POST when it is given a
# field or input flag with no method flag, and a quoted URL is still
# the URL. api_case <name> <script> <command> <expect>.
api_case() {
  local name="$1" script="$2" cmd="$3" expect="$4" payload out verdict
  payload=$(jq -n --arg cmd "$cmd" --arg cwd "$ROOT" \
    '{tool_input: {command: $cmd, cwd: $cwd}, cwd: $cwd}')
  out=$(printf '%s' "$payload" \
    | PATH="$CLEAN_PATH" bash "$SCRIPTS/$script" 2>&1) || true
  verdict="allow"
  if printf '%s' "$out" | grep -q '"permissionDecision": "deny"'; then
    verdict="deny"
  elif [ -n "$out" ]; then
    verdict="error"
  fi
  total=$((total + 1))
  if [ "$verdict" = "$expect" ]; then
    echo "PASS [api] $name"
    pass=$((pass + 1))
  else
    echo "FAIL [api] $name — expected $expect, got $verdict"
    if [ -n "$out" ]; then
      printf '%s\n' "$out" | head -5 | sed 's/^/       /'
    fi
    fail=$((fail + 1))
  fi
}

PRC=block-raw-gh-pr-create.sh
AM=block-agent-merge.sh
api_case "pr-create: fields with no method flag" "$PRC" \
  'gh api repos/o/r/pulls -f title=t -f head=h -f base=b' deny
api_case "pr-create: typed field with no method flag" "$PRC" \
  'gh api repos/o/r/pulls -F title=t' deny
api_case "pr-create: --raw-field with no method flag" "$PRC" \
  'gh api repos/o/r/pulls --raw-field title=t' deny
api_case "pr-create: --field= with no method flag" "$PRC" \
  'gh api repos/o/r/pulls --field=title=t' deny
api_case "pr-create: --input with no method flag" "$PRC" \
  'gh api repos/o/r/pulls --input body.json' deny
api_case "pr-create: quoted URL with -X POST" "$PRC" \
  'gh api "repos/o/r/pulls" -X POST' deny
api_case "pr-create: quoted URL with fields" "$PRC" \
  "gh api 'repos/o/r/pulls' -f title=\"a b\"" deny
api_case "pr-create: full URL with --method=POST" "$PRC" \
  'gh api https://api.github.com/repos/o/r/pulls --method=POST' deny
api_case "pr-create: -X=POST" "$PRC" \
  'gh api repos/o/r/pulls -X=POST' deny
api_case "pr-create: quoted method" "$PRC" \
  'gh api repos/o/r/pulls -X "POST"' deny
api_case "pr-create: list (GET) allowed" "$PRC" \
  'gh api repos/o/r/pulls' allow
api_case "pr-create: query string GET allowed" "$PRC" \
  'gh api "repos/o/r/pulls?state=open"' allow
api_case "pr-create: fields with -X GET allowed" "$PRC" \
  'gh api repos/o/r/pulls -X GET -f state=open' allow
api_case "pr-create: fields with quoted --method GET allowed" "$PRC" \
  'gh api repos/o/r/pulls --method "GET" -f state=open' allow
api_case "pr-create: a PR's comments are not /pulls" "$PRC" \
  'gh api repos/o/r/pulls/5/comments -f body=x' allow
api_case "pr-create: quoted body citing the call allowed" "$PRC" \
  "vrg-commit --type docs --scope x --message y --body \"example:${NL}gh api repos/o/r/pulls -f title=t\"" allow
api_case "agent-merge: quoted merge URL with -X PUT" "$AM" \
  'gh api "repos/o/r/pulls/5/merge" -X PUT' deny
api_case "agent-merge: single-quoted merge URL with --method PUT" "$AM" \
  "gh api 'repos/o/r/pulls/5/merge' --method PUT" deny
api_case "agent-merge: review fields with no method flag" "$AM" \
  'gh api repos/o/r/pulls/5/reviews -f event=APPROVE' deny
api_case "agent-merge: quoted review URL with --input" "$AM" \
  'gh api "repos/o/r/pulls/5/reviews" --input review.json' deny
api_case "agent-merge: quoted review URL with -X POST" "$AM" \
  'gh api "repos/o/r/pulls/5/reviews" -X POST' deny
api_case "agent-merge: merge status GET allowed" "$AM" \
  'gh api repos/o/r/pulls/5/merge' allow
api_case "agent-merge: reviews list GET allowed" "$AM" \
  'gh api "repos/o/r/pulls/5/reviews"' allow
api_case "agent-merge: reviews with -X GET and fields allowed" "$AM" \
  'gh api repos/o/r/pulls/5/reviews -X GET -f per_page=100' allow
api_case "agent-merge: gh pr review short approve flag" "$AM" \
  'gh pr review 5 -a' deny
api_case "agent-merge: gh pr review short approve flag with a body" "$AM" \
  'gh pr review 5 -a -b ok' deny
api_case "agent-merge: gh pr review comment allowed" "$AM" \
  'gh pr review 5 --comment -b ok' allow
api_case "agent-merge: review events POST" "$AM" \
  'gh api repos/o/r/pulls/5/reviews/9/events -f event=APPROVE' deny
api_case "agent-merge: quoted review events URL with -X POST" "$AM" \
  'gh api "repos/o/r/pulls/5/reviews/9/events" -X POST' deny
api_case "agent-merge: review events GET allowed" "$AM" \
  'gh api repos/o/r/pulls/5/reviews/9/events -X GET' allow
api_case "agent-merge: graphql mergePullRequest" "$AM" \
  "gh api graphql -f query='mutation { mergePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'" deny
api_case "agent-merge: graphql addPullRequestReview" "$AM" \
  "gh api graphql -f query='mutation { addPullRequestReview(input: {pullRequestId: \"x\", event: APPROVE}) { clientMutationId } }'" deny
api_case "agent-merge: graphql submitPullRequestReview" "$AM" \
  "gh api graphql -f query='mutation { submitPullRequestReview(input: {event: APPROVE}) { clientMutationId } }'" deny
api_case "agent-merge: graphql read query allowed" "$AM" \
  "gh api graphql -f query='query { viewer { login } }'" allow
api_case "agent-merge: quoted body citing the call allowed" "$AM" \
  "vrg-gh issue create --title t --body \"policy:${NL}gh api repos/o/r/pulls/5/merge -X PUT\"" allow

# Compound and wrapped forms (#1698): the matchers read command position,
# not only the first word. The git commit fallback and the other hooks
# share command_invokes; each form below once passed.
RGC=block-raw-git-commit.sh
AC=block-autoclose-linkage.sh
HD=block-heredoc.sh
api_case "rgc: assignment prefix" "$RGC" 'FOO=1 git commit -m x' deny
api_case "rgc: env wrapper" "$RGC" 'env git commit -m x' deny
api_case "rgc: env wrapper with assignment" "$RGC" 'env -i FOO=1 git commit -m x' deny
api_case "rgc: command wrapper" "$RGC" 'command git commit -m x' deny
api_case "rgc: absolute path" "$RGC" '/usr/bin/git commit -m x' deny
api_case "rgc: backslash-escaped" "$RGC" '\git commit -m x' deny
api_case "rgc: global option -C" "$RGC" 'git -C /tmp/x commit -m x' deny
api_case "rgc: global option -c" "$RGC" 'git -c user.name=x commit -m x' deny
api_case "rgc: no-pager" "$RGC" 'git --no-pager commit -m x' deny
api_case "rgc: after a newline" "$RGC" "echo hi${NL}git commit -m x" deny
# shellcheck disable=SC2016
api_case "rgc: backtick substitution" "$RGC" 'x=`git commit -m x`' deny
api_case "rgc: line continuation" "$RGC" "git \\${NL}commit -m x" deny
api_case "rgc: bash -c" "$RGC" 'bash -c "git commit -m x"' deny
api_case "rgc: sh -c with a single quote" "$RGC" "sh -c 'cd x && git commit -m y'" deny
api_case "rgc: eval" "$RGC" 'eval "git commit -m x"' deny
api_case "rgc: sudo wrapper" "$RGC" 'sudo -u bob git commit -m x' deny
api_case "rgc: vrg-git commit allowed" "$RGC" 'vrg-git commit -m x' allow
api_case "rgc: git status allowed" "$RGC" 'git status' allow
api_case "rgc: git log mentioning commit allowed" "$RGC" 'git log --oneline' allow
api_case "rgc: echo of the words in quotes allowed" "$RGC" 'echo "run git commit later"' allow
api_case "rgc: bash -c without git allowed" "$RGC" 'bash -c "echo hi"' allow
api_case "pr-create: after &&" "$PRC" 'cd x && gh pr create' deny
api_case "pr-create: env wrapper" "$PRC" 'env gh pr create --title x' deny
api_case "pr-create: bash -c" "$PRC" "bash -c 'gh pr create'" deny
api_case "pr-create: -R global option" "$PRC" 'gh -R o/r pr create' deny
api_case "pr-create: a method flag in another command" "$PRC" \
  'gh api repos/o/r/pulls -f title=t; echo -X' deny
api_case "pr-create: a method flag in a piped command" "$PRC" \
  'gh api repos/o/r/pulls -f title=t | curl -X GET x' deny
api_case "pr-create: GET call then a POST call to /pulls" "$PRC" \
  'gh api repos/o/r/pulls -X GET -f state=open; gh api repos/o/r/pulls -f title=t' deny
api_case "agent-merge: gh pr merge after a semicolon" "$AM" 'true; gh pr merge 5' deny
api_case "agent-merge: gh pr merge with a path" "$AM" '/usr/bin/gh pr merge 5' deny
api_case "agent-merge: gh pr merge under env" "$AM" 'env gh pr merge 5' deny
api_case "agent-merge: gh pr merge under -R" "$AM" 'gh -R o/r pr merge 5' deny
api_case "agent-merge: gh pr merge in bash -c" "$AM" 'bash -c "gh pr merge 5"' deny
# shellcheck disable=SC2016
api_case "agent-merge: gh pr review --approve in a substitution" "$AM" \
  'x=$(gh pr review 5 --approve)' deny
api_case "agent-merge: graphql with a quoted endpoint" "$AM" \
  "gh api 'graphql' -f query='mutation { mergePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'" deny
api_case "agent-merge: graphql with a slash endpoint" "$AM" \
  "gh api /graphql -f query='mutation { addPullRequestReview(input: {event: APPROVE}) { clientMutationId } }'" deny
api_case "agent-merge: graphql with the query in a variable" "$AM" \
  "gh api graphql -f query=\"\$q\" -f x='mergePullRequest'" deny
api_case "agent-merge: graphql in a later segment" "$AM" \
  "echo ok; gh api graphql -f query='mutation { submitPullRequestReview(input: {event: APPROVE}) { id } }'" deny
api_case "autoclose: --linkage=Closes" "$AC" 'vrg-submit-pr --linkage=Closes' deny
api_case "autoclose: --linkage=\"Fixes\"" "$AC" 'vrg-submit-pr --linkage="Fixes"' deny
api_case "autoclose: --linkage 'Resolves'" "$AC" "vrg-submit-pr --linkage 'Resolves'" deny
api_case "autoclose: --linkage=closes (lowercase)" "$AC" 'vrg-submit-pr --linkage=closes' deny
api_case "autoclose: after &&" "$AC" 'cd x && vrg-submit-pr --linkage Closes' deny
api_case "autoclose: assignment prefix" "$AC" 'FOO=1 vrg-submit-pr --linkage=Closes' deny
api_case "autoclose: bash -c" "$AC" 'bash -c "vrg-submit-pr --linkage=Closes"' deny
api_case "autoclose: --linkage=Ref allowed" "$AC" 'vrg-submit-pr --linkage=Ref' allow
api_case "autoclose: no linkage allowed" "$AC" 'vrg-submit-pr' allow
api_case "heredoc: lowercase tag" "$HD" "cat <<eof${NL}x${NL}eof" deny
api_case "heredoc: mixed-case tag" "$HD" "cat <<Eof${NL}x${NL}Eof" deny
api_case "heredoc: quoted lowercase tag" "$HD" "cat <<'eof'${NL}x${NL}eof" deny
api_case "heredoc: double-quoted tag" "$HD" "cat <<\"EOF\"${NL}x${NL}EOF" deny
api_case "heredoc: backslash tag" "$HD" "cat <<\\EOF${NL}x${NL}EOF" deny
api_case "heredoc: dash form, lowercase tag" "$HD" "cat <<-end${NL}x${NL}end" deny
api_case "heredoc: here-string allowed" "$HD" 'cat <<< "text"' allow
# shellcheck disable=SC2016
api_case "heredoc: numeric shift allowed" "$HD" 'echo $((1 << 3))' allow
api_case "heredoc: no operator allowed" "$HD" 'cat file' allow

# Denial text (#1200): each blocking hook names the path an agent takes
# instead. reason_case <name> <script> <command> <has|lacks> <text>
# checks the deny's permissionDecisionReason for a fixed substring.
reason_case() {
  local name="$1" script="$2" cmd="$3" mode="$4" text="$5"
  local payload out reason ok=false
  payload=$(jq -n --arg cmd "$cmd" --arg cwd "$ROOT" \
    '{tool_input: {command: $cmd, cwd: $cwd}, cwd: $cwd}')
  out=$(printf '%s' "$payload" \
    | PATH="$CLEAN_PATH" bash "$SCRIPTS/$script" 2>&1) || true
  reason=$(printf '%s' "$out" \
    | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null) || reason=""
  total=$((total + 1))
  if [ -n "$reason" ]; then
    case "$mode" in
    has) case "$reason" in *"$text"*) ok=true ;; esac ;;
    lacks) case "$reason" in *"$text"*) ;; *) ok=true ;; esac ;;
    esac
  fi
  if [ "$ok" = true ]; then
    echo "PASS [text] $name"
    pass=$((pass + 1))
  else
    echo "FAIL [text] $name — reason must $mode: $text"
    printf '%s\n' "${reason:-$out}" | head -5 | sed 's/^/       /'
    fail=$((fail + 1))
  fi
}

reason_case "agent-merge: merges go through vrg-submit-pr's auto-merge" \
  block-agent-merge.sh 'gh pr merge 5' has \
  "A PR merges only through \`vrg-submit-pr\`, which opens it with auto-merge on"
reason_case "agent-merge: agents never approve" \
  block-agent-merge.sh 'gh pr review 5 --approve' has \
  'an agent never approves any PR'
reason_case "agent-merge: no longer a human-only merge" \
  block-agent-merge.sh 'gh pr merge 5' lacks 'Merging is a human action'
reason_case "agent-merge: no longer hands the URL to the human" \
  block-agent-merge.sh 'gh pr merge 5' lacks 'Hand the PR URL to the human'
reason_case "raw-pr-create: points at vrg-submit-pr" \
  block-raw-gh-pr-create.sh 'gh pr create --title x' has \
  'Use vrg-submit-pr instead'

echo "----------------------------------------"
echo "command-matchers: $pass passed, $fail failed, $total total"
[ "$fail" -eq 0 ]
