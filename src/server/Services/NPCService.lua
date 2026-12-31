--!strict

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local NPCService = {}
local started = false

type NPCDefinition = {
  name: string,
  role: string,
  shirtColor: Color3,
  skinColor: Color3,
  home: Vector3,
  work: Vector3,
  leisure: Vector3,
  dialogue: string,
}

local DEFINITIONS: { NPCDefinition } = {
  { name="Mariana Costa", role="Moradora", shirtColor=Color3.fromRGB(150,76,63), skinColor=Color3.fromRGB(235,190,151), home=Vector3.new(-150,0,285), work=Vector3.new(-145,0,-150), leisure=Vector3.new(45,0,45), dialogue="Gosto de caminhar pela praça no fim da tarde." },
  { name="João Pedro", role="Comerciante", shirtColor=Color3.fromRGB(58,103,83), skinColor=Color3.fromRGB(180,125,86), home=Vector3.new(-145,0,-155), work=Vector3.new(-145,0,-150), leisure=Vector3.new(-25,0,-25), dialogue="O mercado está aberto. Precisa de mantimentos?" },
  { name="Rafael Santos", role="Mecânico", shirtColor=Color3.fromRGB(64,85,119), skinColor=Color3.fromRGB(210,165,122), home=Vector3.new(245,0,285), work=Vector3.new(245,0,-145), leisure=Vector3.new(45,0,45), dialogue="Se o carro fizer barulho, pode trazer aqui na oficina." },
  { name="Camila Oliveira", role="Enfermeira", shirtColor=Color3.fromRGB(224,224,213), skinColor=Color3.fromRGB(130,83,57), home=Vector3.new(150,0,285), work=Vector3.new(90,0,-150), leisure=Vector3.new(25,0,25), dialogue="O hospital está atendendo. Cuide bem da sua saúde." },
  { name="Lucas Almeida", role="Entregador", shirtColor=Color3.fromRGB(190,139,61), skinColor=Color3.fromRGB(230,190,150), home=Vector3.new(-245,0,285), work=Vector3.new(-245,0,-150), leisure=Vector3.new(45,0,45), dialogue="As entregas não podem parar." },
  { name="Beatriz Souza", role="Estudante", shirtColor=Color3.fromRGB(105,82,137), skinColor=Color3.fromRGB(196,143,103), home=Vector3.new(150,0,285), work=Vector3.new(90,0,-315), leisure=Vector3.new(45,0,45), dialogue="Estou indo para o terminal. O ônibus já deve chegar." },
  { name="Carlos Mendes", role="Servidor público", shirtColor=Color3.fromRGB(74,91,99), skinColor=Color3.fromRGB(112,75,50), home=Vector3.new(-150,0,285), work=Vector3.new(-145,0,-315), leisure=Vector3.new(25,0,25), dialogue="A prefeitura recebe solicitações dos moradores." },
  { name="Ana Clara", role="Moradora", shirtColor=Color3.fromRGB(176,103,128), skinColor=Color3.fromRGB(244,207,176), home=Vector3.new(150,0,285), work=Vector3.new(150,0,285), leisure=Vector3.new(45,0,45), dialogue="Você já conheceu os estabelecimentos do centro?" },
  { name="Pedro Henrique", role="Policial", shirtColor=Color3.fromRGB(43,67,92), skinColor=Color3.fromRGB(188,137,101), home=Vector3.new(-245,0,285), work=Vector3.new(-245,0,-150), leisure=Vector3.new(-25,0,-25), dialogue="Estamos patrulhando o bairro. Está tudo tranquilo?" },
  { name="Fernanda Lima", role="Atendente", shirtColor=Color3.fromRGB(181,120,71), skinColor=Color3.fromRGB(229,185,145), home=Vector3.new(150,0,285), work=Vector3.new(90,0,290), leisure=Vector3.new(45,0,45), dialogue="Temos mesas disponíveis no restaurante." },
  { name="André Ribeiro", role="Motorista", shirtColor=Color3.fromRGB(61,83,91), skinColor=Color3.fromRGB(139,91,61), home=Vector3.new(245,0,285), work=Vector3.new(90,0,-315), leisure=Vector3.new(25,0,25), dialogue="O trânsito está movimentado hoje." },
  { name="Sofia Martins", role="Professora", shirtColor=Color3.fromRGB(112,85,139), skinColor=Color3.fromRGB(245,207,177), home=Vector3.new(-150,0,285), work=Vector3.new(90,0,-315), leisure=Vector3.new(45,0,45), dialogue="Aprender e estudar abre caminhos." },
  { name="Miguel Rocha", role="Frentista", shirtColor=Color3.fromRGB(177,64,52), skinColor=Color3.fromRGB(166,111,77), home=Vector3.new(245,0,285), work=Vector3.new(245,0,285), leisure=Vector3.new(25,0,25), dialogue="Confira o combustível antes de pegar a estrada." },
  { name="Bianca Alves", role="Comerciante", shirtColor=Color3.fromRGB(70,115,100), skinColor=Color3.fromRGB(211,159,121), home=Vector3.new(-150,0,285), work=Vector3.new(-145,0,-150), leisure=Vector3.new(45,0,45), dialogue="A cidade fica mais bonita quando todos cuidam dela." },
}

