'use client'

import { useEffect, useLayoutEffect, useMemo, useRef, useState, type CSSProperties, type KeyboardEvent, type PointerEvent } from 'react'
import { dateKey, kindOf, parseDate, span, time12, type EventItem } from '../events'
import { project, spring } from '../spring'
import { Icon, ICONS } from './icons'
import Passes from './Passes'
import Stub from './Stub'

type Kind = 'mass' | 'academic' | 'sports' | 'campus'
type Event = { id: string; name: string; icon: keyof typeof ICONS; kind: Kind; time: string; tapIn: string; tapOut: string; place: string }

const ICON = { mass: 'church', academic: 'flask', sports: 'ball', campus: 'party' } as const
const toEvent = (e: EventItem): Event => {
  const kind = kindOf(e.name)
  return { id: e.id, name: e.name, kind, icon: ICON[kind], time: time12(e.inFrom), tapIn: span(e.inFrom, e.inTo), tapOut: span(e.outFrom, e.outTo), place: e.venue }
}

const FILTERS = [
  ['all', 'All'],
  ['mass', 'Mass'],
  ['academic', 'Academic'],
  ['sports', 'Sports'],
  ['campus', 'Campus'],
] as const

const TODAY = parseDate(dateKey(new Date()))
const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']

const key = dateKey
const parse = parseDate
const sameMonth = (a: Date, b: Date) => a.getMonth() === b.getMonth() && a.getFullYear() === b.getFullYear()
const addDays = (d: Date, n: number) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n)
const text = (d: Date, options: Intl.DateTimeFormatOptions) => d.toLocaleDateString('en-US', options)

// every student has their own number; these are samples until tickets are issued
const ticketNo = (student: number) => String(404 + student)

// what gets printed on the event's ticket
const stub = (e: Event, d: Date, holder: number) => ({
  name: e.name,
  session: e.time.endsWith('AM') ? 'Morning-in' : 'Afternoon-in', // from the tap-in time
  date: text(d, { month: 'long', day: 'numeric', year: 'numeric' }),
  no: ticketNo(holder),
})

function countdown(d: Date) {
  const days = Math.round((d.getTime() - TODAY.getTime()) / 864e5)
  if (!days) return 'Today'
  if (days === 1) return 'Tomorrow'
  if (days === -1) return 'Yesterday'
  return days > 0 ? `In ${days} days` : `${-days} days ago`
}

type Props = {
  items: EventItem[]
  onChange: (next: EventItem[]) => boolean
  onOpen: (start: { id?: string; date?: string }) => void // to the Events page
  students: readonly string[]
}

