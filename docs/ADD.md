# ADD — Architecture / Application Design Document

## 1. Architecture summary

The project uses a small, data-driven Godot architecture split into layers. Each script has one job:

```text
scenes/Main.tscn
  └── Main (Control) ─ scripts/Game.gd ......... controller: screens, input, actions
        ├── Audio (Node) ─ scripts/audio/AudioManager.gd ... UI tones + background music
        └── Robot (scenes/Robot.tscn) ─ scripts/robot/Robot.gd
              └── Sprite (AnimatedSprite2D) ─ assets/sprites/robot/robot_frames_individual.tres

scripts/
├── Game.gd                  controller (class Game)
├── core/
│   ├── LevelData.gd         level/task definitions, answer choices, number formatting
│   └── GameState.gd         progress, settings, game rules, save/load (no nodes, no drawing)
├── audio/AudioManager.gd    synthesized tones, music loading, pause in menu
├── robot/Robot.gd           RX-7 animations and movement tweens
└── ui/
    ├── UiTheme.gd           colors, fonts, lazily loaded textures, 9-slice StyleBoxes
    ├── UiPainter.gd         drawing helpers + clickable button registry
    └── screens/             MenuScreen, LevelSelectScreen, GameScreen,
                             SettingsScreen, HelpScreen, CompleteScreen
tests/smoke_test.gd          automated walkthrough (see TDD)
```

Dependencies point one way: `core` knows nothing about UI or nodes; `ui` reads `Game`/`GameState` but never changes them; only `Game` changes state and calls `Robot` and `AudioManager`.

## 2. Main modules

### 2.1 Main scene — `scenes/Main.tscn`

- Root node: `Control` named `Main` with `scripts/Game.gd`; fills the viewport and receives mouse/touch/keyboard input.
- Child `Audio` (`AudioManager`) and child `Robot` (instance of `scenes/Robot.tscn`).
- Panels, buttons and the number line are drawn in `_draw()` (immediate mode) through `UiPainter`; the robot is a real node drawn on top of them, so it can be animated with `AnimatedSprite2D` and `Tween`.

### 2.2 Game controller — `scripts/Game.gd`

Responsibilities:

- maintain the active screen (`menu`, `levels`, `game`, `settings`, `help`, `complete`) via `_set_screen()`;
- route mouse/touch clicks (`_handle_click()`) and keyboard shortcuts (`_handle_key()`) to `handle_action()`;
- apply answers through `GameState` and start the matching robot animation;
- keep `busy = true` while RX-7 animates, so answers cannot be submitted twice;
- show the feedback banner and the red error flash.

| Method | Responsibility |
|---|---|
| `_draw()` | Calls the active screen's `draw()`, then footer, flash and feedback banner. |
| `_place_robot()` | Positions/shows the robot for the active screen when it is not animating. |
| `handle_action()` | Single entry point for every button and shortcut; saves afterwards. |
| `_answer()` | Correct → `_answer_correct()` (walk, jump, walk to next start); wrong → `_answer_wrong()` (hurt + knock-back). |
| `_stop_robot_animation()` | Cancels a running animation when the player leaves the game screen. |

Game state is final as soon as an answer is processed; animations are visual only. Leaving the screen mid-animation therefore never loses progress.

### 2.3 Level data — `scripts/core/LevelData.gd`

`LevelData` is the canonical source of level names, topics, story text, objectives, task pairs, art keys, and special rules. `get_level(index)` returns the level dictionary. `get_task(level_index, task_index)` transforms a starting value and movement delta into an expression, answer, and display strings. `get_choices(answer, rotation)` builds the four answer buttons (used by both the screen and the keyboard shortcuts, so they always match).

The task pair is `[start, delta]`; the expected destination is normally `start + delta`. `art` selects `planet_<art>.png` and `bg_level_<art>.png`. Special level flags:

