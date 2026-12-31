# OUTLAND: Beyond Survival

Jogo multiplayer de mundo aberto para Roblox, ambientado na cidade fictícia brasileira de **Nova Esperança**. O universo combina vida urbana e sobrevivência em uma sociedade que continua funcionando durante uma crise.

## Tecnologias

- Roblox Studio e Luau (`--!strict`)
- Rojo 7.8.1 e Rokit
- Git e GitHub

## Estrutura atual

```text
.
├── .github/workflows/rojo-build.yml
├── default.project.json
├── rokit.toml
└── src
    ├── client
    │   ├── Bootstrap.client.lua
    │   └── Controllers
    │       ├── CameraController.lua
    │       ├── CharacterCreationController.lua
    │       ├── EconomyController.lua
    │       ├── MovementController.lua
    │       └── VehicleController.lua
    ├── server
    │   ├── Bootstrap.server.lua
    │   ├── Services
    │   │   ├── CharacterService.lua
    │   │   ├── EconomyService.lua
    │   │   ├── EnvironmentService.lua
    │   │   ├── PlayerDataService.lua
    │   │   ├── SpawnService.lua
    │   │   └── VehicleService.lua
    │   └── World
    │       ├── CityBuilder.lua
    │       └── CityLayout.lua
    └── shared
        ├── Constants.lua
        ├── EconomyCatalog.lua
        ├── OutlandConfig.lua
        ├── Types.lua
        └── VehicleCatalog.lua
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

## Fase 2 — primeira região de Nova Esperança

A primeira região é gerada no servidor a partir de módulos Luau, sem depender de IDs de modelos externos:

- Duas avenidas principais cruzadas, ruas coletoras delimitando quarteirões, marcações viárias, faixas de pedestres, meios-fios e calçadas.
- Oito postes de iluminação pública com luminárias e luzes locais.
- Dez edificações identificadas: mercado, hospital, delegacia, oficina, residencial, restaurante, galpão municipal, posto, prefeitura e terminal.
- Praça da Esperança com caminhos, bancos, totem de identificação e ponto de spawn.
- Um galpão com sinais visuais de deterioração e vegetação invasora.
- Atmosfera, neblina leve, sombras e ciclo gradual de dia/noite.
- Construção agrupada em `Workspace.OUTLAND_World`, com pastas separadas para vias, edifícios e pontos de interesse.
- `Workspace.StreamingEnabled` habilitado no projeto Rojo para preparar o carregamento progressivo do mundo.

Os edifícios atuais são blocos procedurais de prototipagem e estabelecem escala, circulação e localização dos serviços. Não representam ainda modelos arquitetônicos finais, interiores navegáveis, sistemas de atendimento ou estabelecimentos interativos.

## Validação

| Verificação | Estado |
|---|---|
| Arquivos versionados no GitHub | Concluído |
| Módulos de construção da cidade publicados | Concluído |
| Integração do mundo ao bootstrap do servidor | Concluído |
| Workflow automático de build Rojo | Configurado em `.github/workflows/rojo-build.yml`; execução ainda não confirmada |
| `rojo build` | Não executado localmente neste ambiente |
| Execução no Roblox Studio | Pendente |
| Teste multiplayer | Pendente |
| Persistência em ambiente publicado | Pendente |

O acesso a DataStore precisa ser habilitado e validado em uma experiência publicada ou em ambiente de teste devidamente configurado. A implementação atual é uma fundação inicial, não um sistema de persistência pronto para produção: ainda faltam controle de sessão/concorrência, migrações robustas e testes de falha.

## Próximas etapas

1. Validar e corrigir a fundação no Roblox Studio.
2. Construir a primeira região explorável de Nova Esperança em módulos de cenário.
3. Expandir personalização visual com assets de roupas/acessórios e permitir edição segura.
4. Evoluir economia com transferências, uso de itens, estoque por estabelecimento e tarefas profissionais completas.
5. Implementar veículos, propriedades e sistemas institucionais.

## Fase 3 — criação e identidade de personagem

- Tela inicial em português para nome, sobrenome, tom de pele e seleção de um dos três perfis de roupa.
- O servidor valida os campos, aplica limite de frequência e gera um identificador de personagem.
- O jogador só recebe spawn depois da criação e confirmação de salvamento.
- Identidade e opções visuais são armazenadas no perfil DataStore; perfis antigos sem personagem continuam válidos e entram no fluxo de criação.
- O nome do personagem é aplicado ao DisplayName do Humanoid e os tons de pele são aplicados por BodyColors.
- O servidor mantém a autoridade sobre a criação e a persistência.

**Limitações atuais:** os três estilos de roupa são registrados como preferência, mas ainda não aplicam roupas 3D (Shirt/Pants) porque o projeto não possui IDs de assets de vestuário aprovados. Cabelo, rosto, acessórios, edição posterior e múltiplos slots de personagem ainda não estão implementados. O identificador é gerado por GUID no servidor. A interface e o fluxo precisam de teste no Roblox Studio, inclusive com DataStore habilitado.

## Fase 4 — economia, inventário e profissões

- Carteira em espécie e conta bancária persistentes, com depósito e saque.
- Catálogo de suprimentos com preço de compra, preço de venda, categoria, peso e limite de pilha.
- Inventário com capacidade total de 30 kg e validação de quantidade/peso no servidor.
- Loja inicial com água mineral, alimento enlatado, atadura, sucata e kit de ferramentas.
- Registro persistente das últimas 30 movimentações financeiras no perfil.
- Operações confirmadas somente depois de salvar o perfil; em caso de falha de persistência, o estado em memória é revertido.
- Quadro de profissões com opções iniciais: entregador, mecânico, serviços públicos e comerciante.
- Cada profissão possui um ponto físico de atividade na cidade; a recompensa exige interação por ProximityPrompt, vínculo profissional correto e intervalo de espera controlado pelo servidor.
- Recompensas de atividade concedem dinheiro e experiência; o cliente não informa nem escolhe o valor da recompensa.
- Interface acessível pelo botão Economia ou tecla B, com carteira, banco, loja, inventário e profissões.

**Limitações da Fase 4:** o comércio é uma loja central de protótipo, ainda sem balcões/estoque por estabelecimento. Transferências entre jogadores e taxas ainda não foram implementadas; o histórico mostra até 30 registros sem paginação. Armazenamento em depósitos, uso/consumo de itens e progressão de carreira também estão pendentes. Os empregos possuem atividades iniciais baseadas em pontos de interação, não rotas completas de entrega, reparos ou serviços. Os pontos de tarefa e o fluxo de remuneração precisam de testes em servidor multiplayer real.

## Fase 5 — veículos e propriedades (primeira entrega)

- Catálogo expansível com um primeiro modelo de veículo, o Hatchback urbano.
- Compra de veículo com débito em dinheiro e persistência da propriedade no perfil.
- Garagem municipal com ponto de retirada e armazenamento.
- Veículo procedural com chassis, VehicleSeat, rodas e carroceria; controles de aceleração e direção executados por atuadores físicos.
- Consumo de combustível enquanto o veículo está em movimento, abastecimento na garagem e persistência do nível de combustível ao guardar ou sair do jogo.
- Validação no servidor para propriedade, saldo, proximidade da garagem e proximidade do imóvel.
- Catálogo inicial de dois imóveis: Casa Residencial Aurora e Ponto Comercial Mercado, com compra persistente e listagem na interface.
- Interface de garagem e patrimônio acessível pelo botão ou tecla G.

**Limitações da Fase 5:** o veículo inicial é um protótipo físico procedural e ainda precisa de ajuste de dirigibilidade e colisões no Roblox Studio. Não há ainda venda de veículos/imóveis, aluguel, chaves compartilhadas, trancamento, danos, marchas, motocicletas/caminhões, interiores ou armazenamento dentro de propriedades. A compra de imóveis registra a titularidade, mas ainda não concede controle de portas nem instancia interiores privados. O ponto de retirada é uma garagem municipal compartilhada; ainda não há garagens individuais.
