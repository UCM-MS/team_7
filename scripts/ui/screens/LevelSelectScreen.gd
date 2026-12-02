extends RefCounted
class_name LevelSelectScreen

const COLS := 2
const TOP := 102.0
const CARD_H := 92.0
const GAP := 10.0

static func draw(p: UiPainter, g: Game) -> void:
	var s := g.state
	p.background(UiTheme.base_background(s.all_levels_completed()), 0.35)
	p.title_bar("VÝBER PLANÉT", "Vyber si odomknutú planétu. Postup sa ukladá automaticky.")
	var card_w := (p.size.x - 40.0 - GAP) / COLS
	for i in range(LevelData.count()):
		var level := LevelData.get_level(i)
		var rect := Rect2(20 + (i % COLS) * (card_w + GAP), TOP + (i / COLS) * (CARD_H + GAP), card_w, CARD_H)
		var unlocked := i <= s.unlocked_level
		var completed := s.completed_levels.has(i)
		var style := "card" if unlocked else "card_locked"
		if unlocked and p.is_hovered(rect):
			style = "highlight"
		p.panel(rect, "", style)
		p.texture_centered(UiTheme.planet(level, unlocked), rect.position + Vector2(52, CARD_H / 2.0), 74, Color.WHITE if unlocked else Color(1, 1, 1, 0.75))
		var name_color := UiTheme.WHITE if unlocked else UiTheme.MUTED
		p.text("%02d  %s" % [i + 1, level.name], rect.position + Vector2(100, 38), 18, name_color, true)
		p.text(level.topic, rect.position + Vector2(100, 66), 14, UiTheme.MUTED)
		var right := rect.position.x + rect.size.x - 20
		if completed:
			var best_stars := int(s.best_stars.get(str(i), 0))
			p.stars(Vector2(right - 52, rect.position.y + 30), best_stars, GameState.MAX_LIVES, 26)
			var best := "Najlepšie skóre: %d" % int(s.best_scores.get(str(i), 0))
			p.text(best, Vector2(right - p.text_width(best, 13), rect.position.y + 70), 13, UiTheme.YELLOW)
		elif unlocked:
			var label := "ROZOHRANÉ" if s.has_active_game and s.current_level == i else "ODOMKNUTÉ"
			p.text(label, Vector2(right - p.text_width(label, 13, true), rect.position.y + 38), 13, UiTheme.YELLOW, true)
		else:
			p.texture(UiTheme.icon("lock"), Rect2(right - 34, rect.position.y + CARD_H / 2.0 - 17, 34, 34), Color(1, 1, 1, 0.6))
		if unlocked:
			p.hit_area(rect, "choose_level", i)
	p.button(Rect2(20, p.size.y - 76, 210, 56), "SPÄŤ", "menu", "dark", null, true, UiTheme.icon("back"))
