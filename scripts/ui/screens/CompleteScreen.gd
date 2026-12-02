extends RefCounted
class_name CompleteScreen

const PANEL_RECT := Rect2(330, 96, 620, 524)
const ROBOT_POS := Vector2(640, 360)
const ROBOT_SCALE := 1.75

static func draw(p: UiPainter, g: Game) -> void:
	var s := g.state
	var level := LevelData.get_level(s.current_level)
	var finished_all := s.all_levels_completed() and s.current_level == LevelData.count() - 1
	if finished_all:
		p.background(UiTheme.base_background(true), 0.1)
	else:
		p.background(UiTheme.level_background(level), 0.3)
	p.panel(PANEL_RECT, "", "header")
	p.text_in("PLANÉTA OPRAVENÁ!", Rect2(PANEL_RECT.position, Vector2(PANEL_RECT.size.x, UiTheme.HEADER_BAND)), 22, UiTheme.GREEN, true)
	# RX-7 (Robot node) celebrates above the stars, see place_robot().
	p.stars(Vector2(640, 412), s.last_stars, GameState.MAX_LIVES, 64)
	p.text_in(level.name, Rect2(PANEL_RECT.position.x, 452, PANEL_RECT.size.x, 30), 20, UiTheme.WHITE, true)
	var best := int(s.best_scores.get(str(s.current_level), s.level_score))
	p.text_in("Skóre planéty: %d     Najlepšie: %d" % [s.level_score, best], Rect2(PANEL_RECT.position.x, 484, PANEL_RECT.size.x, 28), 17, UiTheme.YELLOW)
	if s.current_level < LevelData.count() - 1:
		p.button(Rect2(510, 532, 260, 64), "ĎALŠIA PLANÉTA", "next_level", "green", null, true, UiTheme.icon("play"), 19)
	else:
		p.text_in("Všetky planéty sú opravené. Galaxia má opäť energiu!", Rect2(PANEL_RECT.position.x, 540, PANEL_RECT.size.x, 40), 17, UiTheme.CYAN, true)
	p.button(Rect2(20, p.size.y - 76, 230, 56), "VÝBER PLANÉT", "levels", "blue", null, true, UiTheme.icon("map"))
	p.button(Rect2(p.size.x - 250, p.size.y - 76, 230, 56), "HLAVNÉ MENU", "menu", "dark", null, true, UiTheme.icon("home"))

static func place_robot(robot: Robot, _g: Game) -> void:
	robot.sprite.flip_h = false
	robot.place(ROBOT_POS, ROBOT_SCALE, "success")
