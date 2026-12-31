--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = script.Parent
local PlayerDataService = require(Services:WaitForChild("PlayerDataService"))

type CharacterData = {
  id: string,
  firstName: string,
  lastName: string,
  skinTone: number,
  outfit: number,
  createdAt: number,
}

local CharacterService = {}
local lastRequest: { [number]: number } = {}
local remoteFunction: RemoteFunction

local SKIN_TONES: { [number]: Color3 } = {
  [1] = Color3.fromRGB(255, 224, 189),
  [2] = Color3.fromRGB(241, 194, 125),
  [3] = Color3.fromRGB(198, 134, 66),
  [4] = Color3.fromRGB(141, 85, 36),
  [5] = Color3.fromRGB(92, 51, 23),
}

local function cleanName(value: any): string?
  if typeof(value) ~= "string" then return nil end
  local cleaned = string.gsub(value, "^%s*(.-)%s*$", "%1")
  if #cleaned < 2 or #cleaned > 18 then return nil end
  if not string.match(cleaned, "^[%aÀ-ÿ][%aÀ-ÿ '%-]*$") then return nil end
  return cleaned
end

local function applyCharacter(player: Player, character: Model)
  local profile = PlayerDataService.GetProfile(player)
  if profile == nil or profile.character == nil then return end
  local data = profile.character
  player:SetAttribute("CharacterId", data.id)
  player:SetAttribute("CharacterName", data.firstName .. " " .. data.lastName)
  local humanoid = character:FindFirstChildOfClass("Humanoid")
  if humanoid then humanoid.DisplayName = data.firstName .. " " .. data.lastName end
  local bodyColors = character:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
  bodyColors.HeadColor3 = SKIN_TONES[data.skinTone] or SKIN_TONES[3]
  bodyColors.LeftArmColor3 = bodyColors.HeadColor3
  bodyColors.RightArmColor3 = bodyColors.HeadColor3
  bodyColors.LeftLegColor3 = bodyColors.HeadColor3
  bodyColors.RightLegColor3 = bodyColors.HeadColor3
  local outfitColors = {
    [1] = Color3.fromRGB(75, 83, 78),
    [2] = Color3.fromRGB(45, 75, 105),
    [3] = Color3.fromRGB(104, 79, 55),
  }
  bodyColors.TorsoColor3 = outfitColors[data.outfit] or outfitColors[1]
  bodyColors.LeftLegColor3 = Color3.fromRGB(42, 47, 49)
  bodyColors.RightLegColor3 = Color3.fromRGB(42, 47, 49)
  bodyColors.Parent = character
end

function CharacterService.HasCharacter(player: Player): boolean
  local profile = PlayerDataService.GetProfile(player)
  return profile ~= nil and profile.character ~= nil
end

function CharacterService.Initialize()
  local folder = ReplicatedStorage:FindFirstChild("OutlandRemotes") or Instance.new("Folder")
  folder.Name = "OutlandRemotes"
  folder.Parent = ReplicatedStorage
  local existing = folder:FindFirstChild("CreateCharacter")
  if existing and existing:IsA("RemoteFunction") then
    remoteFunction = existing
  else
    remoteFunction = Instance.new("RemoteFunction")
    remoteFunction.Name = "CreateCharacter"
    remoteFunction.Parent = folder
  end
  remoteFunction.OnServerInvoke = function(player: Player, firstName: any, lastName: any, skinTone: any, outfit: any)
    local now = os.clock()
    if lastRequest[player.UserId] and now - lastRequest[player.UserId] < 3 then
      return false, "Aguarde antes de tentar novamente."
    end
    lastRequest[player.UserId] = now
    local profile = PlayerDataService.GetProfile(player)
    if profile == nil then return false, "Perfil ainda não carregado." end
    if profile.character ~= nil then return false, "Este personagem já foi criado." end
    local first = cleanName(firstName)
    local last = cleanName(lastName)
    if not first or not last then return false, "Use nome e sobrenome com 2 a 18 letras." end
    if typeof(skinTone) ~= "number" or skinTone % 1 ~= 0 or SKIN_TONES[skinTone] == nil then
      return false, "Tom de pele inválido."
    end
    if typeof(outfit) ~= "number" or outfit < 1 or outfit > 3 or outfit % 1 ~= 0 then
      return false, "Roupa inválida."
    end
    local data: CharacterData = {
      id = string.format("OUT-%d-%06d", player.UserId, math.random(0, 999999)),
      firstName = first,
      lastName = last,
      skinTone = skinTone,
      outfit = outfit,
      createdAt = os.time(),
    }
    profile.character = data
    if not PlayerDataService.Save(player) then
      profile.character = nil
      return false, "Não foi possível salvar o personagem. Tente novamente."
    end
    player:SetAttribute("CharacterId", data.id)
    player:SetAttribute("CharacterName", first .. " " .. last)
    return true, "Personagem criado."
  end

  Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character) applyCharacter(player, character) end)
  end)
  for _, player in Players:GetPlayers() do
    player.CharacterAdded:Connect(function(character) applyCharacter(player, character) end)
    if player.Character then applyCharacter(player, player.Character) end
  end
  Players.PlayerRemoving:Connect(function(player) lastRequest[player.UserId] = nil end)
end

return CharacterService