- `absolute`: answer is the absolute value of the start value;
- `scale`: scales integer values to half-unit values for the decimal planet;
- `two_step`: appends a second movement and combines both movements;
- `hazards`: marks the mixed review planet in the content data;
- `boss`: adds a boss-level scoring bonus.

### 2.4 Game state — `scripts/core/GameState.gd`

Plain `RefCounted` object with all persistent data and the rules: `start_level()`, `register_correct()` (returns points), `register_wrong()` (returns true when the planet restarts), `complete_level()` (stars, unlock, best score/stars), `reset_progress()`, `load_from_disk()`, `save_to_disk()`. Because it has no nodes, it can be created and checked directly in tests.

### 2.5 Robot — `scenes/Robot.tscn`, `scripts/robot/Robot.gd`

`Node2D` with an `AnimatedSprite2D` child. The sprite offset `(0, −57)` puts the robot's feet on the node origin, so the node position is directly a point on the number line. Animations come from the individual frames in `assets/sprites/robot/frames/` (`robot_frames_individual.tres`):

| Animation | Frames | FPS | Loop | Used for |
|---|---|---|---|---|
| `idle` | 4 | 5 | yes | standing in menu / on the number line |
| `walk` | 6 | 10 | yes | moving to the answer and to the next start |
| `jump` | 4 | 8 | no | hop after a correct answer |
| `success` | 4 | 8 | yes | celebration, completion screen |
| `hurt` | 3 | 8 | no | wrong answer + knock-back |

API: `place()`, `walk_to(x, done)`, `celebrate(done)`, `hurt(x, done)`, `cancel()`, `face_towards(x)`. With *reduced motion* enabled, movements are instant and callbacks fire immediately. The older sheet-based `robot_frames.tres` is kept in the asset pack but is not used by the game.

### 2.6 UI layer — `scripts/ui/`

- `UiTheme` loads textures from `assets/ui`, `assets/backgrounds`, `assets/sprites/planets|items` on first use and caches them. Buttons, panels, level cards and bars are `StyleBoxTexture` 9-slices with margins from `assets/README_ASSETS.md`. A missing file only logs a warning and falls back to a flat color.
- `UiPainter` wraps the canvas: text (with outline), wrapped paragraphs, textures, panels, hearts, stars, progress bars, and `button()`, which draws the normal/hover/disabled texture and registers the hit rectangle.
- Each screen is a class with a static `draw(painter, game)` and, where the robot is visible, `place_robot(robot, game)`.

## 3. State model

All rows except those marked *(Game)* live in `GameState`.

| Variable | Meaning |
|---|---|
| `screen` | Current application screen. |
| `current_level` | Active planet index (0–9). |
| `task_index` | Active task index (0–4). |
| `robot_position` | Current displayed robot coordinate on the number line. |
| `lives` | Remaining energy hearts (0–3 during a task sequence). |
| `score` | Persistent total score. |
| `level_score` | Score earned in the current planet run. |
| `unlocked_level` | Highest planet index available to select. |
| `completed_levels` | Array of completed planet indices. |
| `best_scores` | Dictionary mapping planet index to best score. |
| `best_stars` | Dictionary mapping planet index to best star rating. |
| `busy` (Game) | True while the robot animates; answers are ignored. |
| `shown_task` (Game) | Solved task kept on screen while the robot walks to it. |

## 4. Screen flow

```text
Main Menu ──Start──> Gameplay ──5 correct tasks──> Level Complete
    │                    │                              │
    ├──Level Select──────┘                              ├──Next Planet──> Gameplay
    ├──Settings                                          ├──Level Select
    └──Help                                              └──Main Menu
```

The gameplay pause/menu button currently returns to the main menu. State is saved after actions, so returning to the menu does not erase persistent progress. Start Game resumes the saved active task when one exists.

## 5. Data and persistence design

File: `user://roboticka_misia_save.cfg`  
Format: Godot `ConfigFile` (INI-like sections).

