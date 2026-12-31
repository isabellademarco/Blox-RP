--!strict

export type PlayerProfile = {
  version: number,
  cash: number,
  bank: number,
  experience: number,
  reputation: number,
  job: string,
  inventory: { [string]: number },
  ownedVehicles: { string },
  ownedProperties: { string },
  createdAt: number,
  lastSeen: number,
  character: { id: string, firstName: string, lastName: string, skinTone: number, outfit: number, createdAt: number }?,
}

return {}
