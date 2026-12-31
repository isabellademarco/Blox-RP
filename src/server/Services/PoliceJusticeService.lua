--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("OutlandConfig"))
local Catalog = require(Shared:WaitForChild("EconomyCatalog"))
local Services = script.Parent
local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))

local Service = {}
local remote: RemoteFunction
local busy: { [number]: boolean } = {}
local reports: { [string]: any } = {}
local requestTimes: { [number]: number } = {}
local JAIL_POSITION = Vector3.new(-275, 3, -68)
local ACTION_DISTANCE = 22
local POLICE_RANKS = { Soldado = true, Cabo = true, Sargento = true, Tenente = true, Capitao = true, Comandante = true } :: { [string]: boolean }

local function isAdmin(player: Player): boolean
  return table.find(Config.InstitutionAdminUserIds, player.UserId) ~= nil
end

local function hasRole(player: Player, role: string): boolean
  local profile = PlayerDataService.GetProfile(player)
  return profile ~= nil and profile.job == role and profile.institutionApproved == true
end

local function jobOf(player: Player): string
  local profile = PlayerDataService.GetProfile(player)
  return if profile then profile.job else ""
end

local function rootOf(player: Player): BasePart?
  local character = player.Character
  local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
  return if root and root:IsA("BasePart") then root else nil
end

local function near(a: Player, b: Player, distance: number): boolean
  local ar, br = rootOf(a), rootOf(b)
  return ar ~= nil and br ~= nil and (ar.Position - br.Position).Magnitude <= distance
end

local function addRecord(profile: any, kind: string, detail: string)
  profile.legalRecords = profile.legalRecords or {}
  table.insert(profile.legalRecords, 1, { kind = kind, detail = string.sub(detail, 1, 100), at = os.time() })
  while #profile.legalRecords > 30 do table.remove(profile.legalRecords) end
end

local function snapshot(player: Player)
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return nil end
  local nearby = {}
  local root = rootOf(player)
  for _, target in Players:GetPlayers() do
    if target ~= player and root and rootOf(target) and near(player, target, 65) then
      local humanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
      table.insert(nearby, {
        userId = target.UserId,
        name = target:GetAttribute("CharacterName") or target.Name,
        job = jobOf(target),
        health = if humanoid then math.floor(humanoid.Health) else 0,
        downed = target:GetAttribute("OutlandDowned") == true,
        jailed = (PlayerDataService.GetProfile(target) and (PlayerDataService.GetProfile(target) :: any).jailUntil or 0) > os.time(),
      })
    end
  end
  local canInspect = hasRole(player, "Policia") or hasRole(player, "Medico") or hasRole(player, "Bombeiro") or hasRole(player, "AdministracaoPublica") or isAdmin(player)
  local reportList = {}
  if hasRole(player, "ServicosPublicos") or hasRole(player, "AdministracaoPublica") then
    for id, report in reports do
      if not report.resolved then
        table.insert(reportList, { id = id, name = report.name, description = report.description, position = report.position })
      end
    end
  end
  return {
    job = profile.job, rank = profile.policeRank or "Sem patente", jailUntil = profile.jailUntil or 0,
    medicalRecords = profile.medicalRecords or {},
    records = profile.legalRecords or {}, nearby = if canInspect then nearby else {}, reports = reportList,
    policeAuthorized = hasRole(player, "Policia"),
    adminAuthorized = isAdmin(player),
    publicAuthorized = hasRole(player, "ServicosPublicos") or hasRole(player, "AdministracaoPublica"),
  }
end

