--!strict

local Workspace = game:GetService("Workspace")
local Layout = require(script.Parent:WaitForChild("CityLayout"))

local CityBuilder = {}
local WORLD_NAME = "OUTLAND_World"

local COLORS = {
  Asphalt = Color3.fromRGB(48, 51, 53),
  Sidewalk = Color3.fromRGB(143, 141, 132),
  Curb = Color3.fromRGB(190, 185, 169),
  Line = Color3.fromRGB(218, 201, 151),
  Grass = Color3.fromRGB(72, 91, 62),
  Concrete = Color3.fromRGB(105, 105, 98),
  Glass = Color3.fromRGB(63, 91, 102),
  Metal = Color3.fromRGB(71, 76, 76),
}

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material, transparency: number?): Part
  local part = Instance.new("Part")
  part.Name = name
  part.Size = size
  part.Position = position
  part.Anchored = true
  part.TopSurface = Enum.SurfaceType.Smooth
  part.BottomSurface = Enum.SurfaceType.Smooth
  part.Color = color
  part.Material = material
  part.Transparency = transparency or 0
  part.Parent = parent
  return part
end

local function addSign(parent: Instance, building: Part, title: string, subtitle: string)
  local board = makePart(parent, "Identificação - " .. title, Vector3.new(math.min(building.Size.X - 8, 52), 5, 0.6),
    building.Position + Vector3.new(0, building.Size.Y * 0.32, -building.Size.Z / 2 - 0.35),
    Color3.fromRGB(34, 42, 43), Enum.Material.Metal)
  local gui = Instance.new("SurfaceGui")
  gui.Name = "Placa"
  gui.Face = Enum.NormalId.Front
  gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
  gui.PixelsPerStud = 32
  gui.Parent = board
  local label = Instance.new("TextLabel")
  label.Size = UDim2.fromScale(1, 1)
  label.BackgroundTransparency = 1
  label.Text = title .. "\n" .. subtitle
  label.TextColor3 = Color3.fromRGB(235, 231, 215)
  label.TextScaled = true
  label.Font = Enum.Font.GothamBold
  label.Parent = gui
end

local function buildRoads(parent: Instance)
  makePart(parent, "Avenida Principal", Vector3.new(700, 1, 34), Vector3.new(0, -0.5, 0), COLORS.Asphalt, Enum.Material.Asphalt)
  makePart(parent, "Avenida Transversal", Vector3.new(34, 1, 700), Vector3.new(0, -0.49, 0), COLORS.Asphalt, Enum.Material.Asphalt)

  for _, side in {-1, 1} do
    makePart(parent, "Calcada Avenida Norte-Sul", Vector3.new(700, 1.2, 8), Vector3.new(0, -0.2, side * 22), COLORS.Sidewalk, Enum.Material.Concrete)
    makePart(parent, "Calcada Avenida Leste-Oeste", Vector3.new(8, 1.2, 700), Vector3.new(side * 22, -0.19, 0), COLORS.Sidewalk, Enum.Material.Concrete)
    makePart(parent, "Meio-fio longitudinal", Vector3.new(700, 1.3, 0.8), Vector3.new(0, 0.1, side * 17.8), COLORS.Curb, Enum.Material.Concrete)
    makePart(parent, "Meio-fio transversal", Vector3.new(0.8, 1.3, 700), Vector3.new(side * 17.8, 0.11, 0), COLORS.Curb, Enum.Material.Concrete)
  end

  for x = -320, 320, 32 do
    makePart(parent, "Faixa central - avenida", Vector3.new(15, 0.08, 0.35), Vector3.new(x, 0.06, 0), COLORS.Line, Enum.Material.SmoothPlastic)
  end
  for z = -320, 320, 32 do
    makePart(parent, "Faixa central - transversal", Vector3.new(0.35, 0.08, 15), Vector3.new(0, 0.07, z), COLORS.Line, Enum.Material.SmoothPlastic)
  end

  -- Ruas coletoras delimitam os quarteirões e conectam os estabelecimentos.
  for _, x in {-195, 195} do
    makePart(parent, "Rua coletora", Vector3.new(700, 0.9, 16), Vector3.new(x, -0.55, 0), COLORS.Asphalt, Enum.Material.Asphalt)
    for _, side in {-1, 1} do
      makePart(parent, "Calcada de rua coletora", Vector3.new(700, 1, 5), Vector3.new(x + side * 11, -0.2, 0), COLORS.Sidewalk, Enum.Material.Concrete)
    end
  end
  for _, z in {-190, 170} do
    makePart(parent, "Rua coletora", Vector3.new(16, 0.9, 700), Vector3.new(0, -0.54, z), COLORS.Asphalt, Enum.Material.Asphalt)
    for _, side in {-1, 1} do
      makePart(parent, "Calcada de rua coletora", Vector3.new(5, 1, 700), Vector3.new(0, -0.19, z + side * 11), COLORS.Sidewalk, Enum.Material.Concrete)
    end
  end

  for i = -3, 3 do
    makePart(parent, "Faixa de pedestres", Vector3.new(2.2, 0.1, 12), Vector3.new(i * 3.2, 0.08, 20), Color3.fromRGB(230, 228, 216), Enum.Material.SmoothPlastic)
    makePart(parent, "Faixa de pedestres", Vector3.new(12, 0.1, 2.2), Vector3.new(20, 0.08, i * 3.2), Color3.fromRGB(230, 228, 216), Enum.Material.SmoothPlastic)
  end
