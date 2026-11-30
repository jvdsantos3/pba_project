@echo off
rem Opens the reconstructed project in the Godot editor (4.7.2 installed by winget).
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*") do for %%F in ("%%D\Godot_v*_win64.exe") do start "" "%%F" --path "%~dp0.." -e
