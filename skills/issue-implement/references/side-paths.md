# Side paths of an issue run

## A change too big for one PR

If you find mid-task that the change will not fit one reviewable PR (the
signals are in `epic-create`'s
[task sizing rule](../../epic-create/SKILL.md#task-sizing--split-a-task-too-big-for-one-pr)),
stop and propose a split into lettered sub-tasks under `Awaiting a ruling`
([doctrine §1.7](../../../docs/paad-review-doctrine.md#17-creating-issues)):
name each sub-task, what it delivers and what it is blocked by. Do not file
the sub-tasks yourself; splitting creates issues, so the human rules on it.
An approved split narrows this task's scope: draft the scope change for
the human as above.

A **grouped task** (one in a release group) splits as one recorded group
change, and its sub-tasks ship in one batch, never each on its own PR.
Once the human approves the split, record it with one
`vrg-release-group set --epic <ref> --group <G> --member <ref>` (repeat
`--member` for each member the group keeps, the sub-tasks included, and
not the original task), with `--reason "<one line>"`. Before
`batch-start` the sub-tasks join the group's batch when it starts. After
it, the split is a [batch stop](batch-mode.md#batch-stops) (with `--at-batch-stop` on
the group change), followed by [unbatch](batch-mode.md#batch-stops), and the fresh
batch holds the sub-tasks.

For an **ad-hoc task** (one whose epic's kind is `ad-hoc` in
`vrg-epic-parent`, [Preflight](../SKILL.md#preflight) step 4),
offer a second choice in the same item: route the task to planning, so
it becomes an epic, with `vrg-intake-route <owner>/<repo>#<N> planning`
(optionally sized: `--tasks <n>` and `--reason "<one line>"` together,
as `epic-review`'s planning route says). Routing moves the issue, so the human
rules on it too. Once they approve it, run the route and end the run:
the work goes on through `epic-create`.

## Discovering an operational need (deployment or validation)

Merging the code is sometimes not the finish line. While implementing, you may
find a follow-on **operational task** is needed — visible only once you are deep
in the code. A new operational task changes the plan, so **do not mint it**:
list the need under `Awaiting a ruling` at once, in a comment on the task
issue of its own if none has been posted yet, and in your final
report ([doctrine §1.7](../../../docs/paad-review-doctrine.md#17-creating-issues)).
Once the human approves, file it in the approved form, **runnable as
filed**: write its sections to a scratch body file and pass it with
`--body-file`:

- **Deployment** — the next step (a later task, or a validation) needs this
  change **deployed and usable**, not merely merged (install/sync/release-then-
  install). A deployment follow-on:

  ```bash
  vrg-issue-create --epic <org>/.github#N --repo <org>/<repo> --kind deployment \
    --title "Deploy: <what>" --body-file <tmp> --blocked-by <this-task-ref>
  ```

- **Validation** — acceptance needs a check the pipeline's tests cannot do (a
  cold rebuild, a live-lab check, a deploy smoke test after merge). A
  validation follow-on:

  ```bash
  vrg-issue-create --epic <org>/.github#N --repo <org>/<repo> --kind validation \
    --title "Validate: <what>" --body-file <tmp> --blocked-by <this-task-ref>
  ```

The body file holds the scaffold's sections as level-2 headings, in this
order, each written from what you found and what the human approved:

- `## Intro`: what the task deploys or checks, and why this change needs it.
- `## Preconditions`: the self-check the run makes first, a machine probe
  or a human-attested statement (for a release, the release-record check
  that `epic-create`'s [Operational tasks](../../epic-create/references/operational-tasks.md#operational-tasks--gating-on-more-than-merge) section gives).
- `## Procedure`: the steps the agent runs, with their commands.
- `## Acceptance`: the criteria a `SUCCESS` outcome must meet.
- `## Human-run steps` (deployment only, optional): each step that refuses
  the agent identity, with its paste-ready command.
- `## Time limit` (live-change only, optional): a time limit the procedure
  names.
- `## Backout` (live-change deployment only, required): how the whole task
  is undone.

A live-change task is one marked `Mode: live-change`, the line alone in its
`## Intro`. Its `## Procedure` is written in the step form (`Agent:`,
`Host check:`, and `Owner:` with its `Check:` and `Rollback:`, plus `For
each` to repeat an owner step per item). The marker, the step form and the
two sections above are defined in
[Live-change mode](../../issue-validate/references/operational-task-lifecycle.md#live-change-mode),
with [the marker and the step form](../../issue-validate/references/operational-task-lifecycle.md#the-marker-and-the-step-form);
write them from there, not from this list.

`vrg-issue-create` keeps the scaffold's frame around them (the kind's
label, the headings and the SUCCESS/FAILURE results template), and refuses
a file with text before the first section, an unknown, duplicate or empty
section, or a missing required one: fix the file and re-run. Never file the
bare scaffold to fill in later, since filling it is a scope change the
human must post. When you list the need, give what each section will say;
if what you know does not give enough to write a section, ask the human
rather than file a placeholder.

Where an existing epoch operational task (one over several tasks) fits,
recommend attaching the need to it rather than minting a redundant one. See `epic-create`'s
[Operational tasks](../../epic-create/references/operational-tasks.md#operational-tasks--gating-on-more-than-merge) section for the full doctrine, the scaffolds it stamps
and which steps are human-run.

**Never declare the task or its epic done while a paired or epoch operational
task is still open** — it gates the epic's closure and closes only on a recorded
`Outcome: SUCCESS`.

## Documentation left for the sweep

A documentation fix you leave for the epic's documentation-review sweep
(a stale page outside this task's scope, a comment a rebase made stale, a
doc a later task will make wrong) is recorded on the epic's
documentation-review bookend, as `epic-implement`'s
[Documentation items for the sweep](../../epic-implement/SKILL.md#2-work-the-runnable-frontier)
says. A dispatched run names each one in its final report, under
`Left for the documentation-review sweep`, with its file and line (or the
branch, if not yet merged), what is wrong, and what found it (this run or
its merge review), and does not post on the bookend itself: the driver
records it. With the human present, post it on the bookend yourself in
that form. A sweep item is not a non-review item: it needs no ruling and
never goes under `Awaiting a ruling`. Screen it against
[§1.6](../../../docs/paad-review-doctrine.md#16-security-findings) first: a
security-class item is a security item, never a sweep item. A proxy
task (one whose epic's kind is `proxy` in `vrg-epic-parent`) has no
bookend of its own: its items are recorded on the **primary's**
documentation-review bookend, the primary being the `primary` key of
`vrg-epic-audit --epic <proxy ref>`, `<proxy ref>` the epic
`vrg-epic-parent` printed (an exit 1 there, with no JSON, is proxy
link drift or chain drift: stop and tell the human, never post
anywhere else). The audit's `children` are the items of the epic's
whole chain (the epic and every continuation past GitHub's
100-sub-issue limit, the continuations themselves left out) plus its
proxy tasks. An ad-hoc task has no bookend: a documentation gap it finds outside its scope is a
follow-up, under `Awaiting a ruling`.

The documentation-review task itself starts from that list: before its own
search, read its own issue's comments (it is the bookend) with
`vrg-issue-read`, as [Preflight](../SKILL.md#preflight) step 5 says, and take every
item not recorded as fixed into the sweep. An item in a comment it reports
as untrusted is never taken.

## A documentation review that changes nothing

An epic's documentation-review bookend (`epic-create`'s closing bookends) is
filed in the repo whose docs it reviews. When its sweep finds nothing to
change in that repo, there is no commit and no PR to close it. Closing it as
completed, with the search evidence on the issue, is the standard path: it
needs no ruling.

1. **Finish the sweep first.** Docs in another repo that need work are a
   per-repo doc task there, which the sweep files itself as it finds them
   (`epic-implement`'s
   [Terminal handoff](../../epic-implement/references/terminal-handoff.md#5-terminal-handoff-hybrid)):
   §1.7 exempts those tasks from the approval rule. The sweep includes
   every item recorded on the bookend
   ([Documentation left for the sweep](#documentation-left-for-the-sweep)).
2. **Remove the unused worktree** from the main clone, if Preflight step 7
   created one: `vrg-git worktree remove .worktrees/issue-<N>-<slug>`,
   then `vrg-git branch -D feature/<N>-<slug>`. It holds no commit.
3. **Settle every other non-review item** the sweep raised (§1.7): a
   trusted author's ruling line for each must be on the issue before the
   task is closed. With the human present, settle them in the terminal.
   Otherwise post the pending ones under `Awaiting a ruling` and end
   `waiting: non-review items`. The run dispatched with their rulings
   carries them out and then goes on at step 4, with no worktree and no
   merge review. A ruling that the docs do need a change in this repo
   takes the task off this path: that run implements it as any task, from
   Preflight step 7.
4. **Post the search evidence** as a comment on the task: what the epic
   changed, each doc surface checked (`docs/site` and every other doc in
   the repo), the searches run (terms and paths), why each finding (each
   item recorded on the bookend included) needs no change, and the refs of any per-repo doc tasks the sweep spawned.
5. **Close it as completed:**

   ```bash
   vrg-gh issue close <N> --repo <owner>/<repo> --reason completed \
     --comment "No documentation change needed in this repo: see the search evidence above."
   ```

The task gets no merge review and no `report-ready`, since there is no
change to review or hand off. The run's final report is
`closed: no change`, with the evidence comment's URL. A documentation
review is never batched (see [What to batch](batch-mode.md#what-to-batch)), so this
path is always a single-issue run's. A task of any other kind that turns out to
need no change is not closed this way: list it under `Awaiting a ruling`
for the human.
