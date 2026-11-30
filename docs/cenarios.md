# Cenários, NPCs e interagíveis do jogo

Contagem feita sobre as cenas (`.tscn`) do projeto recuperado: o que o jogo realmente instancia em cada cenário.

## Resumo

- **Cenários externos (zonas): 39** (`data/world.json`): 28 rotas/áreas abertas e 11 cidades.
- **Interiores: 40 conjuntos, 208 salas** (prédios, ginásios, cavernas, navio, torre...). Dois conjuntos `pallet_house_*` são de teste e ficam fora das somas.

## Tabela por cenário externo

| Cenário | NPCs | (treinadores) | Placas | Itens | Gatilhos | Portas | Serviços | Outros | Pokémon fixos | Áreas de encontro |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Pallet Town | 3 | 0 | 4 | 2 | 1 | 3 | 0 | 1 | 0 | 7 |
| Route 1 | 3 | 0 | 3 | 9 | 1 | 0 | 0 | 0 | 1 | 12 |
| Celadon City | 26 | 0 | 50 | 1 | 0 | 9 | 0 | 0 | 0 | 16 |
| Cerulean City | 36 | 3 | 12 | 3 | 4 | 11 | 0 | 3 | 0 | 6 |
| Cinnabar Island | 4 | 0 | 4 | 0 | 1 | 5 | 0 | 0 | 0 | 7 |
| Fuchsia City | 8 | 0 | 11 | 2 | 2 | 11 | 0 | 0 | 6 | 10 |
| Indigo Plateau | 23 | 0 | 1 | 0 | 4 | 10 | 0 | 0 | 0 | 0 |
| Lavender Town | 8 | 0 | 5 | 2 | 0 | 6 | 0 | 0 | 0 | 4 |
| Pallet Woods | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | 1 | 3 |
| Pewter City | 19 | 0 | 8 | 2 | 2 | 19 | 0 | 0 | 0 | 5 |
| Route 10 | 8 | 6 | 6 | 10 | 0 | 5 | 0 | 0 | 2 | 13 |
| Route 11 | 12 | 10 | 3 | 9 | 0 | 3 | 0 | 0 | 1 | 15 |
| Route 12 | 11 | 8 | 6 | 11 | 0 | 2 | 0 | 6 | 2 | 20 |
| Route 13 | 11 | 10 | 3 | 6 | 0 | 0 | 0 | 1 | 1 | 10 |
| Route 14 | 12 | 11 | 1 | 6 | 0 | 0 | 0 | 1 | 1 | 10 |
| Route 15 | 12 | 11 | 1 | 5 | 0 | 2 | 0 | 1 | 1 | 7 |
| Route 16 | 8 | 7 | 2 | 3 | 0 | 5 | 0 | 1 | 1 | 4 |
| Route 17 | 11 | 10 | 6 | 7 | 0 | 0 | 0 | 0 | 1 | 13 |
| Route 18 | 4 | 3 | 3 | 3 | 0 | 0 | 0 | 0 | 1 | 11 |
| Route 19 | 12 | 12 | 1 | 1 | 0 | 0 | 0 | 0 | 1 | 25 |
| Route 2 | 12 | 4 | 5 | 8 | 0 | 8 | 0 | 1 | 1 | 21 |
| Route 20 | 10 | 10 | 2 | 2 | 0 | 2 | 0 | 0 | 1 | 97 |
| Route 21 | 10 | 10 | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 34 |
| Route 22 | 4 | 0 | 4 | 4 | 1 | 1 | 0 | 0 | 1 | 10 |
| Route 23 | 7 | 5 | 3 | 8 | 0 | 3 | 0 | 0 | 1 | 11 |
| Route 24 | 10 | 7 | 1 | 5 | 0 | 0 | 0 | 0 | 0 | 7 |
| Route 25 | 15 | 9 | 2 | 5 | 1 | 1 | 0 | 0 | 2 | 10 |
| Route 3 | 13 | 8 | 3 | 12 | 0 | 2 | 0 | 0 | 1 | 23 |
| Route 4 | 6 | 2 | 2 | 9 | 0 | 1 | 1 | 0 | 1 | 13 |
| Route 5 | 8 | 0 | 5 | 14 | 0 | 3 | 1 | 0 | 6 | 14 |
| Route 6 | 9 | 6 | 3 | 6 | 0 | 2 | 0 | 0 | 1 | 13 |
| Route 7 | 2 | 0 | 3 | 3 | 0 | 2 | 0 | 0 | 1 | 4 |
| Route 8 | 18 | 12 | 5 | 9 | 0 | 2 | 0 | 0 | 1 | 9 |
| Route 9 | 13 | 9 | 3 | 8 | 0 | 0 | 0 | 0 | 1 | 10 |
| Safari Zone | 0 | 0 | 15 | 14 | 0 | 5 | 0 | 0 | 0 | 77 |
| Saffron City | 61 | 0 | 104 | 0 | 0 | 13 | 0 | 0 | 0 | 10 |
| Vermilion City | 13 | 0 | 6 | 4 | 1 | 11 | 0 | 0 | 0 | 8 |
| Viridian City | 23 | 0 | 6 | 1 | 0 | 11 | 0 | 0 | 0 | 13 |
| Viridian Forest | 10 | 5 | 6 | 6 | 1 | 0 | 0 | 0 | 2 | 10 |
| **Total (39)** | **475** | **178** | **308** | **201** | **21** | **158** | **2** | **15** | **41** | **592** |

