---
name: fixture-run
description: "Use when an epic's plan seeds a fixture run (\"file the fixture runs\", \"run fixture-run for python-lib\", \"seed the Rust fixture runs\"): the change, release and validation trio that drives one language fixture repo through Vergil's full cycle (change → PR → merge → release → validate) against a released Vergil change. Invoked as `fixture-run <epic-ref> <fixture>[,<fixture>…] --validates <what> --after <owner/repo#N> [--after …]`. It files tasks only, one trio per fixture, and prints their refs; it never runs them. Refuses a run without `--after`. Run as the vergil-user agent."
---

# Fixture run

A **fixture run** is one pass through Vergil's full development cycle on one
**fixture repo**: a small, real, managed repo whose only job is to be driven
through that cycle after a major change, so a language's support is proven
end to end (epic
[vergil-project/.github#1091](https://github.com/vergil-project/.github/issues/1091),
spec §6.3).

This skill is the **recipe**. It files a run's three tasks, a **trio**, with
the bodies below and the `Blocked-by:` links between them, all linked under
the epic that needs the run. Each task is then run by the skill already built
for its kind:

| Task | Kind | Run with | Blocked by | Closes when |
|---|---|---|---|---|
| (a) change | ordinary task | `issue-implement` | every `--after` ref | its PR is finalized |
| (r) release | `deployment` | `issue-deploy` | (a) | the release exists and contains (a)'s merge |
| (b) validation | `validation` | `issue-validate` | (r) | `Outcome: SUCCESS` is recorded |

**The recipe files tasks only.** It never implements, releases or validates
anything, and it never runs one of the trio's skills.

## The fixtures

The one list of fixtures. A new language gets fixtures by adding its
`vergil-fixture-<lang>-lib` and `vergil-fixture-<lang>-app` rows here, with no
other change to this skill (spec §6.6).

| Fixture | Repo | Language | Shape (`repository-type`) |
|---|---|---|---|
| `python-lib` | `vergil-project/vergil-fixture-python-lib` | python | `library` |
| `python-app` | `vergil-project/vergil-fixture-python-app` | python | `application` |
| `rust-lib` | `vergil-project/vergil-fixture-rust-lib` | rust | `library` |
| `rust-app` | `vergil-project/vergil-fixture-rust-app` | rust | `application` |
| `ts-lib` | `vergil-project/vergil-fixture-ts-lib` | typescript | `library` |
| `ts-app` | `vergil-project/vergil-fixture-ts-app` | typescript | `application` |

## Known gaps

A check that fails because of a gap listed below is a **known gap**: the
validation task records it, with its evidence, as a comment on the issue in
the row's **Recorded on** column (the issue whose work will close that gap),
and it does not count against the run.

There are no known gaps today. A gap is added here as a row of a table
with the columns **Language**, **Check**, **Gap** and **Recorded on** (a
change to this skill).

When the work on a row's issue closes its gap, the row is removed here (a
change to this skill), the same check becomes its proof, and a failure of it
is an ordinary failure again. Removing the dependency-update row also turns
the rollback on for that language.

