--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Controller = {}

local function create(className: string, parent: Instance, properties: { [string]: any }): Instance
  local object = Instance.new(className)
  for key, value in properties do (object :: any)[key] = value end
  object.Parent = parent
  return object
end

local function money(value: number): string
  return "R$ " .. string.format("%d", value)
end

function Controller.Initialize()
  local remote = ReplicatedStorage:WaitForChild("OutlandRemotes"):WaitForChild("EconomyAction") :: RemoteFunction
  local gui = Instance.new("ScreenGui")
  gui.Name = "OutlandEconomyHUD"; gui.ResetOnSpawn = false; gui.Parent = player:WaitForChild("PlayerGui")
  local toggle = create("TextButton", gui, {
    Name = "OpenEconomy", Size = UDim2.fromOffset(128, 38), Position = UDim2.new(1, -145, 0, 18),
    BackgroundColor3 = Color3.fromRGB(31, 46, 43), TextColor3 = Color3.fromRGB(226, 235, 228),
    Text = "ECONOMIA  [B]", Font = Enum.Font.GothamBold, TextSize = 12,
  }) :: TextButton
  create("UICorner", toggle, { CornerRadius = UDim.new(0, 8) })
  local panel = create("Frame", gui, {
    Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.86, 0, 0.78, 0), BackgroundColor3 = Color3.fromRGB(22, 29, 31),
    Visible = false,
  }) :: Frame
  panel.Size = UDim2.fromOffset(560, 510)
  create("UICorner", panel, { CornerRadius = UDim.new(0, 12) })
  create("UIPadding", panel, { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) })
  local title = create("TextLabel", panel, { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "CENTRAL FINANCEIRA", TextColor3 = Color3.fromRGB(225, 234, 228), Font = Enum.Font.GothamBold, TextSize = 18 }) :: TextLabel
  local balances = create("TextLabel", panel, { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 45), BackgroundTransparency = 1, Text = "Carregando saldos...", TextColor3 = Color3.fromRGB(151, 194, 165), Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }) :: TextLabel
  local status = create("TextLabel", panel, { Position = UDim2.fromOffset(0, 82), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(227, 183, 130), Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }) :: TextLabel
  local scroll = create("ScrollingFrame", panel, { Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 1, -164), BackgroundColor3 = Color3.fromRGB(29, 38, 40), BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new() }) :: ScrollingFrame
  create("UICorner", scroll, { CornerRadius = UDim.new(0, 8) })
  local list = create("UIListLayout", scroll, { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }) :: UIListLayout
  local amountBox = create("TextBox", panel, { Position = UDim2.new(0, 0, 1, -42), Size = UDim2.fromOffset(120, 34), BackgroundColor3 = Color3.fromRGB(43, 53, 54), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Quantidade", Text = "1", Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false }) :: TextBox
  local function button(parent: Instance, text: string, callback: () -> ())
    local b = create("TextButton", parent, { Size = UDim2.new(1, -8, 0, 36), BackgroundColor3 = Color3.fromRGB(48, 65, 61), TextColor3 = Color3.fromRGB(232, 237, 232), Text = text, Font = Enum.Font.GothamMedium, TextSize = 12 })
    create("UICorner", b, { CornerRadius = UDim.new(0, 6) })
    (b :: TextButton).Activated:Connect(callback)
    return b
  end
  local currentData: any = nil
  local function refresh()
    local ok, success, message, data = pcall(function() return remote:InvokeServer("snapshot", {}) end)
    if not ok or not success or not data then status.Text = "Não foi possível consultar sua conta."; return end
    currentData = data
    balances.Text = money(data.cash) .. " em espécie   •   " .. money(data.bank) .. " no banco\nProfissão: " .. data.job
    for _, child in scroll:GetChildren() do if child:IsA("GuiObject") and child ~= list then child:Destroy() end end
    local order = 0
    local function add(label: string, callback: () -> ())
      order += 1
      local b = button(scroll, label, callback); b.LayoutOrder = order
    end
    add("Depositar valor informado", function()
      local n = tonumber(amountBox.Text); if not n then status.Text = "Digite um valor inteiro."; return end
      local successOp, msg = remote:InvokeServer("deposit", { amount = n }); status.Text = msg; refresh()
    end)
    add("Sacar valor informado", function()
      local n = tonumber(amountBox.Text); if not n then status.Text = "Digite um valor inteiro."; return end
      local successOp, msg = remote:InvokeServer("withdraw", { amount = n }); status.Text = msg; refresh()
    end)
    add("— LOJA DE SUPRIMENTOS —", function() end)
    for _, item in data.items do
      add(item.name .. "  •  " .. money(item.buyPrice) .. "  |  vender " .. money(item.sellPrice), function()
        local n = tonumber(amountBox.Text) or 1
        local successOp, msg = remote:InvokeServer("buy", { itemId = item.id, amount = n }); status.Text = msg; refresh()
      end)
    end
    add("— INVENTÁRIO (peso " .. string.format("%.1f", data.weight) .. "/" .. data.capacity .. " kg) —", function() end)
    for _, item in data.inventory do
      add(item.name .. " x" .. item.amount .. "  •  vender", function()
        local n = tonumber(amountBox.Text) or 1
        local successOp, msg = remote:InvokeServer("sell", { itemId = item.id, amount = n }); status.Text = msg; refresh()
      end)
    end
    add("— MOVIMENTAÇÕES RECENTES —", function() end)
    for _, entry in data.transactions do
      local stamp = os.date("%d/%m %H:%M", entry.at)
      add(stamp .. "  •  " .. entry.kind .. "  •  " .. entry.detail .. (entry.amount > 0 and ("  •  " .. money(entry.amount)) or ""), function() end)
    end
    add("— QUADRO DE PROFISSÕES —", function() end)
    for _, job in data.jobs do
      add(job.name .. "  •  " .. job.description .. (job.reward > 0 and ("  •  tarefa R$ " .. job.reward) or ""), function()
        local successOp, msg = remote:InvokeServer("job", { jobId = job.id }); status.Text = msg; refresh()
      end)
    end
    task.defer(function() scroll.CanvasSize = UDim2.fromOffset(0, list.AbsoluteContentSize.Y + 12) end)
  end
  toggle.Activated:Connect(function() panel.Visible = not panel.Visible; if panel.Visible then refresh() end end)
  local close = create("TextButton", panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(32, 30), Text = "X", BackgroundColor3 = Color3.fromRGB(65, 53, 49), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold })
  close.Activated:Connect(function() panel.Visible = false end)
  local input = game:GetService("UserInputService")
  input.InputBegan:Connect(function(key, processed)
    if not processed and key.KeyCode == Enum.KeyCode.B then panel.Visible = not panel.Visible; if panel.Visible then refresh() end end
  end)
  refresh()
end

return Controller