## Tabela por conjunto de interiores

| Interior | Salas | NPCs | (treinadores) | Placas | Itens | Gatilhos | Serviços | Outros | Pokémon fixos |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Cable Club | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Celadon | 6 | 32 | 1 | 4 | 8 | 0 | 2 | 0 | 0 |
| Celadon Dept | 7 | 18 | 0 | 17 | 0 | 0 | 3 | 8 | 0 |
| Celadon Gym | 1 | 8 | 8 | 0 | 0 | 0 | 0 | 0 | 0 |
| Celadon Mansion | 2 | 3 | 0 | 2 | 0 | 0 | 0 | 0 | 0 |
| Cerulean | 11 | 21 | 3 | 8 | 0 | 0 | 3 | 1 | 0 |
| Cinnabar | 4 | 22 | 5 | 6 | 0 | 2 | 3 | 0 | 0 |
| Digletts Cave | 3 | 2 | 0 | 0 | 4 | 0 | 0 | 11 | 11 |
| Fuchsia | 9 | 25 | 5 | 2 | 1 | 1 | 3 | 0 | 0 |
| Indigo Plateau | 10 | 22 | 0 | 2 | 0 | 2 | 9 | 0 | 0 |
| Lavender | 12 | 36 | 13 | 0 | 10 | 19 | 3 | 0 | 0 |
| Mt Moon | 6 | 19 | 12 | 2 | 11 | 5 | 2 | 2 | 21 |
| Pallet | 4 | 6 | 0 | 0 | 1 | 2 | 0 | 3 | 0 |
| Pewter | 19 | 28 | 3 | 3 | 0 | 0 | 3 | 2 | 0 |
| Power Plant | 1 | 0 | 0 | 5 | 5 | 0 | 0 | 0 | 0 |
| Rock Tunnel | 2 | 16 | 15 | 2 | 8 | 0 | 0 | 0 | 1 |
| Rocket Hideout | 2 | 14 | 9 | 20 | 9 | 0 | 0 | 0 | 19 |
| Route 10 | 1 | 5 | 0 | 0 | 0 | 0 | 2 | 0 | 0 |
| Route 11 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Route 12 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Route 15 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Route 16 | 3 | 2 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |
| Route 22 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Route 25 | 1 | 1 | 0 | 1 | 0 | 0 | 1 | 0 | 0 |
| Route 5 | 3 | 5 | 0 | 0 | 0 | 1 | 1 | 0 | 0 |
| Route 6 | 2 | 3 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |
| Route 7 | 2 | 3 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |
| Route 8 | 2 | 3 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |
| Safari | 5 | 13 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Saffron | 9 | 32 | 10 | 9 | 0 | 0 | 3 | 0 | 0 |
| Seafoam | 3 | 2 | 0 | 0 | 3 | 0 | 0 | 0 | 0 |
| Ship Kit | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Silph Co | 10 | 63 | 36 | 10 | 0 | 0 | 0 | 14 | 0 |
| Ss Anne | 26 | 49 | 21 | 2 | 0 | 1 | 0 | 0 | 0 |
| Underground Path | 2 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Vermilion | 11 | 21 | 4 | 0 | 0 | 0 | 3 | 0 | 0 |
| Victory Road | 3 | 8 | 7 | 0 | 10 | 0 | 0 | 3 | 0 |
| Viridian | 11 | 25 | 1 | 0 | 0 | 1 | 3 | 0 | 0 |
| Viridian Forest | 4 | 12 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Volcano | 4 | 0 | 0 | 1 | 5 | 0 | 0 | 0 | 1 |
| **Total (40)** | **208** | **522** | **153** | **96** | **75** | **38** | **44** | **44** | **53** |

