--!strict

local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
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

local function addInteriorFurniture(model: Model, definition: any)
  local center = definition.position
  local size = definition.size
  local floorY = center.Y
  local function furniture(name: string, partSize: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
    local part = makePart(model, name, partSize, center + Vector3.new(offset.X, floorY + offset.Y, offset.Z), color, material)
    part.CanCollide = true
    return part
  end

  if definition.kind == "HOSPITAL" then
    for index = 1, 3 do
      local x = (index - 2) * 15
      furniture("Leito hospitalar", Vector3.new(8, 1, 13), Vector3.new(x, 1, 5), Color3.fromRGB(218, 222, 218), Enum.Material.Metal)
      furniture("Colchão hospitalar", Vector3.new(7.5, 0.6, 11), Vector3.new(x, 1.8, 5), Color3.fromRGB(225, 235, 230), Enum.Material.Fabric)
      furniture("Travesseiro", Vector3.new(5, 0.8, 2), Vector3.new(x, 2.5, 9), Color3.fromRGB(245, 245, 238), Enum.Material.Fabric)
      furniture("Mesa auxiliar", Vector3.new(3, 3, 3), Vector3.new(x + 6, 1.5, 4), Color3.fromRGB(180, 184, 178), Enum.Material.Metal)
    end
    furniture("Balcão de recepção", Vector3.new(18, 4, 3), Vector3.new(0, 2, -size.Z / 2 + 15), Color3.fromRGB(221, 224, 216), Enum.Material.SmoothPlastic)
  elseif definition.kind == "SUPERMERCADO" then
    for row = -1, 1 do
      furniture("Gôndola de mercado", Vector3.new(5, 5, size.Z - 18), Vector3.new(row * 15, 2.5, 4), Color3.fromRGB(160, 147, 117), Enum.Material.Wood)
      for shelf = 1, 3 do
        furniture("Prateleira", Vector3.new(5.4, 0.25, size.Z - 19), Vector3.new(row * 15, shelf * 1.2, 4), Color3.fromRGB(205, 195, 168), Enum.Material.Metal)
      end
    end
    furniture("Caixa do mercado", Vector3.new(10, 3, 4), Vector3.new(0, 1.5, -size.Z / 2 + 9), Color3.fromRGB(89, 106, 85), Enum.Material.Wood)
  elseif definition.kind == "RESTAURANTE" then
    for x = -1, 1 do
      for z = 0, 1 do
        furniture("Mesa do restaurante", Vector3.new(7, 0.7, 7), Vector3.new(x * 17, 2.8, z * 15), Color3.fromRGB(112, 75, 51), Enum.Material.Wood)
        for _, dx in {-4, 4} do
          furniture("Cadeira do restaurante", Vector3.new(2, 2.5, 2), Vector3.new(x * 17 + dx, 1.25, z * 15 + 5), Color3.fromRGB(61, 75, 65), Enum.Material.Wood)
        end
      end
    end
    furniture("Balcão de atendimento", Vector3.new(20, 4, 4), Vector3.new(0, 2, -size.Z / 2 + 9), Color3.fromRGB(115, 70, 48), Enum.Material.Wood)
  elseif definition.kind == "OFICINA" then
    furniture("Bancada mecânica", Vector3.new(22, 3, 4), Vector3.new(-15, 1.5, 9), Color3.fromRGB(76, 82, 82), Enum.Material.Metal)
    furniture("Armário de ferramentas", Vector3.new(5, 8, 4), Vector3.new(size.X / 2 - 5, 4, 9), Color3.fromRGB(174, 82, 49), Enum.Material.Metal)
    furniture("Elevador automotivo", Vector3.new(22, 0.8, 3), Vector3.new(0, 0.5, 2), Color3.fromRGB(198, 164, 61), Enum.Material.Metal)
  elseif definition.kind == "POLÍCIA" or definition.kind == "PREFEITURA" then
    furniture("Balcão de atendimento", Vector3.new(22, 4, 4), Vector3.new(0, 2, -size.Z / 2 + 10), Color3.fromRGB(83, 103, 116), Enum.Material.Wood)
    for x = -1, 1 do
      furniture("Mesa administrativa", Vector3.new(8, 2.5, 5), Vector3.new(x * 17, 1.25, 10), Color3.fromRGB(116, 99, 77), Enum.Material.Wood)
      furniture("Cadeira administrativa", Vector3.new(2, 3, 2), Vector3.new(x * 17, 1.5, 14), Color3.fromRGB(48, 57, 61), Enum.Material.Metal)
    end
  elseif definition.kind == "MORADIA" then
    furniture("Sofá residencial", Vector3.new(15, 3, 4), Vector3.new(-12, 1.5, 8), Color3.fromRGB(105, 111, 104), Enum.Material.Fabric)
    furniture("Mesa de centro", Vector3.new(8, 1, 5), Vector3.new(-12, 1, 0), Color3.fromRGB(112, 78, 54), Enum.Material.Wood)
    furniture("Cama residencial", Vector3.new(12, 2, 15), Vector3.new(15, 1, 9), Color3.fromRGB(222, 222, 211), Enum.Material.Fabric)
    furniture("Armário residencial", Vector3.new(5, 9, 4), Vector3.new(size.X / 2 - 5, 4.5, -8), Color3.fromRGB(118, 83, 58), Enum.Material.Wood)
  elseif definition.kind == "COMBUSTÍVEL" then
    furniture("Balcão do posto", Vector3.new(14, 3, 4), Vector3.new(0, 1.5, -size.Z / 2 + 10), Color3.fromRGB(178, 166, 129), Enum.Material.Metal)
    for x = -1, 1 do
      furniture("Bomba de combustível", Vector3.new(3, 7, 3), Vector3.new(x * 17, 3.5, 8), Color3.fromRGB(191, 65, 52), Enum.Material.Metal)
    end
  else
    furniture("Balcão de serviço", Vector3.new(18, 3, 4), Vector3.new(0, 1.5, -size.Z / 2 + 10), Color3.fromRGB(103, 112, 108), Enum.Material.Metal)
    furniture("Banco de espera", Vector3.new(12, 1, 3), Vector3.new(0, 1, 12), Color3.fromRGB(104, 81, 59), Enum.Material.Wood)
  end
end

local function addArchitecturalDetails(model: Model, definition: any)
  local position = definition.position
  local size = definition.size
  local halfX, halfZ = size.X / 2, size.Z / 2
  local frontZ = position.Z - halfZ - 1.5
  local function detail(name: string, partSize: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
    local part = makePart(model, name, partSize, position + offset, color, material)
    part.CanCollide = false
    return part
  end

  if definition.kind == "HOSPITAL" then
    detail("Marquise da emergência", Vector3.new(24, 1, 8), Vector3.new(0, 12, -halfZ - 4), Color3.fromRGB(224, 226, 218), Enum.Material.Metal)
    for _, x in {-10, 10} do
      detail("Coluna da emergência", Vector3.new(0.9, 11, 0.9), Vector3.new(x, 5.5, -halfZ - 7), Color3.fromRGB(208, 211, 202), Enum.Material.Concrete)
    end
    detail("Cruz hospitalar vertical", Vector3.new(1.6, 6, 0.6), Vector3.new(-halfX + 8, size.Y - 8, -halfZ - 1.7), Color3.fromRGB(190, 54, 49), Enum.Material.Neon)
    detail("Cruz hospitalar horizontal", Vector3.new(6, 1.6, 0.6), Vector3.new(-halfX + 8, size.Y - 8, -halfZ - 1.7), Color3.fromRGB(190, 54, 49), Enum.Material.Neon)
  elseif definition.kind == "POLÍCIA" then
    detail("Faixa institucional azul", Vector3.new(size.X - 4, 2.2, 0.45), Vector3.new(0, 17, -halfZ - 1.25), Color3.fromRGB(42, 73, 105), Enum.Material.Metal)
    detail("Brasão da delegacia", Vector3.new(5, 5, 0.5), Vector3.new(0, 24, -halfZ - 1.4), Color3.fromRGB(211, 190, 115), Enum.Material.Metal)
    for _, x in {-halfX - 3, halfX + 3} do
      detail("Mastro da delegacia", Vector3.new(0.35, 15, 0.35), Vector3.new(x, 7.5, -halfZ - 3), Color3.fromRGB(83, 89, 89), Enum.Material.Metal)
      detail("Bandeira institucional", Vector3.new(4, 2.2, 0.15), Vector3.new(x + 2, 12, -halfZ - 3), Color3.fromRGB(43, 81, 122), Enum.Material.Fabric)
    end
  elseif definition.kind == "SUPERMERCADO" then
    detail("Marquise do mercado", Vector3.new(26, 1, 6), Vector3.new(0, 12, -halfZ - 3), Color3.fromRGB(175, 63, 52), Enum.Material.Metal)
    for stripe = -2, 2 do
      detail("Listra da marquise", Vector3.new(1.1, 0.15, 5.8), Vector3.new(stripe * 5, 11.45, -halfZ - 3), Color3.fromRGB(235, 224, 194), Enum.Material.SmoothPlastic)
    end
    detail("Plataforma de carga", Vector3.new(18, 1, 8), Vector3.new(halfX + 8, 0.5, 5), Color3.fromRGB(119, 119, 109), Enum.Material.Concrete)
  elseif definition.kind == "OFICINA" then
    detail("Portão metálico da oficina", Vector3.new(18, 12, 0.45), Vector3.new(-size.X / 4, 6, -halfZ - 1.3), Color3.fromRGB(67, 75, 77), Enum.Material.Metal)
    for line = 1, 5 do
      detail("Ripa do portão", Vector3.new(17.6, 0.18, 0.55), Vector3.new(-size.X / 4, line * 2, -halfZ - 1.6), Color3.fromRGB(112, 119, 117), Enum.Material.Metal)
    end
    detail("Placa de oficina", Vector3.new(20, 3, 0.5), Vector3.new(0, size.Y - 5, -halfZ - 1.3), Color3.fromRGB(160, 91, 48), Enum.Material.Metal)
  elseif definition.kind == "MORADIA" then
    local balconyY = 24
    detail("Sacada residencial", Vector3.new(32, 1, 6), Vector3.new(0, balconyY, -halfZ - 3), Color3.fromRGB(133, 127, 115), Enum.Material.Concrete)
    detail("Guarda-corpo da sacada", Vector3.new(32, 2.2, 0.35), Vector3.new(0, balconyY + 1.6, -halfZ - 5.7), Color3.fromRGB(74, 80, 79), Enum.Material.Metal)
    for _, x in {-14, 0, 14} do
      detail("Vaso de sacada", Vector3.new(4, 2, 3), Vector3.new(x, balconyY + 2, -halfZ - 4), Color3.fromRGB(112, 77, 56), Enum.Material.Wood)
    end
  elseif definition.kind == "RESTAURANTE" then
    detail("Marquise do restaurante", Vector3.new(24, 1, 6), Vector3.new(0, 11, -halfZ - 3), Color3.fromRGB(145, 76, 52), Enum.Material.Fabric)
    for _, x in {-17, 17} do
      detail("Mesa externa", Vector3.new(6, 0.7, 6), Vector3.new(x, 2.2, -halfZ - 8), Color3.fromRGB(112, 75, 51), Enum.Material.Wood)
      detail("Base da mesa externa", Vector3.new(0.8, 2, 0.8), Vector3.new(x, 1, -halfZ - 8), Color3.fromRGB(63, 65, 61), Enum.Material.Metal)
    end
  elseif definition.kind == "COMBUSTÍVEL" then
    detail("Cobertura das bombas", Vector3.new(48, 1, 25), Vector3.new(0, 12, -halfZ - 13), Color3.fromRGB(195, 195, 179), Enum.Material.Metal)
    detail("Faixa vermelha do posto", Vector3.new(48, 1.2, 0.6), Vector3.new(0, 11.2, -halfZ - 25.4), Color3.fromRGB(178, 55, 46), Enum.Material.Metal)
    for _, x in {-21, 21} do
      detail("Pilar da cobertura do posto", Vector3.new(0.8, 11, 0.8), Vector3.new(x, 5.5, -halfZ - 13), Color3.fromRGB(88, 91, 85), Enum.Material.Metal)
    end
    for _, x in {-12, 0, 12} do
      detail("Bomba externa de combustível", Vector3.new(3, 6, 3), Vector3.new(x, 3, -halfZ - 13), Color3.fromRGB(190, 63, 49), Enum.Material.Metal)
    end
  elseif definition.kind == "PREFEITURA" then
    detail("Escadaria da prefeitura", Vector3.new(30, 1, 7), Vector3.new(0, 0.5, -halfZ - 4), Color3.fromRGB(174, 174, 164), Enum.Material.Concrete)
    for _, x in {-25, -8, 8, 25} do
      detail("Coluna da prefeitura", Vector3.new(2, 18, 2), Vector3.new(x, 9, -halfZ - 2), Color3.fromRGB(205, 204, 190), Enum.Material.Marble)
    end
    detail("Frontão da prefeitura", Vector3.new(58, 3, 2), Vector3.new(0, 19, -halfZ - 2), Color3.fromRGB(194, 192, 178), Enum.Material.Concrete)
  elseif definition.kind == "TRANSPORTE" then
    detail("Plataforma do terminal", Vector3.new(56, 0.7, 16), Vector3.new(0, 0.35, -halfZ - 10), Color3.fromRGB(133, 140, 137), Enum.Material.Concrete)
    detail("Cobertura da plataforma", Vector3.new(58, 1, 18), Vector3.new(0, 12, -halfZ - 10), Color3.fromRGB(69, 87, 91), Enum.Material.Metal)
    for _, x in {-26, 0, 26} do
      detail("Pilar da plataforma", Vector3.new(0.7, 12, 0.7), Vector3.new(x, 6, -halfZ - 10), Color3.fromRGB(75, 84, 85), Enum.Material.Metal)
    end
    detail("Painel de linhas", Vector3.new(12, 5, 0.5), Vector3.new(halfX - 9, 7, -halfZ - 1.4), Color3.fromRGB(35, 61, 67), Enum.Material.Metal)
  elseif definition.kind == "SERVIÇOS" then
    detail("Portão do galpão", Vector3.new(20, 14, 0.5), Vector3.new(size.X / 4, 7, -halfZ - 1.3), Color3.fromRGB(71, 77, 73), Enum.Material.CorrodedMetal)
    for line = 1, 6 do
      detail("Ranhura do portão", Vector3.new(19.5, 0.18, 0.6), Vector3.new(size.X / 4, line * 2, -halfZ - 1.6), Color3.fromRGB(117, 111, 96), Enum.Material.Metal)
    end
    detail("Chaminé industrial", Vector3.new(5, 18, 5), Vector3.new(halfX - 8, size.Y + 9, halfZ - 8), Color3.fromRGB(89, 86, 77), Enum.Material.CorrodedMetal)
  end
end

local function addBuildingFinish(model: Model, definition: any)
  local position=definition.position
  local size=definition.size
  local halfX,halfZ=size.X/2,size.Z/2
  local floors=math.max(1,definition.floors or 1)
  local trimColor=Color3.fromRGB(75,79,75)
  local accent=if definition.kind=="HOSPITAL" then Color3.fromRGB(63,133,133)
    elseif definition.kind=="POLÍCIA" then Color3.fromRGB(45,76,111)
    elseif definition.kind=="SUPERMERCADO" then Color3.fromRGB(174,63,51)
    elseif definition.kind=="RESTAURANTE" then Color3.fromRGB(175,119,70)
    elseif definition.kind=="MORADIA" then Color3.fromRGB(112,100,87)
    else Color3.fromRGB(103,111,105)
  local function detail(name: string, partSize: Vector3, offset: Vector3, color: Color3, material: Enum.Material, transparency: number?)
    local part=makePart(model,name,partSize,position+offset,color,material,transparency)
    part.CanCollide=false
    part.CanTouch=false
    part.CanQuery=false
    return part
  end

  -- Base, frisos, cornija e pilastras criam profundidade na fachada.
  detail("Rodapé arquitetônico",Vector3.new(size.X+1,1.4,0.7),Vector3.new(0,1,-halfZ-1.3),trimColor,Enum.Material.Concrete)
  detail("Cornija superior frontal",Vector3.new(size.X+2,1.2,1.4),Vector3.new(0,size.Y-0.6,-halfZ-1.5),accent,Enum.Material.Concrete)
  detail("Friso horizontal da fachada",Vector3.new(size.X,0.45,0.55),Vector3.new(0,size.Y*0.52,-halfZ-1.4),accent,Enum.Material.Metal)
  for _,x in {-halfX+2,halfX-2} do
    detail("Pilastra frontal",Vector3.new(1.5,size.Y-2,0.8),Vector3.new(x,size.Y/2,-halfZ-1.35),trimColor,Enum.Material.Concrete)
    detail("Capitel da pilastra",Vector3.new(2.4,0.7,1.1),Vector3.new(x,size.Y-1.7,-halfZ-1.4),accent,Enum.Material.Concrete)
  end

  -- Janelas superiores repetidas por pavimento, com moldura e peitoril.
  if floors>1 then
    local floorHeight=size.Y/floors
    for floorIndex=2,floors do
      local y=(floorIndex-0.5)*floorHeight
      for column=-1,1 do
        local x=column*(halfX-13)
        local glass=detail("Janela de pavimento",Vector3.new(7,6,0.22),Vector3.new(x,y,-halfZ-1.28),Color3.fromRGB(94,143,158),Enum.Material.Glass,0.28)
        detail("Moldura da janela",Vector3.new(7.9,6.9,0.3),Vector3.new(x,y,-halfZ-1.48),accent,Enum.Material.Metal)
        detail("Peitoril de janela",Vector3.new(8.5,0.5,0.7),Vector3.new(x,y-3.25,-halfZ-1.5),trimColor,Enum.Material.Concrete)
      end
      detail("Faixa entre pavimentos",Vector3.new(size.X+1,0.55,0.8),Vector3.new(0,floorIndex*floorHeight,-halfZ-1.35),accent,Enum.Material.Concrete)
    end
  end

  -- Janelas laterais para que os edifícios não pareçam caixas cegas.
  for _,side in {-1,1} do
    for row=1,math.max(2,math.floor(size.Z/18)) do
      local z=-halfZ+row*(size.Z/(math.max(2,math.floor(size.Z/18))+1))
      local y=math.min(size.Y-6,10+(row%2)*4)
      detail("Janela lateral",Vector3.new(0.25,5,7),Vector3.new(side*(halfX+0.12),y,z),Color3.fromRGB(94,143,158),Enum.Material.Glass,0.25)
      detail("Moldura lateral",Vector3.new(0.35,5.8,7.8),Vector3.new(side*(halfX+0.25),y,z),accent,Enum.Material.Metal)
    end
  end

  -- Fachadas ganham ritmo de esquadrias e uma entrada legível mesmo à distância.
  if floors == 1 then
    for column=-1,1 do
      local x=column*(halfX-14)
      local y=math.max(15,size.Y*0.68)
      detail("Esquadria superior frontal",Vector3.new(8,6,0.24),Vector3.new(x,y,-halfZ-1.32),Color3.fromRGB(83,132,148),Enum.Material.Glass,0.2)
      detail("Moldura superior frontal",Vector3.new(8.9,6.9,0.35),Vector3.new(x,y,-halfZ-1.5),accent,Enum.Material.Metal)
      detail("Peitoril superior frontal",Vector3.new(9.4,0.55,0.7),Vector3.new(x,y-3.25,-halfZ-1.55),trimColor,Enum.Material.Concrete)
    end
  end

  -- Escadaria e pórtico diferenciam a entrada da massa principal.
  detail("Degrau externo inferior",Vector3.new(18,0.7,3.2),Vector3.new(0,0.35,-halfZ-3.2),Color3.fromRGB(166,164,151),Enum.Material.Concrete)
  detail("Degrau externo superior",Vector3.new(14,0.55,2.2),Vector3.new(0,0.85,-halfZ-2.2),Color3.fromRGB(190,187,171),Enum.Material.Concrete)
  for _,side in {-1,1} do
    detail("Pilar do acesso principal",Vector3.new(1.1,9,1.1),Vector3.new(side*6,4.5,-halfZ-2.4),accent,Enum.Material.Concrete)
    detail("Arandela externa",Vector3.new(0.8,1.8,0.45),Vector3.new(side*(halfX-5),7,-halfZ-1.8),Color3.fromRGB(236,205,132),Enum.Material.Neon)
  end

  -- Silhuetas de cobertura específicas para que cada equipamento público seja reconhecível.
  if definition.kind == "HOSPITAL" then
    detail("Plataforma técnica hospitalar",Vector3.new(22,0.8,22),Vector3.new(halfX-15,size.Y+2.4,halfZ-15),Color3.fromRGB(83,100,101),Enum.Material.Concrete)
    detail("Marca heliponto H",Vector3.new(5,0.18,1),Vector3.new(halfX-15,size.Y+2.95,halfZ-15),Color3.fromRGB(238,238,220),Enum.Material.Neon)
  elseif definition.kind == "POLÍCIA" then
    detail("Torre de comunicação",Vector3.new(1,15,1),Vector3.new(halfX-8,size.Y+7,halfZ-8),trimColor,Enum.Material.Metal)
    detail("Antena transversal",Vector3.new(8,0.45,0.45),Vector3.new(halfX-8,size.Y+13,halfZ-8),accent,Enum.Material.Metal)
  elseif definition.kind == "PREFEITURA" then
    detail("Frontão superior da prefeitura",Vector3.new(math.min(size.X-8,48),4,2),Vector3.new(0,size.Y+2,-halfZ-1.5),accent,Enum.Material.Concrete)
  elseif definition.kind == "MORADIA" then
    for floorIndex=1,floors do
      local y=floorIndex*(size.Y/floors)-2
      detail("Varanda frontal residencial",Vector3.new(size.X-16,0.65,4),Vector3.new(0,y,-halfZ-2.8),Color3.fromRGB(139,132,117),Enum.Material.Concrete)
      detail("Guarda-corpo residencial",Vector3.new(size.X-18,1.5,0.25),Vector3.new(0,y+1,-halfZ-4.7),trimColor,Enum.Material.Metal)
    end
  elseif definition.kind == "SUPERMERCADO" then
    detail("Platibanda de identidade do mercado",Vector3.new(size.X-4,4,1),Vector3.new(0,size.Y-3,-halfZ-1.8),accent,Enum.Material.Metal)
  elseif definition.kind == "TRANSPORTE" then
    detail("Relógio do terminal",Vector3.new(4,4,0.5),Vector3.new(halfX-8,20,-halfZ-1.8),Color3.fromRGB(231,225,204),Enum.Material.Neon)
  end

  -- Equipamentos de cobertura e drenagem dão acabamento à silhueta.
  detail("Casa de máquinas",Vector3.new(9,3,7),Vector3.new(halfX-9,size.Y+2.7,halfZ-8),Color3.fromRGB(92,98,94),Enum.Material.Metal)
  detail("Duto de ventilação",Vector3.new(2,5,2),Vector3.new(-halfX+8,size.Y+3,halfZ-8),Color3.fromRGB(108,112,107),Enum.Material.Metal)
  detail("Calha frontal",Vector3.new(size.X,0.35,0.45),Vector3.new(0,size.Y+0.1,-halfZ-1.2),trimColor,Enum.Material.Metal)

  if definition.kind=="SUPERMERCADO" or definition.kind=="RESTAURANTE" or definition.kind=="OFICINA" then
    detail("Marquise comercial",Vector3.new(math.min(size.X-8,42),1,5),Vector3.new(0,12,-halfZ-4),accent,Enum.Material.Metal)
    for stripe=-4,4 do
      detail("Faixa da marquise",Vector3.new(0.7,0.12,4.8),Vector3.new(stripe*4.5,11.42,-halfZ-4),Color3.fromRGB(232,222,199),Enum.Material.SmoothPlastic)
    end
  end
end

local function addFacadeUpgrade(model: Model, definition: any)
  local p, s = definition.position, definition.size
  local hx, hz = s.X/2, s.Z/2
  local facadeZ = -hz - 1.65
  local accent = if definition.kind == "HOSPITAL" then Color3.fromRGB(42,133,139)
    elseif definition.kind == "POLÍCIA" then Color3.fromRGB(35,68,105)
    elseif definition.kind == "SUPERMERCADO" then Color3.fromRGB(173,55,48)
    elseif definition.kind == "MORADIA" then Color3.fromRGB(143,111,77)
    elseif definition.kind == "RESTAURANTE" then Color3.fromRGB(151,83,51)
    elseif definition.kind == "COMBUSTÍVEL" then Color3.fromRGB(187,59,47)
    else Color3.fromRGB(74,93,91)
  local glassColor = Color3.fromRGB(65,112,132)
  local function part(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material, transparency: number?)
    local item = makePart(model, name, size, p + offset, color, material, transparency)
    item.CanCollide = false
    item.CanTouch = false
    item.CanQuery = false
    return item
  end
  local function window(name: string, x: number, y: number, w: number, h: number)
    part(name .. " - vidro", Vector3.new(w,h,0.22), Vector3.new(x,y,facadeZ), glassColor, Enum.Material.Glass, 0.18)
    local t = 0.42
    part(name .. " - moldura superior", Vector3.new(w+t*2,t,0.48), Vector3.new(x,y+h/2+t/2,facadeZ-0.16), accent, Enum.Material.Metal)
    part(name .. " - moldura inferior", Vector3.new(w+t*2,t,0.48), Vector3.new(x,y-h/2-t/2,facadeZ-0.16), accent, Enum.Material.Metal)
    part(name .. " - moldura esquerda", Vector3.new(t,h,0.48), Vector3.new(x-w/2-t/2,y,facadeZ-0.16), accent, Enum.Material.Metal)
    part(name .. " - moldura direita", Vector3.new(t,h,0.48), Vector3.new(x+w/2+t/2,y,facadeZ-0.16), accent, Enum.Material.Metal)
    part(name .. " - divisória", Vector3.new(0.18,h,0.28), Vector3.new(x,y,facadeZ-0.2), Color3.fromRGB(43,55,57), Enum.Material.Metal)
    part(name .. " - peitoril", Vector3.new(w+1.3,0.38,0.85), Vector3.new(x,y-h/2-0.5,facadeZ-0.28), Color3.fromRGB(105,107,99), Enum.Material.Concrete)
  end

  -- Vãos envidraçados com caixilhos vazados, em vez de placas sólidas sobre o vidro.
  local floors = math.max(1, definition.floors or 1)
  local columns = if s.X > 70 then 4 else 3
  local windowWidth = math.min(9, (s.X-18)/columns - 3)
  for floorIndex=1,floors do
    local y = if floors == 1 then math.max(12,s.Y*0.62) else (floorIndex-0.5)*(s.Y/floors)+1
    for col=1,columns do
      local x = (col-(columns+1)/2) * (s.X/(columns+0.5))
      local h = if definition.kind == "MORADIA" then 7 else 6.5
      if not (floorIndex == 1 and col == math.ceil(columns/2)) then
        window("Esquadria de fachada " .. floorIndex .. "-" .. col,x,y,windowWidth,h)
      end
    end
  end

  -- Pavimento térreo comercial: vitrines amplas, acesso destacado e marquise real.
  if floors == 1 then
    for _, x in {-s.X*0.29,s.X*0.29} do
      part("Vitrine ampla",Vector3.new(math.min(15,s.X*0.27),8,0.25),Vector3.new(x,7.5,facadeZ-0.04),Color3.fromRGB(72,128,145),Enum.Material.Glass,0.2)
    end
    part("Marquise frontal",Vector3.new(math.min(s.X-8,48),0.8,5.5),Vector3.new(0,13,-hz-4.0),accent,Enum.Material.Metal)
    part("Testeira da marquise",Vector3.new(math.min(s.X-10,44),1.5,0.6),Vector3.new(0,12.0,-hz-6.55),Color3.fromRGB(35,44,44),Enum.Material.Metal)
  end

  -- Varandas com laje, guarda-corpo e montantes para dar volume ao residencial.
  if definition.kind == "MORADIA" then
    for floorIndex=1,floors do
      local y = floorIndex*(s.Y/floors)-1
      part("Laje da varanda " .. floorIndex,Vector3.new(s.X-14,0.8,3.4),Vector3.new(0,y,-hz-3.1),Color3.fromRGB(143,137,124),Enum.Material.Concrete)
      part("Guarda-corpo de varanda " .. floorIndex,Vector3.new(s.X-16,1.25,0.18),Vector3.new(0,y+1,-hz-4.7),Color3.fromRGB(55,65,65),Enum.Material.Metal)
      for _, x in {-hx+9,hx-9} do
        part("Montante de varanda",Vector3.new(0.22,1.5,0.22),Vector3.new(x,y+1,-hz-4.7),Color3.fromRGB(55,65,65),Enum.Material.Metal)
      end
    end
  end

  -- Cobertura com platibanda, volume técnico e reservatório, quebrando a silhueta cúbica.
  local roofY = s.Y + 2.1
  part("Platibanda frontal",Vector3.new(s.X+1,2.8,0.8),Vector3.new(0,s.Y+2,-hz+0.3),accent,Enum.Material.Concrete)
  part("Platibanda posterior",Vector3.new(s.X+1,2.8,0.8),Vector3.new(0,s.Y+2,hz-0.3),accent,Enum.Material.Concrete)
  part("Platibanda lateral esquerda",Vector3.new(0.8,2.8,s.Z),Vector3.new(-hx+0.3,s.Y+2,0),accent,Enum.Material.Concrete)
  part("Platibanda lateral direita",Vector3.new(0.8,2.8,s.Z),Vector3.new(hx-0.3,s.Y+2,0),accent,Enum.Material.Concrete)
  part("Casa de máquinas elevada",Vector3.new(math.min(18,s.X*0.3),5,math.min(14,s.Z*0.3)),Vector3.new(hx-12,roofY+2.5,hz-10),Color3.fromRGB(93,101,99),Enum.Material.Metal)
  local tank = part("Caixa d'água",Vector3.new(6,6,6),Vector3.new(-hx+9,roofY+3,hz-9),Color3.fromRGB(117,128,125),Enum.Material.Metal)
  tank.Shape = Enum.PartType.Cylinder
  tank.CFrame = CFrame.new(tank.Position) * CFrame.Angles(0,0,math.rad(90))
  part("Painel de identidade da fachada",Vector3.new(math.min(s.X-14,42),3.2,0.55),Vector3.new(0,s.Y*0.86,facadeZ-0.35),accent,Enum.Material.Metal)
  if definition.kind == "HOSPITAL" then
    part("Letreiro de emergência",Vector3.new(22,2.2,0.55),Vector3.new(0,15,facadeZ-0.5),Color3.fromRGB(180,46,45),Enum.Material.Neon)
    part("Marquise da entrada hospitalar",Vector3.new(30,1.1,8),Vector3.new(0,12,-hz-5),Color3.fromRGB(225,228,218),Enum.Material.Metal)
    for _, x in {-13,13} do part("Pilar da entrada hospitalar",Vector3.new(0.9,11,0.9),Vector3.new(x,5.5,-hz-8),accent,Enum.Material.Concrete) end
  elseif definition.kind == "POLÍCIA" then
    part("Faixa azul institucional",Vector3.new(s.X-8,2.3,0.6),Vector3.new(0,18,facadeZ-0.45),Color3.fromRGB(32,63,103),Enum.Material.Metal)
    part("Torre de observação",Vector3.new(12,11,12),Vector3.new(hx-8,s.Y+7,hz-8),Color3.fromRGB(105,119,124),Enum.Material.Concrete)
  elseif definition.kind == "PREFEITURA" then
    for _, x in {-hx+10,-hx/2,0,hx/2,hx-10} do
      part("Coluna monumental",Vector3.new(1.8,18,1.8),Vector3.new(x,9,-hz-2.4),Color3.fromRGB(205,203,189),Enum.Material.Marble)
    end
    part("Frontão monumental",Vector3.new(s.X-8,3,2),Vector3.new(0,19,-hz-2.4),accent,Enum.Material.Marble)
  elseif definition.kind == "SUPERMERCADO" then
    part("Painel vermelho do mercado",Vector3.new(s.X-10,4,0.8),Vector3.new(0,s.Y-5,facadeZ-0.4),Color3.fromRGB(172,55,49),Enum.Material.Metal)
  elseif definition.kind == "RESTAURANTE" then
    part("Pérgola do restaurante",Vector3.new(s.X-16,0.6,8),Vector3.new(0,13,-hz-6),Color3.fromRGB(105,67,47),Enum.Material.Wood)
    for _, x in {-hx+10,hx-10} do part("Pilar da pérgola",Vector3.new(0.6,10,0.6),Vector3.new(x,5,-hz-8),accent,Enum.Material.Wood) end
  end
end

local function buildBuilding(parent: Instance, definition: any)
  local height = definition.size.Y
  local position = definition.position
  local size = definition.size
  local halfX, halfZ = size.X / 2, size.Z / 2
  local wall = 2
  local doorWidth, doorHeight = 8, 10
  local model = Instance.new("Model")
  model.Name = definition.name
  model.Parent = parent
  model:SetAttribute("BuildingKind", definition.kind)
  model:SetAttribute("InteriorAccessible", true)

  local floor = makePart(model, "Piso interno", Vector3.new(size.X - 2, 1.2, size.Z - 2), position + Vector3.new(0, 0.1, 0), Color3.fromRGB(145, 139, 124), Enum.Material.Concrete)
  floor.CanCollide = true
  local invisibleReference = makePart(model, "Referência da fachada", size, position + Vector3.new(0, height / 2, 0), definition.color, Enum.Material.SmoothPlastic, 1)
  invisibleReference.CanCollide = false
  invisibleReference.CanQuery = false
  invisibleReference.CanTouch = false

  -- Casca estrutural: quatro paredes independentes e uma abertura real na fachada.
  makePart(model, "Parede posterior", Vector3.new(size.X, height, wall), position + Vector3.new(0, height / 2, halfZ), definition.color, Enum.Material.Concrete)
  makePart(model, "Parede lateral esquerda", Vector3.new(wall, height, size.Z), position + Vector3.new(-halfX, height / 2, 0), definition.color, Enum.Material.Concrete)
  makePart(model, "Parede lateral direita", Vector3.new(wall, height, size.Z), position + Vector3.new(halfX, height / 2, 0), definition.color, Enum.Material.Concrete)
  local sideWidth = (size.X - doorWidth) / 2
  makePart(model, "Fachada esquerda", Vector3.new(sideWidth, height, wall), position + Vector3.new(-(doorWidth + sideWidth) / 2, height / 2, -halfZ), definition.color, Enum.Material.Concrete)
  makePart(model, "Fachada direita", Vector3.new(sideWidth, height, wall), position + Vector3.new((doorWidth + sideWidth) / 2, height / 2, -halfZ), definition.color, Enum.Material.Concrete)
  makePart(model, "Viga superior da entrada", Vector3.new(doorWidth, height - doorHeight, wall), position + Vector3.new(0, doorHeight + (height - doorHeight) / 2, -halfZ), definition.color, Enum.Material.Concrete)

  local roof = makePart(model, "Cobertura", Vector3.new(size.X + 2, 2, size.Z + 2), position + Vector3.new(0, height + 1, 0), Color3.fromRGB(67, 72, 70), Enum.Material.Concrete)
  roof.CanCollide = true

  -- Fachada comercial com esquadrias, vitrines e detalhes de acabamento.
  for _, x in {-halfX * 0.52, halfX * 0.52} do
    local window = makePart(model, "Vitrine frontal", Vector3.new(math.min(17, sideWidth - 5), math.min(9, height * 0.34), 0.25), position + Vector3.new(x, math.min(height - 7, 13), -halfZ - 1.12), COLORS.Glass, Enum.Material.Glass, 0.18)
    window.CanCollide = false
    local frame = makePart(model, "Moldura da vitrine", Vector3.new(window.Size.X + 1, window.Size.Y + 1, 0.4), window.Position + Vector3.new(0, 0, 0.16), COLORS.Metal, Enum.Material.Metal)
    frame.CanCollide = false
    frame.Transparency = 0.15
  end

  local door = makePart(model, "Porta funcional", Vector3.new(doorWidth - 0.5, doorHeight, 0.65), position + Vector3.new(0, doorHeight / 2, -halfZ - 1.3), COLORS.Metal, Enum.Material.Metal, 0.08)
  door:SetAttribute("IsOpen", false)
  local prompt = Instance.new("ProximityPrompt")
  prompt.Name = "AbrirFecharPorta"
  prompt.ActionText = "Abrir"
  prompt.ObjectText = definition.name
  prompt.HoldDuration = 0.15
  prompt.MaxActivationDistance = 11
  prompt.RequiresLineOfSight = false
  prompt.Parent = door
  local closedCFrame = door.CFrame
  local openCFrame = closedCFrame * CFrame.new((doorWidth - 1) / 2, 0, 0) * CFrame.Angles(0, math.rad(95), 0) * CFrame.new(-(doorWidth - 1) / 2, 0, 0)
  local moving = false
  prompt.Triggered:Connect(function()
    if moving or not door.Parent then return end
    moving = true
    local opening = not door:GetAttribute("IsOpen")
    door.CanCollide = not opening
    local tween = TweenService:Create(door, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
      CFrame = if opening then openCFrame else closedCFrame,
    })
    tween:Play()
    tween.Completed:Wait()
    door:SetAttribute("IsOpen", opening)
    prompt.ActionText = if opening then "Fechar" else "Abrir"
    moving = false
  end)

  addSign(model, invisibleReference, definition.name, definition.kind)
  addArchitecturalDetails(model, definition)
  addBuildingFinish(model, definition)
  addFacadeUpgrade(model, definition)
  addInteriorFurniture(model, definition)

  -- A iluminação interna dá leitura de espaço e ajuda na exploração noturna.
  local ceilingLight = makePart(model, "Luminária interna", Vector3.new(5, 0.3, 3), position + Vector3.new(0, height - 1.5, 0), Color3.fromRGB(235, 229, 196), Enum.Material.Neon)
  ceilingLight.CanCollide = false
  local light = Instance.new("PointLight")
  light.Color = Color3.fromRGB(255, 238, 204)
  light.Brightness = 1.2
  light.Range = math.min(32, size.X)
  light.Parent = ceilingLight

  if definition.damaged then
    makePart(model, "Painel danificado", Vector3.new(18, 1.2, 0.8), position + Vector3.new(-size.X / 3, height * 0.68, -halfZ - 1.1), Color3.fromRGB(55, 59, 53), Enum.Material.Metal)
    makePart(model, "Entulho", Vector3.new(12, 2, 8), position + Vector3.new(halfX + 4, 1, -halfZ), Color3.fromRGB(91, 87, 78), Enum.Material.Rock)
    makePart(model, "Vegetação invasora", Vector3.new(2, 7, 2), position + Vector3.new(-halfX - 1, 3.5, halfZ), Color3.fromRGB(56, 91, 52), Enum.Material.Grass)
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


local function buildTreesAndProps(parent: Instance)
  local folder = Instance.new("Folder")
  folder.Name = "06 - Vegetação e detalhes urbanos"
  folder.Parent = parent

  local treePositions = {
    Vector3.new(-145, 0, -55), Vector3.new(-145, 0, 55),
    Vector3.new(145, 0, -55), Vector3.new(145, 0, 55),
    Vector3.new(-165, 0, 185), Vector3.new(165, 0, 185),
    Vector3.new(35, 0, 125), Vector3.new(110, 0, 125),
    Vector3.new(35, 0, 150), Vector3.new(110, 0, 150),
    Vector3.new(-35, 0, 110), Vector3.new(175, 0, 110),
  }
  for index, position in treePositions do
    local trunk = makePart(folder, "Tronco de árvore", Vector3.new(2, 9, 2), position + Vector3.new(0, 4.5, 0), Color3.fromRGB(92, 68, 48), Enum.Material.Wood)
    trunk.Shape = Enum.PartType.Cylinder
    trunk.CFrame = CFrame.new(trunk.Position) * CFrame.Angles(0, 0, math.rad(90))
    local crown = makePart(folder, "Copa de árvore", Vector3.new(11, 12, 11), position + Vector3.new(0, 11, 0), index % 2 == 0 and Color3.fromRGB(62, 103, 66) or Color3.fromRGB(75, 113, 70), Enum.Material.Grass)
    crown.Shape = Enum.PartType.Ball
    crown.CanCollide = false
  end

  for _, position in {
    Vector3.new(35, 0, 35), Vector3.new(109, 0, 35),
    Vector3.new(35, 0, 109), Vector3.new(109, 0, 109),
    Vector3.new(-35, 0, 28), Vector3.new(35, 0, -35),
  } do
    local bin = makePart(folder, "Lixeira pública", Vector3.new(2.2, 3.5, 2.2), position + Vector3.new(0, 1.75, 0), Color3.fromRGB(61, 91, 79), Enum.Material.Metal)
    local lid = makePart(folder, "Tampa da lixeira", Vector3.new(2.5, 0.35, 2.5), bin.Position + Vector3.new(0, 1.9, 0), Color3.fromRGB(38, 55, 48), Enum.Material.Metal)
  end

  -- Abrigo de ônibus junto ao terminal, com banco e identificação.
  local shelter = Instance.new("Model")
  shelter.Name = "Abrigo de ônibus - Terminal"
  shelter.Parent = folder
  local shelterPosition = Vector3.new(160, 0, -275)
  makePart(shelter, "Piso do abrigo", Vector3.new(34, 0.6, 12), shelterPosition + Vector3.new(0, 0.3, 0), COLORS.Sidewalk, Enum.Material.Concrete)
  makePart(shelter, "Cobertura do abrigo", Vector3.new(36, 0.8, 14), shelterPosition + Vector3.new(0, 9, 0), COLORS.Metal, Enum.Material.Metal)
  for _, x in {-16, 16} do
    makePart(shelter, "Pilar do abrigo", Vector3.new(0.6, 9, 0.6), shelterPosition + Vector3.new(x, 4.5, 0), COLORS.Metal, Enum.Material.Metal)
  end
  makePart(shelter, "Banco do terminal", Vector3.new(18, 1.2, 2.5), shelterPosition + Vector3.new(0, 2, 3.5), Color3.fromRGB(104, 80, 57), Enum.Material.Wood)
  local timetable = makePart(shelter, "Painel de horários", Vector3.new(5, 6, 0.5), shelterPosition + Vector3.new(-12, 4, -5), Color3.fromRGB(40, 62, 68), Enum.Material.Metal)
  local surface = Instance.new("SurfaceGui")
  surface.Face = Enum.NormalId.Front
  surface.Parent = timetable
  local label = Instance.new("TextLabel")
  label.Size = UDim2.fromScale(1, 1)
  label.BackgroundTransparency = 1
  label.Text = "LINHAS\nCENTRO\nHOSPITAL\nMERCADO"
  label.TextColor3 = Color3.fromRGB(239, 236, 220)
  label.TextScaled = true
  label.Font = Enum.Font.GothamBold
  label.Parent = surface

  -- Veículos estacionados dão escala e vida às ruas; os veículos dirigíveis são fornecidos pela garagem.
  local function parkedCar(name: string, position: Vector3, color: Color3)
    local car = Instance.new("Model")
    car.Name = name
    car.Parent = folder
    local function part(partName: string, size: Vector3, offset: Vector3, partColor: Color3, material: Enum.Material, transparency: number?)
      local item = makePart(car, partName, size, position + offset, partColor, material, transparency)
      return item
    end
    part("Chassi", Vector3.new(6.5, 1.2, 11), Vector3.new(0, 1.2, 0), Color3.fromRGB(35, 39, 40), Enum.Material.Metal)
    part("Carroceria", Vector3.new(6.2, 1.1, 8.5), Vector3.new(0, 2, 0), color, Enum.Material.Metal)
    part("Teto", Vector3.new(5.4, 0.7, 4.7), Vector3.new(0, 3.4, 0.1), color, Enum.Material.Metal)
    part("Para-brisa", Vector3.new(5.1, 1.5, 0.2), Vector3.new(0, 3, -2.25), COLORS.Glass, Enum.Material.Glass, 0.35)
    part("Vidro traseiro", Vector3.new(5.1, 1.4, 0.2), Vector3.new(0, 3, 2.35), COLORS.Glass, Enum.Material.Glass, 0.35)
    for _, side in {-1, 1} do
      part("Vidro lateral", Vector3.new(0.2, 1.25, 4.1), Vector3.new(side * 2.8, 3, 0.1), COLORS.Glass, Enum.Material.Glass, 0.4)
      for _, z in {-3.6, 3.6} do
        local wheel = part("Pneu", Vector3.new(1.4, 1.4, 1.4), Vector3.new(side * 3.1, 0.9, z), Color3.fromRGB(24, 26, 27), Enum.Material.Rubber)
        wheel.Shape = Enum.PartType.Cylinder
        wheel.CFrame = CFrame.new(wheel.Position)
      end
      part("Farol", Vector3.new(1.1, 0.5, 0.2), Vector3.new(side * 2.2, 1.9, -5.45), Color3.fromRGB(255, 239, 190), Enum.Material.Neon)
      part("Lanterna", Vector3.new(1.1, 0.5, 0.2), Vector3.new(side * 2.2, 1.9, 5.45), Color3.fromRGB(190, 45, 40), Enum.Material.Neon)
    end
  end
  parkedCar("Veículo estacionado - Sedan azul", Vector3.new(-220, 0, 25), Color3.fromRGB(54, 92, 119))
  parkedCar("Veículo estacionado - Hatch vermelho", Vector3.new(-65, 0, 25), Color3.fromRGB(147, 63, 53))
  parkedCar("Veículo estacionado - Sedan cinza", Vector3.new(70, 0, -25), Color3.fromRGB(119, 121, 116))
  parkedCar("Veículo estacionado - Utilitário verde", Vector3.new(220, 0, -25), Color3.fromRGB(72, 97, 75))
end

function CityBuilder.Build(): Model
  local existing = Workspace:FindFirstChild(WORLD_NAME)
  if existing then existing:Destroy() end

  local world = Instance.new("Model")
  world.Name = WORLD_NAME
  world.Parent = Workspace

  local ground = makePart(world, "Terreno base - região inicial", Vector3.new(760, 2, 760), Vector3.new(0, -1, 0), Color3.fromRGB(83, 91, 76), Enum.Material.Ground)
  ground.Locked = true

  local roads = Instance.new("Folder")
  roads.Name = "01 - Vias e calçadas"
  roads.Parent = world
  buildRoads(roads)

  local buildings = Instance.new("Folder")
  buildings.Name = "02 - Edificações e estabelecimentos"
  buildings.Parent = world
  local builtBuildings = 0
  for _, definition in Layout do
    local ok, err = xpcall(function()
      buildBuilding(buildings, definition)
    end, debug.traceback)
    if ok then
      builtBuildings += 1
    else
      warn(string.format("[OUTLAND][WORLD][BUILDING] Falha em %s: %s", definition.name, tostring(err)))
    end
  end
  if builtBuildings == 0 then
    error("Nenhuma edificação pôde ser construída; consulte os erros [BUILDING] acima.")
  end
  print(string.format("[OUTLAND][WORLD] Edificações construídas: %d/%d.", builtBuildings, #Layout))

  local landmarks = Instance.new("Folder")
  landmarks.Name = "03 - Pontos de interesse"
  landmarks.Parent = world
  buildPark(landmarks)
  buildStreetFurniture(world)
  buildTreesAndProps(world)

  print(string.format("[OUTLAND][WORLD] Região inicial construída: %d edificações.", #Layout))
  return world
end

return CityBuilder
