# Legendary Events Specification

**Approved**: 2026-11-30 - user: "Aprovo"

## Problem Statement

Dos 5 lendários de Kanto, só o Zapdos pode ser capturado no Sky Guardians (chefe na Power Plant). Articuno e Moltres só aparecem na batalha final do Silph Co., com a captura bloqueada. Mewtwo aparece só na cena de fuga da S.S. Anne, e o Mew só na abertura "Mew night". No FireRed, Articuno, Moltres e Mewtwo são encontros fixos e capturáveis, em Seafoam, Mt. Ember e Cerulean Cave. Esta feature entrega esses quatro encontros, adaptados ao mundo do Sky Guardians, com um mapeamento do que mais falta do FireRed (`docs/mapeamento_firered.md`).

## Goals

- [ ] Articuno, Moltres, Mewtwo e Mew viram encontros fixos capturáveis, cada um com local, gatilho e história próprios.
- [ ] Cada encontro segue o molde do Zapdos (`r10_zapdos`): arena temática, apoio, golpes do Pokémon, nível acima do FireRed, derrota sem captura = não volta, fuga/derrota = pode tentar de novo.
- [ ] Uma Cerulean Cave nova, de 3 andares, abre depois da Liga e guarda o Mewtwo.
- [ ] O mapeamento do FireRed x Sky Guardians fica em `docs/mapeamento_firered.md`.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| Sevii Islands, Rede de Celio, Pokédex Nacional | Não existem no jogo; o acesso à Cerulean Cave usa só a Liga. |
| Refazer o Zapdos | Já existe e é capturável. |
| Jigglypuff, Wigglytuff, Grimer, Muk, Hitmonlee, Hitmonchan | Outra feature: não são lendários. |
| Pokémon Mansion, Trainer Tower | Outra feature. |
| Mudar a batalha final do Silph Co. ou a fuga do Mewtwo na S.S. Anne | Esses eventos já funcionam; os novos só conversam com as flags deles. |
| Tradução PT-BR dos textos novos | Os textos entram em inglês; a tradução do jogo todo é uma feature futura. |

---

## Assumptions & Open Questions

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --------------------- | -------------- | --------- | ---------- |
| Locais | Articuno no Seafoam, Moltres no Vulcão de Cinnabar, Mewtwo numa Cerulean Cave nova | user: "Seafoam, Vulcão e Cerulean Cave nova (Recomendado)" | y |
| Gatilhos | Articuno e Moltres após `silph_finale_won`; Mewtwo após `league_champion` | user: "Pássaros após o Silph Co.; Mewtwo após a Liga (Recomendado)" | y |
| Mew | Missão pós-Liga com 3 pistas e encontro na Pallet Woods | user: "3 pistas e encontro na Pallet Woods (Recomendado)" | y |
| Formato | Chefes temáticos no molde do Zapdos | user: "Chefes com tema, no molde do Zapdos (Recomendado)" | y |
| Cerulean Cave | Liga vencida abre o guarda em Cerulean City; 3 andares (1F, 2F, B1F) | user: "Liga vencida, 3 andares, guarda em Cerulean (Recomendado)" | y |
| Níveis | Articuno 65 e Moltres 65 (igual ao Zapdos); Mewtwo 80; Mew 30 | FireRed usa 50/50/50/70; o jogo sobe o nível dos chefes. Mew é Nv 30 por ser o Pokémon "pequeno" da abertura, mas continua difícil de capturar (catch rate 45). | n |
| Derrota sem captura | O Pokémon não volta (flag `static_<uid>`); fugir ou perder deixa tentar de novo | Mesmo comportamento do Zapdos; no FireRed Mewtwo também não volta | y (comportamento do jogo) |
| Apoio dos chefes | Articuno com 2 Dewgong, Moltres com 2 Magmar, Mewtwo sem apoio, Mew sem apoio | Mesmo molde do Zapdos (2 Magneton); Mewtwo e Mew lutam sozinhos para não virar luta de 3 | n |
| Mew fugindo | O Mew foge uma vez antes da luta capturável | Lembra a abertura e dá o clima de "esquivo" | n |
| Pistas do Mew | 3 NPCs em locais já existentes, cada um com uma fala; o jogador as encontra em qualquer ordem | Mantém o escopo pequeno: sem item novo nem minijogo | n |
| Onde o Prof. Carvalho conta do Mew | No laboratório de Pallet, depois da Liga | O laboratório já existe | n |
| Textos novos | Em inglês, no estilo dos textos atuais | A tradução do jogo todo é outra feature | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Articuno no Seafoam ⭐ MVP

