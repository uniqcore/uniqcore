import { useTheme } from '@uq/kit'
import { Scoreboard } from './components/Scoreboard'

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <Scoreboard />
}
