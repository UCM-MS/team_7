extends RefCounted
class_name HelpScreen

const LINES := [
	"1. Na začiatku úlohy vidíš štartovaciu pozíciu robota a matematický príklad.",
	"2. Vypočítaj výsledok. Kladné číslo posúva robota doprava, záporné doľava.",
	"3. Vyber jednu zo štyroch odpovedí. Správna odpoveď posunie RX-7 na cieľ.",
	"4. Nesprávna odpoveď aktivuje prekážku a odoberie jeden život. Môžeš skúšať ďalej.",
	"5. Na dokončenie planéty vyrieš päť úloh. Po dokončení sa odomkne ďalšia planéta.",
	"6. Postup, skóre a odomknuté úrovne sa ukladajú automaticky do lokálneho súboru.",
	"Ovládanie: kliknutie myšou alebo dotyk na odpoveď či tlačidlo.",
	"Klávesnica: 1–4 vyberie odpoveď, Enter spustí hru / ďalšiu planétu, Esc vráti do menu.",
]

static func draw(p: UiPainter, g: Game) -> void:
	p.background(UiTheme.base_background(g.state.all_levels_completed()), 0.4)
	p.title_bar("AKO HRAŤ", "Jednoduché pravidlá matematickej výpravy")
	var area := Rect2(40, 104, p.size.x - 80, 510)
	p.panel(area, "PRAVIDLÁ MISIE", "header")
	for i in range(LINES.size()):
		var color := UiTheme.CYAN if i >= 6 else UiTheme.WHITE
		p.text(LINES[i], Vector2(area.position.x + 34, area.position.y + 96 + i * 52), 18, color)
	p.button(Rect2(20, p.size.y - 76, 210, 56), "SPÄŤ", "menu", "dark", null, true, UiTheme.icon("back"))
