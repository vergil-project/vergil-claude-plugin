# Operational tasks — gating on more than merge

Some steps in an epic are proven not by merging a PR but by *running* something
after merge and recording the result as a comment. These are **operational
tasks** — a family of not-PR-workable task types. Three kinds today:

- **`validation`** — *verify* prior work is correct (a cold rebuild, a live-lab
  check, a deploy smoke test). Run with `issue-validate`.
- **`deployment`** — *make merged work usable*: install/sync/deploy it into the
  environment so the next step can actually run against it. Run with
  `issue-deploy`.
- **`coordinated-release`** — *ship a release group together*: the release of
  several PRs in different repos that must go out as one, named by their plan
  task IDs, with any real release order. Run with `issue-coordinated-release`.
  Its rules are in step 6 of the workflow.

They share one mechanism; each kind supplies its own label, scaffold, and run
skill.

**Why deployment matters — merged vs deployed.** An implementation task closes
when its PR merges to develop. But the next step sometimes needs the change not
just *merged* but *deployed and usable*. A deployment task makes that explicit,
and its closure **is** the "deployed" signal:

```text
impl tasks ──Blocked-by──▶ deployment ──Blocked-by──▶ validation / next impl
 merged                      deployed (= task closed)     runs against deployed
```

A downstream task that needs the thing deployed depends on the **deployment
task**; one that only needs it merged depends on the **impl task**. The existing
`Blocked-by` + runnable-vs-blocked machinery does the rest — no special
precondition mechanism.

**Shared operational-task rules (all kinds):**

- **Not PR-workable.** No code PR; `vrg-submit-pr` and `vrg-pr-workflow
  report-ready` refuse an operational-labelled task. Run it via its run skill
  (`issue-validate` / `issue-deploy`), never `issue-implement`.
- **Closes only on `Outcome: SUCCESS`**, recorded as a comment. On failure it
  stays open (like a PR that cannot merge), and its epic stays open.
- **Gates rollup** by staying open — an ordinary open child.
- **Blocked-by its dependencies** (merge-first / deploy-first), recorded as
  `Blocked-by:` reflinks so `vrg-epic-audit` reports each runnable vs blocked,
  tagged by kind.

**When to add which (judgment).**

- **Validation** — when acceptance needs a check the pipeline's own tests cannot
  do (cold rebuild, live-lab, deploy smoke test). Infra/provisioning epics carry
  a cold-rebuild validation by default. Not for docs or pipeline-covered code.
- **Deployment** — when the next step (a later task, or a validation) needs the
  change **deployed and usable**, not merely merged. If everything downstream
  only needs develop, you don't need one.

**Granularity is your call:** 1:1, N:1 (one operational task over a group/epoch,
blocked-by all of them), or an epic-level closing bookend. At planning time you
can often *see* where a deploy or a batch validation belongs. **The plan lists
every operational task** as a plan task, with its plan task ID and its
`Blocked-by:` refs, and the `file-tasks` stage (step 8) files it; nothing is
seeded when the epic is created. The common shape is **impl → deploy →
validate**.

**Create it runnable as filed**, with the sanctioned path (never hand-roll the
body). Write the task's sections from its plan entry into a scratch body file
and pass it with `--body-file`:

```bash
vrg-issue-create --epic <org>/.github#N --repo <org>/<repo> \
  --kind {validation|deployment} --title "<what>" --body-file <tmp> \
  --blocked-by <org>/<repo>#<TASK> [--blocked-by …]
```

The body file holds the scaffold's sections as level-2 headings, in this
order, each filled from the plan:

- `## Intro`: what the task checks or deploys, and why.
- `## Preconditions`: the precondition self-check, a machine probe *or* a
  human-attested statement (the framework prescribes no mechanism). The run
  skill runs it first and, if it is unmet, comments "blocked: preconditions
  not met" and stops, never fabricating.
