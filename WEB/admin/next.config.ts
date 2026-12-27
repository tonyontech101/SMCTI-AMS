import { networkInterfaces } from 'node:os'
import type { NextConfig } from 'next'

// Dev only: Next blocks its dev scripts on any address but localhost, which leaves the
// page stuck on the blue placeholder. Allow this PC's own network addresses.
const config: NextConfig = {
  devIndicators: false, // the dev badge sits on top of the sidebar's account row
  allowedDevOrigins: Object.values(networkInterfaces()).flatMap((n) => n?.map((i) => i.address) ?? []),
}

export default config
