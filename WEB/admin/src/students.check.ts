// node src/students.check.ts
import assert from 'node:assert/strict'
// @ts-ignore Node needs the extension; the bundler never imports this file
import { find, program, PROGRAMS, records, standing, STUDENTS, TOTAL } from './students.ts'

assert.equal(find(' c231542 ')?.name, 'Juan M. Dela Cruz')
assert.equal(find('santos')?.id, 'C240817')
assert.equal(find(''), undefined)
assert.equal(find('nobody'), undefined)
const rows = records(STUDENTS[0])
const n = (s: string) => rows.filter((r) => r.status === s).length
assert.deepEqual([rows.length, n('signed') + n('late'), n('waiting'), n('missing')], [19, 17, 1, 1]) // the design's counts
assert.ok(rows.length <= TOTAL)
assert.equal(new Set(STUDENTS.map((s) => s.id)).size, STUDENTS.length)
assert.ok(STUDENTS.every((s) => /^C\d{6}$/.test(s.id)))
// every program has students, and a folder's numbers match the records behind it
for (const [code] of PROGRAMS) assert.ok(STUDENTS.filter((s) => program(s) === code).length >= 5, code)
assert.ok(find('maria clara')?.woman && !find('juan')?.woman)
assert.ok(STUDENTS.every((s) => PROGRAMS.some(([code]) => code === program(s))))
assert.equal(new Set(STUDENTS.map((s) => s.name)).size, STUDENTS.length)
for (const s of STUDENTS) {
  const all = records(s)
  assert.equal(standing(s).signed, all.filter((r) => r.status === 'signed' || r.status === 'late').length, s.name)
}
console.log('students ok')