- `## Procedure`: the steps the agent runs, with their commands.
- `## Acceptance`: the criteria a `SUCCESS` outcome must meet.
- `## Human-run steps` (deployment only, optional): the steps that need a
  human identity, below.

`vrg-issue-create` keeps the scaffold's frame around them: the kind's label,
the headings and the **SUCCESS/FAILURE results template**. It refuses a file
with text before the first section, an unknown, duplicate or empty section,
or a missing required one, so fix the file and re-run. Never file the bare
scaffold and fill it later: its placeholder sections leave the task
unrunnable, and filling them is a scope change the human must post. If the
plan entry does not give enough to write a section, the plan is incomplete:
stop and ask the human rather than file a placeholder.

**Deployment autonomy boundary.** A deployment task owns only the **agent-safe**
deploy steps (install/sync/restart). Where deploying needs a **release**
(bump/tag/publish), that release is a **human-gated precondition** — attested,
never performed by the agent — the same policy that keeps PR submission and merge
in human hands. `issue-deploy` never cuts a release.

**Plan only what the release leaves over.** A completed release has
already run every install its repo configures, and its `Released:`
records attest it. What each release covers, and what it leaves over, is
defined in one place:
[What a human-gated release covers](../../issue-deploy/references/release-coverage.md).
Write a deployment task against a release from it:

- Its release precondition is `vrg-release-record check` on each
  blocked-by development task, not a human-attested statement, wherever
  the repo releases with `vrg-release`.
- Its steps never reinstall, update or re-verify what the release itself
  installs: for vergil-tooling, the host that ran the release and every
  running VM; for vergil-claude-plugin, the same, which leaves only the
  reload of each running session. The task's procedure checks that reload
  with `vrg-plugin-loaded --task <blocked-by dev task>` as an agent-run
  precondition, its acceptance being exit 0, never human-pasted
  `/reload-plugins` output. Name only what the page lists as left over and
  the next step needs.
- With nothing left over, the task is the release's gate: its procedure
  is the release-record check alone.
- A check that the released behavior works is a validation task, not a
  deployment step.
