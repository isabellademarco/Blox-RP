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

local function createVehicle(player: Player): (boolean, string)
  local profile = PlayerDataService.GetProfile(player)
  if not profile or #profile.ownedVehicles == 0 then return false, "Você não possui veículos." end
  if activeVehicles[player.UserId] then return false, "Guarde o veículo atual antes de retirar outro." end
  local vehicleId = profile.ownedVehicles[1]
  local def = Catalog.Vehicles[vehicleId]
  if not def then return false, "Modelo indisponível." end
  local remainingFuel = profile.vehicleFuel and profile.vehicleFuel[vehicleId] or def.maxFuel
  fuel[player.UserId] = remainingFuel
  if remainingFuel <= 0 then return false, "Veículo sem combustível." end

  local model = Instance.new("Model")
  model.Name = player.Name .. " - " .. def.name
  model:SetAttribute("OwnerUserId", player.UserId)
  model:SetAttribute("VehicleId", vehicleId)
  model:SetAttribute("Fuel", remainingFuel)
  local chassis = Instance.new("Part")
  chassis.Name = "Chassis"; chassis.Size = Vector3.new(7, 1.2, 11)
  chassis.Position = Catalog.VehicleSpawnPosition + Vector3.new(0, 2, 0)
  chassis.Color = Color3.fromRGB(55, 94, 107); chassis.Material = Enum.Material.Metal
  chassis.Anchored = false; chassis.Parent = model
  local driveAttachment = Instance.new("Attachment")
  driveAttachment.Name = "DriveAttachment"; driveAttachment.Parent = chassis
  local drive = Instance.new("LinearVelocity")
  drive.Name = "DriveVelocity"; drive.Attachment0 = driveAttachment
  drive.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
  drive.MaxForce = 120000; drive.VectorVelocity = Vector3.zero; drive.Parent = chassis
  local steering = Instance.new("AngularVelocity")
  steering.Name = "Steering"; steering.Attachment0 = driveAttachment
  steering.RelativeTo = Enum.ActuatorRelativeTo.World
  steering.MaxTorque = 90000; steering.AngularVelocity = Vector3.zero; steering.Parent = chassis
  local seat = Instance.new("VehicleSeat")
  seat.Name = "DriverSeat"; seat.Size = Vector3.new(2, 0.8, 2)
  seat.Position = chassis.Position + Vector3.new(0, 1.1, 0)
  seat.MaxSpeed = def.maxSpeed; seat.Torque = 9000; seat.TurnSpeed = 2
  seat.Anchored = false; seat.Parent = model
  local weld = Instance.new("WeldConstraint"); weld.Part0 = chassis; weld.Part1 = seat; weld.Parent = chassis
  for _, offset in { Vector3.new(-3.2, -0.2, -3.5), Vector3.new(3.2, -0.2, -3.5), Vector3.new(-3.2, -0.2, 3.5), Vector3.new(3.2, -0.2, 3.5) } do
    local wheel = Instance.new("Part")
    wheel.Name = "Roda"; wheel.Shape = Enum.PartType.Cylinder; wheel.Size = Vector3.new(1.2, 1.3, 1.3)
    wheel.CFrame = CFrame.new(chassis.Position + offset) * CFrame.Angles(0, 0, math.rad(90))
    wheel.Color = Color3.fromRGB(25, 27, 28); wheel.Material = Enum.Material.Rubber
    wheel.CanCollide = false; wheel.Anchored = false; wheel.Parent = model
    local wheelWeld = Instance.new("WeldConstraint"); wheelWeld.Part0 = chassis; wheelWeld.Part1 = wheel; wheelWeld.Parent = chassis
  end
  local body = Instance.new("Part")
  body.Name = "Carroceria"; body.Size = Vector3.new(6.4, 2.1, 6)
  body.Position = chassis.Position + Vector3.new(0, 1.6, 0)
  body.Color = chassis.Color; body.Material = Enum.Material.Metal
  body.Anchored = false; body.Parent = model
  local bodyWeld = Instance.new("WeldConstraint"); bodyWeld.Part0 = chassis; bodyWeld.Part1 = body; bodyWeld.Parent = chassis
  model.PrimaryPart = chassis
  model.Parent = workspace:FindFirstChild("OUTLAND_World") or workspace
  chassis:SetNetworkOwner(nil)
  model:PivotTo(CFrame.new(Catalog.VehicleSpawnPosition + Vector3.new(0, 2, 0)))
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
      else success, message = createVehicle(player) end
    elseif name == "store" then
      if not activeVehicles[player.UserId] then message = "Não há veículo ativo."
      else
        local model = activeVehicles[player.UserId]
        local vehicleId = if model then model:GetAttribute("VehicleId") else nil
        if typeof(vehicleId) == "string" then profile.vehicleFuel = profile.vehicleFuel or {}; profile.vehicleFuel[vehicleId] = fuel[player.UserId] or 0 end
        if PlayerDataService.Save(player) then destroyVehicle(player.UserId); success, message = true, "Veículo guardado." else message = "Falha ao salvar combustível; veículo mantido fora da garagem." end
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

  local world = workspace:FindFirstChild("OUTLAND_World")
  if world then
    local garage = Instance.new("Part")
    garage.Name = "Garagem Municipal"; garage.Size = Vector3.new(20, 1, 14)
    garage.Position = Catalog.GaragePosition + Vector3.new(0, 0.5, 0)
    garage.Anchored = true; garage.Color = Color3.fromRGB(64, 75, 72)
    garage.Material = Enum.Material.Concrete; garage.Parent = world
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Abrir garagem"; prompt.ObjectText = "Garagem municipal"
    prompt.HoldDuration = 0.5; prompt.MaxActivationDistance = 12; prompt.Parent = garage
    prompt.Triggered:Connect(function(player)
      local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
      if root and root:IsA("BasePart") and (root.Position - garage.Position).Magnitude <= 14 then
        player:SetAttribute("OutlandGarageOpen", true)
      end
    end)
  end

  RunService.Heartbeat:Connect(function(dt)
    for userId, model in activeVehicles do
      if not model.Parent then activeVehicles[userId] = nil; continue end
      local seat = model:FindFirstChild("DriverSeat")
      if seat and seat:IsA("VehicleSeat") then
        local chassis = model.PrimaryPart
        local drive = chassis and chassis:FindFirstChild("DriveVelocity")
        local steering = chassis and chassis:FindFirstChild("Steering")
        if drive and drive:IsA("LinearVelocity") and steering and steering:IsA("AngularVelocity") then
          local speed = chassis.AssemblyLinearVelocity.Magnitude
          drive.VectorVelocity = Vector3.new(0, 0, -seat.ThrottleFloat * 42)
          steering.AngularVelocity = Vector3.new(0, -seat.SteerFloat * math.min(speed / 12, 2.2), 0)
        end
        if math.abs(seat.ThrottleFloat) > 0.05 then
        local current = fuel[userId] or 0
        if current > 0 then
          current = math.max(0, current - dt * math.abs(seat.ThrottleFloat) * 0.08)
          fuel[userId] = current; model:SetAttribute("Fuel", math.floor(current))
        else
          if drive and drive:IsA("LinearVelocity") then drive.VectorVelocity = Vector3.zero end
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