export default function Calendar({ items, onChange, onOpen, students }: Props) {
  const [holder, setHolder] = useState(0) // whose tickets are on screen
  // drafts are not on the calendar
  const events = useMemo(() => Object.fromEntries(items.filter((e) => !e.draft).map((e) => [e.date, toEvent(e)])), [items])
  // open on the next event, else on today
  const [selected, setSelected] = useState(() => {
    const next = Object.keys(events).sort().find((k) => k >= key(TODAY))
    return next ? parse(next) : TODAY
  })
  const [week, setWeek] = useState(false)
  const [passes, setPasses] = useState(true) // the hanging-pass view; month and week are one click away
  const [filter, setFilter] = useState<'all' | Kind>('all')
  const [back, setBack] = useState(false) // which way the grid slides in
  const grid = useRef<HTMLDivElement>(null)
  const refocus = useRef(false)
  const [drag, setDrag] = useState<string | null>(null) // date of the event being carried
  const [moved, setMoved] = useState<{ message: string; undo?: EventItem[] } | null>(null)
  const stage = useRef<HTMLDivElement>(null)
  const slide = useRef<HTMLDivElement>(null)
  const glide = useRef<HTMLSpanElement>(null)
  const ghost = useRef<HTMLSpanElement>(null)
  const press = useRef<{ x: number; y: number; scale: number; from: string | null; mode: '' | 'swipe' | 'drag'; base: number; trail: [number, number][] } | null>(null)
  const skipClick = useRef(false)
  const dropTimer = useRef(0)

  // springs write straight to the DOM; React does not re-render per frame
  const [motion] = useState(() => {
    const at = { x: 0, y: 0, gx: 0, gy: 0 }
    const paintGlide = () => {
      if (glide.current) glide.current.style.translate = `${at.x * 100}% ${at.y * 100}%`
    }
    const paintGhost = () => {
      if (ghost.current) ghost.current.style.translate = `${at.gx}px ${at.gy}px`
    }
    return {
      // two axes, two springs, so each keeps its own velocity
      col: spring((n) => ((at.x = n), paintGlide()), 0.8, 0.38),
      row: spring((n) => ((at.y = n), paintGlide()), 0.8, 0.38),
      page: spring((n) => {
        if (!slide.current) return
        slide.current.style.transform = `translateX(${n}px)`
        // fades as it leaves, there is no neighbouring month drawn beside it
        slide.current.style.opacity = String(1 - Math.min(Math.abs(n) / slide.current.offsetWidth, 1) * 0.85)
      }, 1, 0.4),
      gx: spring((n) => ((at.gx = n), paintGhost()), 0.8, 0.3),
      gy: spring((n) => ((at.gy = n), paintGhost()), 0.8, 0.3),
    }
  })

  const select = (date: Date) => {
    setBack(date < selected)
    setSelected(date)
  }
  // same week one step, or the first event (else the 1st) of the neighbouring month
  const step = (by: 1 | -1) => {
    if (passes) {
      const k = list[list.indexOf(key(selected)) + by]
      return k ? select(parse(k)) : undefined
    }
    if (week) return select(addDays(selected, by * 7))
    const first = new Date(selected.getFullYear(), selected.getMonth() + by, 1)
    const hit = Object.keys(events).sort().find((k) => k.startsWith(key(first).slice(0, 7)))
    select(sameMonth(first, TODAY) ? TODAY : hit ? addDays(first, Number(hit.slice(8)) - 1) : first)
  }

  const inFilter = (kind: 'all' | Kind) =>
    Object.keys(events)
      .sort()
      .filter((k) => kind === 'all' || events[k].kind === kind)
  const list = inFilter(filter)
  // the pass view always shows an event, so move to the closest one
  const selectNearest = (kind: 'all' | Kind) => {
    const keys = inFilter(kind)
    const k = keys.find((x) => x >= key(selected)) ?? keys[keys.length - 1]
    if (k) select(parse(k))
  }

  const first = new Date(selected.getFullYear(), selected.getMonth(), 1)
  const length = new Date(selected.getFullYear(), selected.getMonth() + 1, 0).getDate()
  const cells = week
    ? Array.from({ length: 7 }, (_, i) => addDays(selected, i - selected.getDay()))
    : Array.from({ length: Math.ceil((first.getDay() + length) / 7) * 7 }, (_, i) => addDays(first, i - first.getDay()))
  const at = cells.findIndex((d) => key(d) === key(selected))
  const view = week ? `w${key(cells[0])}` : `m${key(first)}`

  const placed = useRef(false)
  useLayoutEffect(() => {
    const move = placed.current ? 'to' : 'set'
    placed.current = true
    motion.col[move](at % 7)
    motion.row[move](Math.floor(at / 7))
  }, [at, view, passes, motion])

  // a new month or week arrives from the side it lives on
  const shownView = useRef(view)
  useLayoutEffect(() => {
    if (shownView.current === view) return
    shownView.current = view
    if (Math.abs(motion.page.value) < 1) motion.page.set(back ? -70 : 70)
    motion.page.to(0)
  }, [view, back, motion])

  useEffect(() => () => Object.values(motion).forEach((m) => m.stop()), [motion])

  useEffect(() => {
    if (!moved) return
    const timer = setTimeout(() => setMoved(null), 8000)
    return () => clearTimeout(timer)
  }, [moved])

  // only events that have not started can be rescheduled, and only to a free later day
  const movable = (k: string) => !!events[k] && k > key(TODAY)
  const reschedule = (from: string, to: string) => {
    if (from === to) return false
    if (to <= key(TODAY) || events[to]) {
      setMoved({ message: events[to] ? 'That day already has an event.' : 'Pick a day after today.' })
      return false
    }
    onChange(items.map((e) => (e.id === events[from].id ? { ...e, date: to } : e)))
    setMoved({ message: `${events[from].name} moved to ${text(parse(to), { month: 'short', day: 'numeric' })}`, undo: items })
    select(parse(to))
    return true
  }

  useEffect(() => {
    if (!refocus.current) return
    refocus.current = false
    grid.current?.querySelector<HTMLElement>('[aria-pressed="true"]')?.focus()
  }, [selected])

  const onKeyDown = (e: KeyboardEvent) => {
    const by = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 }[e.key]
    if (!by) return
    e.preventDefault()
    refocus.current = true
    // Shift + arrows is the keyboard way to drag an event
    if (e.shiftKey && movable(key(selected))) reschedule(key(selected), key(addDays(selected, by)))
    else select(addDays(selected, by))
  }
  // tiles swell towards the cursor, like a dock
  const magnify = (x: number, y: number) => {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const tiles = [...(stage.current?.querySelectorAll<HTMLElement>('.cal-day') ?? [])]
    // measure them all before writing any, so each move costs one layout
    const rects = tiles.map((tile) => tile.getBoundingClientRect())
    tiles.forEach((tile, i) => {
      const r = rects[i]
      const near = Math.max(0, 1 - Math.hypot(x - r.x - r.width / 2, y - r.y - r.height / 2) / (r.width * 1.8))
      tile.style.scale = near ? String(1 + near * near * 0.14) : ''
      tile.style.zIndex = near > 0.5 ? '1' : ''
    })
  }
  const settle = () => magnify(-1e4, -1e4)

  const onPointerDown = (e: PointerEvent<HTMLDivElement>) => {
    if (e.button !== 0) return
    const target = e.target as HTMLElement
    const day = target.closest<HTMLElement>('[data-date]')?.dataset.date
    // the whole tile picks up a movable event; a fixed one only resists when its label is pulled
    const grabbed = day && events[day] && (movable(day) || target.closest('.cal-tag')) ? day : null
    motion.page.stop() // grab it wherever it currently is
    skipClick.current = false
    press.current = {
      x: e.clientX,
      y: e.clientY,
      // screen pixels per CSS pixel: the page is CSS-zoomed
      scale: e.currentTarget.getBoundingClientRect().width / e.currentTarget.offsetWidth,
      from: grabbed,
      mode: '',
      base: motion.page.value,
      trail: [[e.timeStamp, e.clientX]],
    }
  }
  const onPointerMove = (e: PointerEvent<HTMLDivElement>) => {
    const box = e.currentTarget.getBoundingClientRect()
    const p = press.current
    // the button was released outside before the drag began
    if (p && !p.mode && !e.buttons) press.current = null
    if (!press.current || !p) {
      if (e.pointerType === 'mouse') magnify(e.clientX, e.clientY)
      return
    }
    const dx = (e.clientX - p.x) / p.scale
    const dy = (e.clientY - p.y) / p.scale
    if (!p.mode) {
      // a little slack, so a click is still a click
      if (Math.hypot(dx, dy) < 8) return
      if (p.from) p.mode = 'drag'
      else if (Math.abs(dx) > Math.abs(dy)) p.mode = 'swipe'
      else return
      e.currentTarget.setPointerCapture(e.pointerId)
      settle()
      if (p.mode === 'drag') {
        clearTimeout(dropTimer.current)
        setDrag(p.from)
      }
    }
    p.trail = [...p.trail.slice(-4), [e.timeStamp, e.clientX]]
    if (p.mode === 'swipe') return motion.page.set(p.base + dx)
    const x = (e.clientX - box.left) / p.scale
    const y = (e.clientY - box.top) / p.scale
    // resist when the event cannot be moved
    const give = movable(p.from!) ? 1 : 0.12
    const home = origin(p.from!)
    motion.gx.set(home.x + (x - home.x) * give)
    motion.gy.set(home.y + (y - home.y) * give)
    const over = document.elementFromPoint(e.clientX, e.clientY)?.closest<HTMLElement>('[data-date]')
    stage.current!.querySelectorAll('.drop').forEach((n) => n.classList.remove('drop'))
    const k = over?.dataset.date
    if (k && movable(p.from!) && k > key(TODAY) && !events[k]) over!.classList.add('drop')
  }
  // centre of a day tile, in the stage's CSS pixels
  const origin = (k: string) => {
    const box = stage.current!.getBoundingClientRect()
    const scale = box.width / stage.current!.offsetWidth
    const r = stage.current!.querySelector(`[data-date="${k}"]`)?.getBoundingClientRect() ?? box
    return { x: (r.x + r.width / 2 - box.x) / scale, y: (r.y + r.height / 2 - box.y) / scale }
  }
  const onPointerUp = (e: PointerEvent<HTMLDivElement>) => {
    const p = press.current
    press.current = null
    if (!p) return
    if (!p.mode) return motion.page.to(0)
    skipClick.current = true
    const [t0, x0] = p.trail[0]
    const velocity = e.timeStamp > t0 ? (((e.clientX - x0) / p.scale) * 1000) / (e.timeStamp - t0) : 0
    if (p.mode === 'swipe') {
      const width = e.currentTarget.offsetWidth
      const landing = motion.page.value + project(velocity, 0.99)
      if (e.type === 'pointerup' && Math.abs(landing) > width * 0.3) {
        const by = landing < 0 ? 1 : -1
        motion.page.set(motion.page.value + by * width)
        step(by)
      }
      return motion.page.to(0, velocity)
    }
    stage.current!.querySelectorAll('.drop').forEach((n) => n.classList.remove('drop'))
    const over = document.elementFromPoint(e.clientX, e.clientY)?.closest<HTMLElement>('[data-date]')?.dataset.date
    const landed = e.type === 'pointerup' && over && movable(p.from!) && reschedule(p.from!, over)
    if (e.type === 'pointerup' && !movable(p.from!)) setMoved({ message: 'Events that already started cannot move.' })
    if (landed) setDrag(over!) // the event now lives under its new date
    const home = origin(landed ? over! : p.from!)
    motion.gx.to(home.x)
    motion.gy.to(home.y)
    dropTimer.current = window.setTimeout(() => setDrag(null), 320)
  }

  const event = events[key(selected)]
  const upcoming = Object.keys(events)
    .sort()
    .filter((k) => k > key(selected) && (filter === 'all' || events[k].kind === filter))
    .slice(0, 2)

  return (
    <div className="cal">
      <div className="cal-head">
        <h2 key={text(selected, { month: 'long', year: 'numeric' })} aria-live="polite">
          {text(selected, { month: 'long' })} <span>{selected.getFullYear()}</span>
        </h2>
        <button type="button" className="cal-today" onClick={() => (passes && setFilter('all'), select(TODAY))}>
          Today
        </button>
        <button type="button" className="ov-arrow" aria-label={passes ? 'Previous event' : week ? 'Previous week' : 'Previous month'} onClick={() => step(-1)}>
          <Icon d={ICONS.left} />
        </button>
        <button type="button" className="ov-arrow" aria-label={passes ? 'Next event' : week ? 'Next week' : 'Next month'} onClick={() => step(1)}>
          <Icon d={ICONS.right} />
        </button>
        <div className="ov-seg" data-at={passes ? 0 : week ? 2 : 1}>
          <button
            type="button"
            aria-pressed={passes}
            onClick={() => {
              setPasses(true)
              selectNearest(filter)
            }}
          >
            Passes
          </button>
          <button type="button" aria-pressed={!passes && !week} onClick={() => (setPasses(false), setWeek(false))}>
            Month
          </button>
          <button type="button" aria-pressed={!passes && week} onClick={() => (setPasses(false), setWeek(true))}>
            Week
          </button>
        </div>
      </div>

      <div className="cal-filters" role="group" aria-label="Show events">
        {FILTERS.map(([id, label]) => (
          <button key={id} type="button" data-kind={id} aria-pressed={filter === id} onClick={() => (setFilter(id), passes && selectNearest(id))}>
            <i aria-hidden="true" />
            {label}
          </button>
        ))}
        <label className="cal-holder">
          Ticket of
          <select value={holder} onChange={(e) => setHolder(Number(e.target.value))}>
            {students.map((name, i) => (
              <option key={name} value={i}>
                No. {ticketNo(i)} · {name}
              </option>
            ))}
          </select>
        </label>
      </div>

      <div className="cal-body" data-passes={passes || undefined}>
        <div className="cal-main">
          {passes ? (
            <Passes
              selected={key(selected)}
              onSelect={(k) => select(parse(k))}
              items={list.map((k) => {
                const d = parse(k)
                return { k, ...events[k], ...stub(events[k], d, holder), time: `Tap in ${events[k].tapIn} · Tap out ${events[k].tapOut}`, day: d.getDate(), when: countdown(d) }
              })}
            />
          ) : (
            <>
          <div className="cal-week" aria-hidden="true">
            {WEEKDAYS.map((d, i) => (
              <span key={d} data-on={i === selected.getDay() || undefined}>
                {d}
              </span>
            ))}
          </div>
          <div
            ref={stage}
            className="cal-stage"
            data-week={week || undefined}
            data-drag={drag ? '' : undefined}
            onPointerDown={onPointerDown}
            onPointerMove={onPointerMove}
            onPointerUp={onPointerUp}
            onPointerCancel={onPointerUp}
            onPointerLeave={settle}
            onClickCapture={(e) => {
              // the click that ends a swipe or drag is not a day selection
              if (skipClick.current && e.detail) e.stopPropagation() // keyboard clicks have no detail
              skipClick.current = false
            }}
          >
            <div ref={slide} className="cal-slide">
            <span ref={glide} className="cal-glide" aria-hidden="true" style={{ '--rows': cells.length / 7 } as CSSProperties} />
            <div ref={grid} className="cal-grid" key={view} onKeyDown={onKeyDown}>
              {cells.map((date, i) => {
                const e = events[key(date)]
                const on = i === at
                const classes = ['cal-day']
                if (!week && !sameMonth(date, selected)) classes.push('other')
                if (key(date) === key(TODAY)) classes.push('today')
                if (filter !== 'all' && e?.kind !== filter) classes.push('dim')
                return (
                  <button
                    key={key(date)}
                    type="button"
                    className={classes.join(' ')}
                    data-date={key(date)}
                    data-move={movable(key(date)) || undefined}
                    title={movable(key(date)) ? 'Drag, or press Shift + arrows, to move this event' : undefined}
                    style={{ '--i': i } as CSSProperties}
                    data-kind={e?.kind}
                    aria-pressed={on}
                    aria-label={`${text(date, { weekday: 'long', month: 'long', day: 'numeric' })}${e ? `, ${e.name}, ${e.time}` : ''}`}
                    tabIndex={on ? 0 : -1}
                    onClick={() => select(date)}
                  >
                    <span className="cal-num">{date.getDate()}</span>
                    {e && (
                      <span className={drag === key(date) ? 'cal-tag lifted' : 'cal-tag'}>
                        <Stub {...stub(e, date, holder)} />
                        <b>{e.name}</b>
                        {week && <small>{e.time}</small>}
                      </span>
                    )}
                  </button>
                )
              })}
            </div>
            </div>
            <span ref={ghost} className="cal-ghost" data-kind={drag ? events[drag]?.kind : undefined} hidden={!drag} aria-hidden="true">
              {drag && events[drag] && (
                <span>
                  <Icon d={ICONS[events[drag].icon]} />
                  {events[drag].name}
                </span>
              )}
            </span>
          </div>
            </>
          )}
        </div>

        <aside hidden={passes} className="cal-spot" data-kind={event?.kind} aria-live="polite">
          <div className="cal-story" key={`${key(selected)}${event?.name ?? ''}`}>
            <p className="cal-date">
              <strong>{selected.getDate()}</strong>
              <span>
                {text(selected, { weekday: 'long' })}
                <br />
                {text(selected, { month: 'long' })}
              </span>
            </p>
            <span className="cal-when">{countdown(selected)}</span>
            {event ? (
              <>
                <button
                  type="button"
                  className="cal-stub"
                  aria-label={`Show the full ticket for ${event.name}`}
                  onClick={() => {
                    setPasses(true)
                    setFilter('all')
                  }}
                >
                  <Stub {...stub(event, selected, holder)} />
                  <span>View full ticket</span>
                </button>
                <h3>{event.name}</h3>
                <p className="cal-meta">
                  <Icon d={ICONS.tapIn} />
                  {event.tapIn}
                </p>
                <p className="cal-meta">
                  <Icon d={ICONS.tapOut} />
                  {event.tapOut}
                </p>
                <p className="cal-meta">
                  <Icon d={ICONS.pin} />
                  {event.place}
                </p>
                <button type="button" className="cal-add" onClick={() => onOpen({ id: event.id })}>
                  Edit or delete
                </button>
              </>
            ) : (
              <>
                <h3>No events</h3>
                <p className="cal-meta">This day is free.</p>
                <button type="button" className="cal-add" onClick={() => onOpen({ date: key(selected) })}>
                  <Icon d={ICONS.plus} />
                  Plan an event
                </button>
              </>
            )}
          </div>
          {upcoming.length > 0 && (
            <div className="cal-next">
              <h4>Next up</h4>
              {upcoming.map((k) => {
                const d = parse(k).getDate()
                return (
                  <button key={k} type="button" onClick={() => select(parse(k))}>
                    <b>{d}</b>
                    <span>{events[k].name}</span>
                    <Icon d={ICONS.right} />
                  </button>
                )
              })}
            </div>
          )}
        </aside>
      </div>

      <div className="cal-toast" role="status">
        {moved && (
          <p key={moved.message}>
            {moved.message}
            {moved.undo && (
              <button
                type="button"
                onClick={() => {
                  onChange(moved.undo!)
                  // follow the event back to its old day
                  const back = moved.undo!.find((e) => items.find((i) => i.id === e.id)?.date !== e.date)
                  if (back) select(parse(back.date))
                  setMoved(null)
                }}
              >
                Undo
              </button>
            )}
          </p>
        )}
      </div>
    </div>
  )
}
