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
  part.CFrame = CFrame.new(offset)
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
  description.BodyTypeScale = 0.15
  description.HeightScale = 1
  description.WidthScale = 0.95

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
  character:PivotTo(seat.CFrame * CFrame.new(0, 1.2, 0))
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

  local length, width, height = 11.5, 6.6, 1
  if vehicleClass == "Caminhão" then length, width, height = 19, 7.5, 1.4 end
  if vehicleClass == "Motocicleta" then length, width, height = 6.2, 2.4, 0.8 end
  local colors = {
    Color3.fromRGB(49,92,125), Color3.fromRGB(153,62,52),
    Color3.fromRGB(105,111,109), Color3.fromRGB(183,153,75),
    Color3.fromRGB(69,105,77), Color3.fromRGB(223,220,207),
  }
  local color = colors[(index - 1) % #colors + 1]

  local chassis = Instance.new("Part")
  chassis.Name = "Chassi"
  chassis.Size = Vector3.new(width, height, length)
  chassis.CFrame = CFrame.new(0, 2, 0)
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
    makePart(model, "Tanque", Vector3.new(1.6,0.8,1.8), Vector3.new(0,2.7,-0.2), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Assento", Vector3.new(1.3,0.35,1.8), Vector3.new(0,2.9,1.1), Color3.fromRGB(30,31,32), Enum.Material.Fabric, nil, chassis)
    for _, z in {-2.35,2.35} do
      local wheel = makePart(model, "Pneu", Vector3.new(0.65,1.25,1.25), Vector3.new(0,0.85,z), Color3.fromRGB(22,24,25), Enum.Material.Rubber, nil, chassis)
      wheel.Shape = Enum.PartType.Cylinder
    end
    makePart(model, "Guidão", Vector3.new(2.2,0.15,0.15), Vector3.new(0,2.9,-2.1), Color3.fromRGB(35,38,39), Enum.Material.Metal, nil, chassis)
  else
    makePart(model, "Carroceria", Vector3.new(width - 0.4,1.2,length - 2.4), Vector3.new(0,1.0,0), color, Enum.Material.Metal, nil, chassis)
    makePart(model, "Capô", Vector3.new(width - 0.7,0.55,3.0), Vector3.new(0,1.7,-(length/2 - 2)), color, Enum.Material.Metal, nil, chassis)
    if vehicleClass == "Caminhão" then
      makePart(model, "Baú de carga", Vector3.new(width - 0.5,5.0,10.5), Vector3.new(0,3.8,3.3), Color3.fromRGB(185,187,181), Enum.Material.Metal, nil, chassis)
    else
      makePart(model, "Teto", Vector3.new(width - 1.2,0.55,4.8), Vector3.new(0,2.5,0.25), color, Enum.Material.Metal, nil, chassis)
      makePart(model, "Para-brisa", Vector3.new(width - 1.4,1.5,0.16), Vector3.new(0,2.0,-2.2), Color3.fromRGB(100,145,160), Enum.Material.Glass, 0.38, chassis)
      makePart(model, "Vidro traseiro", Vector3.new(width - 1.4,1.4,0.16), Vector3.new(0,2.0,2.45), Color3.fromRGB(100,145,160), Enum.Material.Glass, 0.42, chassis)
    end
    for _, side in {-1,1} do
      for _, z in {-length/2 + 2, length/2 - 2} do
        local wheel = makePart(model, "Pneu", Vector3.new(1.25,1.35,1.35), Vector3.new(side*(width/2 - 0.2),0.8,z), Color3.fromRGB(22,24,25), Enum.Material.Rubber, nil, chassis)
        wheel.Shape = Enum.PartType.Cylinder
      end
    end
  end

  local seat = Instance.new("VehicleSeat")
  seat.Name = "DriverSeat"
  seat.Size = Vector3.new(2,0.8,2)
  seat.CFrame = chassis.CFrame * CFrame.new(0,2.0,-0.5)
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

  local driver, driverHumanoid = createDriver(parent, seat, index)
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

  local classes = {"Carro","Carro","Carro","Carro","Caminhão","Motocicleta","Carro","Carro","Caminhão","Motocicleta"}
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
