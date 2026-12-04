# Reported-ready branches on re-entry

**Every reported-ready branch is frozen — do not reopen it on re-entry.** Once a
sub-agent records `report-ready`, that branch is done: `vrg-commit` and the
`vrg-git` push path refuse further commits until it is submitted. When you
re-derive state, treat a reported-ready (or already-merged) task as finished —
advance the frontier, do not re-run its issue (a run given rulings only, above,
is the one exception) or add commits to its branch. A reported-ready task carrying a `Coordinated
release:` line is the exception: it is handed off to that coordinated release
task, never submitted and never dispatched to submit, and it is shown in the
plan of work under that task's state. The line is read from the
`coordinated_release` field of the step 1 audit, not from a refusal by
`vrg-submit-pr` (epic-repo-ownership spec 5.4). A reported-ready task without
that line
whose run ended before its PR merged (a lost session) is picked up where it
stopped, never re-implemented, and never by the main session itself: with
an open PR and no run owning it, or with no PR yet in a repo that lets
agents submit, dispatch a task run of its `issue-implement`, as step 2
says (a task-run `description`, as `vergil:task-runner`). Its Preflight
finds the task reported ready and resumes at
[Submit and watch to the merge](../../issue-implement/SKILL.md#submit-and-watch-to-the-merge),
submitting it when no PR is open yet and running `pr-repair` on the PR
when one is. Both re-entries take this one path. Its merge review is
over and its merge-review directory was deleted at `report-ready`: expect
none, and look for none. More
work on a landed task is a **new follow-up issue**, never a mutation of that
branch.
