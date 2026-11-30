# Recovery report

Recovered from `PokemonBattleAdvanced.pck.original-0.6.2a` with GDRE Tools v2.7.4.

## Versions

- The project was exported with Godot 4.7.1 (GDRE: "Use Godot editor version 4.7.1").
- It is opened with Godot 4.7.2, the closest stable release on winget. The minor-version mismatch is accepted.

## Export totals (from GDRE)

```
Decompiled scripts:                     553
Scripts not decompiled:                 0
Imported resources for export session:  11363
Successfully converted:                 11362
Lossy:                                  559
Rewrote metadata:                       10464
Non-importable conversions:             0
Not converted:                          0
Failed conversions:                     1
```

## Unconverted files

- `res://assets/models/kenney/arcade/prize-wheel.glb`

## Corrected scripts

- `res://scripts/tests/test_kit.gd`: new stub: the tests/ folder was not exported; makes ball_lab, move_lab and move_feel_lab parse
- `res://scripts/ui/trainer_card.gd`: added TrainerCard.BadgeSlot, which demo_end_card.gd needs
- `res://addons/discord-rpc-gd`: removed: its native library is not in the package and Discord stays off
- `res://scripts/front/splash.gd`: branding: the studio splash reads "Ares Games presents"
- `res://scripts/front/game_links.gd`: branding: Patreon and Discord links removed
- `res://scripts/front/front_end.gd`: branding: Patreon, Discord and Mystery Gift actions removed; i18n: new-game warning and load errors translated; feature: delete a saved game (confirmation, then SaveGame.delete_slot)
- `res://scripts/front/save_slots_menu.gd`: branding: Patreon, Discord and Mystery Gift entries removed; i18n: slot rows translated; feature: the Z key asks to delete the highlighted save
- `res://scripts/front/main_menu.gd`: branding: Patreon and Discord link entries removed
- `res://scripts/challenges/crowd.gd`: branding: arena banner reads @AresGames
- `res://scripts/ui/daily_share_card.gd`: branding: share card reads @aresgames and SKY GUARDIANS
- `res://scripts/front/title_screen.gd`: branding: splash logo, animated sunset (title_sky.gd); i18n: start prompt translated
- `res://scripts/ui/demo_end_card.gd`: branding: the end card reads SKY GUARDIANS
- `res://scripts/state/shared_paths.gd`: branding: the shared data folder is named SkyGuardians
- `res://scripts/front/title_sky.gd`: new: animated sunset sky, parallax clouds and flying Pokemon behind the title
- `res://scripts/i18n.gd`: new: game languages (English, Brazilian Portuguese) from data/i18n
- `res://scripts/settings.gd`: i18n: LANGUAGE setting, saved and applied at start
- `res://scripts/ui/kit/pk_option_row.gd`: i18n: option values translated and redrawn on a language change
- `res://scripts/ui/kit/pk_window.gd`: i18n: window titles translated and redrawn on a language change
- `res://scripts/ui/kit/pk_hint_bar.gd`: i18n: hint labels translated and rebuilt on a language change
- `res://scripts/ui/kit/pk_loading.gd`: i18n: loading label translated
- `res://scripts/ui/options_screen.gd`: i18n: LANGUAGE row; rows shrink to keep the window inside the 720 px screen
- `res://scripts/front/oak_welcome.gd`: i18n: the line after the player name goes through tr()
- `res://scripts/state/save_game.gd`: feature: delete_slot() removes a slot's save file
- `res://scripts/dialogue.gd`: i18n: every dialog line is translated before {PLAYER} and {RIVAL} are filled in
- `res://scripts/story/cutscene.gd`: i18n: received-item messages translated
- `res://scripts/story/story.gd`: i18n: Pallet Town story texts go through tr() (Mom, starter, rival); Mew quest events (mew_quest_start, mew_clue_1..3)
- `res://scripts/hud.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/bag_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/battle_hud.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/battle_results_log.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/cable_club/club_ui.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/controls_screen.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/ev_respec.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/forget_move_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/kit/pk_badge.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/kit/pk_filter_pill.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/kit/pk_header_bar.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/kit/pk_room_chip.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/kit/pk_search_field.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/kit/pk_tab_strip.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/party_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/party_row.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/pause_menu.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/pc_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/pokedex_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/promo_bars.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/shop_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/summary_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/town_map_panel.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/ui_draw.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/ui/wild_nameplate.gd`: i18n: menu texts translated (draw calls and format strings go through the translation server)
- `res://scripts/world/item_pickup.gd`: hidden items show a twinkling star so they can be found (and the pick-up prompt works)
- `res://scripts/progression.gd`: EXP rate and Lucky Egg applied to Pokemon EXP; add_caught_mon() holds the party/PC placement of a capture
- `res://scripts/combat/combatant.gd`: EXP rate applied to EVs
- `res://scripts/battle.gd`: EXP rate applied to trainer EXP and prize money
- `res://scripts/game.gd`: debug jump points for the legendary encounters (Articuno, Moltres, Mewtwo); Seafoam B4F and Boulder Hall jump points
- `res://scripts/story/finale_terrain.gd`: psychic arena terrain for Mewtwo
- `res://scripts/world/mew_hunt.gd`: new: the Mew hunt of the Pallet Woods (feature mew-quest)
- `res://scripts/interiors/sea_current.gd`: new: sea current of the Seafoam floors (feature seafoam-floors)
- `res://scripts/interiors/sea_current.gd.uid`: new: uid of sea_current.gd
- `res://scripts/interiors/b2f_decor.gd`: new: ProtonScatter decoration of the Seafoam B2F (feature seafoam-b2f-visuals)

<!-- manual sections -->

## How to run

1. Open `C:\dev\pba_project` in Godot 4.7.2 (`godot --path C:\dev\pba_project -e`). The first open imports the assets.
2. Press F5. The title screen appears, then the menu; choose NEW GAME, skip the intro with the back key and the player appears in front of the house in Pallet Town (`res://scenes/world/overworld.tscn`).
3. The project saves to its own folder, `%APPDATA%\Godot\app_userdata\PBA_dev\`. The real game's save folder is never touched.
4. Automated version of these steps: `bash tools/checks/check_walk.sh` (windowed, writes screenshots).
5. Sprite viewer: open `tools/sprite_viewer.tscn` and press F6; pick a species, then press Idle or Attack.
6. All headless checks: `bash tools/checks/run_all.sh`.
