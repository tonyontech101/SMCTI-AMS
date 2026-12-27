'use client'

import dynamic from 'next/dynamic'

// Client only: whether the intro plays depends on sessionStorage, which the server cannot read.
// The blue placeholder keeps the first paint the same colour as the intro.
const App = dynamic(() => import('../components/App'), {
  ssr: false,
  loading: () => <div className="boot" />,
})

export default function Page() {
  return <App />
}