local function makePart(parent: Instance, name: string, size: Vector3, color: Color3, offset: CFrame, material: Enum.Material?)
  local part = Instance.new("Part")
  part.Name = name
  part.Size = size
  part.Color = color
  part.Material = material or Enum.Material.SmoothPlastic
  part.CFrame = offset
  part.Anchored = false
  part.CanCollide = false
  part.CanTouch = false
  part.Massless = true
  part.Parent = parent
  return part
end

local function createFallbackR6(definition: NPCDefinition): Model
  local model = Instance.new("Model")
  model.Name = "NPC - " .. definition.name
  local root = Instance.new("Part")
  root.Name = "HumanoidRootPart"
  root.Size = Vector3.new(2,2,1)
  root.Transparency = 1
  root.CanCollide = false
  root.Anchored = false
  root.Parent = model
  local torso = makePart(model,"Torso",Vector3.new(2,2,1),definition.shirtColor,CFrame.new(),Enum.Material.Fabric)
  torso.Massless = false
  torso.CanCollide = true
  local head = makePart(model,"Head",Vector3.new(2,1,1),definition.skinColor,CFrame.new(),Enum.Material.SmoothPlastic)
  local leftArm = makePart(model,"Left Arm",Vector3.new(1,2,1),definition.shirtColor,CFrame.new(),Enum.Material.Fabric)
  local rightArm = makePart(model,"Right Arm",Vector3.new(1,2,1),definition.shirtColor,CFrame.new(),Enum.Material.Fabric)
  local leftLeg = makePart(model,"Left Leg",Vector3.new(1,2,1),Color3.fromRGB(40,45,48),CFrame.new(),Enum.Material.Fabric)
  local rightLeg = makePart(model,"Right Leg",Vector3.new(1,2,1),Color3.fromRGB(40,45,48),CFrame.new(),Enum.Material.Fabric)
  leftLeg.CanCollide = true
  rightLeg.CanCollide = true
  local function joint(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame)
    local motor = Instance.new("Motor6D")
    motor.Name = name
    motor.Part0 = p0
    motor.Part1 = p1
    motor.C0 = c0
    motor.C1 = c1
    motor.Parent = p0
  end
  joint("RootJoint",root,torso,CFrame.new(),CFrame.new())
  joint("Neck",torso,head,CFrame.new(0,1,0),CFrame.new(0,-0.5,0))
  joint("Left Shoulder",torso,leftArm,CFrame.new(-1,0.5,0),CFrame.new(0.5,0.5,0))
  joint("Right Shoulder",torso,rightArm,CFrame.new(1,0.5,0),CFrame.new(-0.5,0.5,0))
  joint("Left Hip",torso,leftLeg,CFrame.new(-0.5,-1,0),CFrame.new(0,1,0))
  joint("Right Hip",torso,rightLeg,CFrame.new(0.5,-1,0),CFrame.new(0,1,0))
  local humanoid = Instance.new("Humanoid")
  humanoid.Name = "Humanoid"
  humanoid.DisplayName = definition.name
  humanoid.WalkSpeed = 8
  humanoid.HipHeight = 0
  humanoid.Parent = model
  model.PrimaryPart = root
  return model
end

