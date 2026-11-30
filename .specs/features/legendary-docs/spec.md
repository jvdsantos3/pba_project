# Legendary Docs Specification

**Approved**: 2026-11-30 - user: "Aprovo" (spec `legendary-events`, dividida em micro features a pedido do usuário)

**Parent**: `.specs/features/legendary-events/spec.md`
**Order**: 4 de 4. **Depende de**: as outras três micro features.

## Problem Statement

Registrar os scripts mudados, ligar o check novo ao `run_all.sh` e atualizar `docs/mapeamento_firered.md` quando os encontros estiverem prontos. Contexto completo no spec pai.

## Goals

- [ ] Registrar os scripts mudados, ligar o check novo ao `run_all.sh` e atualizar `docs/mapeamento_firered.md` quando os encontros estiverem prontos.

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
| Escopo | Só registro e documentação | Fecha a feature pai | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P2: Mapeamento FireRed x Sky Guardians

**User Story**: Como designer do jogo, quero um documento que diga o que falta do FireRed.

**Why P2**: Já está escrito; a feature só o mantém atualizado.

**Acceptance Criteria**:

1. The file `docs/mapeamento_firered.md` SHALL exist and SHALL list the five legendaries with FireRed status and Sky Guardians status.
2. WHEN a legendary encounter of this feature ships, THEN the document SHALL show it as "Já feito".

**Independent Test**: Ler o documento.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| LEG-05 | P2: Mapeamento | Specify | Pending |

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
