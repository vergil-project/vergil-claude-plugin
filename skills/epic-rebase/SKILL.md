---
name: epic-rebase
description: "Use when the human wants to refresh an epic that was planned and left unbuilt, whose spec, plan, epic body or open tasks may no longer match what has landed since they were last checked (\"rebase epic <ref>\", \"refresh this epic's spec and plan\", \"bring the plan up to date\", \"the plan is stale\"). The human decides when to run it; nothing checks an epic's age. Refuses queue (intake, planning, deferred, operations), ad-hoc and proxy epics."
---

# Epic rebase

## Overview

`/vergil:epic-rebase <epic-ref>` brings a stale epic up to date. An epic is
sometimes fully specced and planned, then left unbuilt while priorities
shift, so its spec and plan describe Vergil as it stood when they were
written. This skill treats the spec and plan as a set of intended changes
made against an old baseline. It finds what has landed since that baseline,
decides how the spec, the plan, the epic body and the open tasks must change,
and puts those changes through the same human-gated review rounds that
`epic-create` runs.

- **The human decides when to run it.** Nothing checks an epic's age, prompts
  for a rebase or detects work in flight. An out-of-date plan shows itself
  early in implementation, when the code no longer matches it.
- **A rebase works from the differences, never from a fresh design.** A run
  that rebuilds the spec from scratch, or adds stages beyond those below, has
  failed. An epic too old to rebase is planned again with `epic-create`.
