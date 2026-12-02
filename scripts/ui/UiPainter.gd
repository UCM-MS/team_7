extends RefCounted
class_name UiPainter

# Immediate-mode drawing helpers used by the screens in scripts/ui/screens/.
# Every frame the screen draws itself through this painter; `button()`
# also registers a clickable rectangle that Game uses for mouse/touch input.

var canvas: CanvasItem
var size := Vector2(1280, 720)
var hover_pos := Vector2(-10000, -10000)
var high_contrast := false
var buttons: Array[Dictionary] = []

func begin(viewport_size: Vector2, contrast: bool) -> void:
	size = viewport_size
	high_contrast = contrast
	buttons.clear()

# Topmost registered button under `pos`, or {} when none.
func hit(pos: Vector2) -> Dictionary:
	for i in range(buttons.size() - 1, -1, -1):
		if buttons[i].rect.has_point(pos):
			return buttons[i]
	return {}

func find_button(action: String) -> Dictionary:
	for b in buttons:
		if b.action == action:
			return b
	return {}

# ---------------------------------------------------------------- text

func text(value: String, pos: Vector2, font_size: int, color := UiTheme.WHITE, bold := false, outline := 0) -> void:
	var f := UiTheme.font(bold)
	if outline > 0:
		canvas.draw_string_outline(f, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, UiTheme.OUTLINE)
	canvas.draw_string(f, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _text_color(color))

# Text vertically centred in `rect`, aligned horizontally by `align`.
func text_in(value: String, rect: Rect2, font_size: int, color := UiTheme.WHITE, bold := false, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0) -> void:
	var f := UiTheme.font(bold)
	var ascent := f.get_ascent(font_size)
	var descent := f.get_descent(font_size)
	var baseline := Vector2(rect.position.x, rect.position.y + (rect.size.y - ascent - descent) / 2.0 + ascent)
	if outline > 0:
		canvas.draw_string_outline(f, baseline, value, align, rect.size.x, font_size, outline, UiTheme.OUTLINE)
	canvas.draw_string(f, baseline, value, align, rect.size.x, font_size, _text_color(color))

# Word-wrapped text; `pos` is the baseline of the first line.
func paragraph(value: String, pos: Vector2, width: float, font_size: int, max_lines := -1, color := UiTheme.WHITE) -> void:
	canvas.draw_multiline_string(UiTheme.font(false), pos, value, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, max_lines, _text_color(color))

func text_width(value: String, font_size: int, bold := false) -> float:
	return UiTheme.font(bold).get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

func _text_color(color: Color) -> Color:
	return UiTheme.WHITE if high_contrast else color

# ---------------------------------------------------------------- images

func texture(tex: Texture2D, rect: Rect2, modulate := Color.WHITE) -> void:
	if tex != null:
		canvas.draw_texture_rect(tex, rect, false, modulate)

# Texture scaled to `height`, keeping aspect ratio, centred on `center`.
func texture_centered(tex: Texture2D, center: Vector2, height: float, modulate := Color.WHITE) -> void:
	if tex == null:
		return
	var w := height * float(tex.get_width()) / float(tex.get_height())
	texture(tex, Rect2(center - Vector2(w, height) / 2.0, Vector2(w, height)), modulate)

func texture_mirrored(tex: Texture2D, rect: Rect2, mirror: bool, modulate := Color.WHITE) -> void:
	if tex == null:
		return
	if not mirror:
		texture(tex, rect, modulate)
		return
	canvas.draw_set_transform(Vector2(rect.position.x * 2.0 + rect.size.x, 0), 0.0, Vector2(-1, 1))
	canvas.draw_texture_rect(tex, rect, false, modulate)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Full-screen background ("cover" fit) with optional darkening.
func background(tex: Texture2D, dim := 0.0) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), UiTheme.BG)
	if tex != null:
		var s := maxf(size.x / tex.get_width(), size.y / tex.get_height())
		var tex_size := Vector2(tex.get_width(), tex.get_height()) * s
		canvas.draw_texture_rect(tex, Rect2((size - tex_size) / 2.0, tex_size), false)
	var extra := 0.25 if high_contrast else 0.0
	if dim + extra > 0.0:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(dim + extra, 0.0, 0.9)))

