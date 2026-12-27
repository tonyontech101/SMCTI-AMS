'use client'

import { useState, type CSSProperties, type FormEvent } from 'react'
import { find, program, records, TOTAL, type Program, type Status } from '../students'
import Avatar from './Avatar'
import { Icon, ICONS } from './icons'

const STATUS = { signed: 'Signed', late: 'Signed, late', waiting: 'Waiting for tap-out', missing: 'No tap-out' } as const
const FILTERS = [
  ['all', 'All', () => true],
  ['signed', 'Signed', (s: Status) => s === 'signed' || s === 'late'],
  ['waiting', 'Waiting', (s: Status) => s === 'waiting'],
  ['missing', 'No tap-out', (s: Status) => s === 'missing'],
] as const
const at = (i: number) => ({ '--i': i }) as CSSProperties

type Props = { query: string; notify: (message: string) => void; openCards: (program: Program) => void }

export default function Lookup({ query, notify, openCards }: Props) {
  const [typed, setTyped] = useState(query || 'C231542')
  const [student, setStudent] = useState(() => find(query || 'C231542'))
  const [filter, setFilter] = useState<(typeof FILTERS)[number][0]>('all')
  const [all, setAll] = useState(false)

  const search = (e: FormEvent) => {
    e.preventDefault()
    if (!typed.trim()) return notify('Type a school ID or a name.')
    const found = find(typed)
    setStudent(found)
    setFilter('all')
    setAll(false)
    if (!found) notify(`No student matches “${typed.trim()}”.`)
  }

  const rows = student ? records(student) : []
  const test = FILTERS.find(([id]) => id === filter)![2]
  const matches = rows.filter((r) => test(r.status))
  const shown = all ? matches : matches.slice(0, 7)
  const signed = rows.filter((r) => FILTERS[1][2](r.status)).length
  // one segment per activity, oldest first, then the ones still to come
  const bar = [...rows].reverse().map((r) => r.status)

  return (
    <>
      <header className="ov-top lk-top ov-in" style={at(0)}>
        <div className="ov-date">
          <h1>Find a student</h1>
          <p>Tap a school ID on the desk reader, or search</p>
        </div>
        <form className="lk-search" role="search" onSubmit={search}>
          {/* a USB card reader types the ID and presses Enter, so the field starts focused */}
          <label className="ov-search">
            <Icon d={ICONS.search} />
            <input type="search" aria-label="School ID or name" placeholder="School ID or name" autoFocus value={typed} onChange={(e) => setTyped(e.target.value)} onFocus={(e) => e.target.select()} />
          </label>
          <button type="submit" className="ev-publish">
            Search
          </button>
        </form>
      </header>

      <div className="lk-row">
        <section className="ov-card lk-tap ov-in" style={at(1)}>
          <span>
            <Icon d={ICONS.gate} />
          </span>
          <h2>Tap a school ID</h2>
          <p>Desk reader is ready</p>
        </section>

        <section className="ov-card lk-who ov-in" style={at(2)} aria-live="polite">
          {student ? (
            <>
              {student.photo ? <img src={student.photo} alt="" /> : <Avatar id={student.id} woman={student.woman} className="lk-face" />}
              <div>
                <div className="lk-name">
                  <h2>{student.name}</h2>
                  {rows.some((r) => r.status === 'missing') && rows.length - signed > 2 ? (
                    <em className="lk-tag" data-s="waiting">Needs follow-up</em>
                  ) : (
                    <em className="lk-tag" data-s="signed">Good standing</em>
                  )}
                </div>
                <p className="lk-id">
                  {student.id}, {student.course}
                </p>
                <p className="lk-count">
                  {signed} of {TOTAL} activities signed
                </p>
                <div className="lk-bar" aria-hidden="true">
                  {Array.from({ length: TOTAL }, (_, i) => (
                    <i key={i} data-s={bar[i]} />
                  ))}
                </div>
              </div>
              <button type="button" className="lk-card" onClick={() => openCards(program(student))}>
                Open activity card
              </button>
            </>
          ) : (
            <p className="lk-none">No student found. Check the ID or name and search again.</p>
          )}
        </section>
      </div>

      {student && (
        <section className="ov-card lk-list ov-in" style={at(3)}>
          <div className="lk-head">
            <h2>This semester</h2>
            <div role="group" aria-label="Show">
              {FILTERS.map(([id, label, match]) => (
                <button key={id} type="button" aria-pressed={filter === id} onClick={() => (setFilter(id), setAll(false))}>
                  {label} <span>{rows.filter((r) => match(r.status)).length}</span>
                </button>
              ))}
            </div>
          </div>

          <div className="lk-scroll">
            <table>
              <thead>
                <tr>
                  <th scope="col">Event</th>
                  <th scope="col">Joined as</th>
                  <th scope="col">Tap in</th>
                  <th scope="col">Tap out</th>
                  <th scope="col">Status</th>
                </tr>
              </thead>
              <tbody>
                {shown.map((r) => (
                  <tr key={r.name + r.date}>
                    <td>
                      <div className="lk-event">
                      <span className="lk-tile" data-warm={r.warm || undefined}>
                        <Icon d={ICONS[r.icon]} />
                      </span>
                      <span>
                        <strong>{r.name}</strong>
                        <small>
                          {r.date}, {r.venue}
                        </small>
                      </span>
                      </div>
                    </td>
                    <td>{r.joined}</td>
                    <td>
                      <Icon d={ICONS.tapIn} />
                      <b>{r.tapIn}</b>
                    </td>
                    <td data-s={r.status}>
                      <Icon d={ICONS.tapOut} />
                      <b>{r.status === 'missing' ? 'Missing' : r.status === 'waiting' ? `From ${r.tapOut}` : r.tapOut}</b>
                    </td>
                    <td>
                      <em className="lk-tag" data-s={r.status}>
                        {STATUS[r.status]}
                      </em>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          {matches.length === 0 && <p className="lk-none">Nothing in this list.</p>}
          {matches.length > 7 && (
            <button type="button" className="lk-more" onClick={() => setAll(!all)}>
              {all ? 'Show fewer' : `Show all ${matches.length}`}
            </button>
          )}
        </section>
      )}
    </>
  )
}
