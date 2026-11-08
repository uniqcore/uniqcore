import { useEffect, useState } from 'react'

/**
 * The cfx loadscreen events (window "message", tagged with `eventName`):
 *  startInitFunctionOrder / initFunctionInvoking, startDataFileEntries / performMapLoadFunction.
 * Returns 0..1 (same counting as the old loadscreen).
 */
export function useLoadProgress() {
  const [progress, setProgress] = useState(0)

  useEffect(() => {
    let count = 0
    let mapSteps = 0
    const clamp = (v: number) => (Number.isFinite(v) ? Math.max(0, Math.min(1, v)) : 0)

    const onMessage = (e: MessageEvent) => {
      const d = e.data
      switch (d?.eventName) {
        case 'startInitFunctionOrder':
        case 'startDataFileEntries':
          count = Number(d.count) || 0
          break
        case 'initFunctionInvoking':
          if (count) setProgress(clamp(d.idx / count))
          break
        case 'performMapLoadFunction':
          mapSteps += 1
          if (count) setProgress(clamp(mapSteps / count))
          break
      }
    }
    window.addEventListener('message', onMessage)
    return () => window.removeEventListener('message', onMessage)
  }, [])

  return progress
}
