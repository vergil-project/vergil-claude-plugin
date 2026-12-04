# Learned ready-to-start conditions

"Ready to start" (the change task's first step) has one defined rule: runs on
one fixture are serialized, in an order the rule gives (a run under way
first, then filing order), so two overlapping runs never block each other.
Every other condition is learned from the runs
and recorded here, one bullet each, with the run that found it:

- The fixture's managed files match the released vergil-tooling: run
  `vrg-github-repo-config diff` yourself and see `local: compliant`. Under
  the agent identity it prints the `local:` verdict, then exits 2 only
  because the remote settings that need `administration=read` go
  unchecked; that exit alone does not fail the condition. Only those
  admin-only remote settings rest on the human's own run of the check or
  their sync, cited by its PR. If there is `local` drift, stop: the human
  syncs the files with `vrg-github-repo-config update` (merged as its own
  `chore(repo-config)` PR) first. Found by
  vergil-project/vergil-fixture-rust-app#20; the agent-run check by
  vergil-project/vergil-fixture-rust-lib#46,
  vergil-project/vergil-fixture-python-app#30,
  vergil-project/vergil-fixture-rust-app#45,
  vergil-project/vergil-fixture-python-lib#36,
  vergil-project/vergil-fixture-ts-app#47 and
  vergil-project/vergil-fixture-ts-lib#46.
- The serialization check runs through the trust layer, as
  `vrg-issue-read --repo vergil-project/<repo> --search "Fixture run in:title"`.
  A trio filed from an older template may carry
  `vrg-gh issue list --search "Fixture run in:title"` instead, which the
  hook guard refuses as a raw-content read: run the `vrg-issue-read`
  equivalent in its place. Found by
  vergil-project/vergil-fixture-python-app#30.
- A trio filed from an older template may carry the unordered serialization
  rule, under which two runs filed before either starts block each other:
  apply the ordered rule of the change template's "Ready to start" in its
  place. Found by epics vergil-project/.github#1174 and vergil-project/.github#1281.
- **TypeScript only:** `develop` passes the audit before the change starts.
  Run `vrg-container-run -- vrg-validate --check audit` on an up-to-date
  `develop` (the change worktree before its first commit will do). The
  audit stage runs both the npm audit and the license gate
  (`vrg-npm-license-gate`). If the license gate fails, stop and report it
  to the human: a fixture run never adds a `.npm-license-exceptions`
  entry. If the npm audit fails on a high or critical advisory:
  - **No patched release** of the vulnerable package exists: acknowledge
    the advisory as a trivy CVE with no fix is acknowledged, per the
    human's
    [ruling on vergil-project/.github#1218](https://github.com/vergil-project/.github/issues/1218#issuecomment-6980349718).
    That ruling sets the policy; it is not approval to file. Stop and list
    the advisory under `Awaiting a ruling` on the change task
    ([doctrine §1.7](../../../docs/paad-review-doctrine.md#17-creating-issues)),
    giving its GHSA ID, the dependency path, the proposed tracking-issue
    title and the proposed `.npm-audit-exceptions` entry with its expiry.
    Only once the human approves, file the tracking issue in the
    fixture's ad-hoc epic
    (`vrg-issue-create --epic adhoc --repo vergil-project/<repo>`), then,
    before the change, add the entry on the change branch as its own
    commit: the GHSA ID, an expiry at most 90 days after the day it is
    written, the tracking issue and the reason, with the justification and
    the removal condition in a `#` comment above it. The format and the
    rules are vergil-tooling's
    [TypeScript audit exceptions](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/validation-matrix.md#typescript-audit-exceptions)
    and
    [Audit exceptions](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/standards/development/typescript/overview.md#audit-exceptions).
    Re-run the audit stage; it must pass.
  - **A patched release exists**: this is not an exception case. The fix
    is a dependency update, not this run's change: stop and report it to
    the human.

  Found by vergil-project/vergil-fixture-ts-lib#10, whose `develop`
  already failed the audit on GHSA-fc5q-39xc-vjpf (tracked in
  vergil-project/vergil-fixture-ts-lib#20), as did the ts-app run of the
  same epic.

A run that finds a new condition lists it under `Awaiting a ruling` on its
change task
([doctrine §1.7](../../../docs/paad-review-doctrine.md#17-creating-issues));
once the human approves, it is added here through an ordinary task in
vergil-claude-plugin. The recipe copies this list into every change task it
files, less any bullet marked for another language.
