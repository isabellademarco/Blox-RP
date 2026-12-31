--!strict

local Players = game:GetService("Players")
local Services = script.Parent:WaitForChild("Services")

local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))
local CharacterService = require(Services:WaitForChild("CharacterService"))
local EconomyService = require(Services:WaitForChild("EconomyService"))
local VehicleService = require(Services:WaitForChild("VehicleService"))
local PoliceJusticeService = require(Services:WaitForChild("PoliceJusticeService"))
local MedicalService = require(Services:WaitForChild("MedicalService"))
local FireRescueService = require(Services:WaitForChild("FireRescueService"))
local SpawnService = require(Services:WaitForChild("SpawnService"))
local NPCService = require(Services:WaitForChild("NPCService"))
local TrafficService = require(Services:WaitForChild("TrafficService"))
local EnvironmentService = require(Services:WaitForChild("EnvironmentService"))

Players.CharacterAutoLoads = false

-- World systems are initialized before any player is allowed to spawn.
EnvironmentService.Initialize()
SpawnService.Initialize()
CharacterService.Initialize()
EconomyService.Initialize()
VehicleService.Initialize()
PoliceJusticeService.Initialize()
MedicalService.Initialize()
FireRescueService.Initialize()
task.spawn(NPCService.Initialize)
task.spawn(TrafficService.Initialize)

local function onPlayerAdded(player: Player)
  if not PlayerDataService.Load(player) then
    player:Kick("Não foi possível carregar seus dados com segurança. Tente novamente.")
    return
  end
  if not CharacterService.HasCharacter(player) then
    local deadline = os.clock() + 180
    while player.Parent == Players and not CharacterService.HasCharacter(player) and os.clock() < deadline do
      task.wait(0.5)
    end
  end
  if player.Parent ~= Players then return end
  if not CharacterService.HasCharacter(player) then
    player:Kick("A criação do personagem expirou. Entre novamente para tentar.")
    return
  end
  player:LoadCharacter()
  print(string.format("[OUTLAND][PLAYER] Perfil carregado: %s (%d)", player.Name, player.UserId))
end

Players.PlayerAdded:Connect(function(player) task.spawn(onPlayerAdded, player) end)
for _, player in Players:GetPlayers() do task.spawn(onPlayerAdded, player) end

Players.PlayerRemoving:Connect(function(player)
  if not PlayerDataService.Save(player) then warn("[OUTLAND][DATA] Falha ao salvar", player.Name) end
  PlayerDataService.Release(player)
end)

task.spawn(function()
  while true do
    task.wait(120)
    for _, player in Players:GetPlayers() do
      task.spawn(function()
        if not PlayerDataService.Save(player) then warn("[OUTLAND][DATA] Salvamento periódico falhou:", player.Name) end
      end)
    end
  end
end)

game:BindToClose(function()
  local pending = 0
  for _, player in Players:GetPlayers() do
    pending += 1
    task.spawn(function()
      PlayerDataService.Save(player)
      pending -= 1
    end)
  end
  local deadline = os.clock() + 25
  while pending > 0 and os.clock() < deadline do task.wait(0.1) end
end)

print("[OUTLAND] Servidor inicializado.")
