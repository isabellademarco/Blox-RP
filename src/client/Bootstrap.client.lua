--!strict

local Players = game:GetService("Players")
local player = Players.LocalPlayer\nlocal Controllers = script.Parent:WaitForChild("Controllers")
local CameraController = require(Controllers:WaitForChild("CameraController"))
local MovementController = require(Controllers:WaitForChild("MovementController"))\nlocal CharacterCreationController = require(Controllers:WaitForChild("CharacterCreationController"))

CameraController.Initialize()
MovementController.Initialize()\nif player:GetAttribute("CharacterId") == nil then\n  CharacterCreationController.Initialize()\nend
print("[OUTLAND] Cliente inicializado para", Players.LocalPlayer.Name)
