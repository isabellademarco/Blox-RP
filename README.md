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
    │       ├── InstitutionController.lua
    │       ├── MovementController.lua
    │       └── VehicleController.lua
    ├── server
    │   ├── Bootstrap.server.lua
    │   ├── Services
    │   │   ├── CharacterService.lua
    │   │   ├── EconomyService.lua
    │   │   ├── EnvironmentService.lua
    │   │   ├── FireRescueService.lua
    │   │   ├── MedicalService.lua
    │   │   ├── NPCService.lua
    │   │   ├── PlayerDataService.lua
    │   │   ├── PoliceJusticeService.lua
    │   │   ├── SpawnService.lua
    │   │   ├── TrafficService.lua
    │   │   └── VehicleService.lua
    │   └── World
    │       ├── CityBuilder.lua
    │       ├── CityLayout.lua
    │       └── WorldBootstrap.server.lua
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

As edificações passaram a usar fachadas segmentadas com abertura de entrada, portas acionadas por ProximityPrompt e interiores navegáveis com mobiliário temático por tipo de estabelecimento. A cidade também recebe vegetação, lixeiras, abrigo de ônibus, veículos estacionados e iluminação de ambiente. Esses modelos são procedurais e ainda podem receber assets artísticos finais.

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
5. Expandir os sistemas institucionais, multiplayer e atividades de emergência.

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

**Limitações da Fase 5:** o veículo inicial é um protótipo físico procedural e ainda precisa de ajuste de dirigibilidade e colisões no Roblox Studio. Ainda não há venda de veículos/imóveis, chaves compartilhadas, trancamento, danos, marchas, motocicletas/caminhões ou interiores privados vinculados à propriedade. A compra de imóveis registra a titularidade, mas ainda não concede controle de portas nem instancia interiores privados. O ponto de retirada é uma garagem municipal compartilhada; ainda não há garagens individuais.

## Fase 6 — instituições (primeira entrega)

### Polícia e justiça

- Carreiras institucionais protegidas contra autoatribuição pelo quadro civil de profissões.
- Nomeação institucional executada no servidor, com lista explícita de UserIds autorizados em `OutlandConfig.InstitutionAdminUserIds`. O perfil também precisa da marca persistente `institutionApproved`; um antigo vínculo civil com Serviços Públicos, por si só, não concede poderes administrativos.
- Patentes policiais iniciais: Soldado, Cabo, Sargento, Tenente, Capitao e Comandante. A patente fica registrada, mas ainda não altera permissões hierárquicas.
- Identificação funcional gerada no servidor no formato `NE-<UserId>`.
- Consulta de jogadores próximos e dados de atuação restrita às funções institucionais autorizadas.
- Aplicação de multas de R$ 10 a R$ 1.500, com débito em dinheiro/conta, motivo obrigatório, validação de proximidade e persistência.
- Prisões com duração de 30 a 300 segundos, registro no histórico, área de custódia e restrição de saída controlada pelo servidor.
- Fiança de R$ 350, paga na unidade de custódia, com liberação após salvamento.
- Histórico jurídico individual limitado aos 30 registros mais recentes.
- Comunicados institucionais enviados pelo servidor aos clientes conectados.

### Hospital e atendimento médico

- Monitoramento server-side da vida do Humanoid.
- Estado de desmaio quando a vida chega ao limite configurado, com restrição de movimento.
- Atendimento e reanimação por profissionais nomeados como Médico ou Bombeiro, com validação de distância.
- Recuperação hospitalar na recepção do Hospital Municipal.
- Estado de ferimento e histórico médico persistidos no perfil, limitados aos 30 registros mais recentes.
- Jogadores que reconectam em estado de desmaio são encaminhados ao hospital para recuperação.

### Bombeiros e serviços públicos

- Carreira de Bombeiro com permissão institucional para atendimento e reanimação.
- Canal de solicitação municipal aberto aos cidadãos.
- Equipe de Serviços Públicos e Administração Pública pode consultar e resolver solicitações dentro do alcance do local registrado.

**Configuração obrigatória antes de usar cargos institucionais:** a lista `InstitutionAdminUserIds` em `src/shared/OutlandConfig.lua` começa vazia por segurança. Um administrador precisa inserir manualmente UserIds confiáveis para habilitar nomeações. Não há administrador padrão nem promoção automática.

**Limitações da Fase 6:** o sistema jurídico é uma primeira camada RP, sem tribunal, promotores, advogados, processos completos ou revisão judicial. Os registros de solicitações municipais são mantidos apenas na memória do servidor e desaparecem quando a instância fecha. Ainda não existem transporte de pacientes, ambulâncias, combate a incêndios, equipamentos de bombeiro, viaturas policiais, segurança privada, escala/turnos ou progressão automática de patentes. A detenção é temporizada e aplicada pelo servidor, mas a cela ainda é uma área simples do mapa. O atendimento hospitalar não cobra taxas. A vida e o desmaio precisam de testes reais com diferentes armas/fontes de dano e respawn.

