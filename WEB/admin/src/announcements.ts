// What the console sends and the student app reads (table `announcements`).

import type { Program } from './students'

export const TYPES = [
  ['change', 'Change of plan'],
  ['reminder', 'Reminder'],
  ['tapout', 'Tap out open'],
] as const
export const PLATFORMS = [
  ['android', 'Android', 1042], // sample phone counts from the design
  ['ios', 'iPhone', 512],
] as const

export type Draft = {
  type: (typeof TYPES)[number][0]
  title: string
  message: string
  event: string // name of the event it opens, '' for none
  audience: 'All students' | Program | 'Missing a tap-out'
  platforms: string[]
  scheduled: boolean
  at: string // datetime-local value, used when scheduled
}
export const emptyDraft = (): Draft => ({ type: 'change', title: '', message: '', event: '', audience: 'All students', platforms: ['android', 'ios'], scheduled: false, at: '' })

export type Sent = { id: string; type: Draft['type']; title: string; audience: string; publish_at: string }

// why this cannot be sent, or '' when it can
export function problem(d: Draft, now = Date.now()) {
  if (!d.title.trim()) return 'Give the announcement a title.'
  if (!d.message.trim()) return 'Write the message.'
  if (d.audience === 'Missing a tap-out') return 'Tap-out records are not collected yet, so that group cannot be picked.'
  if (!d.platforms.length) return 'Choose Android, iPhone, or both.'
  if (d.scheduled && !(new Date(d.at).getTime() > now)) return 'Pick a date and time later than now.'
  return ''
}

export const toRow = (d: Draft) => ({
  type: d.type,
  title: d.title.trim(),
  message: d.message.trim(),
  event_title: d.event || null,
  audience: d.audience === 'All students' ? 'all' : d.audience,
  platforms: d.platforms,
  ...(d.scheduled && { publish_at: new Date(d.at).toISOString() }), // otherwise the database clock stamps it
})
