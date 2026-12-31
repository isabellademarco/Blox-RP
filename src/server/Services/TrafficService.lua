--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrafficService = {}
local started = false

-- Rotas fechadas posicionadas sobre as pistas existentes de Nova Esperança.
local ROUTE_NORTH = {
  Vector3.new(-330,0,-7), Vector3.new(187,0,-7),
  Vector3.new(191,0,-11), Vector3.new(191,0,-182),
  Vector3.new(187,0,-186), Vector3.new(-187,0,-186),
  Vector3.new(-191,0,-182), Vector3.new(-191,0,-11),
  Vector3.new(-187,0,-7),
}
local ROUTE_SOUTH = {
  Vector3.new(330,0,7), Vector3.new(-187,0,7),
  Vector3.new(-199,0,11), Vector3.new(-199,0,162),
  Vector3.new(-187,0,170), Vector3.new(187,0,170),
  Vector3.new(199,0,162), Vector3.new(199,0,11),
  Vector3.new(187,0,7),
}

type TrafficVehicle = {
  model: Model,
  route: {Vector3},
  cumulative: {number},
  totalLength: number,
  progress: number,
  speed: number,
  seat: VehicleSeat,
  driver: Model?,
  driverHumanoid: Humanoid?,
  driveForce: VectorForce,
  steering: AngularVelocity,
  stolen: boolean,
  vehicleClass: string,
}

local vehicles: {TrafficVehicle} = {}

local SKINS = {
  Color3.fromRGB(239,190,153), Color3.fromRGB(205,151,112),
  Color3.fromRGB(164,111,78), Color3.fromRGB(119,79,57),
  Color3.fromRGB(235,205,177), Color3.fromRGB(190,133,97),
}
local SHIRTS = {
  Color3.fromRGB(52,91,124), Color3.fromRGB(150,72,61),
  Color3.fromRGB(62,105,79), Color3.fromRGB(115,91,143),
  Color3.fromRGB(190,145,66), Color3.fromRGB(75,83,88),
}
local NAMES = {"Eduardo","Paulo","Renata","Bruno","Aline","Marcos","Júlia","Caio","Larissa","Mateus"}

local function makePart(parent: Instance, name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material, transparency: number?, chassis: BasePart?): Part
  local part = Instance.new("Part")
  part.Name = name
  part.Size = size
  part.CFrame = if chassis then chassis.CFrame * CFrame.new(offset) else CFrame.new(offset)
  part.Color = color
  part.Material = material
  part.Transparency = transparency or 0
  part.Anchored = false
  part.CanCollide = false
  part.CanTouch = false
  part.CanQuery = true
  part.Massless = chassis ~= nil
  part.Parent = parent
  if chassis then
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = chassis
    weld.Part1 = part
    weld.Parent = part
  end
  return part
end

