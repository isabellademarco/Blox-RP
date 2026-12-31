--!strict

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrafficService = {}
local started = false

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

type TrafficCar = {
  model: Model,
  route: {Vector3},
  cumulative: {number},
  totalLength: number,
  progress: number,
  speed: number,
}

local cars: {TrafficCar} = {}

local function makePart(parent: Instance, name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material, transparency: number?)
  local part = Instance.new("Part")
  part.Name = name
  part.Size = size
  part.CFrame = CFrame.new(offset)
  part.Color = color
  part.Material = material
  part.Transparency = transparency or 0
  part.Anchored = true
  part.CanCollide = false
  part.CanTouch = false
  part.CanQuery = false
  part.Parent = parent
  return part
end

local function addDriver(car: Model, color: Color3, skin: Color3, name: string)
  local driver = Instance.new("Model")
  driver.Name = "NPC Motorista - " .. name
  driver:SetAttribute("IsOutlandNPC",true)
  driver:SetAttribute("Role","Motorista de trânsito")
  driver.Parent = car
  local torso = makePart(driver,"Torso",Vector3.new(1.35,1.5,0.65),Vector3.new(0,2.05,-0.45),color,Enum.Material.Fabric)
  local head = makePart(driver,"Head",Vector3.new(0.9,0.9,0.9),Vector3.new(0,3.15,-0.5),skin,Enum.Material.SmoothPlastic)
  makePart(driver,"Cabelo",Vector3.new(0.95,0.28,0.95),Vector3.new(0,3.62,-0.5),Color3.fromRGB(48,39,33),Enum.Material.SmoothPlastic)
  makePart(driver,"Braço esquerdo",Vector3.new(0.35,1.15,0.4),Vector3.new(-0.82,2.1,-0.85),color,Enum.Material.Fabric)
  makePart(driver,"Braço direito",Vector3.new(0.35,1.15,0.4),Vector3.new(0.82,2.1,-0.85),color,Enum.Material.Fabric)
  makePart(driver,"Perna esquerda",Vector3.new(0.5,0.9,0.5),Vector3.new(-0.35,1.05,0.05),Color3.fromRGB(39,44,48),Enum.Material.Fabric)
  makePart(driver,"Perna direita",Vector3.new(0.5,0.9,0.5),Vector3.new(0.35,1.05,0.05),Color3.fromRGB(39,44,48),Enum.Material.Fabric)
  local gui = Instance.new("BillboardGui")
  gui.Name = "IdentificacaoMotorista"
  gui.Size = UDim2.fromOffset(120,24)
  gui.StudsOffset = Vector3.new(0,1.1,0)
  gui.MaxDistance = 35
  gui.Parent = head
  local label = Instance.new("TextLabel")
  label.Size = UDim2.fromScale(1,1)
  label.BackgroundColor3 = Color3.fromRGB(25,34,35)
  label.BackgroundTransparency = 0.25
  label.Text = name
  label.TextColor3 = Color3.fromRGB(245,240,224)
  label.TextScaled = true
  label.Font = Enum.Font.GothamMedium
  label.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0,5)
  corner.Parent = label
end

