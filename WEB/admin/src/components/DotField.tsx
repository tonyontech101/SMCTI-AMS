'use client'

import { useEffect, useRef } from 'react'

const GAP = 22
const REACH = 140

// The panel's dot grid. With a mouse, nearby dots lean toward the pointer.
export default function DotField() {
  const ref = useRef<HTMLCanvasElement>(null)

  useEffect(() => {
    const canvas = ref.current!
    const host = canvas.parentElement!
    const ctx = canvas.getContext('2d')!
    const target = { x: 0, y: 0 }
    const head = { x: 0, y: 0 }
    let inside = 0
    let strength = 0
    let frame = 0
    let last = 0

    const dot = (x: number, y: number, r: number, alpha: number) => {
      ctx.globalAlpha = alpha
      ctx.beginPath()
      ctx.arc(x, y, r, 0, Math.PI * 2)
      ctx.fill()
    }

    const draw = () => {
      ctx.clearRect(0, 0, canvas.clientWidth, canvas.clientHeight)
      ctx.fillStyle = '#0114fa'
      for (let gx = GAP / 2; gx < canvas.clientWidth; gx += GAP)
        for (let gy = GAP / 2; gy < canvas.clientHeight; gy += GAP) {
          const pull = strength * Math.max(0, 1 - Math.hypot(head.x - gx, head.y - gy) / REACH)
          dot(gx + (head.x - gx) * pull * 0.35, gy + (head.y - gy) * pull * 0.35, 1.7 + pull * 2.4, 0.13 + pull * 0.6)
        }
    }

    // eases by elapsed time, and stops once everything has settled
    const tick = (now: number) => {
      const dt = Math.min((now - last) / 1000, 0.05)
      last = now
      const k = 1 - Math.exp(-dt * 11)
      head.x += (target.x - head.x) * k
      head.y += (target.y - head.y) * k
      strength += (inside - strength) * (1 - Math.exp(-dt * 6))
      const settled = Math.abs(inside - strength) < 0.01 && Math.hypot(target.x - head.x, target.y - head.y) < 0.5
      if (settled) strength = inside
      draw()
      frame = settled ? 0 : requestAnimationFrame(tick)
    }

    const wake = () => {
      if (frame) return
      last = performance.now()
      frame = requestAnimationFrame(tick)
    }

    const move = (e: PointerEvent) => {
      if (e.pointerType !== 'mouse') return
      const box = canvas.getBoundingClientRect()
      target.x = e.clientX - box.left
      target.y = e.clientY - box.top
      // start where the mouse enters instead of flying in from the corner
      if (strength < 0.01) Object.assign(head, target)
      inside = 1
      wake()
    }
    const leave = () => {
      inside = 0
      wake()
    }

    const size = new ResizeObserver(() => {
      const ratio = Math.min(devicePixelRatio, 2)
      canvas.width = canvas.clientWidth * ratio
      canvas.height = canvas.clientHeight * ratio
      ctx.setTransform(ratio, 0, 0, ratio, 0, 0)
      draw()
    })
    size.observe(canvas)

    if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
      host.addEventListener('pointermove', move)
      host.addEventListener('pointerleave', leave)
    }
    return () => {
      size.disconnect()
      cancelAnimationFrame(frame)
      host.removeEventListener('pointermove', move)
      host.removeEventListener('pointerleave', leave)
    }
  }, [])

  return <canvas ref={ref} className="dots" aria-hidden="true" />
}
