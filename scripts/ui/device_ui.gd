class_name DeviceUI
extends RefCounted
## Gemeinsames Aussehen für Tablet und Handy (FireOS): Gehäuse, Kamera, Statusleiste, App-Kopf, Knöpfe.

const SCREEN := Color("142033")


## Baut ein Gerät mitten auf den Bildschirm. kind: "tablet" oder "phone".
static func build(parent: Control, kind: String, app_title: String) -> Dictionary:
	var phone := kind == "phone"
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	# Gehäuse mit dickem Rand und Kamera
	var frame := PanelContainer.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("1b1c21")
	fs.border_color = Color("5a5f6b")
	fs.set_border_width_all(4)
	fs.set_corner_radius_all(44 if phone else 34)
	fs.content_margin_left = 14 if phone else 28
	fs.content_margin_right = 14 if phone else 28
	fs.content_margin_top = 12 if phone else 14
	fs.content_margin_bottom = 16 if phone else 14
	fs.shadow_color = Color(0, 0, 0, 0.5)
	fs.shadow_size = 18
	frame.add_theme_stylebox_override("panel", fs)
	c.add_child(frame)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 8)
	frame.add_child(fv)
	var cam_row := CenterContainer.new()
	fv.add_child(cam_row)
	var cam := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color("050507")
	cs.set_corner_radius_all(8)
	cam.add_theme_stylebox_override("panel", cs)
	cam.custom_minimum_size = Vector2(80, 12) if phone else Vector2(10, 10)
	cam_row.add_child(cam)
	var screen := PanelContainer.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = SCREEN
	ss.set_corner_radius_all(22 if phone else 14)
	ss.content_margin_left = 16
	ss.content_margin_right = 16
	ss.content_margin_top = 10
	ss.content_margin_bottom = 16
	screen.add_theme_stylebox_override("panel", ss)
	fv.add_child(screen)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if phone else 10)
	v.custom_minimum_size = Vector2(300, 410) if phone else Vector2(640, 360)
	screen.add_child(v)
	# Statusleiste
	var sb := HBoxContainer.new()
	var tm := UiTheme.label(Time.get_time_string_from_system().substr(0, 5), 13, Color("c9d2e3"))
	sb.add_child(tm)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.add_child(sp)
	sb.add_child(UiTheme.label("FireOS   FireNet ▂▄▆   87 %", 13, Color("c9d2e3")))
	v.add_child(sb)
	# App-Kopf
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(PixelIcons.rect("flame", 22))
	head.add_child(UiTheme.label(app_title, 20, UiTheme.C_YELLOW))
	v.add_child(head)
	var line := ColorRect.new()
	line.color = Color("2c3c58")
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	if phone:
		# Home-Balken unten
		var hb_row := CenterContainer.new()
		fv.add_child(hb_row)
		var hb := ColorRect.new()
		hb.color = Color("6b7080")
		hb.custom_minimum_size = Vector2(110, 5)
		hb_row.add_child(hb)
	frame.pivot_offset = Vector2(200, 300)
	frame.modulate.a = 0.0
	frame.position.y += 40
	var tw := frame.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "modulate:a", 1.0, 0.18)
	return {"layer": layer, "v": v, "head": head, "screen": screen, "frame": frame}


static func button(text: String, col: Color = Color("22324d"), h: float = 46.0) -> Button:
	var b := UiTheme.button(text, Vector2(0, h))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.lightened(0.12) if st == "hover" else (col.darkened(0.2) if st == "pressed" else col)
		sb.border_color = col.lightened(0.35) if st != "hover" else UiTheme.C_YELLOW
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(st, sb)
	for fc: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(fc, UiTheme.C_WHITE)
	b.add_theme_font_size_override("font_size", 16)
	return b
