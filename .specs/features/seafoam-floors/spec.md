# Seafoam Floors Specification

**Approved**: 2026-11-30 - user: "Pode seguir"; revisada em 2026-11-30 - user: "Aprovo os 3 pontos" (interruptor e portão na B2F, ponte de gelo na B3F, escada do sul da B1F só por água)

**Previews**: `docs/preview/seafoam/` (`overview.png`, `b1f_frozen_lake.png`, `b2f_boulder_hall.png`, `b3f_underground_river.png`, `b4f_articuno_platform.png`)

## Problem Statement

No FireRed, o Articuno fica no fundo do Seafoam Islands: 5 andares (1F, B1F, B2F, B3F, B4F), com uma correnteza forte nos andares de baixo que só some quando se empurram pedras para dentro de buracos com Strength. No Sky Guardians o Seafoam tem só 3 salas (Leste, Lago, Oeste) e o Articuno está no centro do Lago, sem puzzle nem descida. Esta feature leva o Seafoam para 5 andares com puzzles e caminhos próprios do nosso jogo, move o Articuno para uma plataforma grande na B4F e põe o puzzle das pedras e da correnteza no caminho. Pesquisa: [StrategyWiki](https://strategywiki.org/wiki/Pok%C3%A9mon_FireRed_and_LeafGreen/Seafoam_Islands), [Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Seafoam_Islands).

## Goals

- [ ] O Seafoam tem 5 andares ligados por escadas, com as salas atuais aproveitadas.
- [ ] O Articuno fica na B4F, numa plataforma grande, com as mesmas regras de hoje (Nv 65, depois do Silph Co., 2 Dewgong, arena de gelo).
- [ ] Um puzzle na B2F (interruptor, portão, duas pedras e dois buracos) desliga a correnteza da B3F, que bloqueia o rio até a ponte de gelo se formar.
- [ ] Os andares novos têm Pokémon selvagens da tabela do Seafoam, nenhum treinador, e 2 itens.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| Gelo escorregadio e blocos que derretem com golpes | Feature futura, com novas gerações de Pokémon e novos mapas (user: "sera uma feature futura, quando implementarmos novas gerações de pokemons e novos mapas"). |
| Correnteza que empurra o jogador de verdade | A correnteza é uma barreira com água em movimento. |
| Treinadores nos andares | Como no FireRed, só selvagens. |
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
| Correnteza | Barreira com água em movimento; não empurra o jogador | user: "Barreira com flag e água em movimento (Recomendado)" | y |
| Conteúdo | Selvagens da tabela `seafoam.json`, Water Stone na B1F, Ultra Ball escondida na B4F | user: "Pokémon selvagens da tabela do Seafoam e 2 itens (Recomendado)" | y |
| Interruptor e portão na B2F | Parede de gelo com um portão fechado até uma pedra pisar num interruptor; as outras pedras e os buracos ficam do outro lado | user: "Aprovo os 3 pontos" (preview `b2f_boulder_hall.png`) | y |
| Ponte de gelo na B3F | A escada da B4F fica na outra margem de um rio; com as duas flags a água para e uma ponte de gelo liga as margens, sem exigir montaria | user: "Aprovo os 3 pontos" (preview `b3f_underground_river.png`) | y |
| Escada do sul da B1F | Só se chega pela água: uma faixa de água separa as margens do nicho sul, que tem a escada para a B2F; precisa de uma montaria de água (Lapras, Seaking...) | user: "Aprovo os 3 pontos" (preview `b1f_frozen_lake.png`) | y |
| Plataforma do Articuno | Arena de luta de 22 x 20 m (o Zapdos tem 13 x 13) dentro de uma plataforma de 24 x 22 m, numa sala B4F de 38 x 28 m | user: "Faça uma plataforma para o articuno grande..."; os números são meus | n |
| Onde ficam as flags | `sf_current_1` e `sf_current_2`, uma por buraco | Dois buracos mantêm o puzzle curto | n |
| Articuno | Mesmo nó `Static_sf_articuno`, movido para a plataforma da B4F, mesma flag (`silph_finale_won`), mesmo nível e apoio | Só muda o lugar | y |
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
3. The Route 19 and Route 20 doors SHALL still lead to the 1F rooms.
4. The stair down of the B1F SHALL NOT be reachable on foot from the stairs up, and SHALL be reachable through the water.
5. The B2F stair up SHALL be reachable on foot from the B1F landing, and every other stair of the B2F, B3F and B4F SHALL follow the puzzle story (B2F to B3F after the gate, B3F to B4F across the bridge).

**Independent Test**: Descer do 1F até a B2F, pela água no Lago.

---

### P1: Articuno na B4F ⭐ MVP

**User Story**: Como jogador, quero enfrentar o Articuno no fundo do Seafoam, numa plataforma onde ele tem espaço.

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

### P1: Puzzle da B2F e rio da B3F ⭐ MVP

**User Story**: Como jogador, quero resolver o puzzle de pedras da B2F para acalmar a correnteza do rio da B3F e atravessar até a B4F.

**Why P1**: É o desafio do original e o que justifica os andares extras.

**Acceptance Criteria**:

1. The B2F SHALL be split by an ice wall into a west half (stair up, boulder A, the switch) and an east half (boulders B and C, two holes, stair down), with a gate in the wall that is closed at the start.
2. WHEN boulder A is pushed onto the switch, THEN the system SHALL open the gate and the gate SHALL stay open when the game is saved and loaded.
3. WHEN a boulder is pushed into a hole, THEN the system SHALL set the flag of that hole (`sf_current_1` or `sf_current_2`) and the boulder SHALL fall through the hole and stay gone, also after the game is saved and loaded.
4. WHILE the flags `sf_current_1` and `sf_current_2` are not both set, the system SHALL make the B3F river impassable and SHALL show moving water on the B3F river and on the B4F water.
5. WHEN both flags are set, THEN the system SHALL stop the moving water and SHALL form an ice bridge that lets the player cross the B3F river on foot, to the stair down.
6. IF the player tries to cross the B3F river while the current is on, THEN the system SHALL tell the player that the current is too strong.
7. The flags SHALL stay set when the game is saved and loaded.

**Independent Test**: Resolver a B2F, descer pela B3F até a B4F.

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
- IF the player has no water Pokémon, THEN the B1F south stair SHALL stay out of reach and the player SHALL still be able to leave the Seafoam by the 1F doors.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| SEA-01 | P1: Cinco andares ligados | Specify | Pending |
| SEA-02 | P1: Articuno na B4F | Specify | Pending |
| SEA-03 | P1: Puzzle da B2F e rio da B3F | Specify | Pending |
| SEA-04 | P2: Selvagens e itens | Specify | Pending |

**Coverage:** 4 total, 0 mapped to tasks, 4 unmapped

---

## Sources

- [StrategyWiki: Seafoam Islands (FRLG)](https://strategywiki.org/wiki/Pok%C3%A9mon_FireRed_and_LeafGreen/Seafoam_Islands) - 5 andares, pedras nos buracos, correnteza
- [Bulbapedia: Seafoam Islands](https://bulbapedia.bulbagarden.net/wiki/Seafoam_Islands) - Articuno na B4F, Water Stone, Ultra Ball escondida
- `docs/preview/seafoam/` - previews aprovados pelo usuário
- `scripts/world/strength_puzzle.gd` - pedras, interruptores, barreiras, buracos e flags já existentes
- `scenes/interiors/seafoam/`, `data/interiors/seafoam.json` - as 3 salas atuais
- `.specs/features/legendary-birds/` - o encontro do Articuno que muda de sala

---

## Success Criteria

- [ ] Dá para ir do 1F à B4F e chegar ao Articuno só depois de resolver o puzzle.
- [ ] Nenhum save existente quebra e o Articuno já derrotado continua fora.
- [ ] Os checks do projeto continuam passando.
