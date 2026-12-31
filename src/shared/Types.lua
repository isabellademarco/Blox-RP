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
}

return {}
