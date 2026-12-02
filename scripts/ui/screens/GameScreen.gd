extends RefCounted
class_name GameScreen

# Number line geometry (shared with Game for robot placement).
const AXIS_Y := 470.0
const AXIS_LEFT := 110.0
const AXIS_RIGHT := 1170.0
const ROBOT_SCALE := 0.95

const ANSWER_SIZE := Vector2(100, 82)
const ANSWER_GAP := 26.0
const ANSWER_Y := 588.0

static func value_to_x(value: float) -> float:
	var t := (clampf(value, LevelData.MIN_VALUE, LevelData.MAX_VALUE) - LevelData.MIN_VALUE) / (LevelData.MAX_VALUE - LevelData.MIN_VALUE)
	return AXIS_LEFT + t * (AXIS_RIGHT - AXIS_LEFT)

static func robot_point(value: float) -> Vector2:
	return Vector2(value_to_x(value), AXIS_Y)

static func draw(p: UiPainter, g: Game) -> void:
	var s := g.state
	var level := LevelData.get_level(s.current_level)
	# While RX-7 is animating after a correct answer, the solved task stays visible.
	var solved := not g.shown_task.is_empty()
	var task: Dictionary = g.shown_task if solved else s.current_task()
	var task_number: int = int(task.get("number", s.task_index + 1))

	p.background(UiTheme.level_background(level), 0.12)
	_draw_hud(p, g, level, task_number)

	var story := Rect2(20, 98, 720, 116)
	p.panel(story, "", "dark")
	p.paragraph(level.story, Vector2(44, 128), story.size.x - 48, 16, 2)
	p.text(level.objective, Vector2(44, 194), 15, UiTheme.CYAN, true)

	var expr_rect := Rect2(760, 98, 500, 116)
	p.panel(expr_rect, "VYRIEŠ PRÍKLAD", "header")
	var expr_text: String = task.expression + " = " + (task.display_answer if solved else "?")
	p.text_in(expr_text, Rect2(expr_rect.position.x, expr_rect.position.y + UiTheme.HEADER_BAND, expr_rect.size.x, expr_rect.size.y - UiTheme.HEADER_BAND), 40, UiTheme.GREEN if solved else UiTheme.WHITE, true)

	_draw_number_line(p, task, solved)
	_draw_answers(p, g, task, solved)

static func _draw_hud(p: UiPainter, g: Game, level: Dictionary, task_number: int) -> void:
	var s := g.state
	p.panel(Rect2(20, 10, p.size.x - 40, 80))
	p.hearts(Vector2(40, 30), s.lives, GameState.MAX_LIVES, 38)
	p.texture(UiTheme.item("star"), Rect2(178, 28, 40, 40))
	p.text_in(str(s.score), Rect2(222, 28, 140, 40), 26, UiTheme.YELLOW, true, HORIZONTAL_ALIGNMENT_LEFT, 3)
	p.text_in("%02d  %s  •  %s" % [s.current_level + 1, level.name.to_upper(), level.topic.to_upper()], Rect2(360, 18, 560, 34), 19, UiTheme.WHITE, true)
	p.text_in("ÚLOHA %d / %d" % [mini(task_number, LevelData.TASKS_PER_LEVEL), LevelData.TASKS_PER_LEVEL], Rect2(360, 50, 560, 24), 14, UiTheme.CYAN, true)
	p.progress_bar(Rect2(930, 36, 200, 26), float(s.task_index) / float(LevelData.TASKS_PER_LEVEL), "green")
	p.button(Rect2(1150, 20, 92, 60), "", "pause", "dark", null, true, UiTheme.icon("pause"))