local function invoke(player: Player, action: any, payload: any)
  if typeof(action) ~= "string" or typeof(payload) ~= "table" then return false, "Solicitação inválida.", nil end
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return false, "Perfil indisponível.", nil end
  if busy[player.UserId] then return false, "Aguarde a operação anterior.", nil end
  if action ~= "snapshot" then
    local now = os.clock()
    if requestTimes[player.UserId] and now - requestTimes[player.UserId] < 0.65 then return false, "Aguarde antes de enviar outra solicitação.", nil end
    requestTimes[player.UserId] = now
  end
  busy[player.UserId] = true
  local success, message = false, "Ação inválida."
  local ok, err = pcall(function()
    if action == "snapshot" then success, message = true, "Dados atualizados."
    elseif action == "appoint" then
      if not isAdmin(player) then message = "Você não possui autorização para nomeações."; return end
      local targetId, role, rank = payload.targetUserId, payload.role, payload.rank
      if typeof(targetId) ~= "number" or typeof(role) ~= "string" or Catalog.InstitutionalJobs[role] ~= true then message = "Nomeação inválida."; return end
      if role == "Policia" and (typeof(rank) ~= "string" or POLICE_RANKS[rank] ~= true) then message = "Patente policial inválida."; return end
      local target = Players:GetPlayerByUserId(targetId)
      local targetProfile = if target then PlayerDataService.GetProfile(target) else nil
      if not target or not targetProfile then message = "Jogador não encontrado neste servidor."; return end
      if busy[target.UserId] then message = "Jogador está realizando outra operação."; return end
      busy[target.UserId] = true
      local oldJob, oldRank, oldApproved = targetProfile.job, targetProfile.policeRank, targetProfile.institutionApproved
      local oldRecords = table.clone(targetProfile.legalRecords or {})
      targetProfile.job = role
      targetProfile.institutionApproved = true
      targetProfile.policeRank = if role == "Policia" then rank else "Sem patente"
      addRecord(targetProfile, "Nomeação", "Cargo institucional: " .. Catalog.Jobs[role].name)
      if PlayerDataService.Save(target) then
        target:SetAttribute("OutlandJob", role)
        target:SetAttribute("OutlandPoliceRank", targetProfile.policeRank)
        target:SetAttribute("OutlandInstitutionBadge", "NE-" .. tostring(target.UserId))
        success, message = true, "Nomeação institucional concluída."
      else
        targetProfile.job, targetProfile.policeRank, targetProfile.institutionApproved = oldJob, oldRank, oldApproved
        targetProfile.legalRecords = oldRecords
        message = "Falha ao salvar nomeação."
      end
      busy[target.UserId] = nil
    elseif action == "broadcast" then
      if not hasRole(player, "Policia") and not hasRole(player, "AdministracaoPublica") then message = "Comunicação restrita às instituições autorizadas."; return end
      local content = payload.message
      if typeof(content) ~= "string" or #content < 4 or #content > 120 then message = "Mensagem institucional inválida."; return end
      local remoteFolder = ReplicatedStorage:FindFirstChild("OutlandRemotes")
      local event = if remoteFolder then remoteFolder:FindFirstChild("InstitutionBroadcast") else nil
      if event and event:IsA("RemoteEvent") then
        event:FireAllClients(profile.job, player:GetAttribute("CharacterName") or player.Name, string.sub(content, 1, 120))
        success, message = true, "Comunicado institucional enviado."
      else message = "Canal institucional indisponível." end
    elseif action == "fine" then
      if not hasRole(player, "Policia") then message = "Apenas policiais nomeados podem aplicar multas." ; return end
      local targetId, amount, reason = payload.targetUserId, payload.amount, payload.reason
      if typeof(targetId) ~= "number" or typeof(amount) ~= "number" or amount % 1 ~= 0 or amount < 10 or amount > 1500
        or typeof(reason) ~= "string" or #reason < 4 or #reason > 80 then message = "Dados da multa inválidos."; return end
      local target = Players:GetPlayerByUserId(targetId)
      local targetProfile = if target then PlayerDataService.GetProfile(target) else nil
      if not target or not targetProfile or not near(player, target, ACTION_DISTANCE) then message = "Cidadão não encontrado nas proximidades."; return end
      if busy[target.UserId] then message = "O cidadão está realizando outra operação."; return end
      if targetProfile.cash + targetProfile.bank < amount then message = "O cidadão não possui saldo suficiente para a multa."; return end
      busy[target.UserId] = true
      local oldCash, oldBank = targetProfile.cash, targetProfile.bank
      local oldRecords = table.clone(targetProfile.legalRecords or {})
      local fromCash = math.min(targetProfile.cash, amount)
      targetProfile.cash -= fromCash; targetProfile.bank -= (amount - fromCash)
      addRecord(targetProfile, "Multa", reason .. " | R$ " .. amount)
      if PlayerDataService.Save(target) then
        target:SetAttribute("OutlandCash", targetProfile.cash)
        target:SetAttribute("OutlandBank", targetProfile.bank)
        success, message = true, "Multa registrada e debitada."
      else
        targetProfile.cash, targetProfile.bank, targetProfile.legalRecords = oldCash, oldBank, oldRecords
        message = "Falha ao salvar a multa; valores restaurados."
      end
      busy[target.UserId] = nil
    elseif action == "arrest" then
      if not hasRole(player, "Policia") then message = "Apenas policiais nomeados podem efetuar prisões."; return end
      local targetId, duration, reason = payload.targetUserId, payload.duration, payload.reason
      if typeof(targetId) ~= "number" or typeof(duration) ~= "number" or duration % 1 ~= 0 or duration < 30 or duration > 300
        or typeof(reason) ~= "string" or #reason < 4 or #reason > 80 then message = "Dados da prisão inválidos."; return end
      local target = Players:GetPlayerByUserId(targetId)
      local targetProfile = if target then PlayerDataService.GetProfile(target) else nil
      if not target or not targetProfile or target == player or not near(player, target, ACTION_DISTANCE) then message = "Cidadão não encontrado nas proximidades."; return end
      if busy[target.UserId] then message = "O cidadão está realizando outra operação."; return end
      busy[target.UserId] = true
      local oldUntil, oldRecords = targetProfile.jailUntil or 0, table.clone(targetProfile.legalRecords or {})
      targetProfile.jailUntil = os.time() + duration
      addRecord(targetProfile, "Prisão", reason .. " | " .. duration .. " s")
      if PlayerDataService.Save(target) then
        target:SetAttribute("OutlandJailedUntil", targetProfile.jailUntil)
        local root = rootOf(target)
        if root then root.CFrame = CFrame.new(JAIL_POSITION) end
        success, message = true, "Prisão registrada."
      else
        targetProfile.jailUntil, targetProfile.legalRecords = oldUntil, oldRecords
        message = "Falha ao salvar a prisão."
      end
      busy[target.UserId] = nil
    elseif action == "bail" then
      local untilTime = profile.jailUntil or 0
      if untilTime <= os.time() then message = "Você não está cumprindo uma detenção."; return end
      local root = rootOf(player)
      if not root or (root.Position - JAIL_POSITION).Magnitude > 45 then message = "A fiança deve ser paga na unidade de custódia."; return end
      local cost = 350
      if profile.cash + profile.bank < cost then message = "Saldo insuficiente para a fiança de R$ 350."; return end
      local oldCash, oldBank, oldUntil = profile.cash, profile.bank, profile.jailUntil
      local oldRecords = table.clone(profile.legalRecords or {})
      local fromCash = math.min(profile.cash, cost)
      profile.cash -= fromCash; profile.bank -= (cost - fromCash); profile.jailUntil = 0
      addRecord(profile, "Fiança", "Liberação mediante pagamento de R$ 350")
      if PlayerDataService.Save(player) then
        player:SetAttribute("OutlandJailedUntil", 0)
        success, message = true, "Fiança paga. Você está liberado."
      else
        profile.cash, profile.bank, profile.jailUntil = oldCash, oldBank, oldUntil
        profile.legalRecords = oldRecords
        message = "Falha ao salvar a fiança."
      end
    elseif action == "report" then
      local description = payload.description
      local root = rootOf(player)
      if typeof(description) ~= "string" or #description < 8 or #description > 100 or not root then message = "Descreva a ocorrência em 8 a 100 caracteres."; return end
      local id = HttpService:GenerateGUID(false)
      reports[id] = { name = player:GetAttribute("CharacterName") or player.Name, reporter = player.UserId, description = description, position = root.Position, resolved = false }
      success, message = true, "Solicitação encaminhada à central de serviços."
    elseif action == "resolveReport" then
      if not hasRole(player, "ServicosPublicos") and not hasRole(player, "AdministracaoPublica") then message = "Apenas equipes municipais nomeadas podem resolver solicitações."; return end
      local id = payload.reportId
      local report = if typeof(id) == "string" then reports[id] else nil
      local root = rootOf(player)
      if not report or report.resolved or not root or (root.Position - report.position).Magnitude > 25 then message = "Solicitação indisponível ou distante."; return end
      report.resolved = true
      success, message = true, "Solicitação municipal concluída."
    else message = "Ação não reconhecida." end
  end)
  if not ok then warn("[OUTLAND][POLICE]", err); success, message = false, "Falha interna." end
  busy[player.UserId] = nil
  return success, message, snapshot(player)
