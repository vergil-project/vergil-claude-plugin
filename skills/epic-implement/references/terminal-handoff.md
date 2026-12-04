# 5. Terminal handoff (hybrid)

When only the closing bookends remain, drive them **in order**:

- **Documentation-review task (first)** — drive the sweep: verify the epic's
  changes are reflected in the docs across every repo it touched, especially
  `docs/site`. The sweep starts from the items recorded on its bookend issue
  ([Documentation items for the sweep](../SKILL.md#2-work-the-runnable-frontier)):
  its run reads those comments first, through `vrg-issue-read` (step 1),
  and treats every item not recorded as fixed as part of its list,
  alongside its own search. Its own same-repo doc edits are mechanical; where **other** repos'
  docs need work it **spawns a per-repo doc task** (linked under the epic, closed
  by a same-repo PR) rather than reaching across a repo boundary. A doc task
  for a repo in **another org** is filed under that org's proxy, never under
  the primary and never in an ad-hoc epic: get the proxy's ref with
  `vrg-epic-create --proxy-for <primary ref> --repo <owner>/<repo>`, which
  prints the existing open proxy or creates it (and its `Proxy:` comment on
  the primary), then file the task with
  `vrg-issue-create --epic <proxy ref> --repo <owner>/<repo>`. When the
  org's proxy is closed, `--proxy-for` refuses, naming it: stop and ask the
  human, who may reopen the proxy by hand, and never reopen it yourself. See
  `epic-create`'s bookend convention. This runs **before** the retrospective.
  When the review's own repo needs no change, it has no PR to close it:
  `issue-implement` posts the search evidence on the task and closes it as
  completed, the standard path, with no ruling needed (its
  [A documentation review that changes nothing](../../issue-implement/references/side-paths.md#a-documentation-review-that-changes-nothing)).
  The run reports `closed: no change`; show it at the gate with the
  evidence comment's URL.
- **Retrospective task (terminal — the final gate)** — hand off into
  **`epic-retrospective`**, the run-once finishing skill. Its preflight refuses
  to run until every other child of the epic is closed, so you reach it only once
  the documentation-review sweep (and any siblings it spawned) have landed. The
  skill drafts `retrospective.md` from the execution record, runs a
  draft → review loop with the human, and its closing docs PR **closes the
  epic**. The human reviews the draft in the session; after its merge
  review, `epic-retrospective` submits the retrospective PR itself.
- **Follow-on brainstorm — semi-optional, never the end.** A forward-looking
  brainstorm, when warranted, is a separate forward-axis concern (usually accrued
  as its own task during implementation); its outcomes are *recorded* in the
  retrospective's §5. It **no longer defines the terminal gate** — the
  retrospective does.
