--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("VehicleCatalog"))
local Services = script.Parent
local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))

local VehicleService = {}
local activeVehicles: { [number]: Model } = {}
local busy: { [number]: boolean } = {}
local fuel: { [number]: number } = {}
local remote: RemoteFunction

local function owns(list: { string }, id: string): boolean
  return table.find(list, id) ~= nil
end

local function snapshot(player: Player)
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return nil end
  local vehicles, properties = {}, {}
  for _, id in profile.ownedVehicles do
    local def = Catalog.Vehicles[id]
    if def then table.insert(vehicles, { id = id, name = def.name, price = def.price, fuel = fuel[player.UserId] or def.maxFuel }) end
  end
  for _, id in profile.ownedProperties do
    local def = Catalog.Properties[id]
    if def then table.insert(properties, { id = id, name = def.name, kind = def.kind, price = def.price }) end
  end
  return { vehicles = vehicles, properties = properties, active = activeVehicles[player.UserId] ~= nil }
end

local function isNear(player: Player, position: Vector3, radius: number): boolean
  local character = player.Character
  local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
  return root ~= nil and root:IsA("BasePart") and (root.Position - position).Magnitude <= radius
end

local function destroyVehicle(userId: number)
  local model = activeVehicles[userId]
  if model then model:Destroy() end
  activeVehicles[userId] = nil
end

