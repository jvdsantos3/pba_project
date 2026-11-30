# AGENTS.md

Guia para pessoas e agentes de IA que trabalham no **Pokémon Sky Guardians**, o projeto Godot editável recuperado
do Pokémon Battle Advanced v0.6.2a. Idioma do projeto: **português (pt-BR)** para conversa, commits e docs;
identificadores de código em inglês, como no jogo. Leia tudo antes de mexer em qualquer coisa.

## O que é

Um jogo Pokémon 3D (HD-2D) em tempo real, feito com **Godot 4.7** (recuperado do pacote exportado com o GDRE
Tools; editado com o Godot 4.7.2). É um projeto de fãs, privado e sem fins comerciais.

**O jogo é só para PC.** Ignore tudo o que for de Android, toque (touch) e celular: não implemente, não teste e não
avise sobre falta de suporte. O código mobile que já existe fica como está até a gente removê-lo.

- Pasta do projeto: `C:\dev\pba_project` (fora do OneDrive de propósito; os assets são grandes).
- O jogo original e o repositório de mods ficam em `C:\Users\<usuário>\OneDrive\Documentos\sky-guardians` e são
  **somente leitura** aqui: nunca edite o `.pck` original e nunca toque nos saves reais do jogador.
- Git: repositório local, sem remoto. Os assets (`assets/`, `*.png`, `.godot/`, DLLs) não são versionados.

## Como iniciar o jogo (preview do jogo no Godot)

O Godot 4.7.2 está instalado pelo winget. O comando `godot` pode **não** estar no PATH (o winget só cria o
atalho com permissão de administrador), então use uma destas formas:

1. **Pelo editor (o jeito de sempre)**
   - Abra o editor: dê dois cliques em `tools\open_editor.cmd`, ou num terminal:
     `& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path C:\dev\pba_project -e`
   - A primeira abertura importa os assets (alguns minutos). Feche antes qualquer outra janela do Godot no mesmo
     projeto.
   - Aperte **F5** para rodar o jogo (preview). **F6** roda só a cena aberta. **F8** para.
2. **Direto no jogo, sem o editor** (mesmo executável, sem o `-e`):
   `& "<caminho do Godot_v4.7.2-stable_win64.exe>" --path C:\dev\pba_project`
3. **Sem janela / por script:** use o executável de console (`Godot_v4.7.2-stable_win64_console.exe`) com
   `--headless`. As checagens em `tools/checks/` já o localizam por `tools/checks/env.sh`.

O que aparece: splash da engine (`splash.png`) → "Ares Games presents" → tela de título (pôr do sol animado) →
menu de saves. Escolha **NOVO JOGO** num slot; dá para pular a introdução com a tecla de voltar; o jogador surge
em Pallet Town.

O jogo usa a **própria pasta de saves**, `%APPDATA%\Godot\app_userdata\PBA_dev` (definida no `project.godot`),
então os saves do jogo original nunca são lidos nem gravados. Para começar do zero, apague
`%APPDATA%\PBA_dev\save.json`. O texto de depuração no canto superior esquerdo da janela só existe quando o jogo
roda pelo editor.

## Estrutura

| Caminho | O que é |
|---|---|
| `scripts/` | GDScript (decompilado pelo GDRE; o que mudamos está listado no `RECOVERY_REPORT.md`) |
| `scenes/` | Cenas; zonas em `scenes/world/zones/`, interiores em `scenes/interiors/` |
| `data/` | Dados em JSON: `species.json`, `moves.json`, `world.json`, mapas em `data/maps/`, textos em `data/i18n/` |
| `assets/` | Sprites, modelos, áudio (fora do git). `assets/pokemon/<espécie>/pmd/` são as folhas de animação PMD; `assets/title/` a arte do título |
| `art/` | Scripts Python que geram a nossa arte (ícone, splash, fundo e logo do título). Rode com `python art/<script>.py` |
| `tools/` | `recover.sh`, `report.sh`, `apply_privacy.sh`, `open_editor.cmd` e `tools/checks/` |
| `docs/maps.md` | Como os mapas funcionam |
| `.specs/` | Specs e tarefas das features feitas com o método spec-driven |

## Idiomas

`Settings.language` (Opções → IDIOMA) escolhe entre English e Português (BR). O texto em inglês escrito nos
scripts é a chave da tradução; as traduções ficam em `data/i18n/pt_BR.json`. Acrescente linhas ali para traduzir
mais telas. Texto sem entrada continua em inglês.

## Checagens (rode antes de commitar)

No Git Bash, a partir da pasta do projeto. Feche o editor antes (ele pode travar o import).

```
bash tools/checks/run_all.sh          # todas as checagens sem janela
bash tools/checks/check_walk.sh       # com janela: menu → novo jogo → primeiro mapa (precisa de GPU)
```

Checagens individuais: `check_import.sh`, `check_scripts.sh`, `check_boot.sh`, `check_title_sky.sh`,
`check_options_fit.sh`, `check_privacy.sh`, `check_assets.sh`, `check_git.sh`.

## Regras que não podem ser quebradas

1. **Privacidade: sem analytics e sem rede nova.** Analytics, Discord, Battle/Daily Tower, presentes e a liga
   online estão desligados; a **única** conexão permitida é a troca (trade) do Cable Club. O `check_privacy.sh`
   garante isso.
2. **Nunca toque nos saves reais** (`%APPDATA%\Godot\app_userdata\Pokémon Battle Advanced\`). O projeto usa
   `PBA_dev`.
3. **Nunca commite segredos, dados pessoais nem assets de terceiros.** O `data/analytics.json` é `{}` de propósito.
4. **Nunca reintroduza referências a Patreon, Discord ou Daigan** (o estúdio é "Ares Games").
5. **Todo script que você alterar entra em `tools/corrected_scripts.txt`** (`caminho | motivo`); depois rode
   `bash tools/report.sh`. Sem isso o `check_scripts.sh` falha.
6. **Não enfraqueça uma checagem para fazê-la passar.** Corrija o código, ou pergunte.

## Notas de trabalho

- O Python 3.12 (winget) serve para os scripts de `art/` e para as verificações do skill; o Pillow está instalado.
- Ferramentas instaladas para editar: Godot 4.7.2, GDRE Tools (`gdre_tools`), `gdtoolkit` (`gdlint`, `gdformat`),
  Pixelorama e Beckett Lite (plugin MCP dentro do editor, escuta só em 127.0.0.1).
- Shell: Git Bash para os scripts; PowerShell para abrir o Godot.
