extends RefCounted
class_name MenuScreen

const ROBOT_POS := Vector2(1085, 585)
const ROBOT_SCALE := 2.3

static func draw(p: UiPainter, g: Game) -> void:
	var s := g.state
	p.background(UiTheme.base_background(s.all_levels_completed()), 0.1)
	p.texture(UiTheme.logo(), Rect2(40, 14, 570, 190))

	var story := Rect2(40, 214, 570, 300)
	p.panel(story, "PRÍBEH MISIE", "header")
	var lines := [
		"Robot RX-7 cestuje medzi planétami,",
		"aby opravil energetickú sieť galaxie.",
		"Každá planéta ukrýva matematickú úlohu.",
		"Vypočítaj výsledok a presuň robota",
		"na správne miesto na číselnej osi.",
	]
	for i in range(lines.size()):
		p.text(lines[i], Vector2(66, 292 + i * 30), 18)
	p.text("Správne odpovede obnovujú energiu.", Vector2(66, 460), 16, UiTheme.GREEN, true)
	p.text("Tri chyby a misia sa musí opakovať.", Vector2(66, 488), 16, UiTheme.YELLOW, true)

	var x := 650.0
	var w := 300.0
	var start_label := "ZAČAŤ HRU"
	if s.can_resume():
		start_label = "POKRAČOVAŤ  (planéta %d)" % (s.current_level + 1)
	p.button(Rect2(x, 230, w, 64), start_label, "start", "green", null, true, UiTheme.icon("play"), 19)
	p.button(Rect2(x, 308, w, 56), "VÝBER PLANÉT", "levels", "blue", null, true, UiTheme.icon("map"))
	p.button(Rect2(x, 376, w, 56), "NASTAVENIA", "settings", "dark", null, true, UiTheme.icon("settings"))
	p.button(Rect2(x, 444, w, 56), "AKO HRAŤ", "help", "dark", null, true, UiTheme.icon("help"))

	var progress := Rect2(40, 540, 910, 92)
	p.panel(progress, "POSTUP GALAXIOU")
	var done := s.completed_levels.size()
	p.text("Opravené planéty: %d / %d     Celkové skóre: %d" % [done, LevelData.count(), s.score], Vector2(64, 606), 17)
	p.progress_bar(Rect2(560, 586, 360, 28), float(done) / float(LevelData.count()), "cyan")

static func place_robot(robot: Robot, _g: Game) -> void:
	robot.sprite.flip_h = true
	robot.place(ROBOT_POS, ROBOT_SCALE, "idle")
