import { useTheme } from '@uq/kit'
import { Target } from './components/Target'

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <Target />
}
