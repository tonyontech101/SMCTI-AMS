'use client'

import { useEffect, useState, type CSSProperties, type ReactNode } from 'react'
import { dateKey, loadEvents, parseDate, saveEvents, span, time12, type EventItem } from '../events'
import Announcements from './Announcements'
import Calendar from './Calendar'
import Cards from './Cards'
import Events from './Events'
import { Icon, ICONS } from './icons'
import Logo from './Logo'
import SideNav, { type Page } from './SideNav'
import type { Program } from '../students'
import Lookup from './Lookup'

// The console's pages, copied from the approved designs. Student names and attendance numbers are sample data.

const CHECKINS = [
  ['Juan M. Dela Cruz', 2, '7:42 AM', 'JD'],
  ['Maria Clara Santos', 1, '7:41 AM', 'MS'],
  ['Carlo Miguel Reyes', 2, '7:41 AM', 'CR'],
  ['Angela Mae Lim', 1, '7:40 AM', 'AL'],
  ['Patricia Anne Cruz', 2, '7:39 AM', 'PC'],
  ['Joshua Paul Tan', 1, '7:39 AM', 'JT'],
  ['Kevin Andre Villanueva', 2, '7:38 AM', 'KV'],
] as const

const BARS = [
  ['Aug', 74, 84.1],
  ['Sep', 90, 86.5],
  ['Oct', 85, 85.8],
  ['Nov', 105, 87.2],
  ['Dec', 109, 91.4],
] as const

type Start = { id?: string; date?: string; query?: string; program?: Program }

// position in the entrance stagger
const at = (i: number) => ({ '--i': i }) as CSSProperties

function Count({ to, digits = 0 }: { to: number; digits?: number }) {
  const [value, setValue] = useState(() => (matchMedia('(prefers-reduced-motion: reduce)').matches ? to : 0))
  useEffect(() => {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let frame = 0
    const start = performance.now()
    const tick = (now: number) => {
      const t = Math.min((now - start) / 1400, 1)
      setValue(to * (1 - (1 - t) ** 3))
      if (t < 1) frame = requestAnimationFrame(tick)
    }
    frame = requestAnimationFrame(tick)
    return () => cancelAnimationFrame(frame)
  }, [to])
  return <>{value.toLocaleString('en-US', { minimumFractionDigits: digits, maximumFractionDigits: digits })}</>
}

// the design is drawn at 1440 x 960 and scaled to the window
function useScale() {
  const fit = () => {
    const scale = innerWidth <= 1100 ? 1 : Math.min(Math.max(Math.min(innerWidth / 1440, innerHeight / 960), 0.8), 1.4)
    return scale
  }
  const [scale, setScale] = useState(fit)
  useEffect(() => {
    const resize = () => setScale(fit())
    addEventListener('resize', resize)
    return () => removeEventListener('resize', resize)
  }, [])
  return scale
}

const Card = ({ className, i, children }: { className: string; i: number; children: ReactNode }) => (
  <section className={`ov-card ov-in ${className}`} style={at(i)}>
    {children}
  </section>
)

