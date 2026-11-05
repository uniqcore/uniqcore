"""Scripted test of the es_extended bridge (server side) against a mocked uq-core / uq-inventory.

    pip install lupa
    python tools/test-esx-bridge.py
"""
import os
import sys
from lupa import LuaRuntime

BRIDGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'resources', '[uq]', 'es_extended')
lua = LuaRuntime(unpack_returned_tuples=True)

prelude = r'''
local handlers = {}
LOG = { server = {}, client = {} }
CLIENT_ARGS = {}
EXPORTED = {}
COMMANDS = {}
source = 1

SHARED = {
  Items = {
    sandwich = { name = 'sandwich', label = 'Sandwich', weight = 200, type = 'item', useable = true },
    water_bottle = { name = 'water_bottle', label = 'Water', weight = 500, type = 'item' },
    weapon_pistol = { name = 'weapon_pistol', label = 'Pistol', weight = 1000, type = 'weapon' },
  },
  Jobs = {
    unemployed = { label = 'Civilian', grades = { ['0'] = { name = 'Freelancer', payment = 10 } } },
    police = { label = 'LSPD', grades = { ['0'] = { name = 'Recruit', payment = 50 }, ['2'] = { name = 'Chief', payment = 150, isboss = true } } },
  },
  Weapons = { [1] = { name = 'weapon_pistol', label = 'Pistol', ammotype = 'AMMO_PISTOL' } },
}

local function mkJob(name, grade)
  local j, g = SHARED.Jobs[name], SHARED.Jobs[name].grades[tostring(grade)]
  return { name = name, label = j.label, onduty = true, grade = { name = g.name, level = tonumber(grade), payment = g.payment, isboss = g.isboss or false } }
end

PERMS = { [1] = { admin = true }, [2] = {} }
PLAYERS = {}
local function mkPlayer(src, cid)
  local pd = { source = src, citizenid = cid, license = 'license:' .. cid,
               money = { cash = 100, bank = 500 }, charinfo = { firstname = 'Ann', lastname = 'Lee', gender = 1, birthdate = '1990-01-01' },
               metadata = {}, job = mkJob('unemployed', 0), items = {}, position = { x = 1.0, y = 2.0, z = 3.0, w = 4.0 } }
  local F = {}
  function F.SetJob(name, grade)
    if not SHARED.Jobs[name] then return false end
    pd.job = mkJob(name, grade) TriggerEvent('UQCore:Server:OnPlayerUpdated', src, 'job', pd.job) return true
  end
  function F.SetJobDuty(d) pd.job.onduty = d end
  function F.SetMetaData(k, v) pd.metadata[k] = v end
  function F.SetPlayerData(k, v) pd[k] = v end
  function F.AddMoney(t, a, r) if pd.money[t] == nil then return false end pd.money[t] = pd.money[t] + a TriggerEvent('UQCore:Server:OnMoneyChange', src, t, a, 'add', r) return true end
  function F.RemoveMoney(t, a, r) if pd.money[t] == nil or pd.money[t] < a then return false end pd.money[t] = pd.money[t] - a return true end
  function F.SetMoney(t, a) if pd.money[t] == nil then return false end pd.money[t] = a return true end
  PLAYERS[src] = { PlayerData = pd, Functions = F }
end
mkPlayer(1, 'ABC12345'); mkPlayer(2, 'DEF67890')

local function deep(v) if type(v) ~= 'table' then return v end local o = {} for k, x in pairs(v) do o[k] = deep(x) end return o end
local function iface(p) if not p then return nil end local f = {} for k, v in pairs(p.Functions) do f[k] = v end return { PlayerData = deep(p.PlayerData), Functions = f } end

UQ = {}
function UQ:GetPlayer(s) return iface(PLAYERS[tonumber(s)]) end
function UQ:GetUQPlayers() local o = {} for s, p in pairs(PLAYERS) do o[s] = iface(p) end return o end
function UQ:GetShared(ns) return deep(SHARED[ns]) end
function UQ:HasPermission(s, p) return PERMS[s] and PERMS[s][p] or false end
function UQ:AddPermission(s, p) PERMS[s][p] = true end
function UQ:RemovePermission(s, p) PERMS[s][p] = nil end
function UQ:CreateUseableItem(n, cb) USABLE = USABLE or {} USABLE[n] = cb end
function UQ:GetIdentifier(s) return 'license:' .. PLAYERS[s].PlayerData.citizenid end
function UQ:GetCoreVersion() return '1.3.0' end
function UQ:GetCoreObject() return { Player = { Save = function(s) SAVED = s end } } end

INV = {}
function INV:AddItem(src, name, amount, slot, info)
  local items = PLAYERS[src].PlayerData.items
  local def = SHARED.Items[name]
  if not def then return false end
  for _, it in pairs(items) do if it.name == name and def.type ~= 'weapon' then it.amount = it.amount + amount return true end end
  items[#items + 1] = { name = name, amount = amount, label = def.label, weight = def.weight, type = def.type, info = info or {}, slot = #items + 1 }
  return true
end
function INV:RemoveItem(src, name, amount)
  local items = PLAYERS[src].PlayerData.items
  for k, it in pairs(items) do
    if it.name == name then it.amount = it.amount - amount if it.amount <= 0 then items[k] = nil end return true end
  end
  return false
end
function INV:CanAddItem(src, name, amount) return SHARED.Items[name] ~= nil and amount < 100 end

exports = setmetatable({}, {
  __call = function(_, name, fn) EXPORTED[name] = fn end,
  __index = function(_, res)
    if res == 'uq-core' then return UQ end
    if res == 'uq-inventory' then return INV end
    return {}
  end })

function GetResourceState() return 'started' end
function AddEventHandler(n, f) handlers[n] = handlers[n] or {} table.insert(handlers[n], f) end
function RegisterNetEvent(n, f) if f then AddEventHandler(n, f) end end
function TriggerEvent(n, ...) LOG.server[#LOG.server + 1] = n for _, f in ipairs(handlers[n] or {}) do f(...) end end
function TriggerClientEvent(n, src, ...) LOG.client[#LOG.client + 1] = n CLIENT_ARGS[n] = { ... } end
function RegisterCommand(n, f) COMMANDS[n] = f end
function CreateThread() end
function Wait() end
function GetGameTimer() return 0 end
function GetPlayerPed() return 0 end
function GetPlayers() return { '1', '2' } end
function DropPlayer(s, r) KICKED = r end
function joaat(s) return 1 end
function IsDuplicityVersion() return true end
function vector3(x, y, z) return { x = x, y = y, z = z } end
function has(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end
'''
lua.execute(prelude)
for rel in ('config.lua', 'shared/main.lua', 'server/main.lua'):
    lua.execute(open(os.path.join(BRIDGE, rel), encoding='utf-8').read())

