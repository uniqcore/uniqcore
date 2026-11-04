"""Scripted test of the qbx_core bridge against a mocked uq-core.

    pip install lupa
    python tools/test-qbx-bridge.py
"""
import os
import re
import sys
from lupa import LuaRuntime

BRIDGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'resources', '[uq]', 'qbx_core')

lua = LuaRuntime(unpack_returned_tuples=True)

def load(path):
    s = open(path).read()
    s = re.sub(r'(\S+)\s*\+=\s*', lambda m: f'{m.group(1)} = {m.group(1)} + ', s)
    return s

prelude = r'''
local events, tevents, cevents = {}, {}, {}
Q = {}                       -- qbx exports registered by the bridge
LOG = { server = {}, client = {} }

table.type = function(t)
  if next(t) == nil then return 'array' end
  local n = 0 for _ in pairs(t) do n = n + 1 end
  for i = 1, n do if t[i] == nil then return 'hash' end end
  return 'array'
end

local function enc(v)
  local t = type(v)
  if t == 'table' then
    local keys = {} for k in pairs(v) do keys[#keys+1] = tostring(k) end table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts+1] = k .. '=' .. enc(v[k] ~= nil and v[k] or v[tonumber(k)]) end
    return '{' .. table.concat(parts, ',') .. '}'
  end
  return tostring(v)
end
json = { encode = enc, decode = function(s) return s end }

-- ---- fake uq-core -----------------------------------------------------------
SHARED = {
  Jobs = {
    unemployed = { label = 'Civilian', defaultDuty = true, grades = { ['0'] = { name = 'Freelancer', payment = 10 } } },
    police = { label = 'LSPD', type = 'leo', defaultDuty = true, grades = {
      ['0'] = { name = 'Recruit', payment = 50 }, ['1'] = { name = 'Officer', payment = 75 },
      ['2'] = { name = 'Chief', payment = 150, isboss = true } } },
    ambulance = { label = 'EMS', type = 'ems', defaultDuty = true, grades = { ['0'] = { name = 'Medic', payment = 60 } } },
  },
  Gangs = {
    none = { label = 'No Gang', grades = { ['0'] = { name = 'Unaffiliated' } } },
    ballas = { label = 'Ballas', grades = { ['0'] = { name = 'Recruit' }, ['1'] = { name = 'Boss', isboss = true } } },
  },
}

local function mkJob(name, grade)
  local j, g = SHARED.Jobs[name], SHARED.Jobs[name].grades[tostring(grade)]
  return { name = name, label = j.label, onduty = true, type = j.type or 'none', isboss = g.isboss or false,
           grade = { name = g.name, level = tonumber(grade), payment = g.payment, isboss = g.isboss or false } }
end
local function mkGang(name, grade)
  local j, g = SHARED.Gangs[name], SHARED.Gangs[name].grades[tostring(grade)]
  return { name = name, label = j.label, isboss = g.isboss or false, grade = { name = g.name, level = tonumber(grade), isboss = g.isboss or false } }
end

PLAYERS = {}
local function mkPlayer(src, cid)
  local pd = { source = src, citizenid = cid, license = 'license:' .. cid, cid = 1,
               money = { cash = 100, bank = 500 }, charinfo = { firstname = 'A', lastname = 'B', phone = '555' .. src },
               metadata = { hunger = 100 }, job = mkJob('unemployed', 0), gang = mkGang('none', 0) }
  local F = {}
  function F.SetJob(name, grade)
    if not SHARED.Jobs[name] then return false end
    pd.job = mkJob(name, grade) ; TriggerEvent('UQCore:Server:OnPlayerUpdated', src, 'job', pd.job) return true
  end
  function F.SetGang(name, grade)
    if not SHARED.Gangs[name] then return false end
    pd.gang = mkGang(name, grade) ; TriggerEvent('UQCore:Server:OnPlayerUpdated', src, 'gang', pd.gang) return true
  end
  function F.SetMetaData(k, v) pd.metadata[k] = v TriggerEvent('UQCore:Server:OnPlayerUpdated', src, 'metadata', pd.metadata) end
  function F.GetMetaData(k) return pd.metadata[k] end
  function F.AddMoney(t, a) if pd.money[t] == nil then return false end pd.money[t] = pd.money[t] + a return true end
  function F.RemoveMoney(t, a) pd.money[t] = pd.money[t] - a return true end
  function F.SetMoney(t, a) pd.money[t] = a return true end
  function F.GetMoney(t) return pd.money[t] end
  function F.SetJobDuty(d) pd.job.onduty = d end
  function F.SetPlayerData(k, v) pd[k] = v end
  function F.UpdatePlayerData() end
  PLAYERS[src] = { PlayerData = pd, Functions = F }
  return PLAYERS[src]
end
mkPlayer(1, 'ABC123'); mkPlayer(2, 'DEF456')

-- interface = shallow copy (like uq-core buildInterface; PlayerData snapshot would be a copy cross-resource)
local function deep(v) if type(v) ~= 'table' then return v end local o = {} for k, x in pairs(v) do o[k] = deep(x) end return o end
local function iface(p)
  if not p then return nil end
  local f = {} for k, v in pairs(p.Functions) do f[k] = v end
  return { PlayerData = deep(p.PlayerData), Functions = f }
end

UQ = {}
function UQ:GetPlayer(src) return iface(PLAYERS[tonumber(src)]) end
function UQ:GetPlayerByCitizenId(cid) for _, p in pairs(PLAYERS) do if p.PlayerData.citizenid == cid then return iface(p) end end end
function UQ:GetPlayerByPhone(n) for _, p in pairs(PLAYERS) do if p.PlayerData.charinfo.phone == n then return iface(p) end end end
function UQ:GetUQPlayers() local o = {} for s, p in pairs(PLAYERS) do o[s] = iface(p) end return o end
function UQ:GetShared(ns, item) local n = SHARED[ns] return item and n[item] or n end
function UQ:GetCoreVersion() return '1.3.0' end
function UQ:GetCoreObject(f) return { Player = { Login = function() return true end, Logout = function() end, CreatePlayer = function(d) return nil end,
  Save = function() end, SaveOffline = function() end, ForceDeleteCharacter = function() end, CreateCitizenId = function() return 'NEW123' end },
  Config = { Server = { Whitelist = false }, Money = { DontAllowMinus = { 'cash' }, MinusLimit = -5000 } }, Functions = {} } end
function UQ:AddJob(name, job) if SHARED.Jobs[name] then return false, 'job_exists' end SHARED.Jobs[name] = job TriggerEvent('UQCore:Server:UpdateObject') return true, 'success' end
function UQ:GetPlayersByJob(job, duty) local l, c = {}, 0 for s, p in pairs(PLAYERS) do if p.PlayerData.job.name == job and (not duty or p.PlayerData.job.onduty) then l[#l+1] = s c = c + 1 end end return l, c end

DB = { ABC999 = { citizenid = 'ABC999', money = { cash = 50, bank = 10 }, charinfo = {}, metadata = {}, job = false, gang = false } }
MySQL = { single = { await = function(q, a) return DB[a[1]] end }, update = { await = function(q, a) DB[a[6]].saved = true end },
          query = { await = function() return {} end } }

exports = setmetatable({}, {
  __call = function(_, name, fn) Q[name] = fn end,
  __index = function(_, res)
    if res == 'uq-core' then return UQ end
    return setmetatable({}, { __index = function(_, name) return function(_, ...) return Q[name](...) end end })
  end })

local handlers = {}
function AddEventHandler(n, f) handlers[n] = handlers[n] or {} table.insert(handlers[n], f) end
function RegisterNetEvent(n, f) if f then AddEventHandler(n, f) end end
function TriggerEvent(n, ...) LOG.server[#LOG.server+1] = n for _, f in ipairs(handlers[n] or {}) do f(...) end end
function TriggerClientEvent(n, src, ...) LOG.client[#LOG.client+1] = n end
function GetPlayers() return { '1', '2' } end
function GetPlayerIdentifiers(s) return { 'license:' .. PLAYERS[tonumber(s)].PlayerData.citizenid } end
function IsPrincipalAceAllowed() return true end
function GetGameTimer() return 0 end
'''
lua.execute(prelude)
lua.execute(load(os.path.join(BRIDGE, 'shared', 'groups.lua')))
lua.execute(load(os.path.join(BRIDGE, 'server', 'main.lua')))

