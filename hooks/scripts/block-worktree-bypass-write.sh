#!/usr/bin/env bash
# block-worktree-bypass-write.sh — PreToolUse hook for Write|Edit.
#
# Blocks file modifications to the main worktree when the parallel-AI-agent
# worktree convention is active. Forces agents to write to their assigned
# .worktrees/<name>/ subdirectory instead. The one exception is the
# main clone's ignored build/ scratch directory, which holds agent
# scratch and, under build/.vergil-state/, the private state directories
# the paad review doctrine defines (design-review, issue-implement,
# upstream-report, operational).
#
# Gated on managed-repo detection (#87): no-op in repos that lack
# vergil.toml (see hooks/scripts/lib/managed-repo-check.sh), with
# exceptions that apply everywhere: a relative target path is denied;
# without python3 every Write and Edit is denied; and a write whose path
# python3 cannot normalise is denied. In a managed repo whose main
# worktree cannot be determined from its git common dir (one not named
# .git) every write is denied.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/lib/managed-repo-check.sh"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/lib/hook-input.sh"

hook_input_read gated
file_path=$(printf '%s' "$HOOK_INPUT" \
  | jq -r '.tool_input | objects | .file_path | strings')

# Write and Edit always carry a file_path. Without one the target cannot
# be checked, so the call fails closed (#776) — unless the payload's cwd
# (the only scope signal left) is outside a managed repo.
if [ -z "$file_path" ]; then
  hook_input_scope_dir
  if ! is_managed_repo "$HOOK_SCOPE_DIR"; then
    exit 0
  fi
  hook_input_fail_closed "the hook input has no tool_input.file_path string"
fi

# The target must be an absolute path with no control characters;
# anything else is denied. It is
# then normalised before any match: every `.`, `..` and symlink in it is
# resolved, for a new file as well as an existing one (os.path.realpath
# resolves the existing part of a path and normalises the rest).
deny_target() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}
# Checked on the raw JSON string, since command substitution drops
# trailing newlines from file_path.
path_has_cntrl=$(printf '%s' "$HOOK_INPUT" \
  | jq -r '.tool_input | objects | .file_path | strings | explode | any(. < 32 or . == 127)') \
  || path_has_cntrl=error
case "$path_has_cntrl" in
  false) ;;
  *)
    deny_target "The worktree write guard denies this target path: the path contains a control character."
    ;;
esac
case "$file_path" in
  *[[:cntrl:]]*)
    deny_target "The worktree write guard denies this target path: the path contains a control character."
    ;;
esac
case "$file_path" in
  /*) ;;
  *)
    deny_target "The worktree write guard denies the relative target path $file_path. Use an absolute path."
    ;;
esac
if ! command -v python3 >/dev/null 2>&1; then
  deny_target "The worktree write guard could not check the target path $file_path: python3 is not installed or not on PATH. The guard needs python3 to normalise every target path, so it denies every Write and Edit, in any repo, until python3 is available."
fi
# python3 runs isolated (-I: no PYTHON* environment, no user site), and
# its stderr is kept apart from the path it prints. The result must be a
# single absolute path.
py_err=$(mktemp) || deny_target "The worktree write guard could not create a temporary file to check the target path $file_path. The write cannot be checked, so it is denied."
trap 'rm -f "$py_err"' EXIT
if ! resolved=$(python3 -I -c "import os,sys; print(os.path.realpath(sys.argv[1]))" "$file_path" 2>"$py_err"); then
  deny_target "The worktree write guard could not normalise the target path $file_path: python3 failed ($(head -c 300 "$py_err")). The write cannot be checked, so it is denied."
fi
case "$resolved" in
  /*) ;;
  *) deny_target "The worktree write guard could not normalise the target path $file_path: python3 returned no absolute path. The write cannot be checked, so it is denied." ;;
esac
if [ "$(printf '%s\n' "$resolved" | wc -l)" -ne 1 ]; then
  deny_target "The worktree write guard could not normalise the target path $file_path: python3 returned more than one line. The write cannot be checked, so it is denied."
fi

# Find the nearest existing ancestor directory for the target file.
# Needed when the agent creates a file in a directory that doesn't exist yet.
check_dir=$(dirname "$resolved")
while [ -n "$check_dir" ] && [ "$check_dir" != "/" ] && [ ! -d "$check_dir" ]; do
  check_dir=$(dirname "$check_dir")
done

if [ -z "$check_dir" ] || [ "$check_dir" = "/" ]; then
  exit 0
fi

# Early exit for non-managed repos. The check is pure shell, with no
# further subprocess after the normalisation above.
if ! is_managed_repo "$check_dir"; then
  exit 0
fi

# From here we know the file is inside a managed repo. Resolve the git
# repo root and check the worktree convention.
toplevel=$(git -C "$check_dir" rev-parse --show-toplevel 2>/dev/null || echo "")
if [ -z "$toplevel" ]; then
  # A path in a managed repo with no work tree is inside a git directory
  # (the main .git/ or a worktree's .git/worktrees/<name>/, which hold
  # hooks and config) or git failed. The write cannot be checked, so it
  # is denied (#1530).
  deny_target "The worktree write guard denies $file_path: git reports no work tree there (the path is inside a git directory, or git failed), so the write cannot be checked. Never write into a git directory."
fi

# Find the main repo root. In a worktree, --show-toplevel returns the
# worktree's own root. --git-common-dir points at the shared git dir.
# Its parent is the main repo root only when the dir is named .git.
# A separate git dir, a bare repo's dir or a failed rev-parse gives no
# reliable main root, so the write is denied rather than guessed at.
git_common=$(git -C "$check_dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "")
if [ -z "$git_common" ] || [ "${git_common##*/}" != .git ]; then
  deny_target "The worktree write guard could not determine the main worktree of this repository (its git common dir is not a .git directory). The write cannot be checked, so it is denied."
