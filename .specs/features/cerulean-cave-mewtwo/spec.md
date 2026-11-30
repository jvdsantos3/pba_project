# Cerulean Cave and Mewtwo Specification

**Approved**: 2026-11-30 - user: "Aprovo" (spec `legendary-events`, dividida em micro features a pedido do usuário)

**Parent**: `.specs/features/legendary-events/spec.md`
**Order**: 2 de 4. **Depende de**: `legendary-birds` (o harness `tools/checks/legendary_harness.gd` nasce lá).

## Problem Statement

Uma Cerulean Cave nova, de 3 andares, abre depois da Liga e guarda o Mewtwo (Nv 80), capturável. Contexto completo no spec pai.

## Goals

- [ ] Uma Cerulean Cave nova, de 3 andares, abre depois da Liga e guarda o Mewtwo (Nv 80), capturável.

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
| Locais | Articuno no Seafoam, Moltres no Vulcão de Cinnabar, Mewtwo numa Cerulean Cave nova | user: "Seafoam, Vulcão e Cerulean Cave nova (Recomendado)" | y |
| Gatilhos | Articuno e Moltres após `silph_finale_won`; Mewtwo após `league_champion` | user: "Pássaros após o Silph Co.; Mewtwo após a Liga (Recomendado)" | y |
| Formato | Chefes temáticos no molde do Zapdos | user: "Chefes com tema, no molde do Zapdos (Recomendado)" | y |
| Cerulean Cave | Liga vencida abre o guarda em Cerulean City; 3 andares (1F, 2F, B1F) | user: "Liga vencida, 3 andares, guarda em Cerulean (Recomendado)" | y |
| Níveis | Articuno 65 e Moltres 65 (igual ao Zapdos); Mewtwo 80; Mew 30 | FireRed usa 50/50/50/70; o jogo sobe o nível dos chefes. Mew é Nv 30 por ser o Pokémon "pequeno" da abertura, mas continua difícil de capturar (catch rate 45). | n |
| Derrota sem captura | O Pokémon não volta (flag `static_<uid>`); fugir ou perder deixa tentar de novo | Mesmo comportamento do Zapdos; no FireRed Mewtwo também não volta | y (comportamento do jogo) |
| Textos novos | Em inglês, no estilo dos textos atuais | A tradução do jogo todo é outra feature | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Cerulean Cave e Mewtwo ⭐ MVP

**User Story**: Como campeão da Liga, quero entrar na Cerulean Cave e capturar o Mewtwo.

**Why P1**: É o encontro mais famoso do pós-jogo.

**Acceptance Criteria**:

1. WHILE `league_champion` is not set, the guard in Cerulean City SHALL block the cave entrance and say it is closed.
2. WHEN `league_champion` is set, THEN the guard SHALL let the player through and the cave door SHALL lead to the cave 1F.
3. The Cerulean Cave SHALL have 3 floors (1F, 2F, B1F) connected by stairs, each reachable on foot from the previous one.
4. WHEN the player reaches B1F, THEN the system SHALL place Mewtwo (Lv 80) alone in a psychic arena.
5. WHEN the player defeats Mewtwo without capturing it, THEN the system SHALL set `static_cc_mewtwo` and SHALL NOT spawn it again.
6. WHEN the player captures Mewtwo, THEN the system SHALL add it to the party or PC and mark it caught.
7. IF the player flees from or loses to Mewtwo, THEN the system SHALL keep it in place at full HP.
8. The Cerulean Cave SHALL have wild Pokémon encounter tables and no trainers.
9. WHEN the player leaves the cave, THEN the system SHALL return them to Cerulean City.

**Independent Test**: Setar `league_champion`, falar com o guarda, descer até a B1F e lutar com o Mewtwo.

---

## Edge Cases

- IF the player has no room in the party, THEN the captured legendary SHALL go to the PC as for any capture.
- IF the player already caught the legendary (the Pokédex says caught), THEN the encounter SHALL NOT respawn.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| LEG-03 | P1: Cerulean Cave e Mewtwo | Specify | Pending |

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
