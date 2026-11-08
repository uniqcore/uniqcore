import { debugData, useTheme } from '@uq/kit'
import { Compass } from './components/Compass'
import { MoneyHud } from './components/MoneyHud'
import { PlayerHud } from './components/PlayerHud'
import { SettingsMenu } from './components/SettingsMenu'
import { VehicleHud } from './components/VehicleHud'

// browser preview only (npm run dev)
debugData([
  { action: 'hudtick', show: true, health: 82, armor: 40, hunger: 64, thirst: 38, stress: 22, oxygen: 100, voice: 2, talking: true, radio: 0,
    dynamicHealth: false, dynamicArmor: false, dynamicHunger: false, dynamicThirst: false, dynamicStress: false, dynamicOxygen: true,
    dynamicEngine: false, dynamicNitro: false, engine: 71, nos: 60, armed: true, parachute: -1, cruise: true, speed: 62, playerDead: false },
  { action: 'car', show: true, speed: 87, fuel: 54, altitude: 120, showAltitude: true, showSeatbelt: true, seatbelt: false, showSquareB: false, showCircleB: true },
  { action: 'baseplate', show: true, street1: 'Vinewood Blvd', street2: 'Alta St', showCompass: true, showStreets: true, showPointer: true, showDegrees: true },
  { action: 'update', value: '48' },
  { action: 'updatemoney', cash: 4250, bank: 18300, amount: 250, minus: false, type: 'cash' },
])

export default function App() {
  useTheme()
  return (
    <>
      <PlayerHud />
      <VehicleHud />
      <Compass />
      <MoneyHud />
      <SettingsMenu />
    </>
  )
}