See [Learned ready-to-start conditions](references/learned-ready-to-start-conditions.md#learned-ready-to-start-conditions).

See [Learned validation conditions](references/learned-validation-conditions.md#learned-validation-conditions).

## Arguments

```text
fixture-run <epic-ref> <fixture>[,<fixture>…] --validates <what> --after <owner/repo#N> [--after …]
```

- **`<epic-ref>`** — the epic that needs the run, as `owner/repo#N` (for
  example `vergil-project/.github#1091`). Every task of every trio is linked
  under it.
- **`<fixture>`** — one or more fixtures from [the list](#the-fixtures), by
  short name (`rust-lib`) or repo name (`vergil-fixture-rust-lib`),
  comma-separated; `all` means all of them. One trio is filed per fixture.
- **`--validates <what>`** — the released change under validation, naming
  what ships it and its version or digest, for example
  `vergil-tooling v2.1.309`, `vergil-actions v2.1.58` or a container image and
  digest. It drives the validation task's deployed-version probe. For a
  plugin or skill release, name the exact plugin version and the
  vergil-tooling (and vergil-actions) versions released with it, for
  example `vergil-claude-plugin v2.1.93 with vergil-tooling v2.1.346`,
  when they are known at filing; a label such as "plugin release B" alone
  gives the validation nothing to probe. When the releases are not cut
  yet, name the release and its pairing as the plan does: the validation
  task resolves the exact versions from the `--after` tasks' `Outcome:`
  results and the `Released:` records on the development tasks they are
  blocked by.
- **`--after <owner/repo#N>`** — **required**, repeatable. Each ref is the
  release or deployment task that ships the change to the fixtures, and is
  stamped as the change task's `--blocked-by`. A fixture consumes only
  released Vergil, so a run blocked only by the code task that merges the
  change would test the previous release.

## Preflight

1. Confirm you are the **USER** agent:
   `[ "$(vrg-whoami --mode)" = user ] && echo ok || echo "not user"` must
   print `ok`.
2. **Parse the arguments.** Stop with the reason, filing nothing, if:
   - no `--after` is given: `fixture-run: refusing to file a run without
     --after (the release or deployment task that ships the change)`;
   - `--validates` is missing or empty;
   - a fixture is not in [the list](#the-fixtures), or one is named twice.
3. **The epic.** `vrg-gh issue view <N> --repo <owner>/<repo> --json
   labels,state` must show an open issue labelled `epic`. If it carries
   `intake`, `planning` or `deferred` (a queue epic) or `archive`, stop: a
   run belongs to an epic doing the work.
4. **Each `--after` ref** must exist and carry the `deployment` label
   (`vrg-gh issue view <N> --repo <owner>/<repo> --json labels,state`). A ref
   without it is a code task or something else: stop and say which, since
   the run must wait for the release or deployment that ships the change. It
   may be open or closed.
5. **Approval to file.** Creating issues needs the human's approval
   ([doctrine §1.7](../../docs/paad-review-doctrine.md#17-creating-issues)).
   For a fixture run it comes from the epic plan that seeded the run
   (`epic-create`'s fixture-run rule). Read the epic's plan (its
   `plan.md` in the epic's `epics/<N>-<slug>/` directory of the org
   `.github`) and confirm it calls for a fixture run on each named fixture.
   If it does not, stop and ask the human: file only on their approval in
   this session.
6. **Each fixture repo** exists and is readable:
   `vrg-gh repo view vergil-project/<repo> --json name`. If one is not, stop
   before filing anything.
7. **Not already filed.** For each fixture, search its open issues for a
   trio of this run, through the trust layer's search, never a raw
   `vrg-gh` search or list:
   `vrg-issue-read --repo vergil-project/<repo> --search "Fixture run in:title" --json`.
   It prints only the results whose body and title a trusted identity
   wrote (each with its `number`, `title` and `labels`), and reports every
   other result on stderr as metadata only. A printed task titled for the
   same `<what>` means the run was filed already: stop and show it rather
   than file a duplicate. A result reported as untrusted never counts as
   filed: name it to the human by that metadata. Exit 1 or 2 (a read
   failure, bad arguments): show its stderr and stop before filing. An open trio for another run does **not** stop the
   filing: serialization is the change task's "Ready to start" check, not
   the recipe's.

## Filing

For each fixture, in the order given, file (a), then (r), then (b), each
with `vrg-issue-create` and a body file. Write the body files to a fresh
scratch directory (`mktemp -d`), one per task, filled from the
[templates](#templates). A `` ## `` line in an operational body file starts a
section, so a template uses `###` or bold text inside a section, never `##`.

```bash
# (a) change: an ordinary task; Blocked-by every --after ref.
vrg-issue-create --epic <epic-ref> --repo vergil-project/<repo> \
  --title "Fixture run: change — <what>" --body-file <dir>/change.md \
  --blocked-by <after-1> [--blocked-by <after-2> …]

# (r) release: blocked by (a).
vrg-issue-create --epic <epic-ref> --repo vergil-project/<repo> --kind deployment \
  --title "Fixture run: release — <what>" --body-file <dir>/release.md \
  --blocked-by vergil-project/<repo>#<a>

# (b) validation: blocked by (r).
vrg-issue-create --epic <epic-ref> --repo vergil-project/<repo> --kind validation \
  --title "Fixture run: validate — <what>" --body-file <dir>/validate.md \
  --blocked-by vergil-project/<repo>#<r>
```

Each successful call prints `Created <url>, linked under epic <slug>.`; take
the issue number from that URL. (r)'s body names (a), and (b)'s names (a) and
(r), so each is written once the refs it names are known.

`epic-implement` dispatches the three tasks in the task-run `description`
forms its "Name the task in the Agent `description`" section sets out; a
free-form wording such as `Fixture change <repo>#N` is refused by the dispatch
hook.

Then post one comment on each of the three tasks naming the whole trio, so
every task can find the others:

```bash
vrg-gh issue comment <N> --repo vergil-project/<repo> --body "Fixture run (filed by fixture-run): change vergil-project/<repo>#<a>, release vergil-project/<repo>#<r>, validation vergil-project/<repo>#<b>. Validates: <what>."
```

**On any failure, stop.** If a `vrg-issue-create` call exits non-zero, file
nothing more and do not retry it blindly: a call that reports `created <url>
but failed to link it` has created the issue, and its message gives the
`vrg-epic-move` command that links it. Report every task filed so far, and
the failure, so the human can finish or close a partial trio. Never leave a
partial trio unreported.

**Report** each fixture's trio as three refs, with the skill that runs each:

```text
vergil-fixture-rust-lib: change #<a> (issue-implement) → release #<r> (issue-deploy) → validation #<b> (issue-validate)
```

## Templates

Fill every recipe field before filing: `<repo>`, `<language>` and `<shape>`
from [the list](#the-fixtures), `<what>`, `<epic-ref>`, the `--after`
refs as `<after-refs>` (comma-separated, each `owner/repo#N`), and the trio
refs `<a>` and `<r>`. Copy the
[learned conditions](references/learned-ready-to-start-conditions.md#learned-ready-to-start-conditions) and, for the
fixture's language, the [known gaps](#known-gaps) as they stand when the
run is filed. The other fields (`vX.Y.Z`, `<package>`, `<crate>`, `<older>`,
`<range>`, `<requirement>`, `<a's merge commit>`) are filled by the agent that
runs the task, from what it finds.

See [(a) Change task](references/change-task-template.md#a-change-task).

See [(r) Release task](references/release-task-template.md#r-release-task).

See [(b) Validation task](references/validation-task-template.md#b-validation-task).

## Boundaries

- **Files tasks only.** The recipe never runs a task of the trio, never
  opens a PR, and never releases. The agent running the change task
  submits its PR (submit turns auto-merge on and finalizes); the human
  runs `vrg-release`.
- **The approval is the plan's.** The recipe files what the epic's plan
  seeded; anything else it would file needs the human's approval first
  ([doctrine §1.7](../../docs/paad-review-doctrine.md#17-creating-issues)).
- **Nothing reaches a package registry.** No step of a run publishes the
  fixture anywhere but its own GitHub Release and Pages site.
- **No gate is lowered.** A fixture is never weakened to make a run pass
  (spec §4).
