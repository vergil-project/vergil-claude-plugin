# Fix to an open PR

Once `vrg-submit-pr` has opened a PR with auto-merge on, a pushed fix that
turns CI green merges with no further human step. So `pr-repair` runs this
skill before it pushes any fix that is not a clean rebase: a resolved
conflict, a CI fix or any other code change. A rebase onto
`origin/develop` that resolves no conflict changes none of the branch's
own code and is pushed with no review. The whole run is the one above,
with the same reviewer, outcomes, rulings and records; only what this
section names differs.

**The caller gives** the task issue `<ref>`, the PR's URL and whether it
has a writer, which `pr-repair` forwards from its own caller; the run's
fix step follows it ([Fix and check](../SKILL.md#fix-and-check)). The fix is
committed (on a batch PR, folded as `pr-repair` folds it) and
`vrg-container-run -- vrg-validate` is green at `HEAD`; the request
builder refuses otherwise. The submit lifted the branch's freeze, so the
run's own commits are allowed. On a batch PR, `<ref>` is the issue whose
commit the fix changes, and the run's rulings, step comments and closing
comment go on that issue.

**A fresh review state.** The private directory from before report-ready
was deleted at handoff, so the run starts its own. After the
`--ensure-dir` command:

- **`<dir>` is empty:** write `open-pr.json`, `{"pr": "<PR_URL>"}`, and
  go on to [Starting and resuming](../SKILL.md#starting-and-resuming), which finds
  nothing and starts at [Before the review](../SKILL.md#before-the-review).
- **`open-pr.json` names this PR:** a run on this PR stopped part-way;
  resume it through [Starting and resuming](../SKILL.md#starting-and-resuming).
- **Anything else** (no `open-pr.json` while other files are there, or
  one naming another PR): an `error`. It is state from before handoff, or
  from another run: show the human the listing, and never delete or reuse
  it.

**A whole-branch review.** First `vrg-git fetch origin`, so
`origin/develop` is the base the PR merges onto. `<base>` is
`origin/develop` for the review and every check, on a batch PR too. A
rebase leaves no earlier reviewed `HEAD` to diff from, so the review is
never scoped to the fix: the reviewer judges the whole branch, as before
report-ready. [In a batch](in-a-batch.md#in-a-batch)'s `batch-show` check is not made:
report-ready removed the batch markers. A PR whose body has more than one
`Closes` line is a batch PR (its body from
`vrg-issue-read '<owner>/<repo>#<PR number>'`, [Ground rules](../SKILL.md#ground-rules)).
On it, every commit the run makes (a fix, a revert, a fix that gets back
to green) is `vrg-commit --fixup <the commit of <ref>>`, the one commit in
`origin/develop..HEAD` whose subject ends in a space and `(#<N>)`. With a writer, its prompt
names that commit's SHA. The run never folds: `pr-repair` folds after the run ends, and the fold changes no
tree, so no step is re-run. A defect whose fix belongs to no single
issue's commit is an `error`: show the human the defect and the issues it
touches, and commit nothing; a rerun resumes at its fix. On a
single-issue PR every commit is a plain `vrg-commit`.

**Every step names the PR.** The review and every check pass
`--pr <PR_URL>` to `vrg-merge-review-request`, on a single-issue PR too.
The builder reads the PR itself: it refuses a PR that is not open, not in
`<ref>`'s repository or not headed by the current branch, and a
single-issue PR whose body does not link `<ref>`. On a batch PR it also
refuses unless `<ref>` is one of its `Closes` refs, every commit of
`origin/develop..HEAD` names one of its issues and each issue has a
commit. It adds every other issue's scope (`batch_issues`), the issue each
commit belongs to (`batch_commits`) and each commit's own patch
(`commits-<step>.patch`), so the reviewer judges each commit against its
own issue's scope
([the protocol's A batch PR](https://github.com/vergil-project/vergil-tooling/blob/develop/docs/specs/merge-review-protocol.md#a-batch-pr)).
A check refuses batch issues other than those of the step before it. Any
such refusal is an `error`.

**The closing comment** carries the eligibility line on the task issue,
as [Records](../SKILL.md#records) says, and is where the outcome lives: there is no
report-ready. The pre-handoff run's closing comment is already on the
issue, so "already posted" means a closing comment by a trusted author
posted after this run's review step comment (the one whose `Request:`
line is the `request_id` of this run's `request-review.json`).

**No report-ready.** The run ends `eligible` or `not-eligible (<reason>)`
and hands `pr-repair` the eligibility line and the
[branch-as-reviewed line](../SKILL.md#branch-as-reviewed-open-pr-only). `pr-repair`
pushes on either, since a `not-eligible` run has every ruling answered,
and reports the branch-as-reviewed line with the push. Once the closing comment is posted, the run deletes `<dir>`,
and its parent `issue-implement/<N>/` if then empty, as `issue-implement`
does after report-ready
([Record the PR metadata](../../issue-implement/SKILL.md#record-the-pr-metadata-and-hand-off));
the handoff refusal of
[No unfinished business](../SKILL.md#no-unfinished-business-and-handoff) has kept
every `security-<ID>.md` whose record is due. A rerun that finds the
closing comment posted but `<dir>` still there ends with the same outcome,
taking both lines from that comment, and deletes it. A later fix to the same PR starts a fresh state again.

The [exemption](../SKILL.md#the-exemption) is asked here as before handoff. An
`exempt` run posts no closing comment and deletes `<dir>` once its last
response has landed; `pr-repair` pushes on `exempt`.
