import { useEffect, useRef } from 'react'
import { BACKGROUND, BACKGROUND_IMAGE, BACKGROUND_VIDEO } from '../lib/content'

export function Background({ videoPlaying }: { videoPlaying: boolean }) {
  const video = useRef<HTMLVideoElement>(null)
  useEffect(() => {
    const v = video.current
    if (!v) return
    if (videoPlaying) v.play().catch(() => {})
    else v.pause()
  }, [videoPlaying])

  return (
    <div className="fixed inset-0 bg-ink">
      {BACKGROUND === 'video'
        ? <video ref={video} className="h-full w-full object-cover" src={BACKGROUND_VIDEO} autoPlay loop muted playsInline />
        : <img className="h-full w-full object-cover" src={BACKGROUND_IMAGE} alt="" draggable={false} />}
      <div className="absolute inset-0 bg-gradient-to-b from-ink/75 via-ink/10 to-ink/85" />
    </div>
  )
}