local function createVehicle(player: Player, requestedVehicleId: string?, rental: boolean?): (boolean, string)
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return false, "Perfil indisponível." end
  if not rental and #profile.ownedVehicles == 0 then return false, "Você não possui veículos." end
  if activeVehicles[player.UserId] then return false, "Guarde o veículo atual antes de retirar outro." end
  local vehicleId = requestedVehicleId or profile.ownedVehicles[1]
  if not rental and (typeof(vehicleId) ~= "string" or not owns(profile.ownedVehicles, vehicleId)) then return false, "Você não possui esse veículo." end
  local def = Catalog.Vehicles[vehicleId]
  if not def then return false, "Modelo indisponível." end
  local remainingFuel = if rental then def.maxFuel else (profile.vehicleFuel and profile.vehicleFuel[vehicleId] or def.maxFuel)
  fuel[player.UserId] = remainingFuel
  if remainingFuel <= 0 then return false, "Veículo sem combustível." end

  local model = Instance.new("Model")
  model.Name = player.Name .. " - " .. def.name
  model:SetAttribute("OwnerUserId", player.UserId)
  model:SetAttribute("VehicleId", vehicleId)
  model:SetAttribute("Fuel", remainingFuel)
  model:SetAttribute("Rental", rental == true)
  local chassis = Instance.new("Part")
  chassis.Name = "Chassis"; chassis.Size = Vector3.new(7, 1.2, 11)
  chassis.Position = Catalog.VehicleSpawnPosition + Vector3.new(0, 1.1, 0)
  chassis.Color = def.color or Color3.fromRGB(55, 94, 107); chassis.Material = Enum.Material.Metal
  chassis.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.85, 0.05, 1, 1)
  chassis.Anchored = false; chassis.Parent = model
  local driveAttachment = Instance.new("Attachment")
  driveAttachment.Name = "DriveAttachment"
  driveAttachment.Parent = chassis
  local drive = Instance.new("VectorForce")
  drive.Name = "DriveForce"
  drive.Attachment0 = driveAttachment
  drive.RelativeTo = Enum.ActuatorRelativeTo.World
  drive.ApplyAtCenterOfMass = true
  drive.Force = Vector3.zero
  drive.Parent = chassis
  local steering = Instance.new("AngularVelocity")
  steering.Name = "Steering"
  steering.Attachment0 = driveAttachment
  steering.RelativeTo = Enum.ActuatorRelativeTo.World
  steering.MaxTorque = 1000000
  steering.AngularVelocity = Vector3.zero
  steering.Parent = chassis
  local seat = Instance.new("VehicleSeat")
  seat.Name = "DriverSeat"; seat.Size = Vector3.new(2, 0.8, 2)
  seat.Position = chassis.Position + Vector3.new(0, 2.15, 0)
  seat.MaxSpeed = def.maxSpeed; seat.Torque = 9000; seat.TurnSpeed = 2
  seat.Anchored = false; seat.Parent = model
  local weld = Instance.new("WeldConstraint"); weld.Part0 = chassis; weld.Part1 = seat; weld.Parent = chassis
  local driverPrompt = Instance.new("ProximityPrompt")
  driverPrompt.Name = "EntrarNoVeiculo"
  driverPrompt.ActionText = "Dirigir"
  driverPrompt.ObjectText = def.name
  driverPrompt.HoldDuration = 0.2
  driverPrompt.MaxActivationDistance = 8
  driverPrompt.RequiresLineOfSight = false
  driverPrompt.Parent = seat
  driverPrompt.Triggered:Connect(function(occupant: Player)
    if occupant.UserId ~= player.UserId then return end
    local character = occupant.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 and seat.Occupant == nil then
      seat:Sit(humanoid)
    end
  end)
  for _, offset in { Vector3.new(-3.2, -0.2, -3.5), Vector3.new(3.2, -0.2, -3.5), Vector3.new(-3.2, -0.2, 3.5), Vector3.new(3.2, -0.2, 3.5) } do
    local wheel = Instance.new("Part")
    wheel.Name = "Roda"; wheel.Shape = Enum.PartType.Cylinder; wheel.Size = Vector3.new(1.2, 1.3, 1.3)
    wheel.CFrame = CFrame.new(chassis.Position + offset)
    wheel.Color = Color3.fromRGB(25, 27, 28); wheel.Material = Enum.Material.Rubber
    wheel.CanCollide = false; wheel.Anchored = false; wheel.Parent = model
    local wheelWeld = Instance.new("WeldConstraint"); wheelWeld.Part0 = chassis; wheelWeld.Part1 = wheel; wheelWeld.Parent = chassis
  end
  local function addDetail(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material, transparency: number?)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = chassis.CFrame * CFrame.new(offset)
    part.Color = color
    part.Material = material
    part.Transparency = transparency or 0
    part.Anchored = false
    part.CanCollide = false
    part.Massless = true
    part.Parent = model
    local constraint = Instance.new("WeldConstraint")
    constraint.Part0 = chassis
    constraint.Part1 = part
    constraint.Parent = chassis
    return part
  end

  -- Carroceria segmentada para dar silhueta de automóvel, cabine e vidros.
  addDetail("Base da carroceria", Vector3.new(6.5, 1.05, 9.6), Vector3.new(0, 0.72, 0), chassis.Color, Enum.Material.Metal)
  addDetail("Capô", Vector3.new(6.2, 0.65, 3.0), Vector3.new(0, 1.45, -3.25), chassis.Color, Enum.Material.Metal)
  addDetail("Porta-malas", Vector3.new(6.2, 0.65, 2.5), Vector3.new(0, 1.45, 3.45), chassis.Color, Enum.Material.Metal)
  addDetail("Teto", Vector3.new(5.5, 0.65, 5.1), Vector3.new(0, 3.0, 0.15), chassis.Color, Enum.Material.Metal)
  addDetail("Para-brisa dianteiro", Vector3.new(5.35, 1.75, 0.18), Vector3.new(0, 2.2, -2.45), Color3.fromRGB(105, 151, 164), Enum.Material.Glass, 0.38)
  addDetail("Vidro traseiro", Vector3.new(5.2, 1.5, 0.18), Vector3.new(0, 2.2, 2.65), Color3.fromRGB(105, 151, 164), Enum.Material.Glass, 0.4)
  for _, side in {-1, 1} do
    addDetail("Lateral inferior", Vector3.new(0.28, 1.7, 5.0), Vector3.new(side * 3.08, 1.65, 0.15), chassis.Color, Enum.Material.Metal)
    addDetail("Vidro lateral", Vector3.new(0.16, 1.25, 4.45), Vector3.new(side * 3.02, 2.45, 0.15), Color3.fromRGB(105, 151, 164), Enum.Material.Glass, 0.42)
    addDetail("Retrovisor", Vector3.new(0.55, 0.5, 0.7), Vector3.new(side * 3.45, 2.25, -2.05), Color3.fromRGB(39, 45, 47), Enum.Material.Metal)
  end
  addDetail("Para-choque dianteiro", Vector3.new(6.8, 0.55, 0.55), Vector3.new(0, 0.6, -5.45), Color3.fromRGB(43, 47, 48), Enum.Material.Metal)
  addDetail("Para-choque traseiro", Vector3.new(6.8, 0.55, 0.55), Vector3.new(0, 0.6, 5.45), Color3.fromRGB(43, 47, 48), Enum.Material.Metal)
  addDetail("Grade frontal", Vector3.new(2.8, 0.75, 0.12), Vector3.new(0, 1.05, -5.02), Color3.fromRGB(28, 31, 32), Enum.Material.Metal)
  for _, side in {-1, 1} do
    local headlight = addDetail("Farol dianteiro", Vector3.new(1.2, 0.55, 0.18), Vector3.new(side * 2.35, 1.25, -5.02), Color3.fromRGB(255, 239, 184), Enum.Material.Neon)
    local lamp = Instance.new("PointLight")
    lamp.Color = Color3.fromRGB(255, 239, 190)
    lamp.Brightness = 0.65
    lamp.Range = 13
    lamp.Parent = headlight
    addDetail("Lanterna traseira", Vector3.new(1.15, 0.55, 0.18), Vector3.new(side * 2.35, 1.25, 5.02), Color3.fromRGB(190, 47, 38), Enum.Material.Neon)
  end
  model.PrimaryPart = chassis
  model.Parent = workspace:FindFirstChild("OUTLAND_World") or workspace
  chassis:SetNetworkOwner(nil)
  model:PivotTo(CFrame.new(Catalog.VehicleSpawnPosition + Vector3.new(0, 1.1, 0)))
  activeVehicles[player.UserId] = model
  seat:GetPropertyChangedSignal("Occupant"):Connect(function()
    local humanoid = seat.Occupant
    if humanoid and humanoid.Parent then
      local occupant = Players:GetPlayerFromCharacter(humanoid.Parent)
      if occupant and occupant.UserId ~= player.UserId then humanoid.Sit = false end
    end
  end)
  return true, "Veículo retirado da garagem."
