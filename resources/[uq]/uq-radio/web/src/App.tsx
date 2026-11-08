import { debugData, useTheme } from '@uq/kit'
import { Radio } from './components/Radio'

// browser preview only (npm run dev): the Lua side sends { type = 'open' } / { type = 'close' }
debugData([{ type: 'open', delay: 400 }])

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <Radio />
}
