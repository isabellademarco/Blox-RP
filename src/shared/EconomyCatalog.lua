--!strict

export type ItemDefinition = { name: string, category: string, weight: number, buyPrice: number, sellPrice: number, maxStack: number }
export type JobDefinition = { name: string, description: string, level: number, taskName: string, reward: number, cooldown: number, position: Vector3 }

local Catalog = {
  Items = {
    Water = { name = "Água mineral", category = "Consumo", weight = 0.5, buyPrice = 18, sellPrice = 8, maxStack = 20 },
    CannedFood = { name = "Alimento enlatado", category = "Consumo", weight = 0.8, buyPrice = 32, sellPrice = 14, maxStack = 20 },
    Bandage = { name = "Atadura", category = "Saúde", weight = 0.2, buyPrice = 45, sellPrice = 18, maxStack = 10 },
    Scrap = { name = "Sucata", category = "Material", weight = 1.5, buyPrice = 12, sellPrice = 5, maxStack = 50 },
    ToolKit = { name = "Kit de ferramentas", category = "Ferramenta", weight = 3, buyPrice = 180, sellPrice = 90, maxStack = 3 },
  } :: { [string]: ItemDefinition },
  Jobs = {
    Desempregado = { name = "Desempregado", description = "Sem vínculo profissional.", level = 0, taskName = "", reward = 0, cooldown = 0, position = Vector3.zero },
    Entregador = { name = "Entregador", description = "Organize e conclua entregas no terminal urbano.", level = 0, taskName = "Registrar entrega", reward = 65, cooldown = 90, position = Vector3.new(112, 3, -242) },
    Mecanico = { name = "Mecânico", description = "Separe materiais e ferramentas na oficina.", level = 0, taskName = "Separar peças", reward = 75, cooldown = 100, position = Vector3.new(275, 3, -140) },
    ServicosPublicos = { name = "Serviços públicos", description = "Realize uma vistoria no galpão municipal.", level = 0, taskName = "Vistoriar setor", reward = 70, cooldown = 100, position = Vector3.new(-275, 3, 214) },
    Comerciante = { name = "Comerciante", description = "Faça a reposição de mercadorias no mercado.", level = 0, taskName = "Repor prateleira", reward = 55, cooldown = 90, position = Vector3.new(-115, 3, -139) },
  } :: { [string]: JobDefinition },
  StartingCash = 500,
  InventoryCapacity = 30,
  MaxTransaction = 10000,
}

return table.freeze(Catalog)
