// The vergil plugin's hooks module (a Claude Code mod). It labels each
// subagent's row in the agent panel with the task and issue(s) the agent was
// dispatched for, read from the Agent call's description, in place of the
// agent type (`vergil:task-runner` for an `epic-implement` task run), and
// adds the row's own token count. A run that ended its turn while its
// background children still work reads as working, not `done`. Rows whose
// description names no issue are left as Claude Code draws them.
import type { AgentInfo, Register } from 'claude-code'

/** An issue reference: `owner/repo#N`, `repo#N` or `#N`. */
const ISSUE_REF = /(?:\b[\w.-]+\/)?(?:\b[\w.-]+)?#\d+\b/g

/**
 * A plan task ID: an optional letter, digits and an optional letter (`6`,
 * `13b`, `D2`, `V1a`), or `doc-review`, the documentation-review bookend.
 */
const TASK_ID = String.raw`(?:[a-z]?\d+[a-z]?|doc-review)`

/**
 * A task or batch name: `Task 15`, `Task 6b`, `Task D2`, `Task doc-review`,
 * `Batch 6b/6c/9/10`, `Batch 6/D2/doc-review`.
 */
const TASK_NAME = new RegExp(
  String.raw`\b(Task|Batch)\s+(${TASK_ID}(?:\/${TASK_ID})*)\b`,
  'i',
)

/**
 * The label for an agent dispatched with `description`, or `undefined` when
 * the description names no issue. The owner is dropped from an
 * `owner/repo#N` reference to keep the row short.
 *
 * - `Implement vergil-tooling#4931 (Task 15)` → `Task 15 (vergil-tooling#4931)`
 * - `Batch 6b/6c/9/10: #4917 #4918 #4926 #4927`
 *   → `Batch 6b/6c/9/10 (#4917, #4918, #4926, #4927)`
 * - `Implement vergil-project/vergil-claude-plugin#1267`
 *   → `vergil-claude-plugin#1267`
 */
export function taskLabel(description: string): string | undefined {
  const refs: string[] = []
  for (const match of description.matchAll(ISSUE_REF)) {
    const ref = match[0].replace(/^[\w.-]+\/(?=[\w.-]+#)/, '')
    if (!refs.includes(ref)) refs.push(ref)
  }
  if (refs.length === 0) return undefined
  const [, word, name] = TASK_NAME.exec(description) ?? []
  if (word === undefined || name === undefined) return refs.join(', ')
  const kind = word.charAt(0).toUpperCase() + word.slice(1).toLowerCase()
  return `${kind} ${name} (${refs.join(', ')})`
}

/** `1h04m`, `4m12s` or `38s` for a span in milliseconds. */
export function elapsed(ms: number): string {
  const seconds = Math.max(0, Math.floor(ms / 1000))
  const h = Math.floor(seconds / 3600)
  const m = Math.floor((seconds % 3600) / 60)
  const s = seconds % 60
  if (h > 0) return `${h}h${String(m).padStart(2, '0')}m`
  if (m > 0) return `${m}m${String(s).padStart(2, '0')}s`
  return `${s}s`
}

/**
 * A token count: `842 tokens`, `12.3k tokens` (`1k tokens` for a whole
 * thousand), `1.2M tokens`. One decimal, a trailing `.0` dropped.
 */
export function tokens(n: number): string {
  const count = Math.round(n)
  if (count < 1000) return `${count} tokens`
  // Tenths of a thousand; past 999.9k the count reads in millions.
  const tenthsOfK = Math.round(count / 100)
  if (tenthsOfK < 10_000) return `${decimal(tenthsOfK)}k tokens`
  return `${decimal(Math.round(count / 100_000))}M tokens`
}

/** `tenths` in tenths of a unit as `12.3`, `1` (no trailing `.0`). */
function decimal(tenths: number): string {
  const whole = Math.floor(tenths / 10)
  const frac = tenths % 10
  return frac === 0 ? `${whole}` : `${whole}.${frac}`
}

/** The statuses of a loop that is still working. */
const LIVE: ReadonlySet<string> = new Set(['pending', 'running', 'waiting'])

/**
 * Whether the agent's row reads as ended. A failed or killed agent has ended.
 * A `completed` one (its turn is over, whatever holds it) has ended only when
 * it holds no live background work: neither its own `status` is still
 * working (`waiting` on background work it owns, say) nor does a child it
 * spawned (`parentId` its `id`) work on. Any other task status has not
 * ended.
 *
 * `agents` is `$.agent.list()`, which a caller need only read for a
 * `completed` agent.
 */
export function isFinished(
  taskStatus: string,
  status: string,
  id: string,
  agents: readonly Pick<AgentInfo, 'parentId' | 'status'>[],
): boolean {
  if (taskStatus === 'failed' || taskStatus === 'killed') return true
  if (taskStatus !== 'completed') return false
  if (LIVE.has(status)) return false
  return !agents.some(a => a.parentId === id && LIVE.has(a.status))
}

/** The word for an agent that has ended, or `undefined` while it runs. */
function endedWord(taskStatus: string): string | undefined {
  switch (taskStatus) {
    case 'completed':
      return 'done'
    case 'failed':
      return 'failed'
    case 'killed':
      return 'stopped'
    default:
      return undefined
  }
}

export const register: Register = on => {
  on('ui.render', { component: 'AgentRow' }, async ($, e, next) => {
    const label = taskLabel(e.props.description)
    // A row the person's settings hide or redraw stays theirs.
    if (label === undefined || e.props.isHidden || e.props.body !== undefined) {
      return next(e)
    }

    const { Box, Text } = $.ui.resolve(e)
    const agents =
      e.props.taskStatus === 'completed' ? await $.agent.list() : []
    const ended = isFinished(
      e.props.taskStatus,
      e.props.status,
      e.props.id,
      agents,
    )
    const state =
      (ended ? endedWord(e.props.taskStatus) : undefined) ??
      elapsed((await $.clock.now()) - e.props.startTime)
    // The row's own agent's tokens: its latest request's input and output,
    // not its children's; none before its first reading.
    const count = e.props.tokenCount
    const usage =
      Number.isFinite(count) && count > 0 ? tokens(count) : ''
    // The latest progress summary's first line; none while it is still the
    // description, which the label already stands for.
    const summary = (e.props.label.split('\n', 1)[0] ?? '').trim()
    const activity = summary === e.props.description.trim() ? '' : summary

    return (
      <Box>
        <Text bold>{label}</Text>
        <Text dimColor>
          {' · '}
          {state}
          {usage === '' ? '' : ` · ${usage}`}
          {activity === '' ? '' : ` · ${activity}`}
        </Text>
      </Box>
    )
  })
}
