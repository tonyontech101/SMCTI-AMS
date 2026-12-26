'use client'

import { useEffect, useState, type ChangeEvent, type CSSProperties, type ReactNode } from 'react'
import { blank, checks, parseDate, problem, span, type EventItem } from '../events'
import { Icon, ICONS } from './icons'

const WHO = ['All students', 'All HED', 'All 3rd and 4th year HED', 'All 1st and 2nd year HED', 'All basic education']
const COUNTS = [
  ['audience', 'Audience'],
  ['participant', 'Participant'],
  ['required', 'Required'],
] as const

const text = (k: string, options: Intl.DateTimeFormatOptions) => parseDate(k).toLocaleDateString('en-GB', options)
const at = (i: number) => ({ '--i': i }) as CSSProperties

// crops any picture to the 1200 x 400 the stubs use, small enough to keep in the browser
async function toArtwork(file: File) {
  const image = await createImageBitmap(file)
  const canvas = document.createElement('canvas')
  canvas.width = 1200
  canvas.height = 400
  const scale = Math.max(1200 / image.width, 400 / image.height)
  const [w, h] = [image.width * scale, image.height * scale]
  const g = canvas.getContext('2d')!
  g.fillStyle = '#fff' // transparent PNGs would turn black as JPEG
  g.fillRect(0, 0, 1200, 400)
  g.drawImage(image, (1200 - w) / 2, (400 - h) / 2, w, h)
  return canvas.toDataURL('image/jpeg', 0.82)
}

const Field = ({ label, icon, children, wide }: { label: string; icon: string; children: ReactNode; wide?: boolean }) => (
  <label className={wide ? 'ev-field ev-wide' : 'ev-field'}>
    {label}
    <span className="ev-box">
      <Icon d={icon} />
      {children}
    </span>
  </label>
)

type Props = {
  items: EventItem[]
  onChange: (next: EventItem[]) => boolean // false when it could not be saved
  notify: (message: string) => void
  start: { id?: string; date?: string } // what to open with
}

