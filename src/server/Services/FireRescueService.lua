--!strict
-- Emergências de incêndio: incidentes temporários, com autoridade integral do servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Services = script.Parent
local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))

local Service = {}
local remote: RemoteFunction
local incidents: { [string]: any } = {}
local lastReport: { [number]: number } = {}
local lastAction: { [number]: number } = {}

local REPORT_COOLDOWN = 30
local ACTION_COOLDOWN = 1
local MAX_ACTIVE = 8
local RESPONSE_DISTANCE = 20
local INCIDENT_LIFETIME = 600

local function rootOf(player: Player): BasePart?
  local character = player.Character
  local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
  return if root and root:IsA("BasePart") then root else nil
end

local function isFirefighter(player: Player): boolean
  local profile = PlayerDataService.GetProfile(player)
  return profile ~= nil and profile.job == "Bombeiro" and profile.institutionApproved == true
end

local function snapshot(player: Player)
  local result = {}
  for id, incident in incidents do
    if not incident.resolved then
      table.insert(result, {
        id = id,
        reporter = incident.reporterName,
        position = incident.position,
        createdAt = incident.createdAt,
      })
    end
  end
  table.sort(result, function(a, b) return a.createdAt < b.createdAt end)
  return { authorized = isFirefighter(player), incidents = if isFirefighter(player) then result else {} }
end

local function removeIncident(id: string)
  local incident = incidents[id]
  if not incident then return end
  if incident.visual and incident.visual.Parent then incident.visual:Destroy() end
  incidents[id] = nil
end

local function createIncident(player: Player, position: Vector3)
  local id = HttpService:GenerateGUID(false)
  local folder = workspace:FindFirstChild("OUTLAND_World") or workspace
  local marker = Instance.new("Part")
  marker.Name = "Foco de incêndio"
  marker.Size = Vector3.new(2, 1, 2)
  marker.Position = position + Vector3.new(0, 1, 0)
  marker.Anchored = true
  marker.CanCollide = false
  marker.Transparency = 1
  marker.Parent = folder

  local fire = Instance.new("Fire")
  fire.Name = "Chamas"
  fire.Heat = 10
  fire.Size = 12
  fire.Parent = marker

  local smoke = Instance.new("Smoke")
  smoke.Name = "Fumaça"
  smoke.Color = Color3.fromRGB(65, 65, 65)
  smoke.Opacity = 0.45
  smoke.RiseVelocity = 9
  smoke.Size = 10
  smoke.Parent = marker

  local light = Instance.new("PointLight")
  light.Color = Color3.fromRGB(255, 125, 48)
  light.Range = 18
  light.Brightness = 2
  light.Parent = marker

  local prompt = Instance.new("ProximityPrompt")
  prompt.Name = "ExtinguirIncendio"
  prompt.ActionText = "Iniciar combate ao fogo"
  prompt.ObjectText = "Incêndio ativo"
  prompt.HoldDuration = 3
  prompt.MaxActivationDistance = RESPONSE_DISTANCE
  prompt.RequiresLineOfSight = false
  prompt.Parent = marker

  incidents[id] = {
    id = id,
    reporterUserId = player.UserId,
    reporterName = player:GetAttribute("CharacterName") or player.Name,
    position = position,
    createdAt = os.time(),
    expiresAt = os.time() + INCIDENT_LIFETIME,
    resolved = false,
    visual = marker,
  }

  prompt.Triggered:Connect(function(responder: Player)
    local record = incidents[id]
    local root = rootOf(responder)
    if not record or record.resolved or not isFirefighter(responder) or not root then return end
    if (root.Position - record.position).Magnitude > RESPONSE_DISTANCE + 2 then return end
    local now = os.clock()
    if lastAction[responder.UserId] and now - lastAction[responder.UserId] < ACTION_COOLDOWN then return end
    lastAction[responder.UserId] = now
    record.resolved = true
    if marker.Parent then marker:Destroy() end
    incidents[id] = nil
    print(string.format("[OUTLAND][FIRE] Incêndio %s controlado por %s", id, responder.Name))
  end)
  return id
end

local function invoke(player: Player, action: any, payload: any)
  if typeof(action) ~= "string" or typeof(payload) ~= "table" then
    return false, "Solicitação inválida.", nil
  end
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return false, "Perfil indisponível.", nil end

  if action == "snapshot" then
    return true, "Central de emergências atualizada.", snapshot(player)
  end

  local now = os.clock()
  if lastAction[player.UserId] and now - lastAction[player.UserId] < ACTION_COOLDOWN then
    return false, "Aguarde antes de realizar outra ação.", snapshot(player)
  end
  lastAction[player.UserId] = now

  if action == "report" then
    local root = rootOf(player)
    if not root then return false, "Personagem indisponível.", snapshot(player) end
    if lastReport[player.UserId] and now - lastReport[player.UserId] < REPORT_COOLDOWN then
      return false, "Aguarde antes de registrar outra emergência.", snapshot(player)
    end
    local activeCount = 0
    for _, incident in incidents do if not incident.resolved then activeCount += 1 end end
    if activeCount >= MAX_ACTIVE then return false, "Todas as equipes estão ocupadas. Tente novamente mais tarde.", snapshot(player) end
    lastReport[player.UserId] = now
    createIncident(player, root.Position)
    return true, "Emergência registrada. O Corpo de Bombeiros foi acionado.", snapshot(player)
  end

  if action == "extinguish" then
    if not isFirefighter(player) then return false, "Somente bombeiros nomeados podem combater incêndios.", snapshot(player) end
    local id = payload.incidentId
    if typeof(id) ~= "string" then return false, "Ocorrência inválida.", snapshot(player) end
    local incident = incidents[id]
    local root = rootOf(player)
    if not incident or incident.resolved or not root then return false, "Ocorrência indisponível.", snapshot(player) end
    if (root.Position - incident.position).Magnitude > RESPONSE_DISTANCE then
      return false, "Aproxime-se do foco de incêndio para iniciar o combate.", snapshot(player)
    end
    incident.resolved = true
    removeIncident(id)
    print(string.format("[OUTLAND][FIRE] Incêndio %s controlado por %s", id, player.Name))
    return true, "Incêndio controlado com sucesso.", snapshot(player)
  end

  return false, "Ação não reconhecida.", snapshot(player)
end

function Service.Initialize()
  local folder = ReplicatedStorage:FindFirstChild("OutlandRemotes") or Instance.new("Folder")
  folder.Name = "OutlandRemotes"
  folder.Parent = ReplicatedStorage

  local existing = folder:FindFirstChild("FireRescueAction")
  if existing then existing:Destroy() end
  remote = Instance.new("RemoteFunction")
  remote.Name = "FireRescueAction"
  remote.Parent = folder
  remote.OnServerInvoke = invoke

  task.spawn(function()
    while true do
      task.wait(15)
      local now = os.time()
      local expired = {}
      for id, incident in incidents do
        if incident.expiresAt <= now then table.insert(expired, id) end
      end
      for _, id in expired do removeIncident(id) end
    end
  end)

  Players.PlayerRemoving:Connect(function(player)
    lastReport[player.UserId] = nil
    lastAction[player.UserId] = nil
  end)
end

return Service
