---
name: issue-deploy
description: "Use when the human asks to deploy, install, roll out, or sync merged work (\"deploy #129\", \"run the deployment\", \"sync the labels\"), or when issue-implement redirects a deployment-labelled issue here. For a `deployment`-labelled issue that installs or syncs merged changes so they are usable: no worktree, no Vergil-tooling commits, no PR, and never a release. Run as the vergil-user agent. A task marked `Mode: live-change` runs only with its owner present."
---

# Issue Deploy

Run a **deployment task** to completion and record the result — the act of
taking merged changes and getting them *deployed and usable* in the environment,
the step between an implementation task (merged) and a validation task
(verified). Deployment is one **operational task** kind: it follows the shared
[operational-task lifecycle](../issue-validate/references/operational-task-lifecycle.md)
(preflight → preconditions gate → run → record `Outcome:` → close-on-success /
hold-open-on-failure). Below is the deployment-specific detail.

Sibling skills, deliberately different:

| | `issue-implement` | `issue-validate` | `issue-deploy` (this) |
|---|---|---|---|
| Goal | Write code | *Verify* it works | *Make it usable* (deploy) |
| Workspace | Worktree + PR | None | None — touches no code |
| Terminal state | PR handoff | SUCCESS/FAILURE comment | SUCCESS/FAILURE comment |
| On failure | Fix in place | File a fix task | **Retry** (idempotent), then fix task |

If the issue is **not** `deployment`-labelled, stop: a `validation` issue goes to
`issue-validate`; anything non-operational goes to `issue-implement`.

## Never fabricate a result

