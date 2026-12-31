--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controller = {}
local player = Players.LocalPlayer

local function make(className: string, parent: Instance, properties: { [string]: any }): Instance
  local object = Instance.new(className)
  for key, value in properties do (object :: any)[key] = value end
  object.Parent = parent
  return object
end

function Controller.Initialize()
  local remotes = ReplicatedStorage:WaitForChild("OutlandRemotes")
  local remote = remotes:WaitForChild("FireRescueAction") :: RemoteFunction

  local gui = Instance.new("ScreenGui")
  gui.Name = "OutlandEmergencyUI"
  gui.ResetOnSpawn = false
  gui.DisplayOrder = 18
  gui.Parent = player:WaitForChild("PlayerGui")

  local open = make("TextButton", gui, {
    Name = "EmergencyButton",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -22, 1, -112),
    Size = UDim2.fromOffset(190, 42),
    BackgroundColor3 = Color3.fromRGB(133, 56, 42),
    TextColor3 = Color3.fromRGB(255, 248, 240),
    Text = "193  •  Emergências",
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    AutoButtonColor = true,
  }) :: TextButton
  make("UICorner", open, { CornerRadius = UDim.new(0, 8) })

  local panel = make("Frame", gui, {
    Name = "EmergencyPanel",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -22, 1, -164),
    Size = UDim2.fromOffset(330, 290),
    BackgroundColor3 = Color3.fromRGB(24, 29, 32),
    BackgroundTransparency = 0.05,
    Visible = false,
  }) :: Frame
  make("UICorner", panel, { CornerRadius = UDim.new(0, 10) })
  make("UIStroke", panel, { Color = Color3.fromRGB(93, 108, 108), Transparency = 0.45, Thickness = 1 })

  make("TextLabel", panel, {
    Position = UDim2.fromOffset(14, 10),
    Size = UDim2.new(1, -54, 0, 28),
    BackgroundTransparency = 1,
    Text = "CENTRAL DE EMERGÊNCIAS",
    TextColor3 = Color3.fromRGB(236, 239, 232),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
  })
  local close = make("TextButton", panel, {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -8, 0, 8),
    Size = UDim2.fromOffset(30, 28),
    BackgroundColor3 = Color3.fromRGB(65, 53, 49),
    TextColor3 = Color3.new(1, 1, 1),
    Text = "X",
    Font = Enum.Font.GothamBold,
  }) :: TextButton
  make("UICorner", close, { CornerRadius = UDim.new(0, 5) })

  local report = make("TextButton", panel, {
    Position = UDim2.fromOffset(12, 46),
    Size = UDim2.new(1, -24, 0, 38),
    BackgroundColor3 = Color3.fromRGB(143, 69, 49),
    TextColor3 = Color3.new(1, 1, 1),
    Text = "ACIONAR BOMBEIROS • 193",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
  }) :: TextButton
  make("UICorner", report, { CornerRadius = UDim.new(0, 6) })

  local status = make("TextLabel", panel, {
    Position = UDim2.fromOffset(14, 88),
    Size = UDim2.new(1, -28, 0, 34),
    BackgroundTransparency = 1,
    Text = "Use em situações de incêndio ou risco.",
    TextColor3 = Color3.fromRGB(196, 205, 199),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
  }) :: TextLabel

  local list = make("ScrollingFrame", panel, {
    Position = UDim2.fromOffset(12, 128),
    Size = UDim2.new(1, -24, 1, -140),
    BackgroundColor3 = Color3.fromRGB(33, 40, 42),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.fromOffset(0, 0),
  }) :: ScrollingFrame
  make("UICorner", list, { CornerRadius = UDim.new(0, 6) })
  local layout = make("UIListLayout", list, {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
  }) :: UIListLayout

  local function call(action: string, payload: { [string]: any })
    local ok, success, message, data = pcall(function()
      return remote:InvokeServer(action, payload)
    end)
    if not ok then status.Text = "Falha de comunicação com a central."; return nil end
    status.Text = tostring(message)
    return if success then data else nil
  end

  local function refresh()
    local data = call("snapshot", {})
    if not data then return end
    for _, child in list:GetChildren() do
      if child:IsA("GuiObject") and child ~= layout then child:Destroy() end
    end
    if data.authorized then
      for index, incident in data.incidents do
        local item = make("TextButton", list, {
          LayoutOrder = index,
          Size = UDim2.new(1, -8, 0, 42),
          BackgroundColor3 = Color3.fromRGB(79, 66, 46),
          TextColor3 = Color3.fromRGB(255, 242, 220),
          Text = string.format("INCÊNDIO  •  %s  •  atender", tostring(incident.reporter)),
          Font = Enum.Font.GothamMedium,
          TextSize = 11,
        }) :: TextButton
        make("UICorner", item, { CornerRadius = UDim.new(0, 5) })
        item.Activated:Connect(function()
          local result = call("extinguish", { incidentId = incident.id })
          if result then refresh() end
        end)
      end
      if #data.incidents == 0 then
        make("TextLabel", list, {
          LayoutOrder = 1,
          Size = UDim2.new(1, -8, 0, 30),
          BackgroundTransparency = 1,
          Text = "Nenhuma ocorrência ativa.",
          TextColor3 = Color3.fromRGB(195, 204, 198),
          Font = Enum.Font.Gotham,
          TextSize = 11,
        })
      end
    end
    task.defer(function() list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 8) end)
  end

  report.Activated:Connect(function()
    call("report", {})
    refresh()
  end)
  open.Activated:Connect(function()
    panel.Visible = not panel.Visible
    if panel.Visible then refresh() end
  end)
  close.Activated:Connect(function() panel.Visible = false end)
end

return Controller
