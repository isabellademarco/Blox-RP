--!strict

export type BuildingDefinition = {
  name: string,
  kind: string,
  position: Vector3,
  size: Vector3,
  color: Color3,
  floors: number,
  damaged: boolean?,
}

local Layout: { BuildingDefinition } = {
  { name = "Residencial Vila Norte", kind = "MORADIA", position = Vector3.new(-275, 0, -275), size = Vector3.new(54, 38, 48), color = Color3.fromRGB(174, 158, 139), floors = 2 },
  { name = "Residencial Jardim Norte", kind = "MORADIA", position = Vector3.new(275, 0, -275), size = Vector3.new(58, 42, 50), color = Color3.fromRGB(185, 171, 151), floors = 2 },
  { name = "Residencial Vila Central", kind = "MORADIA", position = Vector3.new(-275, 0, 65), size = Vector3.new(52, 36, 46), color = Color3.fromRGB(168, 151, 132), floors = 2 },
  { name = "Residencial Jardim Central", kind = "MORADIA", position = Vector3.new(275, 0, 65), size = Vector3.new(56, 40, 48), color = Color3.fromRGB(190, 175, 153), floors = 2 },
  { name = "Mercado Esperança", kind = "SUPERMERCADO", position = Vector3.new(-115, 0, -112), size = Vector3.new(68, 34, 54), color = Color3.fromRGB(174, 157, 126), floors = 1 },
  { name = "Hospital Municipal", kind = "HOSPITAL", position = Vector3.new(112, 0, -112), size = Vector3.new(76, 48, 58), color = Color3.fromRGB(190, 194, 187), floors = 2 },
  { name = "Delegacia Central", kind = "POLÍCIA", position = Vector3.new(-275, 0, -112), size = Vector3.new(66, 38, 54), color = Color3.fromRGB(117, 135, 145), floors = 2 },
  { name = "Oficina do Zeca", kind = "OFICINA", position = Vector3.new(275, 0, -112), size = Vector3.new(72, 30, 58), color = Color3.fromRGB(146, 111, 78), floors = 1 },
  { name = "Residencial Aurora", kind = "MORADIA", position = Vector3.new(-115, 0, 245), size = Vector3.new(62, 58, 52), color = Color3.fromRGB(183, 166, 145), floors = 3 },
  { name = "Restaurante Central", kind = "RESTAURANTE", position = Vector3.new(112, 0, 245), size = Vector3.new(66, 32, 52), color = Color3.fromRGB(154, 112, 88), floors = 1 },
  { name = "Galpão Municipal", kind = "SERVIÇOS", position = Vector3.new(-275, 0, 245), size = Vector3.new(78, 34, 62), color = Color3.fromRGB(127, 132, 126), floors = 1, damaged = true },
  { name = "Posto Horizonte", kind = "COMBUSTÍVEL", position = Vector3.new(275, 0, 245), size = Vector3.new(72, 28, 54), color = Color3.fromRGB(170, 160, 133), floors = 1 },
  { name = "Prefeitura de Nova Esperança", kind = "PREFEITURA", position = Vector3.new(-115, 0, -275), size = Vector3.new(74, 52, 58), color = Color3.fromRGB(171, 174, 166), floors = 2 },
  { name = "Terminal Urbano", kind = "TRANSPORTE", position = Vector3.new(112, 0, -275), size = Vector3.new(82, 30, 62), color = Color3.fromRGB(143, 151, 151), floors = 1 },
}

return table.freeze(Layout)
