# Learned validation conditions

A condition learned from the runs about what a validation check must see
before it passes. Each is written into the
[validation task template](validation-task-template.md#b-validation-task), so every validation task
carries it, and is recorded here, one bullet each, with the runs that found
it:

- **An ops run after the release, when the change touches ops
  workflows.** When the vergil-actions change under validation touches a
  workflow the fixture's `ops.yml` calls, check 2 ("Ops and config sync")
  needs an `ops.yml` run, scheduled or manually dispatched, that started
  after the vergil-actions release under validation and whose log shows
  the workflows resolved that release or a later one that contains it (the
  fixtures call vergil-actions at the rolling series tag, as the
  deployed-version probe says). Until such a run exists, check 2 is blocked, not passed. Found
  by the six validations of epic
  [vergil-project/.github#1494](https://github.com/vergil-project/.github/issues/1494),
  for example vergil-project/vergil-fixture-python-lib#65: each judged a
  scheduled `ops.yml` run that started before the release, so it ran the
  older `v2.1` and the release's new `report-*` jobs never ran on any
  fixture, yet every check 2 passed.
- **Exact versions for a plugin or skill release.** When the change under
  validation ships in a vergil-claude-plugin release (a skill or plugin
  change), the deployed-version probe names the exact plugin version and
  the vergil-tooling (and vergil-actions, if any) versions released with
  it, taken from the `Outcome:` result of each `--after` deployment task
  and the `Released:` records on the development tasks that task is
  blocked by (a deployment task carries no `Released:` record of its own,
  since no release contains it). It then checks that the change
  PR's CI installed that vergil-tooling version or a later release that
  contains it, and that the change PR was opened and merged by the agent
  identity after the plugin release was published. A fixture's CI shows
  the tooling, actions and image versions but never the plugin's, so
  without the release record the plugin version cannot be probed. Found by
  the five validations of epic
  [vergil-project/.github#1384](https://github.com/vergil-project/.github/issues/1384)'s
  Task 19 (vergil-project/vergil-fixture-python-app#32,
  vergil-project/vergil-fixture-python-lib#38,
  vergil-project/vergil-fixture-rust-app#47,
  vergil-project/vergil-fixture-rust-lib#48 and
  vergil-project/vergil-fixture-ts-app#49), whose `--validates` named
  "plugin release B" with no versions, so each rebuilt them from
  vergil-project/vergil-claude-plugin#1207.
- **Read a large run's log one job at a time.** `vrg-gh run view <run>
  --log` on a large run fails with "too many API requests"; list its jobs
  (`vrg-gh run view <run> --json jobs`) and read each with
  `vrg-gh run view <run> --job <id> --log`. Found by
  vergil-project/vergil-fixture-rust-lib#48.
- **A hand-dispatched ops run when the scheduled run is late.** Check 2
  ("Ops and config sync") accepts the latest `ops.yml` run being
  hand-dispatched as well as scheduled, when that run started after the
  release under test (or after the release of the fix it waits on) and every
  job in it succeeded or was skipped by its own condition. A scheduled run
  tests the same released job, so the trigger adds nothing. Found by
  vergil-project/vergil-fixture-python-lib#111 (epic
  [vergil-project/.github#1818](https://github.com/vergil-project/.github/issues/1818)),
  where GitHub started the `6 1 * * *` cron run 16 to 22 hours late on
  2026-12-01 and 2026-12-02, so the validation passed only after a green
  hand-dispatched run was accepted by a scope change.

A run that finds a new condition proposes it under `Awaiting a ruling` on
its validation task, and it is added here, and to the template, as a
learned ready-to-start condition is.
