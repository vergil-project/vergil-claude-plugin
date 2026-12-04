# Batch PRs — fold every fix into its issue's commit

A PR whose body has more than one `Closes` line is a **batch PR**
(its body as `vrg-issue-read` prints it, [Preflight](../SKILL.md#preflight) step 2).
It carries exactly one
commit per issue, in its listed order, each subject ending in `(#<N>)`, and
auto-merge rebase-merges it, so each commit lands on `develop` as it is.
Nothing re-checks that shape at merge time: the
[batch check](../SKILL.md#before-every-push) before each push is what holds it. So
on a batch PR a CI or review fix is never a new commit. Handle each fix
like this:

1. **Find the owning issue.** Decide which single issue the fix belongs to,
   then find that issue's commit:
   `vrg-git log --format='%H %s' origin/develop..HEAD`. It is the commit
   whose subject ends in `(#<N>)`. If the fix belongs to no single issue
   (it spans several, or none), **stop and ask the human**, naming the fix
   and the issues it touches. Do not guess an owner and do not add a
   commit. A conflict resolved during a rebase belongs to the commit the
   rebase stopped on; if resolving it means changing more than one
   issue's commit, stop and ask the human the same way.
2. **Commit it as a fixup** of that commit:
   `vrg-commit --fixup <owning issue's commit SHA>`. With a writer, name
   that SHA in its prompt as the commit to fix up, and the writer makes
   and commits the fix; without one, you do.
3. **Fold it onto the branch's own base**, never onto a moved `develop`
   (the fold is yours, with a writer under the marker, as
   [Who fixes](../SKILL.md#who-fixes--the-writer-input) says):

   ```bash
   vrg-git rebase -i --autosquash "$(vrg-git merge-base HEAD origin/develop)"
   ```

   The fold is checked as
   [After a driver rebase](../../issue-implement/references/writer-recovery.md#after-a-driver-rebase)
   says, its ledger check included.

   A fold onto `origin/develop` itself would also rebase the branch
   whenever `develop` has moved since the last fetch, as it often does
   while other PRs of the same submit land. Folding onto the merge base
   only combines each fixup with its commit. Moving onto a newer
   `develop` is a separate, routine rebase
   ([Kinds of fix](../SKILL.md#kinds-of-fix)). vrg-git keeps the rebase
   non-interactive. If the fold conflicts, run
   `vrg-git rebase --abort` and **stop and ask the human**, naming the fixup
   and the commit it conflicted on. Never resolve a fold conflict by moving
   the change to another issue's commit.
4. **Check the shape:** `vrg-git log --format='%H %s'
   origin/develop..HEAD` must again show exactly one commit per issue,
   in order, with no `fixup!` subject left. If it does not, stop and
   ask the human. A reported fold names the issue and the commit SHA it
   landed in, read from that output, never from memory.
5. **Then [Before every push](../SKILL.md#before-every-push)**, with the owning
   issue as the merge review's `<ref>`. The review's own commits are
   fixups of that issue's commit, and the review never folds: once it has
   ended in an outcome that lets the push go on (step 2's table), fold again as in step 3 and check the shape as in
   step 4, before the batch check. The review fetched `origin`, but the
   fold is onto the branch's own base, so it changes no tree, and nothing
   is re-validated or re-reviewed. If the fold's tree differs from the
   reviewed `HEAD`'s (`vrg-git diff --quiet <reviewed HEAD> HEAD` exits
   non-zero), stop and ask the human; push nothing.

Several fixes found in one pass may each go to their own issue's commit
before the single fold, review and push, so long as they belong to one
issue; fixes to several issues' commits are reviewed one issue at a time,
each review before the next fix is made. A routine rebase is unchanged on
a batch PR: it rewrites every commit but keeps one per issue, and the
batch check confirms that before it is pushed. It changes no commit's own
diff, so it voids no merge-review record.

A fix to one issue's commit voids the record of that commit and of every
later issue's. Each record covers its own commit alone, but the gate reads
the batch as a chain (a record counts only if posted at or after the review
of the commit before it), so a later issue's record, though it still matches
its own commit, is out of date after an earlier rewrite. So on a batch PR, before the push, merge-review each
later issue again, in the list's order, with that issue as `<ref>`, as
[issue-implement's fix to a finished issue](../../issue-implement/references/batch-mode.md#a-fix-to-a-finished-issue)
says. The batch check and the push then go on the head those reviews
judged. A push that finds a later record out of date is refused.

A **single-issue PR** commits each fix as a new commit, and squash-merges.