## Total geral (externos + interiores)

- NPCs: **997** (dos quais **331** são treinadores que batalham e **36** são visitantes que andam pela cidade)
- Placas: **404**, itens no chão: **276**, gatilhos de história: **59**
- Serviços: **46** e outros interagíveis: **59**
- Pokémon fixos (estáticos): **94**, áreas de encontro selvagem: **693**

### Serviços e interagíveis por tipo

- Cama elástica: 1
- Elevador: 17
- Fóssil do museu: 2
- Montinho de Cavar: 10
- Painel de elevador: 2
- Parede de bandeiras: 8
- Parede rachada: 1
- Poké Bola de inicial: 3
- Porta de segurança: 3
- Puzzle de Força: 3
- Área de coleta: 2
- Árvore de Corte: 7
- Creche: 1
- Ensinador de golpes: 1
- Loja (Mart): 15
- Máquina de cura: 12
- Máquina de venda: 3
- PC: 14

## Portas

Portas (`door.tscn`): **158** nos cenários externos e **331** dentro dos interiores, **489** no total. A tabela dos
interiores não tem coluna de portas para não ficar larga demais.

## Como contar (e o que esta contagem não pega)

- **Fonte:** os nós das cenas `.tscn` de `scenes/world/zones/` (39 zonas) e das salas listadas em `data/interiors/*.json`
  (`scenes/interiors/**`). Cada sala é contada uma vez. Gerado por um script de contagem sobre essas cenas.
- **NPCs** são as instâncias de `scenes/npc.tscn`. Os **treinadores** são NPCs com o script `trainer.gd` ou
  `route_trainer.gd` (já estão dentro do total de NPCs, não somam por cima). Os **visitantes** (36, só em cidades) são
  NPCs que andam pela cidade (`town_visitor.gd`).
- **Placas** (`sign_post.gd`), **itens** (`item_pickup.gd`), **gatilhos** (`story_trigger.gd`, eventos de história que
  disparam ao entrar numa área) e **Pokémon fixos** (`static_mon.gd`, como Snorlax ou lendários parados).
- **Serviços:** PC, máquina de cura, loja (Mart), máquina de venda, creche e ensinador de golpes.
  **Outros interagíveis:** árvores de Corte, montinhos de Cavar, puzzles de Força, paredes rachadas, elevadores,
  portas de segurança etc. (lista no fim do resumo).
- **Áreas de encontro** (`spawn_zone.gd`) são regiões onde Pokémon selvagens aparecem; não são algo em que o
  jogador interage, e estão na tabela só para dimensionar. As rotas aquáticas (Route 20 e 21) e a Safari Zone têm
  muitas.
- **Os arquivos `data/maps/<zona>.json` listam menos** NPCs do que as cenas (por exemplo Cerulean: 33 no JSON e 43 na
  cena), porque as cenas também têm itens colocados à mão. Por isso a base é a cena.
- **Pode estar subestimado:** cavernas e andares (Mt. Moon, Rock Tunnel, Victory Road, Seafoam, Pokémon Tower,
  Power Plant, Diglett's Cave) também usam `data/maps/*_floors.json` e `*_events.json`, e o que o jogo monta só em
  tempo de execução a partir desses arquivos não entra aqui. Os conjuntos de teste `pallet_house_compare` e
  `pallet_house_test` ficam fora das somas.
- Lojas, ginásios e eventos de história que criam NPCs por script (por exemplo na luta do rival) também não aparecem,
  pois não são nós fixos da cena.