local function createCar(parent: Instance, index: number): Model
  local model = Instance.new("Model")
  model.Name = string.format("Trânsito NPC - Veículo %02d",index)
  model:SetAttribute("IsNPCVehicle",true)
  model:SetAttribute("AIState","Patrulhando vias")
  model.Parent = parent
  local colors = {
    Color3.fromRGB(49,92,125), Color3.fromRGB(153,62,52),
    Color3.fromRGB(105,111,109), Color3.fromRGB(183,153,75),
    Color3.fromRGB(69,105,77), Color3.fromRGB(223,220,207),
  }
  local color = colors[(index-1)%#colors+1]
  local chassis=makePart(model,"Chassi",Vector3.new(6.6,1.0,11.5),Vector3.new(0,1.05,0),Color3.fromRGB(36,40,41),Enum.Material.Metal)
  model.PrimaryPart=chassis
  makePart(model,"Carroceria",Vector3.new(6.2,1.2,8.6),Vector3.new(0,1.85,0),color,Enum.Material.Metal)
  makePart(model,"Capô",Vector3.new(5.9,0.55,2.7),Vector3.new(0,2.5,-3.3),color,Enum.Material.Metal)
  makePart(model,"Porta-malas",Vector3.new(5.9,0.55,2.2),Vector3.new(0,2.5,3.35),color,Enum.Material.Metal)
  makePart(model,"Teto",Vector3.new(5.2,0.55,4.8),Vector3.new(0,3.35,0.25),color,Enum.Material.Metal)
  makePart(model,"Para-brisa",Vector3.new(5.05,1.5,0.16),Vector3.new(0,2.85,-2.2),Color3.fromRGB(100,145,160),Enum.Material.Glass,0.38)
  makePart(model,"Vidro traseiro",Vector3.new(5.0,1.4,0.16),Vector3.new(0,2.85,2.45),Color3.fromRGB(100,145,160),Enum.Material.Glass,0.42)
  for _,side in {-1,1} do
    makePart(model,"Vidro lateral",Vector3.new(0.16,1.25,4.1),Vector3.new(side*2.75,2.85,0.2),Color3.fromRGB(100,145,160),Enum.Material.Glass,0.42)
    for _,z in {-3.7,3.7} do
      local wheel=makePart(model,"Pneu",Vector3.new(1.25,1.35,1.35),Vector3.new(side*3.05,0.8,z),Color3.fromRGB(22,24,25),Enum.Material.Rubber)
      wheel.Shape=Enum.PartType.Cylinder
    end
    makePart(model,"Farol",Vector3.new(1.05,0.45,0.15),Vector3.new(side*2.2,1.95,-5.35),Color3.fromRGB(255,237,181),Enum.Material.Neon)
    makePart(model,"Lanterna",Vector3.new(1.0,0.45,0.15),Vector3.new(side*2.2,1.95,5.35),Color3.fromRGB(190,45,40),Enum.Material.Neon)
    makePart(model,"Retrovisor",Vector3.new(0.5,0.4,0.55),Vector3.new(side*3.2,2.7,-2.05),Color3.fromRGB(35,40,42),Enum.Material.Metal)
  end
  makePart(model,"Para-choque dianteiro",Vector3.new(6.7,0.5,0.5),Vector3.new(0,0.8,-5.65),Color3.fromRGB(40,44,45),Enum.Material.Metal)
  makePart(model,"Para-choque traseiro",Vector3.new(6.7,0.5,0.5),Vector3.new(0,0.8,5.65),Color3.fromRGB(40,44,45),Enum.Material.Metal)
  addDriver(model,color,Color3.fromRGB(195,145,110),({"Eduardo","Paulo","Renata","Bruno","Aline","Marcos"})[(index-1)%6+1])
  return model
end

local function buildPath(route: {Vector3}): ({number},number)
  local cumulative={0}
  local total=0
  for i=1,#route do
    local nextIndex=(i%#route)+1
    total += (route[nextIndex]-route[i]).Magnitude
    table.insert(cumulative,total)
  end
  return cumulative,total
end

local function samplePath(car: TrafficCar): (Vector3,Vector3)
  local distance=car.progress%car.totalLength
  for i=1,#car.route do
    local nextIndex=(i%#car.route)+1
    local startDistance=car.cumulative[i]
    local endDistance=car.cumulative[i+1] or car.totalLength
    if distance <= endDistance then
      local segmentLength=math.max(0.001,endDistance-startDistance)
      local alpha=math.clamp((distance-startDistance)/segmentLength,0,1)
      local a=car.route[i]
      local b=car.route[nextIndex]
      return a:Lerp(b,alpha), (b-a).Unit
    end
  end
  return car.route[1],Vector3.new(1,0,0)
end

function TrafficService.Initialize()
  if started then return end
  started=true
  local world=Workspace:WaitForChild("OUTLAND_World",90)
  if not world then
    warn("[OUTLAND][TRAFFIC][FATAL] Mapa não carregado; trânsito não iniciado.")
    started=false
    return
  end
  local folder=world:FindFirstChild("07 - Trânsito autônomo") or Instance.new("Folder")
  folder.Name="07 - Trânsito autônomo"
  folder.Parent=world
  local routes={ROUTE_NORTH,ROUTE_SOUTH}
  local driverCount=0
  for direction,route in routes do
    local cumulative,total=buildPath(route)
    for i=1,8 do
      local index=(direction-1)*5+i
      local model=createCar(folder,index)
      local speed=16+(i%4)*2
      local progress=((i-1)/8)*total
      if direction==2 then progress=((i-1)/8)*total end
      table.insert(cars,{model=model,route=route,cumulative=cumulative,totalLength=total,progress=progress,speed=speed})
      driverCount+=1
    end
  end
  RunService.Heartbeat:Connect(function(dt)
    for _,car in cars do
      if car.model.Parent then
        car.progress += car.speed*dt
        local position,direction=samplePath(car)
        local target=position+direction*3
        car.model:PivotTo(CFrame.lookAt(position+Vector3.new(0,1.05,0),target+Vector3.new(0,1.05,0)))
      end
    end
  end)
  print(string.format("[OUTLAND][TRAFFIC] %d veículos com motoristas NPC em circulação.",driverCount))
end

return TrafficService