static func _draw_number_line(p: UiPainter, task: Dictionary, solved: bool) -> void:
	var c := p.canvas
	var tile := UiTheme.ui("numberline/axis_tile.png")
	if tile != null:
		c.draw_texture_rect(tile, Rect2(AXIS_LEFT - 34, AXIS_Y - 8, AXIS_RIGHT - AXIS_LEFT + 68, 16), true)
	p.texture_centered(UiTheme.ui("numberline/arrow_end.png"), Vector2(AXIS_RIGHT + 44, AXIS_Y), 34)
	for n in range(int(LevelData.MIN_VALUE), int(LevelData.MAX_VALUE) + 1):
		var x := value_to_x(n)
		var tick := "tick_zero" if n == 0 else ("tick_major" if n % 2 == 0 else "tick_minor")
		var h := 48.0 if n == 0 else (36.0 if n % 2 == 0 else 22.0)
		p.texture_centered(UiTheme.ui("numberline/%s.png" % tick), Vector2(x, AXIS_Y), h)
		if n % 2 == 0:
			var label := str(n).replace("-", "−")
			p.text_in(label, Rect2(x - 30, AXIS_Y + 26, 60, 26), 18, UiTheme.YELLOW if n == 0 else UiTheme.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER, 4)

	var start_x := value_to_x(float(task.start))
	var goal_x := value_to_x(float(task.answer))
	# Dashed arc showing the movement from start to goal.
	if absf(goal_x - start_x) > 8.0:
		var left := minf(start_x, goal_x)
		var arc_rect := Rect2(left, AXIS_Y - 222, absf(goal_x - start_x), 62)
		p.texture_mirrored(UiTheme.ui("numberline/jump_arc.png"), arc_rect, goal_x < start_x, Color(1, 1, 1, 0.9))
	p.texture_centered(UiTheme.ui("numberline/marker_start.png"), Vector2(start_x, AXIS_Y), 40)
	p.texture_centered(UiTheme.ui("numberline/marker_goal.png"), Vector2(goal_x, AXIS_Y), 40)
	p.texture(UiTheme.ui("numberline/goal_flag.png"), Rect2(goal_x - 6, AXIS_Y - 78, 52, 78))
	p.text_in("CIEĽ " + (task.display_answer if solved else "?"), Rect2(goal_x - 50, AXIS_Y - 160, 100, 24), 16, UiTheme.YELLOW, true, HORIZONTAL_ALIGNMENT_CENTER, 4)
	p.text_in("ŠTART " + task.display_start, Rect2(start_x - 50, AXIS_Y + 52, 100, 20), 13, UiTheme.CYAN, true, HORIZONTAL_ALIGNMENT_CENTER, 3)

static func _draw_answers(p: UiPainter, g: Game, task: Dictionary, solved: bool) -> void:
	var rotation: int = int(task.get("rotation", g.state.task_index + g.state.current_level))
	var choices := LevelData.get_choices(float(task.answer), rotation)
	var total_w := 4 * ANSWER_SIZE.x + 3 * ANSWER_GAP
	var panel_rect := Rect2(p.size.x / 2.0 - total_w / 2.0 - 40, ANSWER_Y - 40, total_w + 80, 158)
	p.panel(panel_rect, "VYBER CIEĽ", "dark")
	for i in range(choices.size()):
		var rect := Rect2(p.size.x / 2.0 - total_w / 2.0 + i * (ANSWER_SIZE.x + ANSWER_GAP), ANSWER_Y - 8, ANSWER_SIZE.x, ANSWER_SIZE.y)
		var is_answer := is_equal_approx(choices[i], float(task.answer))
		var kind := "square_green" if solved and is_answer else "square_blue"
		p.button(rect, LevelData.format_number(choices[i]), "answer", kind, choices[i], not g.busy, null, 32)
		p.text(str(i + 1), rect.position + Vector2(10, 22), 13, UiTheme.WHITE, true, 3)
	p.text_in("Klávesy 1–4: výber odpovede   •   Esc: menu", Rect2(panel_rect.position.x, ANSWER_Y + 78, panel_rect.size.x, 24), 13, UiTheme.MUTED)

static func place_robot(robot: Robot, g: Game) -> void:
	robot.place(robot_point(g.state.robot_position), ROBOT_SCALE, "idle")
	robot.face_towards(value_to_x(float(g.state.current_task().answer)))
