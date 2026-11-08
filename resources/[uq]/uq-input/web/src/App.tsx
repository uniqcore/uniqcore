import { useTheme } from '@uq/kit'
import { InputForm } from './components/InputForm'

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <InputForm />
}