end

local function buildStreetFurniture(parent: Instance)
  local furniture = Instance.new("Folder")
  furniture.Name = "04 - Mobiliário urbano"
  furniture.Parent = parent

  local lampPositions = {
    Vector3.new(-280, 0, -27), Vector3.new(-140, 0, -27),
    Vector3.new(140, 0, -27), Vector3.new(280, 0, -27),
    Vector3.new(-280, 0, 27), Vector3.new(-140, 0, 27),
    Vector3.new(140, 0, 27), Vector3.new(280, 0, 27),
  }

  for index, position in lampPositions do
    local pole = makePart(furniture, "Poste de iluminação", Vector3.new(0.7, 13, 0.7),
      position + Vector3.new(0, 6.5, 0), Color3.fromRGB(65, 69, 67), Enum.Material.Metal)
    pole.Shape = Enum.PartType.Cylinder
    pole.CFrame = CFrame.new(pole.Position) * CFrame.Angles(0, 0, math.rad(90))

    local arm = makePart(furniture, "Braço do poste", Vector3.new(5, 0.45, 0.45),
      position + Vector3.new(index % 2 == 0 and -2 or 2, 12.4, 0), Color3.fromRGB(65, 69, 67), Enum.Material.Metal)
    local head = makePart(furniture, "Luminária", Vector3.new(2.2, 0.5, 1.2),
      arm.Position + Vector3.new(index % 2 == 0 and -2 or 2, -0.15, 0), Color3.fromRGB(190, 181, 143), Enum.Material.Metal)
    local light = Instance.new("PointLight")
    light.Name = "Luz pública"
    light.Color = Color3.fromRGB(255, 225, 176)
    light.Brightness = 1.1
    light.Range = 24
    light.Shadows = true
    light.Parent = head
  end
end

local function buildBuilding(parent: Instance, definition: any)
  local height = definition.size.Y
  local position = definition.position
  local size = definition.size
  local model = Instance.new("Model")
  model.Name = definition.name
  model.Parent = parent

  local body = makePart(model, "Estrutura", size, position + Vector3.new(0, height / 2, 0), definition.color, Enum.Material.Concrete)
  body:SetAttribute("PointOfInterest", definition.kind)
  makePart(model, "Cobertura", Vector3.new(size.X + 2, 2, size.Z + 2), position + Vector3.new(0, height + 1, 0), Color3.fromRGB(76, 77, 72), Enum.Material.Concrete)

  local floors = definition.floors
  local windowHeight = math.max(8, height / (floors + 1))
  for floorIndex = 1, floors do
    local y = position.Y + 5 + (floorIndex - 1) * windowHeight
    for column = -1, 1 do
      local x = column * (size.X / 4)
      if not (floorIndex == 1 and column == 0) then
        makePart(model, "Janela frontal", Vector3.new(8, 6, 0.35), position + Vector3.new(x, y, -size.Z / 2 - 0.22), COLORS.Glass, Enum.Material.Glass, 0.12)
      end
    end
  end

  makePart(model, "Porta de entrada", Vector3.new(6, 10, 0.5), position + Vector3.new(0, 5, -size.Z / 2 - 0.3), COLORS.Metal, Enum.Material.Metal)
  addSign(model, body, definition.name, definition.kind)

  if definition.damaged then
    makePart(model, "Painel danificado", Vector3.new(18, 1.2, 0.8), position + Vector3.new(-size.X / 3, height * 0.68, -size.Z / 2 - 0.7), Color3.fromRGB(55, 59, 53), Enum.Material.Metal)
    makePart(model, "Entulho", Vector3.new(12, 2, 8), position + Vector3.new(size.X / 2 + 4, 1, -size.Z / 2), Color3.fromRGB(91, 87, 78), Enum.Material.Rock)
    makePart(model, "Vegetação invasora", Vector3.new(2, 7, 2), position + Vector3.new(-size.X / 2 - 1, 3.5, size.Z / 2), Color3.fromRGB(56, 91, 52), Enum.Material.Grass)
  end
