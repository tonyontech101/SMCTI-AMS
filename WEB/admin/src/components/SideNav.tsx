'use client'

import { useLayoutEffect, useRef, type CSSProperties } from 'react'
import { spring } from '../spring'
import { NavIcon, NAV_ICONS } from './NavIcons'

export type Page = keyof typeof NAV_ICONS

// the sidebar, in its groups
const NAV_GROUPS = [
  ['Manage', [['overview', 'Overview'], ['events', 'Events'], ['announce', 'Announcements']]],
  ['Students', [['student', 'Student lookup'], ['cards', 'Activity cards']]],
] as const
const NAV = NAV_GROUPS.flatMap(([, items], group) => items.map(([name, label]) => ({ name, label, group })))

// where a row sits in the nav: rows step 52px and each group heading is 32px (overview.css)
const rowY = (i: number) => i * 52 + (NAV[i].group + 1) * 32

export default function SideNav({ page, go }: { page: Page; go: (name: Page) => void }) {
  const current = NAV.findIndex((item) => item.name === page)
  // two sliding shapes: the tab under the open page, and the highlight under the pointer
  const tab = useRef<HTMLSpanElement>(null)
  const pill = useRef<HTMLSpanElement>(null)
  const move = useRef<Record<'tab' | 'pill', ReturnType<typeof spring>> | null>(null)

  useLayoutEffect(() => {
    // critically damped: quick, no overshoot, and a new target keeps the current speed
    const on = (el: HTMLElement) => spring((y) => (el.style.translate = `0 ${y}px`), 1, 0.3)
    const springs = { tab: on(tab.current!), pill: on(pill.current!) }
    springs.tab.set(rowY(current))
    move.current = springs
    return () => {
      springs.tab.stop()
      springs.pill.stop()
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps -- built once; the effect below follows the page
  }, [])
  useLayoutEffect(() => move.current?.tab.to(rowY(current)), [current])

  // the highlight appears under the first row touched, then glides from row to row
  const enter = (i: number) => {
    const el = pill.current!
    move.current?.pill[el.dataset.on === undefined ? 'set' : 'to'](rowY(i))
    el.dataset.on = ''
  }
  return (
    <nav aria-label="Console" onPointerLeave={() => delete pill.current!.dataset.on}>
      {/* the tab comes second so it covers the highlight on the open row */}
      <span ref={pill} className="ov-glide" aria-hidden="true" />
      <span ref={tab} className="ov-marker" aria-hidden="true" />
      {NAV_GROUPS.map(([title], group) => (
        <div key={title} className="ov-set" role="group" aria-label={title}>
          <p className="ov-group" aria-hidden="true">
            <span>{title}</span>
          </p>
          {NAV.map((item, i) =>
            item.group !== group ? null : (
              <button
                key={item.name}
                type="button"
                className="ov-nav ov-slide"
                style={{ '--i': i + 1 } as CSSProperties}
                aria-current={page === item.name ? 'page' : undefined}
                onClick={() => go(item.name)}
                onPointerEnter={() => enter(i)}
              >
                <span className="ov-nav-icon">
                  <NavIcon name={item.name} />
                </span>
                <span className="ov-label">{item.label}</span>
              </button>
            ),
          )}
        </div>
      ))}
    </nav>
  )
}
