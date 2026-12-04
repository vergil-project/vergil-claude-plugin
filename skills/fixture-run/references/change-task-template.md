# (a) Change task

Keep only the marked paragraphs for the fixture's language and drop their
`<Python:>`, `<Rust:>` or `<TypeScript:>` markers: **Python** and **Rust**
each roll a dependency back, and so does **TypeScript**, which also keeps
its audit-exception paragraph.

````markdown
A fixture run on `vergil-project/<repo>` (<language> <shape>), validating
**<what>**. Filed by the `fixture-run` recipe for
<epic-ref>; it is the change task of a trio, followed by a release task and a
validation task (see the comment below for their refs). Implement it with
`issue-implement`, exactly like a task on any real repo.

## Ready to start

Before implementing anything, confirm the fixture is in a state from which
the full cycle can begin.

- **Runs on one fixture are serialized, in order.** List the repo's open
  fixture-run tasks:
  `vrg-issue-read --repo vergil-project/<repo> --search "Fixture run in:title"`.
  Group them into runs by the `<what>` in their titles (the three tasks of
  one run share it), leaving out this run's own (named in the trio comment
  below). Another run is **ahead** of this one when its release or
  validation task is open and either:
  - its change task is not in the list: it is closed, so that run is under
    way; or
  - its change task is in the list with a lower issue number than this
    task: it was filed first.

  Start only when no run is ahead. A run filed later that has not started
  never blocks this one,
  so when two runs are filed on one fixture before either starts, the one
  filed first goes first and the other waits for its release and
  validation tasks to close, with no ruling needed. Only another fixture
  run's open release or validation task blocks. `in:title` matches the words
  anywhere in a title, not only at the start, so the search can also list
  a task whose title merely mentions a fixture run. Count only a task
  whose title starts "Fixture run": any other open task on the repo (such
  as a `Validate: …` task an epic files to run after the trio) is
  deliberately not counted and does not block. It shows only trusted results; one it
  reports on stderr as untrusted neither blocks nor counts, and is named
  to the human by that metadata. If it exits non-zero, show its stderr
  and stop.
- Learned conditions (from the `fixture-run` skill):
  <the learned conditions, one bullet each, or "none yet">

If the fixture is not ready (something left open or red from earlier), stop
and work with the human to get it there. Anything broken outside the fixture
is filed, with the human's approval, in the repo that owns it, never fixed
by weakening the fixture. A new condition you had to learn goes under
`Awaiting a ruling` as a proposed addition to the `fixture-run` skill's
learned conditions.

## Change

One small, real change through the normal worktree flow: a new function
(library) or subcommand (application) with its tests, added without
restructuring the program, and keeping coverage at 100%. Validate with
`vrg-container-run -- vrg-validate`, run merge review, and hand off with
`vrg-pr-workflow report-ready`. No gate is lowered or suppressed.

<TypeScript:>
**Audit exception.** The one exception that rule allows, and it covers only
an `.npm-audit-exceptions` entry: the one, with its tracking issue, that
the TypeScript audit condition under "Ready to start" adds for an advisory
with no patched release. A run never adds a `.npm-license-exceptions`
entry. The audit exception is part of this task's scope, as its own
commit. Record it on this issue and in the report-ready notes as one line:
`Audit exception: <GHSA ID> exp:<YYYY-MM-DD> (tracked in <ref>)`.

<Python:>
**Dependency rollback.** In the same change, move one third-party runtime
dependency back to an earlier version **in `uv.lock` only** (for example
`uv lock --upgrade-package '<package>==<older>'`). Leave its declared range
in `pyproject.toml` open, so the release's dependency update has a
guaranteed upgrade to make. The earlier version must be allowed by the
ranges of every package that depends on it (their `[package.metadata]
requires-dist` entries in `uv.lock`) and by `pyproject.toml`; otherwise uv
drops it. After `uv lock`, confirm that `uv.lock` still holds `<older>` for
the package (grep its `[[package]]` entry). If uv kept or re-resolved to a
newer version, pick another package. The earlier version must pass the
vulnerability audit, so the PR never goes red for the wrong reason. Record it
on this issue and in the report-ready notes as one line:
`Rolled back: <package> <locked version> -> <older> (declared <range>)`.

<Rust:>
**Dependency rollback.** In the same change, move one crate back to an
earlier version **in `Cargo.lock` only** (for example
`cargo update --package '<crate>' --precise '<older>'`), staying within its
`Cargo.toml` requirement, so the locked install (`--locked`) still passes:
a transitive crate, or a direct dependency whose requirement's floor is
below its locked version. A crate locked at its own floor cannot be rolled
back without editing `Cargo.toml`, which a run never does. Leaving
`Cargo.toml` as it is gives the release's dependency update a guaranteed
upgrade to make. The earlier version must also satisfy every dependent's
requirement: `cargo update --precise` refuses otherwise, and
`cargo tree -i <crate>` shows the dependents. After the update, confirm that
`Cargo.lock` still holds `<older>` for the crate; if it does not, pick another
crate. The earlier version must pass the cargo-deny audit, so the PR never
goes red for the wrong reason. Record it on this issue and in the
report-ready notes as one line:
`Rolled back: <crate> <locked version> -> <older> (declared <requirement>)`.

<TypeScript:>
**Dependency rollback.** In the same change, move one package back to an
earlier version **in `package-lock.json` only**, leaving `package.json`
unchanged, so `npm ci` still passes and the release's dependency update has
a guaranteed upgrade to make: a transitive package, or a direct dependency
whose range's floor is below its locked version. Both fixtures lock every
direct dependency at its range floor, so pick a transitive package. Pick one
whose every dependent's range allows `<older>` (see `npm ls <package>` or the
`dependencies` entries in `package-lock.json`): for example, ms 2.1.3 ->
2.1.2 fails because debug@4.4.3 requires ms ^2.1.3, and npm prunes the older
version. npm has no single command that moves one locked package back without saving it to
`package.json`, so use a sequence, for example:

```sh
vrg-container-run -- npm install '<package>@<older>' --package-lock-only --save-dev --ignore-scripts
vrg-git checkout -- package.json
vrg-container-run -- npm install --package-lock-only --ignore-scripts
```

Run both npm commands through `vrg-container-run`, never the host's npm:
the host's npm may be older than the image's, which CI and the release's
dependency update use, and an older npm rewrites lockfile fields it does
not know, burying the rollback in unrelated `package-lock.json` changes.

The first command locks the older version and, as a side effect, adds it to
`package.json`. Restoring `package.json` and re-locking keeps the older
version, because it still satisfies the dependency graph. Before committing,
check that `package.json` is unchanged
(`vrg-git diff --quiet -- package.json` exits 0) and that
`package-lock.json` locks `<package>` at `<older>`. If it does not, pick
another package and start over. The earlier version must pass the npm audit
and the license gate, so the PR never goes red for the wrong reason. Record it on this
issue and in the report-ready notes as one line:
`Rolled back: <package> <locked version> -> <older> (transitive)`, or
`(declared <range>)` for a direct dependency.

## Submit and merge

After report-ready, the agent running this task submits the PR with
`vrg-submit-pr`, as `issue-implement` says, which opens it with auto-merge
on and always finalizes. The PR squash-merges by itself once its CI is
green. `vrg-finalize-pr` watches it, then settles `develop` and closes this
task; it never merges. The fixture's release stays with the human (the
release task).
````
