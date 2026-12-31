--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = script.Parent
local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))

local Service = {}
local busy: { [number]: boolean } = {}
local remote: RemoteFunction
local requestTimes: { [number]: number } = {}
local HOSPITAL_POSITION = Vector3.new(112, 3, -145)
local TREAT_DISTANCE = 24

local function rootOf(player: Player): BasePart?
  local character = player.Character
  local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
  return if root and root:IsA("BasePart") then root else nil
end

local function authorized(player: Player): boolean
  local profile = PlayerDataService.GetProfile(player)
  return profile ~= nil and profile.institutionApproved == true and (profile.job == "Medico" or profile.job == "Bombeiro")
end

local function snapshot(player: Player)
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return nil end
  local targets = {}
  for _, target in Players:GetPlayers() do
    if target ~= player and rootOf(player) and rootOf(target) and ((rootOf(player) :: BasePart).Position - (rootOf(target) :: BasePart).Position).Magnitude <= 70 then
      local humanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
      table.insert(targets, { userId = target.UserId, name = target:GetAttribute("CharacterName") or target.Name,
        health = if humanoid then math.floor(humanoid.Health) else 0, downed = target:GetAttribute("OutlandDowned") == true })
    end
  end
  return { job = profile.job, downed = player:GetAttribute("OutlandDowned") == true, targets = if authorized(player) then targets else {} }
end

local function setDowned(player: Player, character: Model, value: boolean)
  local humanoid = character:FindFirstChildOfClass("Humanoid")
  if not humanoid then return end
  player:SetAttribute("OutlandDowned", value)
  humanoid:SetAttribute("OutlandDowned", value)
  if value then
    humanoid.WalkSpeed = 0
    humanoid.JumpPower = 0
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    humanoid.Health = math.max(20, humanoid.Health)
  else
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
    humanoid.WalkSpeed = 16
    humanoid.JumpPower = 50
    humanoid.Health = math.max(humanoid.Health, 35)
  end
end

