--!strict
-- Inicialização isolada: população e trânsito não dependem do Bootstrap principal.
local Workspace = game:GetService("Workspace")
local Services = script.Parent:WaitForChild("Services", 30)
if not Services then
  error("[OUTLAND][POPULATION] Pasta Services não encontrada.")
end

local NPCService = require(Services:WaitForChild("NPCService", 30))
local TrafficService = require(Services:WaitForChild("TrafficService", 30))

local world = Workspace:WaitForChild("OUTLAND_World", 120)
if not world then
  warn("[OUTLAND][POPULATION][FATAL] OUTLAND_World não foi criado; população e trânsito cancelados.")
  return
end

task.spawn(function()
  local ok, err = xpcall(function() NPCService.Initialize() end, debug.traceback)
  if not ok then warn("[OUTLAND][POPULATION][NPC_FATAL] " .. tostring(err)) end
end)

task.spawn(function()
  local ok, err = xpcall(function() TrafficService.Initialize() end, debug.traceback)
  if not ok then warn("[OUTLAND][POPULATION][TRAFFIC_FATAL] " .. tostring(err)) end
end)

print("[OUTLAND][POPULATION] Inicialização independente de pedestres e trânsito iniciada.")
