--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local Controller = {}

local function make(className: string, parent: Instance, properties: { [string]: any }): Instance
  local instance = Instance.new(className)
  for key, value in properties do (instance :: any)[key] = value end
  instance.Parent = parent
  return instance
end

function Controller.Initialize()
  local remote = ReplicatedStorage:WaitForChild("OutlandRemotes"):WaitForChild("VehicleAction") :: RemoteFunction
  local gui = Instance.new("ScreenGui")
  gui.Name = "OutlandVehicleHUD"; gui.ResetOnSpawn = false; gui.Parent = player:WaitForChild("PlayerGui")
  local drivingHint = make("TextLabel", gui, {
    Name = "DrivingControls", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24),
    Size = UDim2.fromOffset(420, 42), BackgroundColor3 = Color3.fromRGB(22, 29, 31),
    BackgroundTransparency = 0.12, TextColor3 = Color3.fromRGB(245, 240, 224),
    Text = "DIRIGINDO  •  W/S acelerar e ré  •  A/D virar  •  ESPAÇO frear",
    Font = Enum.Font.GothamBold, TextSize = 12, Visible = false,
  }) :: TextLabel
  make("UICorner", drivingHint, { CornerRadius = UDim.new(0, 8) })
  local function watchCharacter(character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then return end
    local function updateDrivingHint()
      local seatPart = humanoid.SeatPart
      drivingHint.Visible = seatPart ~= nil and seatPart:IsA("VehicleSeat") and seatPart.Name == "DriverSeat"
    end
    humanoid:GetPropertyChangedSignal("SeatPart"):Connect(updateDrivingHint)
    updateDrivingHint()
  end
  player.CharacterAdded:Connect(watchCharacter)
  if player.Character then task.spawn(watchCharacter, player.Character) end
  local open = make("TextButton", gui, {
    Name = "OpenGarage", Size = UDim2.fromOffset(130, 38), Position = UDim2.new(1, -145, 0, 64),
    BackgroundColor3 = Color3.fromRGB(40, 57, 64), TextColor3 = Color3.fromRGB(232, 237, 235),
    Text = "GARAGEM  [G]", Font = Enum.Font.GothamBold, TextSize = 12,
  }) :: TextButton
  make("UICorner", open, { CornerRadius = UDim.new(0, 8) })
  local panel = make("Frame", gui, {
    Name = "GaragePanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(520, 440), BackgroundColor3 = Color3.fromRGB(22, 29, 31), Visible = false,
  }) :: Frame
  make("UICorner", panel, { CornerRadius = UDim.new(0, 12) })
  make("UIPadding", panel, { PaddingTop = UDim.new(0, 18), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18) })
  make("TextLabel", panel, { Size = UDim2.new(1, -40, 0, 32), BackgroundTransparency = 1, Text = "GARAGEM E PATRIMÔNIO", TextColor3 = Color3.fromRGB(229, 236, 230), Font = Enum.Font.GothamBold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
  local status = make("TextLabel", panel, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "Consulte veículos e propriedades disponíveis.", TextColor3 = Color3.fromRGB(164, 194, 171), Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }) :: TextLabel
  local list = make("ScrollingFrame", panel, { Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 1, -128), BackgroundColor3 = Color3.fromRGB(29, 38, 40), BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new() }) :: ScrollingFrame
  make("UICorner", list, { CornerRadius = UDim.new(0, 8) })
  local layout = make("UIListLayout", list, { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }) :: UIListLayout
  local function invoke(action: string, payload: any)
    local ok, success, message = pcall(function() return remote:InvokeServer(action, payload) end)
    status.Text = if ok then message else "Falha de comunicação com o servidor."
    return ok and success
  end
  local function button(label: string, callback: () -> ())
    local item = make("TextButton", list, { Size = UDim2.new(1, -8, 0, 38), BackgroundColor3 = Color3.fromRGB(48, 65, 61), TextColor3 = Color3.fromRGB(235, 239, 235), Text = label, Font = Enum.Font.GothamMedium, TextSize = 12 })
    item.Activated:Connect(callback)
    return item
  end
  local function refresh()
    local ok, success, _, data = pcall(function() return remote:InvokeServer("snapshot", {}) end)
    if not ok or not success or not data then status.Text = "Não foi possível consultar a garagem."; return end
    for _, child in list:GetChildren() do if child:IsA("GuiObject") and child ~= layout then child:Destroy() end end
    local order = 0
    local function add(label: string, callback: () -> ())
      order += 1; local item = button(label, callback); item.LayoutOrder = order
    end
    add("— VEÍCULOS DISPONÍVEIS —", function() end)
    add("Hatchback urbano  •  comprar por R$ 4.200", function() if invoke("buyVehicle", { id = "Hatchback" }) then refresh() end end)
    add("Sedan executivo  •  comprar por R$ 6.800", function() if invoke("buyVehicle", { id = "Sedan" }) then refresh() end end)
    add("Picape utilitária  •  comprar por R$ 9.500", function() if invoke("buyVehicle", { id = "Pickup" }) then refresh() end end)
    add("Van de transporte  •  comprar por R$ 11.500", function() if invoke("buyVehicle", { id = "Van" }) then refresh() end end)
    add("Alugar veículo municipal  •  R$ 150", function() if invoke("rent", {}) then refresh() end end)
    add("Retirar veículo da garagem", function() if invoke("spawn", {}) then refresh() end end)
    add("Guardar veículo", function() if invoke("store", {}) then refresh() end end)
    add("Abastecer tanque  •  R$ 4 por litro", function() if invoke("refuel", {}) then refresh() end end)
    add("— VEÍCULOS DE SUA PROPRIEDADE —", function() end)
    for _, vehicle in data.vehicles do
      add(vehicle.name .. "  •  combustível " .. tostring(math.floor(vehicle.fuel)) .. "%  •  retirar", function() if invoke("spawn", { id = vehicle.id }) then refresh() end end)
    end
    add("— IMÓVEIS DISPONÍVEIS —", function() end)
    add("Casa Residencial Aurora  •  R$ 12.500", function() if invoke("buyProperty", { id = "HouseAurora" }) then refresh() end end)
    add("Ponto Comercial Mercado  •  R$ 18.500", function() if invoke("buyProperty", { id = "ShopMarket" }) then refresh() end end)
    add("— SEUS IMÓVEIS —", function() end)
    for _, property in data.properties do add(property.name .. "  •  " .. property.kind, function() end) end
    task.defer(function() list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12) end)
  end
  open.Activated:Connect(function() panel.Visible = not panel.Visible; if panel.Visible then refresh() end end)
  player:GetAttributeChangedSignal("OutlandGarageOpen"):Connect(function()
    if player:GetAttribute("OutlandGarageOpen") == true then
      panel.Visible = true
      refresh()
    end
  end)
  local close = make("TextButton", panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(32, 28), Text = "X", BackgroundColor3 = Color3.fromRGB(65, 53, 49), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold })
  close.Activated:Connect(function() panel.Visible = false end)
  UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.G then panel.Visible = not panel.Visible; if panel.Visible then refresh() end end
  end)
end
return Controller
