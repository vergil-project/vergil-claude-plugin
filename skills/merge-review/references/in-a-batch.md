# In a batch

A task can be one issue of a batch: same-epic issues on one branch, up to
the tooling's ceiling (20) of them, one commit per issue, handed off as
one PR (`issue-implement`'s batch mode). Merge review still reviews
**one issue**: `<ref>` is that issue, and its rulings, step comments,
closing comment and eligibility line stay on it. Only two things change:
the base the review and its checks diff against, and how the run commits.

On every start and resume, before any step is built, ask from the task
worktree whether `<ref>` is in a batch:

```bash
vrg-pr-workflow batch-show --issue '<ref>'
```

- **Exit 1:** no batch marker. The task is a single issue: `<base>` is
  `origin/develop` and every commit is a plain `vrg-commit`.
- **Exit 0:** the task is in a batch. Read the ordered issue list and the
  `base_sha` it prints, and find two commits on the branch:
  - **The previous issue's commit.** For the first issue in the list it is
    `base_sha` itself, until the branch has been rebased onto
    `origin/develop` (a
    [clean rebase before handoff](../../issue-implement/references/batch-mode.md#a-clean-rebase-before-handoff)):
    then it is the parent of the issue's own commit, the one commit in
    `origin/develop..HEAD` whose subject ends in a space and `(#<N>)` and
    does not start with `fixup!`, since `base_sha` is no longer on the
    branch. For a later issue it is the one commit in `base_sha..HEAD`
    (`origin/develop..HEAD` after such a rebase) whose subject ends in a
    space and `(#<P>)`, `<P>` being the issue just before `<ref>` in the
    list. That issue is already folded, so there is exactly one.
  - **The issue's first commit:** the oldest commit in
    `<previous issue's commit>..HEAD`. Its subject must end in a space and
    `(#<N>)` for `<ref>`, and must not start with `fixup!`.

  The run passes `--base origin/develop` on every request, the review and
  each check, batch member or not. For a batch member the builder takes the
  base from the branch (the parent of the issue's own commit) and ignores
  `--base`, so a batch member never passes the previous issue's commit as
  `--base`. The run still needs the previous issue's commit as a full SHA
  for the first-commit and fold steps below, and it never uses a moving
  `origin/develop` for them: a moved `develop` would put other work in the
  diff. Read the SHAs afresh on every start and resume, since a fold or a
  clean rebase changes them.
  The issue's record covers its own commit alone (its first commit with
  its fixups, whichever commits come after it), so the run **may review
  issue `<ref>` while later issues' commits sit on the branch**, as it does
  when a fix has been folded into `<ref>`'s commit and `issue-implement`
  has the issue and every later one reviewed again.
  Every commit the run makes for the issue (a fix, a revert, a fix that
  gets back to green) is `vrg-commit --fixup <the issue's first commit>`,
  never a plain `vrg-commit`, so the issue still folds to one commit; its
  fixups are folded into the issue's own commit only, never into another
  issue's. With a writer, its prompt names that commit's SHA. With no later
  issue's commit on the branch the run never folds
  (`vrg-git rebase -i --autosquash`): `issue-implement` folds once the run
  has ended `eligible` or `not-eligible`, so each step's judged `HEAD`
  stays on the branch and no fix base is rewritten. With later issues'
  commits on the branch, a fixup would sit after them, and the tooling
  refuses a fixup with another commit between it and its commit; so
  `issue-implement` folds the fix at once, onto the previous issue's
  commit (its rebase). A conflicting fold is `vrg-git rebase --abort` and a
  [batch stop](../../issue-implement/references/batch-mode.md#batch-stops), as
  [issue-implement's Each issue, in order](../../issue-implement/references/batch-mode.md#each-issue-in-order)
  step 3 says. The fold is a driver rebase, checked as
  [After a driver rebase](../../issue-implement/references/writer-recovery.md#after-a-driver-rebase)
  says: a `fatal:` from git aborts it and it is retried once, and every
  ledger subject must still be on the branch exactly once, a missing or
  duplicated subject being an `error` that names the subject, never
  repaired silently. The fold moves `HEAD`, so the check that follows stops
  with `B1` and the human rules a fresh review of the new `HEAD`.
- **Any other exit,** `<ref>` missing from the printed list, no single
  previous issue's commit, or a first commit that does not carry `<ref>`:
  an `error`. Show the human the output and stop. Never fall back to
  `origin/develop`.

On an open PR this check is not made: see
[Fix to an open PR](fix-to-an-open-pr.md#fix-to-an-open-pr).
