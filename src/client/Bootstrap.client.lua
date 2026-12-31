--!strict

local Players = game:GetService("Players")
local Controllers = script.Parent:WaitForChild("Controllers")
local CameraController = require(Controllers:WaitForChild("CameraController"))
local MovementController = require(Controllers:WaitForChild("MovementController"))

CameraController.Initialize()
MovementController.Initialize()
print("[OUTLAND] Cliente inicializado para", Players.LocalPlayer.Name)
