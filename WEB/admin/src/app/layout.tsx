import type { Metadata } from 'next'
import type { ReactNode } from 'react'
import '@fontsource-variable/montserrat'
import './globals.css'

export const metadata: Metadata = { title: 'MRN PASS Admin' }

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  )
}