local function createDriver(parent: Instance, seat: VehicleSeat, index: number): (Model?, Humanoid?)
  local description = Instance.new("HumanoidDescription")
  local skin = SKINS[(index - 1) % #SKINS + 1]
  local shirt = SHIRTS[(index - 1) % #SHIRTS + 1]
  description.HeadColor = skin
  description.LeftArmColor = skin
  description.RightArmColor = skin
  description.LeftLegColor = Color3.fromRGB(43,47,49)
  description.RightLegColor = Color3.fromRGB(43,47,49)
  description.TorsoColor = shirt
  description.BodyTypeScale = 0.25
  description.HeightScale = 0.92
  description.WidthScale = 0.92
  description.HeadScale = 0.95

  local ok, result = pcall(function()
    return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
  end)
  description:Destroy()
  if not ok or not result or not result:IsA("Model") then
    warn("[OUTLAND][TRAFFIC] Não foi possível gerar o avatar do motorista NPC.")
    return nil, nil
  end

  local character = result :: Model
  character.Name = "Motorista NPC - " .. NAMES[(index - 1) % #NAMES + 1]
  character:SetAttribute("IsOutlandNPC", true)
  character:SetAttribute("Role", "Motorista de trânsito")
  character:SetAttribute("TrafficDriver", true)
  character.Parent = parent
  local humanoid = character:FindFirstChildOfClass("Humanoid")
  local root = character:FindFirstChild("HumanoidRootPart")
  if not humanoid or not root or not root:IsA("BasePart") then
    character:Destroy()
    return nil, nil
  end
  humanoid.DisplayName = NAMES[(index - 1) % #NAMES + 1]
  humanoid.BreakJointsOnDeath = false
  for _, descendant in character:GetDescendants() do
    if descendant:IsA("BasePart") then
      descendant.CanCollide = false
      descendant.CanTouch = false
    end
  end
  character:PivotTo(seat.CFrame * CFrame.new(0, 0.9, 0))
  seat:Sit(humanoid)
  return character, humanoid
end

local function buildPath(route: {Vector3}): ({number}, number)
  local cumulative = {0}
  local total = 0
  for i = 1, #route do
    local nextIndex = (i % #route) + 1
    total += (route[nextIndex] - route[i]).Magnitude
    table.insert(cumulative, total)
  end
  return cumulative, total
end

local function samplePath(vehicle: TrafficVehicle): (Vector3, Vector3)
  local distance = vehicle.progress % vehicle.totalLength
  for i = 1, #vehicle.route do
    local nextIndex = (i % #vehicle.route) + 1
    local startDistance = vehicle.cumulative[i]
    local endDistance = vehicle.cumulative[i + 1] or vehicle.totalLength
    if distance <= endDistance then
      local segmentLength = math.max(0.001, endDistance - startDistance)
      local alpha = math.clamp((distance - startDistance) / segmentLength, 0, 1)
      local a, b = vehicle.route[i], vehicle.route[nextIndex]
      return a:Lerp(b, alpha), (b - a).Unit
    end
  end
  return vehicle.route[1], Vector3.new(1, 0, 0)
end

local function createVehicle(parent: Instance, index: number, vehicleClass: string): TrafficVehicle
  local model = Instance.new("Model")
  model.Name = string.format("Trânsito NPC - %s %02d", vehicleClass, index)
  model:SetAttribute("IsNPCVehicle", true)
  model:SetAttribute("VehicleClass", vehicleClass)
  model:SetAttribute("AIState", "Patrulhando vias")

  local length, width, height = 15.5, 8.2, 1.25
  if vehicleClass == "Caminhão" then length, width, height = 25, 10.2, 1.55 end
  if vehicleClass == "Motocicleta" then length, width, height = 9, 3.8, 0.9 end
  local colors = {
    Color3.fromRGB(49,92,125), Color3.fromRGB(153,62,52),
    Color3.fromRGB(105,111,109), Color3.fromRGB(183,153,75),
    Color3.fromRGB(69,105,77), Color3.fromRGB(223,220,207),
  }
  local color = colors[(index - 1) % #colors + 1]

  local chassis = Instance.new("Part")
  chassis.Name = "Chassi"
  chassis.Size = Vector3.new(width, height, length)
  chassis.CFrame = CFrame.new(0, 0, 0)
  chassis.Color = Color3.fromRGB(36,40,41)
  chassis.Material = Enum.Material.Metal
  chassis.Anchored = false
  chassis.CanCollide = true
  chassis.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.85, 0.05, 1, 1)
  chassis.Parent = model
  model.PrimaryPart = chassis

  local attachment = Instance.new("Attachment")
  attachment.Name = "DriveAttachment"
  attachment.Parent = chassis
  local force = Instance.new("VectorForce")
  force.Name = "DriveForce"
  force.Attachment0 = attachment
  force.RelativeTo = Enum.ActuatorRelativeTo.World
  force.ApplyAtCenterOfMass = true
  force.Parent = chassis
  local steering = Instance.new("AngularVelocity")
  steering.Name = "Steering"
  steering.Attachment0 = attachment
  steering.RelativeTo = Enum.ActuatorRelativeTo.World
  steering.MaxTorque = 1000000
  steering.Parent = chassis

  if vehicleClass == "Motocicleta" then
    -- Moto de rua com rodas verticais, suspensão, tanque, banco e escapamento.
    for _, z in {-3.15, 3.15} do
      local wheel = makePart(model, "Roda da motocicleta", Vector3.new(0.72,1.75,1.75), Vector3.new(0,0.05,z), Color3.fromRGB(22,24,25), Enum.Material.Rubber, nil, chassis)
      wheel.Shape = Enum.PartType.Cylinder
      wheel.CFrame = wheel.CFrame * CFrame.Angles(0,0,math.rad(90))
    end
    makePart(model, "Tanque de combustível", Vector3.new(2.25,1.05,2.6), Vector3.new(0,1.25,-0.15), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Banco do piloto", Vector3.new(1.8,0.45,2.8), Vector3.new(0,1.35,1.65), Color3.fromRGB(30,31,32), Enum.Material.Fabric, nil, chassis)
    makePart(model, "Rabeta", Vector3.new(1.8,0.65,1.5), Vector3.new(0,1.25,2.65), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Bloco do motor", Vector3.new(1.7,1.25,1.8), Vector3.new(0,0.55,0.9), Color3.fromRGB(75,79,78), Enum.Material.Metal, nil, chassis)
    makePart(model, "Garfo dianteiro", Vector3.new(0.22,2.45,0.22), Vector3.new(0,1.05,-2.7), Color3.fromRGB(160,164,161), Enum.Material.Metal, nil, chassis)
    makePart(model, "Guidão", Vector3.new(3.0,0.18,0.18), Vector3.new(0,2.25,-2.5), Color3.fromRGB(35,38,39), Enum.Material.Metal, nil, chassis)
    makePart(model, "Farol dianteiro", Vector3.new(1.05,1.05,0.35), Vector3.new(0,1.9,-3.0), Color3.fromRGB(255,238,183), Enum.Material.Neon, nil, chassis)
    makePart(model, "Paralama dianteiro", Vector3.new(1.7,0.22,1.8), Vector3.new(0,0.9,-3.1), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Escapamento", Vector3.new(0.35,0.35,3.1), Vector3.new(1.05,0.45,1.5), Color3.fromRGB(115,119,116), Enum.Material.Metal, nil, chassis)
    makePart(model, "Lanterna traseira", Vector3.new(0.8,0.45,0.25), Vector3.new(0,1.35,3.35), Color3.fromRGB(195,45,39), Enum.Material.Neon, nil, chassis)
  elseif vehicleClass == "Caminhão" then
    -- Cabine separada do baú, com para-brisa, espelhos, grade e seis rodas.
    makePart(model, "Chassi alongado", Vector3.new(width-0.5,1.1,length-0.5), Vector3.new(0,0.2,0), Color3.fromRGB(48,51,51), Enum.Material.Metal, nil, chassis)
    makePart(model, "Cabine do caminhão", Vector3.new(width-0.8,3.6,7.2), Vector3.new(0,2.15,-7.0), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Teto da cabine", Vector3.new(width-1.3,0.55,6.7), Vector3.new(0,4.0,-7.0), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Para-brisa panorâmico", Vector3.new(width-1.5,2.0,0.2), Vector3.new(0,2.9,-10.65), Color3.fromRGB(93,145,163), Enum.Material.Glass, 0.28, chassis)
    makePart(model, "Vidro traseiro cabine", Vector3.new(width-1.6,1.5,0.2), Vector3.new(0,2.8,-3.35), Color3.fromRGB(93,145,163), Enum.Material.Glass, 0.35, chassis)
    for _, side in {-1,1} do
      makePart(model, "Janela lateral cabine", Vector3.new(0.18,1.9,3.2), Vector3.new(side*(width/2-0.35),2.9,-7.0), Color3.fromRGB(93,145,163), Enum.Material.Glass, 0.3, chassis)
      makePart(model, "Retrovisor do caminhão", Vector3.new(0.35,1.2,0.35), Vector3.new(side*(width/2+0.25),2.5,-10.0), Color3.fromRGB(38,43,44), Enum.Material.Metal, nil, chassis)
    end
    makePart(model, "Baú de carga", Vector3.new(width-0.7,6.8,12.8), Vector3.new(0,4.0,4.0), Color3.fromRGB(190,191,184), Enum.Material.Metal, nil, chassis)
    for sideSign=-1,1,2 do
      makePart(model, "Faixa lateral refletiva", Vector3.new(0.08,0.45,11.8), Vector3.new(sideSign*(width/2-0.25),1.4,4.0), Color3.fromRGB(210,72,53), Enum.Material.Neon, nil, chassis)
    end
    makePart(model, "Grade frontal", Vector3.new(4.2,1.25,0.18), Vector3.new(0,1.1,-10.9), Color3.fromRGB(35,39,40), Enum.Material.Metal, nil, chassis)
    for _, side in {-1,1} do
      makePart(model, "Farol do caminhão", Vector3.new(1.1,0.75,0.2), Vector3.new(side*3.6,1.35,-10.95), Color3.fromRGB(255,239,183), Enum.Material.Neon, nil, chassis)
      for _, z in {-9.0,0.0,9.0} do
        local wheel = makePart(model, "Pneu de caminhão", Vector3.new(1.5,1.8,1.8), Vector3.new(side*(width/2-0.1),0.0,z), Color3.fromRGB(22,24,25), Enum.Material.Rubber, nil, chassis)
        wheel.Shape = Enum.PartType.Cylinder
        wheel.CFrame = wheel.CFrame * CFrame.Angles(0,0,math.rad(90))
      end
    end
  else
    -- Automóvel com capô, cabine envidraçada, portas, maçanetas e acabamento.
    makePart(model, "Base da carroceria", Vector3.new(width-0.3,1.0,length-0.8), Vector3.new(0,0.75,0), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Capô", Vector3.new(width-0.7,0.65,3.8), Vector3.new(0,1.45,-(length/2-2.5)), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Porta-malas", Vector3.new(width-0.7,0.65,3.0), Vector3.new(0,1.4,length/2-2.0), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Teto", Vector3.new(width-1.6,0.65,6.2), Vector3.new(0,3.8,0.1), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Para-brisa dianteiro", Vector3.new(width-1.9,1.85,0.18), Vector3.new(0,2.9,-3.15), Color3.fromRGB(91,145,163), Enum.Material.Glass, 0.28, chassis)
    makePart(model, "Vidro traseiro", Vector3.new(width-1.9,1.65,0.18), Vector3.new(0,2.85,3.25), Color3.fromRGB(91,145,163), Enum.Material.Glass, 0.32, chassis)
    for _, side in {-1,1} do
      makePart(model, "Porta lateral", Vector3.new(0.28,1.7,5.8), Vector3.new(side*(width/2-0.08),1.55,0.1), color, Enum.Material.Metal, nil, chassis)
      makePart(model, "Vidro lateral dianteiro", Vector3.new(0.16,1.35,2.55), Vector3.new(side*(width/2-0.05),2.9,-1.45), Color3.fromRGB(91,145,163), Enum.Material.Glass, 0.3, chassis)
      makePart(model, "Vidro lateral traseiro", Vector3.new(0.16,1.35,2.45), Vector3.new(side*(width/2-0.05),2.9,1.45), Color3.fromRGB(91,145,163), Enum.Material.Glass, 0.3, chassis)
      makePart(model, "Retrovisor", Vector3.new(0.45,0.5,0.6), Vector3.new(side*(width/2+0.2),2.3,-2.7), Color3.fromRGB(33,38,39), Enum.Material.Metal, nil, chassis)
      makePart(model, "Maçaneta", Vector3.new(0.12,0.18,0.8), Vector3.new(side*(width/2+0.09),1.9,0.1), Color3.fromRGB(194,197,188), Enum.Material.Metal, nil, chassis)
      for _, z in {-length/2+2.5,length/2-2.5} do
        local wheel = makePart(model, "Pneu", Vector3.new(1.65,1.9,1.9), Vector3.new(side*(width/2-0.1),0.0,z), Color3.fromRGB(22,24,25), Enum.Material.Rubber, nil, chassis)
        wheel.Shape = Enum.PartType.Cylinder
        wheel.CFrame = wheel.CFrame * CFrame.Angles(0,0,math.rad(90))
      end
      makePart(model, "Farol dianteiro", Vector3.new(1.2,0.55,0.18), Vector3.new(side*2.7,1.25,-length/2+0.05), Color3.fromRGB(255,239,184), Enum.Material.Neon, nil, chassis)
      makePart(model, "Lanterna traseira", Vector3.new(1.1,0.5,0.18), Vector3.new(side*2.7,1.25,length/2-0.05), Color3.fromRGB(190,47,38), Enum.Material.Neon, nil, chassis)
    end
    makePart(model, "Para-choque dianteiro", Vector3.new(width+0.3,0.5,0.45), Vector3.new(0,0.65,-length/2-0.1), Color3.fromRGB(39,43,44), Enum.Material.Metal, nil, chassis)
    makePart(model, "Para-choque traseiro", Vector3.new(width+0.3,0.5,0.45), Vector3.new(0,0.65,length/2+0.1), Color3.fromRGB(39,43,44), Enum.Material.Metal, nil, chassis)
    makePart(model, "Grade frontal", Vector3.new(2.6,0.65,0.15), Vector3.new(0,1.05,-length/2), Color3.fromRGB(29,32,33), Enum.Material.Metal, nil, chassis)
  end

  local seat = Instance.new("VehicleSeat")
  seat.Name = "DriverSeat"
  seat.Size = Vector3.new(2,0.8,2)
  seat.CFrame = chassis.CFrame * CFrame.new(0,0.8,-1.0)
  seat.Anchored = false
  seat.CanCollide = false
  seat.Parent = model
  local seatWeld = Instance.new("WeldConstraint")
  seatWeld.Part0 = chassis
  seatWeld.Part1 = seat
  seatWeld.Parent = seat

  local prompt = Instance.new("ProximityPrompt")
  prompt.Name = "RoubarVeiculo"
  prompt.ActionText = "Render NPC e roubar"
  prompt.ObjectText = vehicleClass
  prompt.HoldDuration = 1.4
  prompt.MaxActivationDistance = 9
  prompt.RequiresLineOfSight = false
  prompt.Parent = chassis

  model.Parent = parent
  local route = if index % 2 == 0 then ROUTE_NORTH else ROUTE_SOUTH
  local cumulative, total = buildPath(route)
  local vehicle: TrafficVehicle = {
    model = model,
    route = route,
    cumulative = cumulative,
    totalLength = total,
    progress = 0,
    speed = if vehicleClass == "Caminhão" then 13 else if vehicleClass == "Motocicleta" then 23 else 19 + (index % 4) * 2,
    seat = seat,
    driver = nil,
    driverHumanoid = nil,
    driveForce = force,
    steering = steering,
    stolen = false,
    vehicleClass = vehicleClass,
  }

  prompt.Triggered:Connect(function(player: Player)
    if vehicle.stolen or not model.Parent or not player.Character then return end
    local playerHumanoid = player.Character:FindFirstChildOfClass("Humanoid")
    local playerRoot = player.Character:FindFirstChild("HumanoidRootPart")
    if not playerHumanoid or playerHumanoid.Health <= 0 or not playerRoot or not playerRoot:IsA("BasePart") then return end
    if (playerRoot.Position - chassis.Position).Magnitude > 11 then return end
    vehicle.stolen = true
    model:SetAttribute("AIState", "Roubado por jogador")
    prompt.Enabled = false
    if vehicle.driverHumanoid then
      vehicle.driverHumanoid.Sit = false
      vehicle.driverHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    task.delay(0.8, function()
      if vehicle.driver and vehicle.driver.Parent then vehicle.driver:Destroy() end
      vehicle.driver = nil
      vehicle.driverHumanoid = nil
    end)
    task.spawn(function()
      local deadline = os.clock() + 2.5
      while seat.Parent and playerHumanoid.Parent and playerHumanoid.Health > 0 and seat.Occupant ~= nil and os.clock() < deadline do
        task.wait(0.1)
      end
      if seat.Parent and playerHumanoid.Parent and playerHumanoid.Health > 0 and seat.Occupant == nil then
        seat:Sit(playerHumanoid)
        pcall(function() chassis:SetNetworkOwner(player) end)
      end
    end)
  end)

  local driver, driverHumanoid = createDriver(model, seat, index)
  vehicle.driver = driver
  vehicle.driverHumanoid = driverHumanoid
  pcall(function() chassis:SetNetworkOwner(nil) end)
  return vehicle
end

function TrafficService.Initialize()
  if started then return end
  started = true
  local world = Workspace:WaitForChild("OUTLAND_World", 90)
  if not world then
    warn("[OUTLAND][TRAFFIC][FATAL] Mapa não carregado; trânsito não iniciado.")
    started = false
    return
  end
  local folder = world:FindFirstChild("07 - Trânsito autônomo") or Instance.new("Folder")
  folder.Name = "07 - Trânsito autônomo"
  folder.Parent = world

  local classes = {"Carro","Carro","Caminhão","Carro","Motocicleta","Carro","Carro","Caminhão","Carro","Motocicleta"}
  local created = 0
  for direction, route in {ROUTE_NORTH, ROUTE_SOUTH} do
    local cumulative, total = buildPath(route)
    for i = 1, 10 do
      local index = (direction - 1) * 10 + i
      local vehicle = createVehicle(folder, index, classes[(i - 1) % #classes + 1])
      vehicle.route = route
      vehicle.cumulative = cumulative
      vehicle.totalLength = total
      vehicle.progress = ((i - 1) / 10) * total
      table.insert(vehicles, vehicle)
      created += 1
      task.wait(0.08)
    end
  end

  RunService.Heartbeat:Connect(function(dt)
    for _, vehicle in vehicles do
      local model = vehicle.model
      local chassis = model.PrimaryPart
      if not model.Parent or not chassis then continue end
      if not vehicle.stolen then
        vehicle.progress += vehicle.speed * dt
        local position, direction = samplePath(vehicle)
        local target = position + direction * 3
        local pose = CFrame.lookAt(position + Vector3.new(0,1.1,0), target + Vector3.new(0,1.1,0))
        model:PivotTo(pose)
        chassis.AssemblyLinearVelocity = Vector3.zero
        chassis.AssemblyAngularVelocity = Vector3.zero
      else
        local seat = vehicle.seat
        local occupant = seat.Occupant
        if occupant then
          local throttle = seat.ThrottleFloat
          local steer = seat.SteerFloat
          local velocity = chassis.AssemblyLinearVelocity
          local horizontal = Vector3.new(velocity.X,0,velocity.Z)
          local forward = chassis.CFrame.LookVector
          local acceleration = if vehicle.vehicleClass == "Caminhão" then 22 else if vehicle.vehicleClass == "Motocicleta" then 34 else 30
          vehicle.driveForce.Force = forward * (throttle * acceleration * chassis.AssemblyMass) - horizontal * (if math.abs(throttle) > 0.05 then 0.25 else 1.1) * chassis.AssemblyMass
          vehicle.steering.AngularVelocity = Vector3.new(0,-steer * math.clamp(horizontal.Magnitude / 10,0,1.8),0)
        else
          vehicle.driveForce.Force = Vector3.zero
          vehicle.steering.AngularVelocity = Vector3.zero
        end
      end
    end
  end)
  print(string.format("[OUTLAND][TRAFFIC] %d veículos NPC (carros, caminhões e motos) nas rotas das ruas; abordagem e roubo habilitados.", created))
end

return TrafficService
