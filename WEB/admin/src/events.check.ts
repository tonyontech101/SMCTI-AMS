// node src/events.check.ts
import assert from 'node:assert/strict'
// @ts-ignore Node needs the extension; the bundler never imports this file
import { blank, kindOf, parseEvents, problem, span } from './events.ts'

const e = { ...blank('2027-01-08'), id: 'a', name: 'First Friday Mass', venue: 'Chapel', who: 'All students', artwork: 'data:,', inFrom: '07:00', inTo: '08:00', outFrom: '11:00', outTo: '12:00' }
assert.equal(problem(e, [e]), '') // saving itself is not a clash
assert.match(problem({ ...e, id: 'b' }, [e]), /already on that date/)
assert.match(problem({ ...e, outFrom: '07:30' }, []), /after tap in/)
assert.match(problem({ ...e, artwork: '' }, []), /stub artwork/)
assert.equal(span('08:30', '09:30'), '8:30 to 9:30 AM')
assert.equal(span('11:30', '13:00'), '11:30 AM to 1:00 PM')
assert.equal(kindOf(e.name), 'mass')
assert.deepEqual(parseEvents(JSON.stringify([e, { id: 1 }, null])), [e])
assert.deepEqual(parseEvents('not json'), [])
console.log('events ok')
