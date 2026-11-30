# Legendary Birds Specification

**Approved**: 2026-11-30 - user: "Aprovo" (spec `legendary-events`, dividida em micro features a pedido do usuário)

**Parent**: `.specs/features/legendary-events/spec.md`
**Order**: 1 de 4. **Depende de**: nenhuma.

## Problem Statement

Articuno (Seafoam) e Moltres (vulcão de Cinnabar) viram encontros fixos capturáveis depois do Silph Co., no molde do Zapdos. Também cria o harness de teste que as outras micro features usam. Contexto completo no spec pai.

## Goals

- [ ] Articuno (Seafoam) e Moltres (vulcão de Cinnabar) viram encontros fixos capturáveis depois do Silph Co., no molde do Zapdos. Também cria o harness de teste que as outras micro features usam.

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
| Níveis | Articuno 65 e Moltres 65 (igual ao Zapdos); Mewtwo 80; Mew 30 | FireRed usa 50/50/50/70; o jogo sobe o nível dos chefes. Mew é Nv 30 por ser o Pokémon "pequeno" da abertura, mas continua difícil de capturar (catch rate 45). | n |
| Derrota sem captura | O Pokémon não volta (flag `static_<uid>`); fugir ou perder deixa tentar de novo | Mesmo comportamento do Zapdos; no FireRed Mewtwo também não volta | y (comportamento do jogo) |
| Apoio dos chefes | Articuno com 2 Dewgong, Moltres com 2 Magmar, Mewtwo sem apoio, Mew sem apoio | Mesmo molde do Zapdos (2 Magneton); Mewtwo e Mew lutam sozinhos para não virar luta de 3 | n |
| Textos novos | Em inglês, no estilo dos textos atuais | A tradução do jogo todo é outra feature | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Articuno no Seafoam ⭐ MVP

**User Story**: Como jogador, quero encontrar e capturar o Articuno no Seafoam Islands depois do Silph Co., para ter o pássaro de gelo como no FireRed.

**Why P1**: É o encontro mais simples (interior e arena de gelo já existem) e valida o molde dos outros.

**Acceptance Criteria**:

1. WHILE the flag `silph_finale_won` is not set, the system SHALL NOT spawn Articuno in Seafoam Islands.
2. WHEN `silph_finale_won` is set and the player enters the Seafoam lake room, THEN the system SHALL place Articuno (Lv 65) in an ice arena with 2 Dewgong as support.
3. WHEN the player defeats Articuno without capturing it, THEN the system SHALL set the flag `static_sf_articuno` and SHALL NOT spawn it again.
4. WHEN the player captures Articuno, THEN the system SHALL add it to the party or PC and mark it caught in the Pokédex.
5. IF the player flees from or loses to Articuno, THEN the system SHALL keep it in place at full HP for another attempt.

**Independent Test**: Setar `silph_finale_won`, entrar na sala do lago do Seafoam e lutar com o Articuno.

---


### P1: Moltres no Vulcão de Cinnabar ⭐ MVP

**User Story**: Como jogador, quero encontrar e capturar o Moltres no vulcão de Cinnabar, que faz o papel do Mt. Ember.

**Why P1**: Fecha os três pássaros.

**Acceptance Criteria**:

1. WHILE `silph_finale_won` is not set, the system SHALL NOT spawn Moltres in the Cinnabar volcano.
2. WHEN `silph_finale_won` is set and the player enters the volcano lava room, THEN the system SHALL place Moltres (Lv 65) in a fire arena with 2 Magmar as support.
3. WHEN the player defeats Moltres without capturing it, THEN the system SHALL set `static_vc_moltres` and SHALL NOT spawn it again.
4. WHEN the player captures Moltres, THEN the system SHALL add it to the party or PC and mark it caught.
5. IF the player flees from or loses to Moltres, THEN the system SHALL keep it in place at full HP.

**Independent Test**: Idem ao Articuno, na sala da lava.

---

## Edge Cases

- IF the player has no room in the party, THEN the captured legendary SHALL go to the PC as for any capture.
- IF the save was made before this feature and `league_champion` or `silph_finale_won` is already set, THEN the encounters SHALL be available without extra steps.
- IF the player already caught the legendary (the Pokédex says caught), THEN the encounter SHALL NOT respawn.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| LEG-01 | P1: Articuno no Seafoam | Specify | Pending |
| LEG-02 | P1: Moltres no Vulcão | Specify | Pending |

**Coverage:** 2 total, 0 mapped to tasks, 2 unmapped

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
