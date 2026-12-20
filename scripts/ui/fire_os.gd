class_name FireOS
extends Control
## FireOS: der Desktop auf deinem Tablet (siehe TabletOS). Programme öffnen sich in verschiebbaren Fenstern.

signal shutdown_requested
signal mission_requested(index: int)

var _wins: Control
var _open: Dictionary = {}
var _start_menu: PanelContainer
var _clock: Label
var _boot: Control
var _t := 0.0
var _booted := false
var _closing := false
var _taskbar_btns: HBoxContainer
var quick_start := false   # Tablet: kein langer Startbildschirm, sofort der Desktop


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	FireApps.start_mission = func(i: int) -> void: _request_mission(i)
	FireApps.open_app = func(id: String) -> void: open_app(id)
	_build_desktop()
	if quick_start:
		_booted = true
		_open_default.call_deferred()
	else:
		_build_boot()
		Sfx.play("os_boot")


func _build_desktop() -> void:
	# Hintergrund: Nachthimmel-Verlauf, großes FireOS-Logo und Löschi als Wasserzeichen
	var grad := Gradient.new()
	grad.set_color(0, Color("1b1530"))
	grad.set_color(1, Color("5a1a24"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var wall := TextureRect.new()
	wall.texture = gt
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_SCALE
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall)
	var lo := TextureRect.new()
	lo.texture = load("res://assets/ui/loeschi.png")
	lo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lo.size = Vector2(180, 240)
	lo.position = Vector2(740, 200)
	lo.modulate = Color(1, 1, 1, 0.13)
	lo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lo)
	var flame := PixelFlame.new()
	flame.cell = 8
	flame.strength = 0.5
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flame)
	_anchor_bottom(flame, 110, 32)

	var mark := UiTheme.label("FireOS", 72, Color(1, 0.55, 0.2, 0.16))
	mark.position = Vector2(600, 40)
	add_child(mark)

	# Desktop-Symbole
	var icons := GridContainer.new()
	icons.columns = 2
	icons.position = Vector2(14, 12)
	icons.add_theme_constant_override("v_separation", 10)
	add_child(icons)
	for a: Dictionary in FireApps.APPS:
		icons.add_child(_icon(a))

	_wins = Control.new()
	_wins.anchor_right = 1.0
	_wins.anchor_bottom = 1.0
	_wins.offset_bottom = -32
	_wins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wins)

	# Taskleiste
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiTheme.box(Color("1d1f23"), UiTheme.C_ORANGE, 2, 3))
	bar.custom_minimum_size = Vector2(0, 32)
	add_child(bar)
	_anchor_bottom(bar, 32, 0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	bar.add_child(h)
	var start := UiTheme.big_button("FireOS", Vector2(96, 26), UiTheme.C_RED, 15)
	start.icon = PixelIcons.tex("flame")
	start.expand_icon = false
	start.pressed.connect(_toggle_start)
	h.add_child(start)
	_taskbar_btns = HBoxContainer.new()
	_taskbar_btns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_taskbar_btns)
	h.add_child(UiTheme.label(Game.player_name, 14, UiTheme.C_GREY))
	_clock = UiTheme.label("", 15, UiTheme.C_CREAM)
	h.add_child(_clock)

	# Startmenü
	_start_menu = PanelContainer.new()
	_start_menu.visible = false
	_start_menu.position = Vector2(4, 540 - 32 - 300)
	add_child(_start_menu)
	var sv := VBoxContainer.new()
	_start_menu.add_child(sv)
	for a: Dictionary in FireApps.APPS:
		var b := UiTheme.button(str(a["name"]).replace("-\n", "-"), Vector2(220, 30))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			_start_menu.visible = false
			open_app(a["id"]))
		sv.add_child(b)
	sv.add_child(HSeparator.new())
	var off := UiTheme.button("Tablet weglegen" if quick_start else "Herunterfahren", Vector2(220, 30))
	off.add_theme_color_override("font_color", UiTheme.C_RED)
	off.pressed.connect(shutdown)
	sv.add_child(off)


