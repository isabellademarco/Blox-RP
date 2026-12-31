--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("OutlandConfig"))
local Constants = require(Shared:WaitForChild("Constants"))

local SpawnService = {}

local function configureCharacter(character: Model)
  local humanoid = character:WaitForChild("Humanoid", 10)
  if not humanoid or not humanoid:IsA("Humanoid") then
    warn("[OUTLAND][SPAWN] Personagem sem Humanoid válido:", character:GetFullName())
    return
  end
  humanoid.WalkSpeed = Config.Movement.WalkSpeed
  humanoid.UseJumpPower = true
  humanoid.JumpPower = Config.Movement.JumpPower
  character:SetAttribute(Constants.Attributes.CharacterReady, true)
end

function SpawnService.Initialize()
  Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(configureCharacter)
    if player.Character then task.spawn(configureCharacter, player.Character) end
  end)
  for _, player in Players:GetPlayers() do
    player.CharacterAdded:Connect(configureCharacter)
    if player.Character then task.spawn(configureCharacter, player.Character) end
  end
end

return SpawnService
