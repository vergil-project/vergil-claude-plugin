# Planning mode

**Planning mode prunes; it never picks.** Its job is to keep the planning
queue correct, not to choose what to expand next. It never runs, resumes or
recommends `epic-create`.

**Order:** oldest first. **Mode check:** is the item still valid, and does it
still need a full epic, or has it shrunk (or can its scope be cut) to one
PR? What blocks it: open issues, upstream releases, or other epics it waits
on? Items come in three states, `waiting`, `in-progress` and
`ready-to-close`, the only planning states there are; do not invent others.

For a **waiting** item, one of four outcomes:

| Outcome | Effect |
| --- | --- |
| **leave** | No route. The item is still valid and stays in the queue. Most items end here. |
| **defer** | `vrg-intake-route <ref> defer …` moves it to the deferred queue with a dated deferral record. For an item whose blockers will take a while. |
| **drop** | `vrg-intake-route <ref> drop --reason …` closes it as not planned. For an item no longer needed or overtaken. |
| **one-off** | `vrg-intake-route <ref> one-off --repo …` moves it to a repo's ad-hoc or finite epic, or to another org's epic's proxy (step 5). Unusual but legitimate: the item is small enough for one PR, or its scope can be cut until it is. A cut in scope goes to the human as a scope change through `vrg-ruling draft-scope` (step 5). |

**`in-progress` items belong to `epic-create`.** An `in-progress` item is
being expanded. Show each with its latest note and how long it has sat (read
its trusted comments with step 3's `vrg-issue-read` when the one-line note
is not enough), and offer only
**leave**. Offer defer or drop only where the tool allows them, that is when
every development epic of the item is closed, or for a skeleton (below).
**Never offer one-off for them**, and never resume or finish them here: the
human does that with `epic-create <ref>`.

**A skeleton may be deferred or dropped.** A skeleton is an `in-progress`
item whose `bootstrap` is done and whose spec is not yet committed:
`vrg-checkpoint status <owner>/<repo>#<N> --workflow epic-create --json`
exits 0 with `"next": "brainstorm"`. Its epic is still open, so
`vrg-intake-route` would refuse a defer or drop. For a skeleton, offer
**leave**, **defer** or **drop**, and still never one-off. Any other `status`
result (another `next`, `null`, or any non-zero exit, a missing block
included) is not a skeleton: offer only leave, as above. Once the batch is
confirmed, for each skeleton the human chose to defer or drop, run
`epic-create`'s
[abandon the skeleton](../../epic-create/SKILL.md#abandon-the-skeleton) step,
its closing comments pointing to the deferral or drop, and only once that
step has finished run `vrg-intake-route <ref> defer` or `drop` as step 5
says. If the abandon step stops for the human, route nothing for that item:
report where it stopped with the batch results.

**A `ready-to-close` item was missed: close it.** Its planning is done (its
epic exists, every task is filed and its docs PR has merged), but nothing
closed it. Normally the docs PR's merge closes the planning issue
(`epic-create` step 10). An item still showing `ready-to-close` is one from
before that, or one whose docs PR did not carry the close. Check the epic
the item's latest `Epic:` marker names
(`vrg-gh issue view <E> --repo <owner>/<repo> --json state,stateReason`):

- **The epic is open, or closed as completed:** recommend **close**. Once
  the batch is confirmed, run
  `vrg-gh issue close <N> --repo <owner>/<repo> --reason completed --comment
  "Planned as <epic ref>"`, then
  `vrg-gh issue edit <N> --repo <owner>/<repo> --remove-label in-progress`.
- **The epic was closed as not planned** (abandoned): the item is not
  planned, whatever its markers say, and needs planning again. It is not
  closable. Offer **leave**, **defer** or **drop**, as the tool allows.

**A held item is never closed here.** A planning item is held while any
security advisory still tracks it, or while it is `security`-labelled and
names an advisory that cannot be read (`epic-create`'s advisory hold, under
its planning states). `vrg-queue planning` never shows a held item
`ready-to-close`: once it would otherwise be, it stays `in-progress` and its
note is the `held:` note, naming the advisories still tracking it, any that
cannot be read, and the `vrg-security-record retarget <GHSA> --from
'<planning issue>' --to <task>` command that hands each on. Treat it as the
`in-progress` item it is (above), and never close it by hand, or run that
retarget from here: handing its advisories on to their fix tasks is
`epic-create`'s step 8. An advisory that cannot be read is one the advisory
listing does not return, and the `held:` note says so: "the advisory listing
does not return it; check the GHSA ID on the Security advisory: line, and
have the human check the advisory". Say so in the item's paragraph, after
running `show` per step 3 and its failure rule: the next step is to check
its GHSA ID and have the human check the advisory. Never re-read it with
another token, and never take it as proof that the advisory does not exist.

| Outcome | Effect |
| --- | --- |
| **close** | `vrg-gh issue close <N> … --reason completed --comment "Planned as <epic ref>"`, then remove `in-progress`. Only for a `ready-to-close` item whose epic was not abandoned. |
| **leave** | No route. |

**Sizing rides alongside the outcome.** Every **waiting** item that is
unsized (`?`) or in error (`!`) gets, in its paragraph, a recommended task
count (with the size it derives), a confidence and a one-line reason. A
sized item gets a re-size only when the review shows its estimate is off.
The human confirms the sizes with the batch, and after the batch's routes
each confirmed size is applied with
`vrg-intake-route <ref> size --tasks <n> [--confidence …] --reason "<why>"`.
Skip it for an item the batch defers, drops, closes or moves out as a
one-off. An `in-progress` item, or a `ready-to-close` item left open, in
error (`!`) gets a recommended `size` re-run too, confirmed with the batch.
Sizing is not an outcome, and it has no tally.

**At the end of the pass**, show the surviving queue as a sorted list,
oldest first, with each item's size, state and latest note (run
`vrg-queue planning` again for it; exit 2 is a complete list, with its `!`
items flagged), to help the human choose what to plan. When the human asks
for it by size, run `vrg-queue planning --sort size` instead; oldest first
stays the default. Choosing an item and running `epic-create` on it is the
human's act, outside the review.

**Tallies:** left · closed · deferred · dropped · one-off · remaining unreviewed.