local function attachCharacter(player: Player, character: Model)
  local humanoid = character:WaitForChild("Humanoid", 10)
  if not humanoid or not humanoid:IsA("Humanoid") then return end
  local profile = PlayerDataService.GetProfile(player)
  if profile and profile.medicalDowned == true then
    setDowned(player, character, true)
    character:PivotTo(CFrame.new(HOSPITAL_POSITION))
  end
  humanoid.HealthChanged:Connect(function(health)
    if health <= 20 and player:GetAttribute("OutlandDowned") ~= true then
      profile = PlayerDataService.GetProfile(player)
      if profile then profile.medicalDowned = true; profile.medicalInjuries = math.min(100, (profile.medicalInjuries or 0) + 1) end
      setDowned(player, character, true)
      if profile then task.spawn(function() PlayerDataService.Save(player) end) end
    elseif player:GetAttribute("OutlandDowned") == true and health <= 1 then
      humanoid.Health = 20
    end
  end)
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
    if action == "snapshot" then success, message = true, "Dados médicos atualizados."
    elseif action == "treat" or action == "revive" then
      if not authorized(player) then message = "Apenas equipes médicas e bombeiros podem atender."; return end
      local targetId = payload.targetUserId
      if typeof(targetId) ~= "number" then message = "Paciente inválido."; return end
      local target = Players:GetPlayerByUserId(targetId)
      local targetProfile = if target then PlayerDataService.GetProfile(target) else nil
      if not target or not targetProfile or not rootOf(player) or not rootOf(target)
        or ((rootOf(player) :: BasePart).Position - (rootOf(target) :: BasePart).Position).Magnitude > TREAT_DISTANCE then
        message = "Paciente fora do alcance."; return
      end
      local character = target.Character
      local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
      if not character or not humanoid then message = "Personagem do paciente indisponível."; return end
      if action == "revive" and target:GetAttribute("OutlandDowned") ~= true then message = "O paciente não está desmaiado."; return end
      if action == "treat" and target:GetAttribute("OutlandDowned") == true then message = "Use reanimação para este paciente."; return end
      if busy[target.UserId] then message = "Paciente está em outro atendimento."; return end
      busy[target.UserId] = true
      local oldDowned, oldInjuries = targetProfile.medicalDowned, targetProfile.medicalInjuries
      local oldHealth = humanoid.Health
      local oldRecords = table.clone(targetProfile.medicalRecords or {})
      if action == "revive" then
        targetProfile.medicalDowned = false
        targetProfile.medicalInjuries = math.max(0, (targetProfile.medicalInjuries or 1) - 1)
        setDowned(target, character, false)
      else
        targetProfile.medicalInjuries = math.max(0, (targetProfile.medicalInjuries or 0) - 1)
        humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 40)
      end
      targetProfile.medicalRecords = targetProfile.medicalRecords or {}
      table.insert(targetProfile.medicalRecords, 1, { kind = action == "revive" and "Reanimação" or "Atendimento", detail = "Atendimento por " .. (player:GetAttribute("CharacterName") or player.Name), at = os.time() })
      while #targetProfile.medicalRecords > 30 do table.remove(targetProfile.medicalRecords) end
      if PlayerDataService.Save(target) then
        success, message = true, if action == "revive" then "Paciente reanimado." else "Atendimento realizado."
      else
        targetProfile.medicalDowned, targetProfile.medicalInjuries = oldDowned, oldInjuries
        targetProfile.medicalRecords = oldRecords
        if action == "revive" then setDowned(target, character, true) else humanoid.Health = oldHealth end
        message = "Falha ao salvar atendimento; estado restaurado."
      end
      busy[target.UserId] = nil
    elseif action == "selfTreatment" then
      local root = rootOf(player)
      if not root or (root.Position - HOSPITAL_POSITION).Magnitude > 32 then message = "Dirija-se ao Hospital Municipal."; return end
      local character = player.Character
      local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
      if not humanoid then message = "Personagem indisponível."; return end
      local oldInjuries = profile.medicalInjuries or 0
      local oldHealth = humanoid.Health
      local oldDowned = profile.medicalDowned == true
      local oldRecords = table.clone(profile.medicalRecords or {})
      profile.medicalDowned = false
      profile.medicalInjuries = 0
      profile.medicalRecords = profile.medicalRecords or {}
      table.insert(profile.medicalRecords, 1, { kind = "Alta médica", detail = "Atendimento no Hospital Municipal", at = os.time() })
      while #profile.medicalRecords > 30 do table.remove(profile.medicalRecords) end
      if oldDowned then setDowned(player, character, false) end
      humanoid.Health = humanoid.MaxHealth
      if PlayerDataService.Save(player) then success, message = true, "Alta médica registrada."
      else
        profile.medicalDowned = oldDowned; profile.medicalInjuries = oldInjuries; profile.medicalRecords = oldRecords
        if oldDowned then setDowned(player, character, true) end
        humanoid.Health = oldHealth
        message = "Não foi possível registrar o atendimento."
      end
    else message = "Ação não reconhecida." end
  end)
  if not ok then warn("[OUTLAND][MEDICAL]", err); success, message = false, "Falha interna." end
  busy[player.UserId] = nil
  return success, message, snapshot(player)
end

function Service.Initialize()
  local folder = ReplicatedStorage:FindFirstChild("OutlandRemotes") or Instance.new("Folder")
  folder.Name = "OutlandRemotes"; folder.Parent = ReplicatedStorage
  remote = Instance.new("RemoteFunction"); remote.Name = "MedicalAction"; remote.Parent = folder
  remote.OnServerInvoke = invoke
  Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character) attachCharacter(player, character) end)
  end)
  for _, player in Players:GetPlayers() do
    player.CharacterAdded:Connect(function(character) attachCharacter(player, character) end)
    if player.Character then task.spawn(attachCharacter, player, player.Character) end
  end
  local hospital = Instance.new("Part")
  hospital.Name = "Recepção e triagem - Hospital Municipal"; hospital.Size = Vector3.new(14, 1, 10)
  hospital.Position = HOSPITAL_POSITION - Vector3.new(0, 2, 0); hospital.Anchored = true
  hospital.Color = Color3.fromRGB(210, 215, 209); hospital.Material = Enum.Material.SmoothPlastic
  hospital.Parent = workspace:FindFirstChild("OUTLAND_World") or workspace
  local prompt = Instance.new("ProximityPrompt")
  prompt.ActionText = "Solicitar atendimento"; prompt.ObjectText = "Hospital Municipal"
  prompt.HoldDuration = 1; prompt.MaxActivationDistance = 12; prompt.Parent = hospital
  prompt.Triggered:Connect(function(player)
    local root = rootOf(player)
    if root and (root.Position - hospital.Position).Magnitude <= 14 then
      player:SetAttribute("OutlandHospitalPrompt", true)
      task.delay(1, function()
        if player.Parent then player:SetAttribute("OutlandHospitalPrompt", false) end
      end)
    end
  end)
  Players.PlayerRemoving:Connect(function(player) busy[player.UserId] = nil; requestTimes[player.UserId] = nil end)
end
return Service
