'use client'

import { useCallback, useEffect, useState, type CSSProperties } from 'react'
import { emptyDraft, PLATFORMS, problem, toRow, TYPES, type Draft, type Sent } from '../announcements'
import { PROGRAMS } from '../students'
import { dateKey, type EventItem } from '../events'
import { adminCall, explain, notReady } from '../supabase'
import { Icon, ICONS } from './icons'
import Logo from './Logo'

const TYPE_ICON = { change: ICONS.announce, reminder: ICONS.alarm, tapout: ICONS.tapOut } as const
const PLATFORM_ICON = { android: ICONS.android, ios: ICONS.apple } as const
const at = (i: number) => ({ '--i': i }) as CSSProperties
const when = (iso: string) => new Date(iso).toLocaleString('en-US', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit' })

const AUDIENCES = ['All students', ...PROGRAMS.map(([code]) => code), 'Missing a tap-out'] as const

export default function Announcements({ events, notify }: { events: EventItem[]; notify: (message: string) => void }) {
  const [form, setForm] = useState(emptyDraft)
  const [sending, setSending] = useState(false)
  const [sent, setSent] = useState<Sent[]>([])
  const [listNote, setListNote] = useState(notReady() ? 'Sent announcements appear here once the console is connected.' : 'Loading…')

  const [today] = useState(() => dateKey(new Date()))
  const upcoming = events.filter((e) => !e.draft && e.date >= today).sort((a, b) => a.date.localeCompare(b.date))
  const phones = PLATFORMS.reduce((n, [id, , count]) => n + (form.platforms.includes(id) ? count : 0), 0)
  const set = <K extends keyof Draft>(key: K, value: Draft[K]) => setForm((f) => ({ ...f, [key]: value }))

  const load = useCallback(async () => {
    if (notReady()) return
    try {
      const rows: Sent[] = await adminCall('/rest/v1/announcements?select=id,type,title,audience,publish_at&order=created_at.desc&limit=5')
      setSent(rows)
      setListNote(rows.length ? '' : 'Nothing sent yet.')
    } catch (error) {
      setListNote(explain(error))
    }
  }, [])
  useEffect(() => {
    load()
  }, [load])

  const send = async () => {
    const reason = problem(form) || notReady()
    if (reason) return notify(reason)
    setSending(true)
    try {
      await adminCall('/rest/v1/announcements', { method: 'POST', body: JSON.stringify(toRow(form)), headers: { Prefer: 'return=minimal' } })
      notify(form.scheduled ? `Scheduled for ${when(form.at)}.` : 'Sent. It now shows in the student app.')
      setForm(emptyDraft())
      load()
    } catch (error) {
      notify(explain(error)) // the form is kept so it can be sent again
    } finally {
      setSending(false)
    }
  }

  const chip = (on: boolean, label: string, pick: () => void, icon?: string) => (
    <button key={label} type="button" className="an-chip" aria-pressed={on} onClick={pick}>
      {(on || icon) && <Icon d={on ? ICONS.check : icon!} />}
      {label}
    </button>
  )

  const preview = (os: 'iPhone' | 'Android') => (
    <>
      <h3>{os}</h3>
      <div className="an-note" data-os={os}>
        <span className="an-badge">
          <Logo />
        </span>
        <div>
          <p>
            MRN Events<time>now</time>
          </p>
          <strong>{form.title || 'Announcement title'}</strong>
          <span>{form.message || 'The message students will read.'}</span>
        </div>
      </div>
    </>
  )

  return (
    <>
      <header className="ov-top ev-top ov-in" style={at(0)}>
        <div className="ov-date">
          <h1>New announcement</h1>
          <p>Sent as an alert to the student app</p>
        </div>
        <button type="button" className="ev-publish an-send" disabled={sending} onClick={send}>
          <Icon d={ICONS.send} />
          {sending ? 'Sending…' : `${form.scheduled ? 'Schedule for' : 'Send to'} ${form.audience === 'All students' ? `${phones.toLocaleString('en-US')} students` : form.audience === 'Missing a tap-out' ? 'students' : `${form.audience} students`}`}
        </button>
      </header>

      <div className="ev-grid an-grid">
        <section className="ov-card ev-card ov-in" style={at(1)}>
          <h2>Message</h2>
          <div className="an-group" role="group" aria-label="Type">
            <p>Type</p>
            {TYPES.map(([id, label]) => chip(form.type === id, label, () => set('type', id), TYPE_ICON[id]))}
          </div>
          <label className="ev-field an-gap">
            Title
            <span className="ev-box">
              <input type="text" maxLength={80} placeholder="Career Fair moved to 15 December" value={form.title} onChange={(e) => set('title', e.target.value)} />
            </span>
          </label>
          <label className="ev-field an-gap">
            Message
            <textarea className="an-text" maxLength={300} placeholder="Now Tuesday, 9:00 AM at the Covered Court. Bring your school ID." value={form.message} onChange={(e) => set('message', e.target.value)} />
          </label>
          <label className="ev-field an-gap">
            Opens in the app
            <span className="ev-box">
              <Icon d={ICONS.work} />
              <select value={form.event} onChange={(e) => set('event', e.target.value)}>
                <option value="">No event</option>
                {upcoming.map((e) => (
                  <option key={e.id} value={e.name}>
                    {e.name}
                  </option>
                ))}
              </select>
            </span>
          </label>

          <h2 className="an-rule">Who and when</h2>
          <div className="an-group" role="group" aria-label="Send to">
            <p>Send to</p>
            {AUDIENCES.map((a) => chip(form.audience === a, a, () => set('audience', a)))}
          </div>
          <div className="an-phones">
            {PLATFORMS.map(([id, label, count]) => (
              <label key={id}>
                <Icon d={PLATFORM_ICON[id]} />
                <span>
                  <strong>{label}</strong>
                  <small>{count.toLocaleString('en-US')} phones</small>
                </span>
                <input type="checkbox" checked={form.platforms.includes(id)} onChange={(e) => set('platforms', e.target.checked ? [...form.platforms, id] : form.platforms.filter((p) => p !== id))} />
              </label>
            ))}
          </div>
          <div className="an-group" role="group" aria-label="When">
            <p>When</p>
            {chip(!form.scheduled, 'Now', () => set('scheduled', false))}
            {chip(form.scheduled, 'Schedule', () => set('scheduled', true), ICONS.events)}
            {form.scheduled && <input className="an-at" type="datetime-local" aria-label="Send on" value={form.at} onChange={(e) => set('at', e.target.value)} />}
          </div>
        </section>

        <div className="ev-aside">
          <section className="ov-card ev-card an-looks ov-in" style={at(2)}>
            <h2>How it looks</h2>
            {preview('iPhone')}
            {preview('Android')}
          </section>

          <section className="ov-card ev-card ov-in" style={at(3)}>
            <h2>Sent recently</h2>
            {listNote && <p className="an-empty">{listNote}</p>}
            <ul className="an-sent">
              {sent.map((s) => (
                <li key={s.id}>
                  <span>
                    <Icon d={TYPE_ICON[s.type]} />
                  </span>
                  <p>
                    <strong>{s.title}</strong>
                    <small>{when(s.publish_at)}</small>
                  </p>
                  <p>
                    <strong>{new Date(s.publish_at) > new Date() ? 'Scheduled' : 'Sent'}</strong>
                    <small>{s.audience === 'all' ? 'All students' : s.audience}</small>
                  </p>
                </li>
              ))}
            </ul>
          </section>
        </div>
      </div>
    </>
  )
}
