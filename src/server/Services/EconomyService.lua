--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("EconomyCatalog"))
local Services = script.Parent
local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))

local EconomyService = {}
local busy: { [number]: boolean } = {}
local requestTimes: { [number]: number } = {}
local remote: RemoteFunction

local function weightOf(inventory: { [string]: number }): number
  local total = 0
  for id, amount in inventory do
    local item = Catalog.Items[id]
    if item and typeof(amount) == "number" then total += item.weight * amount end
  end
  return total
end

local function snapshot(player: Player): { [string]: any }?
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return nil end
  local inventory = {}
  for id, amount in profile.inventory do
    local item = Catalog.Items[id]
    if item and amount > 0 then
      table.insert(inventory, { id = id, name = item.name, category = item.category, amount = amount, weight = item.weight })
    end
  end
  table.sort(inventory, function(a, b) return a.name < b.name end)
  local jobs = {}
  for id, job in Catalog.Jobs do
    if not Catalog.InstitutionalJobs[id] then
      table.insert(jobs, { id = id, name = job.name, description = job.description, reward = job.reward })
    end
  end
  table.sort(jobs, function(a, b) return a.name < b.name end)
  local items = {}
  for id, item in Catalog.Items do
    table.insert(items, { id = id, name = item.name, category = item.category, weight = item.weight, buyPrice = item.buyPrice, sellPrice = item.sellPrice })
  end
  table.sort(items, function(a, b) return a.name < b.name end)
  return {
    cash = profile.cash, bank = profile.bank, job = profile.job,
    inventory = inventory, items = items, jobs = jobs,
    transactions = profile.transactions or {},
    weight = weightOf(profile.inventory), capacity = Catalog.InventoryCapacity,
  }
end

local function logTransaction(profile: any, kind: string, amount: number, detail: string)
  profile.transactions = profile.transactions or {}
  table.insert(profile.transactions, 1, { kind = kind, amount = amount, detail = detail, at = os.time() })
  while #profile.transactions > 30 do table.remove(profile.transactions) end
end

local function capture(profile: any): { [string]: any }
  return {
    cash = profile.cash, bank = profile.bank, job = profile.job, experience = profile.experience,
    inventory = table.clone(profile.inventory), transactions = table.clone(profile.transactions or {}),
  }
end

local function restore(profile: any, previous: { [string]: any })
  profile.cash = previous.cash; profile.bank = previous.bank; profile.job = previous.job
  profile.experience = previous.experience; profile.inventory = previous.inventory
  profile.transactions = previous.transactions
end

local function publish(player: Player, profile: any)
  player:SetAttribute("OutlandCash", profile.cash)
  player:SetAttribute("OutlandBank", profile.bank)
  player:SetAttribute("OutlandJob", profile.job)
end

