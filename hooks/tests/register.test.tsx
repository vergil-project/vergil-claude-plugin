// Tests for the hooks module (hooks/register.tsx): the AgentRow label.
// Run with `claude plugin test <plugin root>` on Claude Code 2.1.326 or later.
import { expect, test } from 'claude-code/testing'

import { elapsed, isFinished, taskLabel, tokens } from '../register'

const START = 1_000_000

/** An AgentRow render request for one running subagent. */
function agentRow(props: Record<string, unknown>) {
  return {
    plugin: 'vergil',
    component: 'AgentRow',
    requestId: 'a1',
    props: {
      id: 'a1',
      description: 'Implement vergil-tooling#4931 (Task 15)',
      type: 'general-purpose',
      status: 'running',
      kind: 'local_agent',
      taskStatus: 'running',
      label: 'Running the test suite\nsecond line',
      startTime: START,
      cwd: '/',
      tokenCount: 0,
      tokenSamples: [],
      hasRow: true,
      rowIds: ['a1'],
      isHidden: false,
      ...props,
    },
  } as const
}

/** A live writer dispatched by the task run `a1`. */
const LIVE_CHILD = {
  id: 'c1',
  parentId: 'a1',
  description: 'Write vergil-tooling#4931',
  type: 'vergil:implementer',
  status: 'running',
  kind: 'local_agent',
  taskStatus: 'running',
  label: 'Writing the change',
  startTime: START,
  cwd: '/',
  tokenCount: 0,
  tokenSamples: [],
} as const

test('a task and its issue make the label', () => {
  expect(taskLabel('Implement vergil-tooling#4931 (Task 15)')).toBe(
    'Task 15 (vergil-tooling#4931)',
  )
})

test('a batch lists every issue, once each', () => {
  expect(
    taskLabel('Batch 6b/6c/9/10: #4917 #4918, #4926 and #4927 (#4917)'),
  ).toBe('Batch 6b/6c/9/10 (#4917, #4918, #4926, #4927)')
})

test('a task whose ID has a letter prefix makes the label', () => {
  expect(taskLabel('Task D2 vergil-project/vergil-tooling#4931')).toBe(
    'Task D2 (vergil-tooling#4931)',
  )
  expect(taskLabel('Task V1a vergil-project/vergil-tooling#4932')).toBe(
    'Task V1a (vergil-tooling#4932)',
  )
})

test('the doc-review bookend makes the label', () => {
  expect(
    taskLabel('Task doc-review vergil-project/vergil-tooling#4933'),
  ).toBe('Task doc-review (vergil-tooling#4933)')
})

test('a batch names its repo once, on the first member, and lists every member', () => {
  expect(taskLabel('Batch 6b/6c vergil-project/vergil-tooling#4917 #4918')).toBe(
    'Batch 6b/6c (vergil-tooling#4917, #4918)',
  )
  expect(taskLabel('Batch vergil-project/vergil-tooling#5012 #5013')).toBe(
    'vergil-tooling#5012, #5013',
  )
})

test('a batch of prefixed and bookend IDs names every member', () => {
  expect(taskLabel('Batch 6/D2 vergil-project/vergil-tooling#4917 #4918')).toBe(
    'Batch 6/D2 (vergil-tooling#4917, #4918)',
  )
  expect(
    taskLabel('Batch 6/V1a/doc-review vergil-project/vergil-tooling#4919 #4920 #4921'),
  ).toBe('Batch 6/V1a/doc-review (vergil-tooling#4919, #4920, #4921)')
})

test('an owner is dropped and a bare issue stands alone', () => {
  expect(taskLabel('Implement vergil-project/vergil-claude-plugin#1267')).toBe(
    'vergil-claude-plugin#1267',
  )
})

test('a description with no issue gives no label', () => {
  expect(taskLabel('Explore the hook scripts')).toBeUndefined()
  expect(taskLabel('Task 15 research')).toBeUndefined()
})

test('elapsed time reads in seconds, minutes or hours', () => {
  expect(elapsed(38_400)).toBe('38s')
  expect(elapsed(252_000)).toBe('4m12s')
  expect(elapsed(3_840_000)).toBe('1h04m')
})

test('a token count reads in tokens, thousands or millions', () => {
  expect(tokens(842)).toBe('842 tokens')
  expect(tokens(1000)).toBe('1k tokens')
  expect(tokens(1049)).toBe('1k tokens')
  expect(tokens(12_300)).toBe('12.3k tokens')
  expect(tokens(999_400)).toBe('999.4k tokens')
  expect(tokens(999_950)).toBe('1M tokens')
  expect(tokens(1_000_000)).toBe('1M tokens')
  expect(tokens(1_200_000)).toBe('1.2M tokens')
  expect(tokens(1_249_999)).toBe('1.2M tokens')
})

