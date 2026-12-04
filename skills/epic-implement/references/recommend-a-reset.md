# Recommend a reset once the gate is recorded

**Recommend a reset once the gate is recorded.** This applies on the
development path only, not in the `adhoc` mode. At a gate where the human
must act, the rule covers the **whole gate**: every item the run is blocked on
there, not one action alone. Recommend a reset, instead of continuing in the
same session, once all three of these hold:

- every item the gate asks the human for is completed, and everything that
  came from it is recorded (pasted output, a deployment outcome, a relayed
  ruling);
- no run the session dispatched is still in flight, and every finished run's
  final report is taken in and recorded (its sweep items posted on the
  bookend, its non-review items relayed or listed);
- nothing at the gate is held only in the session (the session-only list
  below).

The recommendation is the two commands the human pastes, in this order, each
in its own copy-paste block:

```text
/clear
```

```text
/vergil:epic-implement <epic-ref>
```

`/clear` empties the session's context, and the re-invocation rebuilds state
from GitHub, the plan and the local state directories.

**A declined or deferred item blocks the reset.** An item the human declines or
defers (a deployment step not run, a ruling put off) is not completed. It
blocks the reset at this gate and at every later gate until it is ruled or
run. A named reset point (step 1) is then skipped, and the agent says at the
gate that the reset is skipped and names the item that holds it.

**A run in flight blocks the reset.** A dispatched run's final report comes
back only to the session that dispatched it. That holds at a gate a per-repo
handoff opens (the "PRs left for the human, per repository" paragraph below)
while another repo's tasks are still in flight: no reset until that run reports and its report is recorded.

**The up-front form.** Where every item at the gate leaves its own durable
record and needs nothing pasted back (a release recorded by `vrg-release`, say),
nothing at the gate is held only in the session, and no run the session
dispatched is in flight, the gate can say so up front: complete these items,
then clear and re-invoke rather than saying continue. If any item fails one of
those conditions, the reset is recommended only after the human reports back
and everything is recorded.

**The reset verifies nothing itself.** The fresh run rebuilds task state as
step 1 does. A release that was missed or failed surfaces when the task that
depends on it checks its own precondition.

**Named reset points and judgment.** At a reset point the plan names (its
`## Reset points` section, or an Evolution entry, step 1), the agent always
recommends the reset once these conditions hold. At any other human stop it may
recommend one, on its own judgment, under the same conditions. Either way the
human decides, and may continue in the session instead.

**The session-only list.** The reset is blocked while the session holds
something not recorded elsewhere: evidence the human pasted that the agent has
not yet recorded, or the details of a non-review or follow-up security item,
which exist only in the conversation. If an item may only live in the session,
the agent does not recommend the reset at that stop. A merge-review security
item's details are kept in the task's `merge-review/security-<ID>.md`, so they
count as recorded. The details of a batching rationale posted only as
"security-related" (step 2) do not block a reset either: a fresh run needs only
the kind of reason, so losing those details is accepted.

**`/clear`, never `/compact`.** The reset is always `/clear`. A clear gives a
clean rebuild from the durable record, while a compacted summary can carry
stale or wrong state into the run, so the agent never recommends `/compact`.
