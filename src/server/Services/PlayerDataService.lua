--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("OutlandConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local Store = DataStoreService:GetDataStore(Config.DataStoreName)

type Profile = {
  version: number, cash: number, bank: number, experience: number, reputation: number,
  job: string, inventory: { [string]: number }, ownedVehicles: { string },
  ownedProperties: { string }, createdAt: number, lastSeen: number,
  character: { id: string, firstName: string, lastName: string, skinTone: number, outfit: number, createdAt: number }?,
  transactions: { any }?, vehicleFuel: { [string]: number }?,
  legalRecords: { any }?, jailUntil: number?, medicalDowned: boolean?, medicalInjuries: number?, medicalRecords: { any }?, policeRank: string?, institutionApproved: boolean?,
}

local profiles: { [number]: Profile } = {}
local saving: { [number]: boolean } = {}
local Service = {}

local function defaultProfile(): Profile
  local now = os.time()
  return { version = Config.DataVersion, cash = 500, bank = 0, experience = 0, reputation = 0,
    job = Constants.DefaultJob, inventory = {}, ownedVehicles = {}, ownedProperties = {}, createdAt = now, lastSeen = now, vehicleFuel = {}, legalRecords = {}, jailUntil = 0, medicalDowned = false, medicalInjuries = 0, medicalRecords = {}, policeRank = "Sem patente", institutionApproved = false }
end

local function normalizeTransactions(value: any): { any }
  local normalized = {}
  if typeof(value) ~= "table" then return normalized end
  for _, entry in value do
    if typeof(entry) == "table" and typeof(entry.kind) == "string"
      and typeof(entry.amount) == "number" and entry.amount >= 0
      and typeof(entry.detail) == "string" and typeof(entry.at) == "number" then
      table.insert(normalized, { kind = string.sub(entry.kind, 1, 24), amount = entry.amount,
        detail = string.sub(entry.detail, 1, 100), at = entry.at })
    end
  end
  while #normalized > 30 do table.remove(normalized) end
  return normalized
end

local function valid(value: any): boolean
  return typeof(value) == "table" and typeof(value.version) == "number"
    and typeof(value.cash) == "number" and value.cash >= 0
    and typeof(value.bank) == "number" and value.bank >= 0
    and typeof(value.experience) == "number" and typeof(value.reputation) == "number"
    and typeof(value.job) == "string" and typeof(value.inventory) == "table"
    and typeof(value.ownedVehicles) == "table" and typeof(value.ownedProperties) == "table"
    and (function() for _, id in value.ownedVehicles do if typeof(id) ~= "string" then return false end end; return true end)()
    and (function() for _, id in value.ownedProperties do if typeof(id) ~= "string" then return false end end; return true end)()
    and typeof(value.createdAt) == "number"
    and typeof(value.lastSeen) == "number"
    and (function()
      for id, amount in value.inventory do
        if typeof(id) ~= "string" or typeof(amount) ~= "number" or amount < 0 or amount % 1 ~= 0 then return false end
      end
      return true
    end)()
    and (value.policeRank == nil or typeof(value.policeRank) == "string")
    and (value.institutionApproved == nil or typeof(value.institutionApproved) == "boolean")
    and (value.jailUntil == nil or (typeof(value.jailUntil) == "number" and value.jailUntil >= 0))
    and (value.medicalDowned == nil or typeof(value.medicalDowned) == "boolean")
    and (value.medicalInjuries == nil or (typeof(value.medicalInjuries) == "number" and value.medicalInjuries >= 0 and value.medicalInjuries <= 100))
    and (value.medicalRecords == nil or (typeof(value.medicalRecords) == "table" and (function() for _, entry in value.medicalRecords do if typeof(entry) ~= "table" or typeof(entry.kind) ~= "string" or typeof(entry.detail) ~= "string" or typeof(entry.at) ~= "number" then return false end end; return true end)()))
    and (value.legalRecords == nil or (typeof(value.legalRecords) == "table" and (function() for _, entry in value.legalRecords do if typeof(entry) ~= "table" or typeof(entry.kind) ~= "string" or typeof(entry.detail) ~= "string" or typeof(entry.at) ~= "number" then return false end end; return true end)()))
    and (value.vehicleFuel == nil or (typeof(value.vehicleFuel) == "table" and (function() for id, amount in value.vehicleFuel do if typeof(id) ~= "string" or typeof(amount) ~= "number" or amount < 0 or amount > 100 then return false end end; return true end)()))
    and (value.character == nil or (typeof(value.character) == "table" and typeof(value.character.id) == "string"
      and typeof(value.character.firstName) == "string" and typeof(value.character.lastName) == "string"
      and typeof(value.character.skinTone) == "number" and typeof(value.character.outfit) == "number"))
end

local function publish(player: Player, profile: Profile)
  player:SetAttribute(Constants.Attributes.Cash, profile.cash)
  player:SetAttribute(Constants.Attributes.Bank, profile.bank)
  player:SetAttribute(Constants.Attributes.Job, profile.job)
  player:SetAttribute(Constants.Attributes.ProfileLoaded, true)
end

function Service.GetProfile(player: Player): Profile?
  return profiles[player.UserId]
end

function Service.Load(player: Player): boolean
  local key = "player_" .. tostring(player.UserId)
  for attempt = 1, Config.Persistence.MaxRetries do
    local ok, result = pcall(function() return Store:GetAsync(key) end)
    if ok then
      local profile: Profile
      if result == nil then
        profile = defaultProfile()
      elseif valid(result) then
        profile = result :: Profile
        profile.version = Config.DataVersion
      else
        warn("[OUTLAND][DATA] Perfil inválido; dados preservados para", player.UserId)
        return false
      end
      if player.Parent ~= Players then return false end
      profile.transactions = normalizeTransactions(profile.transactions)
      profile.vehicleFuel = if typeof(profile.vehicleFuel) == "table" then profile.vehicleFuel else {}
      profile.legalRecords = if typeof(profile.legalRecords) == "table" then profile.legalRecords else {}
      profile.jailUntil = if typeof(profile.jailUntil) == "number" then profile.jailUntil else 0
      profile.medicalDowned = profile.medicalDowned == true
      profile.medicalInjuries = if typeof(profile.medicalInjuries) == "number" then math.clamp(profile.medicalInjuries, 0, 100) else 0
      profile.medicalRecords = if typeof(profile.medicalRecords) == "table" then profile.medicalRecords else {}
      profile.policeRank = if typeof(profile.policeRank) == "string" then profile.policeRank else "Sem patente"
      profile.institutionApproved = profile.institutionApproved == true
      profile.lastSeen = os.time()
      profiles[player.UserId] = profile
      publish(player, profile)
      return true
    end
    warn(string.format("[OUTLAND][DATA] Load %s tentativa %d: %s", player.Name, attempt, tostring(result)))
    if attempt < Config.Persistence.MaxRetries then task.wait(Config.Persistence.RetryDelaySeconds * attempt) end
  end
  return false
end

function Service.Save(player: Player): boolean
  local profile = profiles[player.UserId]
  if profile == nil then return false end
  if saving[player.UserId] then return false end
  saving[player.UserId] = true
  profile.lastSeen = os.time()
  local key = "player_" .. tostring(player.UserId)
  local saved = false
  for attempt = 1, Config.Persistence.MaxRetries do
    local ok, err = pcall(function()
      Store:UpdateAsync(key, function(_old)
        return profile
      end)
    end)
    if ok then saved = true; break end
    warn(string.format("[OUTLAND][DATA] Save %s tentativa %d: %s", player.Name, attempt, tostring(err)))
    if attempt < Config.Persistence.MaxRetries then task.wait(Config.Persistence.RetryDelaySeconds * attempt) end
  end
  saving[player.UserId] = nil
  return saved
end

function Service.Release(player: Player)
  profiles[player.UserId] = nil
  saving[player.UserId] = nil
end

return Service
