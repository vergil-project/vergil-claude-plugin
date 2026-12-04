# Deferred mode

**Order:** least recently deferred first. The note on each line is the
item's **latest deferral**, its reason and `Revisit when:` conditions. A
refreshed item sinks to the bottom, while a kept item writes nothing and
stays near the top. The order is a reading aid; a review normally goes
through the whole queue.

**Mode check: actually check every `Revisit when:` condition against its
source.** Read the latest trusted `Deferred <date>:` comment (step 3's
`vrg-issue-read`; a skipped comment is never a deferral), which carries the
reason, the conditions and (when the item moved) the `Deferred from:`
queue. The conditions are free prose, so check each one against its real
source:

- **dates:** compare against today's date.
- **issue and PR states:** `vrg-gh issue view <ref> --json state,closedAt`,
  `vrg-gh pr view <ref> --json state,mergedAt`.
- **releases:** `vrg-gh release list --repo <owner>/<repo>` for a GitHub
  project; the project's release page or changelog otherwise.
- **upstream status:** the upstream issue, roadmap, or announcement the
  condition names.

Report **what was checked and what was found** in each item's paragraph:
each condition, the source you checked, and the result (met, not met, or
could not be verified). The human trusts the recommendation because they
can see the evidence.

**Never fabricate a check.** If a condition cannot be verified (the source
is unreachable, the condition is too vague to test, or the evidence is
ambiguous), say so plainly and recommend **keep**, or a **refresh** with
sharper conditions if the vagueness is the problem. Never report a
condition as met or unmet without having looked.

Each item gets one of four outcomes:

| Outcome | Effect |
| --- | --- |
| **keep** | No route. The conditions are not met and still describe the right trigger. |
| **refresh** | `vrg-intake-route <ref> defer --reason … --revisit-when …` on the already-deferred item: a new dated deferral comment (with no `Deferred from:` line) and no move. For conditions gone stale: a date passed without the event, the trigger moved, or a better signal exists. Draft the new reason and conditions. |
| **revive** | The conditions are met. Move the item out with `intake` (it needs a fresh look), `planning` (it needs a full epic) or `one-off` (it is ready work). The `Deferred from:` line guides the choice: an item deferred from an ad-hoc epic usually returns as a one-off to that repo, but first check, as step 5's one-off rule says, whether it is work of another org's epic; if it is, it returns under that epic's proxy, never to the ad-hoc epic it came from. An ad-hoc item that needs a full epic no longer goes through deferred at all: `vrg-intake-route <ref> planning` takes it straight from its ad-hoc epic to planning. One from planning returns to planning, and one from intake returns to intake, or straight to one-off or planning when its destination is already clear. |
| **drop** | The item is no longer needed: overtaken, obsolete, or not feasible for years. |

**Sizes.** A deferred item keeps its size through a refresh and a revive to
planning. A revive to planning of an unsized item carries a size, recommended
in its paragraph and confirmed with the batch, as intake mode's planning
route does (`planning --tasks <n> --reason "<why>"`). A `!` item that is
kept or refreshed gets a recommended `size` re-run, confirmed with the batch
and applied after the batch's routes.

**Checking is the point.** A deferred queue reviewed from the comments alone
is just a reread. The value of this mode is that it looks at the world (the
release, the issue, the date) before recommending.

**Tallies:** kept · refreshed · revived to intake · revived to planning ·
revived as one-off · dropped · remaining unreviewed.
