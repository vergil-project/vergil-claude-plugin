# Batch mode — a list of issues

Given more than one issue, implement them as one **batch**: one worktree,
one branch, one commit per issue in the listed order, and one PR that
closes them all. Each issue still gets its own validation and its own
merge review. Everything above holds for each issue unless this section
says otherwise. A single issue never runs in batch mode.

## What to batch

A batch is how work that must ship together is released. The unit of
release is the **release group**: the tasks of one epic that go out in
one PR, recorded with `vrg-release-group` (`vrg-release-group list
--epic <ref>` reads them). A batch is how a group is released, not an
optional saving.

The tooling enforces the **hard rules** and refuses a batch that breaks
one, at `batch-start`, at report-ready and at submit: every issue is in
this repo, has the same parent epic (a finite epic or the repo's ad-hoc
epic, never an operations epic), is not operational, is not directly
Blocked-by an open deployment task, and was opened by a trusted author,
and the batch has 2 to 20 issues. The ceiling of 20 is a high safety
limit that refuses only a runaway list.

The rules that follow are the batch's own, and they bind every batch:

- **Whole groups.** A PR that holds any member of a release group holds
  every member of it. A single-issue PR of a grouped task is refused.
- **Group order.** Members of a group appear in the batch in the group's
  build order. A Blocked-by between two members of one group is satisfied
  by commit order.
- **Order.** Respect any Blocked-by links between the listed issues, then
  the plan's order. This matters most for a list the human hands you
  directly.
- **Over-batching.** A batch may take other runnable tasks and groups
  along. Over-batching is allowed.
