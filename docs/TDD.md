# TDD — Technical Design Document

## 1. Technical baseline

- Engine: Godot 4.7 (project feature version `4.7`).
- Language: GDScript.
- Rendering: GL Compatibility renderer.
- Display: 1280×720 base viewport; `canvas_items` stretch mode.
- Main scene: `res://scenes/Main.tscn`.
- Dependencies: Godot built-in APIs only; no plugins or downloaded libraries.

## 2. Runtime startup

1. Godot loads `project.godot`.
2. `run/main_scene` loads `scenes/Main.tscn` (root `Control` with `Game.gd`, children `Audio` and `Robot`).
3. `AudioManager._ready()` creates the two audio players and loads background music.
4. `Game._ready()` loads the save file into `GameState`, passes settings to the audio manager and the robot, and opens the main menu.
5. Every frame `_process()` updates timers, places the robot when it is not animating, and requests a redraw; `_draw()` draws the current screen and rebuilds the button hit-area list.

## 3. Coordinate and number-line calculation

The gameplay number line represents values from −10 to +10. The horizontal coordinate for a value `v` is:

`x = left + ((clamp(v, -10, 10) - (-10)) / 20) × axis_width`

Implemented in `GameScreen.value_to_x()` (axis from x = 110 to x = 1170 at y = 470). The robot node uses the same function, so its feet always stand exactly on the value. The inverse mapping is not required because answers are selected from explicit choices. Tick marks are drawn at every integer; numeric labels are shown at every second integer to reduce clutter. Half-unit values are supported by the robot marker even though tick labels remain integers.

## 4. Task generation

`LevelData.get_task(level_index, task_index)` reads a `[start, delta]` pair. For a standard task:

`answer = start + delta`

For the absolute-value planet:

`answer = abs(start)`

For the two-step planet:

`answer = start + delta + second_step`

For the half-unit planet, start and delta are multiplied by `0.5` before the result is calculated. The method returns a dictionary with `start`, `delta`, `answer`, `expression`, `display_start`, and `display_answer`.

## 5. Answer generation and validation

`LevelData.get_choices(answer, rotation)` creates four unique candidate numbers: the correct answer and distractors based on ±1 and the sign-reversed result. Additional values are added if a duplicate occurs. The array is rotated by a deterministic level/task offset so that the correct answer is not always in the same button position.

`Game._answer(chosen)` compares the chosen value with the expected answer using `is_equal_approx()` to avoid floating-point equality problems. Correct answers award points and advance the task (`GameState.register_correct()`). Incorrect answers reduce lives and leave the same task active for another attempt (`GameState.register_wrong()`).

### 5.1 Robot animation sequence

| Event | Robot | Duration (normal) |
|---|---|---|
| Correct answer | `walk` to the answer → `jump` hop → `success` → `walk` to the next task's start → `idle` | ≈ 1.5–2.5 s |
| Last task of a planet | `walk` → `jump` → `success`, then the completion screen (robot keeps `success`) | ≈ 1.2 s |
| Wrong answer | `hurt` + knock-back one unit away from the goal → `idle` | 0.45 s |
| Out of lives | `hurt` + slide to the first task's start | 0.45 s |

Walking time is distance / 300 px/s, clamped to 0.25–1.1 s. While an animation runs, `Game.busy` is true, answer buttons are shown disabled and keyboard answers are ignored. With *Obmedziť animácie* the robot moves instantly.

## 6. Scoring and progression

- Standard correct answer: `100 + lives × 10` points.
- Boss correct answer: standard points + 50.
- Incorrect answer: one life removed.
- When lives reach zero: restart current planet, reset its run score, and subtract 50 from total score (minimum total score 0).
- Five completed tasks: calculate stars, record completion, update unlocked level, update best score, and switch to the completion screen.

## 7. Save system

Godot `ConfigFile` writes to `user://roboticka_misia_save.cfg`.

Save is triggered after actions and answer processing. On startup, `_load_progress()` reads known keys. Missing keys use defaults. An active planet/task, remaining lives, and robot position are restored; Start Game resumes that task. Settings are saved alongside progression. The reset button restores the initial progression state.

## 8. Audio generation

A short mono 16-bit PCM buffer is generated in GDScript at 22,050 Hz. The sample waveform is a sine tone with a linear fade envelope. A 660 Hz tone is used for general button feedback, 880 Hz for a correct answer, and 180 Hz for an incorrect answer. Playback is skipped when sound is disabled.

## 9. Settings implementation

- Sound effects: controls synthesized feedback tones.
- Reduced motion: robot moves instantly instead of walking/jumping, no red error flash, shorter feedback.
- High contrast: white text, dark panel variant, darker backgrounds.

## 10. Test plan

