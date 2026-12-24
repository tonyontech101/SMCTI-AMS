'use client'

import { useCallback, useState } from 'react'
import Intro from './Intro'
import Login from './Login'

export default function App() {
  // once per browser tab, so a reload does not replay it
  const [phase, setPhase] = useState<'intro' | 'leaving' | 'done'>(() => (sessionStorage.getItem('intro-seen') ? 'done' : 'intro'))
  // the login only animates in when it follows the intro, not on a plain reload
  const [entrance, setEntrance] = useState(false)
  // bumped on replay so the form starts empty again
  const [visit, setVisit] = useState(0)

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

  return (
    <>
      <div inert={phase !== 'done'}>
        <Login key={visit} active={phase === 'done'} entrance={entrance} onHome={replay} />
      </div>
      {phase !== 'done' && <Intro leaving={phase === 'leaving'} onLeave={leave} onDone={done} />}
    </>
  )
}
