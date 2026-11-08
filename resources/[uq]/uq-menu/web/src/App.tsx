import { useTheme } from '@uq/kit'
import { Menu } from './components/Menu'

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <Menu />
}
