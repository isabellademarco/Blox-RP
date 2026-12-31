--!strict

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Controllers = script.Parent:WaitForChild("Controllers")
local CameraController = require(Controllers:WaitForChild("CameraController"))
local MovementController = require(Controllers:WaitForChild("MovementController"))
local CharacterCreationController = require(Controllers:WaitForChild("CharacterCreationController"))
local EconomyController = require(Controllers:WaitForChild("EconomyController"))
local VehicleController = require(Controllers:WaitForChild("VehicleController"))

CameraController.Initialize()
MovementController.Initialize()
EconomyController.Initialize()
VehicleController.Initialize()
if player:GetAttribute("CharacterId") == nil then
  CharacterCreationController.Initialize()
end
print("[OUTLAND] Cliente inicializado para", Players.LocalPlayer.Name)
