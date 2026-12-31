--!strict

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OutlandConfig"))
local player = Players.LocalPlayer

local CameraController = {}
local firstPerson = false

local function applyCameraMode()
  player.CameraMode = if firstPerson then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
  if not firstPerson then
    player.CameraMinZoomDistance = Config.Camera.ThirdPersonZoom
    player.CameraMaxZoomDistance = Config.Movement.CameraMaxZoom
  end
end

function CameraController.Initialize()
  player.CameraMinZoomDistance = Config.Movement.CameraMinZoom
  player.CameraMaxZoomDistance = Config.Movement.CameraMaxZoom
  UserInputService.InputBegan:Connect(function(input, processed)
    if processed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Config.Camera.ToggleKey then
      firstPerson = not firstPerson
      applyCameraMode()
    end
  end)
  player.CharacterAdded:Connect(function() task.defer(applyCameraMode) end)
  applyCameraMode()
end

return CameraController
