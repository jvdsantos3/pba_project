# Como os mapas do jogo funcionam

Levantado lendo `data/`, `scenes/` e `scripts/world/` do projeto recuperado. O que está marcado como **hipótese** ainda não foi testado.

## Visão geral

O mundo é 3D (HD-2D): terreno, cenário e prédios são modelos `.glb`; só os personagens são sprites. **Um mapa é descrito por um JSON**, e um script monta o 3D a partir dele na hora de carregar. Não há TileMap, nem LDtk ou Tiled.

| Peça | Onde | Papel |
|---|---|---|
| Registro das zonas | `data/world.json` | 39 zonas. Cada uma tem `id`, `name`, `rect` (área no mundo), `neighbors`, `scene`, `spawns` e `look` (visual). Também define o início do jogo (`start`). |
| Descrição do mapa | `data/maps/<zona>.json` | Tudo que há na zona (campos abaixo). 79 MB no total. |
| Cena da zona | `scenes/world/zones/<zona>.tscn` | Nó `Zone` (`zone.gd`) + um nó `World` (`world_builder.gd`) com `map_file`, mais portas, NPCs, placas, itens e gatilhos como nós. |
| Construtor | `scripts/world/world_builder.gd` (3022 linhas) | Lê o JSON e cria terreno, caminhos, água, árvores, props, cercas e muros. |
| Streaming | `scripts/world/zone_streamer.gd` | Carrega a zona atual e as vizinhas conforme o jogador anda (`neighbors`, `rect`). |
| Interiores | `data/interiors/<cidade>.json` + `scenes/interiors/` | Salas separadas, cada uma com `rect`, `spawns` e `next`, espaçadas por `spacing` no mesmo mundo. |
| Modelos | `assets/models/<pasta>/*.glb` | O JSON referencia por `"hgss/pallet/house_player"`, que vira `res://assets/models/hgss/pallet/house_player.glb`. Pastas: `hgss`, `kenney`, `gym_kit`, `ship_kit`. |

## Campos do `data/maps/<zona>.json`

Exemplo real: `pallet_town.json`.

- **Geral:** `id`, `name`, `rect`, `neighbors`.
- **Terreno:** `paths` (retângulos de caminho), `water` (retângulo, `level` e margens por lado), `plateaus`, `ledges`, `walls`, `courts`.
- **Cenário:** `buildings` (`model`, `pos`, `scale`, `door`), `trees` (inclui `tree_card` e `height_m`), `props` (1227 em Pallet), `fences`, `flower_beds`, `tree_lines`, `cut_trees`.
- **Jogabilidade:** `tall_grass`, `spawn_zones` (tabela de encontros, `mode` e área), `npcs` (`sprite`, `lines`, `wander`), `signs`, `items`, `arrivals` (pontos de chegada), `triggers` (eventos com condições `requires`/`blocks`).

Coordenadas são em metros no plano XZ (`pos: [x, z]`, altura em `y`).

## O que isso significa para criar conteúdo

1. **Mapa novo é, em grande parte, dado.** Descrever a zona em JSON e criar uma cena pequena com o nó `World` apontando para ele deve bastar. **Hipótese:** o caminho mínimo é (a) `data/maps/<id>.json`, (b) `scenes/world/zones/<id>.tscn`, (c) uma entrada em `data/world.json` com vizinhos e `rect` sem sobreposição, (d) um `neighbors` de volta nas zonas vizinhas.
2. **O editor do Godot ajuda pouco no terreno**, porque o 3D é gerado em tempo de execução. O que se edita no editor são as cenas da zona (portas, NPCs, gatilhos). O resto é JSON, que um script ou o Claude consegue gerar e validar.
3. **Uma ferramenta de validação vale muito:** conferir que modelos referenciados existem, que `spawns` e `door.target_spawn` batem, que `rect`s não se sobrepõem e que `neighbors` são recíprocos. Existe algo parecido em `_mods/tools/check.pl` para dados de golpes e espécies, mas não para mapas.
4. **Prévia:** o `minimap.json` e o `town_map.json` guardam a representação 2D. Uma zona nova provavelmente precisa entrar neles para aparecer no mapa da cidade (**hipótese**).
5. **Importadores LDtk e Tiled não se aplicam.** Uma ferramenta própria (ou o Beckett) que escreva o JSON é o caminho natural. Um editor visual 2D que exporte para esse JSON seria um projeto à parte.

## Riscos

- O `world_builder.gd` é grande e foi decompilado: mudar a lógica de construção é arriscado. Preferir mudar dados.
- Mapas grandes carregam por streaming; uma zona nova mal posicionada pode sobrepor as vizinhas.
- Os modelos `hgss` e `kenney` são assets de terceiros: não podem ir para o git, e um mapa novo só pode usar modelos que já existem ou que você tenha direito de usar.

## Imagens dos mapas (com colisão)

`docs/img/mapa_<zona>.png`: vista de cima da zona, com NPCs, placas, itens, prédios/portas, Pokémon fixos, gatilhos e áreas selvagens desenhados por cima dos dados de `data/maps/<zona>.json`.

- **Pallet Town, Pallet Woods e Route 1:** sem linha de colisão.
- **Celadon City, Route 7 e Route 16** (os vizinhos de Celadon) **têm também a linha de colisão:** linha vermelha em volta de tudo que o jogador não atravessa (prédios, cercas, árvores, rochas e as paredes invisíveis dos limites do mapa) e linha ciano em volta da água. Onde há linha vermelha sem nada visível por baixo, é parede invisível.
- A colisão não é desenhada à mão: `tools/map_render.gd --collide=<máscara.png>` instancia a zona, consulta a física com uma cápsula do tamanho do jogador a cada meio metro e salva onde ela esbarra. `art/map_annotate.py` desenha o contorno.
- Limite: a sondagem usa a altura de uma cápsula a partir de 0,6 m, então degraus e meios-fios baixos (até 0,5 m) não contam como parede. Rotas além de Route 17 não foram geradas.

Como gerar (feche as janelas do Godot antes):

```
godot --path . res://tools/map_render.tscn -- <saida.png> <x0,z0,x1,z1> <px por metro> <zona> --collide=<mascara.png>
python art/map_annotate.py <saida.png> docs/img/mapa_<zona>.png "<TÍTULO>" <zona> <x0,z0,x1,z1> <px por metro> <mascara.png>
```

O retângulo de cada zona está em `data/world.json` (`rect` = x, z, largura, altura).

As imagens em `docs/img/` não vão para o git (são renders de modelos de terceiros, como os assets); elas ficam só na máquina e se refazem com os comandos acima.
