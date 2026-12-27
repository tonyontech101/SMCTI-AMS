'use client'

import { useEffect, useState, type CSSProperties } from 'react'
import { PROGRAMS, program as programOf, records, standing, STUDENTS, TOTAL, type Program, type Student } from '../students'
import Avatar from './Avatar'
import { Icon, ICONS } from './icons'

const FILTERS = [
  ['all', 'All'],
  ['track', 'On track'],
  ['missing', 'Missing a tap-out'],
  ['behind', 'Behind'],
] as const
type Filter = (typeof FILTERS)[number][0]
const at = (i: number) => ({ '--i': i }) as CSSProperties
const count = (n: number, word: string) => `${n} ${word}${n === 1 ? '' : 's'}`

type Props = { program?: Program; openStudent: (id: string) => void }

export default function Cards({ program, openStudent }: Props) {
  const [filter, setFilter] = useState<Filter>('all')
  const [typed, setTyped] = useState('')

  const q = typed.trim().toLowerCase()
  const found = STUDENTS.filter((s) => !q || s.name.toLowerCase().includes(q) || s.id.toLowerCase().includes(q))
  const shown = found.filter((s) => filter === 'all' || standing(s).state === filter).sort((a, b) => a.name.localeCompare(b.name))
  // a program is only a title over its students' folders; one with nothing to show is left out
  const groups = PROGRAMS.map(([code, name, about]) => ({ code, name, about, logo: `/programs/${code.toLowerCase()}.webp`, students: shown.filter((s) => programOf(s) === code) })).filter((g) => g.students.length)

  // coming from a student's record, start at their program
  useEffect(() => {
    if (program) document.getElementById(`fd-${program}`)?.scrollIntoView()
    else document.querySelector('.ov-main')?.scrollTo(0, 0)
  }, [program])

  return (
    <>
      <header className="ov-top fd-top ov-in" style={at(0)}>
        <div className="ov-date">
          <h1>Activity cards</h1>
          <p>
            {STUDENTS.length} sample students in {PROGRAMS.length} programs
          </p>
        </div>
        <label className="ov-search">
          <Icon d={ICONS.search} />
          <input type="search" placeholder="Name or ID number" aria-label="Find a student folder" value={typed} onChange={(e) => setTyped(e.target.value)} />
        </label>
      </header>

      <div className="fd-bar ov-in" style={at(1)} role="group" aria-label="Show">
        {FILTERS.map(([id, label]) => (
          <button key={id} type="button" aria-pressed={filter === id} onClick={() => setFilter(id)}>
            {label} <span>{found.filter((s) => id === 'all' || standing(s).state === id).length}</span>
          </button>
        ))}
      </div>
      <ul className="fd-key ov-in" style={at(1)} aria-label="What the stub boxes mean">
        {[...Object.entries(STUB), ['none', 'Not held yet']].map(([status, label]) => (
          <li key={status}>
            <i data-s={status} aria-hidden="true" />
            {label}
          </li>
        ))}
      </ul>

      {/* keyed, so the folders drop in again when the filter changes */}
      <div className="fd-groups" key={filter}>
        {groups.map((g, n) => (
          <section key={g.code} id={`fd-${g.code}`} aria-labelledby={`fd-${g.code}-title`}>
            <header className="fd-title">
              <img className="fd-logo" src={g.logo} alt="" width={64} height={64} />
              <div className="fd-name">
                <h2 id={`fd-${g.code}-title`}>{g.name}</h2>
                <p>{g.about}</p>
              </div>
              <span className="fd-rule" aria-hidden="true" />
              <p className="fd-count">
                <b>{g.code}</b>
                {count(g.students.length, 'student')}
              </p>
            </header>
            <ul className="fd-grid">
              {g.students.map((s, i) => (
                <li key={s.id} className="ov-in" style={at(Math.min(n * 2 + i, 8))}>
                  <StudentFolder s={s} onClick={() => openStudent(s.id)} />
                </li>
              ))}
            </ul>
          </section>
        ))}
        {!groups.length && <p className="lk-none">No folder matches. Check the name or ID, or show all.</p>}
      </div>
    </>
  )
}

const STUB = { signed: 'Tap-in', late: 'Tap-in, late', waiting: 'Waiting for tap-out', missing: 'No tap-out' }

// ID on the back's tab, the newest tap record on the paper inside, the student on the cover
function StudentFolder({ s, onClick }: { s: Student; onClick: () => void }) {
  const { signed, missing, state } = standing(s)
  const all = records(s)
  const last = all[0]
  // one stub per activity on the card, oldest first; the rest are still to come
  const stubs = [...all].reverse()
  return (
    <button type="button" className="fd" onClick={onClick}>
      <span className="fd-back">
        <em>{s.id}</em>
      </span>
      <span className="fd-sheet">
        <b>{last.name}</b>
        <small>Latest tap, {last.date}</small>
        <span className="fd-taps">
          <span>
            <Icon d={ICONS.tapIn} />
            <span className="fd-sr">Tap in </span>
            {last.tapIn}
          </span>
          <span data-s={last.status}>
            <Icon d={ICONS.tapOut} />
            <span className="fd-sr">Tap out </span>
            {last.status === 'missing' ? 'Missing' : last.status === 'waiting' ? `From ${last.tapOut}` : last.tapOut}
          </span>
        </span>
      </span>
      <span className="fd-front">
        {s.photo ? <img className="fd-face" src={s.photo} alt="" /> : <Avatar id={s.id} woman={s.woman} className="fd-face" />}
        <span className="lk-tag" data-s={state === 'track' ? 'signed' : state === 'missing' ? 'waiting' : 'missing'}>
          {state === 'track' ? 'On track' : state === 'missing' ? `Missing ${missing}` : 'Behind'}
        </span>
        <span className="fd-who">
          <strong title={s.name}>{s.name}</strong>
          <small>{s.course.slice(s.course.indexOf(' ') + 1)}</small>
        </span>
        <span className="fd-stamps" aria-hidden="true">
          {Array.from({ length: TOTAL }, (_, i) => {
            const r = stubs[i]
            return <i key={i} data-s={r?.status} title={r ? `${i + 1}. ${r.name}, ${r.date}: ${STUB[r.status]}` : `${i + 1}. Not held yet`} />
          })}
        </span>
        <span className="fd-foot">
          <span>
            <b>{signed}</b>/{TOTAL} signed
          </span>
          <Icon d={ICONS.right} />
        </span>
      </span>
    </button>
  )
}
