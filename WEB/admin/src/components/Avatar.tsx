'use client'

import { useId } from 'react'

// Temporary faceless college students, drawn here: men and women wear the same uniform (navy blazer, white
// shirt, blue tie, gold crest); hair, skin and backdrop are picked from the ID number.
// shortcut: swap for the real ID photo once the backend stores one
const SKIN = ['#fbd0ac', '#eeb68a', '#d6956a', '#ad7049', '#845236']
const HAIR = ['#1d1a26', '#33231e', '#4a2b1c', '#6b3a22']
const BG = ['#dfe4ff', '#cbd4ff', '#eef0ff', '#fdecb0', '#d5e8ff']

const HEAD = 'M32 12C39.500 12 44.500 17 44.500 26C44.500 34.500 38.500 41 32 41C25.500 41 19.500 34.500 19.500 26C19.500 17 24.500 12 32 12Z'

// behind the head, then over the forehead
type Cut = { back?: string; front: string }
const LONG_FRONT = 'M19 30C17 14 25 10 33 10C42 10 47.500 17 45 30C43 22 39 17 35 15C31 20 25 22 21.500 22C20 24 19.500 27 19 30Z'
const MEN: Cut[] = [
  // side part
  { front: 'M19 27C17 13 25 8.500 33 9C42 8 48 15 45 27C44 21 43 18.500 41 17C35 20 27 19.500 24 16C21.500 18.500 20 22 19 27Z' },
  // crew cut
  { front: 'M19.500 24C18.500 13 25 10 32 10C39 10 45.500 13 44.500 24C43 19 41 17 39 16.500C34 15.500 30 15.500 25 16.500C23 17 21 19 19.500 24Z' },
  // quiff
  { front: 'M19.500 26C17 16 21 12 25 11C27 5 40 3.500 44 10C47 13 46 20 44.500 26C43.500 20 42 17 39 15.500C35 18 27 18 23.500 17C21.500 19 20.500 22 19.500 26Z' },
  // short curls
  { front: 'M19.500 25C15.500 22 16.500 16 20.500 15.500C19.500 10 26 7 29 10C31 6 39 6.500 40 10.500C45 8.500 49 14 45.500 17C48.500 20 47 24 44.500 26C43.500 21 42 19 40 18C35 20 28 19.500 24 17.500C21.500 19 20.500 21 19.500 25Z' },
  // curtain fringe
  { front: 'M18.500 30C15.500 14 23 9 32 9C41 9 48.500 14 45.500 30C44 22 40 17 33 14.500C31 19 26 22 22 23C20.500 24.500 19.500 27 18.500 30Z' },
]
const WOMEN: Cut[] = [
  // long and straight
  { back: 'M17 26C16 12 23 8 32 8C41 8 48 12 47 26C48 37 51 47 48 52C43 55 21 55 16 52C13 47 16 37 17 26Z', front: LONG_FRONT },
  // bob
  {
    back: 'M16.500 27C15 12 23 8 32 8C41 8 49 12 47.500 27C48 34 49 39 45 42C41 44 23 44 19 42C15 39 16 34 16.500 27Z',
    front: 'M19.500 27C17.500 14 24 10 32 10C40 10 46.500 14 44.500 27C44 22 43 19 41 18C35 20 28 20 23 18C21 20 20 23 19.500 27Z',
  },
  // ponytail
  {
    back: 'M42 13C53 11 57 22 53 34C51.500 40 47 43 46 40C49 31 48 22 42 19Z',
    front: 'M19 28C16.500 13 25 9 32 9C40 9 47.500 14 45 28C43.500 20 40 15 35 13C30 17 24 18 21.500 20C20 22 19.500 25 19 28Z',
  },
  // waves
  { back: 'M17 26C15 12 23 8 32 8C41 8 49 12 47 26C50 30 46 34 49 38C52 43 47 45 50 50C46 55 40 52 38 50H26C24 52 18 55 14 50C17 45 12 43 15 38C18 34 14 30 17 26Z', front: LONG_FRONT },
  // low bun
  {
    back: 'M37 35a7.500 7.500 0 1 0 15 0a7.500 7.500 0 1 0 -15 0Z',
    front: 'M19 29C16.500 13 25 9 32 9C39 9 47.500 13 45 29C43 20 38 15 32 13C26 15 21 20 19 29Z',
  },
]

