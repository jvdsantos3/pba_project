# Seafoam B2F Visuals Specification

**Approved**: 2026-11-30 - user: "Aprovo"

## Problem Statement

A B2F do Seafoam (Boulder Hall) funciona, mas está crua: não tem paredes (só um fundo preto), aparece um recorte preto estranho no piso e, fora as pedras, os buracos e as escadas, o resto são quadrados azuis lisos (a parede de gelo e os pilares). As outras salas do Seafoam são cercadas por dezenas de peças do kit `hgss/seafoam`. Esta feature refaz só o visual da B2F, sem mexer no puzzle nem nas colisões. Print do problema: o usuário, 2026-11-30.

## Goals

- [ ] A B2F tem paredes de gelo em todo o contorno e em volta da parede interna, com o kit do Seafoam.
- [ ] O recorte preto no piso é diagnosticado e corrigido.
- [ ] A parede de gelo e os pilares deixam de ser caixas e viram modelos.
- [ ] A sala ganha decoração (cristais, estalagmites), luz azulada, névoa baixa e gotejamento.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| B3F e B4F | O usuário pediu "só o B2F"; viram micro features seguintes. |
| Mudar o puzzle, as colisões, os spawns ou as escadas da B2F | Só o visual. Os testes do puzzle continuam valendo como estão. |
| Assets de terceiros novos (Kenney, OpenGameArt etc.) | O usuário escolheu o que o projeto tem mais o ProtonScatter. |
| Música e sons novos | Fora do pedido. |
| Gelo escorregadio | Feature futura. |

---

## Assumptions & Open Questions

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --------------------- | -------------- | --------- | ---------- |
| Material | Kit `hgss/seafoam`, `cave_kit` e o add-on ProtonScatter | user: "Projeto mais ProtonScatter" | y |
| Nível | Paredes, pilares, cristais, luz azulada, mais gotejamento, névoa baixa no piso e cristais que brilham | user: "Um pouco acima" | y |
| ProtonScatter | Instalado em `addons/proton_scatter` (MIT, com a licença), baixado do repositório oficial; vai para o git do projeto | O jogo não faz download em execução; só o desenvolvimento usa a rede uma vez | n |
| Recorte preto | A causa é achada por captura de tela e modos de depuração do Beckett antes de corrigir; a hipótese é sombra da parede alta ou sobra de parede preta da sala | Ainda não sabemos | n |
| Onde cabem as peças | O anel de paredes fica logo fora do retângulo da sala (duas casas de espessura), para não mexer na grade do puzzle nem nas colisões; a parede interna usa a coluna 11, com o portão na linha 8 | O puzzle já usa essa grade; o anel de fora só aparece por trás das paredes da sala | y |
| Decoração só nas margens | Cristais e estalagmites ficam fora das casas de rota das pedras, dos pontos de empurrar, das escadas e do corredor do portão | Não pode atrapalhar o puzzle | y |
| Medida do recorte | Em 5 pontos de câmera, menos de 3% dos pixels do piso, num círculo de 3 m em volta do jogador, ficam pretos puros | Critério mensurável para "sem recorte preto" | n |
| Textos novos | Nenhum | Só visual | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Paredes e parede de gelo ⭐ MVP

**User Story**: Como jogador, quero ver paredes de gelo em volta da B2F e na parede que divide a sala, em vez de um fundo preto e quadrados azuis.

**Why P1**: É a queixa principal.

**Acceptance Criteria**:

1. The B2F SHALL have a ring of wall pieces from the `hgss/seafoam` kit, two cells thick, on every cell just outside the room rectangle (24 x 16 cells), with no gap on any side.
2. The inner ice wall (column 11) SHALL be built from kit wall pieces on every cell except the gate cell, and SHALL NOT contain any flat colored box.
3. The B2F SHALL contain no flat colored box prop (`prop.gd` box) other than invisible collision helpers.
4. The collisions of the room SHALL stay the same: the puzzle and reachability checks of `seafoam-floors` SHALL keep passing.
5. The nine pillars SHALL be rock or crystal models placed on the same grid cells as today.

**Independent Test**: Contar peças nas casas de borda e andar pela sala.

---

### P1: Piso sem recorte preto ⭐ MVP

**User Story**: Como jogador, quero um piso contínuo, sem uma mancha preta de borda dura.

**Why P1**: O piso é a parte que já estava boa e foi estragada pelo recorte.

**Acceptance Criteria**:

1. The B2F floor SHALL be one continuous material: the Room SHALL NOT draw the dark floor band texture.
2. WHEN the player stands at any of five test positions in the B2F, THEN fewer than 3% of the pixels within 3 m around the player SHALL be pure black.
3. The cause of the black cutout SHALL be written in the task notes, and the fix SHALL be in the scene or script that caused it.

**Independent Test**: Capturas do jogo nos 5 pontos, medidas por script.

---

### P2: Decoração e atmosfera

**User Story**: Como jogador, quero que a B2F pareça uma caverna de gelo viva.

**Why P2**: Melhora muito, mas o jogo funciona sem isso.

**Acceptance Criteria**:

1. The ProtonScatter add-on SHALL be installed in `addons/proton_scatter` with its MIT license and enabled in the project.
2. The B2F SHALL scatter at least 12 ice crystals or stalagmites with ProtonScatter in the margins of the room.
3. Every scattered instance SHALL lie outside the cells of the boulder routes, the push spots, the stairs and the gate corridor.
4. The B2F SHALL have a blue light, a low floor mist, glowing crystals and a dripping effect near the walls.
5. WHILE the player walks the B2F, the frame time of the room SHALL stay within the budget of the other Seafoam rooms (no more than 30% above the B2F before this feature, measured in the headless harness).

**Independent Test**: Contar instâncias e ver a sala.

---

## Edge Cases

- IF ProtonScatter fails to load, THEN the B2F SHALL still load and the scatter nodes SHALL be skipped without errors in the log.
- IF a scattered instance would overlap a puzzle cell, THEN it SHALL be dropped, never moved onto a route.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| B2V-01 | P1: Paredes e parede de gelo | Specify | Pending |
| B2V-02 | P1: Piso sem recorte preto | Specify | Pending |
| B2V-03 | P2: Decoração e atmosfera | Specify | Pending |

**Coverage:** 3 total, 0 mapped to tasks, 3 unmapped

---

## Sources

- [ProtonScatter](https://www.github.com/HungryProton/scatter) - add-on de espalhar objetos (MIT)
- `scenes/interiors/seafoam/SeafoamEast.tscn` - como as salas do Seafoam usam as peças `wall_env_*`
- `assets/models/hgss/seafoam/`, `assets/models/cave_kit/` - peças disponíveis
- `.specs/features/seafoam-floors/` - o puzzle e as colisões que não podem mudar

---

## Success Criteria

- [ ] A B2F tem paredes, piso contínuo e decoração, e os testes do puzzle continuam verdes.
- [ ] O usuário aprova a aparência jogando.