- **Security.** A security-labelled issue may be batched. A security
  finding is a [batch stop](#batch-stops), `batch-extract` refuses while a
  `security-*.md` details file is under the issue, and public text names
  security items only as counts.
- **Documentation review.** Never batch a documentation review, whose
  sweep may end with
  [no change at all](side-paths.md#a-documentation-review-that-changes-nothing).

When a list the human gave you holds part of a release group, breaks the
order rule or breaks the documentation-review rule, say which and ask
before starting; never drop, add or reorder an issue yourself.

## Starting a batch

1. Run Preflight step 1 once, then steps 2–5 on **every** listed issue,
   the trusted body read included. Then run step 6's batch-marker check
   on each issue: an existing marker means
   [Resuming a batch](#resuming-a-batch). An issue with no marker also
   fails if a single-issue run of it is under way: step 6's merge-review
   directory exists for it, `vrg-git worktree list` shows a worktree on
   a `feature/<N>-` branch for it, or it is the last issue of a collapsed
   batch ([Finding its worktree](#a-batch-left-with-one-issue) finds its
   batch worktree). If any issue fails, start nothing:
   report every failure and stop. So a list that names an ops issue is
   refused here, at step 4, before `batch-start` and before any work.
2. From the repo root (the main clone), fetch and start the batch, naming
   the issues in order:

   ```bash
   vrg-git fetch origin
   vrg-pr-workflow batch-start --issue <N1> --issue <N2> …
   ```

   It runs the hard rules, then writes each member's batch marker
   (`build/.vergil-state/issue-implement/<N>/batch`): the ordered list and
   `base_sha`, the `origin/develop` commit now. It prints
   `{"ok": true, "resumed": <bool>, "issues": […], "base_sha": "<sha>"}`.
   On a refusal, show its output and stop; it wrote nothing. `"resumed":
   true` means the members already hold a marker for exactly this list:
   go to [Resuming a batch](#resuming-a-batch).
3. Instead of Preflight step 7, create the one batch worktree at
   `base_sha`, from the repo root, named for the first issue
   (2–4 token kebab slug after `batch-`), and work in it, through
   [Keep the shell in the main clone](../SKILL.md#keep-the-shell-in-the-main-clone):

   ```bash
   vrg-git worktree add -b feature/<N1>-batch-<slug> .worktrees/issue-<N1>-batch-<slug> <base_sha>
   ```

## A fixed base

A batch is built on the `base_sha` it started from, and a moved `develop`
does not change that: nothing rebases it as it goes. A finished issue's
commit is rewritten only by a
[fix to a finished issue](#a-fix-to-a-finished-issue) or by a
[clean rebase before handoff](#a-clean-rebase-before-handoff), each with
its re-review. [Resolving conflicts with the base branch](../SKILL.md#resolving-conflicts-with-the-base-branch)
does not apply to a batch. A conflict with a moved `develop` that the
batch has not rebased onto surfaces once the PR is submitted (submit
does not rebase) and is resolved by `pr-repair`. The **previous issue's
commit** of the first issue is `base_sha` (the parent of its own commit
once the branch has been rebased); of every later issue it is the
one folded commit of the issue just before it in the list. It is the
issue's fold base and its merge-review base.

## Each issue, in order

1. **Implement it** by dispatching the writer for this issue, as
   [The writer](../SKILL.md#the-writer) says (`description: "Write
   <owner>/<repo>#<N>"`, this issue's ref). Its first commit is a plain
   `vrg-commit` whose subject ends in a space and the issue's ref, for
   example
   `--message "raise the package-index timeout to one hour (#4148)"`.
   Every later commit for the issue is `vrg-commit --fixup <its first
   commit>`, never a plain `vrg-commit`.
2. **Validate** to green on the committed branch: the writer runs
   `vrg-container-run -- vrg-validate`, then you
   [check its result](../SKILL.md#check-the-writers-result), your own green
   `vrg-validate` included, against the previous issue's commit. A commit
   shape that breaks the fixup convention fails the check and goes back
   to the writer by its [escalation](writer-recovery.md#escalation). The stack is
   cumulative, so this validates the batch up to this issue.
3. **Merge-review it** as [Merge review](../SKILL.md#merge-review) says, on this
   issue alone (`--issue` this issue's ref). The `merge-review` skill's
   [In a batch](../../merge-review/references/in-a-batch.md#in-a-batch) section reads the
   marker with `batch-show`, diffs against the previous issue's commit,
   and commits only as fixups of the issue's first commit; it never folds.
   Its outcome table applies per issue: `stopped: request <id>`,
   `waiting: non-review items` and `error` end the run, and running this
   skill again resumes the batch at this issue. `fatal` ends the run: tell
   the human, and do nothing more to the batch until they rule on it as a
   [batch stop](#batch-stops). When the run leaves a `--fixup` of this
   issue's commit while later issues' commits sit on the branch, fold it
   at once instead of at step 4: write the [driver-work marker](writer-recovery.md#resume)
   (`rebase`) first, run `vrg-git rebase -i --autosquash <the previous
   issue's commit>`, check the issue is still one commit and every later
   issue keeps its one commit, then remove the marker. The fold is checked
   as [After a driver rebase](writer-recovery.md#after-a-driver-rebase) says. A conflict is
   `vrg-git rebase --abort` and a [batch stop](#batch-stops). Then validate
   to green, and resume the merge review: its `B1` stop (the fix base was
   rebased) is ruled `restart`, a fresh review of the new `HEAD`.
4. **Fold it** once its merge review has ended `eligible` or
   `not-eligible`. Fold onto the previous issue's commit, then check the
   result. The fold is a rebase, so it is yours: write the
   [driver-work marker](writer-recovery.md#resume) (`rebase`) first, and remove it once the
   rebase has finished or been aborted. The fold is checked as
   [After a driver rebase](writer-recovery.md#after-a-driver-rebase) says.

   ```bash
   vrg-git rebase -i --autosquash <previous issue's commit>
   vrg-git log --format='%H %s' <previous issue's commit>..HEAD
   ```

   The fold must leave **exactly one commit** for the issue, its subject
   ending in a space and `(#<N>)`. A conflict is `vrg-git rebase --abort`
   and a [batch stop](#batch-stops). If the rebase fails without a conflict,
   or the check fails, show the human what you saw and stop with an
   `error`. A report of a fold names the issue and the commit SHA the
   fixup landed in, read from that log output, never from memory.
5. **Move on** to the next issue, on top of this commit.

An issue is **finished** only when its merge review has closed (its
closing merge-review comment, carrying the eligibility line, is on the
issue from a trusted author) and its commit is folded. The commit's shape
alone never counts. A finished issue stays finished until a rewrite of
its commit or of an earlier one voids its review: see
[A fix to a finished issue](#a-fix-to-a-finished-issue).

## A fix to a finished issue

A fix to a finished issue's commit while the batch is running (a later
issue shows the earlier one is wrong, or a ruling asks for it) is folded
into that commit, never added as a commit of its own:

1. Find the issue's commit: the commit in `origin/develop..HEAD` whose
   subject ends in a space and `(#<N>)`.
2. Have the writer make the fix as `vrg-commit --fixup <that commit's
   SHA>` (name the SHA in its prompt), validated to green and
   [checked](../SKILL.md#check-the-writers-result) as any writer result.
3. Fold it onto the issue's own parent, with the
   [driver-work marker](writer-recovery.md#resume) (`rebase`) written first and removed
   once the rebase has finished or been aborted. The fold is checked as
   [After a driver rebase](writer-recovery.md#after-a-driver-rebase) says:

   ```bash
   vrg-git rebase -i --autosquash <the previous issue's commit>
   ```

   The issue must still be one commit, and every issue after it must keep
   its one commit, in order. If the rebase conflicts with a later
   issue's commit, run `vrg-git rebase --abort`: it is a
   [batch stop](#batch-stops) (a collision with a later issue). A report
   of this fold names the issue and the commit SHA the fixup landed in,
   read from the `vrg-git log --format='%H %s'` output or from
   `vrg-pr-workflow batch-gates --json` (step 5), never from memory.
4. The rewrite voids the review of **that issue and every later one**:
   each record covers its own commit alone, but the gate reads the batch
   as a chain (a record counts only if posted at or after the review of
   the commit before it), so the rewritten commit's own record no longer
   matches, and each later record, though it still matches its own
   commit, predates the new review and is out of date. Merge-review each
   of them again, in order, as
   [Each issue, in order](#each-issue-in-order) step 3 says (each issue's
   `--issue` its own ref), and validate to green before each, then fold
   any fixups those reviews leave, as step 4 says, or at once as step 3
   says where later issues' commits sit on the branch.
5. Run `vrg-pr-workflow batch-gates --json` in the batch worktree. It
   reports every batch commit as covered or not, with the reason. It
   writes nothing, and exits 0 only when every commit is covered. Hand off
   only when it does.

A rewrite is never left without its re-review: `report-ready` and
`vrg-submit-pr` refuse a commit whose record no longer matches.

## A clean rebase before handoff

Before handoff, the batch branch may be rebased onto `origin/develop`
when `develop` has moved, provided the rebase is **clean** (it stops on no
conflict). A clean rebase changes no commit's own diff, so it voids no
merge-review record and leaves the batch markers as they are:

```bash
vrg-git fetch origin
vrg-git rebase origin/develop
```

Write the [driver-work marker](writer-recovery.md#resume) (`rebase`) before it and remove it
once the rebase has finished or been aborted. The rebase is checked as
[After a driver rebase](writer-recovery.md#after-a-driver-rebase) says. Then run
`vrg-container-run -- vrg-validate` to green, and
`vrg-pr-workflow batch-gates --json`: it must still report every finished
commit covered. A failure to fix is the writer's, as
[The writer](../SKILL.md#the-writer) says, and it is a fix to a finished issue's
commit if it changes one (see above). If the branch was pushed, it has no
open PR yet, so `vrg-git push --force-with-lease` is allowed. **A rebase that conflicts is a batch stop**: run
`vrg-git rebase --abort`, then list it under `Awaiting a ruling` as
[Batch stops](#batch-stops) says. Never resolve a batch's conflict
yourself.

## Resuming a batch

A batch already exists when `batch-start` printed `"resumed": true`,
Preflight step 6 found a member's marker, or the batch worktree is
present while its issues still hold markers (one whose issues hold none
is a collapsed batch: see
[A batch left with one issue](#a-batch-left-with-one-issue)). Then:

1. Read the list and `base_sha` with `vrg-pr-workflow batch-show --issue
   <N>` from the main clone. Work that list, never one held in memory or
   in your prompt: an extraction may have shortened it. If your prompt's
   list differs from it, say so and stop.
2. Locate the existing batch worktree, without `cd`ing into it: the one
   `vrg-git worktree list` shows on a `feature/<M>-batch-<slug>` branch,
   `<M>` the batch's first issue when it started (the name stays when that
   issue is later extracted). Work in it through
   [Keep the shell in the main clone](../SKILL.md#keep-the-shell-in-the-main-clone). If
   there is none, or more than one could be it, stop and ask the human.
3. Run [The writer](../SKILL.md#the-writer)'s [Resume](writer-recovery.md#resume) sort in it, before
   anything is dispatched and before the run routes on.
4. Continue at the first issue in the list that is not finished. With a
   `merge-review/` directory, resume its merge review from the state the
   directory holds (the skill works out where it stands); with none, from
   the start of its review, finishing and validating its work first (any
   uncommitted work a stale-definition stop left in the tree is part of
   that, and the Resume sort in step 3 hands it to the writer). A
   closed review with its commit not yet folded goes straight to the
   fold. If any later issue already has a commit on the branch, stop and
   ask the human.

Carry out any non-review rulings your prompt gives first, as
[Merge review](../SKILL.md#merge-review) says: a batch stop ends
`waiting: non-review items`, so a run re-dispatched with its ruling goes
on with the batch.

## Batch stops

Stop at an issue boundary, without rewriting a finished issue's commit
other than through [a fix to it](#a-fix-to-a-finished-issue) with its
re-review, when the issue you are on:

- proves bigger than it looked (needs design, or would need splitting);
- surfaces a security finding (it goes through the normal security path,
  [doctrine §1.6](../../../docs/paad-review-doctrine.md#16-security-findings));
- turns out to depend on work outside its release group being merged or
  deployed first (a dependency on another member of its own group is
  satisfied by commit order, so it is no reason to stop);
- collides with an earlier batch issue in a way that would need that
  issue's commit reworked, or whose fold into an earlier commit, or whose
  rebase onto `origin/develop`, conflicts.

A batch stop is a **non-review item**
([doctrine §1.7](../../../docs/paad-review-doctrine.md#17-creating-issues)),
posted on the stopped issue under the same timing rule as any other. List
it under `Awaiting a ruling`, marked as a batch stop, naming the issue,
the reason and the choices: **extract** it, **continue** with it, **hand
off what is done**, or **unbatch**. The run ends
`waiting: non-review items`. The ruling arrives as any non-review ruling
does: from the human in the session, or in `epic-implement`'s dispatch
prompt. Never take an issue out of the batch yourself. The choices, each
with the word its `Human ruling:` line records
([doctrine §1.7](../../../docs/paad-review-doctrine.md#17-creating-issues),
"Ruling lines"):

- **Extract** (`extract`): take the issue out as below; the human says
  whether the batch goes on with the rest or is handed off.
- **Continue** (`continue`): go on with the issue in the batch.
- **Hand off what is done** (`handoff`): extract the stopped issue and
  every issue after it, then [hand off](#handing-off-a-batch) the
  finished ones.
- **Unbatch** (`unbatch`): the batch's markers come off and no issue
  stays in it. Each whole group then starts afresh as a batch
  (`batch-start`, its members in the group's build order). The members'
  finished commits stay on the branch for the fresh batch, each
  merge-reviewed again: each record covers its own commit alone, and the
  chained gate counts it only if posted at or after the review of the
  commit before it. A group of one
  member goes to the single-issue path, since `batch-start` needs at
  least two issues, and each standalone task is left to its own PR. For
  each issue on the single-issue path:
  - it gets its own worktree `.worktrees/issue-<N>-<slug>` on
    `feature/<N>-<slug>` from `origin/develop`, and runs the ordinary
    single-issue path from [Preflight](../SKILL.md#preflight) step 7;
  - its finished batch commit may be cherry-picked onto that branch with
    `vrg-git cherry-pick <sha>` when it applies cleanly. The issue then
    gets a full merge review as a fresh review, since its old record does
    not carry over to the new base. A pick that conflicts is aborted with
    `vrg-git cherry-pick --abort`, and the issue is redone in its own
    worktree.

  The batch worktree and branch are removed under step 5 below, once
  every such issue's work is carried over or deliberately dropped.

In a batch that holds a release group, every choice moves whole groups
and standalone tasks, and the stop offers only what it can do that way:

- **Check first.** Before any reset, run
  `vrg-pr-workflow batch-extract --check --issue <N> [--issue <M> ...]`
  with the set the ruling would send out: the stopped issue for extract,
  the stopped issue and every issue after it for handoff, every issue for
  unbatch. It is read-only and prints `{"ok", "split", "remaining"}` as
  JSON, exiting 0 when ok and 1 otherwise. `batch-extract` repeats the
  check and refuses a split as a backstop, naming the group.
- **Extract, handoff and unbatch** are offered only when the check is ok.
  A stop that would split a group is never offered, whether the stopped
  task is grouped or standalone.
- **A group change** is the other way to act on a stop. Record it with
  `vrg-release-group set --epic <ref> --group <G> --member <ref>` (repeat
  `--member` for each member), or `vrg-release-group dissolve --epic <ref>
  --group <G>`, each with `--reason "<one line>"` and `--at-batch-stop`.
  `vrg-release-group list --epic <ref>` reads the groups. The group change
  is followed by the action the human rules.
- **No command adds an issue to a running batch.** So a group change at a
  batch stop that adds a member, a split included, is always followed by
  `unbatch`, never by joining the running batch.

The stop's reason names what was found (for example, the fourth member
depends on a feature planned later in the epic). The human rules the stop,
as at every batch stop. A group change needs no approval while the
membership is open, but once the batch has started any change stops for
the human, and its Reason line is required. Membership freezes at
report-ready. A change after that takes the PR back (`vrg-pr-workflow
unfreeze` before submit, closing the PR after it) and always stops for the
human.

The issues after the stopped one have no work yet, so an extraction only
ever discards the work of the stopped issue. Resetting to the last kept
issue's commit keeps every finished issue you keep, whether or not the
issues after the stopped one stay in the batch. **Extracting an issue**
discards its work and returns it to its epic as an ordinary open task:

1. In the batch worktree, discard everything after the last finished
   issue you keep (its commit, or `base_sha` when you keep none),
   committed or not:

   ```bash
   vrg-git reset --hard <last kept finished issue's commit>
   vrg-git clean -fd
   ```

2. From the main clone, `vrg-pr-workflow batch-extract --issue <N>`. It
   rewrites every other member's marker without the issue (removing the
   last one's when fewer than two remain) and removes the issue's whole
   `issue-implement/<N>/` directory, its `merge-review/` included. It
   refuses while a `security-*.md` details file is under that directory:
   record that finding first, as the refusal says. On any other refusal,
   show its output and stop.
3. Post the comment the human approved (in the session, or in your
   dispatch prompt) on the issue, saying why it was pulled.
4. For a collision, add `Blocked-by: <owner>/<repo>#<M>` to the issue
   body's `## Dependencies` section, `<M>` the batch issue it collided
   with, so it is not picked up until the batch has merged. Take the body
   from `vrg-issue-read '<owner>/<repo>#<N>' --json` (its `issue.body`),
   with [Preflight](../SKILL.md#preflight) step 5's exit codes, write the edited body
   to a scratch file and apply it with
   `vrg-gh issue edit <N> --repo <owner>/<repo> --body-file <file>`.
5. **Remove the batch worktree when no work is left in it**: when you
   reset to `base_sha` in step 1 and `batch-extract` has left fewer than
   two issues in the batch (an extraction of the batch's first issue
   with one issue left). An unbatch that restarts a group as a batch
   keeps the finished commits on the branch, so this removal does not
   apply to it. An unbatch that sends every issue to the single-issue
   path does remove it, once each such issue's work is on its own branch
   (carried over or redone there) or the human ruled it dropped. When
   the removal applies, an issue still in the batch has no commit, so no
   later run could find the worktree by its subject
   ([Finding its worktree](#a-batch-left-with-one-issue)), and the
   worktree would be stranded. From the main clone, check that it holds
   no edit and no commit, then remove it and its branch:

   ```bash
   (cd .worktrees/issue-<M>-batch-<slug> && vrg-git status --porcelain)
   vrg-git log --oneline origin/develop..feature/<M>-batch-<slug>
   vrg-git worktree remove .worktrees/issue-<M>-batch-<slug>
   vrg-git branch -D feature/<M>-batch-<slug>
   ```

   The status check must print nothing in either case. After an
   extraction the log check must print nothing too. After an unbatch the
   log check lists the batch's commits that were carried over, so each
   commit it lists must either be present on its issue's own branch
   (carried over, or redone there; check with
   `vrg-git log --oneline origin/develop..feature/<N>-<slug>`) or be
   ruled dropped by the human. If any check shows otherwise or fails, or
   `worktree remove` refuses, stop and ask the human: never pass
   `--force`, and never remove a worktree holding uncommitted edits or
   unaccounted commits. An issue left in the batch is then an ordinary
   open task. If the human ruled that the batch goes on with it, run it
   as a single issue from [Preflight](../SKILL.md#preflight) step 7, in a new
   worktree of its own.
6. Record the ruling as §1.7 says.

## A batch left with one issue

A batch left with one issue is a single-issue run from then on, under
the rules above it,
[Resolving conflicts with the base branch](../SKILL.md#resolving-conflicts-with-the-base-branch)
included: `batch-extract` has removed its marker, and the PR is an
ordinary one, squash-merged. If its merge review has not closed yet,
rebase it onto `origin/develop` first; if it has, hand it off as it is,
since a rebase would move the `HEAD` its review judged.

Its work stays in the batch worktree, on the batch branch
(`.worktrees/issue-<M>-batch-<slug>` on `feature/<M>-batch-<slug>`, `<M>`
the batch's first issue when it started). Never rename or move them, even
when `<M>` is an extracted issue. The issue's first commit keeps the batch
form, a subject ending in a space and `(#<N>)`: a finished issue's folded
commit already has it. That subject is the record every later run finds
the worktree by. A batch left with one issue that has no work yet keeps
no batch worktree: step 5 of extracting an issue
([Batch stops](#batch-stops)) removes it, and the issue runs as an
ordinary single issue in a worktree of its own.

**Finding its worktree.** No marker names the worktree once the batch has
collapsed, so find it from git, never from a name held in memory or in a
prompt. From the main clone, list the worktrees with
`vrg-git worktree list`, and for each one on a `feature/<M>-batch-<slug>`
branch check whether that branch carries a commit for the issue:

```bash
vrg-git log --format=%s origin/develop..feature/<M>-batch-<slug> | grep -E ' \(#<N>\)$'
```

The one batch worktree that does is the issue's worktree. A member of a
live batch never reaches this lookup (its marker sends it to
[Resuming a batch](#resuming-a-batch)), and an extracted issue's commits
were discarded, so no other batch branch carries the issue. If none does,
the issue has no worktree; if more than one does, stop and ask the human.
Use this lookup wherever this skill works in the task's existing worktree
(Preflight step 6, with or without a merge-review directory, and a re-run
of `report-ready`), and in
[Starting a batch](#starting-a-batch), where a match means a single-issue
run of the issue is under way.

**Its handoff** is a single issue's:
[Record the PR metadata](../SKILL.md#record-the-pr-metadata-and-hand-off) from the
batch worktree, with the one `--issue <N>`, and the default linkage. The
`vrg-submit-pr` takes the batch branch as it is: one issue makes
it an ordinary PR, with one linkage line, and it squash-merges through
auto-merge once its CI is green.

## Handing off a batch

Hand off once every issue in the list is finished. The rule that every
`report-ready` follows a merge review that ended `eligible` or
`not-eligible` at the `HEAD` it reports holds per issue: each issue's
merge review ends at that issue's unfolded head, and the fold that
follows only combines that issue's own commits, leaving its tree
unchanged, so no review is re-run after that fold. A later fix to a
finished issue's commit is different: its issue and every later one are
reviewed again
([A fix to a finished issue](#a-fix-to-a-finished-issue)), and
`vrg-pr-workflow batch-gates` must report every commit covered before
`report-ready`.

Run `report-ready` once, naming every issue in the list's order:

```bash
vrg-pr-workflow report-ready --issue <N1> --issue <N2> … \
  --title "<conventional-commit title for the batch>" \
  --summary "<one substantive sentence: what the batch changes and why>" \
  --notes "<reviewer-relevant notes>"
```

It runs the hard rules and the one-commit-per-issue check before anything
is pushed, records the ordered list, and removes the batch markers. The
`--notes` carry each issue's eligibility line, exactly as its merge review
gave it, prefixed with its ref (`#<N>: Merge review: done: …`), then the
rest as for a single issue. Then delete each issue's `merge-review/`
directory, and its `issue-implement/<N>/` if then empty, as
[Record the PR metadata](../SKILL.md#record-the-pr-metadata-and-hand-off) says: each
issue keeps its `writer-commits` ledger there, so its `rmdir` is skipped
until the merge. The
freeze, the push outcomes, the submit and the watch are as for a
single issue (or, for a batch held for a coordinated release, as
[Submit and watch to the merge](../SKILL.md#submit-and-watch-to-the-merge) says),
except that the batch PR rebase-merges through auto-merge,
so each issue's commit lands on `develop` as it is.
