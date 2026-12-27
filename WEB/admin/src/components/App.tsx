'use client'

import { useCallback, useState } from 'react'
import { adminSignOut } from '../supabase'
import Intro from './Intro'
import Login from './Login'
import Overview from './Overview'

export default function App() {
  // once per browser tab, so a reload does not replay it
  const [phase, setPhase] = useState<'intro' | 'leaving' | 'done'>(() => (sessionStorage.getItem('intro-seen') ? 'done' : 'intro'))
  // the login only animates in when it follows the intro, not on a plain reload
  const [entrance, setEntrance] = useState(false)
  // bumped on replay so the form starts empty again
  const [visit, setVisit] = useState(0)

  // shortcut: a browser-tab flag stands in for a session until Supabase Auth exists
  const [signedIn, setSignedIn] = useState(() => process.env.NODE_ENV === 'development' && sessionStorage.getItem('signed-in') === '1')
  const signIn = () => {
    sessionStorage.setItem('signed-in', '1')
    setSignedIn(true)
  }
  const signOut = () => {
    sessionStorage.removeItem('signed-in')
    adminSignOut()
    setEntrance(false)
    setVisit((v) => v + 1)
    setSignedIn(false)
  }

  const leave = useCallback(() => {
    setEntrance(true)
    setPhase('leaving')
  }, [])
  const done = useCallback(() => {
    sessionStorage.setItem('intro-seen', '1')
    setPhase('done')
  }, [])
  const replay = () => {
    setEntrance(false)
    setVisit((v) => v + 1)
    setPhase('intro')
  }

  if (signedIn) return <Overview onSignOut={signOut} />

  return (
    <>
      <div inert={phase !== 'done'}>
        <Login key={visit} active={phase === 'done'} entrance={entrance} onHome={replay} onSignIn={signIn} />
      </div>
      {phase !== 'done' && <Intro leaving={phase === 'leaving'} onLeave={leave} onDone={done} />}
    </>
  )
}