## Estado de validação da Fase 6

| Verificação | Estado |
|---|---|
| Módulos institucionais criados e publicados | Implementado |
| Integração dos serviços no bootstrap | Implementado |
| Interface institucional | Implementado |
| Validação de permissões no servidor | Implementado no código; requer teste |
| Persistência de registros legais e médicos | Implementado no código; requer teste DataStore |
| Build Rojo | Não confirmado |
| Execução no Roblox Studio | Pendente |
| Teste multiplayer | Pendente |


## Fase 6 — resposta a incêndios (incremento)

- Central de emergência acessível pela interface, com acionamento de bombeiros.
- Incidentes de incêndio gerados no servidor na posição do solicitante, com efeitos visuais de fogo, fumaça e luz.
- Painel de ocorrências para bombeiros com vínculo institucional aprovado.
- Extinção validada pelo servidor, com verificação de cargo, distância e limite de frequência.
- Limite de ocorrências simultâneas, intervalo entre chamados e expiração automática de incidentes.
- Integração do serviço e controlador no bootstrap existente.

**Limitações:** o combate é uma interação de extinção por aproximação; ainda não há ferramenta de mangueira, caminhão-tanque, propagação de fogo, dano estrutural, resgate em altura ou incêndios ambientais. As ocorrências são mantidas em memória e não persistem após encerramento do servidor. A validação no Roblox Studio e em multiplayer permanece pendente.


## Fase 7 — cidade viva, interiores e mobilidade (incremento)

- Reestruturação das dez edificações: paredes independentes, fachadas com vão de entrada, pisos internos, cobertura e vitrines.
- Portas funcionais em cada estabelecimento: o jogador usa o prompt **Abrir/Fechar** para entrar; a folha da porta anima e libera a colisão enquanto aberta.
- Interiores mobiliados conforme a função: leitos e recepção no hospital, gôndolas e caixa no mercado, mesas no restaurante, bancada na oficina, mobiliário residencial e balcões institucionais.
- Iluminação interna para leitura dos ambientes.
- A versão anterior introduziu oito NPCs cidadãos com nomes, funções e conversa por ProximityPrompt.
- Elementos urbanos adicionais: árvores, lixeiras, abrigo e painel de horários do terminal.
- Quatro veículos estacionados como ambientação urbana.
- A versão anterior introduziu um Hatchback dirigível e garagem municipal.
- Garagem municipal deslocada para um lote aberto, com cobertura, pilares, sinalização e plataforma de retirada.
- Aluguel de veículo municipal por R$ 150, além da compra permanente, para permitir testar a condução sem exigir saldo inicial elevado.

**Validação pendente:** o workflow de build Rojo é acionado automaticamente após cada commit. Ainda é necessário confirmar a conclusão do build e testar no Roblox Studio: colisão/abertura de portas, navegação dos NPCs, entrada/saída do veículo, dirigibilidade e posicionamento da garagem. O comportamento visual de NPCs usa animações padrão do Roblox; disponibilidade dessas animações e aparência final devem ser conferidas na experiência.


## Fase 8 — população ativa e trânsito autônomo

- População ampliada para 14 cidadãos com nomes, profissões, aparência individual, identificação e conversa contextual.
- Criação de personagem com fallback R6 local: se a API de avatares não responder, os NPCs ainda são montados no servidor.
- Rotina diária por horário: deslocamento entre casa, trabalho e lazer; pausas durante expediente e retorno para casa à noite.
- Navegação por PathfindingService, animações de caminhada e idle, e estado de rotina registrado como atributo do NPC.
- Novo serviço de trânsito com 16 carros autônomos em dois circuitos viários, com motoristas NPC visíveis, carrocerias, vidros, faróis e rodas.
- Veículos de jogador agora usam força física para acelerar, desacelerar e esterçar, sem travar a velocidade vertical do chassi.
- Catálogo do jogador ampliado: hatchback, sedan, picape e van; a garagem permite retirar cada veículo que o jogador possui.
- HUD de direção informa aceleração, ré, esterçamento e freio quando o jogador ocupa o banco do motorista.
- Fachadas ampliadas com frisos, cornijas, pilastras, janelas laterais e superiores, equipamentos de cobertura e marquises comerciais.

**Validação ainda necessária no Roblox Studio:** a geração procedural e a lógica estão publicadas, mas a dirigibilidade, as colisões, a navegação real dos pedestres e a fluidez do trânsito precisam ser verificadas em execução. O trânsito autônomo segue circuitos de waypoints sobre as avenidas; não representa ainda um simulador completo de regras de trânsito, semáforos e ultrapassagens.
