// The two Supabase calls the console needs, over plain fetch. Only the publishable key lives here;
// what a signed-in user may do is decided by the database's row rules.
const URL_ = process.env.NEXT_PUBLIC_SUPABASE_URL
const KEY = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY
const TOKEN = 'admin-token'

export const connected = !!(URL_ && KEY)

async function call(path: string, init: RequestInit = {}, token?: string | null) {
  const response = await fetch(`${URL_}${path}`, {
    ...init,
    headers: { apikey: KEY!, 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }), ...init.headers },
    signal: AbortSignal.timeout(15_000),
  })
  if (!response.ok) throw new Error(String(response.status))
  return response.status === 201 ? null : response.json()
}

// '' when signed in as an office admin, otherwise why not
export async function adminSignIn(email: string, password: string) {
  if (!connected) return 'off'
  try {
    const data = await call('/auth/v1/token?grant_type=password', { method: 'POST', body: JSON.stringify({ email, password }) })
    if (data.user?.app_metadata?.role !== 'admin') return 'That account is not an office admin yet. Give it the admin role (see API.md).'
    sessionStorage.setItem(TOKEN, data.access_token)
    return ''
  } catch (error) {
    const status = error instanceof Error ? error.message : ''
    return status === '400' || status === '401' ? 'That email and password do not match an office account.' : explain(error)
  }
}
export const adminSignOut = () => sessionStorage.removeItem(TOKEN)

// why nothing can be sent right now, or ''
export const notReady = () =>
  !connected ? 'Not sent: the console is not connected to Supabase yet.'
  : !sessionStorage.getItem(TOKEN) ? 'Not sent: sign out, then sign in with the office admin account.'
  : ''

export const adminCall = (path: string, init?: RequestInit) => call(path, init, sessionStorage.getItem(TOKEN))

export function explain(error: unknown) {
  const status = error instanceof Error ? error.message : ''
  return status === '401' ? 'Your sign-in expired. Sign out and sign in again.'
    : status === '403' ? 'This account is not allowed to send announcements.'
    : status === '404' ? 'The announcements table is missing. Run the database migration first.'
    : /^\d+$/.test(status) ? `The server refused this (error ${status}).`
    : 'Could not reach the server. Check the internet connection and try again.'
}
