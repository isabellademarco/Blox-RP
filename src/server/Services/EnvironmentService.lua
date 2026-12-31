--!strict

local Lighting = game:GetService("Lighting")

local EnvironmentService = {}
local started = false

function EnvironmentService.Initialize()
  if started then return end
  started = true

  Lighting.Technology = Enum.Technology.ShadowMap
  Lighting.ClockTime = 16.8
  Lighting.Brightness = 2.2
  Lighting.ExposureCompensation = 0.05
  Lighting.Ambient = Color3.fromRGB(104, 105, 102)
  Lighting.OutdoorAmbient = Color3.fromRGB(145, 146, 137)
  Lighting.EnvironmentDiffuseScale = 0.45
  Lighting.EnvironmentSpecularScale = 0.35
  Lighting.GlobalShadows = true
  Lighting.FogColor = Color3.fromRGB(174, 174, 163)
  Lighting.FogStart = 450
  Lighting.FogEnd = 1800

  local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
  atmosphere.Name = "OUTLAND_Atmosphere"
  atmosphere.Density = 0.24
  atmosphere.Offset = 0.08
  atmosphere.Color = Color3.fromRGB(204, 199, 181)
  atmosphere.Decay = Color3.fromRGB(104, 111, 105)
  atmosphere.Glare = 0.08
  atmosphere.Haze = 1.1
  atmosphere.Parent = Lighting

  task.spawn(function()
    while started do
      task.wait(5)
      Lighting.ClockTime = (Lighting.ClockTime + 0.05) % 24
    end
  end)

  print("[OUTLAND][ENV] Iluminação e ciclo de dia/noite inicializados.")
end

return EnvironmentService
