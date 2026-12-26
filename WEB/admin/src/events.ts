// The one list of events that Events, Overview and the calendar all read.
// shortcut: kept in this browser only, move to the server once there is a database.

export type EventItem = {
  id: string
  name: string
  date: string // YYYY-MM-DD
  venue: string
  inFrom: string // HH:MM, 24 hour
  inTo: string
  outFrom: string
  outTo: string
  organizer: string
  who: string
  description: string
  audience: boolean
  participant: boolean
  required: boolean
  notify: boolean
  artwork: string // data URL
  draft: boolean
}

export const blank = (date = ''): EventItem => ({
  id: '', name: '', date, venue: '', inFrom: '', inTo: '', outFrom: '', outTo: '', organizer: '', who: '',
  description: '', audience: true, participant: false, required: true, notify: true, artwork: '', draft: false,
})

const STORE = 'mrn-events'
const pad = (n: number) => String(n).padStart(2, '0')

export const dateKey = (d: Date) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
export const parseDate = (k: string) => new Date(Number(k.slice(0, 4)), Number(k.slice(5, 7)) - 1, Number(k.slice(8)))

export const time12 = (t: string) => {
  const [h, m] = t.split(':').map(Number)
  return `${h % 12 || 12}:${pad(m)} ${h < 12 ? 'AM' : 'PM'}`
}
// "8:30 to 9:30 AM", or both halves in full when they differ
export const span = (from: string, to: string) => {
  const a = time12(from)
  const b = time12(to)
  return `${a.slice(-2) === b.slice(-2) ? a.slice(0, -3) : a} to ${b}`
}

export const checks = (e: EventItem) =>
  [
    ['Date and venue', !!e.date && !!e.venue.trim()],
    ['Tap times', !!(e.inFrom && e.inTo && e.outFrom && e.outTo)],
    ['Stub artwork', !!e.artwork],
    ['Who must attend', !!e.who],
  ] as const

// why this event cannot be published, or '' when it can
export function problem(e: EventItem, all: EventItem[]) {
  if (!e.name.trim()) return 'Give the event a name.'
  const missing = checks(e).find(([, done]) => !done)
  if (missing) return `Still needed: ${missing[0].toLowerCase()}.`
  if (e.inFrom >= e.inTo || e.outFrom >= e.outTo) return 'Each tap window must end after it starts.'
  if (e.outFrom < e.inTo) return 'Tap out must start after tap in ends.'
  // shortcut: the calendar holds one event per day, widen it when two must share a date
  const other = all.find((o) => o.id !== e.id && !o.draft && o.date === e.date)
  return other ? `${other.name} is already on that date.` : ''
}

// the form has no type field, so the calendar colour is read from the name
export const kindOf = (name: string) =>
  /\bmass\b/i.test(name) ? 'mass'
  : /sport|game|basketball|volleyball|intramural|tournament/i.test(name) ? 'sports'
  : /fair|research|colloqui|seminar|academic|quiz|exam|forum/i.test(name) ? 'academic'
  : 'campus'

// saved data can be stale or hand edited, so only well-formed events get through
export function parseEvents(raw: string | null): EventItem[] {
  try {
    const list: unknown = JSON.parse(raw ?? '[]')
    if (!Array.isArray(list)) return []
    const base = blank()
    return list.filter(
      (e): e is EventItem =>
        !!e && /^\d{4}-\d{2}-\d{2}$|^$/.test(e.date) && Object.entries(base).every(([k, v]) => typeof e[k] === typeof v),
    )
  } catch {
    return []
  }
}
export const loadEvents = () => parseEvents(localStorage.getItem(STORE))
// false when the browser is out of space
export function saveEvents(list: EventItem[]) {
  try {
    localStorage.setItem(STORE, JSON.stringify(list))
    return true
  } catch {
    return false
  }
}
