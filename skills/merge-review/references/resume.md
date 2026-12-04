# The resume

```bash
vrg-ruling read --issue '<ref>' --request <id> --json
```

- **Exit 0:** stdout is one JSON object, `{"request", "reply", "body"}`.
  If `open-request.json` has `"kind": "merge-review-exemption"`, add
  `"reply": <reply>` to `open-request.json` and go to
  [A typed reply](#a-typed-reply), which reads `reply` from this file. Any other
  `"kind"` (a `protected-change` request left open by an earlier release)
  is an `error`: show the human `open-request.json` and stop, recording
  nothing. For any other request, `respond` records `reply` in
  `open-request.json`, so do not add it by hand. Otherwise read `body`,
  and do the
  work it calls for, posting nothing on the issue:
  - carry out every clear ruling: [Filing](../SKILL.md#filing), then
    [Fix and check](../SKILL.md#fix-and-check) if any ruling or remaining defect
    calls for a change, or the step again for `retry`, `proceed-without`
    and `restart`. Work already on the branch, and a checked result at
    `HEAD`, are reused, not redone;
  - handle every unclear item as in [An unclear reply](#an-unclear-reply);
  - a stop the work itself reaches (`M1`, `D1`, `D2`, `B1`) is not posted now:
    its item goes into `reask.json`, to be asked after the response. A
    failed check is decided after the response, by Decide again.

  Then write `respond-<step>.json`, one item per request item, each with
  its real outcome (an ordinary item's `text` says how you read the reply
  and what you did, in your own words; a security item's `outcome` is
  `fixed`, `filed`, `deferred` or `wont-fix`; a security item ruled `fix`
  that the check found not fixed is `deferred`, meaning only that it is
  asked again, in the `check-failed` request). Post it:

  ```bash
  vrg-ruling respond --issue '<ref>' --request <id> --reply <reply> --items <dir>/respond-<step>.json
  ```

  - exit 0: `respond` has marked `open-request.json` itself (`responded`,
    `reply`, `response`), so delete `respond-<step>.json` and go to
    [After the response](../SKILL.md#after-the-response);
  - exit 1: keep both files and end with `error`. Exit 1 may also mean the
    response is posted but the marking of `open-request.json` failed. A rerun
    of the same command retries only the marking and posts nothing; a rerun
    that finds `respond-<step>.json` retries only the `respond`, and 889
    makes that safe, reporting a landed response instead of posting it twice;
  - exit 4: as for `read` below.
- **Exit 3** (no reply yet): end with `stopped: request <id>`, nothing
  changed.
- **Exit 4** (a fatal check): a terminal stop with no eligibility line. End
  with `fatal`. The task never reaches report-ready; the human recovers on
  a new issue as epic 889's spec (§10) says, and that issue runs its own
  merge review.
- **Exit 1** (any other error): end with `error`, nothing changed.

A run that dies before writing `respond-<step>.json` posted nothing, so its
resume reads the same reply again.

## A typed reply

The reply to an exemption request carries one decision, and nothing
else in it is read:

1. **The decision.** It is `approve` only when `body` has exactly one
   line starting `Decision:` (in any letter case, after leading
   whitespace) and that line is exactly `Decision: approve`. Exactly one
   `Decision: refuse` is `refuse`. Anything else is not an approval and
   counts as `refuse`. `vrg-ruling-reply` refuses to post any other
   reply, so that case means something is wrong: say so to the human.
2. **The entry.** Run the `--ensure-dir` command and add
   `{"request", "reply", "head", "decision"}` to `exemptions.json`,
   from `open-request.json` and the decision, unless an entry for this
   request is already there.
3. **The response.** Write `respond-<step>.json` with one item,
   `{"id": "A1", "security": false, "text": "<one line>"}`, the text
   saying how you read the reply and what follows, for example
   `Read as approve; the change is handed off exempt from merge review.` or
   `Read as refuse; the run goes on to the merge review.`
   Post it with `vrg-ruling respond` exactly as above (its exit codes
   too). It closes the turn, so the issue is free for the next comment.

Then go to [Where the run stands](../SKILL.md#where-the-run-stands), which acts on
the entry.

## An unclear reply

An item is unclear when it has no ruling, a word its kind does not allow
([Rulings each item takes](../SKILL.md#rulings-each-item-takes)), or rulings that
contradict each other. Carry out the clear items. In the response, state for
each unclear item how you read it and that nothing was done with it; an
unclear security item's outcome is `deferred`, meaning only that it is asked
again, and its `security-<ID>.md` stays. Copy each unclear item's request
item into `reask.json`.