`[progress]`: `score`, `level_score`, `unlocked_level`, `completed_levels`, `best_scores`, `best_stars`, `current_level`, `task_index`, `lives`, `robot_position`, `has_active_game`.  
`[settings]`: `sound_enabled`, `music_enabled`, `reduced_motion`, `high_contrast`.

The file is stored in the user's Godot application data directory, not in the exported game folder. If no save file exists, default values are used.

## 6. Input design

- Mouse: left click; mouse motion updates the hover state of buttons and level cards.
- Touch: screen touch press. Godot also emits an emulated mouse click for every touch (`emulate_mouse_from_touch` is enabled by default); `_input()` discards mouse events whose `device` is `InputEvent.DEVICE_ID_EMULATION`, otherwise one tap would run its action twice (e.g. a settings toggle would switch back, or an answer would also be submitted for the next task).
- Keyboard: `_handle_key()` reads `physical_keycode`. `1`–`4` / numpad `1`–`4` choose the answer in that slot (the slot order comes from `LevelData.get_choices()`, the same function used for drawing), `Enter` starts/continues the game in the menu or opens the next planet on the completion screen, and `Esc` returns to the main menu.
- Buttons are represented by `Rect2` hit areas registered during drawing.
- Input is handled centrally by `_input()`, `_handle_click()` and `_handle_key()`; all of them dispatch to `handle_action()`. Answers are ignored while `busy` is true.

## 7. Rendering design

Every frame `Game._draw()` asks the active screen to draw itself through `UiPainter`; the robot node is drawn on top. All screens use the textures of the asset pack: per-planet backgrounds (`bg_level_XX`), base backgrounds for menus (`bg_base_damaged`, `bg_base_repaired` once all planets are repaired), logo, 9-slice panels and buttons with hover states, square answer buttons, hearts and stars from `sprites/items` + `ui/hud`, number-line ticks, markers, goal flag and dashed jump arc, and planet thumbnails on the level cards. Text uses Godot's default font with a bold `FontVariation` and dark outlines for readability. The design targets a 1280×720 viewport with canvas-item stretch enabled. High contrast mode switches panels to the dark variant, darkens backgrounds and renders all text white.

## 8. Error handling and edge cases

- Level index is clamped to the valid range.
- Task access wraps only within a level's defined task array.
- Wrong answers cannot reduce score below zero after a failed run.
- Answer choices are made unique before drawing.
- Missing or invalid save files fall back to defaults.
- Missing textures log a warning and are replaced by flat colors; missing music only disables music.
- Leaving the game screen during a robot animation cancels it; game state was already updated.
- The reset action clears progress and saves the new default state.

## 9. Extensibility

- New planet: add an entry to `LevelData.LEVELS` with a new `art` key and the matching `planet_<art>.png` / `bg_level_<art>.png`.
- New screen: add a class to `scripts/ui/screens/`, register its name in `Game.SCREENS` and in the `match` blocks of `_draw()` / `_place_robot()`.
- New robot animation: add frames to `assets/sprites/robot/frames/` and an entry in `robot_frames_individual.tres`.
- Next steps: number-line and planet-card scenes as real `Control` nodes (accessibility tree), level map screen from `reference/mockup_levels.png`, effects from `assets/effects/`, fonts Rajdhani/Inter.

## Background audio subsystem — `scripts/audio/AudioManager.gd`

`AudioManager` owns two `AudioStreamPlayer`s: one for the short synthesized UI tones (generated once per frequency and cached) and one for background music. `_load_background_music()` loads `res://audio/background_music.ogg|.mp3|.wav` (first found) and enables looping. `begin_session()` is called on game start or direct planet selection; before that no music plays. `update_for_screen()` is called on every screen change and `set_music_enabled()` on the settings toggle; both go through `_update_music()`, the single place that decides the player state: stopped when music is disabled, paused (`stream_paused`) on the `menu` screen, and playing on every other screen once the session has started. Returning from the menu unpauses the stream, so playback continues from the same position. `music_enabled` is persisted in the settings section of the local save file.
