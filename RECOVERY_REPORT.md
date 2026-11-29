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

<!-- manual sections -->

