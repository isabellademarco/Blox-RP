--!strict
-- Builds the playable world independently from the gameplay service bootstrap.
-- A failure in an unrelated service must never leave players without a map.

local ServerScriptService = game:GetService("ServerScriptService")
local serverRoot = ServerScriptService:WaitForChild("Server")
local worldFolder = serverRoot:WaitForChild("World")

local ok, result = xpcall(function()
	local CityBuilder = require(worldFolder:WaitForChild("CityBuilder"))
	return CityBuilder.Build()
end, debug.traceback)

if ok then
	print("[OUTLAND][WORLD] Mapa carregado com sucesso:", result:GetFullName())
else
	warn("[OUTLAND][WORLD][FATAL] Não foi possível construir o mapa:\n" .. tostring(result))
end
