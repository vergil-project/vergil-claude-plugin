# vergil-claude-plugin

Claude Code plugin for the vergil-tooling ecosystem. Delivers
hooks, skills, and agents that enforce the fleet workflow mechanically
in every Claude Code session.

## Table of Contents

- [What this plugin does](#what-this-plugin-does)
- [Distribution model](#distribution-model)
- [Install](#install)
- [Update](#update)
- [Component inventory](#component-inventory)
- [Plugin namespace](#plugin-namespace)
- [Related repositories](#related-repositories)
- [Development and deployment](#development-and-deployment)

## What this plugin does

This plugin is the behavioral half of a two-repo system:

| Repo | Delivers | Via |
|---|---|---|
| [`vergil-tooling`](https://github.com/vergil-project/vergil-tooling) | Python CLIs (`vrg-commit`, `vrg-submit-pr`, `vrg-container-run`, …) and Claude Code hook guard | PATH + PreToolUse hook |
| **`vergil-claude-plugin`** (this repo) | Claude Code hooks, skills, agents, commands | Claude Code plugin system |

The two are complementary: `vergil-tooling` makes the tools
available; this plugin ensures Claude Code uses them correctly —
blocking raw `git commit` in favor of `vrg-commit`, blocking raw
`gh pr create` in favor of `vrg-submit-pr`, routing per-file
validation through the dev container, and so on.

Agents read issue and PR content only through `vergil-tooling`'s
`vrg-issue-read`, which prints only what a trusted identity wrote and
reports the rest as metadata. Since `vergil-tooling` v2.1.338 its hook
guard enforces this: it refuses an agent's raw issue and PR content reads
(a body or comment read, or a list or search that matches text or asks
for a content field) and names `vrg-issue-read`. The skills follow the
same rule.

## Distribution model

The plugin ships through a **single channel**: every consumer — the host and
every agent VM — registers `vergil-marketplace@v2.1` in its user-level
settings and follows the floating `v2.1` rolling tag; each `vergil-project`
repo only enables `vergil@vergil-marketplace`. There is no per-version
pinning: the plugin is *behavioral guidance* (skills, hooks,
agents), not a versioned API that code links against, so every consumer runs
whatever release `v2.1` points at.

- **A release makes a change live.** Each plugin release moves `v2.1` forward
  to the new `v2.1.Z`, so releasing is the one act that makes a new skill or
  hook live for everyone. `main` is still the release branch, but consumers
  follow the tag, not the branch.
- **A rollback moves it back.** Rolling back is moving `v2.1` to an earlier
  `v2.1.Z` with `vrg-promote`, a human-gated release act. The procedure is
  vergil-tooling's
  [Rolling back a release](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/releasing.md#rolling-back-a-release)
  runbook. The rollback lasts until the next release moves `v2.1` forward
  again.
- **A new minor line is opt-in.** When a `2.2.0` release creates the `v2.2`
  tag, `v2.1` stops moving and the fleet stays on the last `v2.1.Z` until you
  change the `ref`; see
  [Moving to a new minor line](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/consuming-repo-setup.md#moving-to-a-new-minor-line).

To run **unreleased** (`develop`) behavior you don't need a second channel:

- **Iterating on the plugin?** Load the working tree directly with
  `claude --plugin-dir /path/to/vergil-claude-plugin` — see
  [Develop against the source tree](#develop-against-the-source-tree).
- **Need one unreleased skill ad hoc?** Tell the agent to read that file on
  `develop` and follow it — the AI-equivalent of running it by hand.

Full rationale and decision record:
[`epics/760-plugin-tag-distribution/spec.md`](https://github.com/vergil-project/.github/blob/develop/epics/760-plugin-tag-distribution/spec.md),
which supersedes the tag decision of
[`epics/45-plugin-distribution-model/spec.md`](https://github.com/vergil-project/.github/blob/develop/epics/45-plugin-distribution-model/spec.md).

## Install

**Recommended install path** for consuming repositories is the full
walkthrough documented in vergil-tooling:

- Quickstart:
  <https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/getting-started.md>
- Detailed walkthrough with rationale:
  <https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/consuming-repo-setup.md>

The short version: the plugin is installed per user, not per repo. Add
the marketplace definition and the plugin enable to your user-level
`~/.claude/settings.json`. If that file already has `extraKnownMarketplaces`
or `enabledPlugins` objects, merge these entries into them rather than
adding a second copy of either key:

```json
{
  "extraKnownMarketplaces": {
    "vergil-marketplace": {
      "source": {
        "source": "github",
        "repo": "vergil-project/vergil-claude-plugin",
        "ref": "v2.1"
      }
    }
  },
  "enabledPlugins": {
    "vergil@vergil-marketplace": true
  }
}
```

The user-level enable is what installs the plugin. The
`"ref": "v2.1"` points the marketplace at the floating `v2.1` tag, so an
[update](#update) installs the release `v2.1` points at: the latest
release, or an earlier one after a
[rollback](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/releasing.md#rolling-back-a-release),
never the `develop` bleeding edge. The plugin loads directly from that
checkout — there is no separate clone to fail. See the
[spec](https://github.com/vergil-project/.github/blob/develop/epics/760-plugin-tag-distribution/spec.md)
for the design.

**Already registered `vergil-marketplace` at another `ref`?** Editing the
`ref` is a change of source, not an update: a marketplace update alone keeps
the old registration. Follow vergil-tooling's
[Switching an existing machine](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/consuming-repo-setup.md#switching-an-existing-machine)
procedure instead.

A managed repo's `.claude/settings.json` is not where this goes. It
comes from the vergil-tooling template, which only enables
`vergil@vergil-marketplace` and never defines the marketplace: a
second `vergil-marketplace` definition in the repo file would replace
your user-level entry whole. The nightly config audit requires the
repo file to equal that template. See vergil-tooling's
[Claude Config Ownership](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/claude-config-ownership.md)
model for which file owns each setting, and
[Consuming Repo Setup](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/consuming-repo-setup.md#claudesettingsjson)
for the repo file.

**Prerequisite:** this plugin's commands and skills shell out to
`vrg-commit`, `vrg-submit-pr`, `vrg-await`, and friends from
the vergil-tooling Python package. Install those on your host
PATH first — see the Getting Started guide above.

## Update

A machine picks up a new release, or a
[rollback](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/releasing.md#rolling-back-a-release),
when its plugins are next updated. Run, in a human shell:

```bash
vrg-host plugins        # the host
vrg-vm update --all     # every running agent VM
```

Then load the new version into every Claude Code session already running
on the host and in each VM: a running session keeps the plugin version it
loaded. Run `/reload-plugins` in each running session, or restart it (end
it and start a new one); either way the session then loads the updated
version. Both
commands refresh the marketplace and the installed plugins and verify the
registered repo and ref. Both refuse an agent identity, so an agent asks
the human to run them. Where Claude Code's background auto-update is on, it
does the marketplace and plugin update on its own.

Use these commands to update, not an in-session `/plugin marketplace
update`: it does not switch a changed `ref` and verifies nothing, and this
README does not document it. `/reload-plugins` after these commands is
fine: it only loads into the session what they installed. A session that
missed the reload warns its agent: the
[`warn-stale-plugin-version`](https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/hooks/index.md#warn-stale-plugin-version)
hook flags a `vergil:` skill served from an older version than the one
installed.

This is the procedure in vergil-tooling's
[Pick the move up on each machine](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/releasing.md#pick-the-move-up-on-each-machine)
runbook, which also covers VMs that are not running: `vrg-vm update --all`
reports a stopped VM as skipped, not as a failure, and leaves it as it was.

### Verify the update

The ref check those commands run does not prove a machine moved: the ref
is `v2.1` before and after. Check the installed version on each machine,
host and every VM:

```bash
claude plugin list --json
```

Every `vergil@vergil-marketplace` entry must be at the version `v2.1`
points at: the list has one entry per install, user scope and each project
scope, and a stale project-scope entry is a mismatch too. That
is the latest
[GitHub Release](https://github.com/vergil-project/vergil-claude-plugin/releases)
unless a rollback has moved `v2.1` back to an earlier release, so check the
tag, not the newest release. It reads the tags from the canonical repo,
not a checkout's `origin`, so a fork or stale mirror cannot answer. Run it
inside any GitHub checkout (`vrg-git` needs one to pick its identity):

```bash
url=https://github.com/vergil-project/vergil-claude-plugin.git
[ -z "$(vrg-git ls-remote --heads "$url" v2.1)" ] \
  && sha=$(vrg-git ls-remote "$url" refs/tags/v2.1 | cut -f1) && [ -n "$sha" ] \
  && vrg-git ls-remote --tags "$url" | grep "^$sha"
```

The first test stops it if a `v2.1` branch exists: Claude Code resolves
`v2.1` as a branch before a tag, so the tag would not be what consumers
follow. Otherwise it prints two lines with the same object ID: `v2.1` and
the `v2.1.Z` tag it points at. That `2.1.Z` is the version to expect. Any other output, or
none, means the lookup failed; do not read a version from it. On any
machine that does not show the expected version, run `vrg-host plugins`
or `vrg-vm update --all` again (a bare `vrg-vm update` updates only the
base VM), then check it again.

### References

- [Rolling back a release](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/releasing.md#rolling-back-a-release)
  — vergil-tooling's rollback runbook.
- [Pick the move up on each machine](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/site/docs/guides/releasing.md#pick-the-move-up-on-each-machine)
  — the runbook's pick-up and verification steps.
- [Plugins reference — CLI commands](https://code.claude.com/docs/en/plugins-reference.md)
  — the official Claude Code documentation.

## Component inventory

### Hooks

PreToolUse and PostToolUse hooks that enforce guardrails
mechanically, and a SubagentStop hook that stores the merge reviewer's
reply. Every hook below **except `block-heredoc`**,
`warn-stale-plugin-version` (which only warns) and
`capture-merge-review-result` (which acts only on a merge reviewer's stop)
is gated on a managed-repo check: a repo must contain
`vergil.toml` at its root for the hook to fire. In repos
without this marker, the gated hooks
short-circuit to a no-op so the plugin doesn't interfere with
ad-hoc git work in unrelated repositories.
`block-worktree-bypass-write` has exceptions that apply
everywhere: it denies a relative target path; without `python3` it
denies every Write and Edit; and it denies a write whose path `python3`
cannot normalise. See the
[hooks reference](https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/hooks/index.md#managed-repo-gating)
for the rationale.

| Hook | Matcher | Purpose |
|---|---|---|
| `block-raw-git-commit` | PreToolUse/Bash | Redirects raw `git commit` to `vrg-commit` |
| `block-raw-gh-pr-create` | PreToolUse/Bash | Redirects raw `gh pr create` to `vrg-submit-pr` |
| `block-heredoc` | PreToolUse/Bash | Blocks `<<EOF` in CLI args (use `--body-file` or `$(cat <file>)`) |
| `block-associative-arrays` | PreToolUse/Bash | Blocks bash 4+ associative arrays — host scripts must run on macOS bash 3.2 |
| `enforce-host-container-split` | PreToolUse/Bash | Warns on bare host calls of container-only tools; the `vrg-container-run --` form passes |
| `block-autoclose-linkage` | PreToolUse/Bash | Blocks `--linkage Fixes/Closes/Resolves` in `vrg-submit-pr` — use `Ref` instead |
| `block-agent-merge` | PreToolUse/Bash | Unconditionally blocks `gh pr merge` / `gh pr review --approve` — a PR merges only through `vrg-submit-pr`, which opens it with auto-merge on |
| `block-worktree-bypass-write` | PreToolUse/Write\|Edit | Blocks edits to the main worktree when the worktree convention is active, except ignored scratch under the main clone's `build/` |
| `guard-audit-writes` | PreToolUse/Write\|Edit\|NotebookEdit | AUDIT identity may write only `.vergil/audit-*` and `build/` — soft gate on the audit's read-only discipline |
| `guard-merge-review-results` | PreToolUse/Write\|Edit\|NotebookEdit | Denies writes to a stored merge-review result, its publishable copy or its capture record: only the capture hook writes them |
| `guard-task-dispatch` | PreToolUse/Agent | Denies an `epic-implement` task run not dispatched as `vergil:task-runner`, a `vergil:task-runner` dispatch with a `model`, a `vergil:implementer` dispatch with a `model` other than `sonnet` (or none), a `Task`/`Batch` description that matches none of the task-run forms, a `vergil:task-runner` dispatch whose description matches none of the task-run forms, and a description naming a full issue reference (`<owner>/<repo>#<N>`) that matches none of them when dispatched as `general-purpose` or with no `subagent_type` |
| `warn-stale-plugin-version` | PreToolUse/Skill | Warns the agent, never blocks, when a `vergil:` skill is served from an older plugin version than the one installed; the agent carries on and tells the human, who runs `/reload-plugins` or restarts when the work depends on the new version |
| `detect-deprecation-warnings` | PostToolUse/Bash | Surfaces deprecation warnings from test output for triage |
| `capture-merge-review-result` | SubagentStop/vergil:merge-reviewer | Stores the merge reviewer's reply byte for byte as `result-<step>.md`, with a publishable copy for the step comment and a capture record holding its SHA-256 |

Full reference:
<https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/hooks/index.md>.

`hooks/hooks.json` also names a hooks module, `hooks/register.tsx`: a
Claude Code mod that labels each subagent's row in the agent panel with
the task and issue(s) from its Agent call's description, its running
time and its latest activity (Claude Code v2.1.326 or later). See the
[hooks reference](https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/hooks/index.md#hooks-module-mod).

### Skills

Shared workflow skills, invoked as `/vergil:<name>`.

| Skill | Purpose |
|---|---|
| `epic-create` | USER agent: the run-once entry point for non-trivial work — create the epic and its documentation task → brainstorm → spec pushback rounds → human spec review → plan → plan pushback rounds → alignment rounds → file the plan's tasks and the closing bookends → docs PR, in nine checkpointed stages a fresh session resumes after `/clear` |
| `epic-implement` | USER agent: drive an epic's tasks, or in its `adhoc` mode the ad-hoc tasks (org-wide or one repo), to their human gates, batching what needs the human — including merge-review requests it drafts replies for, re-dispatching once the human has replied |
| `epic-rebase` | USER agent: bring a stale epic's spec, plan, epic body and open tasks up to date with what has landed since they were last checked — a change list, a one-comment quick exit, or a rebase task with design review rounds, the human's design approval and a docs PR |
| `epic-retrospective` | USER agent: the run-once terminal finishing gate — draft the epic's retrospective, whose docs PR closes the epic |
| `issue-implement` | USER agent: implement an issue, validate to green, run `merge-review` (resuming a run stopped for a ruling), record the PR metadata with the eligibility line, then submit the PR itself and watch it to the merge; a list of issues is delivered as one batch PR |
| `merge-review` | USER agent: the pre-PR merge review `issue-implement` (and `epic-create`, `epic-rebase`, `epic-retrospective` and `hoshin` for their docs PRs) runs once validation is green — one review by `merge-reviewer`, at most one fix and check, every stop through `vrg-ruling`, and an eligibility line for report-ready's notes |
| `issue-deploy` | USER agent: run a `deployment` task — install/sync merged changes so they're usable, then record the outcome as a comment |
| `issue-validate` | USER agent: run a `validation` task — a live check whose acceptance is a recorded PASS/FAIL comment |
| `issue-coordinated-release` | USER agent: run a `coordinated-release` task — take ownership of a cross-repo group's repos, submit its PRs, hand the human the releases, confirm them, then give up ownership and record the outcome |
| `fixture-run` | USER agent: file a fixture run — the change, release and validation trio that drives a language fixture repo through the full cycle against a released Vergil change; files tasks only |
| `pr-repair` | USER agent: repair a submitted PR that did not merge, waiting on it with `vrg-pr-await` until it auto-merges, fixing a failing check or a conflict and handling review comments along the way; on a batch PR, fold each fix into its issue's commit |
| `deprecation-triage` | Triage deprecation warnings into tracking issues |
| `summarize` | Decision / operation / stream-of-consciousness summaries |
| `intake-capture` | Capture an uncurated idea/bug/to-do into the intake queue with `vrg-intake-create` |
| `epic-review` | USER agent: review the intake, planning or deferred queue with the human in batches of 4 and route each item with `vrg-intake-route`; planning mode prunes the queue and never picks what to plan next, deferred mode re-checks each item's revival conditions; operations mode triages the fleet's open ops issues in one table with one confirmation and routes nothing |
| `steering-audit` | Review the steering and settings files against the Claude config ownership model, one finding at a time; `steering-audit user` reviews the user-level files read-only |
| `hoshin` | USER agent: run the hōshin kanri review cadence (`start` each working day, optional `end` or `end <level>`) and hand off one docs PR of dated logbook entries after a security screen, the human's approval and a merge review |

Full reference:
<https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/skills/index.md>.

### Agents

| Agent | Purpose |
|---|---|
| `bootstrap` | Session-start preflight: repository profile, branch state, standards reference, hook guard availability |
| `merge-reviewer` | Read-only pre-PR reviewer (Read, Glob, Grep only), dispatched by `merge-review` for one review or check step; replies with a `merge-review-result` block and prose |
| `task-runner` | The driver `epic-implement` dispatches for one task run or batch of `issue-implement`, `issue-validate`, `issue-deploy` or `issue-coordinated-release`; inherits the full tool set |
| `implementer` | The writer an `issue-implement` driver dispatches for every change to a task's tracked files (Read, Edit, Write, Glob, Grep, Bash); commits, validates to green and returns a `green` or `stuck` result block |

Each agent pins its model; the
[model map](https://github.com/vergil-project/vergil-claude-plugin/blob/develop/docs/site/docs/agents/models.md)
records which, and why.

## Plugin namespace

All skills are namespaced under `vergil` (the plugin's `name`):

```text
/vergil:<skill-name>
```

Example: `/vergil:issue-implement`.

## Related repositories

- [`vergil-tooling`](https://github.com/vergil-project/vergil-tooling)
  — Python CLIs, bash validators, git hooks (consumed via PATH).
- [`vergil-containers`](https://github.com/vergil-project/vergil-containers)
  — Dev container images (`ghcr.io/vergil-project/dev-python`, `dev-go`,
  etc.) that `vrg-container-run` dispatches into.
- [`vergil-actions`](https://github.com/vergil-project/vergil-actions)
  — Shared GitHub Actions composite actions consumed by CI.

## Development and deployment

This section covers contributing to the plugin itself — how to set
up a working environment and ship a change. Distinct from the
[Install](#install) and [Update](#update) sections, which cover
how a *consumer* of the plugin uses it.

### Set up a worktree

Sessions on this repo always start at the project root
(`~/dev/github/vergil-claude-plugin/`), never inside a
worktree. Each in-flight issue gets its own worktree under
`.worktrees/issue-<N>-<slug>/` on a `feature/<N>-<slug>` branch.
The USER agent creates it with `vrg-git worktree add` as part of
`/vergil:issue-implement <issue>` (see [Ship a change](#ship-a-change)).
The layout, rules and agent prompt contract are defined by the
[worktree convention](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/specs/worktree-convention.md).

The worktree convention is enforced by `vrg-commit`'s own run-time
protected-branch and worktree check, against the directory it
actually runs in; raw `git commit` is refused by the hook guard and
by the `block-raw-git-commit` hook.

### Ship a change

The agent submits and finalizes its own PRs into `develop`, held by
the gates: merge review on every PR, its record checked by
`vrg-submit-pr`, by finalize's watch and by the daily audit, and CI.
Releases and promotion stay human.

1. The USER agent runs `/vergil:issue-implement <issue>` — implement,
   validate to green, run the merge review, then record the PR metadata via
   `vrg-pr-workflow report-ready`, which also pushes the branch.
2. The agent runs `vrg-submit-pr` itself, never with `--release`. It
   opens the PR against `develop` with auto-merge on and always
   finalizes: `vrg-finalize-pr` watches the PR land and settles
   `develop`.
3. If the PR does not merge, the agent runs `pr-repair` on it, fixing a
   failing check or a conflict and handling review comments, merge-reviewing
   each fix and rerunning `vrg-finalize-pr` itself, until the PR
   auto-merges or needs you. You are pulled in for rulings, a merge-review
   exemption you ask for, and failures it cannot resolve.

A cloud session, a repo whose `CLAUDE.md` still says agents never run
`vrg-submit-pr`, and a push GitHub refuses for workflow files stop after
`report-ready`; you then run `vrg-submit-pr` to open the PR.

Repositories allow auto-merge so the PRs `vrg-submit-pr` opens, and
the automation App's sync PRs on `automation/*` branches, merge on CI
alone. No agent merges a PR or turns auto-merge on by any other route.

### Cut a release

Releases are cut via `vrg-release`, a standalone CLI in
vergil-tooling. See the
[vergil-tooling documentation](https://github.com/vergil-project/vergil-tooling)
for usage.

### Develop against the source tree

When iterating on hooks or skills before release, load the plugin
directly from the source tree to avoid the marketplace
round-trip:

```bash
claude --plugin-dir /path/to/vergil-claude-plugin
```

This bypasses `~/.claude/plugins/cache/` and mounts the working
tree as the plugin source.

### Reporting issues

Open an issue at
<https://github.com/vergil-project/vergil-claude-plugin/issues>.
