extends Control
## Titelbildschirm: Pixel-Stadt bei Nacht, animierte Sterne und Flammen, Logo, Hauptmenü, Einstellungen, Credits.

var _t := 0.0
var _stars: Array[Vector3] = []
var _panel: PanelContainer
var _scroll: ScrollContainer
var _menu: VBoxContainer
var _logo: TextureRect
var _shoot: Vector3 = Vector3(-1, 0, 0)   # x, y, Lebensdauer
var _shoot_next := 4.0
var _fx: Control


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Game.set_look(false)
	Sfx.play_music("theme_menu", 1.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		_stars.append(Vector3(floorf(rng.randf() * 240.0) * 4.0, floorf(rng.randf() * 55.0) * 4.0, rng.randf() * TAU))

	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/menu_bg.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Zeichenebene für Sterne, Rauch und das animierte Feuerwehrauto (muss über dem Hintergrundbild liegen)
	_fx = Control.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)

	var flame := PixelFlame.new()
	flame.cell = 8
	flame.strength = 0.42
	flame.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	flame.offset_top = -64
	flame.offset_bottom = 0
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flame)

	# Brennendes Haus rechts neben dem Feuerwehrauto: animierte Flammen auf Dach und in den Fenstern
	for f: Array in [[Rect2(790, 250, 132, 90), 1.0, 6], [Rect2(800, 330, 112, 76), 0.8, 6], [Rect2(770, 392, 160, 44), 0.7, 4]]:
		var fl := PixelFlame.new()
		fl.cell = f[2]
		fl.strength = f[1]
		fl.position = (f[0] as Rect2).position
		fl.size = (f[0] as Rect2).size
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fl)

	# Logo mittig oben (doppelt so groß, scharfe Pixel)
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/ui/logo.png")
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var ls := (_logo.texture as Texture2D).get_size()
	_logo.size = Vector2(ls.x / ls.y * 140.0, 140.0)
	_logo.position = Vector2((960.0 - _logo.size.x) / 2.0, 14)
	add_child(_logo)

	var sub := UiTheme.label("Brandschutz spielend lernen", 18, UiTheme.C_CREAM)
	sub.add_theme_color_override("font_outline_color", UiTheme.C_BG)
	sub.add_theme_constant_override("outline_size", 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(960, 24)
	sub.position = Vector2(0, 160)
	add_child(sub)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	_menu.custom_minimum_size = Vector2(230, 0)
	_menu.position = Vector2((960.0 - 230.0) / 2.0, 200)
	add_child(_menu)
	_main_buttons()

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.12, 0.1, 0.16, 0.96), UiTheme.C_ORANGE, 4, 14))
	_panel.custom_minimum_size = Vector2(560, 0)
	add_child(_panel)
	if OS.get_environment("LNA_MENU") == "credits":
		_show_credits.call_deferred()
	elif OS.get_environment("LNA_MENU") == "settings":
		_show_settings.call_deferred()


func _main_buttons() -> void:
	for c in _menu.get_children():
		c.queue_free()
	var play := UiTheme.big_button("Spielen", Vector2(230, 50), UiTheme.C_RED, 26)
	play.pressed.connect(func() -> void:
		Sfx.play("ui_confirm")
		Game.goto_scene_with_loading(Game.LOBBY_SCENE))
	_menu.add_child(play)
	for entry: Array in [["Einstellungen", "_show_settings", Color("e07a10")], ["Credits", "_show_credits", Color("2f7fc1")]]:
		var b := UiTheme.big_button(entry[0], Vector2(230, 40), entry[2], 19)
		b.pressed.connect(Callable(self, entry[1]))
		_menu.add_child(b)
	var quit := UiTheme.big_button("Beenden", Vector2(230, 40), Color("4a4f5c"), 19)
	quit.pressed.connect(func() -> void: get_tree().quit())
	if not OS.has_feature("web"):   # im Browser schließt man einfach den Tab
		_menu.add_child(quit)


