'use client'

import { useEffect, useRef, useState, type CSSProperties, type FormEvent, type KeyboardEvent, type ReactNode } from 'react'
import DotField from './DotField'
import Lanyard from './Lanyard'
import Logo from './Logo'
import { DEMO } from '../demoAccount'
import { adminSignIn, connected } from '../supabase'

const Icon = ({ children }: { children: ReactNode }) => (
  <svg className="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    {children}
  </svg>
)

// position in the entrance stagger that follows the intro
const at = (i: number) => ({ '--i': i }) as CSSProperties

type Errors = { email?: string; password?: string }

export default function Login({ active, entrance, onHome, onSignIn }: { active: boolean; entrance: boolean; onHome: () => void; onSignIn: () => void }) {
  const [stroke, setStroke] = useState(0)
  const [show, setShow] = useState(false)
  const [caps, setCaps] = useState(false)
  const [errors, setErrors] = useState<Errors>({})
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState(false)
  const email = useRef<HTMLInputElement>(null)
  const password = useRef<HTMLInputElement>(null)

  useEffect(() => {
    if (active) email.current?.focus()
  }, [active])

  async function signIn(e: FormEvent) {
    e.preventDefault()
    const next: Errors = {}
    if (email.current!.validity.valueMissing) next.email = 'Enter your school email.'
    else if (email.current!.validity.typeMismatch) next.email = 'That email is incomplete. Check for the @ and the ending.'
    if (!password.current!.value) next.password = 'Enter your password.'
    setErrors(next)
    setMessage('')
    if (next.email) return email.current!.focus()
    if (next.password) return password.current!.focus()
    // A Supabase admin account signs in for real and may send announcements. The temporary
    // account only opens the console, and only in development.
    const mail = email.current!.value.trim().toLowerCase()
    const secret = password.current!.value
    setBusy(true)
    const refused = await adminSignIn(mail, secret)
    setBusy(false)
    if (!refused) return onSignIn()
    if (process.env.NODE_ENV === 'development' && mail === DEMO.email && secret === DEMO.password) return onSignIn()
    setMessage(
      connected ? refused
      : process.env.NODE_ENV === 'development' ? 'That email and password do not match the temporary account.'
      : 'Sign-in is not connected yet. Nothing was sent.',
    )
  }

  const clear = (field: keyof Errors) => () => setErrors((x) => ({ ...x, [field]: undefined }))
  const capsCheck = (e: KeyboardEvent) => setCaps(e.getModifierState('CapsLock'))

  return (
    <main className={entrance ? 'login entrance' : 'login'}>
      <aside className="hero">
        <div className="hero-mark">
          <Logo />
        </div>
        <div className="brand">
          <span className="brand-badge">
            <Logo />
          </span>
          MRN PASS
        </div>
        <div className="hero-copy">
          <h2>Gates, stubs and activity cards in one place</h2>
          <p>The organizer console for OSAS and department offices.</p>
        </div>
        <div className="hero-stage">
          <img className="hero-people" src="/students-cutout.webp" alt="" />
        </div>
        <div className="school">
          <svg className="wave" viewBox="0 0 390 40" preserveAspectRatio="none" aria-hidden="true">
            <path d="M-4 30C100 4 220 44 394 8" />
          </svg>
          <img src="/seal.webp" alt="" />
          <p>
            <strong>St. Mary&apos;s College of Tagum</strong>
            <span>Faith · Excellence · Service</span>
          </p>
        </div>
      </aside>

      <section className="panel">
        <DotField />
        <button type="button" className="link back rise" style={at(0)} onClick={onHome} aria-label="Back to home" title="Back to home">
          <Icon>
            <path d="M19 12H5M12 19l-7-7 7-7" />
          </Icon>
        </button>

        <form className="card rise" style={at(1)} onSubmit={signIn} noValidate>
          <Lanyard />
          <div className="idcard">
            <span className="slot" aria-hidden="true" />
            <header className="id-head">
              <img src="/seal.webp" alt="" />
              <p>St. Mary&apos;s College of Tagum</p>
              <Logo />
              <svg className="id-wave" viewBox="0 0 400 40" preserveAspectRatio="none" aria-hidden="true">
                <path d="M0 24C90 46 170 6 260 16S370 36 400 20V40H0Z" />
                <path d="M0 24C90 46 170 6 260 16S370 36 400 20" />
              </svg>
            </header>

            <h1>Sign in to the console</h1>
            <p className="sub">Use your school office account.</p>
            <div className="divider" aria-hidden="true">
              <Logo />
            </div>

            <div className="group rise" style={at(2)}>
              <label htmlFor="email">School email</label>
              <div className="control">
                <Icon>
                  <rect x="3" y="5" width="18" height="14" rx="3" />
                  <path d="m4 7 8 6 8-6" />
                </Icon>
                <input ref={email} id="email" className="field" type="email" autoComplete="username" placeholder="osas@smctagum.example" required aria-invalid={!!errors.email} aria-describedby={errors.email ? 'email-error' : undefined} onChange={clear('email')} />
              </div>
              {errors.email && <p className="error" id="email-error">{errors.email}</p>}
            </div>

            <div className="group rise" style={at(3)}>
              <label htmlFor="password">Password</label>
              <div className="control secret">
                <Icon>
                  <rect x="5" y="11" width="14" height="9" rx="2.5" />
                  <path d="M8 11V8a4 4 0 0 1 8 0v3" />
                </Icon>
                <input ref={password} id="password" className="field" type={show ? 'text' : 'password'} autoComplete="current-password" placeholder="Enter your password" required aria-invalid={!!errors.password} aria-describedby={errors.password ? 'password-error' : undefined} onChange={clear('password')} onKeyDown={capsCheck} onKeyUp={capsCheck} onBlur={() => setCaps(false)} />
                <button type="button" className="eye" aria-label="Show password" aria-pressed={show} onClick={() => setShow(!show)}>
                  <Icon>
                    <path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7Z" />
                    <circle cx="12" cy="12" r="3" />
                    {show && <path d="M4 4l16 16" />}
                  </Icon>
                </button>
              </div>
              {errors.password && <p className="error" id="password-error">{errors.password}</p>}
              {caps && <p className="caps">Caps Lock is on.</p>}
            </div>

            <div className="row rise" style={at(4)}>
              <label className="keep">
                <input type="checkbox" defaultChecked /> Keep me signed in
              </label>
              <button type="button" className="link" onClick={() => setMessage('Ask the school ICT office to reset your password.')}>
                Forgot password?
              </button>
            </div>

            <button
              className="primary rise"
              disabled={busy}
              aria-busy={busy}
              style={at(5)}
              onPointerMove={(e) => {
                // Fractions, not pixels: the card is CSS-zoomed.
                const r = e.currentTarget.getBoundingClientRect()
                e.currentTarget.style.setProperty('--x', `${((e.clientX - r.left) / r.width) * 100}%`)
              }}
              onPointerEnter={(e) => e.pointerType === 'mouse' && setStroke((n) => n + 1)}
              onFocus={(e) => e.currentTarget.matches(':focus-visible') && setStroke((n) => n + 1)}
            >
              <span className="brush" aria-hidden="true">
                {/* the intro's brush painting, replayed on each hover */}
                <Logo key={stroke} paint={stroke > 0} ms={1200} delay={0} />
              </span>
              <span className="label">
                {busy ? 'Signing in…' : 'Sign in'}
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M4 12h15M13 6l6 6-6 6" />
                </svg>
              </span>
            </button>
            <div role="status">{message && <p className="notice">{message}</p>}</div>

            <footer className="id-foot">
              <svg className="id-wave" viewBox="0 0 400 40" preserveAspectRatio="none" aria-hidden="true">
                <path d="M0 24C90 46 170 6 260 16S370 36 400 20V40H0Z" />
                <path d="M0 24C90 46 170 6 260 16S370 36 400 20" />
              </svg>
              <p>Faith · Excellence · Service</p>
            </footer>
          </div>
        </form>

        <p className="help rise" style={at(6)}>Students sign in with the MRN app on their phone, not here.</p>
      </section>
    </main>
  )
}
