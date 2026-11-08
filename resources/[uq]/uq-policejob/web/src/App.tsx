import { debugData, useTheme } from '@uq/kit'
import { Fingerprint } from './components/Fingerprint'
import { HeliCam } from './components/HeliCam'
import { SecurityCamera } from './components/SecurityCamera'

// browser preview only (npm run dev): the Lua side tags its messages with `type`
debugData([
  { type: 'fingerprintOpen', delay: 400 },
  { type: 'updateFingerprintId', fingerprintId: 'QWE1234567', delay: 1200 },
])

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return (
    <>
      <SecurityCamera />
      <HeliCam />
      <Fingerprint />
    </>
  )
}
