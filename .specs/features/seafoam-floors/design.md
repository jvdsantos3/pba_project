# Seafoam Floors Design

**Spec**: `.specs/features/seafoam-floors/spec.md`

## Architecture Overview

O Seafoam já é um conjunto de interiores (`data/interiors/seafoam.json` + `scenes/interiors/seafoam_interiors.tscn`, uma cena por sala). A feature acrescenta três salas ao conjunto e liga as peças que já existem no jogo.

| Peça | Onde mora | Uso |
| ---- | --------- | --- |
| Conjunto de interiores | `data/interiors/seafoam.json`, `scenes/interiors/seafoam/*.tscn` | Entram `SeafoamB2F`, `SeafoamB3F`, `SeafoamB4F`; `SeafoamLake` vira a B1F sem mudar de nome nem de spawns. |
| Escadas | nó `Door` (`requires_flag` aceita várias flags separadas por vírgula, `locked_lines` mostra o texto de recusa) | Escadas entre andares; a escada B3F -> B4F exige `sf_current_1,sf_current_2`. |
| Puzzle de pedras | `scripts/world/strength_puzzle.gd` (grade `levels`, `boulders`, um `hole` com `hole_flag`, `push(from, ax)`) | Dois nós na B2F, cada um com uma pedra, um buraco e uma flag. Exige uma espécie com Strength (`data/strength_species.json`). |
| Encontro fixo | `scripts/world/static_mon.gd` | `Static_sf_articuno` sai do Lago e vai para a B4F. |
| Selvagens | `SpawnZone` com `data/encounters/seafoam.json` | Uma zona por andar novo. |
| Itens | `scripts/world/item_pickup.gd` (`hidden` mostra a estrelinha) | Water Stone já existe no Lago (`sf_water_stone`); Ultra Ball escondida nova na B4F. |
| Correnteza (novo) | `scripts/interiors/sea_current.gd` | Nó que mostra uma faixa de água em movimento enquanto as duas flags não estão ligadas e a esconde quando estão. |

## Components

### Salas novas (geradas, depois editadas à mão)

`tools/gen_seafoam_floors.py` escreve as três cenas a partir do molde das salas do Seafoam (nó `Room`, luzes, escadas com props `hgss/seafoam/*`, marcadores, `SpawnZone`), como `tools/gen_cave_rooms.py` fez para a Cerulean Cave.

| Sala | Centro x | Tamanho | Conteúdo |
| ---- | -------- | ------- | -------- |
| `SeafoamB2F` | 168 | 21,6 x 14,4 | escada para cima (oeste), escada para baixo (leste), dois `StrengthPuzzle`, zona selvagem |
| `SeafoamB3F` | 224 | 22 x 14 | escada para cima (oeste), escada para baixo (leste, com `requires_flag`), `SeaCurrent`, zona selvagem |
| `SeafoamB4F` | 280 | 38 x 28 | escada para cima (oeste), plataforma grande de 24 x 22 m no centro-leste com `Static_sf_articuno` e arena de 22 x 20 m, Ultra Ball escondida e zona selvagem fora da arena, `SeaCurrent` |

Spawns e escadas (nome da escada -> spawn de destino):

| Sala | Escada | Destino | Marcador local |
| ---- | ------ | ------- | -------------- |
| Lago (B1F) | `SfStairDown` | `sf_b2f_up` | `sf_b1f_down` |
| B2F | `SfStairUp` | `sf_b1f_down` | `sf_b2f_up` |
| B2F | `SfStairDown` | `sf_b3f_up` | `sf_b2f_down` |
| B3F | `SfStairUp` | `sf_b2f_down` | `sf_b3f_up` |
| B3F | `SfStairDown` (flags) | `sf_b4f_up` | `sf_b3f_down` |
| B4F | `SfStairUp` | `sf_b3f_down` | `sf_b4f_up` |

### Puzzle da B2F

Grade de 24 x 16 casas (`tile` 0,9, `origin` (-10,8, -7,2)): bordas `#`, miolo `3`. Puzzle A: pedra em (5,4), buraco em (18,4), `hole_flag = sf_current_1`. Puzzle B: pedra em (5,11), buraco em (18,11), `hole_flag = sf_current_2`. O buraco ganha o prop `hgss/seafoam/stair_hole`. O teste confere por simulação (`can_move`) que cada pedra chega ao buraco empurrando em linha.

### Correnteza

`SeaCurrent` (`sea_current.gd`): `Node3D` com uma faixa de água animada (plano com shader de rolagem), `flags: PackedStringArray` e um `var active: bool`. A cada 0,5 s `active = not todas as flags`; o plano só aparece quando `active`. O bloqueio em si é o `Door` com `requires_flag` e `locked_lines` ("The current is too strong! Something must block it from upstairs."). Nenhuma força é aplicada ao jogador.

### Articuno e itens

`Static_sf_articuno` sai de `SeafoamLake.tscn` e entra em `SeafoamB4F.tscn` (mesmo uid, mesmos campos, nova posição e arena). A Ultra Ball escondida é um `item_pickup` com `hidden = true`.

## Testing approach

`tools/checks/seafoam_harness.gd` (headless, `check_seafoam.sh`) instancia cada sala com flags escolhidas e imprime `SEA ok <caso>` / `SEA FAIL <caso>`. Os casos do Articuno em `legendary_harness.gd` passam para a B4F. A caminhada (`legendary_walk_harness.gd`) empurra uma pedra de verdade com `push()` e abre a B4F.