func _anchor_bottom(c: Control, top: float, bottom: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0.0
	c.offset_right = 0.0
	c.offset_top = -top
	c.offset_bottom = -bottom


func _icon(a: Dictionary) -> Control:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(96, 76)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(46, 46)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := UiTheme.bevel(Color(str(a["color"])))
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 5
	sb.content_margin_bottom = 7
	box.add_theme_stylebox_override("panel", sb)
	box.add_child(PixelIcons.rect(str(a.get("icon", "box")), 30))
	v.add_child(box)
	b.mouse_entered.connect(func() -> void:
		box.pivot_offset = box.size / 2.0
		var tw := box.create_tween()
		tw.tween_property(box, "scale", Vector2(1.15, 1.15), 0.08)
		tw.tween_property(box, "scale", Vector2(1.08, 1.08), 0.08))
	b.mouse_exited.connect(func() -> void: box.create_tween().tween_property(box, "scale", Vector2.ONE, 0.1))
	if a["id"] == "mail" and FireApps.unread_count() > 0:
		var dot := UiTheme.label(" %d " % FireApps.unread_count(), 13, UiTheme.C_WHITE)
		dot.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.C_RED, UiTheme.C_BG, 2, 0))
		dot.position = Vector2(62, 0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dot)
	var l := UiTheme.label(str(a["name"]).replace("-\n", "-"), 13, UiTheme.C_WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", UiTheme.C_BG)
	l.add_theme_constant_override("outline_size", 4)
	v.add_child(l)
	b.mouse_entered.connect(func() -> void: Sfx.play("ui_hover"))
	b.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		open_app(a["id"]))
	return b


const BOOT_LINES := [
	"FireOS BIOS v1.12  (c) BrandNeu Versand GmbH",
	"Speichertest ........ 640 KB OK",
	"Rauchmelder-Modul ... bereit",
	"Sprinkler-Treiber ... geladen",
	"Fluchtweg-Dienst .... aktiv",
	"Brandschutz-Pass .... gefunden",
	"Starte Desktop ...",
]


func _build_boot() -> void:
	_boot = ColorRect.new()
	(_boot as ColorRect).color = Color("0b0a12")
	_boot.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_boot)
	# Flammen wachsen unten mit dem Fortschritt
	var fl := PixelFlame.new()
	fl.cell = 8
	fl.strength = 0.0
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boot.add_child(fl)
	fl.position = Vector2(0, 360)
	fl.size = Vector2(960, 180)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/loeschi.png")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.custom_minimum_size = Vector2(72, 96)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(444, 50)
	logo.size = Vector2(72, 96)
	logo.modulate.a = 0.0
	_boot.add_child(logo)
	var t := UiTheme.label("FireOS", 56, UiTheme.C_ORANGE)
	t.add_theme_color_override("font_outline_color", UiTheme.C_DARK_RED)
	t.add_theme_constant_override("outline_size", 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, 150)
	t.size = Vector2(960, 70)
	t.modulate.a = 0.0
	_boot.add_child(t)
	var log := Label.new()
	log.position = Vector2(60, 250)
	log.size = Vector2(500, 150)
	log.add_theme_font_size_override("font_size", 14)
	log.add_theme_color_override("font_color", Color("5fd37a"))
	_boot.add_child(log)
	# Fortschrittsbalken aus Blöcken
	var bar_bg := ColorRect.new()
	bar_bg.color = Color("23252b")
	bar_bg.position = Vector2(280, 440)
	bar_bg.size = Vector2(400, 22)
	_boot.add_child(bar_bg)
	var blocks: Array[ColorRect] = []
	for i in 20:
		var b := ColorRect.new()
		b.color = UiTheme.C_ORANGE
		b.position = Vector2(284 + i * 19.6, 444)
		b.size = Vector2(16, 14)
		b.visible = false
		_boot.add_child(b)
		blocks.append(b)
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(t, "modulate:a", 1.0, 0.3)
	var total := 2.6
	tw.parallel().tween_method(func(k: float) -> void:
		var n := int(k * 20.0)
		for i in blocks.size():
			if i < n and not blocks[i].visible:
				blocks[i].visible = true
				Sfx.play("key_tick", 0.8 + k * 0.8, -12.0)
		fl.strength = k * 0.5
		var shown := int(k * (BOOT_LINES.size() + 0.99))
		log.text = "\n".join(BOOT_LINES.slice(0, mini(shown, BOOT_LINES.size()))), 0.0, 1.0, total)
	tw.tween_interval(0.25)
	tw.tween_property(_boot, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		_boot.queue_free()
		_booted = true
		_open_default())


