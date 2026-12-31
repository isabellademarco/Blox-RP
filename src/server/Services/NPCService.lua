--!strict

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")

local NPCService = {}
local started = false

type NPCDefinition = {
  name: string,
  role: string,
  shirtColor: Color3,
  skinColor: Color3,
  dialogue: string,
}

local DEFINITIONS: { NPCDefinition } = {
  { name = "Mariana Costa", role = "Moradora", shirtColor = Color3.fromRGB(150, 76, 63), skinColor = Color3.fromRGB(235, 190, 151), dialogue = "A praça está mais movimentada hoje. Tomara que a cidade se recupere." },
  { name = "João Pedro", role = "Comerciante", shirtColor = Color3.fromRGB(58, 103, 83), skinColor = Color3.fromRGB(180, 125, 86), dialogue = "Meu mercado está aberto. Precisa de mantimentos?" },
  { name = "Rafael Santos", role = "Mecânico", shirtColor = Color3.fromRGB(64, 85, 119), skinColor = Color3.fromRGB(210, 165, 122), dialogue = "Se o carro fizer barulho, pode trazer aqui na oficina." },
  { name = "Camila Oliveira", role = "Enfermeira", shirtColor = Color3.fromRGB(224, 224, 213), skinColor = Color3.fromRGB(130, 83, 57), dialogue = "O hospital está atendendo. Cuide bem da sua saúde." },
  { name = "Lucas Almeida", role = "Entregador", shirtColor = Color3.fromRGB(190, 139, 61), skinColor = Color3.fromRGB(230, 190, 150), dialogue = "As entregas não podem parar, mesmo nos dias difíceis." },
  { name = "Beatriz Souza", role = "Estudante", shirtColor = Color3.fromRGB(105, 82, 137), skinColor = Color3.fromRGB(196, 143, 103), dialogue = "Estou esperando o ônibus para voltar para casa." },
  { name = "Carlos Mendes", role = "Servidor público", shirtColor = Color3.fromRGB(74, 91, 99), skinColor = Color3.fromRGB(112, 75, 50), dialogue = "A prefeitura está recebendo solicitações dos moradores." },
  { name = "Ana Clara", role = "Moradora", shirtColor = Color3.fromRGB(176, 103, 128), skinColor = Color3.fromRGB(244, 207, 176), dialogue = "Você já conheceu os estabelecimentos do centro?" },
}

local ROUTES = {
  {
    Vector3.new(47, 2, 47), Vector3.new(97, 2, 47),
    Vector3.new(97, 2, 97), Vector3.new(47, 2, 97),
    Vector3.new(72, 2, 72),
  },
  {
    Vector3.new(-55, 2, -65), Vector3.new(-55, 2, -160),
    Vector3.new(-175, 2, -160), Vector3.new(-175, 2, -65),
  },
  {
    Vector3.new(55, 2, 155), Vector3.new(55, 2, 205),
    Vector3.new(175, 2, 205), Vector3.new(175, 2, 155),
  },
  {
    Vector3.new(-175, 2, 155), Vector3.new(-175, 2, 205),
    Vector3.new(-55, 2, 205), Vector3.new(-55, 2, 155),
  },
}

local function addNameplate(model: Model, head: BasePart, definition: NPCDefinition)
  local gui = Instance.new("BillboardGui")
  gui.Name = "IdentificacaoNPC"
  gui.Size = UDim2.fromOffset(150, 34)
  gui.StudsOffset = Vector3.new(0, 2.8, 0)
  gui.AlwaysOnTop = false
  gui.MaxDistance = 55
  gui.Parent = head

  local label = Instance.new("TextLabel")
  label.Size = UDim2.fromScale(1, 1)
  label.BackgroundColor3 = Color3.fromRGB(25, 34, 35)
  label.BackgroundTransparency = 0.2
  label.Text = definition.name .. "\n" .. definition.role
  label.TextColor3 = Color3.fromRGB(240, 237, 222)
  label.TextScaled = true
  label.Font = Enum.Font.GothamMedium
  label.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 6)
  corner.Parent = label

  local prompt = Instance.new("ProximityPrompt")
  prompt.Name = "Conversar"
  prompt.ActionText = "Conversar"
  prompt.ObjectText = definition.name
  prompt.HoldDuration = 0.15
  prompt.MaxActivationDistance = 10
  prompt.RequiresLineOfSight = false
  prompt.Parent = head

  prompt.Triggered:Connect(function(player: Player)
    if not player.Character then return end
    local previous = head:FindFirstChild("FalaNPC")
    if previous then previous:Destroy() end
    local speech = Instance.new("BillboardGui")
    speech.Name = "FalaNPC"
    speech.Size = UDim2.fromOffset(220, 58)
    speech.StudsOffset = Vector3.new(0, 4.5, 0)
    speech.AlwaysOnTop = true
    speech.Parent = head
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundColor3 = Color3.fromRGB(238, 232, 211)
    text.TextColor3 = Color3.fromRGB(35, 43, 40)
    text.TextWrapped = true
    text.TextScaled = true
    text.Font = Enum.Font.Gotham
    text.Text = "Olá, " .. (player:GetAttribute("CharacterName") or player.DisplayName) .. "! " .. definition.dialogue
    text.Parent = speech
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = text
    task.delay(4, function()
      if speech.Parent then speech:Destroy() end
    end)
  end)
