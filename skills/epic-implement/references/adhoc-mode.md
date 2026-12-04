# The `adhoc` mode

Works the open tasks of the ad-hoc epics (`Epic (ad hoc): <repo>`, one per
repo): org-wide with `/vergil:epic-implement adhoc`, or for one repo with
`adhoc --repo <owner>/<repo>` or that repo's ad-hoc epic ref (see
[Preflight](../SKILL.md#preflight)). Ad-hoc tasks were placed by a review already,
are small and standalone, and have no plan. The mode replaces the
development path's step 1 with the collect, summarize and strategy steps
below, and otherwise runs the development path's own text: step 2's dispatch rules, step 3's gate and step 4's escalation. That
text is not restated here. It is stateless the same way: re-running it
re-derives everything from GitHub and the main clones.

## Step 1: Collect

```bash
vrg-queue adhoc --json [--repo <owner>/<repo>] [--root <dir> …]
```

It lists every open task under the home's live ad-hoc epics (or the one
repo's), each with its `ref`, `title`, `created_at`, `kind` (`task`,
`validation` or `deployment`), its open `blocked_by` refs, its `state`
(`ready`, `blocked` or `in-flight`), and, for an in-flight task, its
`marks` and `disposition`. The local marks are read from each repo's main
clone under the repo roots: on a cloud or Lima VM the platform default
finds them, and on a physical host pass `--root` naming the directory the
main clones live under (ask the human if you do not know it; never guess).
Any exit other than 0 is a problem (step 4): a read failure, or a repo with
open ad-hoc tasks and no main clone, stops the mode with the tool's message.
Never work from a partial list.

## Step 2: Summarize

Show the human the tasks grouped by repo: each one's ref, age, kind and a
one-line paraphrase. The **runnable frontier** is every `ready` task.
`blocked` tasks are listed with their open blockers and are not run.
`vrg-queue adhoc` already applies the blockers here, so this mode reads no
`vrg-epic-audit` of its own.
**In-flight** tasks are listed apart, with their marks, and follow their
`disposition`:

- **`handed-off`** (an open PR or a ready report-ready record, whatever
  local marks remain; or only a remote branch) is never re-implemented,
  as the development path treats a reported-ready task (step 3, "Every
  reported-ready branch is frozen"): one whose run ended before its PR
  merged is picked up where it stopped, as that paragraph says.
- **`resume`** (a worktree, a merge-review directory or a batch marker, and
  nothing that hands it off) stopped or was interrupted on this machine. It
  goes through the development path's existing re-entry steps in step 2:
  the batch-marker check with `batch-show` (a batch member is dispatched
  only as its whole batch) and, with a merge-review directory, the
  open-request lookup and `vrg-ruling read`. It joins the strategy when
  those steps say to dispatch it, with any ruling the gate relays; one
  waiting for a reply, or stopped on non-review items, waits at the gate.
  A task with only a `worktree` mark was interrupted before its merge
  review: its dispatch prompt names its existing worktree and branch (from
  `vrg-git worktree list` in the main clone) to continue in, never one to
  create.

## Step 3: Propose a strategy

Propose which ready tasks to batch together per repo (under the rules in
`issue-implement`'s [What to batch](../../issue-implement/references/batch-mode.md#what-to-batch)),
which to run alone, which to leave for later, and the order: oldest first
within a repo unless there is a reason to differ. Flag any task whose state
suggests it is stale or larger than one PR, with a recommendation; moving
it is the human's call.

**Judge overlap explicitly.** A development epic's frontier is independent
by construction; ad-hoc tasks are filed one at a time and rarely carry
`Blocked-by:` links, so that argument does not carry over. For each repo,
check which tasks touch the same files or area (from the issue bodies, as
`vrg-issue-read` prints them with step 1's exit codes, and the code), and either batch them or run them one after another, the later
one in a later pass once the earlier has merged. The strategy **names
which tasks run at the same time**; that confirmed judgement is what the
development path's batching and parallel dispatch
rely on in this mode.

## Step 4: One confirmation

Present the whole strategy, resumed tasks included, and take one
confirmation from the human. Change it only as the human says; do not
dispatch before they confirm.

## Step 5: Dispatch

Dispatch by kind label exactly as the development path's step 2 does
(`issue-implement`, `issue-validate`, `issue-deploy`), as sub-agents under
the Agent prompt contract, each dispatched as `vergil:task-runner` with no
`model`, each Agent `description` in the forms with no
plan task ID, with the batch-marker check before every
code-task dispatch, in the order and grouping the strategy set.

Each `issue-implement` dispatch prompt in this mode says to wait for a
release: the run submits with `vrg-submit-pr --wait-for-release` and passes
"wait" to `pr-repair`. Ad-hoc tasks are small, independent, background work,
for which holding until a release finishes is the right behaviour.

## Step 6: Gate and stop

Gate and stop as the development path's step 3 does, without that step's reset rule ("Recommend a reset once the gate is recorded"): present
everything needing the human once, relay rulings to stopped runs, give
the human any PRs a run left for their submit, one command per repo, and
stop. A task's PR that did not merge, and a reported-ready task with no
run owning it, are re-entered as step 3 says: by a task run of its
`issue-implement`, dispatched as `vergil:task-runner`, never by running
`pr-repair` or submitting in the main session. When the human says
continue, re-run the mode from step 1.

## Where an adhoc run writes its records

The development path writes each session follow-up, and its ruling, in a
comment on the epic issue. An ad-hoc run writes each one on the ad-hoc epic
of the repo it concerns. One that concerns several repos goes on the queue
home's own ad-hoc epic (`Epic (ad hoc): .github` in `<owner>/.github`).

## What the mode does not do

The development path's plan reading (step 1), plan evolution log, terminal
handoff (step 5), retrospective drafting and its reset rule (step 3, "Recommend a reset once the gate is recorded"). Ad-hoc epics have no plan and
never close.