export default function Overview({ onSignOut }: { onSignOut: () => void }) {
  const scale = useScale()
  const [notice, setNotice] = useState('')
  const [events, setEvents] = useState(loadEvents)
  // which page is open; `visit` remounts the Events form when asked for again
  const [page, setPage] = useState<{ name: Page; start: Start; visit: number }>({ name: 'overview', start: {}, visit: 0 })
  const go = (name: Page, start: Start = {}) => {
    setPage((p) => ({ name, start, visit: p.visit + 1 }))
    scrollTo(0, 0) // on phones the window scrolls, not the page area
  }
  // what is on screen is always what is saved
  const change = (next: EventItem[]) => {
    const saved = saveEvents(next)
    if (saved) setEvents(next)
    else setNotice('Not saved: this browser is out of space. Delete an old event and try again.')
    return saved
  }

  // today's event, else the next one; the clock ticks so its status stays right
  const [now, setNow] = useState(() => new Date())
  useEffect(() => {
    const timer = setInterval(() => setNow(new Date()), 30_000)
    return () => clearInterval(timer)
  }, [])
  const today = dateKey(now)
  const hero = events.filter((e) => !e.draft && e.date >= today).sort((a, b) => a.date.localeCompare(b.date))[0]
  const clock = `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`
  const status = !hero || hero.date !== today ? 'Next event' : clock < hero.inFrom ? 'Later today' : clock <= hero.outTo ? 'Happening now' : 'Ended today'

  useEffect(() => {
    if (!notice) return
    const timer = setTimeout(() => setNotice(''), 3000)
    return () => clearTimeout(timer)
  }, [notice])

  const soon = (what: string) => () => setNotice(`${what} is not connected yet.`)

  return (
    <div className="ov" style={{ '--z': scale } as CSSProperties}>
      {/* the dock includes the gap around the panel, so the screen edge opens it too */}
      <div className="ov-dock">
        <aside className="ov-side">
          <div className="ov-brand ov-slide" style={at(0)}>
            <span className="ov-badge">
              <Logo paint ms={1400} />
            </span>
            <p className="ov-label">
              <strong>MRN Events</strong>
              <span>Organizer console</span>
            </p>
          </div>
          <SideNav page={page.name} go={go} />
          <div className="ov-foot">
            <div className="ov-gates ov-slide" style={at(7)}>
              <span className="ov-gate-dot">
                <Icon d={ICONS.gate} />
              </span>
              <p className="ov-label">
                <strong>4 gates online</strong>
              </p>
            </div>
            <div className="ov-user ov-slide" style={at(8)}>
              <span className="ov-avatar">OS</span>
              <p className="ov-label">
                <strong>OSAS Office</strong>
                <span>Administrator</span>
              </p>
              <button type="button" className="ov-out" aria-label="Sign out" title="Sign out" onClick={onSignOut}>
                <Icon d={ICONS.out} />
              </button>
            </div>
          </div>
        </aside>
      </div>

      <main className="ov-main">
        {page.name === 'cards' ? (
          <Cards key={page.visit} program={page.start.program} openStudent={(id) => go('student', { query: id })} />
        ) : page.name === 'student' ? (
          <Lookup key={page.visit} query={page.start.query ?? ''} notify={setNotice} openCards={(program) => go('cards', { program })} />
        ) : page.name === 'announce' ? (
          <Announcements events={events} notify={setNotice} />
        ) : page.name === 'events' ? (
          <Events key={page.visit} items={events} onChange={change} notify={setNotice} start={page.start} />
        ) : (
          <>
        <header className="ov-top ov-in" style={at(0)}>
          <div className="ov-date">
            <h1>{now.toLocaleDateString('en-GB', { weekday: 'long' })}, {now.toLocaleDateString('en-GB', { day: 'numeric', month: 'long' })}</h1>
            <p>1st semester, A.Y. 2026–2027</p>
          </div>
          <form
            role="search"
            onSubmit={(e) => {
              e.preventDefault()
              go('student', { query: new FormData(e.currentTarget).get('q') as string })
            }}
          >
            <label className="ov-search">
              <Icon d={ICONS.search} />
              <input type="search" name="q" placeholder="Search a student" aria-label="Search a student" />
            </label>
          </form>
          <button type="button" className="ov-bell" aria-label="Notifications" onClick={soon('Notifications')}>
            <Icon d={ICONS.bell} />
          </button>
          <button type="button" className="ov-new" onClick={() => go('events')}>
            <Icon d={ICONS.plus} />
            New event
          </button>
        </header>

        <div className="ov-grid">
          <Card className="ov-live" i={1}>
            <div className="ov-mark" aria-hidden="true">
              <Logo />
            </div>
            {hero ? (
              <>
                <div className="ov-event">
                  <span className="ov-now">{status}</span>
                  <h2>{hero.name}</h2>
                  <p>
                    <Icon d={ICONS.pin} />
                    {hero.venue}
                  </p>
                  <p>
                    <Icon d={ICONS.clock} />
                    {hero.date === today
                      ? `Tap out opens at ${time12(hero.outFrom)}`
                      : `${parseDate(hero.date).toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}, tap in ${span(hero.inFrom, hero.inTo)}`}
                  </p>
                </div>
                {/* no gate readers are connected, so a new event starts at zero */}
                <div className="ov-count">
                  <p className="ov-big">
                    <strong>0</strong>
                    of 1,554 checked in
                  </p>
                  <div className="ov-progress" role="progressbar" aria-label="Checked in" aria-valuenow={0} aria-valuemin={0} aria-valuemax={1554}>
                    <span style={{ width: 0 }} />
                  </div>
                  <p className="ov-gatesplit">
                    <span>Gate 1: 0</span>
                    <span>Gate 2: 0</span>
                  </p>
                  <button type="button" className="ov-remind" onClick={soon('The tap-out reminder')}>
                    <Icon d={ICONS.ringing} />
                    Remind to tap out
                  </button>
                </div>
              </>
            ) : (
              <div className="ov-event">
                <h2>No event scheduled</h2>
                <p>Publish one in Events and it shows here and on the calendar.</p>
              </div>
            )}
          </Card>

          <Card className="ov-rate" i={2}>
            <div>
              <h2>Attendance this month</h2>
              <p className="ov-pct">
                <Count to={91.4} digits={1} />%
              </p>
              <p className="ov-up">Up 4.2% from Nov</p>
            </div>
            <ul className="ov-bars">
              {BARS.map(([label, height, rate], i) => (
                <li key={label} style={{ '--i': i, '--h': `${height}px` } as CSSProperties} tabIndex={0} aria-label={`${label}: ${rate}%`}>
                  <b aria-hidden="true">{rate}%</b>
                  <span />
                  {label}
                </li>
              ))}
            </ul>
          </Card>

          <Card className="ov-cal" i={3}>
            <Calendar items={events} onChange={change} onOpen={(start) => go('events', start)} students={CHECKINS.map(([name]) => name)} />
          </Card>

          <Card className="ov-checks" i={4}>
            <div className="ov-head">
              <h2>Latest check-ins</h2>
              <span className="ov-livepill">
                <Icon d={ICONS.live} />
                Live
              </span>
            </div>
            <ul>
              {CHECKINS.map(([name, gate, time, initials], i) => (
                <li key={name} style={at(i)}>
                  <span className="ov-avatar">{initials}</span>
                  <p>
                    <strong>{name}</strong>
                    <span>Gate {gate}</span>
                  </p>
                  <time>{time}</time>
                </li>
              ))}
            </ul>
          </Card>
        </div>
          </>
        )}
      </main>
      <div role="status" className="ov-status">
        {notice && <p key={notice}>{notice}</p>}
      </div>
    </div>
  )
}
