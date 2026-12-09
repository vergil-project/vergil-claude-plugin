# Superpowers usage policy

How the fleet uses [Superpowers](https://github.com/obra/superpowers), and
the living register of every place where we deviate from the upstream suite.

- **Epic:** [vergil-project/.github#2020](https://github.com/vergil-project/.github/issues/2020)
  (Superpowers review and adoption)
- **Spec:** `epics/2020-superpowers-adoption/spec.md` in
  `vergil-project/.github`. Section 7.1 of the spec seeded the register below;
  from now on, changes to the register are made here.

The governing principle is to use Superpowers as upstream ships it where it
does not overlap vergil's tooling, and to record each departure with its
reason. Every departure is recorded in the
[deviations register](#5-deviations-register) with that reason, so it stays
visible and can be revisited.

## 1. Install

**Decision.** Superpowers is installed from Anthropic's official marketplace,
`superpowers@claude-plugins-official`, at version 7.0.2 at the time of
writing. It is **unpinned and unforked**.

- It is enabled in the user-level `~/.claude/settings.json`, and agent VMs
  copy that file from the host, so they get the same plugin.
- Hosts get it through `vrg-host plugins`. VMs get it through `vrg-vm update`,
  which is a host-only tool for the human and refuses to run inside a VM.
  Both install the latest release.
- The suite has 15 skills and a SessionStart hook that loads
  `using-superpowers` into every session.

**Reason.** Superpowers is used as upstream ships it. Where it overlaps
vergil's tooling, vergil's tooling wins (section 2), so no fork is needed.
Nothing in vergil detects drift between releases, and the refresh path
installs the latest release on every box. Pinning is revisited with the
follow-on epic (register row 1).

## 2. Inventory

**Decision.** The table gives each of the 15 skills a status. The status
values are *Used*, *Reference*, *Replaced*, *Not used* and *Loaded by hook*.
For a replaced skill it names what replaces it and how precedence is enforced
today.

| Skill | Status | What replaces it / how used |
| --- | --- | --- |
| `brainstorming` | Used | Inside epic-create's `brainstorm` stage. epic-create overrides its ending and the visual companion's offer (section 3). |
| `writing-plans` | Used | Inside epic-create's `plan` stage. epic-create sets the plan's location and content (section 3). |
| `systematic-debugging` | Used | Used as it ships, for finding what broke. |
| `diagnosing-superpowers` | Not used | Available as a debugging tool for Superpowers sessions; not part of vergil's flow. |
| `writing-skills` | Reference | The reference vergil's skills are written towards. Not a gate (section 4). |
| `using-git-worktrees` | Replaced | vergil's worktree convention (`.worktrees/issue-<N>-<slug>/`). Enforced by each repo's CLAUDE.md worktree rules and the `block-worktree-bypass-write` hook, which blocks Write and Edit in the main worktree. |
| `finishing-a-development-branch` | Replaced | `vrg-pr-workflow report-ready`, `vrg-submit-pr` and `vrg-finalize-pr`. Enforced by the `block-raw-gh-pr-create` and `block-agent-merge` hooks and by the tools' refusals: a PR merges only through `vrg-submit-pr`, which opens it with auto-merge on. |
| `subagent-driven-development` | Replaced | epic-implement and issue-implement: the task runner and the writer, `vergil:implementer`. The `guard-task-dispatch` hook guards Agent dispatches. |
| `executing-plans` | Replaced | epic-implement and issue-implement, as for `subagent-driven-development`. |
| `dispatching-parallel-agents` | Replaced | epic-implement and issue-implement, as for `subagent-driven-development`. |
| `requesting-code-review` | Replaced | merge-review, which drew on it. Its crafted-context reviewer is given crafted context, never the implementer's session. Enforced by the merge-review gate at `report-ready` and `submit`. |
| `receiving-code-review` | Replaced | pr-repair's handling of review comments. |
| `test-driven-development` | Not used | Not invoked by any vergil skill. Its rules are covered by vergil's validation gate, `vrg-container-run -- vrg-validate`. |
| `verification-before-completion` | Not used | Not invoked by any vergil skill. Its rules are covered by vergil's validation gate, `vrg-container-run -- vrg-validate`. |
| `using-superpowers` | Loaded by hook | Loaded into every session by Superpowers' own SessionStart hook. |

Where no hook or tool refusal names a replaced skill, precedence rests on the
skills and the CLAUDE.md rules that tell the agent which flow to use. That is
the case for `receiving-code-review` and for the replaced skills whose
dispatch is only guarded by the `guard-task-dispatch` hook.

## 3. epic-create's overrides

**Decision.** epic-create overrides two Superpowers skills inside its own
flow. Its rules are in
[epic-create's SKILL.md](https://github.com/vergil-project/vergil-claude-plugin/blob/develop/skills/epic-create/SKILL.md),
and this section does not restate them.

- **`brainstorming`** runs up to the approved design. epic-create then takes
  over: no design document under `docs/superpowers/specs`, no builder check,
  and no handoff to `writing-plans`. The spec goes to
  `epics/<N>-<slug>/spec.md`.
- **`writing-plans`** runs as one automated pass. The plan goes to
  `epics/<N>-<slug>/plan.md`, and epic-create sets its content rules.
- **The visual companion's offer.** `brainstorming` offers the visual
  companion just in time, when a question is visual. epic-create overrides
  that offer on purpose: early in every brainstorm it draws the change's
  context diagram and shows it in the companion without waiting for that
  trigger, so the human can iterate on the diagram that goes into the spec.
  The [visuals convention](https://vergil-project.github.io/vergil-tooling/latest/standards/visuals/#brainstorm-companion)
  says how. This is the one deliberate override of the offer, recorded here
  so a later reader does not mistake it for drift.

Upstream `brainstorming` changed in 7.0.2, which reworked how it questions and
how it ends. epic-create's step is reviewed against the upstream ending
whenever that ending changes. The overrides are recorded here and are not
changed by this policy.

**Reason.** Agents adapt to the upstream drift, so the overlap causes no
problem today. Recording the overrides, the visual companion's offer included,
keeps a later reader from mistaking the epic-create flow for the upstream one.

## 4. `writing-skills` as the reference

**Decision.** `writing-skills` is the reference vergil's skills are written
towards. It is **not a gate**: no tool, agent brief or review loads or enforces
it. Skills are written to these rules:

- The description says when to use the skill, starting "Use when…". It never
  summarizes the workflow.
- The description is at most 1024 characters, and ideally under 500.
- Detail that only some runs need goes into reference files, one level deep,
  and is read when needed (progressive disclosure).
- Other skills are cross-referenced rather than repeated.

Where vergil departs from these rules, the departure is recorded in the
[deviations register](#5-deviations-register).

**Reason.** `writing-skills` sets a bar of test-first work for every edit.
That bar is higher than the fleet can meet today: testing needs agents to run
the skills, which was not affordable (vergil-claude-plugin#187 designed a
harness and was closed not planned for lack of time). Writing towards the
reference costs nothing to maintain, and it improves when upstream does.

### 4.1 Descriptions are the trigger

The `description` frontmatter field is the trigger. Claude Code matches a
human's request against it to decide whether to fire the skill, and the body
is never read for that decision. So:

1. **Lead with the trigger.** Start with "Use when…" and the situations a
   human would ask in, before any identity or mechanism.
2. **Enumerate concrete verbal forms.** Quote two to four phrasings a human
   actually uses, including the bare slash-command form, so the router has
   surface text to match.
3. **Keep routing sentences after the triggers.** Three kinds of sentence are
   triggers, not summary, and stay: the consequence of bypassing the skill, its
   refusals and routing ("use X instead"), and the agent identity it runs as.
   They follow the triggers and never lead. Register row 5 records this.
4. **Quote the YAML scalar.** Unquoted, `#` starts a YAML comment and cuts the
   description there, and an unquoted `: ` breaks the scalar. Quote any
   description that contains `#` or `: `, in single quotes, doubling any
   apostrophe inside.
5. **Stay within the limit.** At most 1024 characters, ideally under 500.

When a description is written or edited, ask whether it would fire on the
plain-language request a human is most likely to make, or only on the exact
slash command. If only the latter, it has a gap.

## 5. Deviations register

Every way our use of Superpowers departs from the upstream suite, with the
reason. Add a row when a decision moves us further from Superpowers, and remove
one when we return to Superpowers' default.

| Deviation from Superpowers | Reason |
| --- | --- |
| Unpinned, drift accepted | Superpowers is installed from the official marketplace unpinned and unforked, so each refresh takes the latest release, with no drift detection. Revisited with the follow-on epic. |
| No RED→GREEN testing of skills | `writing-skills` asks for it. Skills are validated in live use until the follow-on epic decides otherwise. Testing needs agents to run the skill, which was not affordable (vergil-claude-plugin#187 designed a harness and was closed not planned for lack of time). |
| Workflow skills may exceed 500 lines of SKILL.md | Once the detail only some stages or modes need is in reference files. A workflow skill such as epic-create cannot shrink to a small technique skill's target. |
| Project conventions live in skills | `writing-skills` says to put project-specific conventions in the instructions file. vergil's skills are its conventions, distributed by its plugin. |
| Descriptions keep their routing sentences | `writing-skills` says a description never summarizes the skill. vergil keeps three kinds of sentence that are trigger, not summary: the consequence of bypassing the skill, its refusals and routing ("use X instead"), and the agent identity it runs as. They were added on purpose ([vergil-claude-plugin#489](https://github.com/vergil-project/vergil-claude-plugin/issues/489)) to stop agents doing the work by hand instead of firing the skill. |
