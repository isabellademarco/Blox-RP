--!strict

local Config = {
  GameName = "OUTLAND: Beyond Survival",
  CityName = "Nova Esperança",
  DataStoreName = "Outland_PlayerData_v1",
  DataVersion = 1,
  Movement = { WalkSpeed = 16, SprintSpeed = 24, CrouchSpeed = 8, JumpPower = 50, CameraMinZoom = 5, CameraMaxZoom = 18 },
  Camera = { ToggleKey = Enum.KeyCode.V, ThirdPersonZoom = 10 },
  Persistence = { SaveIntervalSeconds = 120, MaxRetries = 3, RetryDelaySeconds = 2 },
  -- Preencha com UserIds confiáveis antes de habilitar nomeações institucionais.
  InstitutionAdminUserIds = {} :: { number },
}

return table.freeze(Config)