T = r'''
local B = UQBridge
local results = {}
local function check(name, cond) results[#results+1] = (cond and 'PASS ' or 'FAIL ') .. name end

-- 1) HasPlayerGotGroup variants
local pd = { citizenid = 'X', job = { name = 'police', grade = { level = 2 } }, gang = { name = 'ballas', grade = { level = 1 } },
             metadata = { uq_groups = { jobs = { ambulance = 0 }, gangs = {} } } }
check('string job', B.hasPlayerGotGroup('police', pd))
check('string gang', B.hasPlayerGotGroup('ballas', pd))
check('extra group (meta) HasGroup', B.hasPlayerGotGroup('ambulance', pd))
check('extra group not primary', not B.hasPlayerGotGroup('ambulance', pd, true))
check('array filter', B.hasPlayerGotGroup({ 'nope', 'ambulance' }, pd))
check('hash filter grade ok', B.hasPlayerGotGroup({ police = 2 }, pd))
check('hash filter grade too high', not B.hasPlayerGotGroup({ police = 3 }, pd))
check('citizenid match', B.hasPlayerGotGroup('X', pd))

-- 2) GetPlayer is wrapped like a Qbox player
local p = Q.GetPlayer(1)
check('GetPlayer returns player', p ~= nil and p.PlayerData.citizenid == 'ABC123')
check('PlayerData.jobs present', type(p.PlayerData.jobs) == 'table')
check('job.payment/bankAuth filled', p.PlayerData.job.payment == 10 and p.PlayerData.job.bankAuth == false)
check('GetPlayer by license identifier', Q.GetPlayer('license:DEF456').PlayerData.citizenid == 'DEF456')
check('GetPlayer unknown -> nil', Q.GetPlayer(99) == nil)

-- 3) Player.Functions.SetJob (qbx semantics: (ok, err), integer grade)
local ok = p.Functions.SetJob('police', 1)
check('Functions.SetJob ok', ok == true)
check('primary job set', PLAYERS[1].PlayerData.job.name == 'police' and PLAYERS[1].PlayerData.job.grade.level == 1)
local bad, e = p.Functions.SetJob('doesnotexist', 0)
check('Functions.SetJob invalid -> false, err', bad == false and type(e) == 'table')
local bad2 = p.Functions.SetJob('police', 9)
check('Functions.SetJob invalid grade -> false', bad2 == false)
check('HasGroup export', Q.HasGroup(1, 'police') == true and Q.HasGroup(1, { police = 2 }) == false)
check('HasPrimaryGroup export', Q.HasPrimaryGroup(1, 'police') == true)

-- 4) multi job: add a second job, switch primary, remove
check('AddPlayerToJob', Q.AddPlayerToJob('ABC123', 'ambulance', 0) == true)
check('GetGroups has both', Q.GetGroups(1).police == 1 and Q.GetGroups(1).ambulance == 0)
check('SetPlayerPrimaryJob', Q.SetPlayerPrimaryJob('ABC123', 'ambulance') == true and PLAYERS[1].PlayerData.job.name == 'ambulance')
check('police still held after switching', Q.HasGroup(1, 'police') == true)
check('RemovePlayerFromJob (non-primary)', Q.RemovePlayerFromJob('ABC123', 'police') == true and Q.HasGroup(1, 'police') == false)
check('RemovePlayerFromJob primary -> unemployed', Q.RemovePlayerFromJob('ABC123', 'ambulance') == true and PLAYERS[1].PlayerData.job.name == 'unemployed')
check('cannot add to unemployed', Q.AddPlayerToJob('ABC123', 'unemployed', 0) == false)
check('SetPlayerPrimaryJob not member -> false', Q.SetPlayerPrimaryJob('ABC123', 'police') == false)

-- 5) export SetJob (identifier) replaces old primary
Q.SetJob(2, 'police', 0); Q.SetJob(2, 'ambulance', 0)
check('SetJob replaces old job', Q.HasGroup(2, 'police') == false and Q.HasGroup(2, 'ambulance') == true)
Q.SetGang(2, 'ballas', 1)
check('SetGang', PLAYERS[2].PlayerData.gang.name == 'ballas' and Q.HasGroup(2, { ballas = 1 }) == true)

-- 6) money online + offline
check('AddMoney online', Q.AddMoney(1, 'cash', 50) == true and Q.GetMoney(1, 'cash') == 150)
check('AddMoney offline (citizenid)', Q.AddMoney('ABC999', 'cash', 25) == true and DB.ABC999.saved == true and DB.ABC999.money.cash == 75)
check('RemoveMoney offline cannot go below 0 for cash', Q.RemoveMoney('ABC999', 'cash', 1000) == false)
check('RemoveMoney offline ok', Q.RemoveMoney('ABC999', 'cash', 5) == true and DB.ABC999.money.cash == 70)
check('GetMoney offline', Q.GetMoney('ABC999', 'bank') == 10)
check('AddMoney bad type', Q.AddMoney(1, 'nope', 5) == false)

-- 7) metadata paths
Q.SetMetadata(1, 'phone.background', 'x')
check('SetMetadata nested', Q.GetMetadata(1, 'phone.background') == 'x')
check('GetMetadata flat', Q.GetMetadata(1, 'hunger') == 100)

-- 8) shared data conversion (integer grade keys)
check('GetJob integer grade keys', Q.GetJob('police').grades[2].isboss == true and Q.GetJob('police').grades[2].bankAuth == true)
check('IsGradeBoss', Q.IsGradeBoss('police', 2) == true and Q.IsGradeBoss('police', 0) == false)
check('CreateJob -> cache refreshed', select(1, Q.CreateJob('taxi', { label = 'Taxi', grades = { [0] = { name = 'Driver', payment = 40 } } })) == true and Q.GetJob('taxi') ~= nil and Q.GetJob('taxi').grades[0] ~= nil)

-- 9) misc
local c, list = Q.GetDutyCountJob('ambulance')
check('GetDutyCountJob', c == 1 and list[1] == 2)
check('GetPlayerByPhone', Q.GetPlayerByPhone('5551').PlayerData.citizenid == 'ABC123')
local all = Q.GetQBPlayers()
check('GetQBPlayers wrapped', all[1].PlayerData.jobs ~= nil)
check('GenerateUniqueIdentifier citizenid', Q.GenerateUniqueIdentifier('citizenid') == 'NEW123')

-- 10) events: group + metadata + logout
local before = #LOG.server
TriggerEvent('UQCore:Server:PlayerLoaded', PLAYERS[1])
LOG.server, LOG.client = {}, {}
PLAYERS[1].Functions.SetJob('police', 0)
local sawGroup, sawClientGroup = false, false
for _, n in ipairs(LOG.server) do if n == 'qbx_core:server:onGroupUpdate' then sawGroup = true end end
for _, n in ipairs(LOG.client) do if n == 'qbx_core:client:onGroupUpdate' then sawClientGroup = true end end
check('onGroupUpdate server+client on job change', sawGroup and sawClientGroup)
LOG.server, LOG.client = {}, {}
PLAYERS[1].Functions.SetMetaData('hunger', 50)
local sawMeta, sawClientMeta = false, false
for _, n in ipairs(LOG.server) do if n == 'qbx_core:server:onSetMetaData' then sawMeta = true end end
for _, n in ipairs(LOG.client) do if n == 'qbx_core:client:onSetMetaData' then sawClientMeta = true end end
check('onSetMetaData on change', sawMeta and sawClientMeta)
LOG.server, LOG.client = {}, {}
PLAYERS[1].Functions.SetMetaData('hunger', 50)
local noisy = false
for _, n in ipairs(LOG.server) do if n == 'qbx_core:server:onSetMetaData' then noisy = true end end
check('no onSetMetaData when unchanged', not noisy)
LOG.server, LOG.client = {}, {}
TriggerEvent('UQCore:Server:OnPlayerUnload', 1)
local sawOut = false
for _, n in ipairs(LOG.server) do if n == 'qbx_core:server:playerLoggedOut' then sawOut = true end end
check('playerLoggedOut', sawOut)
return table.concat(results, '\n')
'''
out = lua.execute(T)
print(out)
fails = [l for l in out.split('\n') if l.startswith('FAIL')]
print('\n%d checks, %d failed' % (len(out.split('\n')), len(fails)))
sys.exit(1 if fails else 0)
