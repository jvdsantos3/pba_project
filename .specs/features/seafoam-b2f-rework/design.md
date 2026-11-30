# Seafoam B2F Rework Design

**Spec**: `.specs/features/seafoam-b2f-rework/spec.md`

## Architecture Overview

A B2F passa de 24 x 16 para 36 x 24 casas de 0,9 m (origem do puzzle em (-16.2, -10.8)). Três câmaras lado a lado, de oeste para leste, separadas por paredes internas de kit com um portão cada. Cada câmara é um nó `strength_puzzle.gd` com a sua grade, pedras, interruptor, barreira (o portão) e buraco; todas as grades têm o tamanho da sala. As correntes `sf_current_*` das outras salas continuam ligadas aos buracos das câmaras 2 e 3; o buraco da câmara 1 usa um flag novo `sf_b2f_hole_1`, sem efeito fora da sala.

| Peça | Onde mora | Uso |
| ---- | --------- | --- |
| Gerador do anel | `tools/gen_b2f_walls.py` (colunas, linhas e paredes internas viram parâmetros) | Anel de duas casas, paredes internas das câmaras e pilares |
| Puzzle | `scripts/world/strength_puzzle.gd` (sem mudar) | Uma instância por câmara |
| Solucionador | `tools/checks/seafoam_harness.gd` | Busca por empurrões sobre o nó real de cada câmara |
| Cristais assentados | cenas geradas `scenes/interiors/decor/*.tscn` | Cada cena traz o modelo com a base em y=0 (caixa medida), usada como fonte do ProtonScatter |
| Decoração | `scripts/interiors/b2f_decor.gd` | Margens e cantos das câmaras; formas negativas geradas das células do puzzle |
| Variedade | semente fixa no gerador | Modelos alternados do kit |

## Components

### Causa dos cristais

O `cave-crystals.glb` provavelmente tem a origem no centro do modelo, não na base; o ProtonScatter põe a origem em y=0, então o modelo fica meio enterrado (ou flutuando, quando a escala muda). A tarefa mede a caixa do modelo, escreve a causa real e gera cenas com o deslocamento certo. O teste mede a altura mínima de cada instância.

### Sala e anel

`gen_b2f_walls.py` recebe COLS=36, ROWS=24. Divisórias nas colunas 11 e 23, com um portão por câmara. `Room`, os blocos invisíveis de borda e o manifesto crescem junto. As salas vizinhas ficam a 56 m de espaçamento; a B2F de 32,4 m cabe, e um caso confere a ausência de sobreposição.

### Câmaras

Câmara 1 (colunas 0-10): uma pedra, interruptor que exige empurrar em duas direções, buraco com `sf_b2f_hole_1`. Câmara 2 (colunas 12-22): duas pedras, uma libera o caminho da outra; buraco com `sf_current_1`. Câmara 3 (colunas 24-34): três pedras, interruptor e buraco com `sf_current_2`. Os layouts exatos são desenhados e provados pelo solucionador; somam ao menos 8 empurrões.

### Solucionador

Busca em largura sobre estados (região alcançável do jogador, pedras), com o jogador andando livre e empurrando uma pedra por passo, pelas regras de `can_move` do puzzle. Prova que o interruptor e o buraco de cada câmara são alcançáveis e conta o mínimo de empurrões.

### Variedade e decoração

O anel e as paredes internas escolhem entre `wall_env_*`, `rock_fill`, `rock_card*` e peças de `cave-rocks.glb` por semente fixa; uma passada final troca peças para que nenhuma fileira reta tenha mais de 3 iguais. O `b2f_decor.gd` passa a ter ao menos 80 instâncias, usa as cenas assentadas e luzes azuis extras (8 ou mais, sem sombra).

## Testing approach

Casos novos em `tools/checks/seafoam_harness.gd` (`SEA ok <caso>`): tamanho e anel, manifesto sem sobreposição, escadas, portões, alcance, contagem de empurrões, solução por busca, escada de descida fechada, reset na reentrada, altura dos cristais, variedade e decoração fora das células, luzes e orçamento. A caminhada de captura (`b2f_look_harness`) mostra a sala ao usuário. Os casos de `seafoam-b2f-visuals` que dependem do tamanho antigo são reescritos para a sala nova, sem enfraquecer.
