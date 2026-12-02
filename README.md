# Robotická číselná misia

A 2D educational mathematics game made with **Godot 4.7**. The player guides robot RX-7 along a horizontal number line, solves integer operations, repairs ten planets, unlocks later missions, and saves progress locally.

## Run the game

1. Install Godot 4.7 (or a compatible Godot 4.x release).
2. Extract this folder.
3. In Godot Project Manager choose **Import** and select `project.godot`.
4. Open the project and press **F6** (run current scene) or **F5** (run project).
5. The main scene is `scenes/Main.tscn`.

The project uses only built-in Godot nodes and GDScript; no plugins are required. All graphics come from the team's own asset pack in `assets/` (see `assets/README_ASSETS.md`): RX-7 is an `AnimatedSprite2D` built from the frames in `assets/sprites/robot/frames/`, and panels, buttons, HUD, number line, planets and backgrounds use the textures from `assets/ui`, `assets/sprites` and `assets/backgrounds`.

## Game loop

1. Choose an unlocked planet.
2. Read the mission scenario and its learning objective.
3. Solve the displayed expression.
4. Select one of four answers. The robot's marker moves to the corresponding destination on the number line.
5. A wrong answer activates an obstacle and costs one energy heart. Three hearts are available per planet.
6. Complete five tasks to repair the planet, earn stars, and unlock the next one.
7. Progress, score, settings, completed planets, and the active task are saved in `user://roboticka_misia_save.cfg`. Choose Start Game again to continue the saved mission.

## Controls

Mouse click or touchscreen tap. Keyboard shortcuts are also available:

| Key | Action |
|---|---|
| `1`–`4` (also numpad) | Choose the answer in the corresponding slot (left to right). Each answer button shows its number. |
| `Enter` | Start / continue the game in the main menu; go to the next planet on the completion screen. |
| `Esc` | Return to the main menu from any other screen. |

Shortcuts use physical key positions, so they work on Slovak (QWERTZ) layouts without pressing Shift.

## Project structure

```text
team_7/
├── project.godot
├── scenes/
│   ├── Main.tscn              root Control (Game.gd) + Audio + Robot
│   └── Robot.tscn             RX-7: Node2D + AnimatedSprite2D
├── scripts/
│   ├── Game.gd                controller: screens, input, actions
│   ├── core/
│   │   ├── LevelData.gd       planets, tasks, answer choices
│   │   └── GameState.gd       progress, settings, rules, save/load
│   ├── audio/AudioManager.gd  UI tones + background music
│   ├── robot/Robot.gd         robot animations (walk, jump, hurt …)
│   └── ui/
│       ├── UiTheme.gd         colors, fonts, textures, 9-slice styles
│       ├── UiPainter.gd       drawing helpers + clickable buttons
│       └── screens/           Menu, LevelSelect, Game, Settings, Help, Complete
├── tests/smoke_test.gd        automated walkthrough of the game
├── assets/                    sprites, UI, backgrounds, effects (README_ASSETS.md)
├── audio/                     optional background music
└── docs/                      GDD.md, ADD.md, TDD.md
```

## Important implementation notes

- `Game.gd` only coordinates: it owns the active screen, routes input to `handle_action()`, applies answers through `GameState` and tells the robot what to animate. Each screen draws itself in `scripts/ui/screens/`.
- `GameState.gd` holds all rules (scoring, lives, stars, unlocking) and the save file; it has no nodes, so it is easy to test.
- `LevelData.gd` is the single source of truth for the ten planet scenarios, their five deterministic tasks, and which planet/background image each one uses (`art`).
- RX-7 walks to the chosen answer, hops and celebrates on a correct answer and plays the hurt animation with a knock-back on a wrong one. While it moves, answers are blocked. *Obmedziť animácie* makes all moves instant.
- The number-line range is −10 to +10. All integer-level results remain in this range. The decimal planet uses half-unit values while keeping the same visual scale.
- Sound effects are short synthesized tones; no external audio files are needed.
- The settings include sound effects, background music, reduced motion, high contrast, and a progress reset.
- The level-selection cards show the planet image, the best star rating and the best score achieved on each completed planet.
- Touch input: Godot emulates a mouse click from every touch by default. `_input()` ignores these emulated clicks (`InputEvent.DEVICE_ID_EMULATION`) so one tap triggers exactly one action.

## Automated test

```powershell
& "C:\dev_app\gic\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path . -s res://tests/smoke_test.gd
```

Plays through the game with a separate save file and prints `SMOKE TEST: 31 checks, 0 failed`. Details in `docs/TDD.md`, section 12.

## Current scope

This is a complete playable coursework prototype with ten levels and a repeatable core loop. The game uses a fixed 1280×720 design canvas and Slovak interface text. Not used yet from the asset pack: effects (`assets/effects/`), the level-map layout from `assets/reference/mockup_levels.png`, and the Rajdhani/Inter fonts. Further extensions: a pause overlay, additional accessibility options, and teacher/assessment modes.


## Background music (new)

Background music starts when the player clicks **ZAČAŤ HRU** (or selects a planet directly), then continues looping through gameplay and screen/level transitions. In the main menu (including **PAUZA / MENU** during a mission) the music is paused and resumes from the same position when the player leaves the menu. It has a separate on/off control in **Nastavenia → Hudba na pozadí**; the existing sound-effects setting remains independent.

The project does not include the copyrighted “Lambada – Original Version (1989)” recording. To use a recording you are licensed to use, place an OGG Vorbis file at `audio/background_music.ogg`. See `audio/README_MUSIC.txt`. If the file is absent, the game still runs normally without background music.


### Background music troubleshooting

The audio player accepts `audio/background_music.ogg`, `audio/background_music.mp3`, or `audio/background_music.wav`. The filename and extension must match the real file format; renaming MP3 to OGG does not convert it. Wait for Godot to import the file and check the Output panel for a `Background music loaded` message.
