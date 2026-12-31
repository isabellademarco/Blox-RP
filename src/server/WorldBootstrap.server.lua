--!strict
-- Este Script fica diretamente em ServerScriptService.Server para iniciar
-- antes/de forma independente dos serviços de gameplay.
local Workspace = game:GetService("Workspace")

local function createSafetyWorld()
  local existing = Workspace:FindFirstChild("OUTLAND_SafetyWorld")
  if existing then return end

  local model = Instance.new("Model")
  model.Name = "OUTLAND_SafetyWorld"
  model.Parent = Workspace

  local ground = Instance.new("Part")
  ground.Name = "Piso de segurança"
  ground.Size = Vector3.new(900, 4, 900)
  ground.Position = Vector3.new(0, -2, 0)
  ground.Anchored = true
  ground.Material = Enum.Material.Grass
  ground.Color = Color3.fromRGB(78, 100, 69)
  ground.Parent = model

  local spawn = Instance.new("SpawnLocation")
  spawn.Name = "Spawn de segurança"
  spawn.Size = Vector3.new(12, 1, 12)
  spawn.Position = Vector3.new(0, 1, 0)
  spawn.Anchored = true
  spawn.Neutral = true
  spawn.Duration = 0
  spawn.Parent = model

  warn("[OUTLAND][WORLD] Mapa de segurança criado; a cidade completa não carregou.")
end

local function buildWorld()
  local worldFolder = script.Parent:WaitForChild("World", 30)
  if not worldFolder then
    error("Pasta Server.World não foi encontrada em ServerScriptService.")
  end

  local builderModule = worldFolder:WaitForChild("CityBuilder", 30)
  if not builderModule then
    error("Módulo Server.World.CityBuilder não foi encontrado.")
  end

  local CityBuilder = require(builderModule)
  local world = CityBuilder.Build()
  if typeof(world) ~= "Instance" or not world:IsA("Model") then
    error("CityBuilder.Build não retornou um Model válido.")
  end

  local safety = Workspace:FindFirstChild("OUTLAND_SafetyWorld")
  if safety then safety:Destroy() end
  print("[OUTLAND][WORLD] Cidade carregada: " .. world:GetFullName())
end

local ok, err = xpcall(buildWorld, debug.traceback)
if not ok then
  warn("[OUTLAND][WORLD][FATAL] Falha ao construir a cidade:\n" .. tostring(err))
  createSafetyWorld()
end