local function createRig(definition: NPCDefinition): Model
  local description = Instance.new("HumanoidDescription")
  description.HeadColor = definition.skinColor
  description.LeftArmColor = definition.skinColor
  description.RightArmColor = definition.skinColor
  description.LeftLegColor = Color3.fromRGB(40,45,48)
  description.RightLegColor = Color3.fromRGB(40,45,48)
  description.TorsoColor = definition.shirtColor
  description.BodyTypeScale = 0.15
  description.HeightScale = 1
  description.WidthScale = 0.95
  local ok, result = pcall(function()
    return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
  end)
  description:Destroy()
  if ok and result and result:IsA("Model") then return result end
  warn("[OUTLAND][NPC] API de avatar falhou; usando rig R6 local para " .. definition.name)
  return createFallbackR6(definition)
end

local function addNameplate(model: Model, head: BasePart, definition: NPCDefinition)
  local gui = Instance.new("BillboardGui")
  gui.Name = "IdentificacaoNPC"
  gui.Size = UDim2.fromOffset(170,38)
  gui.StudsOffset = Vector3.new(0,2.8,0)
  gui.MaxDistance = 85
  gui.Parent = head
  local label = Instance.new("TextLabel")
  label.Size = UDim2.fromScale(1,1)
  label.BackgroundColor3 = Color3.fromRGB(25,34,35)
  label.BackgroundTransparency = 0.12
  label.Text = definition.name .. "\n" .. definition.role
  label.TextColor3 = Color3.fromRGB(245,240,224)
  label.TextScaled = true
  label.Font = Enum.Font.GothamSemibold
  label.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0,7)
  corner.Parent = label

  local prompt = Instance.new("ProximityPrompt")
  prompt.Name = "Conversar"
  prompt.ActionText = "Conversar"
  prompt.ObjectText = definition.name
  prompt.HoldDuration = 0.1
  prompt.MaxActivationDistance = 11
  prompt.RequiresLineOfSight = false
  prompt.Parent = head
  prompt.Triggered:Connect(function(player: Player)
    local previous = head:FindFirstChild("FalaNPC")
    if previous then previous:Destroy() end
    local speech = Instance.new("BillboardGui")
    speech.Name = "FalaNPC"
    speech.Size = UDim2.fromOffset(245,64)
    speech.StudsOffset = Vector3.new(0,4.5,0)
    speech.AlwaysOnTop = true
    speech.Parent = head
    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.fromScale(1,1)
    textLabel.BackgroundColor3 = Color3.fromRGB(238,232,211)
    textLabel.TextColor3 = Color3.fromRGB(35,43,40)
    textLabel.TextWrapped = true
    textLabel.TextScaled = true
    textLabel.Font = Enum.Font.Gotham
    textLabel.Text = "Olá, " .. (player:GetAttribute("CharacterName") or player.DisplayName) .. "! " .. definition.dialogue
    textLabel.Parent = speech
    local corner2 = Instance.new("UICorner")
    corner2.CornerRadius = UDim.new(0,8)
    corner2.Parent = textLabel
    task.delay(5,function() if speech.Parent then speech:Destroy() end end)
  end)
end

local function animate(humanoid: Humanoid)
  local animator=humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
  animator.Parent=humanoid
  local idle=Instance.new("Animation")
  idle.AnimationId="rbxassetid://180435571"
  local walk=Instance.new("Animation")
  walk.AnimationId="rbxassetid://180426354"
  local idleTrack: AnimationTrack?
  local walkTrack: AnimationTrack?
  pcall(function()
    idleTrack=animator:LoadAnimation(idle)
    walkTrack=animator:LoadAnimation(walk)
    if idleTrack then idleTrack.Looped=true; idleTrack.Priority=Enum.AnimationPriority.Idle; idleTrack:Play(0.2) end
    if walkTrack then walkTrack.Looped=true; walkTrack.Priority=Enum.AnimationPriority.Movement end
  end)
  humanoid.Running:Connect(function(speed)
    if speed>0.7 then
      if idleTrack and idleTrack.IsPlaying then idleTrack:Stop(0.2) end
      if walkTrack and not walkTrack.IsPlaying then walkTrack:Play(0.2) end
    else
      if walkTrack and walkTrack.IsPlaying then walkTrack:Stop(0.2) end
      if idleTrack and not idleTrack.IsPlaying then idleTrack:Play(0.2) end
    end
  end)
end

