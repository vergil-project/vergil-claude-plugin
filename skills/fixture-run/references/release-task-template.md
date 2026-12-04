# (r) Release task

````markdown
## Intro

The release task of a fixture run on `vergil-project/<repo>`, validating
**<what>**, filed by the `fixture-run` recipe for <epic-ref>. The human
releases the fixture with `vrg-release`; the agent never cuts a release. Run
it with `issue-deploy`. It closes once the release exists and contains the
change task vergil-project/<repo>#<a>'s merge.

## Preconditions

- The change task vergil-project/<repo>#<a> is closed and its PR is merged to
  `develop`.
- `develop`'s CI is green at that merge, so the release starts clean.
- No other release of the fixture is in flight: no open release tracking
  issue or release PR on the repo.

## Procedure

1. Hand the human the human-run step below and wait for them to report it.
2. Find the new release: `vrg-gh release list --repo vergil-project/<repo> --limit 3`
   names `vX.Y.Z`, and `vrg-gh release view vX.Y.Z --repo vergil-project/<repo>`
   shows it published.
3. Confirm the release's runs have **finished**
   (`vrg-gh run list --repo vergil-project/<repo> --limit 20`). No workflow
   runs on the tag push itself: the release work runs in these, so check
   each:
   - the release PR's CI;
   - the CD run on the push to `main` at the release commit;
   - the runs of the back-merge PR to `develop` and of the
     dependency-update PR that follow the release.

   A release whose runs are queued or still in progress means **blocked,
   not FAILURE**: comment `blocked: preconditions not met — release vX.Y.Z
   still running` and stop; re-run once they have finished.
4. Confirm the release contains (a)'s merge:
   `vrg-release-record check vergil-project/<repo>#<a>` exits 0 (`pass`),
   as `issue-deploy` prescribes; its exit 3 (`fail`) is a blocked
   precondition. Only when (a) carries no record (exit 4), check git
   directly: in a clone of the fixture, `vrg-git fetch origin --tags` then
   `vrg-git merge-base --is-ancestor <a's merge commit> vX.Y.Z` exits 0.

## Human-run steps

- From a clone of `vergil-project/<repo>` on an up-to-date `develop`, run
  the release, with no flags (the dependency update it runs is part of what
  the validation checks):

  ```bash
  vrg-release
  ```

  Check: `vrg-release` exits 0.

## Acceptance

- The GitHub Release `vX.Y.Z` is published and the runs step 3 names have
  finished.
- `vX.Y.Z` contains vergil-project/<repo>#<a>'s merge commit.
- The result records the version as `Released: vX.Y.Z`, with the release
  URL; the validation task reads it.
````
