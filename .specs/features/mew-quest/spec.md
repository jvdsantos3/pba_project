# Mew Quest Specification

**Approved**: 2026-11-30 - user: "Aprovo" (spec `legendary-events`, dividida em micro features a pedido do usuário)

**Parent**: `.specs/features/legendary-events/spec.md`
**Order**: 3 de 4. **Depende de**: `legendary-birds` (harness). Independente da Cerulean Cave.

## Problem Statement

Missão pós-Liga: o Prof. Carvalho conta da noite do Mew, 3 NPCs dão pistas e o Mew (Nv 30) aparece à noite na Pallet Woods, foge uma vez e depois pode ser capturado. Contexto completo no spec pai.

## Goals

- [ ] Missão pós-Liga: o Prof. Carvalho conta da noite do Mew, 3 NPCs dão pistas e o Mew (Nv 30) aparece à noite na Pallet Woods, foge uma vez e depois pode ser capturado.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| Os outros encontros e missões da feature pai | Têm micro feature própria. |
| Tradução PT-BR dos textos novos | Os textos entram em inglês; a tradução do jogo todo é uma feature futura. |
| Mudar o Silph Co., a fuga do Mewtwo na S.S. Anne ou o Zapdos | Já funcionam; os novos só conversam com as flags deles. |

---

## Assumptions & Open Questions

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --------------------- | --------------- | --------- | ---------- |
| Mew | Missão pós-Liga com 3 pistas e encontro na Pallet Woods | user: "3 pistas e encontro na Pallet Woods (Recomendado)" | y |
| Níveis | Articuno 65 e Moltres 65 (igual ao Zapdos); Mewtwo 80; Mew 30 | FireRed usa 50/50/50/70; o jogo sobe o nível dos chefes. Mew é Nv 30 por ser o Pokémon "pequeno" da abertura, mas continua difícil de capturar (catch rate 45). | n |
| Derrota sem captura | O Pokémon não volta (flag `static_<uid>`); fugir ou perder deixa tentar de novo | Mesmo comportamento do Zapdos; no FireRed Mewtwo também não volta | y (comportamento do jogo) |
| Mew fugindo | O Mew foge uma vez antes da luta capturável | Lembra a abertura e dá o clima de "esquivo" | n |
| Pistas do Mew | 3 NPCs em locais já existentes, cada um com uma fala; o jogador as encontra em qualquer ordem | Mantém o escopo pequeno: sem item novo nem minijogo | n |
| Onde o Prof. Carvalho conta do Mew | No laboratório de Pallet, depois da Liga | O laboratório já existe | n |
| Textos novos | Em inglês, no estilo dos textos atuais | A tradução do jogo todo é outra feature | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P2: Missão do Mew

**User Story**: Como jogador que viu o Mew na abertura, quero uma missão pós-Liga que me leve a ele.

**Why P2**: Depende do pós-jogo estar funcionando e precisa de 3 NPCs de pista.

**Acceptance Criteria**:

1. WHILE `league_champion` is not set, the clue NPCs SHALL NOT mention Mew.
2. WHEN `league_champion` is set and the player talks to Prof. Carvalho in the lab, THEN he SHALL tell the player about the night of the Mew and start the quest.
3. WHEN the quest is active and the player talks to a clue NPC, THEN the NPC SHALL give a clue and the system SHALL record it once.
4. WHEN the player has all 3 clues and enters Pallet Woods at night, THEN the system SHALL spawn Mew (Lv 30) glowing as in the opening.
5. WHEN the player approaches Mew for the first time, THEN it SHALL flee and reappear in another spot in Pallet Woods.
6. WHEN the player approaches Mew again, THEN the system SHALL start a capturable battle.
7. WHEN the player defeats Mew without capturing it, THEN the system SHALL set `static_pw_mew` and SHALL NOT spawn it again.
8. WHEN the player captures Mew, THEN the system SHALL add it to the party or PC and mark it caught.
9. IF the player flees from or loses to Mew, THEN the system SHALL let it flee again to a new spot and keep it at full HP.

**Independent Test**: Setar `league_champion`, falar com o professor e com os 3 NPCs, ir à Pallet Woods à noite.

---

## Edge Cases

- IF the player has no room in the party, THEN the captured legendary SHALL go to the PC as for any capture.
- IF the player already caught the legendary (the Pokédex says caught), THEN the encounter SHALL NOT respawn.
- WHEN the player loads a save with Mew's quest half done, THEN the system SHALL keep the clues already found.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| LEG-04 | P2: Missão do Mew | Specify | Pending |

**Coverage:** 1 total, 0 mapped to tasks, 1 unmapped

---

## Sources

- [Serebii: lendários do FireRed/LeafGreen](https://serebii.net/fireredleafgreen/legendary.shtml) - locais e níveis (50/50/50/70)
- [Bulbapedia: Cerulean Cave](https://bulbapedia.bulbagarden.net/wiki/Cerulean_Cave) - acesso e andares
- `data/maps/route_10.json` (`r10_zapdos`) - molde do encontro fixo
- `scripts/story/silph_finale.gd`, `scripts/story/mewtwo_escape.gd` - história existente dos pássaros e do Mewtwo
- `docs/mapeamento_firered.md` - mapeamento do FireRed x Sky Guardians

---

## Success Criteria

- [ ] Todos os critérios acima passam nas verificações de `tasks.md`.
- [ ] Os checks do projeto (`tools/checks/run_all.sh`) continuam passando.
