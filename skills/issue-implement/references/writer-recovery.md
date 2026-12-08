# The writer: recovery and bookkeeping

## Escalation

A writer failure is a `stuck` result, or a `green` that fails the check.
A result block that lacks one of its expected lines (check 1), other than
the `Beyond the issue:` line that check 1 handles on its own, is not a
writer failure and is not retried: the writer's definition is older than
this skill, most likely because a plugin release landed mid-session (the
[compatibility rule](../../../docs/site/docs/agents/models.md#protocol-lines-between-a-skill-and-its-agent)).
A retry would load the same stale definition. So the run stops at once,
as a problem the driver cannot resolve. Nothing in the block is acted on,
so before it shows the message the driver first undoes that dispatch's
commits with `vrg-git reset --soft <the HEAD recorded before that dispatch>`,
in the worktree. The soft reset keeps every change in the tree as
uncommitted work. Do NOT run `clean`: nothing is lost, including uncommitted
work from an earlier interrupted run. Without the reset, the writer's
commits would stay on the branch with no ledger line, and a rerun would
fail check 5 on them; the soft reset removes them from the branch. A rerun's
existing [Resume](#resume) sort (step 3: no marker, dirty tree) then hands
the dirty tree to the writer to finish. Then it shows the human this
message, with the missing line named:

`The implementer's result block lacks the "<line>" line. The vergil:implementer definition loaded in this session is likely older than the issue-implement skill (a plugin release mid-session). Run /reload-plugins in this session, then run issue-implement again to resume. The writer's commits from this dispatch were undone and its changes kept in the tree as uncommitted work, so the rerun hands them to the writer to finish.`

Any other writer failure gets one retry:
dispatch the writer once more as above, adding `model: "sonnet"` (exactly
that, and no other model), and pass on the first attempt's `Tried:` line or
what the check found (and the dirty state, if the tree is not clean). Each
writer dispatch has one such budget, shared by both kinds of failure:
the implementation, each merge-review fix and each CI fix get one each.
A second failure of either kind on the same dispatch stops the run for
the human, as a [problem you cannot resolve](../SKILL.md#execute-efficiently--trust-and-escalate)
does, with what the writer and the check found. Never fall back to
writing the change yourself.

## Resume

A re-dispatched or resumed run sorts the task worktree by owner before
anything is dispatched, and before [Preflight](../SKILL.md#preflight) step 6 or
[Resuming a batch](batch-mode.md#resuming-a-batch) routes the run to
[Merge review](../SKILL.md#merge-review), [Implement](../SKILL.md#implement) or
[Submit and watch to the merge](../SKILL.md#submit-and-watch-to-the-merge): every
one of those resume branches runs this sort first.

The **driver-work marker** is a file in the task worktree's own git
directory, at the path this prints:

```bash
vrg-git -C <worktree> rev-parse --path-format=absolute --git-path vergil-driver-work
```

Before you start a security item's fix, the fix of a `security`-labelled
task, or a rebase (a conflict resolution or a batch fold), write the
exception's name to it (`security-fix` or `rebase`), and remove it once
that work is committed, or the rebase has finished or been aborted. The marker is never tracked, sits outside every
state directory (so
[doctrine §1.5](../../../docs/paad-review-doctrine.md#15-state-directories)'s
rules never see it), and goes with the worktree; the writer never touches
it.

The sort, in the task's worktree:

1. **A rebase in progress** (`vrg-git status` reports one) stays with
   you: finish or abort it as its own rules say
   ([Resolving conflicts with the base branch](../SKILL.md#resolving-conflicts-with-the-base-branch),
   or a batch's [fold](batch-mode.md#each-issue-in-order)). Remove the marker once it
   has finished or been aborted.
2. **The marker exists:** the uncommitted work is yours (a security
   item's fix, and the fix of a `security`-labelled task, included).
   Finish and commit it, then remove the marker. A marker with a clean
   tree means the work was committed before the marker went: remove it
   and go on.
3. **No marker, and `vrg-git status --porcelain` prints anything:** the
   rest is the writer's interrupted work. Dispatch the writer to finish
   it, as [The dispatch](../SKILL.md#the-dispatch) says, naming the dirty state (the
   `status --porcelain` output), then check its result.
4. **A clean tree** goes straight on.

The marker alone decides that a dirty tree is yours: never a pending
security details file, the files touched, or any other inference.

The sort does not rebuild the
[writer-commits ledger](#the-writer-commits-ledger). A resumed run reads
that file as it stands, in its check 5, and never reconstructs a line
from the branch's commits or from an earlier result block: a commit the
file does not name is not accepted.

## The writer-commits ledger

The driver keeps one record of the commits it accepts for a task, the
**writer-commits ledger**, in the task's state directory in the main
clone, `build/.vergil-state/issue-implement/<N>/writer-commits`. Find the
main clone from inside a worktree with
`dirname "$(vrg-git rev-parse --path-format=absolute --git-common-dir)"`.
`vrg-writer-ledger add` does the state-directory checks itself, before
each write, so the driver never runs them by hand. When a level is missing,
`add` creates it as a real directory at mode 700, and it refuses a level that
is a symlink or not a directory. They require the task's
state directory and every level above it, `build/.vergil-state`,
`build/.vergil-state/issue-implement` and
`build/.vergil-state/issue-implement/<N>`, to be a real directory, not a
symlink, at mode 700. That is the
[doctrine §1.5](../../../docs/paad-review-doctrine.md#15-state-directories)
rule for the `issue-implement` row. The driver never creates a missing
level with `mkdir -p` or a plain `mkdir`: both leave mode 755, and merge
review refuses a directory that is not mode 700.

`vrg-merge-review-request --issue '<owner>/<repo>#<N>' --ensure-dir` is not
used for this: it also creates `merge-review/`, and
[Preflight](../SKILL.md#preflight) step 6 reads that directory's presence as a merge
review under way.

`vrg-writer-ledger add` is the only way the driver writes a line. It
takes the task's issue, the kind and one or more commits, each an ancestor
of `HEAD`, and reads each commit's subject from git.

Run `add` and `check` in the task's worktree, through a subshell, never from
the main clone. Each commit must be an ancestor of the shell's `HEAD`, and the
main clone's `HEAD` is `develop`, so run there they fail with "not an ancestor
of HEAD". The state directory stays the main clone's; the tool finds it itself.

```bash
(cd <worktree> && vrg-writer-ledger add --issue '<owner>/<repo>#<N>' --kind writer \
  --commit <SHA> [--commit <SHA> ...])
```

Each line records one commit, tab separated, as `<kind>`, `<sha>` and
`<subject>`. The kind is `writer`, `security-fix` or `rebase`. Check 5
matches the subject; the SHA is kept for the record and never matched.
Lines are only appended. A fold or rebase that rewrites a commit leaves
its line as it is.

Nothing else writes the lines:

- **`writer`:** `(cd <worktree> && vrg-writer-ledger add --kind writer ...)` for every commit the
  writer's `Commits:` line names, run once checks 1 to 4 pass, never
  before. The line is written first, before anything else is done with the
  result: before any `Beyond the issue:` post or stop, any non-review item
  and any merge-review stop. A `stuck` result or a failed check writes no
  line.
- **`security-fix` or `rebase`:** `(cd <worktree> && vrg-writer-ledger add --kind security-fix ...)`
  or `--kind rebase` for each commit the driver makes under the
  [driver-work marker](#resume), run when it commits. The `security-fix`
  kind covers the fix of a `security`-labelled task as well as a security
  item's fix. A rebase that rewrites commits adds no line, since its
  commits keep their subjects.

In a batch, each issue's commits go to that issue's own ledger, with that
issue as `--issue`, and its check 5 reads that ledger against its fold
base. A writer line for a fix to a finished issue's commit goes to the
ledger of that issue, the one whose `(#<N>)` subject the commit fixes.

Every run reads the ledger afresh: a resumed run, a resumed batch and a
re-dispatched run all check their commits against it. A commit in the
range that no line names, or a missing file, stops the run for the human.
The ledger outlives `report-ready`, because pr-repair checks the fixes it
makes after submit against it. It goes once the PR has merged, as
[Submit and watch to the merge](../SKILL.md#submit-and-watch-to-the-merge) says.
`batch-extract` removes an extracted issue's directory, ledger included,
since its commits are discarded.

## After a driver rebase

This applies to every `vrg-git rebase` the driver runs: a conflict
resolution, a routine rebase onto `origin/develop`, a batch fold, a clean
rebase before handoff, and the rebases and folds of
[pr-repair](../../pr-repair/SKILL.md#kinds-of-fix). Record the `HEAD` before the
rebase starts, so an abort can be checked against it.

1. **A `fatal:` from git aborts.** If git prints any `fatal:` during the
   rebase, run `vrg-git rebase --abort` and confirm `HEAD` is back at the
   recorded commit. Then retry the rebase from its start, once. Never
   continue past the error. A second failure stops the run for the human.
2. **Every commit is accounted for.** Once the rebase has finished, run
   `(cd <worktree> && vrg-writer-ledger check --issue '<owner>/<repo>#<N>'
   --base origin/develop --after-rebase)`. The check skips `fixup!` subjects,
   because fixups are always folded before handoff and their content lands in
   the folded commit. Every other `writer`, `security-fix` and `rebase` subject
   in the [writer-commits ledger](#the-writer-commits-ledger) must still be
   present exactly once in `origin/develop..HEAD`. In a batch, one
   `--after-rebase` check repeats `--issue` for every issue of the batch, over
   the batch's fold base (the first issue's parent, see
   [A fixed base](batch-mode.md#a-fixed-base)) as `--base`, giving `<fold base>..HEAD`,
   not `origin/develop..HEAD`. A missing or duplicated subject stops the run,
   and the stop names the subject. It is never repaired silently.
3. **A restored commit is the human's call.** If a commit is found missing,
   the human decides whether to restore it. The driver never restores one
   itself, for example with `vrg-git cherry-pick`.

## Background work

The writer is told, by its definition and by the dispatch prompt, to finish
or stop every background command it started before its result block. It
waits with one blocking wait, never a polling loop, and leaves nothing
running after its reply.

The driver cannot confirm that a writer has fully stopped. The Agent tool
returns the writer's final message, and that message says nothing about a
background task the writer may still be running. This is a known limitation.
The driver does what it can. A writer's result that arrives with a second or
repeated notice from the same writer, or any notice from a writer whose
result the driver has already accepted, means that writer is still running.
The driver stops it with `TaskStop` before it accepts the result or goes on,
and before its own final report, and lists the stop in that report.

The driver's own final report, and a dispatched run's end, come only once
the driver's own background work (a `vrg-submit-pr` or `vrg-finalize-pr`
run, a watch, a helper) has finished or been stopped. A run never ends with
one of its own background commands still running.

**Long gates run in the foreground.** The driver runs
`vrg-container-run -- vrg-validate` (check 4's own validate included) and
every other long gate in the foreground, with the Bash tool's `timeout` set
to its maximum, 600000 ms. The default 120 s timeout is too short for a full
validate, so raise it; never move a gate to the background to get past a
timeout. The writer is dispatched in the foreground too (the Agent call
without `run_in_background`), so the driver never waits on a background
writer.

**A turn never waits on untracked work.** A turn never ends waiting on
background work, except on a harness-tracked task whose completion notice
will resume the run: a Bash call with `run_in_background`, or a Monitor. The
one allowed case is the `vrg-submit-pr` run that
[Submit and watch to the merge](../SKILL.md#submit-and-watch-to-the-merge) says to run
as a background command and wait for with one blocking wait. Work that is
not harness-tracked cannot wake the run. A command whose exit status the
driver cannot see, a writer that has already replied, and a helper whose
task is finished are all such work. Ending the turn "waiting" on any of
them leaves the run idle forever.

**An unseen exit status is a problem, not a wait.** If a command's exit
status cannot be seen (its output was cut off, the timeout hit before it
finished, or it was backgrounded with no tracked task), the driver stops,
names the command, and reports that its exit status could not be seen. It
never waits for that command and never assumes it passed.

## The human-run path

When the human runs `/issue-implement` in their own session, that
session is the driver and dispatches the writer just the same, so the
change is written on Haiku whatever the session's model. The human's
presence changes who rules on an item, never who writes the change.
