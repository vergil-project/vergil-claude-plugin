# Finalize's reasons — what to do for each

`vrg-finalize-pr` watches the submitted PRs and never merges one. Its
report lists each PR as merged or *not merged*, with one of these reasons.
Auto-merge stays on for a failed PR, so a fix that turns CI green lands by
itself.

| Reason | What to do |
| --- | --- |
| `failed: CI` | Fix the named check, as a CI fix in [Kinds of fix](../SKILL.md#kinds-of-fix), unless the failure is one GitHub caused: see [A failure GitHub caused](github-failure-rerun.md#a-failure-github-caused-rerun-the-job). Then push through [Before every push](../SKILL.md#before-every-push). |
| `failed: cancelled` | A required check was cancelled and no newer run replaced it. Re-run its cancelled checks, as the `check_cancelled` row of [Cannot merge](../SKILL.md#cannot-merge--what-to-do-for-each-reason) says. Change no code and push nothing, then wait again through [Monitor & reconcile](../SKILL.md#monitor--reconcile). |
| `failed: conflict` | Rebase onto `origin/develop`: a clean rebase is routine; a resolved conflict is merge-reviewed. Then push through [Before every push](../SKILL.md#before-every-push). |
| `timed out` | The batch deadline passed with the PR still pending. Run [Monitor & reconcile](../SKILL.md#monitor--reconcile): `vrg-pr-await` waits for it to merge or names why it cannot, and it may still land by itself. |
| `failed: refused (<reason>)` | Stop and tell the human, naming the reason the one PR path gave for refusing to re-arm the PR. Push nothing, and never arm auto-merge by hand. |
| `failed: closed` | Stop and tell the human. Never reopen it. |
| `failed: not a develop PR` | Stop and tell the human. Finalize does not watch it, and neither does this skill. |
| `held by release <version> (stage <stage>, ...)` | Not a failure. A release holds the lock: report the release it names, then re-run the same watch from the main clone: `cd <main clone> && vrg-finalize-pr <PR URL>` ([Before every push](../SKILL.md#before-every-push) step 5). Never arm auto-merge by hand. |
| merged, with a provenance violation flagged | Nothing to fix on the branch. Tell the human, who investigates it; push nothing. |

After any fix is pushed, you rerun `vrg-finalize-pr` from the main clone,
`cd <main clone> && vrg-finalize-pr <PR URL>`
([Before every push](../SKILL.md#before-every-push) step 5), which counts the PR as
merged once it lands.
