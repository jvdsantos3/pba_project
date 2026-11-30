# Sky Guardians x Pokémon FireRed: o que falta implementar

Levantamento feito em 2026-11-29 sobre o projeto (`data/world.json`, `data/interiors/`, `data/maps/*`, `scripts/story/`, a lista de Pokémon obtíveis de `_mods/docs/pokemon_disponiveis.md`) e sobre o FireRed/LeafGreen (fontes no fim). Itens marcados com "(não verificado)" foram deduzidos e precisam de conferência antes de virar requisito.

## 1. Lendários: FireRed x Sky Guardians

| Pokémon | No FireRed | No Sky Guardians hoje |
|---|---|---|
| **Zapdos** | Power Plant, Nv 50, encontro fixo capturável | **Já feito.** Chefe no pátio norte da Power Plant (Route 10), Nv 65, com 2 Magneton de apoio, arena com raios; só aparece depois de `silph_finale_won`. Capturável. |
| **Articuno** | Seafoam Islands (B4F), Nv 50, capturável | **Não obtido.** Existe só na batalha final do Silph Co., controlado pela Rocket, com `capture_blocked`; depois voa livre. Os interiores de Seafoam existem (Leste, Lago, Oeste), sem nenhum encontro fixo. |
| **Moltres** | Mt. Ember (Sevii Islands), Nv 50, capturável | **Não obtido.** Mesmo caso do Articuno. Os Sevii Islands não existem no jogo. O interior do vulcão de Cinnabar existe (Entrada, Galeria, Nicho, Lava), sem encontro fixo. |
| **Mewtwo** | Cerulean Cave (B1F), Nv 70, pós-jogo, só um por save | **Não obtido.** Aparece só na cena de fuga da S.S. Anne (`mewtwo_escape.gd`, flag `mewtwo_escaped`). Não há zona Cerulean Cave. |
| **Mew** | Sem encontro normal no FireRed/LeafGreen; é Pokémon de evento | **Não obtido.** Aparece só na cena de abertura ("Mew night"), de nível 10, e some. |

Pontos que já existem e ajudam:
- Os cinco têm dados completos em `data/species.json` e aura própria (`scripts/world/legendary_aura.gd`, só Mew não tem aura).
- O encontro fixo do Zapdos (`data/maps/route_10.json`, lista `statics`) é o modelo: `requires_flag`, `terrain`, `arena`, `adds`, `specimen`.
- Os três pássaros e o Mewtwo já têm uma história própria (Silph Co. e S.S. Anne), que o FireRed não tem. Um encontro novo precisa conversar com essa história.

## 2. O que falta do FireRed além dos lendários

| Conteúdo | No FireRed | No Sky Guardians |
|---|---|---|
| Sevii Islands (One a Seven Island) | Pós-jogo: Mt. Ember, Icefall Cave, Berry Forest, Rocket Warehouse, Lost Cave, Tanoby Ruins, Navel Rock, Birth Island | **Ausente.** Nenhum cenário nem menção, a não ser um texto de Leroy em `league.json`. |
| Cerulean Cave | Dungeon pós-jogo com Mewtwo | **Ausente.** |
| Rede de Celio / Network Machine | Requisito para abrir a Cerulean Cave | **Ausente** (só aparece em `league_hall.gd`, não como missão). |
| Pokédex Nacional | Liberada no pós-jogo | Não verificado. |
| Pokémon Mansion (Cinnabar) | Dungeon com Grimer/Muk e a Secret Key | **Ausente**: o Cinnabar usa o Vulcão no lugar (não verificado se é substituição intencional). |
| Fighting Dojo | Hitmonlee/Hitmonchan como prêmio | Existe o Dojo, mas os dois Pokémon só aparecem como parceiros de treino, sem captura. |
| Trainer Tower e Sevii 4-7 | Minijogos e dungeons de pós-jogo | Ausentes (não verificado em detalhe). |

Já existem: as 8 insígnias e a Liga, Hall of Fame, Silph Co., Rocket Hideout, Pokémon Tower, Mt. Moon, Rock Tunnel, Diglett's Cave, Power Plant, Seafoam, Victory Road, Safari Zone, S.S. Anne, Day Care, Cycling Road, Game Corner, Battle Tower (desativado).

## 3. Pokémon de Kanto que o jogo ainda não entrega (10 de 151)

Jigglypuff, Wigglytuff, Grimer, Muk, Hitmonlee, Hitmonchan, Articuno, Moltres, Mewtwo, Mew. Detalhe em `_mods/docs/pokemon_disponiveis.md`.

## Fontes

- [Serebii: lendários do FireRed/LeafGreen](https://serebii.net/fireredleafgreen/legendary.shtml)
- [Bulbapedia: Cerulean Cave](https://bulbapedia.bulbagarden.net/wiki/Cerulean_Cave)
- [Bulbapedia: Pokémon de evento do FireRed/LeafGreen](https://bulbapedia.bulbagarden.net/wiki/List_of_in-game_event_Pok%C3%A9mon_(FireRed_and_LeafGreen))
- [StrategyWiki: Cerulean Cave](https://strategywiki.org/wiki/Pokémon_FireRed_and_LeafGreen/Cerulean_Cave)
- [Smogon: capturando os lendários de FRLG](https://www.smogon.com/ingame/guides/capturing_frlg_legendaries)

Os níveis e o acesso à Cerulean Cave (Elite Four, Rede de Celio, Sevii) vêm dessas páginas; nenhuma confirma o andar exato do Articuno em Seafoam.
