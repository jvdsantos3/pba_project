# Seafoam B2F Visuals Design

**Spec**: `.specs/features/seafoam-b2f-visuals/spec.md`

## Architecture Overview

Só o visual da `SeafoamB2F.tscn` muda. O puzzle (`StrengthPuzzleA/B`), as escadas, os marcadores e as colisões da sala ficam como estão; os testes de `seafoam-floors` provam isso.

| Peça | Onde mora | Uso |
| ---- | --------- | --- |
| Peças de parede | `assets/models/hgss/seafoam/wall_env_*` (`_hi` = camada alta de trás), `rock_fill`, via `scripts/interiors/prop_model.gd` | Anel em volta da sala, parede interna e pilares. As salas originais (`SeafoamEast`) usam as mesmas. |
| Nome da peça | `wall_env_<lados expostos>` com as letras `n`, `s`, `e`, `w` (ex.: `wall_env_s` é uma parede de norte, aberta para o sul; `wall_env_ew` é uma parede vista dos dois lados; `wall_env_nsew` é um pilar isolado) | O gerador escolhe a peça pelos vizinhos de cada célula. |
| Cristais e rochas | `assets/models/cave_kit/cave-crystals.glb`, `cave-rocks.glb`, `hgss/seafoam/rock_card*` | Pilares e decoração. |
| Espalhar objetos | add-on ProtonScatter (`addons/proton_scatter`, MIT) | Cristais e estalagmites nas margens, com formas negativas nas rotas do puzzle. |
| Névoa baixa | `scripts/interiors/floor_mist.gd` | Camada de névoa sobre o piso. |
| Luz | `OmniLight3D` azuladas, como as lâmpadas das outras salas do Seafoam | Luz azulada. |
| Gotejamento | `CPUParticles3D` leves perto das paredes | Efeito de goteira. |

## Components

### Diagnóstico do recorte preto

Antes de mexer na parede: capturar a B2F com o jogo, ligar o modo `unshaded` e depois `wireframe` do Beckett e comparar com a SeafoamEast. A causa provável é uma de duas: a sombra projetada pela parede interna alta (caixa de 2,2 m) ou a parede da sala `Room` pintada de preto aparecendo no recorte. A correção fica na cena ou no script que causou, e a causa vai para as notas da tarefa.

### Anel de paredes (gerador)

`tools/gen_b2f_walls.py` escreve na `SeafoamB2F.tscn`, dentro de um nó `WallRing`, as peças das duas camadas fora do retângulo da sala (24 x 16 casas de 0,9 m, centro em (0,0)): a camada de dentro é `wall_env_<lados>` e a de trás é `wall_env_<lados>_hi`; os cantos usam as variantes `_se`/`_sw`/`_ne`/`_nw`. Nenhuma peça colide (a `Room` já fecha a sala); os blocos invisíveis de colisão da parede interna e dos pilares ficam como estão.

### Parede interna e pilares

A coluna 11 (menos a linha 8, o portão) vira peças `wall_env_ew` com `_hi` nos topos; os 9 pilares viram peças `wall_env_nsew` (pilar isolado) ou a variante pelo vizinho nos agrupamentos. As caixas azuis `IceWall*` e `IcePillar*` perdem a malha visível e ficam como blocos de colisão invisíveis (`visible = false`), como as salas originais fazem.

### Decoração

Um nó `Decor` agrupa tudo o que é decoração: `ProtonScatter` com um `ScatterItem` de cristais e outro de estalagmites, um `ScatterShape` de caixa por margem e `ScatterShape` negativos sobre as rotas das pedras, os pontos de empurrar, as escadas e o corredor do portão. Se `Decor` for removido, a sala continua completa.

### Atmosfera

`FloorMist` (névoa baixa), duas `OmniLight3D` azuladas, cristais com material emissivo e um `OmniLight3D` pequeno, e quatro `CPUParticles3D` de goteira perto das paredes. Tudo dentro de `Decor`.

## Testing approach

Casos novos em `tools/checks/seafoam_harness.gd` (`SEA ok <caso>`): anel completo por contagem de células, parede interna e pilares do kit, ausência de caixas lisas visíveis, `Decor` removível, decoração fora das células do puzzle, número mínimo de instâncias, nós de atmosfera, add-on instalado. A medida do recorte preto é uma caminhada em `legendary_walk_harness.gd`: 5 capturas, fração de pixels pretos puros num círculo em volta do jogador. Os casos de puzzle e alcance de `seafoam-floors` rodam sem mudar.
