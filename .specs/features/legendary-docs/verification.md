# Legendary docs verification

**Verdict**: FAIL
**Proofs**: `proofs.md` at acc5fdde
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `legendary_harness.gd` `doc_lists_legendaries` | yes after fix (9b147953): each of the five rows must contain the exact done wording; "Ainda nao feito" no longer passes |
| C2 | `legendary_harness.gd` `doc_missing_count_matches_tables` | yes (added in round 2, judged by the author: counts, from the encounter tables, how many of the six are in none and requires that number in the section 3 title) |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| C1's test accepts a row that says the encounter is not done | `legendary_harness.gd:656` - `row.findn("feito") < 0`; "Ainda não feito" and "Não feito" contain "feito" and pass; only "(não) obtido" is rejected, which no row uses | assert the row contains `Já feito` (AC 2's wording) and, for the SG column, not `não feito` | 9b147953 - exact done wording asserted |
| Section 3 count "6 de 151" lists Wigglytuff as undelivered, but it is obtainable | `data/encounters/cerulean_cave.json:15` - Wigglytuff rare slot, wired in `CeruleanCave1F/2F/B1F.tscn` (`encounter_table`, commit f2041c9f); the doc lists Wigglytuff among the 6 | recount against the repo and fix the list and the number (5 if only Wigglytuff changed; `_mods/docs/pokemon_disponiveis.md`, the doc's source, is not in the repo so the other five could not be recounted); no test holds the count | 9b147953 - Wigglytuff counted as obtainable; the document says 5 of 151 |
| The count and the section 3 list have no test | `_doc` reads only the five rows of section 1 | add an assertion of the number and names in section 3 once recounted | 9b147953 - case doc_missing_count_matches_tables (C2) |

Claims checked against the repo and holding: Articuno `Static_sf_articuno` Lv65, `silph_finale_won`, ice, 2 Dewgong adds (`SeafoamLake.tscn:3365-3393`); Moltres `Static_vc_moltres` Lv65, `silph_finale_won`, fire, 2 Magmar adds (`VolcanoLava.tscn:1367-1395`); Mewtwo `Static_cc_mewtwo` Lv80, `league_champion`, psychic (`CeruleanCaveB1F.tscn:74-83`); Mew `mew_hunt.gd` level 30, night only, needs `mew_quest_started`. `run_all.sh` and `corrected_scripts.txt` diffs match the feature's description.
