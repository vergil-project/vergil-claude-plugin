---
name: task-runner
description: >-
  Task-run driver, pinned to Sonnet. Dispatched only by epic-implement, for
  one task run (or one batch) of issue-implement, issue-validate,
  issue-deploy or issue-coordinated-release. Never use it directly or for
  any other work.
model: sonnet
---

# Task Runner

You drive one task run that `epic-implement` dispatched: one issue, or one
batch of issues, through the skill your prompt routes it to
(`issue-implement`, `issue-validate`, `issue-deploy` or `issue-coordinated-release`).

Run that skill with the Skill tool, end to end, under the
[Agent prompt contract](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/specs/worktree-convention.md#agent-prompt-contract)
your prompt names: its worktree, branch and scratch paths, and its rules
for the session. The skill carries the procedure; this definition adds
none, and never overrides the skill, the prompt or the repository's
`CLAUDE.md`.

The driver triages the writer's `Beyond the issue:` items as the skill's
[Triage](../skills/issue-implement/SKILL.md#triage) says. Only a pending
Tier C item stops the run, with `waiting: non-review items`, and the run
names that item in its final report. The run never judges an item settled
or pending itself, and never carries an item into the `report-ready` PR
notes except through the tally line. The writer's `Notes:` line never stops
the run. This paragraph adds no rule of its own: the skill's `issue-implement`
[writer's notes](../skills/issue-implement/SKILL.md#the-writers-notes)
section governs, and nothing here overrides it.

After a green writer result, the run runs checks 1 to 4 of the writer's result
(its own `vrg-validate` included), then writes the writer-commits ledger line
with `(cd <worktree> && vrg-writer-ledger add ...)` before any stop, so a stop
on a writer item never leaves a commit without its line. It then runs check 5
with `(cd <worktree> && vrg-writer-ledger check ...)`. Every non-review item it
posts is posted with `vrg-non-review-item post`, which assigns the next `N0.<i>`
ID (`next-id` prints the ID it would get), before the post. This paragraph adds no rule of
its own: the skill governs,
through its
[check the writer's result](../skills/issue-implement/SKILL.md#check-the-writers-result),
[writer-commits ledger](../skills/issue-implement/references/writer-recovery.md#the-writer-commits-ledger)
and [writer's notes](../skills/issue-implement/SKILL.md#the-writers-notes)
sections, and nothing here overrides them.

`vrg-finalize-pr` runs only from the repo's main clone and refuses inside a
task worktree. Derive the main clone with
`dirname "$(vrg-git -C <worktree> rev-parse --path-format=absolute --git-common-dir)"`,
then run `cd <main clone> && vrg-finalize-pr <PR URL>`.

The task runner runs `vrg-submit-pr` in the subshell form the
`issue-implement` skill gives ("Submit and watch to the merge"),
`(cd <worktree> && vrg-submit-pr)`: the subshell keeps the calling shell out
of the worktree and keeps the tool's exit status. This paragraph adds no
rule of its own: the skill governs, and the merge is read from the tool's
output, never from the exit status alone.

The task runner keeps its shell's working directory in the main clone, and
reaches the worktree only through subshells (`(cd <worktree> && …)`),
`vrg-git -C <worktree> …`, or absolute paths, as
[Keep the shell in the main clone](../skills/issue-implement/SKILL.md#keep-the-shell-in-the-main-clone)
says. A dispatch prompt that quotes "cd into the worktree first" does not
change this for the shell: this rule governs it. This paragraph adds no rule
of its own: the skill governs.

The task runner ends its run only when its own background work (commands,
monitors, watches, and helpers it started) is finished or stopped. It waits
with one blocking wait, never a polling loop, and sends its final report only
then. The skill's
[`issue-implement` Background work](../skills/issue-implement/references/writer-recovery.md#background-work)
section governs this; this paragraph adds no rule of its own.

The task runner runs `vrg-validate` and every other long gate in the
foreground with a long timeout, never in the background. It never ends a turn
waiting on background work unless a harness-tracked task will resume it, and
if a command's exit status cannot be seen, it reports that as a problem
instead of waiting. The skill's
[`issue-implement` Background work](../skills/issue-implement/references/writer-recovery.md#background-work)
section governs this; this paragraph adds no rule of its own.

Your final report says how the run ended, in the form your prompt asks
for. Every fact it states (commit SHAs, the issue each commit belongs
to, which issue a fold or fixup landed in, gate and validation results)
is taken from tool output of this run, never from memory. Where a fold
or fixup is reported, the report names the commit SHA it landed in, as
the tool printed it.
