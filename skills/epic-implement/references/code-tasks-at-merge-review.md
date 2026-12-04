# Code tasks at merge review

**Code tasks at merge review.** `issue-implement` runs the `merge-review`
skill before `report-ready`, and a run can end there instead: `stopped:
request <id>` (a ruling request open on the task issue), `waiting:
non-review items`, `fatal` or `error`. Keep each such outcome for the gate.
On re-entry, find them from the task's merge-review directory,
`build/.vergil-state/issue-implement/<N>/merge-review/` in the task repo's
main clone, reading only: an `open-request.json` without `"responded"`
names the open request (`"request"`) and its step. Check for a reply with
`vrg-ruling read --issue <ref> --request <id> >/dev/null`, discarding its
output (the run reads the reply itself): exit 3, no reply yet, so the task
waits at the gate and is **not** dispatched; exit 0, dispatch it as below;
exit 4, the task is `fatal`; exit 1, a problem (step 4). A task whose
merge-review directory holds no such request (no `open-request.json`, or
one marked `"responded"`) stopped on non-review items or on an error, and
is dispatched again only as the gate below says. Never
dispatch a task alongside another run of the same task.
