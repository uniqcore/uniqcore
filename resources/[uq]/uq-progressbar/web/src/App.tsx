import { ProgressBar } from './components/ProgressBar'
import { useTheme } from './kit/useTheme'

export default function App() {
  useTheme()
  return <ProgressBar />
}
