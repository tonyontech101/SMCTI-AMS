'use client'

import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties, type KeyboardEvent, type PointerEvent } from 'react'
import { project, spring } from '../spring'
import Stub, { type StubData } from './Stub'

// Event stubs hanging from a rail on lanyards: drag to swing through them.

export type Pass = StubData & { k: string; kind: string; time: string; place: string; day: number; when: string }

const still = () => matchMedia('(prefers-reduced-motion: reduce)').matches

export default function Passes({ items, selected, onSelect }: { items: Pass[]; selected: string; onSelect: (k: string) => void }) {
  const at = Math.max(0, items.findIndex((p) => p.k === selected))
  const track = useRef<HTMLDivElement>(null)
  const press = useRef<{ x: number; scale: number; base: number; dragging: boolean; trail: [number, number][] } | null>(null)
  const skipClick = useRef(false)
  const refocus = useRef(false)
  const stage = useRef<HTMLDivElement>(null)
  const [width, setWidth] = useState(340) // of one stub, to fit the stage both ways
  const STEP = width + 12

  useLayoutEffect(() => {
    const el = stage.current!
    const fit = new ResizeObserver(() => {
      const w = el.clientWidth
      setWidth(Math.round(Math.max(150, Math.min(430, w * (w < 420 ? 0.86 : 0.72), (el.clientHeight - 128) * 2.5))))
    })
    fit.observe(el)
    return () => fit.disconnect()
  }, [])

  const [motion] = useState(() => ({
    slide: spring((n) => {
      if (track.current) track.current.style.translate = `${n}px 0`
    }, 0.85, 0.45),
    // loose on purpose, so the passes keep swinging after you let go
    swing: spring((n) => {
      track.current?.querySelectorAll<HTMLElement>('.pass').forEach((el, i) => (el.style.rotate = `${n * 0.45 * (1 + (i % 3) * 0.2)}deg`))
    }, 0.2, 0.9),
  }))
  useEffect(() => () => Object.values(motion).forEach((m) => m.stop()), [motion])

  const shown = useRef<number | null>(null)
  useLayoutEffect(() => {
    if (shown.current === null) motion.slide.set(-at * STEP)
    else {
      motion.slide.to(-at * STEP)
      // a jump pushes the passes; a drag has already given them their swing
      if (shown.current !== at && !skipClick.current) motion.swing.to(0, shown.current < at ? -60 : 60)
    }
    shown.current = at
    if (refocus.current) track.current?.querySelector<HTMLElement>('[aria-pressed="true"]')?.focus({ preventScroll: true })
    refocus.current = false
  }, [at, items.length, STEP, motion])

  const go = (i: number) => items[i] && onSelect(items[i].k)

  const onKeyDown = (e: KeyboardEvent) => {
    const by = { ArrowLeft: -1, ArrowRight: 1 }[e.key]
    if (!by) return
    e.preventDefault()
    if (!items[at + by]) return
    refocus.current = true
    go(at + by)
  }
  const onPointerDown = (e: PointerEvent<HTMLDivElement>) => {
    if (e.button !== 0) return
    motion.slide.stop() // catch it wherever it is
    skipClick.current = false
    press.current = {
      x: e.clientX,
      // screen pixels per CSS pixel: the page is CSS-zoomed
      scale: e.currentTarget.getBoundingClientRect().width / e.currentTarget.offsetWidth,
      base: motion.slide.value,
      dragging: false,
      trail: [[e.timeStamp, e.clientX]],
    }
  }
  const velocityOf = (p: NonNullable<typeof press.current>, e: PointerEvent) => {
    const [t0, x0] = p.trail[0]
    return e.timeStamp > t0 ? (((e.clientX - x0) / p.scale) * 1000) / (e.timeStamp - t0) : 0
  }
  const onPointerMove = (e: PointerEvent<HTMLDivElement>) => {
    const p = press.current
    if (!p) return
    if (!p.dragging) {
      if (!e.buttons) return void (press.current = null)
      if (Math.abs(e.clientX - p.x) / p.scale < 8) return
      p.dragging = true
      e.currentTarget.setPointerCapture(e.pointerId)
    }
    p.trail = [...p.trail.slice(-4), [e.timeStamp, e.clientX]]
    let x = p.base + (e.clientX - p.x) / p.scale
    const min = -(items.length - 1) * STEP
    if (x > 0) x *= 0.35 // resist past either end
    if (x < min) x = min + (x - min) * 0.35
    motion.slide.set(x)
    if (!still()) motion.swing.to(Math.max(-13, Math.min(13, velocityOf(p, e) / 90)))
  }
  const onPointerUp = (e: PointerEvent<HTMLDivElement>) => {
    const p = press.current
    press.current = null
    if (!p) return
    if (!p.dragging) return motion.slide.to(-at * STEP)
    skipClick.current = true
    const velocity = velocityOf(p, e)
    const landing = motion.slide.value + project(velocity, 0.99)
    const next = Math.max(0, Math.min(items.length - 1, Math.round(-landing / STEP)))
    motion.swing.to(0)
    motion.slide.to(-next * STEP, velocity)
    go(next)
  }
  // brushing past a pass nudges it
  const nudge = (el: HTMLElement) => {
    const sway = el.firstElementChild!
    if (still() || sway.getAnimations().length) return
    sway.animate({ rotate: ['0deg', '2deg', '-1.5deg', '0.7deg', '0deg'] }, { duration: 1100, easing: 'ease-in-out' })
  }

  return (
    <div
      ref={stage}
      className="pass-stage"
      onKeyDown={onKeyDown}
      onPointerDown={onPointerDown}
      onPointerMove={onPointerMove}
      onPointerUp={onPointerUp}
      onPointerCancel={onPointerUp}
      onClickCapture={(e) => {
        if (skipClick.current && e.detail) e.stopPropagation() // the click that ends a drag
        skipClick.current = false
      }}
    >
      <span className="pass-rail" aria-hidden="true" />
      {items.length === 0 && <p className="pass-none">No events here yet. Publish one in Events.</p>}
      <div className="pass-window">
        <div ref={track} className="pass-track">
          {items.map((p, i) => (
            <button
              key={p.k}
              type="button"
              className="pass"
              data-kind={p.kind}
              style={{ left: i * STEP, width, marginLeft: -width / 2, '--i': i } as CSSProperties}
              aria-pressed={i === at}
              aria-label={`Ticket No. ${p.no}: ${p.name}, ${p.session}, ${p.date}, ${p.time}, ${p.place}`}
              tabIndex={i === at ? 0 : -1}
              onClick={() => go(i)}
              onPointerEnter={(e) => e.pointerType === 'mouse' && !press.current && nudge(e.currentTarget)}
            >
              <span className="pass-sway">
                <span className="pass-drop">
                  <span className="pass-strap" />
                  <Stub name={p.name} session={p.session} date={p.date} no={p.no} />
                  <span className="pass-info">
                    <em>{p.when}</em>
                    {p.time} · {p.place}
                  </span>
                </span>
              </span>
            </button>
          ))}
        </div>
      </div>
      <div className="pass-jump" role="group" aria-label="Jump to an event">
        {items.map((p, i) => (
          <button key={p.k} type="button" data-kind={p.kind} aria-pressed={i === at} aria-label={`${p.date}, ${p.name}`} onClick={() => go(i)}>
            {p.day}
          </button>
        ))}
      </div>
    </div>
  )
}
