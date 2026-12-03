# Sprint Report & Backlog – Milestone #1 (Vertical Slice)

**Project:** Robotická číselná misia (Team #7)
**SCRUM Master:** Maged Abdullah Mohammed Abdullah Al-Ward
**Date:** December 3, 2026

---

## 1. Completed in Milestone #1 (Current Build Status)

- **Core Architecture & Gameplay:** Project split into `Main.tscn`, `Game.gd`, and `LevelData.gd` with 10 planets (50 math tasks), number line movement, score/lives tracking, local save persistence (`ConfigFile`), and sound/music (`AudioStreamPlayer`).
- **Screens & UI Flow:** Six screens structured (`menu`, `levels`, `game`, `settings`, `help`, `complete`) along with HUD progress indicators.
- **Art & Asset Pack (ADD v3.0):** Completed Art Design Document v3.0, mood board, screen mockups, custom vector/PNG asset pack (backgrounds, 10 planets, obstacles, items, UI buttons/panels/icons, robot sprite sheets, robot face icons, `bg_base_partial.png`, `splash_screen.png`, and High Contrast UI assets).
- **SCRUM & Submission:** Audited repository structure against the 7 Milestone #1 vertical slice criteria, coordinated teammate `.txt` changelog submissions, and packaged the final build.

---

## 2. Next Sprint Backlog (Action Items for Milestone #2 / Final Build)

### Art / Graphics
- [ ] Export remaining v3.0 PNGs whose SVG sources already exist in `assets/_source/svg/`:
  - `assets/sprites/robot/robot_think_sheet.png` and `frames/robot_think_01.png`–`04.png`
  - `assets/sprites/robot/robot_success_large.png`
  - `assets/effects/fx_block_sheet.png`, `fx_confetti.png`, `fx_confetti_sheet.png`, and `fx_hint_pulse_sheet.png`
- [ ] Update `robot_frames.tres` (add `think` animation) and `effects_frames.tres` (add `block`, `confetti`, `hint_pulse`).

### Programming
- [ ] Assign `Rajdhani` and `Inter` `.ttf` fonts in `assets/ui/theme/game_theme.tres` (`default_font`) and regenerate logo/mockups if needed.
- [ ] Unify color constants in `Game.gd` with the ADD v3.0 palette (`PAL` and `PAL_HC`).
- [ ] Finish replacing any remaining `_draw_*()` placeholder shapes in `Game.gd` with finished sprites and `game_theme.tres` controls (per ADD Section 7.19).
- [ ] Verify and polish explanatory error feedback (explaining *why* an answer was wrong) and the Loss / Game Over restart flow when all 3 lives are lost.

### QA, Cleanup & Instructor Feedback
- [ ] Remove stray macOS `.DS_Store` files from `assets/` and ensure all new v3.0 PNGs have Godot `.import` files.
- [ ] Run full test pass across all 10 planets: correct/wrong answers, losing all lives, completing planets, save file restoration, and decimal (`0.5`), absolute value (`| |`), and two-step tasks.
- [ ] Collect and assign instructor feedback from Milestone #1 review.
