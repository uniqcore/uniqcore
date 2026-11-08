import { debugData, useTheme } from '@uq/kit'
import { Stock } from './components/Stock'

// browser preview only (npm run dev): same shape as the Lua UpdateUI message
debugData([{
  action: 'UpdateUI',
  IsActive: true,
  Stock: {
    exotic: { Current: 4, Max: [15, 30, 45, 60] },
    rare: { Current: 9, Max: [15, 30, 45, 60] },
    common: { Current: 15, Max: [15, 30, 45, 60] },
  },
  Level: { lvl: 1, rep: 100 },
}])

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return <Stock />
}