local function walkTo(model: Model, humanoid: Humanoid, destination: Vector3): boolean
  local root = model:FindFirstChild("HumanoidRootPart")
  if not root or not root:IsA("BasePart") then return false end
  local path = PathfindingService:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=6})
  local ok = pcall(function() path:ComputeAsync(root.Position,destination) end)
  if ok and path.Status == Enum.PathStatus.Success then
    for _, waypoint in path:GetWaypoints() do
      if not model.Parent or humanoid.Health <= 0 then return false end
      if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
      humanoid:MoveTo(waypoint.Position)
      local reached = humanoid.MoveToFinished:Wait()
      if not reached then return false end
    end
    return true
  end
  humanoid:MoveTo(destination)
  return humanoid.MoveToFinished:Wait()
end

local function routine(model: Model, humanoid: Humanoid, definition: NPCDefinition, index: number)
  local idleWait = math.random(4,9)
  while model.Parent and humanoid.Health > 0 do
    local hour = Lighting.ClockTime
    local destination: Vector3
    local activity: string
    if hour >= 6 and hour < 8 then
      destination = definition.work
      activity = "Indo trabalhar"
    elseif hour >= 8 and hour < 17 then
      destination = definition.work
      activity = "Trabalhando"
    elseif hour >= 17 and hour < 21 then
      destination = definition.leisure
      activity = "Passeando"
    else
      destination = definition.home
      activity = "Em casa"
    end
    model:SetAttribute("Routine",activity)
    walkTo(model,humanoid,destination + Vector3.new((index%3)*2,0,(index%2)*2))
    task.wait(idleWait)
    if not model.Parent then break end
    -- Small local activity: citizens pause, look around, then continue their daily route.
    if activity == "Trabalhando" or activity == "Em casa" then
      humanoid.WalkSpeed = 0
      task.wait(math.random(5,10))
      humanoid.WalkSpeed = 8
    else
      task.wait(math.random(2,5))
    end
  end
end

local function createNPC(parent: Instance, definition: NPCDefinition, index: number)
  local model = createRig(definition)
  model.Name = "NPC - " .. definition.name
  model:SetAttribute("IsOutlandNPC",true)
  model:SetAttribute("Role",definition.role)
  model.Parent = parent
  local humanoid = model:FindFirstChildOfClass("Humanoid")
  local root = model:FindFirstChild("HumanoidRootPart")
  local head = model:FindFirstChild("Head")
  if not humanoid or not root or not root:IsA("BasePart") or not head or not head:IsA("BasePart") then
    warn("[OUTLAND][NPC] Rig inválido para " .. definition.name)
    model:Destroy()
    return
  end
  humanoid.DisplayName = definition.name
  humanoid.WalkSpeed = 8
  humanoid.JumpPower = 35
  humanoid.MaxHealth = 100
  humanoid.Health = 100
  -- Os cidadãos já aparecem perto do jogador; depois seguem a rotina por caminhos.
  local column = (index - 1) % 5
  local row = math.floor((index - 1) / 5)
  local spawnPosition = Vector3.new(-34 + column * 15, 3, 28 + row * 13)
  model:PivotTo(CFrame.new(spawnPosition))
  pcall(function() root:SetNetworkOwner(nil) end)
  addNameplate(model,head,definition)
  animate(humanoid)
  task.spawn(routine,model,humanoid,definition,index)
end

function NPCService.Initialize()
  if started then return end
  started = true
  local world = Workspace:WaitForChild("OUTLAND_World",90)
  if not world then
    warn("[OUTLAND][NPC][FATAL] OUTLAND_World não apareceu após 90 segundos.")
    started=false
    return
  end
  local folder = world:FindFirstChild("05 - Cidadãos e NPCs") or Instance.new("Folder")
  folder.Name = "05 - Cidadãos e NPCs"
  folder.Parent = world
  local created = 0
  for index,definition in DEFINITIONS do
    local ok,err = pcall(createNPC,folder,definition,index)
    if ok then
      local model = folder:FindFirstChild("NPC - " .. definition.name)
      if model then created += 1 end
    else
      warn("[OUTLAND][NPC] Falha ao criar " .. definition.name .. ": " .. tostring(err))
    end
    task.wait(0.25)
  end
  print(string.format("[OUTLAND][NPC] %d de %d pedestres efetivamente inseridos no Workspace.",created,#DEFINITIONS))
end

return NPCService
