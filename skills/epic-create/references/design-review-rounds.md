# Design review rounds

Design review is mode 1 of the
[paad review doctrine](../../../docs/paad-review-doctrine.md). The doctrine holds
the rules; follow it and link to it, never restate it. It runs in three stages
([§2.1](../../../docs/paad-review-doctrine.md#21-stages)): **spec pushback**,
**plan pushback** and **alignment**, each made of rounds numbered from 1. Never
run `paad:pushback` or `paad:alignment` in the main session; every review is a
round. The human decides every round. Each round has seven steps:

1. **Dispatch** ([§2.2](../../../docs/paad-review-doctrine.md#22-one-round)):
   run the pre-dispatch steps of
   [§2.4](../../../docs/paad-review-doctrine.md#24-output-checks-and-broken-rounds).
   The first is the delegate requirement
   ([§1.8](../../../docs/paad-review-doctrine.md#18-the-delegate-requirement)):
   if `paad:paad-delegate` is not among the agent types this session can
   dispatch, the round does not run; stop and tell the human the box is
   misconfigured, naming the fix: the host's `~/.claude/settings.json`
   entry `extraKnownMarketplaces.paad` must name `wphillipmoore/paad` at
   ref `develop`, then `vrg-host plugins` for the host or
   `vrg-vm update --all` for the VMs, and a new session
   ([paad-policy §10](../../../docs/paad-policy.md#10-paad-from-the-fork)).
   Then, in order: the docs worktree is clean, with its branch and HEAD SHA
   recorded, and its `paad/` passes its checks
   ([§1.10](../../../docs/paad-review-doctrine.md#110-checks-around-every-round));
   fetch each member repo the prompt names; and last the state directory's
   seal and hash (in the first round of a session, instead of the seal,
   the human's confirmation of its listing if it holds anything; an
   absent directory, or an empty one with no `scratch copy kept` round
   comment, needs no confirmation, so do not ask)
   ([§1.5](../../../docs/paad-review-doctrine.md#15-state-directories)). Then
   start a fresh `paad:paad-delegate` subagent **in the background**, with
   a per-invocation `model: "opus"`
   ([§1.9](../../../docs/paad-review-doctrine.md#19-the-delegate-path)) and
   the [§2.3](../../../docs/paad-review-doctrine.md#23-the-reviewer-prompt)
   template, placeholders filled and nothing about earlier rounds added. If
   any pre-dispatch check or command fails, dispatch nothing and stop and ask the human:
   nothing is reverted or re-run.
2. **Check the output**
   ([§2.4](../../../docs/paad-review-doctrine.md#24-output-checks-and-broken-rounds)).
   Take the result from the completion notice with its `&amp;`, `&lt;`
   and `&gt;` entities decoded, so every check and file sees the
   delegate's own text; text copied from the result into a round comment
   goes only in a fenced code block of at least three backticks, longer
   than its longest backtick run, at the top level of the comment, never
   in a list item
   ([§1.9](../../../docs/paad-review-doctrine.md#19-the-delegate-path)).
   First the state directory's hash, before anything is written there
   ([§1.10](../../../docs/paad-review-doctrine.md#110-checks-around-every-round)).
   If it differs, write nothing there, show the result's security section
   in the terminal only, and take the state-directory exit below, which
   overrides every other exit. Then the worktree's branch, HEAD SHA and
   clean status, and that `paad/security/` and `paad/code-reviews/` hold
   nothing but a `.gitignore`. Then cut the security section out into the
   scratch copy as `security-1.md`, hashed as a details file, before anything else reads the result, and only from
   a well-formed result; a result whose shape does not allow the cut is
   written there whole, hashed and treated as security material
   ([§1.9](../../../docs/paad-review-doctrine.md#19-the-delegate-path)). A
   failed check is a broken round: revert, delete its security material
   unread, and re-run once; stop and ask the human after a second. These
   are never re-run; stop and ask the human at once, posting nothing from
   the result
   ([§2.4](../../../docs/paad-review-doctrine.md#24-output-checks-and-broken-rounds)):
   - a failed state-directory check: revert the worktree only, and leave
     the state directory as it is;
   - a blocked result: tell the human its reason in the terminal; if its
     other checks passed, delete the round's scratch-copy subdirectory
     unread, with a plain delete of that subdirectory and not `vrg-design-round
     clear`. A blocked round posts no round comment, and `clear` removes a
     scratch copy only once its round comment is on the planning issue, so it
     would exit 3 here by design. Nothing is lost: such a result holds no
     findings to record, so no durable record needs the round comment to
     protect it. Otherwise keep the whole result there (`security-1.md` and
     `result.md`) and post a round comment saying only that the round was
     blocked, with `scratch copy kept` and each file's hash;
   - a result whose shape does not allow the cut: keep it, and post a
     round comment naming only the failed shape rule, with `scratch copy
     kept` and the file's hash;
   - a delegate that reports `Files written:` other than `none`: show the
     paths in the terminal only, unread;
   - a file in the worktree's `paad/security/` or `paad/code-reviews/`
     other than a `.gitignore`: leave it there, unread, for the human.

   For these last two, keep the whole result in the scratch copy as
   security material: the cut-out section as `security-1.md` and the rest
   as `result.md`, or the whole result as `security-1.md` when the cut did
   not proceed, each hashed. If the branch, HEAD SHA or clean status also
   changed, revert the worktree but leave every reported path and `paad/`
   file in place, unread. These exits take precedence over the broken-round
   re-run; when a round meets several, apply each, and the round comment
   names each exit it met, with `scratch copy kept` and each file's hash.

   On every such exit, take
   the end-of-round seal once you are done in the state directory; after a
   failed state-directory check, only once the human has confirmed its
   contents
   ([§1.5](../../../docs/paad-review-doctrine.md#15-state-directories)).
3. **Screen, classify and map severity:** first screen every ordinary finding
   and every discard line
   ([§1.6](../../../docs/paad-review-doctrine.md#16-security-findings),
   [§2.7](../../../docs/paad-review-doctrine.md#27-security-findings)), then
   classify from trusted-author comments only
   ([§1.2](../../../docs/paad-review-doctrine.md#12-classification)) and map
   severity with the [§1.3](../../../docs/paad-review-doctrine.md#13-severity)
   table, never re-grading.
4. **Walk the human through the findings**
   ([§2.2](../../../docs/paad-review-doctrine.md#22-one-round), step 4), as the
   interaction doctrine above says. Each ends accepted, rejected or dropped;
   security findings stay in the terminal
   ([§2.7](../../../docs/paad-review-doctrine.md#27-security-findings)).

   The main session also checks that each diagram in the document under
   review agrees with the document, opening any `diagrams/*.d2` source the
   document embeds, and raises any disagreement as a finding of the round,
   walked through like the others. The reviewer prompt is unchanged: it is
   frozen ([section 2.3](../../../docs/paad-review-doctrine.md#23-the-reviewer-prompt)),
   so this check is the main session's own, as with reset points.
5. **Commit.** If the round changed the delivery table of a plan that carries
   the graph markers (`<!-- vrg-diagram:task-graph -->` and
   `<!-- /vrg-diagram:task-graph -->`), run
   `vrg-container-run -- vrg-diagram task-graph <plan>` first, so the graph is
   in the round commit. A plan without the markers is left alone: never run
   `task-graph` on it or convert its table, and say in the round comment that
   the plan has no graph to regenerate. Then commit the round's changes as one
   `vrg-commit --type docs --scope
   epic-<N>` whose message names only the change
   ([§2.2](../../../docs/paad-review-doctrine.md#22-one-round), step 5). Never
   rebase the docs branch between rounds. If the round changed the spec or
   the plan, run the epic body sync (see "Epic body sync" below) before
   posting the round comment. The commit does not finish the round: nothing
   is deleted between it and step 6, which does.
6. **Post the round comment** on the planning issue
   ([§2.6](../../../docs/paad-review-doctrine.md#26-the-round-comment)), with the
   checkpoint and the recommendation
   ([§2.5](../../../docs/paad-review-doctrine.md#25-the-recommendation)), after
   recording its security findings
   ([§2.7](../../../docs/paad-review-doctrine.md#27-security-findings)). Only
   once the comment is posted and confirmed present on the planning issue
   (re-read its trusted comments, e.g. with `vrg-issue-read`, and find the
   comment there) do you remove the scratch copy or keep it. To remove it,
   run `vrg-design-round clear --issue <owner/name#M> --round <round-id>`,
   which removes the round's scratch copy only once its round comment is on
   the planning issue. Exit 3 means the comment is not there: stop and show
   the human, removing nothing. Exit 1 is a refusal or an error: stop and
   show the human its message. A kept scratch copy is not cleared. Then take
   the end-of-round hash that seals the state directory until the next round
   ([§1.5](../../../docs/paad-review-doctrine.md#15-state-directories)). Never
   delete the scratch copy or take the seal before that: the round comment is
   the round's only durable finding record, and until it is posted the scratch
   copy is the only copy. The one exception is a blocked round's scratch copy
   (step 2), removed with no round comment for the reason given there. The
   round comment is the round's checkpoint: take
   [the checkpoint pause](../SKILL.md#the-checkpoint-pause) now.
7. **Ask the human:** another round of this stage, or stop it
   ([§2.2](../../../docs/paad-review-doctrine.md#22-one-round), step 7). The
   human's answer is final; the recommendation is advice. The question comes
   after the pause, whether the human continues in the same session or
   resumes after a clear; either way the run re-enters through `vrg-checkpoint
   status` and reaches this step by the review-stage re-entry below. On
   another round, go to step 1. On a stop, post the progress comment naming
   the next stage (see "Progress comments and markers"), then tick the stage
   and take the checkpoint pause, as [the order at a
   checkpoint](../SKILL.md#the-order-at-a-checkpoint) says.

**Re-entry into a review stage** (`spec-pushback`, `plan-pushback` or
`alignment`, as `status` names it) rebuilds the round count from the latest
trusted comment whose first line starts `Design review: <stage> round <n>`
for this stage (`spec pushback`, `plan pushback` or `alignment`)
([§2.6](../../../docs/paad-review-doctrine.md#26-the-round-comment)):

- **A dirty docs worktree** is a round interrupted before its comment. It
  is handled first, as [a dirty worktree on
  resume](../SKILL.md#a-dirty-worktree-on-resume) says
  ([§2.4](../../../docs/paad-review-doctrine.md#24-output-checks-and-broken-rounds)).
  Committed, it is that round's commit: post its round comment (step 6) and
  go on as for a round that has one. If the worktree is clean and the commit
  has no round comment, it is the next bullet's case instead. Discarded, the
  round is re-run from step 1.
- **A clean docs worktree whose branch holds a round commit with no round
  comment** is a committed round whose comment was lost: the commit landed,
  and the session ended before step 6 posted the comment. Find it with
  `vrg-design-round orphans --issue <owner/name#M> --epic <N> --worktree
  <docs worktree>`, which lists the docs branch's `docs(epic-<N>)` commits
  that no round comment names. Exit 3 means it found one or more orphans:
  stop and show the human each commit and what is missing. Exit 0 means no
  orphan; any other exit is an error: stop and show the human its message.
  The tool reports nothing before the planning issue has its first
  round comment, so while the stage has none, compare the docs branch's
  `docs(epic-<N>)` commits, in order, with the stage's trusted round comments
  by hand (`vrg-git -C <docs worktree> log`), and stop and show the human any
  commit that no round comment accounts for. Never reconstruct
  findings, severities or decisions from memory or from the commit. If the
  round's result and scratch copy are still at hand (a kept scratch copy),
  post the full round comment (step 6), as for a committed round in a dirty
  worktree. Otherwise, and only with the human's
  ruling, post a minimal round comment whose first line is
  `Design review: <stage> round <n>` (as
  [§2.6](../../../docs/paad-review-doctrine.md#26-the-round-comment) requires)
  that records only what the commit changed and states plainly that the
  findings record was lost. Then go on as for a round that has its comment.
- **The latest round has its round comment:** start at that round's step 7.
  Dispatch nothing until the human answers: another round is dispatched, and
  the stage ticked, only on the human's word.
- **The stage has no round comment yet:** it has just been entered; start
  round 1.

Repeated broken rounds are recorded in the round comments; changing the
prompts or the checks to prevent them is a doctrine change, not a session
decision.
