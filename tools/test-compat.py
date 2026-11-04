"""Test of the QBCore legacy event bridge (uq-core/shared/compat.lua) on a mocked FiveM event bus.

    pip install lupa
    python tools/test-compat.py

Models one server and one client event bus. uq-core runs compat.lua on both sides, a third-party
resource uses the plain event functions and only knows the QBCore: names.
"""
import os
import sys
from lupa import LuaRuntime

COMPAT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'resources', '[uq]', 'uq-core', 'shared', 'compat.lua')

lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().COMPAT_SRC = open(COMPAT, encoding='utf-8').read()

lua.execute(r'''
local function side(server)
  local b = { H = {}, net = {}, server = server }
  b.Add = function(n, f) b.H[n] = b.H[n] or {}; table.insert(b.H[n], f); return n end
  b.Net = function(n, f) b.net[n] = true; if f then b.Add(n, f) end; return n end
  b.Trig = function(n, ...) local l = b.H[n]; if l then for _, f in ipairs(l) do f(...) end end end
  return b
end
S, C = side(true), side(false)

local function env(b, res)
  local e = setmetatable({}, { __index = _G })
  e.AddEventHandler, e.RegisterNetEvent, e.TriggerEvent = b.Add, b.Net, b.Trig
  e.GetCurrentResourceName = function() return res end
  e.IsDuplicityVersion = function() return b.server end
  if b.server then
    e.TriggerClientEvent = function(n, _, ...) if C.net[n] then C.Trig(n, ...) end end
  else
    e.TriggerServerEvent = function(n, ...) if S.net[n] then S.Trig(n, ...) end end
  end
  return e
end

coreS, coreC = env(S, 'uq-core'), env(C, 'uq-core')
tpS, tpC = env(S, 'some-script'), env(C, 'some-script')
for _, e in ipairs({ coreS, coreC }) do assert(load(COMPAT_SRC, 'compat.lua', 't', e))() end

COUNT = {}
function counter(key) return function() COUNT[key] = (COUNT[key] or 0) + 1 end end
''')

fails = 0


def check(name, ok):
    global fails
    print(('PASS ' if ok else 'FAIL ') + name)
    if not ok:
        fails += 1


def count(key):
    return lua.eval(f'COUNT["{key}"] or 0')


def run(code):
    lua.execute(code)


# 1) events the core emits and handles itself: the core handler AND third-party QBCore: listeners run once
OUT_CLIENT = ['Client:OnPlayerLoaded', 'Client:OnPlayerUnload', 'Client:OnPlayerUpdated',
              'Client:OnSharedUpdate', 'Client:OnSharedUpdateMultiple', 'Client:PvpHasToggled', 'Client:VehicleInfo']
for ev in OUT_CLIENT:
    run(f'''
      coreC.RegisterNetEvent('UQCore:{ev}', counter('core:{ev}'))
      tpC.RegisterNetEvent('QBCore:{ev}', counter('tp:{ev}'))
      coreS.TriggerClientEvent('UQCore:{ev}', 1)
    ''')
    check(f'{ev}: core handler runs once', count(f'core:{ev}') == 1)
    check(f'{ev}: third-party QBCore: listener runs once', count(f'tp:{ev}') == 1)

run('''
  coreS.AddEventHandler('UQCore:Server:OnPlayerUpdated', counter('core:S:upd'))
  tpS.AddEventHandler('QBCore:Server:OnPlayerUpdated', counter('tp:S:upd'))
  coreS.TriggerEvent('UQCore:Server:OnPlayerUpdated', 1)
''')
check('Server:OnPlayerUpdated: core handler runs once', count('core:S:upd') == 1)
check('Server:OnPlayerUpdated: third-party listener runs once', count('tp:S:upd') == 1)

# 2) events third-party scripts send INTO the core keep working under the QBCore: name
run('''
  coreC.RegisterNetEvent('UQCore:Notify', counter('core:notify'))
  tpS.TriggerClientEvent('QBCore:Notify', 1, 'hi')
''')
check('QBCore:Notify from a third-party script reaches the core handler once', count('core:notify') == 1)

run('''
  coreC.RegisterNetEvent('UQCore:Command:SpawnVehicle', counter('core:spawn'))
  coreS.TriggerClientEvent('UQCore:Command:SpawnVehicle', 1, 'adder')
''')
check('core-emitted Notify-style event does not run the core handler twice', count('core:spawn') == 1)

run('''
  coreS.RegisterNetEvent('UQCore:CallCommand', counter('core:cmd'))
  tpC.TriggerServerEvent('QBCore:CallCommand', 'x')
''')
check('QBCore:CallCommand from a client script reaches the core once', count('core:cmd') == 1)

run('''
  coreS.RegisterNetEvent('UQCore:ToggleDuty', counter('core:duty'))
  tpC.TriggerServerEvent('QBCore:ToggleDuty')
''')
check('QBCore:ToggleDuty reaches the core once', count('core:duty') == 1)

# 3) events the core only emits (not handled by it) are mirrored
run('''
  tpS.AddEventHandler('QBCore:Server:OnJobUpdate', counter('tp:job'))
  coreS.TriggerEvent('UQCore:Server:OnJobUpdate', 1, {})
  tpC.RegisterNetEvent('QBCore:Client:OnJobUpdate', counter('tp:cjob'))
  coreS.TriggerClientEvent('UQCore:Client:OnJobUpdate', 1, {})
''')
check('Server:OnJobUpdate mirrored once', count('tp:job') == 1)
check('Client:OnJobUpdate mirrored once', count('tp:cjob') == 1)

print(f'\n{fails} failed' if fails else '\nall passed')
sys.exit(1 if fails else 0)
