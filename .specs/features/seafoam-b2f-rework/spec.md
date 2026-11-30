# Seafoam B2F Rework Specification

**Approved**: 2026-11-30 - user: "Aprovo"

## Problem Statement

Depois de `seafoam-b2f-visuals`, o usuário jogou a B2F (2026-11-30) e pediu: sala maior, cristais bugados (flutuando ou enterrados no piso), mais elementos na caverna de gelo, um puzzle maior e mais complexo, e paredes internas menos repetitivas (mais pedras e variedade). Esta feature refaz o tamanho, o puzzle e a decoração da B2F; B3F e B4F ficam fora.

## Goals

- [ ] A B2F tem cerca de 2x o tamanho atual (36 x 24 casas de 0,9 m).
- [ ] O puzzle é de 3 câmaras em sequência, mais longo e mais complexo que o atual, e continua resolvível.
- [ ] Todo cristal e rocha espalhado fica assentado no piso.
- [ ] As paredes internas e a decoração variam em modelo, escala e rotação, com mais pedras e elementos de caverna.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| B3F e B4F | Micro features seguintes. |
| Gelo escorregadio | Feature futura já decidida. |
| Mudar escadas de ligação com outros andares, o manifesto ou spawns de outras salas | Só a B2F muda; as posições das escadas dentro da B2F podem mudar. |
| Assets novos de terceiros e sons novos | O usuário não pediu. |
| Textos novos | Só visual e puzzle. |

---

## Assumptions & Open Questions

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --------------------- | -------------- | --------- | ---------- |
| Tamanho | 36 x 24 casas (32,4 x 21,6 m), centro na origem da sala | user: "Cerca de 2x (36x24 casas)" | y |
| Puzzle | 3 câmaras em sequência; cada uma tem pedras, interruptores e portões; resolver uma abre a próxima; a última leva à escada de descida; mantém as correntes e buracos de água já existentes (`sf_current_*`) | user: "3 câmaras em sequência" | y |
| Cristais bugados | A causa é altura ou escala errada do modelo no piso; o usuário viu cristais flutuando ou enterrados. A causa exata é achada na captura e escrita nas notas da tarefa | user: "Flutuando ou enterrados no piso" | y |
| Variedade das paredes | Peças `hgss/seafoam/wall_env_*`, `rock_fill`, `rock_card*` e `cave_kit/cave-rocks.glb` alternadas por semente fixa; sem peça igual em fileira longa | user: "use mais pedras e etc" | y |
| Colisões e escadas | A sala nova mantém o contrato das salas de `seafoam-floors`: a escada de subida fica a oeste, a de descida a leste; o portão de cada câmara só abre com seu interruptor | Os testes de alcance continuam valendo, reescritos para a sala nova | y |
| Posição da sala no conjunto | A B2F continua em x=168; as salas vizinhas (B3F em 224) não se sobrepõem a ela, por isso o retângulo cabe em 36 m de largura no manifesto | O manifesto fixa o retângulo de cada sala | n |
| Pedras nas câmaras | Cada pedra resolve apenas o seu buraco ou interruptor; sem pedra presa em canto que torne a sala insolúvel; o harness prova a solução por busca | Garantia de que o puzzle é resolvível | y |
| Textos novos | Nenhum | Só visual e puzzle | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Sala maior ⭐ MVP

**User Story**: Como jogador, quero uma B2F bem maior, que pareça uma caverna e não um corredor.

**Acceptance Criteria**:

1. The B2F SHALL measure 36 x 24 cells of 0.9 m, with the wall ring on every cell just outside that rectangle.
2. The manifest rectangle of the B2F SHALL match the new size, and no other Seafoam room SHALL overlap it.
3. The up stair SHALL stay on the west side and the down stair on the east side of the room.

**Independent Test**: Instanciar a sala e medir o retângulo.

---

### P1: Puzzle de 3 câmaras ⭐ MVP

**User Story**: Como jogador, quero um puzzle de pedras maior e mais complexo, que exija planejar.

**Acceptance Criteria**:

1. The B2F SHALL have three chambers in sequence, each closed by a gate that opens only when that chamber's switch is pressed by a boulder.
2. WHEN a chamber's switch flag is set, THEN its gate SHALL open and the next chamber SHALL be reachable on foot from the up stair.
3. The puzzle SHALL need at least 8 boulder pushes in total, and at least one chamber SHALL need a push in two different directions.
4. The puzzle SHALL be solvable: a search over the pushes of every chamber reaches the switch and the hole of each chamber.
5. The player SHALL NOT reach the down stair on foot while any gate is closed.
6. IF a boulder is stuck, THEN the room SHALL still let the player leave through the up stair (the boulders reset when the room is re-entered).

**Independent Test**: Busca de soluções do harness mais alcance a pé com os portões fechados e abertos.

---

### P1: Cristais assentados ⭐ MVP

**User Story**: Como jogador, quero cristais e rochas apoiados no piso, sem flutuar nem afundar.

**Acceptance Criteria**:

1. The cause of the floating or buried crystals SHALL be written in the task notes and fixed where it comes from.
2. WHEN the decoration is built, THEN the lowest point of every scattered model SHALL lie within 0.05 m of the floor height.

**Independent Test**: Medir a caixa de cada instância contra a altura do piso.

---

### P2: Paredes e decoração variadas

**User Story**: Como jogador, quero paredes e cenário com mais variedade e mais elementos.

**Acceptance Criteria**:

1. The wall ring and the inner walls SHALL mix at least four distinct kit models, and no run of more than three identical neighbouring pieces SHALL appear along a straight wall.
2. The room SHALL scatter at least 80 decoration instances (crystals, stalagmites, rocks) across the margins and the chambers' corners, none on a boulder route, a push spot, a switch, a gate, a hole or a stair.
3. The room SHALL have at least eight light sources of the cold-blue family, no shadow-casting beyond the existing budget, and keep the frame limits of `seafoam-b2f-visuals`.
4. IF ProtonScatter fails to load, THEN the room SHALL still load and the decoration SHALL be skipped.

**Independent Test**: Contar peças por modelo, instâncias e luzes; medir alturas e cobrir as células do puzzle.

---

## Edge Cases

- WHEN the player leaves the room and comes back, THEN the boulders SHALL be back at their starting cells for chambers whose switch flag is not set, and gates already opened SHALL stay open.
- IF an instance would overlap a puzzle cell, THEN it SHALL be dropped, never moved onto it.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| B2R-01 | P1: Sala maior | Specify | Pending |
| B2R-02 | P1: Puzzle de 3 câmaras | Specify | Pending |
| B2R-03 | P1: Cristais assentados | Specify | Pending |
| B2R-04 | P2: Paredes e decoração variadas | Specify | Pending |

**Coverage:** 4 total, 0 mapped to tasks, 4 unmapped

---

## Sources

- `.specs/features/seafoam-b2f-visuals/` - o visual atual da B2F
- `.specs/features/seafoam-floors/` - o puzzle, as correntes e os testes de alcance
- `scripts/world/strength_puzzle.gd` - o puzzle de pedras
- `assets/models/hgss/seafoam/`, `assets/models/cave_kit/` - peças do kit

---

## Success Criteria

- [ ] A B2F é maior, o puzzle é resolvível e mais longo, os cristais ficam no piso e as paredes variam.
- [ ] O usuário aprova a aparência e o puzzle jogando.