**User Story**: Como jogador, quero encontrar e capturar o Articuno no Seafoam Islands depois do Silph Co., para ter o pássaro de gelo como no FireRed.

**Why P1**: É o encontro mais simples (interior e arena de gelo já existem) e valida o molde dos outros.

**Acceptance Criteria**:

1. WHILE the flag `silph_finale_won` is not set, the system SHALL NOT spawn Articuno in Seafoam Islands.
2. WHEN `silph_finale_won` is set and the player enters the Seafoam lake room, THEN the system SHALL place Articuno (Lv 65) in an ice arena with 2 Dewgong as support.
3. WHEN the player defeats Articuno without capturing it, THEN the system SHALL set the flag `static_sf_articuno` and SHALL NOT spawn it again.
4. WHEN the player captures Articuno, THEN the system SHALL add it to the party or PC and mark it caught in the Pokédex.
5. IF the player flees from or loses to Articuno, THEN the system SHALL keep it in place at full HP for another attempt.

**Independent Test**: Setar `silph_finale_won`, entrar na sala do lago do Seafoam e lutar com o Articuno.

---

### P1: Moltres no Vulcão de Cinnabar ⭐ MVP

**User Story**: Como jogador, quero encontrar e capturar o Moltres no vulcão de Cinnabar, que faz o papel do Mt. Ember.

**Why P1**: Fecha os três pássaros.

**Acceptance Criteria**:

1. WHILE `silph_finale_won` is not set, the system SHALL NOT spawn Moltres in the Cinnabar volcano.
2. WHEN `silph_finale_won` is set and the player enters the volcano lava room, THEN the system SHALL place Moltres (Lv 65) in a fire arena with 2 Magmar as support.
3. WHEN the player defeats Moltres without capturing it, THEN the system SHALL set `static_vc_moltres` and SHALL NOT spawn it again.
4. WHEN the player captures Moltres, THEN the system SHALL add it to the party or PC and mark it caught.
5. IF the player flees from or loses to Moltres, THEN the system SHALL keep it in place at full HP.

**Independent Test**: Idem ao Articuno, na sala da lava.

---

### P1: Cerulean Cave e Mewtwo ⭐ MVP

**User Story**: Como campeão da Liga, quero entrar na Cerulean Cave e capturar o Mewtwo.

**Why P1**: É o encontro mais famoso do pós-jogo.

**Acceptance Criteria**:

1. WHILE `league_champion` is not set, the guard in Cerulean City SHALL block the cave entrance and say it is closed.
2. WHEN `league_champion` is set, THEN the guard SHALL let the player through and the cave door SHALL lead to the cave 1F.
3. The Cerulean Cave SHALL have 3 floors (1F, 2F, B1F) connected by stairs, each reachable on foot from the previous one.
4. WHEN the player reaches B1F, THEN the system SHALL place Mewtwo (Lv 80) alone in a psychic arena.
5. WHEN the player defeats Mewtwo without capturing it, THEN the system SHALL set `static_cc_mewtwo` and SHALL NOT spawn it again.
6. WHEN the player captures Mewtwo, THEN the system SHALL add it to the party or PC and mark it caught.
7. IF the player flees from or loses to Mewtwo, THEN the system SHALL keep it in place at full HP.
8. The Cerulean Cave SHALL have wild Pokémon encounter tables and no trainers.
9. WHEN the player leaves the cave, THEN the system SHALL return them to Cerulean City.

**Independent Test**: Setar `league_champion`, falar com o guarda, descer até a B1F e lutar com o Mewtwo.

---

### P2: Missão do Mew

**User Story**: Como jogador que viu o Mew na abertura, quero uma missão pós-Liga que me leve a ele.

**Why P2**: Depende do pós-jogo estar funcionando e precisa de 3 NPCs de pista.

**Acceptance Criteria**:

1. WHILE `league_champion` is not set, the clue NPCs SHALL NOT mention Mew.
2. WHEN `league_champion` is set and the player talks to Prof. Carvalho in the lab, THEN he SHALL tell the player about the night of the Mew and start the quest.
3. WHEN the quest is active and the player talks to a clue NPC, THEN the NPC SHALL give a clue and the system SHALL record it once.
4. WHEN the player has all 3 clues and enters Pallet Woods at night, THEN the system SHALL spawn Mew (Lv 30) glowing as in the opening.
5. WHEN the player approaches Mew for the first time, THEN it SHALL flee and reappear in another spot in Pallet Woods.
6. WHEN the player approaches Mew again, THEN the system SHALL start a capturable battle.
7. WHEN the player defeats Mew without capturing it, THEN the system SHALL set `static_pw_mew` and SHALL NOT spawn it again.
8. WHEN the player captures Mew, THEN the system SHALL add it to the party or PC and mark it caught.
9. IF the player flees from or loses to Mew, THEN the system SHALL let it flee again to a new spot and keep it at full HP.

**Independent Test**: Setar `league_champion`, falar com o professor e com os 3 NPCs, ir à Pallet Woods à noite.

---

### P2: Mapeamento FireRed x Sky Guardians

**User Story**: Como designer do jogo, quero um documento que diga o que falta do FireRed.

**Why P2**: Já está escrito; a feature só o mantém atualizado.

**Acceptance Criteria**:

1. The file `docs/mapeamento_firered.md` SHALL exist and SHALL list the five legendaries with FireRed status and Sky Guardians status.
2. WHEN a legendary encounter of this feature ships, THEN the document SHALL show it as "Já feito".

**Independent Test**: Ler o documento.

---

## Edge Cases

- IF the player has no room in the party, THEN the captured legendary SHALL go to the PC as for any capture.
- IF the save was made before this feature and `league_champion` or `silph_finale_won` is already set, THEN the encounters SHALL be available without extra steps.
- IF the player already caught the legendary (the Pokédex says caught), THEN the encounter SHALL NOT respawn.
- WHEN the player loads a save with Mew's quest half done, THEN the system SHALL keep the clues already found.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| LEG-01 | P1: Articuno no Seafoam | Specify | Pending |
| LEG-02 | P1: Moltres no Vulcão | Specify | Pending |
| LEG-03 | P1: Cerulean Cave e Mewtwo | Specify | Pending |
| LEG-04 | P2: Missão do Mew | Specify | Pending |
| LEG-05 | P2: Mapeamento | Specify | Pending |

**Coverage:** 5 total, 0 mapped to tasks, 5 unmapped

---

## Sources

- [Serebii: lendários do FireRed/LeafGreen](https://serebii.net/fireredleafgreen/legendary.shtml) - locais e níveis (50/50/50/70)
- [Bulbapedia: Cerulean Cave](https://bulbapedia.bulbagarden.net/wiki/Cerulean_Cave) - acesso e andares
- `data/maps/route_10.json` (`r10_zapdos`) - molde do encontro fixo
- `scripts/story/silph_finale.gd`, `scripts/story/mewtwo_escape.gd` - história existente dos pássaros e do Mewtwo
- `docs/mapeamento_firered.md` - mapeamento do FireRed x Sky Guardians

---

## Success Criteria

- [ ] Os quatro lendários podem ser vistos, lutados e capturados em um save que cumpra o gatilho de cada um.
- [ ] Nenhum encontro aparece antes do seu gatilho.
- [ ] Os checks do projeto (`tools/checks/run_all.sh`) continuam passando.

---

## Micro features

A feature foi dividida em quatro, na ordem abaixo. Cada uma tem spec, design e tasks próprios e roda sozinha.

| # | Micro feature | Requisitos | Entrega | Status (2026-11-30) |
| - | ------------- | ---------- | ------- | ------ |
| 1 | `legendary-birds` | LEG-01, LEG-02 | Harness de teste, Articuno e Moltres | Done (Verifier closed, gate 0 erros) |
| 2 | `cerulean-cave-mewtwo` | LEG-03 | Terreno psíquico, Cerulean Cave, porta e guarda, Mewtwo | Done (Verifier closed, gate 0 erros) |
| 3 | `mew-quest` | LEG-04 | Eventos, professor, 3 pistas, Mew na Pallet Woods | Implementada (7/7 tarefas, 21 provas verdes); Verifier interrompido por limite de uso, falta rodar de novo e fechar |
| 4 | `legendary-docs` | LEG-05 | Registro dos scripts, `run_all.sh`, documento de mapeamento | Nao iniciada (tarefas aguardam aprovacao) |