- Where a release precondition must stay human-attested (no records),
  name the attestation comment in `## Preconditions` with its text's
  shape, as the page's
  [attestation section](../../issue-deploy/references/release-coverage.md#handing-the-human-the-attestation-command)
  gives it, so the run can hand the human the filled-in command.

**Steps that refuse the agent identity are human-run.** When filing a
deployment or validation task, check each step of its procedure, its
precondition checks included, against what the user agent identity can
do. In a deployment task, a step that refuses it, or needs a permission
or secret the agent does not hold, goes under the body file's
`## Human-run steps` section, which fills the scaffold's **Human-run
steps (need a human identity)** section, with its paste-ready command,
never under the agent-safe steps, so `issue-deploy` hands it to the
human instead of stopping on it. The validation scaffold has no such
section: write a check of that kind as a human-attested precondition
that names the paste-ready command the human runs, never as a step the
agent runs. The known cases:

- `vrg-host plugins`, `vrg-host upgrade` and `vrg-vm update --all`;
- reading or checking org variables, such as `vrg-trusted-authors check`:
  the user mode holds no Variables permission;
- reading Actions secrets, which the agent has no way to do;
- any other command that refuses the user mode.

**Checking that a release carries the changes.** Where a deployment (or
release) task's procedure must confirm that a release contains given changes,
write that step first as a release-record check of each task whose release it
depends on: `vrg-release-record check <owner>/<repo>#<N>` exits 0 (`pass`)
for each, as `issue-deploy`'s
[Confirming that a blocked-by task is released](../../issue-deploy/SKILL.md#preconditions-gate--release-is-a-precondition-not-your-job)
paragraph prescribes. The command reads the task's `Released:` record and
cross-checks it against git ancestry itself, and its exit 3 (`fail`) is an
unmet precondition. The git ancestry check of each change's merge commit
against the release tag is the cross-check, and the step's whole check for a
task with no record (exit 4: released before the records began, or from a
repo that does not release with `vrg-release`), as the same skill's
[Checking that a release tag contains a merge](../../issue-deploy/SKILL.md#preconditions-gate--release-is-a-precondition-not-your-job)
paragraph prescribes: `vrg-git merge-base --is-ancestor <merge-sha> <tag-sha>`
exits 0 for each. Name the tasks, or the merge commits of the PRs that
closed them, in the step. Never write it as a release-notes or changelog check: a GitHub
release body may hold only a link, and a batch PR shows in a changelog only as
its issues.

**Fixture runs — seed one when the change reaches the fixtures.** When an epic
changes language support, container images, shared CI workflows or release
tooling, its plan seeds a **fixture run** for each fixture whose language or
shape the change affects. A fixture run is the change → release → validate trio
on one language fixture repo, filed with the `fixture-run` skill, which holds the
list of fixtures:

```bash
fixture-run <epic-ref> <fixture>[,<fixture>…] --validates "<what ships it and its version>" \
  --after <the deployment or release task that ships the change> [--after …]
```

- **Blocked by the release, never only by the code task.** The run's change
  task is blocked by the deployment or release task that ships the change to the
  fixtures (a vergil-tooling release, a vergil-actions tag, a container image
  publish), passed as `--after`. A fixture runs released Vergil, so a run after
  the merge alone would test the previous release.
- **Which fixtures.** Those whose language or shape the change affects; a change
  that affects every language seeds all four.
- **Approval.** The plan's seeding is the approval `fixture-run` files under.
  Name each run in the plan, with its fixtures, `--validates` and `--after`, and
  file it in `file-tasks` (step 8) once its `--after` tasks exist.

The rule says *which fixtures* and *when*. It does not replace the epic's other
validation. Design: epic
[vergil-project/.github#1091](https://github.com/vergil-project/.github/issues/1091),
spec §6.5.

**Fresh `dev-` images — seed a validation of the CD build.** When a later step
of an epic depends on freshly published `dev-` images (it runs against the
images the develop CD build publishes from a merged change), the plan says so,
naming the step and the change it needs published, and lists a **validation**
task for that CD build, which `file-tasks` (step 8) files:

```bash
vrg-issue-create --epic <org>/.github#N --repo <org>/<repo> --kind validation \
  --title "Validate: the develop CD build publishes <what>" \
  --body-file <tmp> --blocked-by <org>/<repo>#<TASK>
```

- **Why.** `vrg-finalize-pr` no longer waits on CD: it reports the develop CD
  run's link and status and moves on (`--wait-cd` restores the wait). So a
  merged PR is no proof that its images were published. After a burst of merges
  the `dev-` images can also lag the `develop` head by up to one publish.
- **The check.** Its precondition is the merge of the task it is blocked by. Its
  procedure confirms that the develop CD run for a commit containing that change
  succeeded and that the `dev-` images it published carry the change.
- **The dependent step** is blocked by this validation, never only by the merge.

Design: epic
[vergil-project/.github#1218](https://github.com/vergil-project/.github/issues/1218),
spec §6.5.

## Live-change tasks

An operational task covers any operational change to an environment, not only
a sync of merged code: a configuration change, a restart, a host upgrade, or a
check that needs a person at the host. The shared rules above apply to all of
them.

A plan marks a task **live-change** when it changes a live environment through
a person's hands, or when its steps are not safe to re-run. Leave the marker
off a task that does neither.

To mark one, write the line `Mode: live-change` alone in its `## Intro`. Its
`## Procedure` is a numbered list in the step form: agent steps, host checks
and owner steps, each owner step followed by its check and its rollback. Owner
steps go in `## Procedure` for a validation task as well as a deployment task,
and `## Human-run steps` is not used. A deployment task also needs a
`## Backout`, and either kind may name a `## Time limit`. The marker, the step
form, the sections and the run are defined in
[Live-change mode](../../issue-validate/references/operational-task-lifecycle.md#live-change-mode);
write the task from there, not from a copy of it here.