ok = fail = 0
def check(name, cond, extra=''):
    global ok, fail
    if cond:
        ok += 1
    else:
        fail += 1
        print(f'FAIL: {name} {extra}')

def ev(code):
    return lua.eval(code)

# shared object / jobs / items
check('getSharedObject exported', ev("EXPORTED.getSharedObject ~= nil"))
lua.execute("TriggerEvent('esx:getSharedObject', function(o) GOT = o end)")
check('legacy esx:getSharedObject event', ev("GOT == ESX"))
check('job boss grade key', ev("ESX.Jobs.police.grades['2'].name") == 'boss')
check('job grade salary', ev("ESX.Jobs.police.grades['0'].salary") == 50)
check('DoesJobExist', ev("ESX.DoesJobExist('police', 2) and not ESX.DoesJobExist('police', 9) and not ESX.DoesJobExist('nojob')"))
check('item weight scaled', ev("ESX.Items.sandwich.weight") == 0.2)
check('GetItemLabel', ev("ESX.GetItemLabel('water_bottle')") == 'Water')

# login flow
lua.execute("TriggerEvent('UQCore:Server:PlayerLoaded', PLAYERS[1])")
check('black_money added on login', ev("PLAYERS[1].PlayerData.money.black_money") == 0)
check('esx:playerLoaded server event', ev("has(LOG.server, 'esx:playerLoaded')"))
check('esx:playerLoaded client event', ev("has(LOG.client, 'esx:playerLoaded')"))
check('client payload has accounts', ev("#CLIENT_ARGS['esx:playerLoaded'][1].accounts") == 3)
check('first login is new', ev("CLIENT_ARGS['esx:playerLoaded'][2]") is True)
check('esx_loaded stored', ev("PLAYERS[1].PlayerData.metadata.esx_loaded") is True)