func _clear_panel() -> VBoxContainer:
	for c in _panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_panel.visible = true
	_menu.visible = false
	_center_panel.call_deferred()
	return v


func _center_panel() -> void:
	_panel.reset_size()
	_panel.position = ((Vector2(960, 540) - _panel.size) / 2.0).floor()


func _close_button(v: VBoxContainer) -> void:
	var close := UiTheme.big_button("Zurück", Vector2(180, 40), Color("4a4f5c"), 18)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		Sfx.play("ui_back")
		_panel.visible = false
		_menu.visible = true)
	v.add_child(close)


func _show_settings() -> void:
	var v := _clear_panel()
	v.add_child(_title("Einstellungen"))
	v.add_child(SettingsPanel.new())
	_close_button(v)


func _show_credits() -> void:
	var v := _clear_panel()
	v.add_child(_title("Credits"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 380)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(CreditsPanel.new())
	v.add_child(sc)
	_close_button(v)


func _title(text: String) -> Label:
	var l := UiTheme.label(text, 26, UiTheme.C_YELLOW)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", UiTheme.C_DARK_RED)
	l.add_theme_constant_override("outline_size", 8)
	return l


func _process(delta: float) -> void:
	_t += delta
	_logo.position.y = 14.0 + roundf(sin(_t * 1.6) * 2.0) * 2.0
	_shoot_next -= delta
	if _shoot_next <= 0.0 and _shoot.z <= 0.0:
		_shoot = Vector3(randf_range(300.0, 800.0), randf_range(20.0, 120.0), 0.9)
		_shoot_next = randf_range(5.0, 11.0)
	if _shoot.z > 0.0:
		_shoot.z -= delta
		_shoot.x -= 420.0 * delta
		_shoot.y += 170.0 * delta
	_fx.queue_redraw()


func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	# Zeichnet im 240x135-Pixelraster (Faktor 4), damit alles zum Hintergrund passt
	_fx.draw_rect(Rect2(floorf(x) * 4.0, floorf(y) * 4.0, w * 4.0, h * 4.0), c)


func _draw_truck() -> void:
	## Alles in 4-px-Rasterpunkten. Das Auto kommt von links, bremst, die Leiter fährt hoch,
	## ein Feuerwehrmann steigt aus und löscht mit dem Schlauch.
	var gy := 109.0                      # Unterkante der Räder (Straße)
	var park := 150.0
	var dur := 4.2
	var k := clampf(_t / dur, 0.0, 1.0)
	var arrive := 1.0 - pow(1.0 - k, 3.0)
	var fx := -48.0 + (park + 48.0) * arrive
	var moving := k < 1.0
	var tp := maxf(_t - dur, 0.0)         # Zeit seit dem Anhalten
	var bob := 0.0
	if moving:
		bob = 1.0 if int(_t * 9.0) % 2 == 0 else 0.0
	elif tp < 0.35:
		bob = 1.0                          # Bremsnicken
	var red := Color("d62828")
	var dred := Color("8c1c1c")
	var grey := Color("c9ccd6")
	var dark := Color("1d1f23")
	var y0 := gy + bob
	# Scheinwerferkegel beim Fahren
	if moving:
		for i in 6:
			_px(fx + 41 + i * 2, y0 - 8 - i * 0.5, 2, 2 + i, Color(1.0, 0.95, 0.6, 0.18 - i * 0.025))
	# Fahrgestell und Aufbau
	_px(fx, y0 - 5, 40, 2, dark)
	_px(fx, y0 - 16, 29, 11, red)
	_px(fx, y0 - 16, 29, 1, Color("e85d4a"))
	for sx in [2.0, 11.0, 20.0]:            # Rollläden der Gerätefächer
		_px(fx + sx, y0 - 14, 7, 7, grey)
		for ly in range(0, 7, 2):
			_px(fx + sx, y0 - 14 + ly, 7, 1, Color("9aa0aa"))
	_px(fx, y0 - 6, 29, 1, Color("f1f1ec"))
	for sx in range(0, 29, 4):              # Warnstreifen
		_px(fx + sx, y0 - 6, 2, 1, Color("fcbf49"))
	# Fahrerhaus
	_px(fx + 29, y0 - 17, 10, 12, red)
	_px(fx + 39, y0 - 13, 1, 8, dred)
	_px(fx + 31, y0 - 16, 7, 5, Color("8ecae6"))
	_px(fx + 31, y0 - 16, 7, 1, Color("c4e6f5"))
	if moving or tp < 0.9:                  # Fahrer, bis er aussteigt
		_px(fx + 34, y0 - 14, 2, 1, Color("fcbf49"))
		_px(fx + 34, y0 - 13, 2, 2, Color("f2c7a5"))
	_px(fx + 30, y0 - 9, 2, 1, dred)        # Türgriff
	_px(fx + 39, y0 - 8, 1, 2, Color("fff3b0"))   # Scheinwerfer
	_px(fx + 38, y0 - 5, 3, 2, grey)        # Stoßstange
	# Blaulicht auf dem Fahrerhaus, abwechselnd links/rechts
	var ph := int(_t * 6.0) % 2
	_px(fx + 30, y0 - 19, 3, 2, Color("3a8dff") if ph == 0 else Color("16305a"))
	_px(fx + 35, y0 - 19, 3, 2, Color("3a8dff") if ph == 1 else Color("16305a"))
	var gx := fx + (31.5 if ph == 0 else 36.5)
	_fx.draw_circle(Vector2(gx * 4.0, (y0 - 18.0) * 4.0), 34.0, Color(0.25, 0.5, 1.0, 0.16))
	_fx.draw_circle(Vector2(gx * 4.0, (y0 - 18.0) * 4.0), 16.0, Color(0.5, 0.75, 1.0, 0.25))
	# Drehleiter: liegt beim Fahren, richtet sich nach dem Anhalten auf
	var lift := clampf((tp - 0.5) / 1.6, 0.0, 1.0)
	lift = lift * lift * (3.0 - 2.0 * lift)
	var ang := deg_to_rad(-2.0 - 26.0 * lift)
	var pv := Vector2(fx + 4, y0 - 17)
	var dir := Vector2(cos(ang), sin(ang))
	var nrm := Vector2(-dir.y, dir.x)
	_px(fx + 2, y0 - 18, 5, 2, Color("6b6f7a"))   # Drehkranz
	for i in 30:
		var a := pv + dir * i
		var b := a - nrm * 2.0
		_px(a.x, a.y, 1, 1, grey)
		_px(b.x, b.y, 1, 1, grey)
		if i % 3 == 0:
			var m := a - nrm * 1.0
			_px(m.x, m.y, 1, 1, Color("9aa0aa"))
	# Räder mit Speichen, die sich beim Fahren drehen
	for wx in [fx + 6.0, fx + 22.0, fx + 33.0]:
		_px(wx - 3, gy - 6, 7, 6, dark)
		_px(wx - 2, gy - 7, 5, 1, dark)
		_px(wx - 1, gy - 4, 3, 2, Color("55586a"))
		var sp := int(_t * 16.0) % 4 if moving else 0
		match sp:
			0: _px(wx - 2, gy - 3, 5, 1, Color("8a8d9a"))
			1: _px(wx, gy - 5, 1, 4, Color("8a8d9a"))
			2: _px(wx - 1, gy - 4, 1, 1, Color("8a8d9a")); _px(wx + 1, gy - 2, 1, 1, Color("8a8d9a"))
			3: _px(wx + 1, gy - 4, 1, 1, Color("8a8d9a")); _px(wx - 1, gy - 2, 1, 1, Color("8a8d9a"))
	# Staubwölkchen hinter dem Auto
	if moving:
		for i in 5:
			var d := fmod(_t * 3.0 + i * 0.21, 1.0)
			_px(fx - 3.0 - d * 14.0, gy - 2.0 - d * 5.0, 2, 2, Color(0.55, 0.55, 0.65, 0.5 * (1.0 - d)))
		return
	# Feuerwehrmann steigt aus und läuft nach vorn
	if tp < 0.9:
		return
	var walk := clampf((tp - 0.9) / 1.2, 0.0, 1.0)
	var mx := fx + 40.0 + 2.5 * walk
	var step := int(tp * 8.0) % 2 if walk < 1.0 else 0
	_px(mx, gy - 4, 1, 4 - step, Color("2b2d42"))
	_px(mx + 1, gy - 4, 1, 3 + step, Color("2b2d42"))
	_px(mx - 0.0, gy - 8, 3, 4, Color("23395b"))
	_px(mx, gy - 6, 3, 1, Color("fcbf49"))
	_px(mx, gy - 10, 3, 2, Color("f2c7a5"))
	_px(mx - 0.0, gy - 11, 3, 1, Color("fcbf49"))
	_px(mx - 1, gy - 10, 1, 1, Color("fcbf49"))
	# Schlauch vom Auto zum Feuerwehrmann
	for i in int(mx - fx - 38.0):
		_px(fx + 38.0 + i, gy - 1, 1, 1, Color("c96f2d"))
	if walk < 1.0:
		return
	_px(mx + 3, gy - 7, 2, 1, Color("9aa0aa"))   # Strahlrohr
	# Wasserstrahl im Bogen zum brennenden Haus
	var sx := mx + 5.0
	var sy := gy - 7.0
	var ex := 206.0
	var ey := 88.0
	var on := clampf((tp - 2.2) / 0.6, 0.0, 1.0)
	for i in 44:
		var tt := fmod(_t * 1.1 + i / 44.0, 1.0)
		if tt > on:
			continue
		var ax := sx + (ex - sx) * tt
		var ay := sy + (ey - sy) * tt - 4.0 * 13.0 * tt * (1.0 - tt)
		_px(ax, ay, 1, 1, Color("8ecae6") if i % 3 != 0 else Color("f1f1ec"))
	if on >= 1.0:
		for i in 6:
			var d2 := fmod(_t * 0.7 + i / 6.0, 1.0)
			_px(ex + sin(_t * 3.0 + i) * 2.0, ey - d2 * 14.0, 2, 2, Color(0.85, 0.9, 0.95, 0.55 * (1.0 - d2)))


func _draw_fx() -> void:
	_draw_truck()
	# Rauchsäule über dem brennenden Haus
	for i in 9:
		var k := fmod(_t * 0.28 + i / 9.0, 1.0)
		var sz := 12.0 + k * 26.0
		var px := floorf((850.0 + sin(_t * 0.9 + i * 1.7) * 14.0 + k * 40.0) / 4.0) * 4.0
		var py := floorf((262.0 - k * 210.0) / 4.0) * 4.0
		_fx.draw_rect(Rect2(px, py, sz, sz), Color(0.16, 0.14, 0.2, 0.55 * (1.0 - k)))
	# Sterne funkeln im Takt, Mond-Schimmer, Sternschnuppe: alles aus Rechtecken
	for s in _stars:
		var tw := 0.5 + 0.5 * sin(_t * 2.2 + s.z)
		if tw > 0.35:
			_fx.draw_rect(Rect2(s.x, s.y, 4, 4), Color(1, 1, 0.9, 0.25 + 0.6 * tw))
	if _shoot.z > 0.0:
		for i in 6:
			_fx.draw_rect(Rect2(floorf((_shoot.x + i * 16.0) / 4.0) * 4.0, floorf((_shoot.y - i * 6.0) / 4.0) * 4.0, 4, 4), Color(1, 0.95, 0.8, 1.0 - i * 0.16))
