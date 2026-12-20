class_name UiTheme
extends RefCounted
## Gemeinsamer Pixel-Look für alle Oberflächen: eckige Kästen, kräftige Ränder, wenige Farben.

const C_BG := Color("1d1f23")
const C_PANEL := Color("2a2d33")
const C_PANEL_LIGHT := Color("3a3e46")
const C_RED := Color("d62828")
const C_DARK_RED := Color("8c1c1c")
const C_ORANGE := Color("f77f00")
const C_YELLOW := Color("fcbf49")
const C_CREAM := Color("f2e3b8")
const C_WHITE := Color("f1f1ec")
const C_GREY := Color("8d9199")
const C_GREEN := Color("2a9d4f")

static var _theme: Theme


static func box(bg: Color, border: Color = C_BG, bw: int = 2, pad: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(0)
	s.content_margin_left = pad + 2
	s.content_margin_right = pad + 2
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 16
	t.set_color("font_color", "Label", C_WHITE)
	t.set_color("font_color", "RichTextLabel", C_WHITE)
	t.set_color("default_color", "RichTextLabel", C_WHITE)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := C_PANEL
		var bd := C_BG
		match state:
			"hover": bg = C_PANEL_LIGHT; bd = C_ORANGE
			"pressed": bg = C_DARK_RED; bd = C_YELLOW
			"disabled": bg = C_BG; bd = C_PANEL
			"focus": bg = C_PANEL_LIGHT; bd = C_YELLOW
		t.set_stylebox(state, "Button", box(bg, bd))
	t.set_color("font_color", "Button", C_WHITE)
	t.set_color("font_hover_color", "Button", C_YELLOW)
	t.set_color("font_disabled_color", "Button", C_GREY)
	t.set_stylebox("panel", "PanelContainer", box(C_PANEL, C_BG, 2, 8))
	t.set_stylebox("panel", "Panel", box(C_PANEL, C_BG, 2, 8))
	# Schieberegler
	var track := box(C_BG, C_GREY, 2, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(C_ORANGE, C_ORANGE, 0, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(C_YELLOW, C_YELLOW, 0, 0))
	var grab := Image.create(10, 18, false, Image.FORMAT_RGBA8)
	grab.fill(C_CREAM)
	var tex := ImageTexture.create_from_image(grab)
	t.set_icon("grabber", "HSlider", tex)
	t.set_icon("grabber_highlight", "HSlider", tex)
	t.set_icon("grabber_disabled", "HSlider", tex)
	# Fortschrittsbalken
	t.set_stylebox("background", "ProgressBar", box(C_BG, C_GREY, 2, 0))
	t.set_stylebox("fill", "ProgressBar", box(C_ORANGE, C_ORANGE, 0, 0))
	t.set_color("font_color", "ProgressBar", C_WHITE)
	# Scrollbalken
	t.set_stylebox("scroll", "VScrollBar", box(C_BG, C_BG, 0, 3))
	t.set_stylebox("grabber", "VScrollBar", box(C_GREY, C_GREY, 0, 3))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(C_ORANGE, C_ORANGE, 0, 3))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(C_YELLOW, C_YELLOW, 0, 3))
	# Eingabefeld
	t.set_stylebox("normal", "LineEdit", box(C_BG, C_GREY, 2, 4))
	t.set_stylebox("focus", "LineEdit", box(C_BG, C_ORANGE, 2, 4))
	t.set_stylebox("normal", "ItemList", box(C_BG, C_GREY, 2, 4))
	t.set_stylebox("panel", "ItemList", box(C_BG, C_GREY, 2, 4))
	_theme = t
	return t


static func label(text: String, size: int = 16, color: Color = C_WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Pixel-Knopf mit "3D-Kante" unten (wie ein Spielautomaten-Knopf). col = Grundfarbe.
static func bevel(col: Color, pressed: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = col.darkened(0.45)
	s.border_width_left = 3
	s.border_width_right = 3
	s.border_width_top = 3 if pressed else 2
	s.border_width_bottom = 2 if pressed else 6
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8 if pressed else 5
	s.content_margin_bottom = 4 if pressed else 7
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 0 if pressed else 2
	s.shadow_offset = Vector2(0, 3)
	return s


static func big_button(text: String, min_size: Vector2 = Vector2.ZERO, col: Color = C_RED, font: int = 20) -> Button:
	var b := button(text, min_size)
	b.add_theme_stylebox_override("normal", bevel(col))
	b.add_theme_stylebox_override("hover", bevel(col.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", bevel(col.darkened(0.1), true))
	b.add_theme_stylebox_override("focus", bevel(col.lightened(0.18)))
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color", C_WHITE)
	b.add_theme_color_override("font_hover_color", C_WHITE)
	b.add_theme_color_override("font_pressed_color", C_CREAM)
	b.add_theme_color_override("font_outline_color", col.darkened(0.6))
	b.add_theme_constant_override("outline_size", 6)
	# kleiner Hüpfer beim Drüberfahren
	b.mouse_entered.connect(func() -> void:
		b.pivot_offset = b.size / 2.0
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.08)
		tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.08))
	b.mouse_exited.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1))
	return b


static func button(text: String, min_size: Vector2 = Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func() -> void: Sfx.play("ui_hover"))
	b.pressed.connect(func() -> void: Sfx.play("ui_click"))
	return b