func _open_default() -> void:
	var dbg_app := OS.get_environment("LNA_OS_APP")
	if dbg_app != "":
		open_app(dbg_app)
	elif FireApps.unread_count() > 0:
		open_app("mail")
	else:
		open_app("missions")


func open_app(id: String) -> void:
	if _closing:
		return
	if _open.has(id) and is_instance_valid(_open[id]):
		_focus(_open[id])
		return
	var def: Dictionary = {}
	for a: Dictionary in FireApps.APPS:
		if a["id"] == id:
			def = a
	var win := FireWindow.new()
	_wins.add_child(win)
	var sz: Vector2 = def["size"]
	win.setup(id, FireApps.title_of(id), FireApps.build(id), sz)
	var n := _open.size()
	win.position = Vector2(222 + n * 24, 14 + n * 22)
	win.close_requested.connect(_close_win)
	win.focused.connect(_focus)
	_open[id] = win
	Sfx.play("window_open")
	win.modulate.a = 0.0
	create_tween().tween_property(win, "modulate:a", 1.0, 0.12)
	_refresh_taskbar()


func _close_win(win: FireWindow) -> void:
	Sfx.play("window_close")
	_open.erase(win.app_id)
	win.queue_free()
	_refresh_taskbar()


func _focus(win: FireWindow) -> void:
	_wins.move_child(win, -1)


func _refresh_taskbar() -> void:
	for c in _taskbar_btns.get_children():
		c.queue_free()
	for id: String in _open:
		var b := UiTheme.button(FireApps.title_of(id))
		var w: FireWindow = _open[id]
		b.pressed.connect(func() -> void: _focus(w))
		_taskbar_btns.add_child(b)


func _toggle_start() -> void:
	_start_menu.visible = not _start_menu.visible
	Sfx.play("window_open" if _start_menu.visible else "window_close")


func _request_mission(i: int) -> void:
	if _closing:
		return
	var m: Dictionary = Game.MISSIONS[i]
	if not ResourceLoader.exists(Game.MISSION_SCENES[i]):
		Sfx.play("ui_error")
		return
	_closing = true
	Sfx.play("ui_confirm")
	var fade := ColorRect.new()
	fade.color = Color("0b0a12")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.modulate.a = 0.0
	add_child(fade)
	var l := UiTheme.label("%s · %s\nEinsatz wird gestartet ..." % [m["id"], m["titel"]], 26, UiTheme.C_ORANGE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(180, 230)
	l.size = Vector2(600, 80)
	fade.add_child(l)
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.4)
	tw.tween_interval(0.6)
	tw.tween_callback(func() -> void: mission_requested.emit(i))


func shutdown() -> void:
	if _closing:
		return
	_closing = true
	if not quick_start:
		Sfx.play("os_shutdown")
	var fade := ColorRect.new()
	fade.color = Color("0b0a12")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.modulate.a = 0.0
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.18 if quick_start else 0.5)
	tw.tween_interval(0.05 if quick_start else 0.25)
	tw.tween_callback(func() -> void: shutdown_requested.emit())


func _unhandled_input(event: InputEvent) -> void:
	if _booted and event.is_action_pressed("pause"):
		if _start_menu.visible:
			_start_menu.visible = false
		else:
			shutdown()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	_clock.text = Time.get_time_string_from_system().substr(0, 5)
	queue_redraw()


func _draw() -> void:
	# Hintergrund: Farbstufen von dunkel nach glühend
	var bands := 12
	for i in bands:
		var k := float(i) / (bands - 1)
		draw_rect(Rect2(0, i * (540.0 / bands), 960, 540.0 / bands + 1), Color("160a12").lerp(Color("7a1f1a"), pow(k, 1.7)))
