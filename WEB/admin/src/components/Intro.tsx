'use client'

import { useEffect } from 'react'
import Logo from './Logo'

const VALUES = ['Faith', 'Excellence', 'Service']

// How long the splash holds before it hands over to the login.
const HOLD_MS = 5000

type Props = { leaving: boolean; onLeave: () => void; onDone: () => void }

export default function Intro({ leaving, onLeave, onDone }: Props) {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onLeave()
    addEventListener('keydown', onKey)
    // while leaving, the timer only covers an exit animation that never finishes
    const timer = leaving ? setTimeout(onDone, 2500) : setTimeout(onLeave, HOLD_MS)
    return () => {
      removeEventListener('keydown', onKey)
      clearTimeout(timer)
    }
  }, [leaving, onLeave, onDone])

  return (
    <div
      className={leaving ? 'intro leaving' : 'intro'}
      onAnimationEnd={(e) => e.target === e.currentTarget && e.animationName === 'fade-out' && onDone()}
    >
      <div className="intro-bg" aria-hidden="true">
        <span className="intro-mark">
          <Logo />
        </span>
        <span className="ring" />
        <span className="ring" />
        <span className="ring" />
      </div>
      <div className="intro-center">
        <div className="intro-logo">
          <Logo paint />
          {/* a single glint over the finished mark */}
          <span className="sheen" aria-hidden="true">
            <Logo />
          </span>
        </div>
        <h1 aria-label="MRN PASS">
          {[...'MRN PASS'].map((c, i) => (
            <span key={i} aria-hidden="true" style={{ animationDelay: `${2.4 + i * 0.05}s` }}>
              {c}
            </span>
          ))}
        </h1>
        <ul className="values">
          {VALUES.map((v, i) => (
            <li key={v} style={{ '--delay': `${3.0 + i * 0.3}s` } as React.CSSProperties}>
              {v}
            </li>
          ))}
        </ul>
      </div>
      <span className="progress" aria-hidden="true" />
      <button type="button" className="skip" onClick={onLeave}>
        Skip
      </button>
    </div>
  )
}
