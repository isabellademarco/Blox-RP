--!strict

local Constants = {
  Attributes = {
    ProfileLoaded = "OutlandProfileLoaded",
    Cash = "OutlandCash",
    Bank = "OutlandBank",
    Job = "OutlandJob",
    CharacterReady = "OutlandCharacterReady",
  },
  DefaultJob = "Desempregado",
}

return table.freeze(Constants)