test('an agent that has ended its task is finished, and a live one is not', () => {
  // A running or pending agent is never finished, whatever its children.
  expect(isFinished('running', 'running', 'a1', [])).toBe(false)
  expect(isFinished('pending', 'pending', 'a1', [])).toBe(false)
  // A completed agent whose own status still works is not finished.
  expect(isFinished('completed', 'waiting', 'a1', [])).toBe(false)
  expect(isFinished('completed', 'running', 'a1', [])).toBe(false)
  // A completed agent with no live work of its own is finished.
  expect(isFinished('completed', 'completed', 'a1', [])).toBe(true)
  // A live child of its own keeps it working; another agent's child does not.
  expect(isFinished('completed', 'completed', 'a1', [LIVE_CHILD])).toBe(false)
  expect(
    isFinished('completed', 'completed', 'a1', [
      { ...LIVE_CHILD, status: 'waiting' },
    ]),
  ).toBe(false)
  expect(
    isFinished('completed', 'completed', 'a1', [
      { ...LIVE_CHILD, parentId: 'other' },
    ]),
  ).toBe(true)
  // A child that has ended no longer holds it.
  expect(
    isFinished('completed', 'completed', 'a1', [
      { ...LIVE_CHILD, status: 'completed' },
    ]),
  ).toBe(true)
  // Failed and killed agents have ended, as before.
  expect(isFinished('failed', 'failed', 'a1', [LIVE_CHILD])).toBe(true)
  expect(isFinished('killed', 'killed', 'a1', [])).toBe(true)
})

test('a running task row shows its label, elapsed time, tokens and activity', async ($, on) => {
  on('clock.now', () => ({ value: START + 252_000 }))

  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({
      ...agentRow({ tokenCount: 12_300 }),
      surface,
    })
    expect((await ui.find({ type: 'Text', text: /Task 15/ }))?.text).toBe(
      'Task 15 (vergil-tooling#4931)',
    )
    expect((await ui.find({ type: 'Text', text: /4m12s/ }))?.text).toBe(
      ' · 4m12s · 12.3k tokens · Running the test suite',
    )
    expect(await ui.find({ type: 'Text', text: /general-purpose/ })).toBeUndefined()
    await ui.unmount()
  }
})

test('a finished task row says so, and a description is not repeated', async ($, on) => {
  on('clock.now', () => ({ value: START }))
  on('agent.list', () => ({ value: [] }))

  const ui = await $.ui.mount({
    ...agentRow({
      taskStatus: 'completed',
      status: 'completed',
      label: 'Implement vergil-tooling#4931 (Task 15)',
    }),
    surface: 'terminal',
  })
  expect((await ui.find({ type: 'Text', text: /done/ }))?.text).toBe(' · done')
  await ui.unmount()
})

test('a finished task row keeps its token count', async ($, on) => {
  on('clock.now', () => ({ value: START }))
  on('agent.list', () => ({ value: [] }))

  const ui = await $.ui.mount({
    ...agentRow({
      taskStatus: 'completed',
      status: 'completed',
      tokenCount: 1_000,
      label: 'Implement vergil-tooling#4931 (Task 15)',
    }),
    surface: 'terminal',
  })
  expect((await ui.find({ type: 'Text', text: /done/ }))?.text).toBe(
    ' · done · 1k tokens',
  )
  await ui.unmount()
})

test('a completed row waiting on its own background work shows elapsed time', async ($, on) => {
  on('clock.now', () => ({ value: START + 252_000 }))
  on('agent.list', () => ({ value: [] }))

  const ui = await $.ui.mount({
    ...agentRow({
      taskStatus: 'completed',
      status: 'waiting',
      label: 'Implement vergil-tooling#4931 (Task 15)',
    }),
    surface: 'terminal',
  })
  expect((await ui.find({ type: 'Text', text: /4m12s/ }))?.text).toBe(' · 4m12s')
  expect(await ui.find({ type: 'Text', text: /done/ })).toBeUndefined()
  await ui.unmount()
})

test('a completed row with a live child shows elapsed time, not done', async ($, on) => {
  on('clock.now', () => ({ value: START + 252_000 }))
  on('agent.list', () => ({ value: [LIVE_CHILD] }))

  const ui = await $.ui.mount({
    ...agentRow({
      taskStatus: 'completed',
      status: 'completed',
      label: 'Implement vergil-tooling#4931 (Task 15)',
    }),
    surface: 'terminal',
  })
  expect((await ui.find({ type: 'Text', text: /4m12s/ }))?.text).toBe(' · 4m12s')
  expect(await ui.find({ type: 'Text', text: /done/ })).toBeUndefined()
  await ui.unmount()
})

test('a completed row whose children have all ended reads done', async ($, on) => {
  on('clock.now', () => ({ value: START + 252_000 }))
  on('agent.list', () => ({
    value: [{ ...LIVE_CHILD, status: 'completed', taskStatus: 'completed' }],
  }))

  const ui = await $.ui.mount({
    ...agentRow({
      taskStatus: 'completed',
      status: 'completed',
      label: 'Implement vergil-tooling#4931 (Task 15)',
    }),
    surface: 'terminal',
  })
  expect((await ui.find({ type: 'Text', text: /done/ }))?.text).toBe(' · done')
  await ui.unmount()
})

test('a row with no issue, a hidden row and a set body go to the engine', async ($, on) => {
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)

    return <Text>engine</Text>
  })

  for (const props of [
    { description: 'Explore the hook scripts' },
    { isHidden: true },
    { body: 'from settings' },
  ]) {
    const ui = await $.ui.mount({ ...agentRow(props), surface: 'terminal' })
    expect((await ui.find({ type: 'Text', text: /engine/ }))?.text).toBe('engine')
    await ui.unmount()
  }
})
