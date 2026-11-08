import { useTheme } from '@uq/kit'
import { Radial } from './components/Radial'

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <Radial />
}
