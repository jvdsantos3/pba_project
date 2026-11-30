# Mew Quest Design

**Spec**: `.specs/features/mew-quest/spec.md`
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

### Missão do Mew (LEG-04)

Flags no save: `mew_quest_started`, `mew_clue_1`, `mew_clue_2`, `mew_clue_3`, `mew_fled_once`, `static_pw_mew`.

- `story.gd`: eventos `mew_quest_start` (só com `league_champion`) e `mew_clue_1..3` (só com `mew_quest_started`, idempotentes).
- Professor: NPC no laboratório de Pallet com `story_event = mew_quest_start`, `hidden_by_flag = mew_quest_started`, e outro NPC com as falas de lembrança depois.
- Pistas: NPCs com `requires_flag = mew_quest_started` e `story_event = mew_clue_N`, em Cerulean City, Lavender Town e Pallet Town.
- `scripts/world/mew_hunt.gd`: nó em `pallet_woods.tscn`. Só age à noite, com as 3 pistas e sem `static_pw_mew`. Cria o Mew brilhando em `SPOTS[0]`; na primeira aproximação (< 4 m) ele voa até `SPOTS[1]` e grava `mew_fled_once`; na segunda, vira um `StaticMon` de luta (uid `pw_mew`, nível 30). Se o jogador foge ou perde, o Mew volta a um ponto sorteado e continua capturável.

## Testing approach

Não há runner de teste no projeto: os checks são harnesses Godot (`tools/checks/*_harness.gd`) chamados por scripts `check_*.sh`. Esta feature adiciona `tools/checks/legendary_harness.gd` + `check_legendary.sh`: instancia cada cena com flags diferentes e imprime `LEG ok <caso>` ou `LEG FAIL <caso>`. Comportamento que é do motor (fim de luta, captura) fica coberto por andar no jogo (`Proof: walk`), porque é o mesmo caminho do Zapdos.
