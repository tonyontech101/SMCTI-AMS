// A spring described the way Apple does it: damping ratio (1 = no bounce) and response in seconds.
// It keeps its velocity when retargeted, so motion can be grabbed and reversed mid-flight.
export function step(x: number, v: number, to: number, zeta: number, response: number, dt: number): [number, number] {
  const w = (2 * Math.PI) / response
  for (; dt > 0; dt -= 0.004) {
    const h = Math.min(dt, 0.004)
    v += (w * w * (to - x) - 2 * zeta * w * v) * h
    x += v * h
  }
  return [x, v]
}

export function spring(apply: (x: number) => void, zeta = 1, response = 0.35) {
  let x = 0
  let v = 0
  let to = 0
  let frame = 0
  let last = 0
  const stop = () => {
    cancelAnimationFrame(frame)
    frame = 0
  }
  const tick = (now: number) => {
    ;[x, v] = step(x, v, to, zeta, response, Math.min(Math.max(now - last, 0) / 1000, 0.064))
    last = now
    const rest = Math.abs(to - x) < 0.002 && Math.abs(v) < 0.02
    if (rest) x = to
    apply(x)
    frame = rest ? 0 : requestAnimationFrame(tick)
  }
  return {
    get value() {
      return x
    },
    stop,
    set(next: number) {
      stop()
      x = to = next
      v = 0
      apply(x)
    },
    to(target: number, velocity?: number) {
      if (matchMedia('(prefers-reduced-motion: reduce)').matches) return this.set(target)
      to = target
      if (velocity !== undefined) v = velocity
      if (!frame) {
        last = performance.now()
        frame = requestAnimationFrame(tick)
      }
    },
  }
}

// where a flick would come to rest (Apple's scroll deceleration projection)
export const project = (velocity: number, rate = 0.998) => ((velocity / 1000) * rate) / (1 - rate)
