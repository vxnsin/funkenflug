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


static func button(text: String, min_size: Vector2 = Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func() -> void: Sfx.play("ui_hover"))
	b.pressed.connect(func() -> void: Sfx.play("ui_click"))
	return b
