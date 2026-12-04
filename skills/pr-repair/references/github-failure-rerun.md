# A failure GitHub caused: rerun the job

A failure GitHub itself caused is reconciled by rerunning the job, not by
a code change. Examples: an outage; a code-scanning upload failure (on
2026-11-25 the required `security / trivy` check failed only because the
upload of its empty results to the code-scanning API failed); an
infrastructure error with no cause in the PR's change.

Find the run with `vrg-gh run list --commit <head_sha>`, then rerun it in
one of two forms, each optionally with `--repo <owner/repo>`:

- `vrg-gh run rerun <run-id> --failed` reruns every failed job of the run.
- `vrg-gh run rerun <run-id> --job <id>` reruns one job.

Tell such a failure from a real one by reading the failed job's log first,
for example with `vrg-gh run view <run-id> --log-failed`. Rerun only when
the failure is not in the change. A second identical failure after a rerun
is real: reconcile it as a CI fix in [Kinds of fix](../SKILL.md#kinds-of-fix).

Those two rerun forms are the only ones the user agent may use. A rerun
changes no code and pushes nothing, so loop from step 1 as the other rows
do.
