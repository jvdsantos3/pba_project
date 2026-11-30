# Sky Guardians x Pokémon FireRed: o que falta implementar

Levantamento feito em 2026-11-29 sobre o projeto (`data/world.json`, `data/interiors/`, `data/maps/*`, `scripts/story/`, a lista de Pokémon obtíveis de `_mods/docs/pokemon_disponiveis.md`) e sobre o FireRed/LeafGreen (fontes no fim). Itens marcados com "(não verificado)" foram deduzidos e precisam de conferência antes de virar requisito.

## 1. Lendários: FireRed x Sky Guardians

| Pokémon | No FireRed | No Sky Guardians hoje |
|---|---|---|
| **Zapdos** | Power Plant, Nv 50, encontro fixo capturável | **Já feito.** Chefe no pátio norte da Power Plant (Route 10), Nv 65, com 2 Magneton de apoio, arena com raios; só aparece depois de `silph_finale_won`. Capturável. |
| **Articuno** | Seafoam Islands (B4F), Nv 50, capturável | **Já feito.** Seafoam Islands com 5 andares (1F, B1F Lago, B2F pedras, B3F rio, B4F). Chefe na plataforma grande da B4F (arena de 22 x 20 m), Nv 65, com 2 Dewgong de apoio e arena de gelo. Para chegar: a escada do sul da B1F exige montaria de água; a B2F (36 x 24 casas) tem três câmaras em sequência, cada uma com pedras (Strength), um interruptor que abre o portão da próxima e um buraco; os buracos das câmaras 2 e 3 param a correnteza da B3F e fazem surgir uma ponte de gelo. Aparece depois de `silph_finale_won`; capturável. A luta no Silph Co. continua como antes. |
| **Moltres** | Mt. Ember (Sevii Islands), Nv 50, capturável | **Já feito.** Chefe na sala da lava do vulcão de Cinnabar (que faz o papel do Mt. Ember), Nv 65, com 2 Magmar de apoio e arena de fogo. Aparece depois de `silph_finale_won`; capturável. |
| **Mewtwo** | Cerulean Cave (B1F), Nv 70, pós-jogo, só um por save | **Já feito.** Cerulean Cave nova (1F, 2F, B1F), aberta depois da Liga (`league_champion`): o guarda de Cerulean City libera a passagem. Mewtwo Nv 80 sozinho na B1F, arena psíquica; capturável. A fuga na S.S. Anne continua como antes. |
| **Mew** | Sem encontro normal no FireRed/LeafGreen; é Pokémon de evento | **Já feito.** Missão depois da Liga: o Prof. Oak (Carvalho) conta da noite do Mew, três NPCs (Cerulean, Lavender, Pallet) dão pistas e, à noite, o Mew aparece na Pallet Woods, foge uma vez e depois pode ser lutado e capturado (Nv 30). Não volta se a Pokédex já o marca como capturado. |

Pontos que já existem e ajudam:
- Os cinco têm dados completos em `data/species.json` e aura própria (`scripts/world/legendary_aura.gd`, só Mew não tem aura).
- O encontro fixo do Zapdos (`data/maps/route_10.json`, lista `statics`) é o modelo: `requires_flag`, `terrain`, `arena`, `adds`, `specimen`.
- Os três pássaros e o Mewtwo já têm uma história própria (Silph Co. e S.S. Anne), que o FireRed não tem. Um encontro novo precisa conversar com essa história.

## 2. O que falta do FireRed além dos lendários

| Conteúdo | No FireRed | No Sky Guardians |
|---|---|---|
| Sevii Islands (One a Seven Island) | Pós-jogo: Mt. Ember, Icefall Cave, Berry Forest, Rocket Warehouse, Lost Cave, Tanoby Ruins, Navel Rock, Birth Island | **Ausente.** Nenhum cenário nem menção, a não ser um texto de Leroy em `league.json`. |
| Cerulean Cave | Dungeon pós-jogo com Mewtwo | **Já feita** (versão simples: 3 andares, aberta só pela Liga, sem Sevii nem Rede de Celio). Falta o acabamento visual do Seafoam. |
| Rede de Celio / Network Machine | Requisito para abrir a Cerulean Cave | **Ausente** (só aparece em `league_hall.gd`, não como missão). |
| Pokédex Nacional | Liberada no pós-jogo | Não verificado. |
| Pokémon Mansion (Cinnabar) | Dungeon com Grimer/Muk e a Secret Key | **Ausente**: o Cinnabar usa o Vulcão no lugar (não verificado se é substituição intencional). |
| Fighting Dojo | Hitmonlee/Hitmonchan como prêmio | Existe o Dojo, mas os dois Pokémon só aparecem como parceiros de treino, sem captura. |
| Trainer Tower e Sevii 4-7 | Minijogos e dungeons de pós-jogo | Ausentes (não verificado em detalhe). |

Já existem: as 8 insígnias e a Liga, Hall of Fame, Silph Co., Rocket Hideout, Pokémon Tower, Mt. Moon, Rock Tunnel, Diglett's Cave, Power Plant, Seafoam, Victory Road, Safari Zone, S.S. Anne, Day Care, Cycling Road, Game Corner, Battle Tower (desativado).

## 3. Pokémon de Kanto que o jogo ainda não entrega (5 de 151)

Jigglypuff, Grimer, Muk, Hitmonlee e Hitmonchan (eram 10; Articuno, Moltres, Mewtwo e Mew passaram a ser obtíveis, e o Wigglytuff aparece, raro, na Cerulean Cave). Detalhe em `_mods/docs/pokemon_disponiveis.md`.

## Fontes

- [Serebii: lendários do FireRed/LeafGreen](https://serebii.net/fireredleafgreen/legendary.shtml)
- [Bulbapedia: Cerulean Cave](https://bulbapedia.bulbagarden.net/wiki/Cerulean_Cave)
- [Bulbapedia: Pokémon de evento do FireRed/LeafGreen](https://bulbapedia.bulbagarden.net/wiki/List_of_in-game_event_Pok%C3%A9mon_(FireRed_and_LeafGreen))
- [StrategyWiki: Cerulean Cave](https://strategywiki.org/wiki/Pokémon_FireRed_and_LeafGreen/Cerulean_Cave)
- [Smogon: capturando os lendários de FRLG](https://www.smogon.com/ingame/guides/capturing_frlg_legendaries)

Os níveis e o acesso à Cerulean Cave (Elite Four, Rede de Celio, Sevii) vêm dessas páginas; nenhuma confirma o andar exato do Articuno em Seafoam.