export default function Events({ items, onChange, notify, start }: Props) {
  const [form, setForm] = useState(() => items.find((e) => e.id === start.id) ?? blank(start.date))
  const [removed, setRemoved] = useState<EventItem | null>(null)
  const saved = items.find((e) => e.id === form.id)
  const list = [...items].sort((a, b) => a.date.localeCompare(b.date))
  const done = checks(form).filter(([, ok]) => ok).length

  useEffect(() => {
    if (!removed) return
    const timer = setTimeout(() => setRemoved(null), 8000)
    return () => clearTimeout(timer)
  }, [removed])

  const set = <K extends keyof EventItem>(key: K, value: EventItem[K]) => setForm((f) => ({ ...f, [key]: value }))
  const field = (key: 'name' | 'venue' | 'organizer' | 'inFrom' | 'inTo' | 'outFrom' | 'outTo') => ({
    value: form[key],
    onChange: (e: ChangeEvent<HTMLInputElement>) => set(key, e.target.value),
  })

  const keep = (draft: boolean) => {
    const reason = draft ? (form.name.trim() ? '' : 'Give the event a name.') : problem(form, items)
    if (reason) return notify(reason)
    const event = { ...form, draft, id: form.id || `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}` }
    if (!onChange(saved ? items.map((e) => (e.id === event.id ? event : e)) : [...items, event])) return // keep the form
    setRemoved(null) // an old Undo could put two events on one date
    notify(draft ? (saved && !saved.draft ? 'Moved to drafts and removed from the calendar.' : 'Draft saved.') : saved && !saved.draft ? 'Changes saved.' : `${event.name} is now on the calendar.`)
    setForm(blank())
  }

  const remove = (event: EventItem) => {
    onChange(items.filter((e) => e.id !== event.id))
    setRemoved(event)
    if (form.id === event.id) setForm(blank())
  }

  const upload = async (e: ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    e.target.value = '' // so the same file can be picked again
    if (!file) return
    if (!['image/png', 'image/jpeg'].includes(file.type)) return notify('Use a PNG or JPG picture.')
    try {
      set('artwork', await toArtwork(file))
    } catch {
      notify('That picture could not be read. Try another one.')
    }
  }

  const tap = (label: string, from: 'inFrom' | 'outFrom', to: 'inTo' | 'outTo', icon: string) => (
    <div className="ev-field" role="group" aria-label={label}>
      {label}
      <span className="ev-box">
        <Icon d={icon} />
        <input type="time" aria-label={`${label} opens`} {...field(from)} />
        to
        <input type="time" aria-label={`${label} closes`} {...field(to)} />
      </span>
    </div>
  )

  const stub = (label: string, icon: string, from: string, to: string) => (
    <div className="ev-stub">
      <span className="ev-thumb">{form.artwork && <img src={form.artwork} alt="" />}</span>
      <p>
        <em>
          <Icon d={icon} />
          {label}
        </em>
        <strong>{form.name || 'Event name'}</strong>
        <span>
          {form.date ? text(form.date, { day: 'numeric', month: 'short' }) : 'Date'}, {form.venue || 'Venue'}
        </span>
        <b>{from && to ? span(from, to) : 'Tap time'}</b>
      </p>
    </div>
  )

  return (
    <>
      <header className="ov-top ev-top ov-in" style={at(0)}>
        <div className="ov-date">
          <h1>{saved ? 'Edit event' : 'New event'}</h1>
          <p>Students see it in the app as soon as you publish</p>
        </div>
        {saved && (
          <>
            <button type="button" className="ev-ghost" onClick={() => setForm(blank())}>
              Cancel
            </button>
            <button type="button" className="ev-ghost ev-danger" onClick={() => remove(saved)}>
              Delete event
            </button>
          </>
        )}
        <button type="button" className="ev-ghost" onClick={() => keep(true)}>
          Save draft
        </button>
        <button type="button" className="ev-publish" onClick={() => keep(false)}>
          {saved && !saved.draft ? 'Save changes' : 'Publish event'}
        </button>
      </header>

      <div className="ev-grid">
        <section className="ov-card ev-card ov-in" style={at(1)}>
          <h2>Event details</h2>
          <div className="ev-fields">
            <Field label="Event name" icon={ICONS.work} wide>
              <input type="text" placeholder="Career Fair 2026" maxLength={60} {...field('name')} />
            </Field>
            <Field label="Date" icon={ICONS.events}>
              <span className={form.date ? '' : 'ev-empty'}>
                {form.date ? text(form.date, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }) : 'Choose a date'}
              </span>
              <input className="ev-date" type="date" value={form.date} onChange={(e) => set('date', e.target.value)} onClick={(e) => e.currentTarget.showPicker?.()} />
            </Field>
            <Field label="Venue" icon={ICONS.pin}>
              <input type="text" placeholder="Covered Court, Gate 3" maxLength={60} {...field('venue')} />
            </Field>
            {tap('Tap in', 'inFrom', 'inTo', ICONS.tapIn)}
            {tap('Tap out', 'outFrom', 'outTo', ICONS.tapOut)}
            <Field label="Organizer" icon={ICONS.people}>
              <input type="text" placeholder="OSAS and Placement Office" maxLength={60} {...field('organizer')} />
            </Field>
            <Field label="Who must attend" icon={ICONS.cap}>
              <select value={form.who} onChange={(e) => set('who', e.target.value)}>
                <option value="">Choose a group</option>
                {WHO.map((w) => (
                  <option key={w}>{w}</option>
                ))}
              </select>
            </Field>
            <label className="ev-field ev-wide">
              Description (optional)
              <textarea placeholder="What should students know or bring?" maxLength={500} value={form.description} onChange={(e) => set('description', e.target.value)} />
            </label>
          </div>

          <fieldset className="ev-counts">
            <legend>Counts on the activity card as</legend>
            {COUNTS.map(([key, label]) => (
              <label key={key}>
                <input type="checkbox" checked={form[key]} onChange={(e) => set(key, e.target.checked)} />
                {label}
              </label>
            ))}
          </fieldset>

          <label className="ev-notify">
            <span>
              <Icon d={ICONS.ringing} />
            </span>
            <p>
              <strong>Notify students</strong>
              <small>Now, and again 1 hour before</small>
            </p>
            <input type="checkbox" role="switch" checked={form.notify} onChange={(e) => set('notify', e.target.checked)} />
          </label>
        </section>

        <div className="ev-aside">
          <section className="ov-card ev-card ov-in" style={at(2)}>
            <div className="ev-head">
              <h2>Stub artwork</h2>
              <small>PNG or JPG, 1200 × 400</small>
            </div>
            <label className="ev-art">
              {form.artwork && <img src={form.artwork} alt="Stub artwork" />}
              <span>
                <Icon d={ICONS.image} />
                {form.artwork ? 'Change image' : 'Add image'}
              </span>
              <input type="file" accept="image/png,image/jpeg" onChange={upload} />
            </label>
          </section>

          <section className="ov-card ev-card ov-in" style={at(3)}>
            <h2>What students get</h2>
            {stub('Tap-in stub', ICONS.tapIn, form.inFrom, form.inTo)}
            {stub('Tap-out stub', ICONS.tapOut, form.outFrom, form.outTo)}
            <p className="ev-note">
              <i aria-hidden="true">i</i>
              Both taps are needed to sign the activity card
            </p>
          </section>

          <section className="ov-card ev-card ov-in" style={at(4)}>
            <div className="ev-head">
              <h2>Ready to publish</h2>
              <span className="ev-score" data-full={done === 4 || undefined} aria-live="polite">
                <Icon d={ICONS.check} />
                {done} of 4
              </span>
            </div>
            <ul className="ev-checks">
              {checks(form).map(([label, ok]) => (
                <li key={label} data-ok={ok || undefined}>
                  <Icon d={ICONS.check} />
                  {label}
                  <span className="ev-sr">{ok ? ' done' : ' missing'}</span>
                </li>
              ))}
            </ul>
          </section>
        </div>
      </div>

      <section className="ov-card ev-card ev-list ov-in" style={at(5)}>
        <h2>All events</h2>
        {list.length === 0 && <p className="ev-none">No events yet. Publish one above and it appears on the Overview calendar.</p>}
        <ul>
          {list.map((e) => (
            <li key={e.id}>
              <p>
                <strong>
                  {e.name}
                  {e.draft && <em>Draft</em>}
                </strong>
                <span>
                  {e.date ? text(e.date, { weekday: 'short', day: 'numeric', month: 'long', year: 'numeric' }) : 'No date yet'}
                  {e.venue && ` · ${e.venue}`}
                </span>
              </p>
              <button
                type="button"
                className="ev-ghost"
                aria-label={`Edit ${e.name}`}
                onClick={(event) => {
                  setForm(e)
                  event.currentTarget.closest('.ov-main')?.querySelector('.ev-top')?.scrollIntoView({ behavior: 'smooth' })
                }}
              >
                Edit
              </button>
              <button type="button" className="ev-ghost ev-danger" aria-label={`Delete ${e.name}`} onClick={() => remove(e)}>
                Delete
              </button>
            </li>
          ))}
        </ul>
      </section>

      <div role="status" className="ev-toast">
        {removed && (
          <p>
            {removed.name} deleted.
            <button
              type="button"
              onClick={() => {
                onChange([...items, removed])
                setRemoved(null)
              }}
            >
              Undo
            </button>
          </p>
        )}
      </div>
    </>
  )
}
