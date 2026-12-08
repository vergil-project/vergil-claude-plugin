# (b) Validation task

The known-gaps line is the fixture language's rows of [Known gaps](../SKILL.md#known-gaps),
each with its **Recorded on** issue, or `none` for a language with no row.

````markdown
## Intro

The validation task of a fixture run on `vergil-project/<repo>`
(<language> <shape>), validating **<what>**, filed by the `fixture-run`
recipe for <epic-ref>. Change task vergil-project/<repo>#<a>, release task
vergil-project/<repo>#<r>. Run it with `issue-validate`: it only checks and
records, with no worktree, no commits and no PR.

## Preconditions

A machine probe; check each before anything else, with evidence.

- The fixture repo exists and this session can clone it.
- `develop` and `main` exist.
- `vergil.toml` has `repository-type = "<shape>"` and `primary-language = "<language>"`.
- The release task vergil-project/<repo>#<r> is closed with
  `Outcome: SUCCESS`, and the release it recorded (`Released: vX.Y.Z`)
  contains the change task vergil-project/<repo>#<a>'s merge.
- The release's runs have **finished**. No workflow runs on the tag push
  itself: the release work runs in the release PR's CI, the CD run on the
  push to `main` at the release commit, and the runs of the back-merge PR to
  `develop` and of the dependency-update PR that follow the release. A
  release whose runs are queued or still in progress is blocked, not
  FAILURE.
- **Deployed-version probe.** <what> is what the fixture actually consumed
  in the runs this task judges (the change PR's CI and `main`'s CI for the
  release). The fixtures consume only released Vergil: their workflows call
  vergil-actions at the rolling series tag, `setup/vergil` installs the
  vergil-tooling version the `[dependencies].vergil` pin in `vergil.toml`
  resolves to, and CI runs on the `prod-*` images. Show, from those runs'
  logs, that the vergil-tooling version the "Install vergil-tooling" step
  installed, the vergil-actions tag the workflows resolved, or the image
  digest the jobs pulled is <what> or a later release that contains it. A
  probe that cannot show it is blocked: never validate against the previous
  release.
- **Plugin or skill release.** When <what> ships in a vergil-claude-plugin
  release, a fixture's CI shows the tooling, actions and image versions but
  never the plugin's, so the probe goes on from the release record. Each
  `--after` task (<after-refs>) is a deployment task, which no release
  contains, so it carries no `Released:` record of its own: read its
  `Outcome:` result, which names the release versions, and the
  `Released:` records on the development tasks it is blocked by, which
  `vrg-release-record check <task ref>` confirms. Read both with
  `vrg-issue-read`.
  - Name the exact plugin version (`vergil-claude-plugin vX.Y.Z`) and the
    vergil-tooling (and vergil-actions, if any) versions released with it,
    each with its release URL and the record it was taken from.
  - Show from the change PR's CI log that "Install vergil-tooling"
    installed that vergil-tooling version or a later release that contains
    it.
  - Show that the change PR (vergil-project/<repo>#<a>'s PR) was opened and
    merged by the agent identity, not the human, after the plugin release
    was published: its author, its merger, and its `createdAt` and
    `mergedAt` against the release's `publishedAt`.

  If the record does not name the versions, or any of these cannot be
  shown, the probe is blocked.

## Procedure

Check each, in order, and record the evidence for each (links, run IDs, tag
names, versions). Read a large run's log one job at a time, with
`vrg-gh run view <run> --job <id> --log` for each job
`vrg-gh run view <run> --json jobs` lists: a whole-run `--log` fails on a
large run with "too many API requests".

1. **CI gates.** Every required CI gate passed on the change PR and on
   `main` at the release. For a library, the CI matrix ran every version in
   the language's window (the versions `setup/vergil`'s resolver step logged).
2. **Ops and config sync.** The fixture's latest `ops.yml` run is green,
   whether it was scheduled or hand-dispatched, and every automated
   config-sync PR opened since the previous fixture run's validation on this
   repo (or, for the first run, since the repo was created) merged on its
   own. A sync PR opened by a hand-run `vrg-github-repo-config update` counts
   too, when it merged through auto-merge, the same as one the scheduled job
   opened. A hand-dispatched run counts only if it started after the release
   under test (or after the release of the fix it waits on) and every job in
   it succeeded or was skipped by its own condition. A scheduled run tests
   the same released job, so the trigger adds nothing: a hand-dispatched run
   that meets these conditions stands in for a late scheduled one. When
   <what> is a vergil-actions change that touches a workflow `ops.yml` calls,
   the run judged must be an `ops.yml` run, scheduled or hand-dispatched, that
   started after <what> was released and whose log shows the workflows
   resolved <what> or a later release that contains it. An `ops.yml` run
   that started before <what> was released ran an older release and proves
   nothing about the change. Until such a run exists, this check is
   blocked, not passed: comment `blocked: preconditions not met — no
   ops.yml run since <what>` and stop; the human can dispatch one (learned
   from the validations of vergil-project/.github#1494, for example
   vergil-project/vergil-fixture-python-lib#65).
3. **Release.** The release produced the `vX.Y.Z` tag, the GitHub Release
   with its CI evidence bundle attached, the back-merge to `develop` with its
   version bump, and the moved `vX.Y` tag (it resolves to `vX.Y.Z`'s commit).
4. **Evidence bundle.** The bundle's contents match the fixture's language:
   the tools it names and the reports it holds come from <language>'s
   `vrg-validate` gates (the ones the fixture's CI ran), not merely a bundle
   that exists.
5. **Dependency update.** The release's dependency-update stage brought the
   dependency the change task rolled back (its `Rolled back:` line) up to the
   newest version its declared range allows, through its usual PR. A
   `(transitive)` package has no declared range: the update moves it to at
   least the version locked before the rollback, in a dependency-update
   commit that names it. Other packages may move in the same update; that
   is expected. Record the versions before and after, and the PR.
6. **Docs.** The fixture's docs site was published for the release
   (its Pages deployment run succeeded and the site serves it).
7. **Nothing published to a package registry.** No crates.io, PyPI, apt/dnf
   index or container-registry upload: the release workflow ran no registry
   upload, `vergil.toml` has no `[package]` table, and no registry holds the
   fixture's package. The release's provenance attestation and the
   fixture's own Pages site are not artifacts in this sense.

**Known gaps** for <language>: <the language's known-gap rows, each with
its Recorded on issue, or "none">. A check that fails only because of one of
these known gaps is reported as a known gap: post its evidence as a comment
on the row's issue and list it in the result. It does not count as a
failure.

## Acceptance

- `Outcome: SUCCESS` only if every precondition passed and every check
  passed or is a known gap, each known gap listed in the result as
  `Known gap: <check> — <link to its comment on the row's issue>`.
- Otherwise `Outcome: FAILURE`. File each failure in the repo that owns the
  broken behaviour (for example vergil-tooling or vergil-containers), never
  in the fixture, as `issue-validate`'s failure fix tasks. If the right fix
  is in the fixture itself (for example, a dependency the fixture uses was
  withdrawn), it is a separate, ordinary task in the fixture's ad-hoc epic
  (`vrg-issue-create --epic adhoc --repo vergil-project/<repo>`). A run never
  weakens the fixture to make itself pass.
````
