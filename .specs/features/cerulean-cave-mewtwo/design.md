# Cerulean Cave and Mewtwo Design

**Spec**: `.specs/features/cerulean-cave-mewtwo/spec.md`
**Design pai**: o desenho completo está nas seções abaixo (copiadas do design original da feature `legendary-events`).

## Architecture Overview

O jogo já tem tudo que os encontros precisam; a feature é, em sua maior parte, cenas e dados.

| Peça | Onde mora | Uso nesta feature |
| ---- | --------- | ----------------- |
| Encontro fixo | `scripts/world/static_mon.gd` (nó `Static_<uid>` dentro de uma cena) | Articuno, Moltres, Mewtwo. Já trata `requires_flag`, `terrain`, `arena_*`, `adds`, `specimen`, `moves`, `ai_tier`. |
| Fim da luta | `battle.gd` `end_battle` | `won` e `caught` gravam `static_<uid>`; `fled` e `lost` curam o Pokémon e deixam voltar. Sem código novo. |
| Terreno de arena | `scripts/story/finale_terrain.gd` (`ice`, `thunder`, `fire`) | Articuno usa `ice`, Moltres usa `fire`. Mewtwo precisa de `psychic` (novo). |
| Interior | `data/interiors/<conjunto>.json` + `scenes/interiors/<conjunto>_interiors.tscn` + uma cena por sala | Cerulean Cave segue o molde de `seafoam`. |
| Porta | nó `Door` (`scenes/door.tscn`, `requires_flag`) em cena de zona ou de sala | Entrada em Cerulean City, escadas e saída. |
| Encontros selvagens | `SpawnZone` com `encounter_table` (`data/encounters/*.json`) | Fauna da Cerulean Cave. |
| NPC | `scenes/npc.tscn` (`requires_flag`, `hidden_by_flag`, `story_event`) | Guarda, professor e pistas do Mew. |
| Eventos de história | `scripts/story/story.gd` `trigger(event, npc)` | Início e pistas da missão do Mew. |

## Components

### Cerulean Cave (LEG-03)

- `data/interiors/cerulean_cave.json`: salas `CeruleanCave1F`, `CeruleanCave2F`, `CeruleanCaveB1F`, spawns `cc_1f_in`, `cc_1f_down`, `cc_2f_up`, `cc_2f_down`, `cc_b1f_up`.
- `scenes/interiors/cerulean_cave_interiors.tscn`: cópia do conjunto do Seafoam, apontando para o novo manifesto.
- Salas geradas por `tools/gen_cave_rooms.py` a partir do molde de `SeafoamEast.tscn` (nó `Room`, props de rocha, luz, escadas com `Door`, marcadores). Depois de gerado, o arquivo é editado à mão; o gerador não roda de novo.
- Cada sala tem um `SpawnZone` com `data/encounters/cerulean_cave.json` e nenhum treinador.
- B1F leva `Static_cc_mewtwo`: uid `cc_mewtwo`, nível 80, `requires_flag = league_champion`, `terrain = psychic`, sem `adds`.
- Cerulean City: porta `Door_cerulean_cave` (`requires_flag = league_champion`) e dois guardas (`NPC_CaveGuard` com `hidden_by_flag = league_champion` e uma versão que libera a passagem com `requires_flag = league_champion`).
- Terreno `psychic`: `finale_terrain.gd` ganha o tipo; efeito `Battle.field_type_mult = {"psychic": 1.25}`, sem parâmetro de shader próprio.

## Testing approach

Não há runner de teste no projeto: os checks são harnesses Godot (`tools/checks/*_harness.gd`) chamados por scripts `check_*.sh`. Esta feature adiciona `tools/checks/legendary_harness.gd` + `check_legendary.sh`: instancia cada cena com flags diferentes e imprime `LEG ok <caso>` ou `LEG FAIL <caso>`. Comportamento que é do motor (fim de luta, captura) fica coberto por andar no jogo (`Proof: walk`), porque é o mesmo caminho do Zapdos.
