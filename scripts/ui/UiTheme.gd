extends RefCounted
class_name UiTheme

# Colors, fonts and textures of the interface. Textures are loaded lazily
# from assets/ and cached, so a missing file only produces a warning and a
# flat fallback instead of a crash. 9-slice margins follow assets/README_ASSETS.md.

const BG := Color("071a32")
const PANEL := Color("0d2b4d")
const PANEL_2 := Color("12395f")
const CYAN := Color("35d9f4")
const BLUE := Color("1689df")
const GREEN := Color("21d68a")
const YELLOW := Color("ffd64a")
const RED := Color("ff5967")
const WHITE := Color("f3f8ff")
const MUTED := Color("a9c4df")
const OUTLINE := Color(0.02, 0.06, 0.13, 0.9)

const UI_DIR := "res://assets/ui/"
const BUTTON_MARGINS := [20, 20, 20, 24]   # left, top, right, bottom (bottom has a shadow)
const PANEL_STYLES := {
	"panel": ["panels/panel.png", [24, 24, 24, 24]],
	"dark": ["panels/panel_dark.png", [24, 24, 24, 24]],
	"highlight": ["panels/panel_highlight.png", [24, 24, 24, 24]],
	"header": ["panels/panel_header.png", [24, 44, 24, 24]],
	"card": ["panels/level_card.png", [18, 18, 18, 18]],
	"card_locked": ["panels/level_card_locked.png", [18, 18, 18, 18]],
	"bar_frame": ["hud/bar_frame.png", [14, 14, 14, 14]],
}
const HEADER_BAND := 44.0

static var _textures: Dictionary = {}
static var _boxes: Dictionary = {}
static var _bold_font: Font

static func font(bold := false) -> Font:
	if not bold:
		return ThemeDB.fallback_font
	if _bold_font == null:
		var variation := FontVariation.new()
		variation.base_font = ThemeDB.fallback_font
		variation.variation_embolden = 0.75
		_bold_font = variation
	return _bold_font

static func texture(path: String) -> Texture2D:
	if _textures.has(path):
		return _textures[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		push_warning("Missing UI texture: " + path)
	_textures[path] = tex
	return tex

static func ui(relative_path: String) -> Texture2D:
	return texture(UI_DIR + relative_path)

static func icon(name: String) -> Texture2D:
	return ui("icons/icon_%s.png" % name)

static func item(name: String) -> Texture2D:
	return texture("res://assets/sprites/items/item_%s.png" % name)

static func logo() -> Texture2D:
	return ui("logo/logo_full.png")

static func level_background(level: Dictionary) -> Texture2D:
	return texture("res://assets/backgrounds/bg_level_%s.png" % level.get("art", "01_plus"))

static func base_background(repaired: bool) -> Texture2D:
	return texture("res://assets/backgrounds/bg_base_%s.png" % ("repaired" if repaired else "damaged"))

static func planet(level: Dictionary, unlocked: bool) -> Texture2D:
	if not unlocked:
		return texture("res://assets/sprites/planets/planet_locked.png")
	return texture("res://assets/sprites/planets/planet_%s.png" % level.get("art", "01_plus"))

# kind: green, blue, dark, red, orange, cyan, square_blue, square_green, square_red
# state: normal, hover, pressed, disabled (falls back to normal when missing)
static func button_box(kind: String, state: String) -> StyleBox:
	var path := UI_DIR + "buttons/button_%s_%s.png" % [kind, state]
	if not ResourceLoader.exists(path):
		path = UI_DIR + "buttons/button_%s_normal.png" % kind
	return _box(path, BUTTON_MARGINS, PANEL_2)

static func panel_box(style: String) -> StyleBox:
	var entry: Array = PANEL_STYLES.get(style, PANEL_STYLES["panel"])
	return _box(UI_DIR + entry[0], entry[1], PANEL)

static func bar_fill_box(color_name: String) -> StyleBox:
	return _box(UI_DIR + "hud/bar_fill_%s.png" % color_name, [12, 12, 12, 12], GREEN)

static func _box(path: String, margins: Array, fallback: Color) -> StyleBox:
	if _boxes.has(path):
		return _boxes[path]
	var box: StyleBox
	var tex := texture(path)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = margins[0]
		sb.texture_margin_top = margins[1]
		sb.texture_margin_right = margins[2]
		sb.texture_margin_bottom = margins[3]
		box = sb
	else:
		var flat := StyleBoxFlat.new()
		flat.bg_color = fallback
		flat.set_corner_radius_all(10)
		box = flat
	_boxes[path] = box
	return box