local function transact(player: Player, action: string, payload: any): (boolean, string, any?)
  local profile = PlayerDataService.GetProfile(player)
  if not profile then return false, "Perfil indisponível.", nil end
  if busy[player.UserId] then return false, "Aguarde a operação anterior.", nil end
  busy[player.UserId] = true
  local previous = capture(profile)
  local success, message = false, "Operação inválida."
  local ok, err = pcall(function()
    if action == "deposit" or action == "withdraw" then
      local amount = payload.amount
      if typeof(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > Catalog.MaxTransaction then
        message = "Informe um valor inteiro válido."; return
      end
      if action == "deposit" then
        if profile.cash < amount then message = "Dinheiro em espécie insuficiente."; return end
        profile.cash -= amount; profile.bank += amount
      else
        if profile.bank < amount then message = "Saldo bancário insuficiente."; return end
        profile.bank -= amount; profile.cash += amount
      end
      logTransaction(profile, action, amount, action == "deposit" and "Depósito em conta" or "Saque em espécie")
      success, message = true, "Operação bancária concluída."
    elseif action == "buy" then
      local id = payload.itemId
      local item = if typeof(id) == "string" then Catalog.Items[id] else nil
      local amount = payload.amount
      if not item or typeof(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > item.maxStack then
        message = "Produto ou quantidade inválida."; return
      end
      local cost = item.buyPrice * amount
      if cost > Catalog.MaxTransaction or profile.cash < cost then message = "Dinheiro em espécie insuficiente."; return end
      if weightOf(profile.inventory) + item.weight * amount > Catalog.InventoryCapacity then
        message = "Capacidade do inventário excedida."; return
      end
      if (profile.inventory[id] or 0) + amount > item.maxStack then message = "Limite de pilha do item excedido."; return end
      profile.cash -= cost
      profile.inventory[id] = (profile.inventory[id] or 0) + amount
      logTransaction(profile, "compra", cost, item.name .. " x" .. amount)
      success, message = true, "Compra realizada."
    elseif action == "sell" then
      local id = payload.itemId
      local item = if typeof(id) == "string" then Catalog.Items[id] else nil
      local amount = payload.amount
      if not item or typeof(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 then
        message = "Produto ou quantidade inválida."; return
      end
      if (profile.inventory[id] or 0) < amount then message = "Você não possui essa quantidade."; return end
      local value = item.sellPrice * amount
      if value > Catalog.MaxTransaction then message = "Venda acima do limite."; return end
      profile.inventory[id] -= amount
      if profile.inventory[id] <= 0 then profile.inventory[id] = nil end
      profile.cash += value
      logTransaction(profile, "venda", value, item.name .. " x" .. amount)
      success, message = true, "Venda realizada."
    elseif action == "job" then
      local id = payload.jobId
      if typeof(id) ~= "string" or Catalog.Jobs[id] == nil then message = "Profissão inválida."; return end
      if Catalog.InstitutionalJobs[id] then message = "Cargos institucionais exigem nomeação autorizada."; return end
      profile.job = id
      logTransaction(profile, "profissão", 0, "Vínculo: " .. Catalog.Jobs[id].name)
      success, message = true, "Profissão atualizada."
    else
      message = "Ação não reconhecida."
    end
  end)
  if not ok then
    warn("[OUTLAND][ECONOMY] Transação interrompida:", player.UserId, err)
    restore(profile, previous)
    success, message = false, "Falha interna. Nenhuma confirmação foi emitida."
  end
  if success and not PlayerDataService.Save(player) then
    restore(profile, previous)
    success, message = false, "Não foi possível persistir a operação. Tente novamente."
  end
  publish(player, profile)
  busy[player.UserId] = nil
  return success, message, if success then snapshot(player) else nil
end

function EconomyService.Initialize()
  local folder = ReplicatedStorage:FindFirstChild("OutlandRemotes") or Instance.new("Folder")
  folder.Name = "OutlandRemotes"; folder.Parent = ReplicatedStorage
  local existing = folder:FindFirstChild("EconomyAction")
  if existing and existing:IsA("RemoteFunction") then remote = existing else
    remote = Instance.new("RemoteFunction"); remote.Name = "EconomyAction"; remote.Parent = folder
  end
  remote.OnServerInvoke = function(player: Player, action: any, payload: any)
    if typeof(action) ~= "string" or typeof(payload) ~= "table" then return false, "Solicitação inválida.", nil end
    local now = os.clock()
    if requestTimes[player.UserId] and now - requestTimes[player.UserId] < 0.45 then
      return false, "Aguarde um instante.", nil
    end
    requestTimes[player.UserId] = now
    if action == "snapshot" then return true, "Dados atualizados.", snapshot(player) end
    return transact(player, action, payload)
  end

  local world = workspace:FindFirstChild("OUTLAND_World")
  if world then
    local jobsFolder = Instance.new("Folder"); jobsFolder.Name = "05 - Pontos de trabalho"; jobsFolder.Parent = world
    for id, job in Catalog.Jobs do
      if id ~= "Desempregado" then
        local marker = Instance.new("Part")
        marker.Name = "Ponto de atividade - " .. job.name
        marker.Size = Vector3.new(5, 1, 5); marker.Position = job.position
        marker.Anchored = true; marker.CanCollide = false; marker.Transparency = 1; marker.Parent = jobsFolder
        local prompt = Instance.new("ProximityPrompt")
        prompt.ActionText = job.taskName; prompt.ObjectText = job.name
        prompt.HoldDuration = 2; prompt.MaxActivationDistance = 12; prompt.RequiresLineOfSight = false
        prompt.Parent = marker
        prompt.Triggered:Connect(function(player)
          local character = player.Character
          local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
          if not root or not root:IsA("BasePart") or (root.Position - marker.Position).Magnitude > 14 then return end
          local profile = PlayerDataService.GetProfile(player)
          if not profile or profile.job ~= id or busy[player.UserId] then return end
          local last = player:GetAttribute("OutlandLastJobTask_" .. id) or 0
          if os.time() - last < job.cooldown then return end
          busy[player.UserId] = true
          local previous = capture(profile)
          profile.cash += job.reward
          profile.experience += 10
          logTransaction(profile, "salário", job.reward, job.taskName .. " — " .. job.name)
          if PlayerDataService.Save(player) then
            player:SetAttribute("OutlandLastJobTask_" .. id, os.time())
            publish(player, profile)
          else
            restore(profile, previous)
            warn("[OUTLAND][ECONOMY] Recompensa revertida: falha ao persistir", player.UserId)
          end
          busy[player.UserId] = nil
        end)
      end
    end
  end
  Players.PlayerRemoving:Connect(function(player)
    busy[player.UserId] = nil; requestTimes[player.UserId] = nil
  end)
end

return EconomyService
