--!strict

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OutlandConfig"))
local player = Players.LocalPlayer

local MovementController = {}
local sprinting = false
local crouching = false
local humanoid: Humanoid? = nil

local function updateSpeed()
  if humanoid == nil then return end
  if crouching then
    humanoid.WalkSpeed = Config.Movement.CrouchSpeed
  elseif sprinting then
    humanoid.WalkSpeed = Config.Movement.SprintSpeed
  else
    humanoid.WalkSpeed = Config.Movement.WalkSpeed
  end
end

local function bindCharacter(character: Model)
  humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
  sprinting = false
  crouching = false
  updateSpeed()
end

function MovementController.Initialize()
  player.CharacterAdded:Connect(bindCharacter)
  if player.Character then task.spawn(bindCharacter, player.Character) end
  UserInputService.InputBegan:Connect(function(input, processed)
    if processed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.LeftShift then
      sprinting = true
      updateSpeed()
    elseif input.KeyCode == Enum.KeyCode.C then
      crouching = not crouching
      if crouching then sprinting = false end
      updateSpeed()
    end
  end)
  UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift then sprinting = false; updateSpeed() end
  end)
end

return MovementController
