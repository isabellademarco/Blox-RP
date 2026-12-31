# OUTLAND: Beyond Survival

Jogo multiplayer de mundo aberto para Roblox, ambientado na cidade fictícia brasileira de **Nova Esperança**. O universo combina vida urbana e sobrevivência em uma sociedade que continua funcionando durante uma crise.

## Tecnologias

- Roblox Studio e Luau (`--!strict`)
- Rojo 7.8.1 e Rokit
- Git e GitHub

## Estrutura atual

```text
.
├── default.project.json
├── rokit.toml
└── src
    ├── client
    │   ├── Bootstrap.client.lua
    │   └── Controllers
    │       ├── CameraController.lua
    │       └── MovementController.lua
    ├── server
    │   ├── Bootstrap.server.lua
    │   └── Services
    │       ├── PlayerDataService.lua
    │       └── SpawnService.lua
    └── shared
        ├── Constants.lua
        ├── OutlandConfig.lua
        └── Types.lua
```

## Instalação e execução

1. Instale Rokit.
2. Na raiz, execute `rokit install`.
3. Execute `rojo serve` e conecte o plugin Rojo no Roblox Studio.
4. Para gerar o modelo: `rojo build -o OUTLAND-Test.rbxlx`.

## Fundação implementada

- Mapeamento Rojo para `ReplicatedStorage.Shared`, `ServerScriptService.Server` e `StarterPlayerScripts.Client`.
- Inicialização separada de servidor e cliente.
- Alternância de câmera pela tecla V.
- Corrida com Shift e alternância de agachamento com C.
- Configurações centralizadas de movimento e câmera.
- Spawn após carregar o perfil.
- Perfil inicial com dinheiro, banco, experiência, reputação, profissão, inventário, veículos e propriedades.
- Carregamento e salvamento DataStore com `pcall`, tentativas limitadas e validação estrutural básica.

## Validação

| Verificação | Estado |
|---|---|
| Arquivos versionados no GitHub | Concluído |
| `rojo build` | Não executado neste ambiente |
| Execução no Roblox Studio | Pendente |
| Teste multiplayer | Pendente |
| Persistência em ambiente publicado | Pendente |

O acesso a DataStore precisa ser habilitado e validado em uma experiência publicada ou em ambiente de teste devidamente configurado. A implementação atual é uma fundação inicial, não um sistema de persistência pronto para produção: ainda faltam controle de sessão/concorrência, migrações robustas e testes de falha.

## Próximas etapas

1. Validar e corrigir a fundação no Roblox Studio.
2. Construir a primeira região explorável de Nova Esperança em módulos de cenário.
3. Implementar criação de personagem e interface.
4. Adicionar economia transacional, empregos, veículos, propriedades e instituições com autoridade no servidor.