end

local function animate(humanoid: Humanoid)
  local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
  animator.Parent = humanoid
  local idle = Instance.new("Animation")
  idle.AnimationId = "rbxassetid://507766666"
  local walk = Instance.new("Animation")
  walk.AnimationId = "rbxassetid://507777826"
  local idleTrack: AnimationTrack?
  local walkTrack: AnimationTrack?
  pcall(function()
    idleTrack = animator:LoadAnimation(idle)
    walkTrack = animator:LoadAnimation(walk)
    if idleTrack then idleTrack.Looped = true; idleTrack.Priority = Enum.AnimationPriority.Idle; idleTrack:Play(0.2) end
    if walkTrack then walkTrack.Looped = true; walkTrack.Priority = Enum.AnimationPriority.Movement end
  end)
  humanoid.Running:Connect(function(speed)
    if speed > 0.8 then
      if idleTrack and idleTrack.IsPlaying then idleTrack:Stop(0.2) end
      if walkTrack and not walkTrack.IsPlaying then walkTrack:Play(0.2) end
    else
      if walkTrack and walkTrack.IsPlaying then walkTrack:Stop(0.2) end
      if idleTrack and not idleTrack.IsPlaying then idleTrack:Play(0.2) end
    end
  end)
end

local function followRoute(model: Model, humanoid: Humanoid, route: { Vector3 }, offset: Vector3)
  local root = model:FindFirstChild("HumanoidRootPart")
  if not root or not root:IsA("BasePart") then return end
  local index = math.random(1, #route)
  while model.Parent and humanoid.Health > 0 do
    local target = route[index] + offset
    local path = PathfindingService:CreatePath({
      AgentRadius = 2,
      AgentHeight = 5,
      AgentCanJump = true,
      WaypointSpacing = 7,
    })
    local ok = pcall(function() path:ComputeAsync(root.Position, target) end)
    if ok and path.Status == Enum.PathStatus.Success then
      for _, waypoint in path:GetWaypoints() do
        if not model.Parent or humanoid.Health <= 0 then return end
        if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
        humanoid:MoveTo(waypoint.Position)
        local reached = humanoid.MoveToFinished:Wait()
        if not reached then break end
      end
    else
      humanoid:MoveTo(target)
      humanoid.MoveToFinished:Wait()
    end
    task.wait(math.random(2, 5))
    index = (index % #route) + 1
  end
end

local function createNPC(parent: Instance, definition: NPCDefinition, index: number)
  local description = Instance.new("HumanoidDescription")
  description.HeadColor = definition.skinColor
  description.LeftArmColor = definition.skinColor
  description.RightArmColor = definition.skinColor
  description.LeftLegColor = definition.skinColor
  description.RightLegColor = definition.skinColor
  description.TorsoColor = definition.shirtColor
  description.BodyTypeScale = 0.15
  description.HeightScale = 1
  description.WidthScale = 0.95
  local ok, modelOrError = pcall(function()
    return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
  end)
  description:Destroy()
  if not ok or not modelOrError or not modelOrError:IsA("Model") then
    warn("[OUTLAND][NPC] Não foi possível criar", definition.name, modelOrError)
    return
  end

  local model = modelOrError :: Model
  model.Name = "NPC - " .. definition.name
  model:SetAttribute("IsOutlandNPC", true)
  model:SetAttribute("Role", definition.role)
  model.Parent = parent
  local humanoid = model:FindFirstChildOfClass("Humanoid")
  local root = model:FindFirstChild("HumanoidRootPart")
  local head = model:FindFirstChild("Head")
  if not humanoid or not root or not root:IsA("BasePart") or not head or not head:IsA("BasePart") then
    model:Destroy()
    return
  end

  humanoid.DisplayName = definition.name
  humanoid.WalkSpeed = 7
  humanoid.JumpPower = 35
  humanoid.MaxHealth = 100
  humanoid.Health = 100
  local route = ROUTES[(index - 1) % #ROUTES + 1]
  model:PivotTo(CFrame.new(route[1] + Vector3.new((index % 3) * 2, 3, (index % 2) * 2)))
  pcall(function() root:SetNetworkOwner(nil) end)
  addNameplate(model, head, definition)
  animate(humanoid)
  task.spawn(followRoute, model, humanoid, route, Vector3.new((index % 3) * 2, 0, (index % 2) * 2))
end

function NPCService.Initialize()
  if started then return end
  started = true
  local world = Workspace:WaitForChild("OUTLAND_World", 60)
  if not world then
    warn("[OUTLAND][NPC] Mapa não foi carregado; NPCs não foram criados.")
    return
  end
  local folder = world:FindFirstChild("05 - Cidadãos e NPCs") or Instance.new("Folder")
  folder.Name = "05 - Cidadãos e NPCs"
  folder.Parent = world
  for index, definition in DEFINITIONS do
    task.spawn(createNPC, folder, definition, index)
    task.wait(0.35)
  end
  print(string.format("[OUTLAND][NPC] %d cidadãos programados para Nova Esperança.", #DEFINITIONS))
end

return NPCService