| ID | Test | Steps | Expected result |
|---|---|---|---|
| T01 | Project startup | Import project and press F5. | Main menu appears without missing-resource errors. |
| T02 | Start game | Select Start Game. | Planet 1, task 1, number line, expression, four choices appear. |
| T03 | Correct answer | Choose the correct result. | Correct feedback appears, score increases, next task begins. |
| T04 | Wrong answer | Choose a distractor. | One heart is removed; same task remains available. |
| T05 | Life reset | Give three wrong answers on one task. | Planet restarts and total score is reduced by 50, not below zero. |
| T06 | Planet completion | Answer five tasks correctly. | Completion screen, stars, and next-planet unlock appear. |
| T07 | Locked planet | Open level select before unlocking it. | Locked card cannot be selected. |
| T08 | Save persistence | Complete a planet, close and reopen the game. | Score, completion, and unlocked planet remain. |
| T09 | Settings persistence | Toggle sound/contrast/motion and reopen. | Settings retain their values. |
| T10 | Reset save | Use reset progress in Settings. | Unlock state returns to planet 1 and completion records clear. |
| T11 | Touch input | Tap a button on a touch device. | The same action is triggered as a mouse click. |
| T12 | Half-unit task | Play planet 7. | Decimal values are displayed and accepted. |
| T13 | Absolute value | Play planet 4. | Expression uses absolute-value bars and target is non-negative. |
| T14 | Boss level | Unlock and complete planet 10. | Boss scoring bonus and completion behavior work. |
| T15 | Single action per tap | On a touch device, tap a settings toggle and a correct answer. | The toggle changes exactly once; only one task is answered and no life is lost. |
| T16 | Keyboard answers | During a task press `1`–`4` (main row and numpad). | The answer in the matching slot is submitted, same as clicking it. |
| T17 | Keyboard navigation | Press `Enter` in the menu, `Esc` in game, `Enter` on the completion screen. | Game starts/continues, returns to menu, next planet starts. |
| T18 | Best score display | Complete a planet, open level selection. | The card shows "Najlepšie skóre" with the best run score; replaying with a lower score does not lower it. |
| T19 | Robot walk | Answer correctly. | RX-7 walks (6-frame walk animation) to the goal, hops, then walks to the next start; answer buttons are disabled meanwhile. |
| T20 | Robot hurt | Answer incorrectly. | RX-7 plays the hurt animation and is knocked one unit back. |
| T21 | Leave during animation | Answer correctly and immediately press Esc. | Menu opens, no error; Start Game continues at the next task. |

## 11. Known limitations and next technical steps

- The UI is drawn in one script, so controls are not individually exposed to Godot's accessibility tree.
- Keyboard shortcuts cover answering and the main navigation (`1`–`4`, `Enter`, `Esc`), but there is no focus-based navigation of every button and controls are not remappable.
- The pause/menu control returns to the main menu instead of opening a pause overlay.
- The decimal planet uses half-unit values, not arbitrary tenths/hundredths.
- Effects from `assets/effects/` and the level map mockup are not used yet.

## 12. Automated smoke test — `tests/smoke_test.gd`

Runs the real `Main.tscn` with a separate save file (`user://smoke_test_save.cfg`), so player progress is not touched:

```powershell
& "C:\dev_app\gic\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path . -s res://tests/smoke_test.gd
```

Add `-- --screenshots=C:/some/folder` (without `--headless`) to save a PNG of every screen. It checks 31 points: menu, robot frames (walk 6 / hurt 3), a full planet with animations, stars and unlock, wrong answers and restart, keyboard answers and Esc, leaving during an animation, ignored emulated touch clicks, music pause in the menu, settings and save persistence. Exit code 0 = all passed. After adding new scripts with `class_name`, run the editor once (or `--headless --import`) so Godot registers the classes. Verified with Godot 4.7.2: 31/31 passed.


## Background music implementation and tests (extension)

- Asset path: `res://audio/background_music.ogg` (OGG Vorbis). The copyrighted Lambada recording is not bundled; the project owner must supply an appropriately licensed audio file.
- Runtime node: a dedicated `AudioStreamPlayer` created by `Game.gd`; it does not replace the UI sound-effect player.
- Looping: OGG stream looping is enabled when the resource is loaded.
- Start condition: Start Game or direct level selection. Playback continues through settings/level/complete screen transitions until disabled or the application exits.
- Main menu: music is paused while the `menu` screen is shown (also via PAUZA / MENU or `Esc`) and resumes from the same position after leaving it.
- Persistence: `music_enabled` is saved and loaded separately from `sound_enabled`.

### Audio test cases
1. With a valid OGG file present, click Start Game and confirm music starts.
2. Complete a task and move to another planet; confirm music does not restart.
3. Open settings while playing; confirm music continues.
4. Toggle background music off; confirm only music stops and UI beeps remain controlled by the sound-effects setting.
5. Toggle music on during an active session; confirm music resumes.
6. Remove the OGG file; confirm the game still launches without an audio-loading error.
7. During a mission press PAUZA / MENU (or `Esc`); confirm music pauses. Click ZAČAŤ HRU; confirm it resumes from the same position, not from the beginning.
8. Disable music in Settings, return to the menu and start the game; confirm music stays off.