end

function Service.Initialize()
  local folder = ReplicatedStorage:FindFirstChild("OutlandRemotes") or Instance.new("Folder")
  folder.Name = "OutlandRemotes"; folder.Parent = ReplicatedStorage
  remote = Instance.new("RemoteFunction"); remote.Name = "InstitutionAction"; remote.Parent = folder
  local broadcast = folder:FindFirstChild("InstitutionBroadcast")
  if not broadcast then broadcast = Instance.new("RemoteEvent"); broadcast.Name = "InstitutionBroadcast"; broadcast.Parent = folder end
  remote.OnServerInvoke = invoke
  local jail = Instance.new("Part")
  jail.Name = "Pátio de custódia - Delegacia Central"; jail.Size = Vector3.new(28, 1, 22)
  jail.Position = JAIL_POSITION - Vector3.new(0, 2, 0); jail.Anchored = true
  jail.Color = Color3.fromRGB(65, 70, 75); jail.Material = Enum.Material.Concrete
  jail.Parent = workspace:FindFirstChild("OUTLAND_World") or workspace
  local cellFolder = Instance.new("Folder"); cellFolder.Name = "Cela de custódia"; cellFolder.Parent = jail.Parent
  local function wall(name: string, size: Vector3, offset: Vector3)
    local part = Instance.new("Part"); part.Name = name; part.Size = size
    part.Position = JAIL_POSITION + offset; part.Anchored = true; part.Color = Color3.fromRGB(74, 82, 86)
    part.Material = Enum.Material.Metal; part.Parent = cellFolder
  end
  wall("Parede norte", Vector3.new(28, 7, 1), Vector3.new(0, 2, -11))
  wall("Parede sul", Vector3.new(28, 7, 1), Vector3.new(0, 2, 11))
  wall("Parede leste", Vector3.new(1, 7, 22), Vector3.new(14, 2, 0))
  wall("Parede oeste", Vector3.new(1, 7, 22), Vector3.new(-14, 2, 0))
  local function bindPlayer(player: Player)
    player.CharacterAdded:Connect(function(character)
      task.wait(0.5)
      local profile = PlayerDataService.GetProfile(player)
      if profile then
        player:SetAttribute("OutlandPoliceRank", profile.policeRank or "Sem patente")
        if profile.institutionApproved == true then
          player:SetAttribute("OutlandInstitutionBadge", "NE-" .. tostring(player.UserId))
        end
        if (profile.jailUntil or 0) > os.time() then character:PivotTo(CFrame.new(JAIL_POSITION)) end
      end
    end)
  end
  Players.PlayerAdded:Connect(bindPlayer)
  for _, player in Players:GetPlayers() do bindPlayer(player) end
  task.spawn(function()
    while true do
      task.wait(5)
      for _, player in Players:GetPlayers() do
        local profile = PlayerDataService.GetProfile(player)
        if profile and (profile.jailUntil or 0) > 0 then
          if profile.jailUntil <= os.time() then
            profile.jailUntil = 0; player:SetAttribute("OutlandJailedUntil", 0)
            PlayerDataService.Save(player)
          elseif rootOf(player) and ((rootOf(player) :: BasePart).Position - JAIL_POSITION).Magnitude > 55 then
            (rootOf(player) :: BasePart).CFrame = CFrame.new(JAIL_POSITION)
          end
        end
      end
    end
  end)
  Players.PlayerRemoving:Connect(function(player) busy[player.UserId] = nil; requestTimes[player.UserId] = nil end)
end
return Service