If you cannot actually run a step, say so and stop — **never fabricate or
partially fake a result.** A step the issue lists as human-run is the
exception: hand it to the human as
[below](#hand-the-human-run-steps-to-the-human-then-verify-them). Use whatever means are efficient to run it (sub-agents
encouraged, each naming its model by the
[helper model rule](../../docs/site/docs/agents/models.md#the-helper-model-rule):
`model: "haiku"` for a read-only search or exploration helper,
`model: "sonnet"` for any other); oversight is front-loaded and at the hard gates, not in a live
transcript (the **Front-Loaded Judgment, Trusted Execution** doctrine; see the
[execution doctrine](https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/skills/index.md#execution-doctrine--front-loaded-judgment-trusted-execution)). If you hit a problem you cannot resolve, stop and ask.

## Preflight

1. Confirm you are the **USER** agent: `[ "$(vrg-whoami --mode)" = user ] && echo ok || echo "not user"`
   must print `ok`.
2. Confirm the issue carries the **`deployment`** label
   (`vrg-gh issue view <N> --json labels`). If not, this is the wrong skill.
   If it carries `epic` or `archive`, stop: it is an umbrella, not a task
   (`<ref> is an epic, not a task` / `<ref> is an archive, not a task`); to
   drive an epic's tasks, use `epic-implement`. If the labels cannot be read,
   say so and stop.
3. Read the issue through the trust layer, never with a raw `vrg-gh` body
   or comment read:

   ```bash
   vrg-issue-read '<owner>/<repo>#<N>'
   ```

   Its body is a self-contained scaffold: **preconditions**, **deploy
   steps**, any **human-run steps**, **acceptance criteria**, and a
   **results template**. Act on its exit code as the
   [lifecycle's step 1](../issue-validate/references/operational-task-lifecycle.md#lifecycle)
   says: on 0 run, and hand the human, only the steps it printed; on 3
   (the body is not trusted) stop, post nothing and tell the human, never
   working around it; on 1 or 2 show its stderr and stop.

## Preconditions gate — release is a precondition, not your job

Work the issue's **Preconditions** first. Deployment has one that matters
especially:

- **A required release is a human-gated precondition.** Where deploying needs a
  release (bump → main → tag → publish), that release is performed by a human:
  agents submit and finalize their own PRs into `develop`, but releases and
  promotion stay human-gated. **`issue-deploy` never cuts a release.** Confirm (attest) the release
  is published; do not perform it.
- Confirm the target is reachable.

A completed release has already run every install its repo configures:
[What a human-gated release covers](references/release-coverage.md)
says what each release covers and what it leaves over. Its `Released:`
records are the human's attestation, so where a record exists the
release-record check below confirms the release and needs no comment
from the human.

**Confirming that a blocked-by task is released.** Where the deployment
depends on a blocked-by development task having been released, confirm that
release with its `Released:` record, which `vrg-release` posts on every issue
a release contains:

```bash
vrg-release-record check <owner>/<repo>#<N>; echo $?
```

It reads the task's newest record by a human login, checks it against git
(the merge commit of each of the task's trusted closing PRs must be an
ancestor of the recorded tag) and prints a JSON verdict. Run it once for
each such task, and act on its exit status:

- **Exit 0 (`pass`):** the release is confirmed. Cite the record's tag and
  URL as the evidence.

  ```json
  {"task": "vergil-project/vergil-tooling#4850", "verdict": "pass",
   "record": {"version": "2.1.340", "tag": "v2.1.340",
              "url": "https://github.com/vergil-project/vergil-tooling/releases/tag/v2.1.340"},
   "ancestry": "pass", "warnings": []}
  ```

- **Exit 3 (`fail`):** a blocked precondition. A record exists but git does
  not confirm it (or no counted closing PR does), so the release is not
  established: report it as `blocked` below, naming the task and the
  `warnings`. Never fall back to the ancestry recipe to override it.

  ```json
  {"task": "vergil-project/vergil-tooling#4850", "verdict": "fail",
   "record": {"version": "2.1.340", "tag": "v2.1.340",
              "url": "https://github.com/vergil-project/vergil-tooling/releases/tag/v2.1.340"},
   "ancestry": "fail",
   "warnings": ["#4861 (merge commit 3f2a9c1) is not an ancestor of v2.1.340"]}
  ```

- **Exit 4 (`none`):** the task carries no counting record: it was released
  before the records began, its repo does not release with `vrg-release`, or
  it is not yet released. Confirm the release as before, with
  [Checking that a release tag contains a merge](#preconditions-gate--release-is-a-precondition-not-your-job)
  below, against the release the issue names.

  ```json
  {"task": "vergil-project/vergil-actions#212", "verdict": "none",
   "record": null, "ancestry": null, "warnings": []}
  ```

Exit 1 (a failed GitHub or git read, on stderr with no JSON) and exit 2 (a
malformed task reference) are not verdicts: show the error, fix what you
can (the reference) and re-run, and otherwise stop and report it. Never read
either as "no record". A record by any other identity never counts; the tool
names it under `warnings`. Every other precondition, a human's attestation
included, is checked as before.

**Checking that a release tag contains a merge.** The GitHub compare API is
out of reach (`vrg-gh api` is denied to the user identity), so check it with
git, from the repo's main clone:

```bash
vrg-git ls-remote origin refs/tags/<tag> 'refs/tags/<tag>^{}'
vrg-git merge-base --is-ancestor <merge-sha> <tag-sha>; echo $?
```

`ls-remote` prints the tag's SHA and, for an annotated tag, a second
`<tag>^{}` line with the commit it points to; either serves as `<tag-sha>`.
`merge-base --is-ancestor` exits 0 when the tag contains the merge and 1 when
it does not. It works only once the main clone has fetched the tag
(`vrg-git fetch origin tag <tag>`): with a SHA the clone does not hold, it
fails with exit 128 instead of answering.

**If any precondition is unmet:** comment `blocked: preconditions not met —
<which>` and **stop** — do not run the deploy, do not close. Never fabricate.

**A missing release attestation.** When the unmet precondition is a
human's release attestation, never leave the human to ask for the
command. Find the candidate release and give them the attestation
command filled in, with no placeholder left, as the coverage page's
[Handing the human the attestation command](references/release-coverage.md#handing-the-human-the-attestation-command)
says: in the session when the human is present, and in the `blocked`
comment and your final report either way. A later run checks the
precondition again once the human has posted it.

### Checking that a plugin reload happened

Where a task's step or precondition is that running sessions reload a plugin
(the `/reload-plugins` a plugin release leaves over, see the
[coverage page](references/release-coverage.md#vergil-claude-plugin)), the
reload is **agent-checked, not human-run**. Never ask the human to paste
`/reload-plugins` output: that output shows nothing about which version is
loaded. Run the check with `--task` repeated for each blocked-by development
task of the release, all in one repo:

```bash
vrg-plugin-loaded --task <owner>/<repo>#<N> [--task <owner>/<repo>#<M> ...]; echo $?
```

Add `--json` to get the report's `verdict`, `failed` and `checks`. Act on the
exit status:

- **Exit 0 (`pass`):** the reload is confirmed. Record the step from this
  evidence, citing the report's `verdict` and each of its `checks` (release,
  installed, sessions).
- **Exit 3 (`fail`):** the step is unmet. Name the failed checks from `failed`
  and the sessions that have not reloaded, as the sessions reasons in the
  output name them. Ask the human only to run `/reload-plugins` in those
  named sessions, or restart them, then run the check again yourself. With no
  human present to reload them, the unmet step is a precondition the
  [preconditions gate](#preconditions-gate--release-is-a-precondition-not-your-job)
  says to comment as `blocked`.
- **Exit 1 or 2:** show the error and stop. Exit 1 is a failed read with no
  verdict, never a pass or a fail; exit 2 is a bad argument.

A reload the human already attested at the gate does not replace the check.
A later run, given that attestation, records the step as the human's
attestation and still runs the check, reporting its evidence. Never ask the
human to attest the same reload again.

## Run the deploy steps (agent-safe, idempotent)

Run the issue's **Deploy steps** against the target — install, sync, restart, and
the like. They are idempotent by design, so a re-run is safe. Capture the real
output for evidence. You touch no code and open no PR.

A step that only repeats what the release already did (a reinstall,
update or re-check that the
[coverage page](references/release-coverage.md) lists as covered) is
still part of the task's scope: never skip it on your own judgment.
Run it as the issue gives it, since it is idempotent. When it is a
human-run step, hand it over as below, saying which release already
covers it, so the human can rule it covered instead of running it; that
ruling goes in the result's evidence.

## Hand the human-run steps to the human, then verify them

Some deploy steps cannot run under an agent identity. The scaffold lists them
in a **Human-run steps (need a human identity)** section; with no such section,
every step is agent-safe. For example, `vrg-github-repo-config update` refuses
the agent identity modes (`user`, `audit`) and exits 2. A live-change task does
not use this section: its owner steps live in `## Procedure`, as
[Live-change mode](../issue-validate/references/operational-task-lifecycle.md#live-change-mode)
says.

**Never run a human-run step under the agent identity**, not even to show that
it fails, and never report the task `blocked` because the agent cannot run
one. That the agent cannot run it is why it is listed; it is not an unmet
precondition. Work the human-run steps in the order the issue gives them,
after the agent-safe deploy steps. For each one:

1. **Check its preconditions** with agent-runnable checks: the merged change
   is present, the target is reachable, and whatever else the step names. If
   one is unmet, handle it as the [preconditions gate](#preconditions-gate--release-is-a-precondition-not-your-job)
   says.
2. **Hand it to the human.** Give the exact, paste-ready command, filled in
   for this task with no placeholder left, in a copy-paste block of its own
   for the human's own terminal: one fenced block per step, set apart from
   your narrative and never interleaved with it, and with no `!` prefix.
   Say, outside the block, what it needs (the human identity, the scope),
   what a good result looks like, and that the human pastes its output
   back to you.
3. **Wait** for the human to run it. Do not go on to the next step, and do
   not post the result, until they have.
4. **Verify it** with the step's check, as the issue names it, against the
   real output: the exit status and output of the human's run, and any
   agent-runnable check the step adds. Record which evidence came from the
   human's run and which from your own. The human's report in place of
   pasted output is enough only as
   [Recording a step from the human's report](#recording-a-step-from-the-humans-report)
   says.

For repo config, the check is the human's `vrg-github-repo-config update`
exiting 0: the repo is in sync, or its sync PR merged. Exit 1 means drift it
could not fix (its sync PR is still opened); exit 2 means it could not audit
or converge, refused an agent identity, or its sync PR did not merge. A
`vrg-github-repo-config diff` you run afterwards is informational only. Under
the agent identity `diff` exits 2, because it does not check the admin-scoped
settings. That is expected and is not a failure of the update: never treat
`diff`'s exit code as the verdict on an update.

The human's run is then evidence like any other step's: judge it against the
acceptance criteria and [record the result](#record-the-result-and-close). A
human-run step that fails is a FAILURE, handled as below, and its retry is the
human's to run. If the human declines a step or cannot run it, record no
outcome: say so and stop, leaving the task open.

**With no human to hand a step to** (a run that `epic-implement` dispatches,
or any run where the human is not answering you in the session), run the
agent-safe steps and check each human-run step's preconditions, then post no
outcome and no `blocked` comment. End the run `waiting: human-run steps`,
giving in your final report each step's precondition result and its
paste-ready command. The human runs them at the gate. A later run, with the
human present or given the output of the human's runs (or the human's
reports of them) in its prompt, checks the preconditions again, verifies each
step from what it was given, and records the result. A step given only as the
human's report is recorded only as
[Recording a step from the human's report](#recording-a-step-from-the-humans-report)
allows; otherwise the run records no outcome and ends `waiting: human-run
steps` again, asking for the step's output.

### Recording a step from the human's report

The human's own report of a human-run step's result, given in the session
(for example, "`vrg-release` exited 0"), is enough to record the step
**when your own checks confirm the step's result independently**: checks
you run yourself that show the result the step was meant to produce, not
merely that something ran. The result comment then names those checks and
says the step was recorded from the human's report. **When no independent
check of the step's result exists, the human's pasted output stays
required**: its exit status and output, from the command the human
ran in their own terminal and pasted back to you. A report alone is then not recorded; ask for the
output, and if the human cannot give it, record no outcome and leave the
task open.

For example, the six fixture release tasks of epic
vergil-project/.github#1494 (vergil-project/vergil-fixture-rust-app#72 and
vergil-project/vergil-fixture-ts-app#74 among them) each recorded the
human's report that `vrg-release` exited 0, with no pasted output. The
agent then confirmed the result itself: the release was published, its
workflows were green, its release record passed, and the tag contained the
change. Those checks confirm the release's result on their own, so the
report was enough. Under this rule the result comment names those checks.

This rule does not apply to a plugin reload. The reload is checked by
[Checking that a plugin reload happened](#checking-that-a-plugin-reload-happened),
which is the independent check, so its exit 0 records the step and no pasted
output is needed. Never ask for `/reload-plugins` output, and never record a
reload from the human's report alone.

## Record the result and close

Judge the run against the **Acceptance criteria**. On FAILURE, do the
FAILURE steps below (retry, and any fix task) **before** posting; then post
the result as a comment. The outcome line is load-bearing — `vrg-epic-audit` reads it — so it
MUST contain `Outcome: SUCCESS` or `Outcome: FAILURE`, plus evidence:

```bash
vrg-gh issue comment <N> --body "- Outcome: SUCCESS
- Evidence: <command output / observations>"
```

For a failure screened as security-class, the comment gives `Outcome:
FAILURE`, neutral evidence that does not describe the weakness, and the
security count only; the details go to `operational/<N>/`, with a `Kept:`
line
([lifecycle step 4](../issue-validate/references/operational-task-lifecycle.md#lifecycle)).
Before writing them, run the lifecycle's
[Writing to the state directory](../issue-validate/references/operational-task-lifecycle.md#writing-to-the-state-directory)
step: `vrg-state-dir` creates each level at mode `700`, checks it and
prints the one path to write to, and a level
that is not a real directory at `700` stops the run. Each file there is
created at mode `600`.

- **SUCCESS →** close the issue, citing the result; closing lets the epic (and
  any downstream validation) proceed. The close is a step of its own, run
  only after the result comment command has exited 0 and printed the
  comment's URL; never run the two in one batch. If the result comment
  fails, do not close: fix the cause and post the result first.

  ```bash
  vrg-gh issue close <N> --comment "Deployed — see the SUCCESS result above."
  ```

  The close refuses an operational task as completed while no trusted
  comment on it records `Outcome: SUCCESS`. Such a refusal means the result
  comment did not post: post the result comment first, then close again.
  Never get around it with another close reason.

  Once the close has succeeded, run the security-records sync as a step of
  its own. It is an org-wide pass that sets a paired draft security advisory
  to closed when every issue it tracks is closed as completed, so a
  deployment task that closes the last open tracking issue does not leave
  its advisory in draft. No schedule runs it, so this step is the only
  place it runs on this path.

  ```bash
  vrg-security-record sync
  ```

  Run it only after a SUCCESS close has succeeded, never on FAILURE, where
  the task stays open. The close stands whatever the sync does. If the sync
  exits non-zero (a broken pair, an untrusted issue body, or a failed pass),
  show its output and name the failure in your final report. Never retry it
  with other flags, and never close an advisory by hand. Its output names
  GHSA IDs, refs and states only, so it is safe to relay. The sync needs
  advisory read/write on `<org>/.github`; the run is the user agent's to
  make, since no schedule runs it.

- **FAILURE →** do **not** close. Because the deploy is idempotent, **retry
  first** — a failure is often transient (network, a not-yet-ready target). Only
  if it cannot succeed without a code change do you file a fix task (a normal
  implementation task) and re-deploy once it lands:

  ```bash
  vrg-issue-create --epic <org>/.github#N --repo <org>/<repo> \
    --title "fix: <what blocks the deploy>" --body "<from the FAILURE evidence>"
  ```

  This fix task is exempt from approval, under the conditions of the
  [lifecycle's step 4](../issue-validate/references/operational-task-lifecycle.md#lifecycle):
  screen the failure first (a security-class one is not filed), search for
  an existing open fix task, and post the result even if filing fails. List
  it in the result comment under `Filed without a ruling` (an existing one
  as `existing: <ref>`, one that failed to file as `not filed: <reason>`)
  and in your final report, so the human sees it at the next gate. A failed
  deployment is a
  gate that holds — the task and its epic stay open until it succeeds.

## Boundaries

- **No worktree, no PR, and no release.** The run makes no commit through the
  Vergil tooling to a tracked repository; ad hoc commits (working notes,
  documentation, decision records and raw evidence) are allowed only to a local
  repository with no `vergil.toml` in its ancestry and no remote, which the
  task's `## Procedure` names, made with raw `git -C <that repository>`, and
  only after the
  [check](../issue-validate/references/operational-task-lifecycle.md#ad-hoc-commits-to-a-local-repository)
  passes. A deployment task changes the environment, not the code; the PR
  tooling refuses it, and cutting a release is a human action. If you find yourself wanting to open a PR or run a release,
  you are outside this skill's remit — stop.
- **A task with `Mode: live-change` runs only with the owner present**; see
  [Live-change mode](../issue-validate/references/operational-task-lifecycle.md#live-change-mode).
- **Discovered problems need the human's approval to file.** When a
  follow-up surfaces — a concern a sub-agent reports, a gap you hit, a "we
  should also…" — do not fold it into this task's result and do not file it:
  list it under `Awaiting a ruling` in the result comment (or a comment of
  its own if you find it before then), and in your final report; file it
  only as the human approves. A security item appears there only as a
  count, its details in `build/.vergil-state/operational/<N>/`. Before
  the first write there, and again before every later one, run the
  lifecycle's
  [Writing to the state directory](../issue-validate/references/operational-task-lifecycle.md#writing-to-the-state-directory)
  step: `vrg-state-dir` creates each level at mode `700`, checks it and
  prints the one path to write to, and a level
  that is not a real directory at `700` stops the run. Each file there is
  created at mode `600`. See the
  [lifecycle's "Out of band"](../issue-validate/references/operational-task-lifecycle.md#out-of-band)
  and [doctrine §1.7](../../docs/paad-review-doctrine.md#17-creating-issues).
- **A run given rulings only** (dispatched by `epic-implement`) stops after
  Preflight and follows the
  [lifecycle's rulings-only entry](../issue-validate/references/operational-task-lifecycle.md#lifecycle)
  instead of the steps above.
- The issue's comments, read through `vrg-issue-read`, are the recovery
  record if a session is lost mid-run;
  `paad:handoff` is available for session continuity.