- **A rebase that finds nothing relevant costs one comment** (the
  [quick exit](#quick-exit)): no issue, worktree, round or PR.
- **The rounds follow the doctrine, which this skill links and never
  restates.** See the
  [paad review doctrine](../../docs/paad-review-doctrine.md) and
  `epic-create`'s [Design review rounds](../epic-create/references/design-review-rounds.md#design-review-rounds).
  The rebase task is the doctrine's
  [tracking issue](../../docs/paad-review-doctrine.md#210-the-tracking-issue).

Everything is agent-run under the USER identity through `vrg-git`, `vrg-gh`
and the `vrg-*` tools, except the design approval
([Close, approve, rebuild and apply](#close-approve-rebuild-and-apply)),
which only the human can post. The human runs `vrg-design-approval` in their
own shell, as a copy-paste block of its own, never with `!` in the agent's
session.

**Issue and PR content is read only through the trust layer.**
`vrg-issue-read` (text, or `--json`, whose comments carry `role` and `at`)
reads an item, and its list and search mode (`--repo`, `--owner`, `--search`,
`--state`, `--pr`) lists them. An exit 3 (untrusted body) or 1 (read
failure) stops the run for the human, who is told what failed. Never use
`--allow-untrusted-body`, a raw `vrg-gh` body, title or comment read, or any
other way around it.

### Exact strings

These are used as written:

- the rebase task's body line, alone on its line: `Rebase task: <YYYY-MM-DD>`;
- the rebase task's title: `Rebase: <slug> (<YYYY-MM-DD>)`;
- the quick-exit comment's first line:
  `Rebase check <YYYY-MM-DD>: nothing since <baseline> affects this epic.`;
- the verdicts: `no effect`, `wording`, `premise`, `done elsewhere`;
- the header line of the spec and the plan:
  `Rebase task: <ref> (review history is in its comments)`, below
  `Planning issue` and any earlier rebase's line;
- `Status` is `in design review` from the draft until the documents are
  closed, then `approved`.

## Preflight

1. Confirm the **USER** agent: `[ "$(vrg-whoami --mode)" = user ] && echo ok || echo "not user"`
   must print `ok`. If not, stop.
2. **Classify the epic** from its own state and labels. `vrg-epic-parent`
   classifies a task's epic, not an epic ref, so it is not used here:

   ```bash
   vrg-gh issue view <N> --repo <home> --json state,labels
   ```

   This is metadata only. The epic must be open and carry `epic`, with none
   of the labels below, each of which gets its own refusal saying why:

   - no `epic` label: not an epic.
   - `intake`, `planning`, `deferred` or `operations`: a queue epic, whose items are not
     buildable and have no spec and plan to rebase.
   - `ad-hoc`: an ad-hoc epic has no spec and plan.
   - `proxy`: rebase its primary instead; the refusal names the `Primary:`
     line, read with `vrg-issue-read`.

   Then check that `epics/<N>-<slug>/spec.md` and `plan.md` exist on
   `origin/develop` of the epic's home (`vrg-git fetch origin`, then
   `vrg-git show origin/develop:<path>`), and that each header carries a
   `Planning issue` line and a `Status` line
   ([doctrine §2.8](../../docs/paad-review-doctrine.md#28-no-review-history)).
   Otherwise refuse: the epic is too old to rebase, and the message
   recommends planning it again from scratch with `epic-create`.
3. **Read the epic and its tasks through the trust layer**, each with
   `vrg-issue-read`. An untrusted body (exit 3) or a read failure (exit 1)
   stops the run for the human. The tasks come from
   `vrg-epic-audit --epic <ref>`, whose `children` include the tasks of every
   proxy epic; run it clean and read its exit code, and treat an exit 1 or an
   empty `children` as a stop.
4. **Security epic.** Decide whether the epic is a security epic, as
   [`epic-retrospective`](../epic-retrospective/SKILL.md#a-security-epic--the-public-wording-rule)
   does. It is one when its planning issue (the epic body's `Planning:` line)
   carries a `Security run: yes` line, alone on its line, in a trusted comment
   that `vrg-issue-read <planning ref>` prints, or when the epic or any of its
   tasks carries the `security` label (each one's labels read with
   `vrg-gh issue view <T> --repo <owner>/<repo> --json labels`). If any of
   these reads fails, stop and report it: a failed read never means "not a
   security epic". A security epic is rebased, and every public text the
   rebase writes follows [`epic-create`'s public-wording rule](../epic-create/SKILL.md#workflow)
   (step 0). That covers the `Rebase change list`, `Rebase task changes` and
   `Rebase apply:` comments, the quick-exit comment, the round comments, the
   spec and plan edits and their Evolution entry, the rebased task bodies and
   titles, the rebase task's own body, commit messages, the report-ready text
   and the PR body. Each describes mechanisms and refers to a finding by its
   issue ref and GHSA ID alone, never by what it is. A specific the rebase
   needs goes into its advisory with `vrg-security-record note <GHSA-id> --file
   <tmp>`, written to a scratch file that is deleted once the note is in.
5. **An open rebase task.** A rebase task is a child of the epic (from the
   audit) whose body, read with `vrg-issue-read --json`, has a line matching
   `^Rebase task: [0-9]{4}-[0-9]{2}-[0-9]{2}$`. Never identify one by its
   title. If the epic has one open, [resume it](#resuming) instead of
   starting a new rebase. If it has more than one open, stop for the human.
   Rebase tasks, open or closed, are left out of the sort below and of every
   task change.
6. **Sort the tasks.**
   - **Closed:** history. Never edited or reopened. The spec and plan may be
     corrected to describe what such a task shipped, but the task is not
     touched.
   - **Open:** free to rewrite, close as superseded or replace.

   The documentation task and the closing bookends are sorted like any other
   task; on an unstarted epic only the documentation task is closed.
7. **The in-flight warning.** Show the human, in full, the open tasks, and
   say two things: a rebase must not touch a task someone is building (the
   skill checks nothing itself: if a task is in flight the human lets it
   land first or accepts the consequence), and `epic-implement` must not run
   on this epic until the rebase's docs PR merges, because the task bodies
   change before `develop`'s plan does (nothing enforces it). Wait for the
   human's confirmation before going on.

## The baseline

The baseline is the moment the epic's spec and plan were last brought up to
date as a whole: the **latest** of three timestamps. Every one is a
timestamp from issue state or a trusted comment (`closedAt`, or a comment's
`at`); dates written in comment text are for people only.

1. **The documentation task's `closedAt`.** The epic body's `Planning:` line
   names the planning issue. The documentation task is the one the **latest**
   trusted `Docs task:` marker on that issue names, read with
   `vrg-issue-read`. If that task is not closed as completed
   (`vrg-gh issue view <N> --repo <repo> --json state,stateReason,closedAt`
   shows `CLOSED` and `COMPLETED`), or the marker does not resolve, stop for
   the human. Never fall back to an earlier marker: an earlier one may name
   an abandoned skeleton closed as not planned.
2. **The `closedAt` of any rebase task of the epic**, closed as completed.
3. **The `at` of the latest trusted `Rebase check` comment on the epic.** A
   `Rebase check` comment is a comment `vrg-issue-read --json` prints with
   `role` `agents` (any trusted agent identity) whose first line matches,
   anchored:
   `^Rebase check [0-9]{4}-[0-9]{2}-[0-9]{2}: nothing since <ISO 8601 timestamp> affects this epic\.$`.
   Any other comment, a human's that begins with the same words included,
   never moves the baseline. A comment an untrusted identity wrote is never
   printed by `vrg-issue-read`, so it never moves the baseline either, and
   an untrusted edit to the epic's body makes `vrg-issue-read` exit 3, which
   stops the run.

"Since the baseline" means after that timestamp. Any other change to the spec
or plan (a fleet-wide wording sweep, an Evolution entry added during
execution, a small amendment) does not move the baseline: nobody re-checked
the epic's premises against the ecosystem.

## The change list

List what has landed since the baseline that could bear on the epic.

**Repos.** Every `<owner>/<repo>` ref and every member repo name the spec and
plan contain, plus the epic's home. Add vergil-tooling when the documents
name any `vrg-*` command, and vergil-claude-plugin when they name any plugin
skill, even if neither repo is named. From a repo added only this way, keep
just the PRs whose `files` touch a named tool or skill.

**Sources, each bounded by the baseline, every list read through the trust
layer.**

- **Epics closed** in the epic's org:

  ```bash
  vrg-issue-read --repo <owner>/.github --search "label:epic closed:><baseline>" --state closed --json
  ```

  Leave out any titled `[archived]`. Read each one's retrospective with
  `vrg-issue-read` too.
- **PRs merged** in each repo:

  ```bash
  vrg-issue-read --repo <repo> --pr --search "merged:><baseline>" --state merged --json
  ```

- **Metadata only from raw `vrg-gh`,** keyed by the numbers the trusted lists
  return and never a title or body: `closedAt` from
  `vrg-gh issue list … --json number,closedAt --limit 500`, and `mergedAt` and
  `files` from `vrg-gh pr list … --json number,mergedAt,files --limit 500`.
- **An untrusted item stops the run.** A list read that reports any skipped
  (untrusted) result, or an item `vrg-issue-read` reports as untrusted, stops
  the run for the human, naming it, rather than being counted or left out
  silently. So does a query that reaches its limit, rather than being read in
  part.
- There is no separate commit source: every `develop` commit lands through a
  PR, and each merged PR's `files` lists the paths it touched, so no local
  clone of a named repo is needed.

**Verdicts.** Each item gets exactly one, by ref (issue, PR or commit), so the
human and the reviewers can check it. An item is read beyond its title and
files only when they touch something the documents name.

| Verdict | Meaning |
|---|---|
| `no effect` | Nothing in the spec, plan or tasks depends on it. |
| `wording` | A name, path, flag or reference is stale; the design is unchanged. |
| `premise` | A premise of the design changed: a step, task or constraint must change. |
| `done elsewhere` | Work the plan calls for has already shipped elsewhere. |

The list is the rebase's evidence. `no effect` items are listed one line each,
after the others.

## Quick exit

If every item is `no effect`, show the human the change list and its
verdicts. Only once the human confirms them, post one comment on the epic
whose first line is
`Rebase check <YYYY-MM-DD>: nothing since <baseline> affects this epic.`
(with `<baseline>` the ISO timestamp), followed by the change list, and stop.
It files no task, makes no worktree, runs no round and opens no PR. The
comment is the next baseline.

If the human disputes a verdict, the item takes the verdict the human gives.
Any verdict that is then no longer `no effect` sends the run on to
[the rebase task](#the-rebase-task).

## The rebase task

File a rebase task under the epic in its home `.github`:

```bash
vrg-issue-create --epic <home>#<N> --repo <home> --title "Rebase: <slug> (<YYYY-MM-DD>)" --body-file <tmp>
```

The body states the scope (rebase the spec, plan, epic body and open task
bodies of the epic onto the changes in its change list) and carries the
`Rebase task: <YYYY-MM-DD>` line, alone on its line, by which the skill finds
it. It carries no `Plan task:` key: it is not a plan task.

Make its worktree under the
[worktree convention](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/specs/worktree-convention.md),
`.worktrees/issue-<T>-rebase-<slug>/` on `feature/<T>-rebase-<slug>` from
`origin/develop`, and keep the shell in the main clone as
`issue-implement`'s
[Keep the shell in the main clone](../issue-implement/SKILL.md#keep-the-shell-in-the-main-clone)
says. Post the change list as the task's first progress comment, whose first
line is `Rebase change list: baseline <timestamp>`.

## The draft

On the rebase task's worktree:

- **Edit `spec.md` and `plan.md` in place** for every `wording`, `premise` and
  `done elsewhere` item. This holds on a partly built epic too: `epic-rebase`
  is the one sanctioned exception to `epic-implement`'s rule that a plan's
  task list is not rewritten once its first task ships. The text it replaces
  stays in git history.
- **Add an entry to the plan's `## Evolution during execution`** (creating the
  section if the plan has none): heading `### <YYYY-MM-DD>: rebased onto
  <short summary>`, then an **Authority:** line naming the rebase task and
  "the human's design approval of this change on the epic", then what changed
  and why. Write the Authority line now and never edit it after the approval,
  since any edit to the plan voids the approval. On a partly built epic the
  entry also names every plan task whose text the rebase rewrote, so the gap
  between the shipped tasks and the plan stays explained for
  `epic-retrospective`. A release or human-run deployment task the rebase adds
  is named in the entry as a reset point. The entry records what changed and
  on whose authority, never which round or finding changed it.
- **Add the header lines.** A `Rebase task: <ref> (review history is in its
  comments)` line goes in the header of the spec and of the plan, below the
  `Planning issue` line and any earlier rebase's line, and `Status` becomes
  `in design review` until the documents are closed.
- **Regenerate the task graph.** When the draft changes the delivery table of
  a plan that carries the graph markers, rerun
  `vrg-container-run -- vrg-diagram task-graph <plan>` before the draft
  commit, so the human reviews a current graph (see
  [Keeping the task graph current](https://vergil-project.github.io/vergil-tooling/latest/standards/visuals/#keeping-the-task-graph-current)).
  `task-graph` refuses a table that breaks the delivery-table format, naming
  the rule and the line: fix the table and run it again, never edit the graph
  by hand. A plan without the markers, such as one written before the format,
  is left alone: the draft neither runs `task-graph` on it nor converts its
  table, and the progress comment says the plan has no graph to regenerate.
- **Draft the task changes** and post them as a progress comment on the
  rebase task, never committed, whose first line is
  `Rebase task changes: draft`. It lists each open task to rewrite (and
  how), each to close as superseded (and by what) and each new task to file
  (its repo, title, plan task ID and `Blocked-by:` refs). New tasks follow
  `epic-create`'s [Task sizing](../epic-create/SKILL.md#task-sizing--split-a-task-too-big-for-one-pr)
  rule and the placement law: a task in another org goes under that org's
  proxy epic.

Commit the draft as one ordinary commit. The human reviews it and the
task-changes comment before any round runs, and the human's edits are a second
ordinary commit.

## Review rounds

Three stages, as `epic-create` runs them in its
[Design review rounds](../epic-create/references/design-review-rounds.md#design-review-rounds): spec
pushback, plan pushback, then alignment, each made of rounds, the human
deciding every round and every stage stop. The rebase task is the tracking
issue, and the reviewer prompt's `{{ISSUE_REF}}` is the list of the epic's
tracking issues (its planning issue, every earlier rebase task and the
current one,
[doctrine §2.10](../../docs/paad-review-doctrine.md#210-the-tracking-issue)),
so a rebase's rounds classify against the epic's whole review history and walk
only what is new.

Three steps of `epic-create`'s rounds are replaced, because a rebase edits no
issue before the design approval and has no stage checklist:

- **No epic body sync after a round.** The sync runs once, in the apply step.
- **The round comment is posted on the rebase task,** not the planning issue.
- **No `vrg-checkpoint status` or stage tick.** A resumed run finds where it
  stopped as [Resuming](#resuming) says. The pause is the
  [reset prompt](#the-reset-prompt) below.

Each stage stop posts a progress comment whose first line is
`Rebase stage stopped: <spec pushback|plan pushback|alignment>`. A stage may
stop after one round. When every verdict in the change list that is not
`no effect` is `wording`, the human may skip the stages; the comment is then
`Rebase stage stopped: review skipped (wording only)`. The merge review and
the design approval still run.

**A security finding stops the run.** If a rebase round raises any security
finding, the run stops after the round's walk-through and recording, posts
`Rebase stopped: security finding`, and hands the rebase to the human. A
rebase has no advisory handoff of its own: the rebase task's docs PR closes it
as completed, which would let `vrg-security-record sync` close an advisory
still tracking it with nothing fixed
([doctrine §2.7](../../docs/paad-review-doctrine.md#27-security-findings)).
The human hands each advisory the rebase task holds on to the task that fixes
it. **The run resumes only once no advisory tracks the rebase task**, checked
with `vrg-security-record list --state draft --json`, whose entries' `tracking`
lists name the issues they track. Until then it stops with the advisories
named by their GHSA IDs only. The same check runs again before submit
([Docs PR](#docs-pr)). This holds whether or not the epic is already a
security epic ([Preflight](#preflight) step 4): the stop names no finding
beyond its GHSA ID, and the round's comments follow the public-wording rule.

### The reset prompt

A rebase with several rounds grows the session's context, so the run stops
for a reset at each checkpoint. After each round's comment is posted and the
round's state directory is sealed (the seal is described in
[design-review-rounds.md](../epic-create/references/design-review-rounds.md)),
and after each `Rebase stage stopped:` comment, stop and give the human:

- a short summary of the round or stage and its decisions;
- the next round or stage;
- a recommendation to reset, because session context past about 200,000
  tokens degrades reasoning, with the two commands ready to paste:

  ```text
  /clear
  /vergil:epic-rebase <owner>/<repo>#<M>
  ```

`<owner>/<repo>#<M>` is the epic ref. The reset is safe because Resuming
rebuilds everything from the rebase task's comments, the branch and the state
directory. Recommend it only when nothing is held only in the session; if
something is, say what it is and have it recorded first.

The human either runs the commands or tells you to continue in this session.
Continuing runs the same code a resume runs, so it needs no `Resuming at`
line.

## Close, approve, rebuild and apply

Epic vergil-project/.github#1919's design guard lets a change to an open
epic's `spec.md` or `plan.md` merge only once the human has approved that
exact change on the epic issue. The approval is bound to the exact change, so
it also fixes the spec and plan: **no issue is edited until it is given.**
Once the human stops the alignment stage, in this order:

1. **Close the documents.** After the human's edits, and before this commit,
   if the plan carries the graph markers, rerun
   `vrg-container-run -- vrg-diagram task-graph <plan>` and include any change
   in the commit, so the graph is part of what the human approves and no edit
   follows the approval; a plan without the markers is left alone, as in
   [The draft](#the-draft). Set `Status` back to `approved` in both, in one
   ordinary commit. Run `vrg-container-run -- vrg-validate` to green, then
   `merge-review` on the rebase task (`--issue '<home>#<T>'`), which may still
   fix the spec or plan. Merge review reads the branch's own spec and plan as
   the design sources (`vrg-design-sources fetch --rev HEAD`), since the
   task's diff replaces `develop`'s. A merge-review fix that changes the
   delivery table of a plan carrying the markers reruns `task-graph` in the
   fix itself, so the reviewed `HEAD` already holds the current graph and
   nothing changes after merge review and before `vrg-design-approval` is
   asked for in step 2.
2. **Design approval.** In the worktree, run `vrg-git fetch origin` and
   `vrg-git rebase origin/develop`, so the approval binds the base submit will
   use. A conflict in the spec or plan, resolved, sends the run back to step 1.
   Then hand the human, as a separate copy-paste block for their own terminal
   (never with `!`):

   ```bash
   cd <worktree>
   vrg-design-approval --base origin/develop
   ```

   When the human says it is posted, run, in the worktree:

   ```bash
   vrg-design-guard --base origin/develop --json
   ```

   **The approval is the guard exiting 0 with no violation, and nothing else
   counts.** Never accept a `Design-source approval` comment on the epic as
   the approval: an approval matches a change only on its exact operation,
   paths and blobs, so an earlier comment (for a previous head of this
   branch, an earlier rebase or another change to the epic's documents) must
   not satisfy it. Exit 0 goes on to step 3. Exit 3 hands the human the
   command the guard prints, again, and waits. Exit 1, or any other, stops for
   the human, and is never a pass.
3. **Rebuild and confirm.** Rebuild the task changes from the approved plan,
   always against the epic's tasks as they are now (read with
   `vrg-epic-audit` and their `Plan task:` keys), never against the preflight
   sort. A task that already matches the plan is left alone, a task an earlier
   apply filed that the plan now drops is closed as superseded, and nothing is
   filed twice, so an apply interrupted halfway is finished by running the
   skill again. A rebuilt or rewritten task body keeps every `Security
   advisory:` line its task carries: the rebuild and the apply never drop or
   rewrite one. Post the rebuilt list as a progress comment whose first line is
   `Rebase task changes: rebuilt`, and have the human confirm it. On the
   human's confirmation, post `Rebase task changes: confirmed by the human`.
4. **Apply**, in this order, posting after each edit a comment on the rebase
   task whose first line is
   `Rebase apply: <ref> <synced|rewritten|closed|filed|group recorded>`
   (`synced` for the epic body sync, with the epic's ref), so a resumed run
   can tell what is done:
   1. run `epic-create`'s [Epic body sync](../epic-create/SKILL.md#epic-body-sync)
      against the rebased spec and plan;
   2. rewrite each open task body the task changes name, keeping its
      `Plan task:` key, its `Blocked-by:` lines consistent with the plan, and
      its `Security advisory:` lines as they are;
   3. close each superseded task as not planned, with a comment naming the
      rebase task and what supersedes it;
   4. file each new task with `vrg-issue-create`, carrying its `Plan task:`
      key and `Blocked-by:` refs, and record any release group the plan adds
      with `vrg-release-group set`.

   **A task in another org** goes under that org's proxy epic, created with
   `vrg-epic-create --proxy-for` first if it does not exist. The plan names
   such a task by its plan task ID only, as it names every task, since the
   plan cannot change after the approval. Write its full ref in every
   `Blocked-by:` line that names it and in its `Rebase apply:` comment.

**Any later change to the spec or plan needs a fresh approval.** The approval
binds their blobs at both the merge base and the head. A commit that touches
them (a fix during PR repair, say), or a rebase onto a `develop` whose spec or
plan has changed, makes the guard refuse. The guard's printed command is the
cue: steps 2 to 4 run again against the newly approved plan, with step 1's
merge review first if the spec or plan was edited, before the PR is submitted
again.

## Docs PR

Before submit, **refuse while any advisory still tracks the rebase task**
(`vrg-security-record list --state draft --json`, no entry whose `tracking`
names it), and run `vrg-design-guard --base origin/develop --json` once more:
exit 0 is required, otherwise go back to
[step 2 of the approval](#close-approve-rebuild-and-apply). Then:

1. `vrg-pr-workflow report-ready --issue <home>#<T>`, with the merge review's
   eligibility line in `--notes`.
2. `vrg-submit-pr`, watched to the merge as `issue-implement`'s
   [Submit and watch to the merge](../issue-implement/SKILL.md#submit-and-watch-to-the-merge)
   says, run in the subshell form it gives. The merge closes the rebase task as
   completed, which is the next baseline. Never pass `--release`.

- **A guard refusal at submit** (the approval no longer matches, because
  something changed after the pre-check): `vrg-pr-workflow unfreeze`, then the
  approval's steps 2 to 4 again, then `report-ready` again at the new head,
  then `vrg-submit-pr`.
- **A repair the guard would refuse.** Once the PR is open, `pr-repair` runs
  `vrg-design-guard --base origin/develop --json` in the worktree before any
  push, and an exit 3 hands the run back to `/vergil:epic-rebase`, naming the
  rebase task. This catches a clean rebase onto a `develop` that changed the
  spec's or plan's blob as well as a fix that edits them. The resumed run
  re-runs the approval from step 2 (from step 1 when the commit edited the
  documents), so the issues match the newly approved plan, then pushes and
  finalizes.

**The closing report.** Once the docs PR has merged and the rebase task is
closed, the run's final message says the rebase is done and hands the human
back to `epic-implement` on the rebased epic, giving the command in a block
of its own:

```text
/vergil:epic-implement <owner>/<repo>#<M>
```

`<owner>/<repo>#<M>` is the epic ref. The message says that `epic-implement`
works out the next task and starts it; the run names no task to start and
starts none itself. If the run ends any other way (a stop, a held PR), the
report says so and gives no `epic-implement` hand-back.

## Resuming

There is no stage checklist. A run on an epic with an open rebase task
([Preflight](#preflight) step 5) resumes it, finding where it stopped from the
task's trusted comments (read with `vrg-issue-read`) and branch, matched by
the first lines above, in this order:

1. the `Rebase change list` comment;
2. the draft commit and the `Rebase task changes: draft` comment;
3. each stage's round comments and the `Rebase stage stopped:` comment that
   stops it, and any security stop (`Rebase stopped: security finding`): the
   run goes on only when no advisory tracks the rebase task, and otherwise
   stops with them named;
4. the merge review's closing comment;
5. **the design approval,** checked with `vrg-design-guard --base
   origin/develop --json` against the branch's current spec and plan, never
   by finding a comment: only exit 0 counts, so an approval for an earlier
   head of the branch, an earlier rebase or another change is detected as
   stale, and the human is handed the fresh command;
6. the `Rebase task changes: rebuilt` comment and its confirmation;
7. the `Rebase apply:` comments' list of issue edits, compared with a fresh
   rebuild against the epic's tasks as they are now;
8. the report-ready record (`vrg-pr-workflow status` in the worktree), and an
   open PR, which `pr-repair` takes.

A dirty worktree is shown to the human as a diff, who commits or discards it,
as in `epic-create`'s
[A dirty worktree on resume](../epic-create/SKILL.md#a-dirty-worktree-on-resume).

## Notes

- This skill adds no `vrg-checkpoint` stage list; revisit only if use shows it
  is needed.
- Releases and promotion are human actions. The plugin release that ships this
  skill is a human-gated precondition of its deployment, and the design guard
  and `vrg-design-approval` must be released before the first real rebase.
- Anything the skill files besides the rebase task and the plan's tasks (an
  intake item for a dropped finding) follows the doctrine's rules on creating
  issues; a security finding is never filed from here.
