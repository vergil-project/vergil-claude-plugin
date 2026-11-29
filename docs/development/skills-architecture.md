# Skills architecture — audit and rationalization

> **Historical record.** This document is kept as the record of an
> earlier audit and is superseded as a whole by the current skills.
> Nothing in it describes how the plugin works today: for the current
> skills, their workflow and their boundaries, see the
> [skills reference](../site/docs/skills/index.md).

This document captures a deliberate, process-first design for the
skills exposed by this plugin. It exists because the catalog grew
emergently — `branch-workflow` → `pr-workflow` → `publish` →
`dependency-update` happens to compose, but no one designed it as
a chain. Several skills predate the architectural changes shipped
in v1.4.3 / v1.4.4 (host-vs-container split, managed-repo gating,
worktree convention, plugin-update sequence).

The audit is deliberate: define the actual development+deployment
process first, then map it to skills. Tracking issue:
[#114](https://github.com/vergil-project/vergil-claude-plugin/issues/114).

## Part 1 — Process map

The end-to-end process spans four distinct lifecycles. Each has
its own cadence and entry point. Skills should encapsulate phases
within a lifecycle and surface explicit hand-offs across lifecycles.

### Lifecycle A: Issue lifecycle

Cadence: continuous. Trigger: a need surfaces (a bug observed, a
feature requested, a deprecation warning, a release follow-up).

| Phase | Purpose | Hand-off |
|---|---|---|
| A1. File a structured issue | Capture the need with all required fields, classify, prioritize, link to a project | → B1 (when picked up for work) |
| A2. Triage incoming signals | Specific signal sources (deprecation warnings, CI failures, etc.) feed into A1 with pre-filled context | → A1 |

### Lifecycle B: Work cycle

Cadence: per-issue, from start of work through merge. Trigger: an
agent or human picks up an issue.

| Phase | Purpose | Hand-off |
|---|---|---|
| B1. Set up workspace | Resolve issue → branch name → **worktree** on a feature branch tied to the issue. One worktree per issue, never on `develop`/`main`. | → B2 |
| B2. Develop | Edit, validate (`vrg-container-run -- vrg-validate`), iterate, commit (`vrg-commit`). Multiple commits OK. | → B3 |
| B3. Submit | Push, create PR via `vrg-submit-pr`, link issue with `Fixes`/`Closes`/`Resolves`/`Ref`. Wait for CI green. **Human reviews and merges feature/bugfix PRs.** | → B4 (after merge) |
| B4. Finalize | `vrg-finalize-repo`: pull develop, delete merged feature branch, prune worktrees and remotes. | → exit work cycle |

> **Superseded (B2–B4).** The 2.1 workflow spec
> (`docs/specs/2026-06-04-vergil-2.1-workflow-and-skill-rationalization-design.md`)
> set the 2.1 develop/submit/finalize flow: the agent hands off with
> `vrg-pr-workflow report-ready` (it writes `.vergil/pr-workflow.json`),
> the human runs `vrg-submit-pr`, and finalization is `vrg-finalize-pr`
> (`vrg-finalize-repo` no longer exists). Since epic
> [vergil-project/.github#1218](https://github.com/vergil-project/.github/issues/1218),
> `vrg-submit-pr` turns auto-merge on for every PR it opens and runs
> `vrg-finalize-pr` every time, which waits for the merge and settles
> `develop`. This table is retained as the audit-time record.

### Lifecycle C: Release cycle

Cadence: periodic (per maintainer's tempo). Trigger: enough merged
work on `develop` to justify a release.

| Phase | Purpose | Hand-off |
|---|---|---|
| C1. Prepare release | Open release tracking issue. Run `vrg-prepare-release` (host-direct). Creates release branch + PR to `main` + changelog. | → C2 |
| C2. Merge release PR | `vrg-merge-when-green` polls CI and merges (the release-workflow exception to "humans merge human PRs"). | → C3 |
| C3. Merge bump PR | `publish.yml` opens a `chore/bump-version-<next>` PR. `vrg-merge-when-green` it. | → C4 (parallel with publish.yml's slow async work) |
| C4. Confirm publish | Wait for `publish.yml` on `main` to succeed. Verify tag, develop tag, GitHub Release, package artifact, **`docs.yml`** completion (#84). | → C5 |
| C5. Dependency refresh | Optional: Branch off develop, sweep dependencies, validate, submit via B-cycle (bare or via `dependency-update`). | → C6 |
| C6. Close & finalize | Close the tracking issue with summary (#83). `vrg-finalize-repo`. **Tell user to run `/plugin marketplace update` → `/plugin update` → `/reload-plugins`** (#105). | → exit release cycle |

> **Superseded (C1–C6).** Releases are cut via `vrg-release`
> (vergil-tooling); `vrg-prepare-release` and `vrg-merge-when-green`
> no longer exist. This table is retained as the audit-time record.

### Lifecycle D: Cross-cutting

Always available, not lifecycle-bound:

- **Summarization** — capture decisions, operations, or
  stream-of-consciousness in canonical structured form.

### Hand-offs that need to be explicit

The seams between phases are where skills fail today:

1. **A1 → B1**: When an issue is created (via `vrg-issue-create`),
   the natural next step is to start work on it. Today the user
   invokes them separately.
2. **B3 → B4**: After merge, `vrg-finalize-repo` runs. PR-workflow
   says this; agents sometimes forget.
3. **B4 → A1 (cross-repo)**: Sub-issues created by `branch-workflow`
   tie back to the parent issue's project. Hand-off only happens
   correctly because `branch-workflow` is verbose about it.
4. **C1 → C2 → C3 → C4**: The release skill drives all four
   internally. The seam with B-cycle (people doing B-work while
   release is in flight) is not protected.
5. **C5 → B-cycle**: Phase 5 of publish says "submit via
   pr-workflow" — that's a chain the audit needs to either
   formalize or remove.
6. **C6 → consumers**: The post-publish `/reload-plugins`
   instruction (#105) is the producer-to-consumer hand-off the
   release skill currently does not surface.
7. **A2 (deprecation) → A1**: The `detect-deprecation-warnings`
   PostToolUse hook fires; the agent should invoke
   `deprecation-triage`. The hook→skill seam is implicit.

## Part 2 — Skills inventory

For each skill, what it does today, what's changed since it was
last meaningfully updated, runnability, status, and which open
issues it folds in.

### branch-workflow

**What it does today.** Resolves an issue (repo URL, project URL,
or number), creates sub-issues for cross-repo work, checks for
existing branches, creates a new `feature|bugfix|hotfix` branch
named `<type>/<N>-<slug>`, pushes it.

**What's changed since.**

- The worktree convention (every branch lives in
  `.worktrees/issue-<N>-<slug>/`) is now policy. The skill still
  uses `git checkout -b` + `git push -u origin`, which fights
  the convention.
- Host-vs-container framing intro (#96) is outdated — claims
  "almost all commands run inside the dev container," contradicted
  by the body which correctly invokes `gh` host-direct.
- Extensive sub-issue / project-resolution logic is unchanged and
  works correctly.

**Slash-command runnability.** Partial. A user can type
`/vergil-tooling:branch-workflow` with an issue reference, but
the result is a non-worktree branch — incompatible with how
parallel work has to flow under the worktree convention. Cold-call
needs the worktree-aware flow before this is fully runnable.

**Status (audit): MAJOR REWRITE.**

**Updated decision (post-audit, 2026-04-27): ELIMINATED.** The
user pushed back on whether this skill earns its independent
existence — it was rarely invoked as a slash-command, and its
substantive content is mostly agent-instruction reference. The
skill has been removed; the substance now lives at
`docs/development/starting-work-on-an-issue.md` (since retired in [#834](https://github.com/vergil-project/vergil-claude-plugin/issues/834) in favour of `/vergil:issue-implement`),
referenced from `CLAUDE.md` and `pr-workflow`'s preflight. Catalog
gets one smaller; the agent reference lives where it's
consulted.

**Resolved:**
[#55](https://github.com/vergil-project/vergil-claude-plugin/issues/55).

### pr-workflow

**What it does today.** Pre-submission validation, push, create PR,
**enable auto-merge**, finalize via `vrg-finalize-repo`.

**What's changed since.**

- Auto-merge was disabled fleet-wide. Current policy: humans review
  and merge feature/bugfix PRs; only release-workflow PRs get
  agent-merged via `vrg-merge-when-green`. **The skill's
  "Enable auto-merge immediately" step is wrong.**
- No worktree-convention awareness: doesn't acknowledge that the
  branch lives in `.worktrees/<...>/`, doesn't drive PR creation
  or finalization from that directory.
- No CI-green-wait notification gating (#85): skill returns control
  to the user after submission without indicating CI status.
- Submission step says "Push and create the PR" without naming
  `vrg-submit-pr`. Indirection that opens the door to bypass.
- Host-vs-container framing intro outdated (same as
  `branch-workflow`).
- Finalization step was patched in
  [PR #97](https://github.com/vergil-project/vergil-claude-plugin/pull/97)
  to drop the `vrg-docker-run --` prefix; the rest is stale.

> **Superseded (auto-merge).** The auto-merge policy above has since
> reversed. Since epic
> [vergil-project/.github#1218](https://github.com/vergil-project/.github/issues/1218),
> the human's `vrg-submit-pr` turns auto-merge on for every PR it opens
> (squash for a single-issue PR, rebase for a batch PR), and GitHub
> merges the PR once its required checks pass. Agents still never
> submit or merge a PR. The `pr-workflow` skill no longer exists: the
> agent's side of the flow is now `issue-implement` and `pr-repair`.
> This entry is retained as the audit-time record.

**Slash-command runnability.** No. The skill's current text would
have an agent enable auto-merge — directly violating the current
"humans merge" policy. Cannot be cold-invoked without an immediate
correction from the user.

**Status (audit): MAJOR REWRITE.**

**Status (post-audit): COMPLETE.** Rewritten in this PR series
(step 2 of the attack order). New scope: submit + wait for CI
green + hand off to user; finalization is a "after the merge"
follow-on triggered by the user's merge confirmation. The
obsolete `stop-guard-finalization.sh` Stop hook (which would
have fired on every correct exit under the new posture) was
deleted as part of the same change. The catalog still contains
`pr-workflow`; only its scope shifted.

**Resolved:**
[#56](https://github.com/vergil-project/vergil-claude-plugin/issues/56),
[#85](https://github.com/vergil-project/vergil-claude-plugin/issues/85).

### publish

**What it does today.** Drives the full release cycle (Phases 1–6)
for library/tooling repos and a docs-only mode for documentation
repos. Includes preflight, version override, failure handling,
and dependency-update hand-off.

**What's changed since.** The host-vs-container split landed in
[PR #97](https://github.com/vergil-project/vergil-claude-plugin/pull/97);
that section is current. Outstanding issues:

- **Phase 6 doesn't auto-close the tracking issue** with a phase
  summary (#83). Today the agent does this manually if it
  remembers — cf. the v1.4.3 and v1.4.4 release tracking issues
  this session.
- **Phase 4 doesn't sanity-check `docs.yml`** completion (#84).
  Only verifies `publish.yml`. The docs deploy is a separate
  workflow that can fail independently.
- **No post-publish reload-plugins step** (#105). The release
  isn't "done" from the consumer's perspective until consumers
  run the three-step refresh — and the skill doesn't tell the
  agent to surface this.
- **Phase 5 dependency refresh** is currently described as "submit
  via `pr-workflow`" — a brittle chain when `pr-workflow` is itself
  in rewrite.

**Slash-command runnability.** Yes for the happy path (the v1.4.3
and v1.4.4 releases this session ran cleanly under it). Three
gaps above are tracked patches, not blocking.

**Status (audit): PATCHES.**

**Status (post-audit): COMPLETE.** All three patches landed in
the step-3 PR. Phase 4 now blocks on both `publish.yml` and
`docs.yml`; Phase 6 closes the tracking issue with summary
before `vrg-finalize-repo`; new Phase 7 surfaces the
consumer-refresh sequence explicitly. `pr-workflow` got a
matching post-merge docs-deploy verification step.

**Resolved:**
[#83](https://github.com/vergil-project/vergil-claude-plugin/issues/83),
[#84](https://github.com/vergil-project/vergil-claude-plugin/issues/84),
[#105](https://github.com/vergil-project/vergil-claude-plugin/issues/105).

### dependency-update

**What it does today.** Lists six high-level steps (collect signals,
update, regenerate, validate, submit PR, handle failures via
anchored records). Mostly references external docs.

**What's changed since.** The host-vs-container split affects
which validators the workflow invokes. The skill predates
`vrg-validate` being canonical.

**Slash-command runnability.** No. The skill is too thin to drive a
session — it doesn't say *how* to update Python deps vs. CI action
versions vs. doc-toolchain pins. Each category needs its own
concrete commands.

**Status (audit): REWRITE / EXPANSION.**

**Status (post-audit): COMPLETE.** Full rewrite. The skill now
encodes concrete commands per dependency category (library deps
via `uv lock --upgrade`, CI action pins, runtime versions, doc
toolchain, linters, test frameworks, build tools). Validation
uses `vrg-validate`. Failure handling structured around the
anchored dependency record workflow. Anchor review is a
first-class section: every sweep checks existing anchors for
exit-criteria resolution. Submission hands off explicitly to
`pr-workflow`.

**Folds in:** none currently filed; the audit surfaces this.

### deprecation-triage

**What it does today.** Defines a triage workflow for deprecation
warnings: search for existing issue, defer-or-fix decision,
suppression rules, issue template.

**What's changed since.** The
`detect-deprecation-warnings.sh` PostToolUse hook surfaces
warnings into agent context. The hook→skill seam is implicit; no
explicit pointer in either direction. Otherwise unchanged.

**Slash-command runnability.** Yes for the core triage flow when
invoked with a warning in hand.

**Status (audit): MINOR POLISH.**

**Status (post-audit): COMPLETE.** Added a "When to use" section
naming the `detect-deprecation-warnings` PostToolUse hook as the
primary trigger, with a note that the skill can also be invoked
directly for warnings outside the hook's scope.

**Folds in:** none currently filed.

### project-issue

**Status: ELIMINATED.** The skill was a thin wrapper around raw issue
creation with guided questions. After GitHub Projects
integration was stripped (step 5), the remaining value did not
justify a dedicated skill — agents already create well-structured
issues without it. The skill directory was removed; issue creation
is now handled directly via `vrg-issue-create` (and `vrg-epic-create` /
`vrg-intake-create` for epics and intake captures).

### summarize

**What it does today.** Three modes: `decisions`, `operations`,
`soc`. Each has a structured output template.

**What's changed since.**
[#58](https://github.com/vergil-project/vergil-claude-plugin/issues/58):
unclear relationship with a project-local `soc-capture` skill in
`the-infrastructure-mindset`. Per the issue body, the user's
primary use case is the SOC voice→text→article pipeline; decisions
and operations modes may be unused.

**Slash-command runnability.** Yes for SOC mode (the load-bearing
use case). Decisions and operations modes are functional but
unused.

**Status (audit): INVESTIGATE + DECIDE.**

**Status (post-audit): COMPLETE.** Decision **A** (keep all three
modes; SOC stays unified with the rest of the skill). The
investigation surfaced a small surprise: there is no `soc-capture`
or `summarize-soc` skill anywhere in the fleet — the names are
dangling references in `the-infrastructure-mindset`'s `CLAUDE.md`,
`AGENTS.md`, and `skills/article-workflow/SKILL.md`. The
mechanism that has been doing SOC capture all along is this
skill's SOC mode.

Plugin-side change: added a "Canonical SOC capture for the fleet"
section to the SOC mode that explicitly names the dangling
references and links to #58 for the rationale.

Cross-repo follow-up filed as
[the-infrastructure-mindset#165](https://github.com/wphillipmoore/the-infrastructure-mindset/issues/165)
to fix the stale references in that repo. Out of scope for this
plugin PR.

**Resolved:**
[#58](https://github.com/vergil-project/vergil-claude-plugin/issues/58).

## Part 3 — Coverage gaps

Phases or hand-offs the current catalog doesn't cover.

### Gap 1 — B2 (develop loop)

There is no skill that encodes "edit, validate, iterate, commit"
as a structured cycle. Today this is the agent's default behavior;
the question is whether to leave it implicit or formalize it.

**Recommendation:** leave implicit. Trying to encode a
"development" skill would either be too thin (re-stating "edit
files until tests pass") or too prescriptive (locking in a TDD
cadence that some changes don't need). paad's `agentic-review`
is not used: the fleet has dropped it (a recorded deviation), and a
task branch is reviewed before handoff by vergil's own
`merge-review` instead. paad's `vibe` is considered, not
integrated. Both decisions are in
[paad-policy §7](../paad-policy.md#7-other-paad-skills).

### Gap 2 — A1→B1 chaining

**Resolved.** `project-issue` was eliminated (#275). Issue
creation is now direct (`vrg-issue-create`); starting work follows
`docs/development/starting-work-on-an-issue.md` (since retired in [#834](https://github.com/vergil-project/vergil-claude-plugin/issues/834) in favour of `/vergil:issue-implement`).
No skill-to-skill chaining needed.

### Gap 3 — Pre-flight DRY

Every skill duplicates a similar preflight: locate `vrg-docker-run`
(or host venv), check `GH_TOKEN`, etc. Different skills check
slightly different things; some are out of date.

**Recommendation:** factor into a shared `skills/_common/preflight.md`
or similar, referenced by each skill's preflight section. Keeps
the canonical list in one place. Or accept the duplication on the
grounds that each skill should self-document. **Defer the call.**

### Gap 4 — Release tracking issue creation

**Resolved.** `project-issue` was eliminated (#275). Release
tracking issues are created directly via `vrg-issue-create` in
the `publish` skill's Phase 1 — issue creation goes through the
sanctioned `vrg-issue-create` / `vrg-epic-create` / `vrg-intake-create`
commands.

### Gap 5 — General incoming-signal triage

`deprecation-triage` is one specific signal source. There's no
general "I see a warning / failure / surprise in output, what do
I do" skill. Today the agent makes ad-hoc decisions.

**Recommendation:** not a skill problem. Ad-hoc judgment is
appropriate here.

### Gap 6 — Bootstrap → first-action chain

`agents/bootstrap` runs at session start (preflight, PATH check,
warnings). It doesn't suggest "now follow
`docs/development/starting-work-on-an-issue.md` to set up your
worktree" even when an issue is in scope.

**Recommendation:** add an explicit suggestion in bootstrap when
the user's first message references an issue. Out of scope for the
skills audit; tracks as a separate bootstrap-agent enhancement
issue.

## Part 4 — Attack order

Recommended sequence. Each step is a focused PR closing one or
more existing issues and referencing #114.

### 1. Eliminate `branch-workflow`, extract to doc (closes #55) — DONE

**Status update (post-audit, 2026-04-27): completed.** After
discussion the user pushed back on whether `branch-workflow`
deserved its own skill. It was rarely invoked as a slash-command;
its substance is mostly agent-instruction reference. The skill was
removed; the substance now lives at
`docs/development/starting-work-on-an-issue.md` (since retired in [#834](https://github.com/vergil-project/vergil-claude-plugin/issues/834) in favour of `/vergil:issue-implement`),
referenced from `CLAUDE.md` and `pr-workflow`'s preflight.

This unblocks step 2 — `pr-workflow` no longer waits on a
`branch-workflow` rewrite to land first.

### 2. `pr-workflow` rewrite (closes #56, #85) — DONE

**Status update (post-audit, 2026-04-28): completed.** Skill
rewritten end-to-end. New scope: submit via `vrg-submit-pr` from
inside the worktree, wait for CI green via `gh pr checks --watch`,
fix agent-fixable failures and re-poll, hand off to the user when
green, finalize via `vrg-finalize-repo` only after the user
reports the merge.

The obsolete `stop-guard-finalization.sh` Stop hook was deleted
in the same PR (it would have fired on every correct exit under
the new posture, blocking the desired hand-off behavior).

Removed: "enable auto-merge" wording, in-session-mandatory
finalization, outdated host/container framing intro. Added:
explicit "humans review and merge feature/bugfix PRs" policy,
CI-green-wait per #85, worktree-aware finalization, pointer to
`starting-work-on-an-issue.md` from the preflight.

### 3. `publish` skill patches (closes #83, #84, #105) — DONE

**Status update (post-audit, 2026-04-28): completed.**

- Phase 4 now blocks on **both** `publish.yml` and `docs.yml`
  workflow completions (#84). Half-shipped releases with broken
  docs no longer slip through.
- Phase 6 prose tightened: the release cycle is **not complete**
  until the tracking issue is closed with a full summary
  comment. Step order changed so the tracking issue closes
  *before* `vrg-finalize-repo` (the historical record gets
  sealed even if finalize errors on a sibling worktree). #83.
- New **Phase 7** added: producer-side consumer-refresh hand-off
  (#105). The agent is responsible for surfacing the
  three-step refresh sequence to the user as part of the
  release boundary, not stopping after Phase 6 with an artifact
  list.
- `pr-workflow` got a parallel post-merge docs-deploy
  verification step for the dev site (#84's pr-workflow
  acceptance).
- `README.md` got a new **Development and deployment** section
  that distinguishes contributor obligations from consumer
  obligations and surfaces Phase 7 explicitly. `CLAUDE.md`
  references it.

**Out of scope (deferred follow-ups):** the cross-repo
`docs.yml`-trigger audit document mentioned in #84's
acceptance, and the cross-ecosystem follow-up issues (per-repo
deploy docs for `vergil-tooling`,
`vergil-containers`, `vergil-actions`) mentioned in
issue 105's acceptance. Both are bigger than the audit's step 3
scope and tracked separately.

### 4. `summarize` decision (closes #58) — DONE

**Status update (post-audit, 2026-04-28): completed.** Decision
**A** — keep `summarize` with all three modes; SOC mode is the
canonical SOC capture mechanism for the fleet. The investigation
surfaced that there is no `soc-capture` or `summarize-soc` skill
anywhere; both names are dangling references in
`the-infrastructure-mindset`. This skill's SOC mode is what's
been doing the work all along.

Plugin-side: added a "Canonical SOC capture for the fleet"
section to `summarize`'s SOC mode that names the dangling
references explicitly so future agents don't get confused.

Cross-repo: filed
[`the-infrastructure-mindset#165`](https://github.com/wphillipmoore/the-infrastructure-mindset/issues/165)
to fix the stale references in that repo (CLAUDE.md, AGENTS.md,
skills/article-workflow/SKILL.md). That work happens in a
separate agent session per the user's instruction.

### 5. `project-issue` — strip GitHub Projects, then eliminate — DONE

**Status update (post-audit, 2026-04-28): Projects stripped.**
User decided to remove all GitHub Projects integration.

**Status update (2026-05-08): skill eliminated (#275).** After
Projects removal, the skill was a thin wrapper around raw issue
creation with guided questions. Agents already create
well-structured issues without it. Skill directory removed;
issue creation handled directly.

### 6. `deprecation-triage` polish — DONE

**Status update (post-audit, 2026-04-28): completed.** Added a
"When to use" section that explicitly names the
`detect-deprecation-warnings` PostToolUse hook as the primary
trigger and describes the hook→skill seam. The hook already
referenced the skill; now the skill references the hook.

### 7. `dependency-update` rewrite/expansion — DONE

**Status update (post-audit, 2026-04-28): completed.** Full
rewrite. The skill now encodes concrete commands per dependency
category (Python direct deps and lockfile via `uv lock`, CI
action pins, runtime version pins, doc toolchain, linters, test
frameworks, build tools). Validation uses `vrg-validate` as
the canonical step. Failure handling is structured around the
anchored dependency record workflow with explicit "never silently
pin" policy. Submission hands off to `pr-workflow`. Added anchor
review as a first-class section — every sweep must check existing
anchors for exit-criteria resolution.

### 8. New-skill TODOs (filed during the work, not implemented in this PR)

- Bootstrap → first-action issue-pickup pointer (out of scope for
  skills; tracked against `agents/`).
- Optional: shared preflight factoring (gap #3, deferred).

## Working agreements for the implementation phase

While executing the attack order:

1. Each skill PR closes the issues it addresses with comments
   linking back to #114.
2. Each skill PR's summary includes a short "what changed for the
   user" paragraph — not just "rewritten per #56."
3. Cross-skill seams identified in Part 1 are made explicit in the
   skills they touch (e.g., when `branch-workflow` finishes, its
   final report points at `pr-workflow` as the next step).
4. The host/container framing patch becomes a bulk find-and-replace
   across skills as part of whichever PR touches each one — not a
   separate "framing-only" PR.
5. After each skill PR merges, this audit document is updated to
   mark the corresponding Part 2 entry's status as "done" with a
   pointer to the PR.

## Authoring skill descriptions — the `description` is the trigger

A skill's `description` frontmatter field is **the auto-invocation
surface**. Claude Code matches a human's natural-language request
against this string to decide whether to fire the skill — the body of
the `SKILL.md` is never consulted for that decision. So the
`description` must encode **when to invoke** the skill, not only
**what the skill is**.

**The anti-pattern** (what surfaced in
[#489](https://github.com/vergil-project/vergil-claude-plugin/issues/489)):
descriptions that lead with identity or mechanism —
"USER-identity skill — …", "Identity-keyed post-PR skill — …",
"Collaborative review of memory files — …". These read as
"I am a specialist; do not pick me casually." A request phrased in
plain language ("go implement this", "audit my memory") has nothing
in the matchable surface to bind to, so the skill silently fails to
fire and the agent hand-rolls the work instead — which, for
`issue-implement`, strands the change with no sanctioned path to a PR.

**The fix.** Write every `description` to:

1. **Lead with the trigger.** Start with the action and *when* a human
   would want it — "Use when/whenever the human asks to …" — before
   any identity or mechanism framing.
2. **Enumerate concrete verbal forms.** Quote 2–4 natural-language
   phrasings a human actually uses ("implement #170", "go implement
   this", "audit my memory"), including the bare slash-command form.
   The router matches surface text; give it surface to match.
3. **Encode the consequence of bypassing**, where bypassing is
   harmful. `issue-implement`'s description states that `vrg-submit-pr`
   is the *sole* PR path, precisely to discourage the freelance flow.
4. **Keep identity/mechanism — but after the trigger.** Identity
   ("Run as the vergil-audit agent"), the oracle it drives, and the
   artifacts it writes still belong in the description; they just must
   not be the *first* thing the router sees.

When adding or editing a skill, sanity-check the description by asking:
*would this fire on the plain-language request a human is most likely
to make, or only on the exact slash command?* If only the latter, it
has the gap above.