fi
main_root=$(dirname "$git_common")

# Has this repo adopted the worktree convention? Signal: a line reading
# exactly `.worktrees/` in the repo-root .gitignore.
if ! [ -f "$main_root/.gitignore" ] || ! grep -qxF '.worktrees/' "$main_root/.gitignore" 2>/dev/null; then
  exit 0
fi

# The worktree convention is active. The file must be inside a worktree,
# or inside the main clone's build/. The convention keeps the main
# worktree read-only for source and allows ignored scratch in its build/
# (build/.vergil-state/ is the agent-state namespace there); build/ is
# the only main-worktree path this hook allows. The match is on the
# normalised path, so a `..` or a symlink that leads out of build/ is
# matched where it leads, and a build/ that is itself a symlink never
# matches. A target under build/ is allowed only when git reports it
# ignored, from any ignore source git reads; a target git does not
# report ignored, such as a file tracked there, is source like any
# other. Any other git result, a failure included, denies.
case "$resolved" in
  "$main_root"/.worktrees/*)
    # A worktree's own .git is its gitfile pointer (`gitdir: ...`);
    # rewriting it would redirect the worktree's git directory outside
    # the guard's view. Never writable, even inside an allowed worktree
    # (#1693). Only the .git directly under the worktree root counts,
    # not a nested one. The match is on the normalised path, so a link
    # to it is matched where it leads.
    wt_rel=${resolved#"$main_root"/.worktrees/}
    case "${wt_rel#*/}" in
      .git|.git/*)
        deny_target "The worktree write guard denies $file_path: it is a worktree's own .git (its gitfile pointer or git directory), and writing it could redirect the worktree's git directory. Never write a worktree's .git."
        ;;
    esac
    exit 0
    ;;
  "$main_root"/build/*)
    if ci_out=$(git -C "$main_root" check-ignore -q -- "$resolved" 2>&1); then
      exit 0
    else
      ci_rc=$?
    fi
    if [ "$ci_rc" -eq 1 ]; then
      deny_target "The worktree write guard denies $file_path: it is under the main clone's build/, but git does not report it ignored. Only ignored scratch in build/ may be written; write to your assigned worktree instead."
    fi
    deny_target "The worktree write guard could not check $file_path: git check-ignore failed with exit $ci_rc ($(printf '%s' "$ci_out" | head -c 300)). The write cannot be checked, so it is denied."
    ;;
  *)
    jq -n --arg path "$file_path" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: ("File writes must target a worktree under .worktrees/<name>/ per the worktree convention. You are attempting to write to \($path), which is in the main worktree. Use the absolute path to your assigned worktree instead.\n\nSee docs/specs/worktree-convention.md in vergil-tooling for the full convention.")
      }
    }'
    exit 0
    ;;
esac
