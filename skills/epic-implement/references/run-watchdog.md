# The run watchdog

The **run watchdog** flags a dispatched run that has gone quiet, so the main
session can message it and the human can decide what happens next. The main
session starts it once it has dispatched a run: every task-run dispatch gets
one, a batch included and a re-dispatch included. It is never started for any
other helper.

**Activity.** A run is **active** while the newest modification time across
all of its transcripts is recent. Those transcripts are the task runner's own
transcript and the transcript of every sub-agent that runner dispatched, such
as its writer and its merge reviewer. Never judge the runner's transcript
alone: the runner is quiet while its writer works, and a writer can run for
about an hour.

The runner's transcript is `subagents/agent-<runner-id>.jsonl`, in the
`subagents/` directory that holds the run's transcripts. `<runner-id>` is the
agent ID that the Agent tool returns when the task run is dispatched. The main
session keeps it for the life of the watch.

**Finding the directory.** The watch never assumes `$HOME`. The primary way is
the output file that the Agent tool returns for the dispatched run. It is a
symlink to the runner's transcript, `agent-<runner-id>.jsonl`. Resolve it with
`readlink -f` (or `realpath`) and take its directory as the run's `subagents/`
directory. This needs neither `$HOME`, the project-directory encoding, nor the
main session's ID.

If that output file is not available or does not resolve, the fallback is to
search the Claude config directory's `projects` tree for the runner's
transcript. The config directory is `$CLAUDE_CONFIG_DIR` when it is set, and
`~/.claude` otherwise, for example
`find "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects" -name 'agent-<runner-id>.jsonl'`.
Search by the runner ID, never by the main session's ID: the session ID can
differ from the directory that holds the transcripts. The shell's `$HOME` is
not assumed to match that config directory. On vergil-project/.github#1934 the
shell's `$HOME` was `/home/pmoore.guest`, while Claude Code wrote the
transcripts under `/Users/pmoore/.claude/projects/`. A path built from `$HOME`
missed them, and the watch only worked once it was given the directory by hand.
The old `~/.claude/projects/<project-dir>/<session-id>/` layout is no longer
relied on.

The run's other transcripts are the `agent-*.jsonl` files in that same
`subagents/` directory whose sibling `agent-<id>.meta.json` has a
`parentAgentId` that chains, directly or through other sub-agents, to the
runner's ID. The runner's own meta has no `parentAgentId`. Re-list the
directory at each check, since the runner adds sub-agents as it goes.

**Unknown layout.** If neither the output file nor the config directory search
finds the runner's transcript, the watch reports it to the human at once as a
watchdog failure, naming the run's ref and every path it looked in. It never
treats the run as idle and never as active, and it sends no **SendMessage** on
that basis.

**Detection.** The main session runs the watch as a **Monitor** loop that
checks once a minute. It is an until-loop that ends when the run ends, and a
run that ends clears its watch. It is not open polling.

**Threshold.** N is **30 minutes** by default. The dispatching session can set
a different N for any one run, in its own record of that dispatch. A run is
**idle** when the newest modification time across its transcripts is older
than N.

**What the watch does.**

- At **N idle**, the main session sends the run one **SendMessage** to its
  agent ID. The message asks the run to report its status and continue. It
  asks for nothing more, and no agent message authorises anything.
- If the run is **still idle after a further N**, the main session reports it
  to the human as a stuck run, with its ref and its idle time. It does so at
  once, in its own output for that turn, without waiting for the gate. The
  report says that stopping or re-dispatching the run is the human's call.
- While the run is still stuck when the gate in step 3 is reached, the gate
  report repeats it, with its ref and idle time, as its stuck-run item.

The watch never stops the run (no **TaskStop**) and never re-dispatches it.
Stopping and re-dispatching are the human's call, never the watch's or the
main session's.

**The 172-minute stall.** On vergil-project/vergil-tooling#5414 (epic
vergil-project/.github#1672) the run showed no transcript activity from
2026-11-28T16:51:51Z to 19:44:28Z. At N = 30 the watch would have sent its
SendMessage at 17:21:51Z, and a run still idle at 60 minutes (17:51:51Z)
would have been reported to the human as a stuck run at once, in the main
session's own output, with its ref and its 60 minutes idle. The stall would
not have waited for the gate, which a run still in flight keeps closed.
