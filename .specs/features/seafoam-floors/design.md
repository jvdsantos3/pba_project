# Seafoam Floors Design

**Spec**: `.specs/features/seafoam-floors/spec.md`
**Previews**: `docs/preview/seafoam/` (gerados por `art/seafoam_preview.py`)

## Architecture Overview

O Seafoam já é um conjunto de interiores (`data/interiors/seafoam.json` + `scenes/interiors/seafoam_interiors.tscn`, uma cena por sala). A feature acrescenta três salas ao conjunto e liga as peças que já existem no jogo.

| Peça | Onde mora | Uso |
| ---- | --------- | --- |
| Conjunto de interiores | `data/interiors/seafoam.json`, `scenes/interiors/seafoam/*.tscn` | Entram `SeafoamB2F`, `SeafoamB3F`, `SeafoamB4F`; `SeafoamLake` vira a B1F sem mudar de nome nem de spawns. |
| Escadas | nó `Door` (`target_scene`, `target_spawn`) | Escadas entre andares, sem trava. |
| Puzzle de pedras | `scripts/world/strength_puzzle.gd` (grade `levels`, `boulders`, `switches`, `barriers`, um `hole` com `hole_flag`, `push(from, ax)`) | Dois nós na B2F: o nó A tem as pedras A e B, o interruptor, o portão e o buraco 1; o nó B tem a pedra C e o buraco 2. Exige uma espécie com Strength (`data/strength_species.json`). |
| Água para montaria | `Room.water` (retângulos de água) | Faixa de água na B1F entre as margens e o nicho sul. |
| Encontro fixo | `scripts/world/static_mon.gd` | `Static_sf_articuno` sai do Lago e vai para a plataforma da B4F. |
| Selvagens | `SpawnZone` com `data/encounters/seafoam.json` | Uma zona por andar novo. |
| Itens | `scripts/world/item_pickup.gd` (`hidden` mostra a estrelinha) | Water Stone já existe no Lago (`sf_water_stone`); Ultra Ball escondida nova na B4F. |
| Correnteza (novo) | `scripts/interiors/sea_current.gd` | Nó que, enquanto as duas flags não estão ligadas, mostra água em movimento e bloqueia o rio (colisão + aviso); com as flags, para a água e forma uma ponte de gelo. |

## Components

### Salas novas (geradas, depois editadas à mão)

`tools/gen_seafoam_floors.py` escreve as três cenas a partir do molde das salas do Seafoam (nó `Room`, luzes, escadas com props `hgss/seafoam/*`, marcadores, `SpawnZone`), como `tools/gen_cave_rooms.py` fez para a Cerulean Cave.

| Sala | Centro x | Tamanho | Conteúdo |
| ---- | -------- | ------- | -------- |
| `SeafoamB2F` | 168 | 21,6 x 14,4 | escada para cima (oeste), escada para baixo (leste), dois `StrengthPuzzle`, zona selvagem |
| `SeafoamB3F` | 224 | 22 x 14 | escada para cima (oeste), rio no meio com `SeaCurrent`, escada para baixo (margem leste), zona selvagem |
| `SeafoamB4F` | 280 | 38 x 28 | escada para cima (oeste), plataforma de 24 x 22 m com `Static_sf_articuno` e arena de 22 x 20 m, Ultra Ball escondida e zona selvagem fora da arena, água com `SeaCurrent` |

Spawns e escadas (nome da escada -> spawn de destino):

| Sala | Escada | Destino | Marcador local |
| ---- | ------ | ------- | -------------- |
| Lago (B1F) | `SfStairDown` | `sf_b2f_up` | `sf_b1f_down` |
| B2F | `SfStairUp` | `sf_b1f_down` | `sf_b2f_up` |
| B2F | `SfStairDown` | `sf_b3f_up` | `sf_b2f_down` |
| B3F | `SfStairUp` | `sf_b2f_down` | `sf_b3f_up` |
| B3F | `SfStairDown` | `sf_b4f_up` | `sf_b3f_down` |
| B4F | `SfStairUp` | `sf_b3f_down` | `sf_b4f_up` |

### B1F: escada do sul só pela água

Uma sondagem de física (células de 0,5 m, cápsula do jogador) mostrou que o nicho sul do Lago já é uma ilha: as margens leste e oeste não chegam a ele a pé e a água chega. Por isso a escada para baixo (`SfStairDown`, em (-2,2, 13,2)) e o marcador `sf_b1f_down` entram no nicho sem faixa de água nova. O teste repete a sondagem a partir dos marcadores `sf_east_stair` e `sf_west_stair`: o marcador `sf_b1f_down` não é alcançável a pé e é alcançável quando a água conta como passável.

### B2F: portão, interruptor e puzzle

Grade de 24 x 16 casas (`tile` 0,9, `origin` (-10,8, -7,2)), bordas `#`, miolo `3`. Parede de gelo na coluna 11 (casas `#` nas linhas 0 a 15, menos a 8). Pilares de gelo soltos como no preview.

- Nó A: pedra A em (4,8), interruptor em (9,8) (`switch_flags = sf_b2f_switch_1`), barreira (portão) em (11,8), pedra B em (14,3), buraco 1 em (21,4), `hole_flag = sf_current_1`.
- Nó B: pedra C em (14,12), buraco 2 em (21,11), `hole_flag = sf_current_2`.
- O buraco ganha o prop `hgss/seafoam/stair_hole`. O teste simula as empurradas com `can_move` (A até o interruptor; B uma casa para baixo e depois em linha até o buraco; C uma casa para cima e depois em linha) e confere que a pedra A não bloqueia a passagem do portão.

### B3F: rio, correnteza e ponte de gelo

`SeaCurrent` (`sea_current.gd`) fica no meio da sala (faixa de 7 m de largura): `flags: PackedStringArray`, `var active: bool`.

- `active` = nem todas as flags ligadas, atualizado a cada 0,5 s.
- Ativa: plano de água com shader de rolagem (visível), caixa de colisão cobrindo o rio inteiro, `Area3D` na margem oeste que mostra o aviso "The current is too strong! Something upstairs must block it." (com intervalo para não repetir).
- Inativa: a água fica parada (sem rolagem), duas caixas de colisão deixam um vão de 3 m onde aparece a ponte de gelo (malha clara com colisão no piso).
- Nenhuma força é aplicada ao jogador.

### B4F

A mesma `SeaCurrent` (sem ponte, sem aviso, só a rolagem da água) cobre o lago ao redor da plataforma e para quando as flags estão ligadas, o que no jogo normal é sempre o caso para quem chega lá. A plataforma é uma laje de gelo de 24 x 22 m (caixa com colisão) com a arena de 22 x 20 m inteira sobre ela e um acesso por um passadiço de 4 m de largura a partir da margem oeste.

### Articuno e itens

`Static_sf_articuno` sai de `SeafoamLake.tscn` e entra em `SeafoamB4F.tscn` (mesmo uid, mesmos campos, nova posição e arena de 22 x 20). A Ultra Ball escondida é um `item_pickup` com `hidden = true`, no canto noroeste da margem.

## Testing approach

`tools/checks/seafoam_harness.gd` (headless, `check_seafoam.sh`) instancia cada sala com flags escolhidas e imprime `SEA ok <caso>` / `SEA FAIL <caso>`. Os casos do Articuno em `legendary_harness.gd` passam para a B4F. A caminhada (`legendary_walk_harness.gd`) empurra uma pedra de verdade com `push()`, vê a ponte e abre a B4F.