end

local function action(player: Player, name: any, payload: any)
  if typeof(name) ~= "string" or typeof(payload) ~= "table" then return false, "Solicitação inválida.", nil end
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return false, "Perfil indisponível.", nil end
  if busy[player.UserId] then return false, "Aguarde a operação anterior.", nil end
  busy[player.UserId] = true
  local success, message = false, "Ação inválida."
  local oldCash = profile.cash
  local oldVehicles = table.clone(profile.ownedVehicles)
  local oldProperties = table.clone(profile.ownedProperties)
  local oldFuel = fuel[player.UserId]
  local oldVehicleFuel = table.clone(profile.vehicleFuel or {})
  local ok, err = pcall(function()
    if name == "snapshot" then success, message = true, "Dados atualizados."
    elseif name == "buyVehicle" then
      local id = payload.id
      local def = if typeof(id) == "string" then Catalog.Vehicles[id] else nil
      if not def then message = "Veículo indisponível."
      elseif owns(profile.ownedVehicles, id) then message = "Você já possui esse veículo."
      elseif profile.cash < def.price then message = "Dinheiro em espécie insuficiente."
      else
        profile.cash -= def.price; table.insert(profile.ownedVehicles, id); fuel[player.UserId] = def.maxFuel
        success, message = true, "Veículo comprado."
      end
    elseif name == "buyProperty" then
      local id = payload.id
      local def = if typeof(id) == "string" then Catalog.Properties[id] else nil
      if not def then message = "Propriedade indisponível."
      elseif not isNear(player, def.position, 55) then message = "Aproxime-se do imóvel para concluir a compra."
      elseif owns(profile.ownedProperties, id) then message = "Você já possui essa propriedade."
      elseif profile.cash < def.price then message = "Dinheiro em espécie insuficiente."
      else
        profile.cash -= def.price; table.insert(profile.ownedProperties, id)
        success, message = true, "Propriedade adquirida."
      end
    elseif name == "spawn" then
      if not isNear(player, Catalog.GaragePosition, 28) then message = "Aproxime-se da garagem para retirar o veículo."
      else success, message = createVehicle(player, if typeof(payload.id) == "string" then payload.id else nil) end
    elseif name == "rent" then
      local rentalPrice = 150
      if not isNear(player, Catalog.GaragePosition, 28) then message = "Aproxime-se da garagem para alugar um veículo."
      elseif activeVehicles[player.UserId] then message = "Guarde o veículo atual antes de alugar outro."
      elseif profile.cash < rentalPrice then message = "Dinheiro insuficiente para pagar o aluguel (R$ 150)."
      else
        profile.cash -= rentalPrice
        success, message = createVehicle(player, "Hatchback", true)
        if not success then profile.cash += rentalPrice end
      end
    elseif name == "store" then
      if not activeVehicles[player.UserId] then message = "Não há veículo ativo."
      else
        local model = activeVehicles[player.UserId]
        local vehicleId = if model then model:GetAttribute("VehicleId") else nil
        local isRental = model:GetAttribute("Rental") == true
        if typeof(vehicleId) == "string" and not isRental then profile.vehicleFuel = profile.vehicleFuel or {}; profile.vehicleFuel[vehicleId] = fuel[player.UserId] or 0 end
        if isRental then destroyVehicle(player.UserId); success, message = true, "Veículo alugado devolvido."
        elseif PlayerDataService.Save(player) then destroyVehicle(player.UserId); success, message = true, "Veículo guardado."
        else message = "Falha ao salvar combustível; veículo mantido fora da garagem." end
      end
    elseif name == "refuel" then
      if not isNear(player, Catalog.GaragePosition, 32) then message = "Abasteça na garagem municipal." else
      local model = activeVehicles[player.UserId]
      if not model then message = "Retire seu veículo primeiro."
      else
        local def = Catalog.Vehicles[model:GetAttribute("VehicleId")]
        local current = fuel[player.UserId] or 0
        local cost = math.ceil((def.maxFuel - current) * Catalog.FuelPrice)
        if cost <= 0 then message = "O tanque já está cheio."
        elseif profile.cash < cost then message = "Dinheiro insuficiente para completar o tanque."
        else
          profile.cash -= cost; fuel[player.UserId] = def.maxFuel; model:SetAttribute("Fuel", def.maxFuel)
          profile.vehicleFuel = profile.vehicleFuel or {}; profile.vehicleFuel[model:GetAttribute("VehicleId")] = def.maxFuel
          success, message = true, "Tanque abastecido."
        end
      end
      end
    else message = "Ação não reconhecida." end
  end)
  if not ok then
    profile.cash = oldCash; profile.ownedVehicles = oldVehicles; profile.ownedProperties = oldProperties
    profile.vehicleFuel = oldVehicleFuel
    fuel[player.UserId] = oldFuel
    warn("[OUTLAND][VEHICLE]", err); success, message = false, "Falha interna."
  end
  if success and name ~= "snapshot" and name ~= "spawn" and name ~= "store" then
    if not PlayerDataService.Save(player) then
      if name == "rent" then destroyVehicle(player.UserId) end
      profile.cash = oldCash; profile.ownedVehicles = oldVehicles; profile.ownedProperties = oldProperties
      fuel[player.UserId] = oldFuel; success, message = false, "Não foi possível salvar a operação."
    end
  end
  player:SetAttribute("OutlandCash", profile.cash)
  busy[player.UserId] = nil
  return success, message, snapshot(player)
