# Project Reconstruction Specification

**Approved**: 2026-11-29 - user: "Pode instalar e aprovo a spec"

## Problem Statement

O Pokémon Battle Advanced v0.6.2a existe só como jogo exportado (`.exe` + `.pck`); o projeto Godot original foi perdido. Hoje só dá para alterar o jogo por `patch/` sobre o `.pck`, sem ver sprites, animações PMD, VFX e cenas no editor. Precisamos de um projeto Godot editável, recuperado do `.pck`, para modificar o jogo e visualizar o conteúdo na engine.

## Goals

- [ ] Um projeto Godot recuperado de `PokemonBattleAdvanced.pck.original-0.6.2a` em `C:\dev\pba_project`, aberto no Godot 4.7.2 sem erros de import nem de script.
- [ ] Sprites, animações PMD e VFX de ataques visíveis no editor, a partir de PNGs reais.
- [ ] O jogo roda pelo F5 do editor do menu inicial até o mapa, sem tocar nos saves reais.
- [ ] Analytics, Discord e rede (exceto a troca do Cable Club) desligados no projeto reconstruído.

## Out of Scope

| Feature | Reason |
| ------- | ------ |
| Exportar `.pck` ou `.exe` novo a partir do projeto | Critério de pronto escolhido é abrir e rodar no editor; exportação é feature futura. |
| Criar Pokémon, mapas, ataques, NPCs ou animações novos | Esta feature só entrega a base editável. |
| Alterar o repositório `sky-guardians` (`patch/`, `decompiled/`, `tools/`) | O repositório de mods continua como está. |
| Commit dos assets (imagens, modelos, áudio) | Têm direitos de terceiros; ficam fora do git. |
| Push para qualquer remoto | Repositório do projeto é local. |

---

## Assumptions & Open Questions

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --------------------- | -------------- | --------- | ---------- |
| Pasta do projeto | `C:\dev\pba_project` | Fora do OneDrive e do repositório de mods | y |
| Critério de pronto | Abre e roda no editor (F5 do menu ao mapa) | Escolha do usuário | y |
| Git do projeto | Repositório local separado, assets no `.gitignore`, sem push | Escolha do usuário | y |
| Privacidade | Reaplicar analytics/Discord/rede desligados, exceto troca no Cable Club | Escolha do usuário; mesma regra do `AGENTS.md` | y |
| Versão do editor | Godot 4.7.2 (jogo é 4.7.1) | Versão estável mais próxima disponível no winget | n |
| Scripts | Usa os `.gd` decompilados pelo GDRE; onde falharem, corrige comparando com `_mods/decompiled/` | Decompilação pode deixar erros pontuais | n |
| Saves | O F5 roda com `SaveGame.enabled = false` ou perfil de usuário separado | Regra 5 do `AGENTS.md` | y |

**Open questions:** none - all resolved or logged above.

---

## User Stories

### P1: Recuperar o projeto do .pck ⭐ MVP

**User Story**: As a modder, I want the game's project recovered from the original `.pck` so that I have its scenes, scripts and assets as editable files.

**Why P1**: Sem o projeto recuperado nada mais é possível.

**Acceptance Criteria**:

1. WHEN the recovery runs on `PokemonBattleAdvanced.pck.original-0.6.2a` THEN the system SHALL write a Godot project with a `project.godot` to `C:\dev\pba_project`.
2. The system SHALL leave `PokemonBattleAdvanced.pck.original-0.6.2a` and the `sky-guardians` repository unchanged.
3. WHEN the recovery finishes THEN the system SHALL have `assets/pokemon/<species>/overworld.png` for 153 folders and `pmd/anims.json` for 152 of them, the only one without it being `egg`, as in the original package. (Corrected 2026-11-29, approved by the user.)
4. IF the recovery reports files it could not convert THEN the system SHALL list them in a file in the project root named `RECOVERY_REPORT.md`.

**Independent Test**: Contar `assets/pokemon/*/overworld.png` (153) e checar que `project.godot` existe.

---

### P1: Abrir no editor sem erros ⭐ MVP

**User Story**: As a modder, I want to open the project in Godot 4.7.2 without errors so that I can edit it.

**Why P1**: Um projeto que não abre não serve.

**Acceptance Criteria**:

1. WHEN Godot 4.7.2 opens the project headless and imports it THEN the system SHALL exit with code 0 and zero import errors.
2. WHEN the scripts are parsed THEN the system SHALL report zero script parse errors.
3. IF a recovered script fails to parse THEN the system SHALL replace it with a corrected version and list it in `RECOVERY_REPORT.md`.

**Independent Test**: `godot --headless --path C:\dev\pba_project --import` e `--check-only` sobre os scripts.

---

### P1: Ver sprites, animações e VFX no editor ⭐ MVP

**User Story**: As a modder, I want to see Pokémon sprites, PMD animations and attack VFX in the editor so that I can plan changes to them.

**Why P1**: É o objetivo declarado do pedido.

**Acceptance Criteria**:

1. The system SHALL provide `assets/pokemon/<species>/pmd/*-Anim.png` as readable PNG images for the 152 species that have `pmd/`.
2. The system SHALL provide `assets/vfx/pmd/` with 180 files and `assets/vfx/moves/` as readable PNG images with their `.json` files.
3. WHEN a user opens assets/pokemon/pikachu/pmd/Idle-Anim.png (path, not a screen capture) in the editor THEN the system SHALL show the sprite sheet image.
4. The system SHALL include a scene `tools/sprite_viewer.tscn` that WHEN run THEN plays the `Idle` and `Attack` animations of a chosen species using `pmd/anims.json`.

**Independent Test**: Abrir a cena do visualizador, escolher `pikachu` e ver `Idle` e `Attack` animando.

---

### P1: Rodar o jogo no editor ⭐ MVP

**User Story**: As a modder, I want to run the game from the editor so that I can test changes.

**Why P1**: Confirma que a reconstrução está funcional.

**Acceptance Criteria**:

1. WHEN the user presses F5 THEN the system SHALL load the main menu with no script errors in the output.
2. WHEN the user starts a game from the main menu THEN the system SHALL reach the first overworld map.
3. WHILE the game runs from the editor the system SHALL NOT read or write `%APPDATA%\Godot\app_userdata\Pokémon Battle Advanced\`.

**Independent Test**: F5, iniciar jogo novo, chegar ao mapa; conferir que a pasta de saves não mudou.

---

### P2: Privacidade e git

**User Story**: As the project owner, I want analytics, Discord and network disabled and the project versioned locally so that nothing leaves the machine and changes are tracked.

**Why P2**: Regras do projeto; não bloqueiam abrir o editor.

**Acceptance Criteria**:

1. The system SHALL have analytics disabled, with no Mixpanel or personal endpoint URL in the project.
2. The system SHALL have Discord presence disabled.
3. WHERE the Cable Club trade is used THE system SHALL be the only feature that opens a network connection.
4. The system SHALL have a local git repository in `C:\dev\pba_project` with no remote configured.
5. The system SHALL have a `.gitignore` that excludes `assets/` and `.godot/`.

**Independent Test**: `git remote -v` vazio; `grep` por URLs de analytics sem resultados; `git status` sem assets.

---

## Edge Cases

- IF `C:\dev\pba_project` holds anything besides `.git`, `.gitignore`, `.specs` and `tools` THEN the system SHALL stop and not overwrite it. (Amended 2026-11-29, approved by the user: "Aprovo tudo, pode seguir com o recomendado".)
- IF the 4.7.2 editor reports a version mismatch with the project's 4.7.1 THEN the system SHALL record it in `RECOVERY_REPORT.md` and continue.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| -------------- | ----- | ----- | ------ |
| RECON-01 | P1: Recuperar o projeto do .pck | Design | Pending |
| RECON-02 | P1: Abrir no editor sem erros | Design | Pending |
| RECON-03 | P1: Ver sprites, animações e VFX no editor | Design | Pending |
| RECON-04 | P1: Rodar o jogo no editor | Design | Pending |
| RECON-05 | P2: Privacidade e git | - | Pending |

**Coverage:** 5 total, 0 mapped to tasks, 5 unmapped ⚠️

---

## Sources

- `AGENTS.md` - regras do projeto (privacidade, saves, assets fora do git).
- Conversa com o usuário - pasta, critério de pronto, git e privacidade.

---

## Success Criteria

- [ ] 153 pastas com sprite de mapa e 152 espécies com animações PMD visíveis no editor.
- [ ] Import e parse de scripts com zero erros.
- [ ] F5 chega do menu ao primeiro mapa sem tocar nos saves.