export default function Avatar({ id, woman = false, className }: { id: string; woman?: boolean; className?: string }) {
  // the same ID always draws the same student
  let h = 2166136261
  for (const c of id) h = Math.imul(h ^ c.charCodeAt(0), 16777619) >>> 0
  const pick = <T,>(list: T[], shift: number) => list[(h >>> shift) % list.length]
  const uid = useId().replace(/\W/g, '')
  const lit = `url(#${uid}l)`

  const skin = pick(SKIN, 0)
  const hair = pick(HAIR, 3)
  const cut = pick(woman ? WOMEN : MEN, 9)
  // same blazer, cut a little narrower for women
  const blazer = woman
    ? 'M11 66C12 55 20 49 27 46.500L32 50L37 46.500C44 49 52 55 53 66Z'
    : 'M6 66C7 54 17 48 26 46L32 50L38 46C47 48 57 54 58 66Z'

  // a shape, then the same shape again under one light from the upper left, which is what makes it look round
  const ball = (d: string, fill: string) => (
    <>
      <path d={d} fill={fill} />
      <path d={d} fill={lit} />
    </>
  )

  return (
    <svg className={className} viewBox="0 0 64 64" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
      <defs>
        <radialGradient id={`${uid}l`} cx="0.36" cy="0.28" r="0.8">
          <stop offset="0" stopColor="#fff" stopOpacity="0.26" />
          <stop offset="0.45" stopColor="#fff" stopOpacity="0" />
          <stop offset="1" stopColor="#12062e" stopOpacity="0.3" />
        </radialGradient>
      </defs>
      <rect width="64" height="64" fill={pick(BG, 13)} />
      <circle cx="32" cy="30" r="25" fill="#fff" opacity="0.4" />

      {cut.back && ball(cut.back, hair)}
      {ball('M28 34h8v12.500c0 2 -2 4 -4 4s-4 -2 -4 -4Z', skin)}
      <path d="M28 37c2.500 3 5.500 3 8 0v4c-2.500 2.500 -5.500 2.500 -8 0Z" fill="#12062e" opacity="0.16" />

      {/* the uniform */}
      {ball(blazer, '#141c6b')}
      <path d="M26 46L32 63L38 46L32 49.500Z" fill="#fff" />
      <path d="M26 46L32 49.500L29 53.500L24.500 48ZM38 46L32 49.500L35 53.500L39.500 48Z" fill="#fff" stroke="#c9d0f2" strokeWidth="0.5" />
      <path d="M30.500 49.500h3l-0.700 2.800l2 9L32 65l-2.800 -3.700l2 -9Z" fill="#0418e6" />
      <path d="M30.400 57.500l3.600 -2.200v1.700l-3.900 2.400Z" fill="#f5c400" />
      {/* lapels */}
      <path d="M26 46L32 63L22.500 56L24.500 53L22 51ZM38 46L32 63L41.500 56L39.500 53L42 51Z" fill="#2430a0" />
      <path d="M41.500 57h6v3.200c0 2.500 -3 4 -3 4s-3 -1.500 -3 -4Z" fill="#f5c400" />
      <path d="M43 59.700h3M44.500 58.200v3.800" stroke="#141c6b" strokeWidth="0.9" />

      {/* a blank face: ears, the shape of the head and one side in shade */}
      {ball('M20 24.500c-4.500 -2 -5 7.500 0.500 7.500ZM44 24.500c4.500 -2 5 7.500 -0.500 7.500Z', skin)}
      {ball(HEAD, skin)}
      <path d="M38 14C43 17.500 45.500 23 44.200 30C42.500 36.500 38 40.500 32.500 41C38 37 40.500 32 40.500 25C40.500 20 39.800 17 38 14Z" fill="#12062e" opacity="0.1" />

      {ball(cut.front, hair)}
      <path d="M24 14.500q5 -4 11 -3.500" fill="none" stroke="#fff" strokeOpacity="0.22" strokeWidth="1.6" strokeLinecap="round" />
    </svg>
  )
}
