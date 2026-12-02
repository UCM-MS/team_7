extends RefCounted
class_name SettingsScreen

static func draw(p: UiPainter, g: Game) -> void:
	var s := g.state
	p.background(UiTheme.base_background(s.all_levels_completed()), 0.4)
	p.title_bar("NASTAVENIA", "Uprav si zvuk a spôsob zobrazovania hry.")
	var area := Rect2(240, 108, 800, 500)
	p.panel(area, "PREFERENCIE HRÁČA", "header")
	var x := area.position.x + 50
	var w := area.size.x - 100
	_toggle(p, Rect2(x, 172, w, 60), "Zvukové efekty", s.sound_enabled, "ZAPNUTÉ", "VYPNUTÉ", "toggle_sound", "sound_on" if s.sound_enabled else "sound_off")
	_toggle(p, Rect2(x, 244, w, 60), "Hudba na pozadí", s.music_enabled, "ZAPNUTÁ", "VYPNUTÁ", "toggle_music", "music")
	_toggle(p, Rect2(x, 316, w, 60), "Obmedziť animácie", s.reduced_motion, "ÁNO", "NIE", "toggle_motion", "pause")
	_toggle(p, Rect2(x, 388, w, 60), "Vysoký kontrast", s.high_contrast, "ÁNO", "NIE", "toggle_contrast", "star")
	p.button(Rect2(x, 500, w, 60), "VYMAZAŤ ULOŽENÝ POSTUP", "reset_save", "red", null, true, UiTheme.icon("retry"))
	p.button(Rect2(20, p.size.y - 76, 210, 56), "SPÄŤ", "menu", "dark", null, true, UiTheme.icon("back"))

static func _toggle(p: UiPainter, rect: Rect2, label: String, on: bool, on_text: String, off_text: String, action: String, icon_name: String) -> void:
	p.button(rect, "%s: %s" % [label, on_text if on else off_text], action, "green" if on else "dark", null, true, UiTheme.icon(icon_name))
