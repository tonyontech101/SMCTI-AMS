// Run with: node src/spring.check.ts
import assert from 'node:assert/strict'
// @ts-ignore Node needs the extension; the bundler never imports this file
import { project, step } from './spring.ts'

let x = 0
let v = 0
let peak = 0
for (let i = 0; i < 120; i++) {
  ;[x, v] = step(x, v, 1, 1, 0.35, 1 / 60)
  peak = Math.max(peak, x)
}
assert.ok(Math.abs(x - 1) < 0.001 && peak <= 1.001, 'critically damped spring settles without overshoot')
assert.ok(Math.abs(project(1000) - 499) < 0.001)
console.log('spring ok')