# ---------------------------------------------------------------- panels

# style: panel, dark, highlight, header, card, card_locked
func panel(rect: Rect2, title := "", style := "panel") -> void:
	if high_contrast and style in ["panel", "highlight"]:
		style = "dark"
	canvas.draw_style_box(UiTheme.panel_box(style), rect)
	if title == "":
		return
	if style == "header":
		text_in(title, Rect2(rect.position.x + 22, rect.position.y, rect.size.x - 44, UiTheme.HEADER_BAND), 15, UiTheme.CYAN, true, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		text(title, rect.position + Vector2(22, 30), 13, UiTheme.CYAN, true)

# Large title bar used at the top of menu-type screens.
func title_bar(title: String, subtitle := "") -> void:
	var rect := Rect2(20, 12, size.x - 40, 76)
	panel(rect)
	text(title, Vector2(44, 50), 28, UiTheme.WHITE, true)
	if subtitle != "":
		text(subtitle, Vector2(46, 74), 13, UiTheme.MUTED)

func progress_bar(rect: Rect2, ratio: float, fill_color := "green") -> void:
	canvas.draw_style_box(UiTheme.panel_box("bar_frame"), rect)
	var inner := rect.grow(-4)
	var fill_w := inner.size.x * clampf(ratio, 0.0, 1.0)
	if fill_w >= 24.0:
		canvas.draw_style_box(UiTheme.bar_fill_box(fill_color), Rect2(inner.position, Vector2(fill_w, inner.size.y)))

func hearts(pos: Vector2, filled: int, total: int, icon_size: float) -> void:
	for i in range(total):
		var tex := UiTheme.item("heart") if i < filled else UiTheme.ui("hud/heart_empty.png")
		texture(tex, Rect2(pos + Vector2(i * (icon_size + 4), 0), Vector2.ONE * icon_size))

func stars(center: Vector2, filled: int, total: int, icon_size: float) -> void:
	var gap := icon_size * 0.15
	var width := total * icon_size + (total - 1) * gap
	var x := center.x - width / 2.0
	for i in range(total):
		var tex := UiTheme.item("star") if i < filled else UiTheme.ui("hud/star_empty.png")
		texture(tex, Rect2(Vector2(x + i * (icon_size + gap), center.y - icon_size / 2.0), Vector2.ONE * icon_size))

# ---------------------------------------------------------------- buttons

# Draws a textured button and registers it for input when `enabled`.
# kind: green, blue, dark, red, orange, cyan, square_blue, square_green, square_red
func button(rect: Rect2, label: String, action: String, kind := "blue", value: Variant = null, enabled := true, icon: Texture2D = null, font_size := 17) -> void:
	var hovered := enabled and rect.has_point(hover_pos)
	var state := "hover" if hovered else ("normal" if enabled else "disabled")
	canvas.draw_style_box(UiTheme.button_box(kind, state), rect)
	# The button art has a drop shadow at the bottom; centre on the face.
	var face := Rect2(rect.position, rect.size - Vector2(0, 5))
	var icon_size := minf(face.size.y * 0.55, 30.0)
	var gap := 10.0 if label != "" else 0.0
	var content_w := text_width(label, font_size, true) + (icon_size + gap if icon != null else 0.0)
	var x := face.position.x + (face.size.x - content_w) / 2.0
	if icon != null:
		texture(icon, Rect2(Vector2(x, face.get_center().y - icon_size / 2.0), Vector2.ONE * icon_size))
		x += icon_size + gap
	var label_color := UiTheme.WHITE if enabled else UiTheme.MUTED
	text_in(label, Rect2(x, face.position.y, content_w, face.size.y), font_size, label_color, true, HORIZONTAL_ALIGNMENT_LEFT, 3)
	if enabled:
		buttons.append({"rect": rect, "action": action, "value": value})

# Invisible clickable area (e.g. a whole level card).
func hit_area(rect: Rect2, action: String, value: Variant = null) -> void:
	buttons.append({"rect": rect, "action": action, "value": value})

func is_hovered(rect: Rect2) -> bool:
	return rect.has_point(hover_pos)
