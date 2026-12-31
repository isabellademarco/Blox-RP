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
  local remotes = ReplicatedStorage:WaitForChild("OutlandRemotes")
  local institutionRemote = remotes:WaitForChild("InstitutionAction") :: RemoteFunction
  local medicalRemote = remotes:WaitForChild("MedicalAction") :: RemoteFunction
  local broadcastEvent = remotes:WaitForChild("InstitutionBroadcast") :: RemoteEvent
  local gui = Instance.new("ScreenGui")
  gui.Name = "OutlandInstitutionHUD"; gui.ResetOnSpawn = false; gui.Parent = player:WaitForChild("PlayerGui")
  local open = make("TextButton", gui, {
    Name = "OpenInstitutions", Size = UDim2.fromOffset(150, 38), Position = UDim2.new(1, -165, 0, 110),
    BackgroundColor3 = Color3.fromRGB(39, 54, 68), TextColor3 = Color3.fromRGB(232, 237, 242),
    Text = "INSTITUIÇÕES  [I]", Font = Enum.Font.GothamBold, TextSize = 11,
  }) :: TextButton
  make("UICorner", open, { CornerRadius = UDim.new(0, 8) })
  local toast = make("TextLabel", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(520, 42), BackgroundColor3 = Color3.fromRGB(34, 48, 56), TextColor3 = Color3.fromRGB(244, 234, 201), Text = "", Visible = false, Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true }) :: TextLabel
  make("UICorner", toast, { CornerRadius = UDim.new(0, 8) })
  local panel = make("Frame", gui, {
    Name = "InstitutionPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(590, 540), BackgroundColor3 = Color3.fromRGB(21, 29, 34), Visible = false,
  }) :: Frame
  make("UICorner", panel, { CornerRadius = UDim.new(0, 12) })
  make("UIPadding", panel, { PaddingTop = UDim.new(0, 16), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingBottom = UDim.new(0, 14) })
  make("TextLabel", panel, { Size = UDim2.new(1, -42, 0, 30), BackgroundTransparency = 1, Text = "CENTRAL INSTITUCIONAL", TextColor3 = Color3.fromRGB(226, 235, 239), Font = Enum.Font.GothamBold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
  local status = make("TextLabel", panel, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Carregando dados institucionais...", TextColor3 = Color3.fromRGB(166, 194, 209), Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left }) :: TextLabel
  local fields = make("Frame", panel, { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1 }) :: Frame
  local amountBox = make("TextBox", fields, { Size = UDim2.new(0.22, -4, 0, 30), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Valor multa", Text = "100", Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false }) :: TextBox
  local durationBox = make("TextBox", fields, { Size = UDim2.new(0.22, -4, 0, 30), Position = UDim2.new(0.22, 2, 0, 0), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Tempo (s)", Text = "60", Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false }) :: TextBox
  local targetBox = make("TextBox", fields, { Size = UDim2.new(0.27, -4, 0, 30), Position = UDim2.new(0.44, 4, 0, 0), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "UserId alvo", Text = "", Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false }) :: TextBox
  local reasonBox = make("TextBox", fields, { Size = UDim2.new(0.29, -4, 0, 30), Position = UDim2.new(0.71, 4, 0, 0), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Motivo / descrição", Text = "", Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false }) :: TextBox
  local roleBox = make("TextBox", fields, { Size = UDim2.new(0.34, -4, 0, 30), Position = UDim2.fromOffset(0, 36), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Cargo: Policia / Medico / Bombeiro / ServicosPublicos / AdministracaoPublica", Text = "", Font = Enum.Font.Gotham, TextSize = 10, ClearTextOnFocus = false }) :: TextBox
  local rankBox = make("TextBox", fields, { Size = UDim2.new(0.22, -4, 0, 30), Position = UDim2.new(0.34, 2, 0, 36), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Patente", Text = "Soldado", Font = Enum.Font.Gotham, TextSize = 10, ClearTextOnFocus = false }) :: TextBox
  local reportBox = make("TextBox", fields, { Size = UDim2.new(0.44, -4, 0, 30), Position = UDim2.new(0.56, 4, 0, 36), BackgroundColor3 = Color3.fromRGB(42, 53, 59), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Relato de serviço público (8-100 caracteres)", Text = "", Font = Enum.Font.Gotham, TextSize = 10, ClearTextOnFocus = false }) :: TextBox
  local list = make("ScrollingFrame", panel, { Position = UDim2.fromOffset(0, 146), Size = UDim2.new(1, 0, 1, -192), BackgroundColor3 = Color3.fromRGB(29, 39, 45), BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new() }) :: ScrollingFrame
  make("UICorner", list, { CornerRadius = UDim.new(0, 8) })
  local layout = make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) :: UIListLayout
  local function button(label: string, callback: () -> ())
    local item = make("TextButton", list, { Size = UDim2.new(1, -8, 0, 34), BackgroundColor3 = Color3.fromRGB(48, 65, 74), TextColor3 = Color3.fromRGB(234, 239, 241), Text = label, Font = Enum.Font.GothamMedium, TextSize = 11 })
    make("UICorner", item, { CornerRadius = UDim.new(0, 5) })
    item.Activated:Connect(callback)
    return item
  end
  local function call(remote: RemoteFunction, action: string, payload: any)
    local ok, success, message = pcall(function() return remote:InvokeServer(action, payload) end)
    status.Text = if ok then message else "Falha de comunicação com o servidor."
    return ok and success == true
  end
  local function refresh()
    local ok, success, _, data = pcall(function() return institutionRemote:InvokeServer("snapshot", {}) end)
    if not ok or not success or not data then status.Text = "Não foi possível carregar a central."; return end
    for _, child in list:GetChildren() do if child:IsA("GuiObject") and child ~= layout then child:Destroy() end end
    local order = 0
    local function add(label: string, callback: () -> ())
      order += 1
      local item = button(label, callback); item.LayoutOrder = order
    end
    add("Vínculo atual: " .. tostring(data.job) .. "  •  patente: " .. tostring(data.rank), function() end)
    if data.jailUntil > os.time() then
      add("Cumprindo detenção — pagar fiança de R$ 350", function() if call(institutionRemote, "bail", {}) then refresh() end end)
    end
    add("Solicitar atendimento no Hospital Municipal", function() call(medicalRemote, "selfTreatment", {}) end)
    add("— CIDADÃOS NAS PROXIMIDADES —", function() end)
    for _, target in data.nearby do
      add(target.name .. "  •  vida " .. target.health .. (target.downed and "  •  DESMAIADO" or ""), function() targetBox.Text = tostring(target.userId) end)
      if data.policeAuthorized then
        add("  Aplicar multa em " .. target.name, function()
          local amount = tonumber(amountBox.Text); local reason = reasonBox.Text
          if not amount then status.Text = "Informe o valor da multa."; return end
          if call(institutionRemote, "fine", { targetUserId = target.userId, amount = amount, reason = reason }) then refresh() end
        end)
        add("  Registrar prisão de " .. target.name, function()
          local duration = tonumber(durationBox.Text); local reason = reasonBox.Text
          if not duration then status.Text = "Informe o tempo de detenção."; return end
          if call(institutionRemote, "arrest", { targetUserId = target.userId, duration = duration, reason = reason }) then refresh() end
        end)
      end
      if data.job == "Medico" or data.job == "Bombeiro" then
        add("  Atender " .. target.name, function() if call(medicalRemote, "treat", { targetUserId = target.userId }) then refresh() end end)
        if target.downed then add("  Reanimar " .. target.name, function() if call(medicalRemote, "revive", { targetUserId = target.userId }) then refresh() end end) end
      end
    end
    if data.publicAuthorized then
      add("— SOLICITAÇÕES MUNICIPAIS EM ABERTO —", function() end)
      for _, report in data.reports do
        add(report.name .. ": " .. report.description, function()
          if call(institutionRemote, "resolveReport", { reportId = report.id }) then refresh() end
        end)
      end
    end
    if data.adminAuthorized then
      add("Nomear UserId informado para cargo institucional", function()
        local id = tonumber(targetBox.Text)
        if not id or roleBox.Text == "" then status.Text = "Informe UserId e cargo institucional."; return end
        if call(institutionRemote, "appoint", { targetUserId = id, role = roleBox.Text, rank = rankBox.Text }) then refresh() end
      end)
    end
    if data.job == "Policia" or data.job == "AdministracaoPublica" then
      add("Enviar comunicado institucional", function()
        if call(institutionRemote, "broadcast", { message = reportBox.Text }) then reportBox.Text = ""; refresh() end
      end)
    end
    add("Registrar solicitação municipal", function()
      if call(institutionRemote, "report", { description = reportBox.Text }) then reportBox.Text = ""; refresh() end
    end)
    add("— HISTÓRICO JURÍDICO —", function() end)
    for _, record in data.records do
      add(os.date("%d/%m %H:%M", record.at) .. "  •  " .. record.kind .. "  •  " .. record.detail, function() end)
    end
    add("— HISTÓRICO MÉDICO —", function() end)
    for _, record in data.medicalRecords do
      add(os.date("%d/%m %H:%M", record.at) .. "  •  " .. record.kind .. "  •  " .. record.detail, function() end)
    end
    task.defer(function() list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12) end)
  end
  broadcastEvent.OnClientEvent:Connect(function(role, sender, message)
    toast.Text = "[" .. tostring(role) .. "] " .. tostring(sender) .. ": " .. tostring(message)
    toast.Visible = true
    task.delay(7, function() toast.Visible = false end)
  end)
  open.Activated:Connect(function() panel.Visible = not panel.Visible; if panel.Visible then refresh() end end)
  local close = make("TextButton", panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(32, 28), Text = "X", BackgroundColor3 = Color3.fromRGB(65, 53, 49), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold })
  close.Activated:Connect(function() panel.Visible = false end)
  player:GetAttributeChangedSignal("OutlandHospitalPrompt"):Connect(function()
    if player:GetAttribute("OutlandHospitalPrompt") == true then
      player:SetAttribute("OutlandHospitalPrompt", false)
      panel.Visible = true
      refresh()
    end
  end)
  UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.I then panel.Visible = not panel.Visible; if panel.Visible then refresh() end end
  end)
end
return Controller