end

function VehicleService.Initialize()
  local folder = ReplicatedStorage:FindFirstChild("OutlandRemotes") or Instance.new("Folder")
  folder.Name = "OutlandRemotes"; folder.Parent = ReplicatedStorage
  remote = Instance.new("RemoteFunction"); remote.Name = "VehicleAction"; remote.Parent = folder
  remote.OnServerInvoke = function(player, name, payload)
    return action(player, name, payload)
  end

  task.spawn(function()
    local world = workspace:WaitForChild("OUTLAND_World", 60)
    if not world then warn("[OUTLAND][VEHICLE] Mapa indisponível; garagem não criada."); return end
    local garage = Instance.new("Part")
    garage.Name = "Garagem Municipal"
    garage.Size = Vector3.new(24, 1, 18)
    garage.Position = Catalog.GaragePosition + Vector3.new(0, 0.5, 0)
    garage.Anchored = true
    garage.Color = Color3.fromRGB(64, 75, 72)
    garage.Material = Enum.Material.Concrete
    garage.Parent = world

    local spawnPad = Instance.new("Part")
    spawnPad.Name = "Plataforma de retirada de veículos"
    spawnPad.Size = Vector3.new(18, 1, 18)
    spawnPad.Position = Catalog.VehicleSpawnPosition + Vector3.new(0, 1, 0)
    spawnPad.Anchored = true
    spawnPad.Color = Color3.fromRGB(83, 91, 87)
    spawnPad.Material = Enum.Material.Concrete
    spawnPad.Parent = world

    local canopy = Instance.new("Part")
    canopy.Name = "Cobertura da garagem"
    canopy.Size = Vector3.new(27, 1, 21)
    canopy.Position = Catalog.GaragePosition + Vector3.new(0, 12, 0)
    canopy.Anchored = true
    canopy.Color = Color3.fromRGB(47, 59, 60)
    canopy.Material = Enum.Material.Metal
    canopy.Parent = world
    for _, offset in {Vector3.new(-11, 6, -8), Vector3.new(11, 6, -8), Vector3.new(-11, 6, 8), Vector3.new(11, 6, 8)} do
      local pillar = Instance.new("Part")
      pillar.Name = "Pilar da garagem"
      pillar.Size = Vector3.new(0.8, 12, 0.8)
      pillar.Position = Catalog.GaragePosition + offset
      pillar.Anchored = true
      pillar.Color = Color3.fromRGB(75, 82, 80)
      pillar.Material = Enum.Material.Metal
      pillar.Parent = world
    end
    local sign = Instance.new("Part")
    sign.Name = "Placa - Garagem Municipal"
    sign.Size = Vector3.new(16, 3, 0.5)
    sign.Position = Catalog.GaragePosition + Vector3.new(0, 9, -9.5)
    sign.Anchored = true
    sign.Color = Color3.fromRGB(31, 45, 48)
    sign.Material = Enum.Material.Metal
    sign.Parent = world
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Front
    surface.Parent = sign
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "GARAGEM MUNICIPAL"
    label.TextColor3 = Color3.fromRGB(245, 236, 207)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = surface
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Abrir garagem"; prompt.ObjectText = "Garagem municipal"
    prompt.HoldDuration = 0.5; prompt.MaxActivationDistance = 12; prompt.Parent = garage
    prompt.Triggered:Connect(function(player)
      local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
      if root and root:IsA("BasePart") and (root.Position - garage.Position).Magnitude <= 14 then
        player:SetAttribute("OutlandGarageOpen", true)
        task.delay(1, function() if player.Parent then player:SetAttribute("OutlandGarageOpen", false) end end)
      end
    end)
  end)

  RunService.Heartbeat:Connect(function(dt)
    for userId, model in activeVehicles do
      if not model.Parent then activeVehicles[userId] = nil; continue end
      local seat = model:FindFirstChild("DriverSeat")
      local chassis = model.PrimaryPart
      if seat and seat:IsA("VehicleSeat") and chassis and chassis:IsA("BasePart") then
        local drive = chassis:FindFirstChild("DriveForce")
        local steering = chassis:FindFirstChild("Steering")
        if drive and drive:IsA("VectorForce") and steering and steering:IsA("AngularVelocity") then
          local throttle = seat.ThrottleFloat
          local steer = seat.SteerFloat
          local velocity = chassis.AssemblyLinearVelocity
          local horizontal = Vector3.new(velocity.X,0,velocity.Z)
          local speed = horizontal.Magnitude
          local forward = chassis.CFrame.LookVector
          local definition = Catalog.Vehicles[model:GetAttribute("VehicleId")]
          local maxSpeed = if definition then definition.maxSpeed else 48
          local acceleration = if definition then definition.acceleration else 35
          local currentFuel = fuel[userId] or 0
          local effectiveThrottle = if currentFuel > 0 then throttle else 0
          local force = forward * (effectiveThrottle * acceleration * chassis.AssemblyMass)
          force -= horizontal * (if math.abs(throttle) > 0.05 then 0.22 else 1.15) * chassis.AssemblyMass
          if speed > maxSpeed and throttle * horizontal:Dot(forward) > 0 then
            force -= horizontal.Unit * (acceleration * chassis.AssemblyMass)
          end
          drive.Force = Vector3.new(force.X,0,force.Z)
          local steeringStrength = math.clamp(speed / 10,0,1.8)
          steering.AngularVelocity = Vector3.new(0,-steer * steeringStrength,0)
          if math.abs(throttle) > 0.05 and currentFuel > 0 then
            currentFuel = math.max(0,currentFuel - dt * math.abs(throttle) * 0.045)
            fuel[userId] = currentFuel
            model:SetAttribute("Fuel",math.floor(currentFuel))
          end
        end
      end
    end
  end)
  Players.PlayerRemoving:Connect(function(player)
    destroyVehicle(player.UserId); busy[player.UserId] = nil; fuel[player.UserId] = nil
  end)
end
return VehicleService