# xPlayer basics
check('identifier is citizenid', ev("ESX.GetPlayerFromId(1).identifier") == 'ABC12345')
check('unknown player nil', ev("ESX.GetPlayerFromId(99)") is None)
check('GetPlayerFromIdentifier', ev("ESX.GetPlayerFromIdentifier('DEF67890').source") == 2)
check('name from charinfo', ev("ESX.GetPlayerFromId(1).getName()") == 'Ann Lee')
check('identity variables', ev("ESX.GetPlayerFromId(1).get('firstName')") == 'Ann' and ev("ESX.GetPlayerFromId(1).variables.sex") == 'f')
check('set/get variable', ev("(function() local x = ESX.GetPlayerFromId(1) x.set('k', 5) return ESX.GetPlayerFromId(1).get('k') end)()") == 5)
check('job default', ev("ESX.GetPlayerFromId(1).job.name") == 'unemployed')
check('group via permission', ev("ESX.GetPlayerFromId(1).getGroup()") == 'admin' and ev("ESX.GetPlayerFromId(2).getGroup()") == 'user')
check('setGroup', ev("(function() ESX.GetPlayerFromId(2).setGroup('superadmin') return ESX.GetPlayerFromId(2).getGroup() end)()") == 'superadmin')
check('GetPlayers', ev("#ESX.GetPlayers()") == 2)

# money
check('getMoney', ev("ESX.GetPlayerFromId(1).getMoney()") == 100)
lua.execute("ESX.GetPlayerFromId(1).addMoney(50)")
check('addMoney', ev("PLAYERS[1].PlayerData.money.cash") == 150)
lua.execute("ESX.GetPlayerFromId(1).removeMoney(30)")
check('removeMoney', ev("PLAYERS[1].PlayerData.money.cash") == 120)
lua.execute("ESX.GetPlayerFromId(1).addAccountMoney('black_money', 700)")
check('black_money account', ev("ESX.GetPlayerFromId(1).getAccount('black_money').money") == 700)
check('bank account', ev("ESX.GetPlayerFromId(1).getAccount('bank').money") == 500)
check('minimal accounts map', ev("ESX.GetPlayerFromId(1).getAccounts(true).bank") == 500)
check('unknown account nil', ev("ESX.GetPlayerFromId(1).getAccount('nope')") is None)
check('esx:setAccountMoney forwarded', ev("has(LOG.client, 'esx:setAccountMoney') and CLIENT_ARGS['esx:setAccountMoney'][1].name") == 'black_money')
check('cannot remove more than owned', ev("ESX.GetPlayerFromId(1).removeAccountMoney('bank', 99999)") is False)

# job change + events
lua.execute("LOG.server = {} LOG.client = {} ESX.GetPlayerFromId(1).setJob('police', 2)")
check('setJob applied', ev("PLAYERS[1].PlayerData.job.name") == 'police')
check('esx:setJob server+client', ev("has(LOG.server, 'esx:setJob') and has(LOG.client, 'esx:setJob')"))
check('setJob boss grade_name', ev("ESX.GetPlayerFromId(1).job.grade_name") == 'boss')
check('setJob lastJob', ev("CLIENT_ARGS['esx:setJob'][2].name") == 'unemployed')
lua.execute("LOG.server = {} ESX.GetPlayerFromId(1).setJob('nojob', 0)")
check('setJob unknown job ignored', ev("PLAYERS[1].PlayerData.job.name") == 'police' and ev("not has(LOG.server, 'esx:setJob')"))
check('GetExtendedPlayers job', ev("#ESX.GetExtendedPlayers('job', 'police')") == 1)

