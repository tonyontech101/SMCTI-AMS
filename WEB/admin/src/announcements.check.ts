// node src/announcements.check.ts
import assert from 'node:assert/strict'
// @ts-ignore Node needs the extension; the bundler never imports this file
import { emptyDraft, problem, toRow } from './announcements.ts'

const d = { ...emptyDraft(), title: ' Moved ', message: 'New time.' }
assert.equal(problem(d), '')
assert.match(problem({ ...d, title: ' ' }), /title/)
assert.match(problem({ ...d, platforms: [] }), /Android/)
assert.match(problem({ ...d, audience: 'Missing a tap-out' }), /not collected/)
assert.match(problem({ ...d, scheduled: true, at: '' }), /later than now/)
assert.match(problem({ ...d, scheduled: true, at: '2000-01-01T08:00' }), /later than now/)
assert.deepEqual(toRow(d), { type: 'change', title: 'Moved', message: 'New time.', event_title: null, audience: 'all', platforms: ['android', 'ios'] })
assert.ok(toRow({ ...d, scheduled: true, at: '2027-01-05T08:00' }).publish_at?.endsWith('Z'))
console.log('announcements ok')
