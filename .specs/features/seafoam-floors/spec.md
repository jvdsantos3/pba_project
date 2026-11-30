# Seafoam Floors Specification

**Approved**: 2026-11-30 - user: "Pode seguir"

## Problem Statement

No FireRed, o Articuno fica no fundo do Seafoam Islands: 5 andares (1F, B1F, B2F, B3F, B4F), com uma correnteza forte nos andares de baixo que só some quando se empurram pedras para dentro de buracos com Strength. No Sky Guardians o Seafoam tem só 3 salas (Leste, Lago, Oeste) e o Articuno está no centro do Lago, sem puzzle nem descida. Esta feature leva o Seafoam para 5 andares, move o Articuno para a B4F e põe o puzzle das pedras e da correnteza no caminho. Pesquisa: [StrategyWiki](https://strategywiki.org/wiki/Pok%C3%A9mon_FireRed_and_LeafGreen/Seafoam_Islands), [Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Seafoam_Islands).

## Goals

- [ ] O Seafoam tem 5 andares ligados por escadas, com as salas atuais aproveitadas.
- [ ] O Articuno fica na B4F, com as mesmas regras de hoje (Nv 65, depois do Silph Co., 2 Dewgong, arena de gelo).
- [ ] Um puzzle de pedras e buracos na B2F desliga a correnteza da B3F, que bloqueia o caminho até a B4F.
- [ ] Os andares novos têm Pokémon selvagens da tabela do Seafoam, nenhum treinador, e 2 itens.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| Correnteza que empurra o jogador de verdade | Escolha do usuário: só barreira com flag e água em movimento. |
| Treinadores nos andares | Escolha do usuário: como no FireRed, só selvagens. |
| Mudar as portas da Route 19 e da Route 20 | Continuam levando ao 1F. |
| Música nova e visual de cada rocha | Os andares novos usam o visual e a música do Seafoam atual. |
| Mudar o Zapdos, o Moltres, o Mewtwo ou o Mew | Já funcionam. |
| Tradução PT-BR dos textos novos | Os textos entram em inglês; a tradução do jogo todo é uma feature futura. |

---

## Assumptions & Open Questions

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --------------------- | -------------- | --------- | ---------- |
| Andares | 5: 1F = salas Leste e Oeste atuais; B1F = o Lago atual (sem o Articuno); B2F, B3F e B4F novos | user: "5 andares como o FireRed (Recomendado)" | y |
| Puzzle | Pedras empurradas para buracos com Strength, reaproveitando `strength_puzzle.gd` | user: "Sim, pedras nos buracos bloqueiam a correnteza (Recomendado)" | y |
| Correnteza | Barreira com flag e água em movimento; não empurra o jogador | user: "Barreira com flag e água em movimento (Recomendado)" | y |
| Conteúdo | Selvagens da tabela `seafoam.json`, Water Stone na B1F, Ultra Ball escondida na B4F | user: "Pokémon selvagens da tabela do Seafoam e 2 itens (Recomendado)" | y |
| Onde fica o puzzle | Na B2F: duas pedras e dois buracos (dois nós `strength_puzzle`), flags `sf_current_1` e `sf_current_2` | O FireRed tem pedras e buracos em andares acima da correnteza; dois buracos mantêm o puzzle curto | n |
| Onde fica a correnteza | Na B3F: uma barreira entre a escada que chega da B2F e a escada que desce para a B4F, aberta quando as duas flags estão ligadas | Segue o FireRed (a correnteza bloqueia a descida) | n |
| Articuno | Mesmo nó `Static_sf_articuno`, movido para uma plataforma na B4F, mesma flag (`silph_finale_won`), mesmo nível e apoio | Só muda o lugar | y |
| Tamanho da plataforma | Arena de luta de 22 x 20 m (o Zapdos tem 13 x 13) dentro de uma plataforma de 24 x 22 m, numa sala B4F de 38 x 28 m | user: "Faça uma plataforma para o articuno grande, como é um pokemon grande, se a plataforma de batalha dele for pequena vai ser difícil"; os números são meus | n |
| Quem já derrotou o Articuno | A flag `static_sf_articuno` continua valendo: ele não volta | Saves existentes não mudam | y |
| Quem salvou dentro do Lago | A sala do Lago vira a B1F e o save continua válido | O nome do nó `SeafoamLake` e os spawns do Lago não mudam | n |
| Estrelinha da Ultra Ball | O item escondido usa a estrelinha dos itens escondidos já existente | Feature anterior do jogo | y |
| Textos novos | Em inglês, no estilo dos textos atuais | A tradução do jogo todo é outra feature | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Cinco andares ligados ⭐ MVP

**User Story**: Como jogador, quero descer do 1F até a B4F do Seafoam por escadas, como no FireRed.

**Why P1**: Sem os andares não há onde pôr o puzzle nem o Articuno no fundo.

**Acceptance Criteria**:

1. The Seafoam Islands SHALL have five floors: 1F (the East and West rooms), B1F (the Lake room), B2F, B3F and B4F.
2. WHEN the player takes a stair down from a floor, THEN the system SHALL place the player next to the matching stair up on the floor below, and the stair up SHALL bring the player back to the same place.
3. The B1F, B2F, B3F and B4F rooms SHALL each be reachable on foot from the floor above (except the B4F, which also needs the current to be off, see the puzzle story).
4. The Route 19 and Route 20 doors SHALL still lead to the 1F rooms.

**Independent Test**: Descer do 1F até a B3F por escadas e subir de volta.

---

### P1: Articuno na B4F ⭐ MVP

**User Story**: Como jogador, quero enfrentar o Articuno no fundo do Seafoam.

**Why P1**: É o motivo da feature.

**Acceptance Criteria**:

1. WHILE `silph_finale_won` is not set, the system SHALL NOT place Articuno in the Seafoam Islands.
2. WHEN `silph_finale_won` is set and the player is on the B4F, THEN the system SHALL place Articuno (Lv 65) on a platform in an ice arena of at least 22 x 20 m with 2 Dewgong as support.
3. The B1F Lake room SHALL NOT contain Articuno.
4. WHEN the player defeats or captures Articuno, THEN the system SHALL set `static_sf_articuno` and SHALL NOT place it again.
5. IF the player flees from or loses to Articuno, THEN the system SHALL keep it in place at full HP for another try.
6. The Articuno arena SHALL lie entirely on the platform floor, the platform SHALL lie inside the B4F walls, and the stair up, the hidden Ultra Ball and the wild zone SHALL be outside the arena.

**Independent Test**: Com a flag, chegar à B4F e lutar com o Articuno.

---

### P1: Pedras, buracos e correnteza ⭐ MVP

**User Story**: Como jogador, quero empurrar pedras para buracos para calar a correnteza que bloqueia o caminho do Articuno.

**Why P1**: É o desafio do original e o que justifica os andares extras.

**Acceptance Criteria**:

1. The B2F SHALL have two boulders and two holes, each pair in its own Strength puzzle.
2. WHEN a boulder is pushed into a hole, THEN the system SHALL set the flag of that hole (`sf_current_1` or `sf_current_2`) and the boulder SHALL fill the hole.
3. WHILE the flags `sf_current_1` and `sf_current_2` are not both set, the system SHALL block the path on the B3F between the stair from the B2F and the stair to the B4F, and SHALL show moving water on the B3F and B4F.
4. WHEN both flags are set, THEN the system SHALL open that path and the moving water SHALL stop.
5. IF the player tries to cross the blocked path, THEN the system SHALL tell the player that the current is too strong.
6. The flags SHALL stay set when the game is saved and loaded.

**Independent Test**: Empurrar as duas pedras na B2F e descer pela B3F até a B4F.

---

### P2: Selvagens e itens nos andares novos

**User Story**: Como jogador, quero encontrar Pokémon e itens ao explorar os andares.

**Why P2**: Dá motivo para explorar, mas o jogo funciona sem isso.

**Acceptance Criteria**:

1. Each of the B1F, B2F, B3F and B4F rooms SHALL have wild Pokémon from the Seafoam encounter table and no trainers.
2. The B1F SHALL have a Water Stone in a dead end that the player can pick up once.
3. The B4F SHALL have a hidden Ultra Ball that the player can pick up once.

**Independent Test**: Andar pela B1F e pela B4F e pegar os dois itens.

---

## Edge Cases

- IF the player had saved inside the old Lake room, THEN the save SHALL load into the B1F Lake room at the same spawn.
- IF the player already defeated Articuno before this feature, THEN `static_sf_articuno` SHALL keep it gone.
- WHEN the player leaves the B4F by the stair up while the current is on, THEN the system SHALL NOT change any puzzle flag.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| SEA-01 | P1: Cinco andares ligados | Specify | Pending |
| SEA-02 | P1: Articuno na B4F | Specify | Pending |
| SEA-03 | P1: Pedras, buracos e correnteza | Specify | Pending |
| SEA-04 | P2: Selvagens e itens | Specify | Pending |

**Coverage:** 4 total, 0 mapped to tasks, 4 unmapped

---

## Sources

- [StrategyWiki: Seafoam Islands (FRLG)](https://strategywiki.org/wiki/Pok%C3%A9mon_FireRed_and_LeafGreen/Seafoam_Islands) - 5 andares, pedras nos buracos, correnteza
- [Bulbapedia: Seafoam Islands](https://bulbapedia.bulbagarden.net/wiki/Seafoam_Islands) - Articuno na B4F, Water Stone, Ultra Ball escondida
- `scripts/world/strength_puzzle.gd` - pedras, buracos e flags já existentes
- `scenes/interiors/seafoam/`, `data/interiors/seafoam.json` - as 3 salas atuais
- `.specs/features/legendary-birds/` - o encontro do Articuno que muda de sala

---

## Success Criteria

- [ ] Dá para ir do 1F à B4F e chegar ao Articuno só depois de resolver o puzzle.
- [ ] Nenhum save existente quebra e o Articuno já derrotado continua fora.
- [ ] Os checks do projeto continuam passando.