# inventory
check('addInventoryItem', ev("ESX.GetPlayerFromId(1).addInventoryItem('sandwich', 2)") is True)
check('getInventoryItem count', ev("ESX.GetPlayerFromId(1).getInventoryItem('sandwich').count") == 2)
check('getInventoryItem empty item', ev("ESX.GetPlayerFromId(1).getInventoryItem('water_bottle').count") == 0)
check('unknown item nil', ev("ESX.GetPlayerFromId(1).getInventoryItem('nope')") is None)
check('inventory event', ev("has(LOG.client, 'esx:addInventoryItem')"))
check('removeInventoryItem', ev("ESX.GetPlayerFromId(1).removeInventoryItem('sandwich', 1)") is True and ev("ESX.GetPlayerFromId(1).getInventoryItem('sandwich').count") == 1)
check('cannot remove more than owned', ev("ESX.GetPlayerFromId(1).removeInventoryItem('sandwich', 5)") is False)
check('setInventoryItem', ev("(function() local x = ESX.GetPlayerFromId(1) x.setInventoryItem('sandwich', 4) return x.getInventoryItem('sandwich').count end)()") == 4)
check('getInventory minimal', ev("ESX.GetPlayerFromId(1).getInventory(true).sandwich") == 4)
check('weight scaled', abs(ev("ESX.GetPlayerFromId(1).getWeight()") - 0.8) < 1e-9)
check('canCarryItem', ev("ESX.GetPlayerFromId(1).canCarryItem('sandwich', 1)") is True)
check('maxWeight', ev("ESX.GetPlayerFromId(1).getMaxWeight()") == 120)

# weapons
check('addWeapon', ev("ESX.GetPlayerFromId(1).addWeapon('WEAPON_PISTOL', 12)") is True)
check('hasWeapon uppercase', ev("ESX.GetPlayerFromId(1).hasWeapon('WEAPON_PISTOL')") is True)
check('loadout ammo', ev("ESX.GetPlayerFromId(1).getLoadout()[1].ammo") == 12 and ev("ESX.GetPlayerFromId(1).getLoadout()[1].name") == 'WEAPON_PISTOL')
check('weapon not in inventory list', ev("ESX.GetPlayerFromId(1).getInventory(true).weapon_pistol") is None)
check('removeWeapon', ev("(function() local x = ESX.GetPlayerFromId(1) x.removeWeapon('WEAPON_PISTOL') return x.hasWeapon('WEAPON_PISTOL') end)()") is False)

# usable items, callbacks, commands
lua.execute("ESX.RegisterUsableItem('sandwich', function(src, name, data) USED = { src, name } end)")
lua.execute("USABLE.sandwich(1, { name = 'sandwich', info = {} })")
check('usable item callback', ev("USED[1]") == 1 and ev("USED[2]") == 'sandwich')
lua.execute("ESX.RegisterServerCallback('test:cb', function(src, cb, a, b) cb(a + b, src) end)")
lua.execute("source = 1 TriggerEvent('esx:triggerServerCallback', 'test:cb', 7, 'res', 2, 3)")
check('server callback reply', ev("has(LOG.client, 'esx:serverCallback') and CLIENT_ARGS['esx:serverCallback'][3]") == 5)
lua.execute("""ESX.RegisterCommand('givem', 'admin', function(xPlayer, args, showError)
  GAVE = { xPlayer.source, args.playerId.source, args.amount } end, true,
  { help = 'x', arguments = { { name = 'playerId', type = 'player' }, { name = 'amount', type = 'number' } } })""")
lua.execute("COMMANDS.givem(1, { '2', '50' })")
check('command parses player + number', ev("GAVE[1]") == 1 and ev("GAVE[2]") == 2 and ev("GAVE[3]") == 50)
lua.execute("GAVE = nil COMMANDS.givem(2, { '1', '5' })")
check('command rank check (superadmin ok)', ev("GAVE ~= nil"))
lua.execute("GAVE = nil PERMS[2] = {} COMMANDS.givem(2, { '1', '5' })")
check('command rank check (user denied)', ev("GAVE == nil"))
lua.execute("GAVE = nil COMMANDS.givem(1, { 'x', '5' })")
check('command bad arg rejected', ev("GAVE == nil"))

# logout cleanup
lua.execute("LOG.server = {} TriggerEvent('UQCore:Server:OnPlayerUnload', 1)")
check('logout event', ev("has(LOG.server, 'esx:playerLogout')"))

print(f'\n{ok} passed, {fail} failed')
sys.exit(1 if fail else 0)
