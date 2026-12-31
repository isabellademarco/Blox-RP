--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Controller = {}

local SKIN_COLORS = {
  Color3.fromRGB(255, 224, 189),
  Color3.fromRGB(241, 194, 125),
  Color3.fromRGB(198, 134, 66),
  Color3.fromRGB(141, 85, 36),
  Color3.fromRGB(92, 51, 23),
}

local function make(className: string, properties: { [string]: any }, parent: Instance): Instance
  local object = Instance.new(className)
  for key, value in properties do (object :: any)[key] = value end
  object.Parent = parent
  return object
end

function Controller.Initialize()
  local remotes = ReplicatedStorage:WaitForChild("OutlandRemotes")
  local createRemote = remotes:WaitForChild("CreateCharacter") :: RemoteFunction
  local gui = Instance.new("ScreenGui")
  gui.Name = "OutlandCharacterCreation"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.Parent = player:WaitForChild("PlayerGui")

  local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 12, 16), BackgroundTransparency = 0.18 }, gui) :: Frame
  local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(480, 470), BackgroundColor3 = Color3.fromRGB(23, 29, 34), BorderSizePixel = 0 }, shade) :: Frame
  make("UICorner", { CornerRadius = UDim.new(0, 12) }, panel)
  make("UIPadding", { PaddingTop = UDim.new(0, 24), PaddingBottom = UDim.new(0, 22), PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26) }, panel)
  make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
  make("TextLabel", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = "OUTLAND  /  NOVA ESPERANÇA", TextColor3 = Color3.fromRGB(220, 229, 224), Font = Enum.Font.GothamBold, TextSize = 19 }, panel)
  make("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 25), BackgroundTransparency = 1, Text = "Crie a identidade do seu personagem", TextColor3 = Color3.fromRGB(150, 165, 160), Font = Enum.Font.Gotham, TextSize = 13 }, panel)
  local first = make("TextBox", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Color3.fromRGB(37, 46, 51), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Nome", PlaceholderColor3 = Color3.fromRGB(155,165,165), Font = Enum.Font.Gotham, TextSize = 15, ClearTextOnFocus = false }, panel) :: TextBox
  make("UICorner", { CornerRadius = UDim.new(0, 7) }, first)
  local last = make("TextBox", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Color3.fromRGB(37, 46, 51), TextColor3 = Color3.new(1,1,1), PlaceholderText = "Sobrenome", PlaceholderColor3 = Color3.fromRGB(155,165,165), Font = Enum.Font.Gotham, TextSize = 15, ClearTextOnFocus = false }, panel) :: TextBox
  make("UICorner", { CornerRadius = UDim.new(0, 7) }, last)
  make("TextLabel", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "TOM DE PELE", TextColor3 = Color3.fromRGB(180,192,186), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left }, panel)
  local skin = 3
  local tones = make("Frame", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, panel) :: Frame
  make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), VerticalAlignment = Enum.VerticalAlignment.Center }, tones)
  for index, color in SKIN_COLORS do
    local button = make("TextButton", { Size = UDim2.fromOffset(34, 34), Text = "", BackgroundColor3 = color, AutoButtonColor = true }, tones) :: TextButton
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, button)
    button.Activated:Connect(function() skin = index end)
  end
  make("TextLabel", { LayoutOrder = 7, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "ROUPA INICIAL", TextColor3 = Color3.fromRGB(180,192,186), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left }, panel)
  local outfit = 1
  local outfitRow = make("Frame", { LayoutOrder = 8, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, panel) :: Frame
  make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, outfitRow)
  for index, label in { "Sobrevivente", "Urbana", "Trabalho" } do
    local button = make("TextButton", { Size = UDim2.new(0, 128, 0, 36), Text = label, TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(230,235,230), BackgroundColor3 = Color3.fromRGB(48,60,62) }, outfitRow) :: TextButton
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, button)
    button.Activated:Connect(function() outfit = index end)
  end
  local status = make("TextLabel", { LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(235,170,130), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true }, panel) :: TextLabel
  local submit = make("TextButton", { LayoutOrder = 10, Size = UDim2.new(1, 0, 0, 44), Text = "CRIAR PERSONAGEM", TextColor3 = Color3.fromRGB(12,22,20), Font = Enum.Font.GothamBold, TextSize = 14, BackgroundColor3 = Color3.fromRGB(117,190,151) }, panel) :: TextButton
  make("UICorner", { CornerRadius = UDim.new(0, 7) }, submit)
  submit.Activated:Connect(function()
    submit.Active = false
    status.Text = "Salvando personagem..."
    local ok, success, message = pcall(function()
      return createRemote:InvokeServer(first.Text, last.Text, skin, outfit)
    end)
    if ok and success then
      gui:Destroy()
    else
      status.Text = if ok then tostring(message) else "Falha de conexão. Tente novamente."
      submit.Active = true
    end
  end)
end

return Controller
