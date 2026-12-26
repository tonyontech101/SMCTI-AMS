import { useLayoutEffect, useRef } from 'react'

// The MRN mark (from mrn-layouts-plugin).
const LOBES = [
  'M130 825C150 730 190 570 230 480C300 360 700 120 900 92C960 85 975 120 968 160C960 210 935 270 917 326L865 345C600 430 350 640 130 825Z',
  'M917 326C1000 280 1150 220 1240 217C1280 220 1280 250 1268 290C1255 340 1230 395 1214 438L1145 460C950 515 780 640 660 722C625 745 600 735 600 695C610 600 650 520 700 470C770 400 840 370 865 345Z',
  'M1214 438C1350 385 1550 360 1693 366C1500 410 1320 500 1180 600C1100 655 1040 715 1000 735C960 745 955 710 960 685C975 640 1000 580 1030 545C1070 500 1110 480 1145 460Z',
]

// One unbroken brush movement: up, down, up, down, up.
const LEGS = [
  'M130 830C220 560 540 230 935 135',
  'M935 135C975 160 930 250 880 345C820 480 660 560 620 715',
  'M620 715C690 580 900 350 1240 260',
  'M1240 260C1285 270 1250 350 1195 445C1120 580 990 640 975 745',
  'M975 745C1010 580 1200 390 1700 362',
]
// Which legs uncover each part of the mark, as [leg, brush width]. Keeping the parts
// apart stops a wide stroke from uncovering its neighbour too early.
const PARTS = [
  [[0, 370], [1, 370]],
  [[1, 200], [2, 370], [3, 370]],
  [[3, 200], [4, 230]],
]
const DELAY = 250
const PAINT_MS = 2400

// The brush is never drawn: only the paint it leaves, at one eased pace along all the legs.
function paintLogo(svg: SVGSVGElement, duration: number, delay: number) {
  const strokes = [...svg.querySelectorAll<SVGPathElement>('.stroke')]
  const lengths = LEGS.map((_, leg) => strokes.find((s) => s.dataset.leg === String(leg))!.getTotalLength())
  const starts = lengths.map((_, leg) => lengths.slice(0, leg).reduce((a, b) => a + b, 0))
  const total = starts[starts.length - 1] + lengths[lengths.length - 1]

  const animations = strokes.map((path) => {
    const leg = Number(path.dataset.leg)
    const length = lengths[leg]
    path.style.strokeDasharray = `${length} ${length * 3}`
    const frames = Array.from({ length: 121 }, (_, k) => {
      const t = k / 120
      const travelled = total * (0.5 - Math.cos(Math.PI * t) / 2)
      const done = Math.min(Math.max(travelled - starts[leg], 0), length)
      // fully hidden until the brush gets there, so the round tip does not show early
      return { offset: t, strokeDashoffset: done ? length - done : length + 1, opacity: done ? 1 : 0 }
    })
    return path.animate(frames, { duration, delay, fill: 'both' })
  })
  return () => animations.forEach((a) => a.cancel())
}

// `paint` paints the mark as an unseen brush would write it.
export default function Logo({ paint = false, ms = PAINT_MS, delay = DELAY }: { paint?: boolean; ms?: number; delay?: number }) {
  const svg = useRef<SVGSVGElement>(null)
  useLayoutEffect(() => {
    if (!paint || matchMedia('(prefers-reduced-motion: reduce)').matches) return
    return paintLogo(svg.current!, ms, delay)
  }, [paint, ms, delay])

  return (
    <svg ref={svg} className="logo" viewBox="110 70 1610 780" aria-hidden="true" fill="currentColor">
      {paint && (
        <defs>
          {PARTS.map((legs, part) => (
            <mask key={part} id={`part-${part}`} maskUnits="userSpaceOnUse" x="-200" y="-200" width="2200" height="1300">
              {legs.map(([leg, width]) => (
                <path key={leg} className="stroke" data-leg={leg} d={LEGS[leg]} fill="none" stroke="#fff" strokeWidth={width} strokeLinecap="round" />
              ))}
            </mask>
          ))}
        </defs>
      )}
      {LOBES.map((d, part) => (
        <path key={d} d={d} stroke="currentColor" strokeWidth="4" mask={paint ? `url(#part-${part})` : undefined} />
      ))}
    </svg>
  )
}
