--!strict

export type VehicleDefinition = { name: string, price: number, maxFuel: number, fuelUse: number, maxSpeed: number, acceleration: number }
export type PropertyDefinition = { name: string, kind: string, price: number, position: Vector3, size: Vector3 }

local Catalog = {
  Vehicles = {
    Hatchback = { name = "Hatchback urbano", price = 4200, maxFuel = 100, fuelUse = 0.035, maxSpeed = 72, acceleration = 42 },
  } :: { [string]: VehicleDefinition },
  Properties = {
    HouseAurora = { name = "Casa Residencial Aurora", kind = "Casa", price = 12500, position = Vector3.new(-115, 0, 245), size = Vector3.new(62, 58, 52) },
    ShopMarket = { name = "Ponto Comercial Mercado", kind = "Comercial", price = 18500, position = Vector3.new(-115, 0, -112), size = Vector3.new(68, 34, 54) },
  } :: { [string]: PropertyDefinition },
  GaragePosition = Vector3.new(330, 0, 245),
  VehicleSpawnPosition = Vector3.new(355, -0.5, 245),
  FuelPrice = 4,
  MaxTransaction = 50000,
}
return table.freeze(Catalog)
