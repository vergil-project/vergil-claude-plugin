# Intake mode

**Order:** oldest first. **Mode check:** when the item describes a bug, read
the code (and recent history) to see whether it is already fixed.

Each item gets one of six outcomes:

| Outcome | Effect (applied by `vrg-intake-route`) |
| --- | --- |
| **drop** | Comments the reason and closes the item as not planned. |
| **defer** | Moves the item out of intake into the deferred queue with a dated `Deferred <date>: <reason>` / `Revisit when: <conditions>` comment. `epic-review deferred` brings it back when its conditions are met. |
| **one-off** | Moves the item into its target repo and links it under that repo's ad-hoc epic (default), an existing finite epic, or, for work of another org's epic, that epic's proxy (see step 5). |
| **split** | The replacement tasks already exist; comments links to them with the reason, then closes the item. |
| **planning** | Reparents the item from the intake epic to the planning epic, where the human can later choose it for `epic-create`. |
| **leave** | No route. The item stays in intake and comes up again next review. |

**leave** is the human's call, and it fits an item that will be ready within
days or a week. An item parked on an outside condition that will take longer
is a **defer**, not a leave.

**split mechanics.** Create each replacement task **first**, each with a body
line linking back to the original (e.g. `Split from <owner>/<repo>#<N>`), in
the repo where its PR will land:

```bash
vrg-issue-create --epic <adhoc|<owner>/.github#E> --repo <owner>/<repo> \
  --title "<task>" --body-file <tmpfile>
```

Then route the original with one `--into` per new task. A bare `#N` in
`--into` reads against the item's repo, so qualify cross-repo tasks.

**planning** keeps the item in its repo and moves it under the planning epic
of the same queue home. It is not a request to plan it now. **It always
carries a size**: an item recommended for planning gets, in its paragraph, a
recommended task count (with the size it derives), a confidence and a
one-line reason, confirmed with the batch, and the route passes them:
`planning --tasks <n> --reason "<why>"`, adding `--confidence high|low`
when it is not `med`.

**Tallies:** dropped · deferred · one-off · split · planning · left in intake
· remaining unreviewed.