end

local function buildPark(parent: Instance)
  local park = Instance.new("Model")
  park.Name = "Praça da Esperança"
  park.Parent = parent
  makePart(park, "Área gramada", Vector3.new(76, 1, 76), Vector3.new(72, -0.05, 72), COLORS.Grass, Enum.Material.Grass)
  makePart(park, "Caminho central", Vector3.new(8, 0.2, 76), Vector3.new(72, 0.55, 72), COLORS.Sidewalk, Enum.Material.Concrete)
  makePart(park, "Caminho transversal", Vector3.new(76, 0.2, 8), Vector3.new(72, 0.56, 72), COLORS.Sidewalk, Enum.Material.Concrete)

  for _, offset in {Vector3.new(-24, 0, -22), Vector3.new(24, 0, -22), Vector3.new(-24, 0, 22), Vector3.new(24, 0, 22)} do
    local bench = makePart(park, "Banco da praça", Vector3.new(12, 1.2, 2), Vector3.new(72 + offset.X, 2, 72 + offset.Z), Color3.fromRGB(105, 78, 55), Enum.Material.Wood)
    makePart(park, "Encosto do banco", Vector3.new(12, 3, 0.8), bench.Position + Vector3.new(0, 1.7, 0.8), Color3.fromRGB(105, 78, 55), Enum.Material.Wood)
  end

  local spawn = Instance.new("SpawnLocation")
  spawn.Name = "Spawn - Praça da Esperança"
  spawn.Size = Vector3.new(8, 1, 8)
  spawn.Position = Vector3.new(72, 1, 72)
  spawn.Anchored = true
  spawn.Neutral = true
  spawn.Duration = 0
  spawn.Transparency = 1
  spawn.CanCollide = false
  spawn.Parent = park

  local sign = makePart(park, "Totem - Praça da Esperança", Vector3.new(12, 8, 1), Vector3.new(72, 5, 30), Color3.fromRGB(42, 52, 48), Enum.Material.Metal)
  local gui = Instance.new("SurfaceGui")
  gui.Face = Enum.NormalId.Front
  gui.Parent = sign
  local label = Instance.new("TextLabel")
  label.Size = UDim2.fromScale(1, 1)
  label.BackgroundTransparency = 1
  label.Text = "NOVA ESPERANÇA\nPRAÇA DA ESPERANÇA"
  label.TextColor3 = Color3.fromRGB(239, 233, 211)
  label.TextScaled = true
  label.Font = Enum.Font.GothamBold
  label.Parent = gui
end

function CityBuilder.Build(): Model
  local existing = Workspace:FindFirstChild(WORLD_NAME)
  if existing then existing:Destroy() end

  local world = Instance.new("Model")
  world.Name = WORLD_NAME
  world.Parent = Workspace

  local ground = makePart(world, "Terreno base - região inicial", Vector3.new(760, 2, 760), Vector3.new(0, -2, 0), Color3.fromRGB(83, 91, 76), Enum.Material.Ground)
  ground.Locked = true

  local roads = Instance.new("Folder")
  roads.Name = "01 - Vias e calçadas"
  roads.Parent = world
  buildRoads(roads)

  local buildings = Instance.new("Folder")
  buildings.Name = "02 - Edificações e estabelecimentos"
  buildings.Parent = world
  for _, definition in Layout do
    buildBuilding(buildings, definition)
  end

  local landmarks = Instance.new("Folder")
  landmarks.Name = "03 - Pontos de interesse"
  landmarks.Parent = world
  buildPark(landmarks)
  buildStreetFurniture(world)

  print(string.format("[OUTLAND][WORLD] Região inicial construída: %d edificações.", #Layout))
  return world
end

return CityBuilder
