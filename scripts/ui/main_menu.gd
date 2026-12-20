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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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

	_logo = TextureRect.new()
	_logo.texture = load("res://assets/ui/logo.png")
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.position = Vector2(36, 22)
	add_child(_logo)

	var sub := UiTheme.label("Brandschutz spielend lernen", 16, UiTheme.C_CREAM)
	sub.position = Vector2(44, 168)
	add_child(sub)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	_menu.position = Vector2(44, 205)
	add_child(_menu)
	_main_buttons()

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.position = Vector2(440, 28)
	_panel.custom_minimum_size = Vector2(480, 0)
	add_child(_panel)

	var ver := UiTheme.label("Godot 4 · 8-Bit · JWSL-Wettbewerb 2026/27", 12, UiTheme.C_CREAM)
	ver.position = Vector2(10, 515)
	add_child(ver)


func _main_buttons() -> void:
	for c in _menu.get_children():
		c.queue_free()
	var play := UiTheme.button("Spielen", Vector2(260, 40))
	play.pressed.connect(func() -> void:
		Sfx.play("ui_confirm")
		Game.goto_scene_with_loading(Game.LOBBY_SCENE))
	_menu.add_child(play)
	for entry: Array in [["Einstellungen", "_show_settings"], ["Credits", "_show_credits"]]:
		var b := UiTheme.button(entry[0], Vector2(260, 34))
		b.pressed.connect(Callable(self, entry[1]))
		_menu.add_child(b)
	var quit := UiTheme.button("Beenden", Vector2(260, 34))
	quit.pressed.connect(func() -> void: get_tree().quit())
	_menu.add_child(quit)


func _clear_panel() -> VBoxContainer:
	for c in _panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_panel.visible = true
	return v


func _close_button(v: VBoxContainer) -> void:
	var close := UiTheme.button("Schließen")
	close.pressed.connect(func() -> void:
		Sfx.play("ui_back")
		_panel.visible = false)
	v.add_child(close)


func _show_settings() -> void:
	var v := _clear_panel()
	v.add_child(UiTheme.label("Einstellungen", 22, UiTheme.C_YELLOW))
	v.add_child(SettingsPanel.new())
	_close_button(v)


func _show_credits() -> void:
	var v := _clear_panel()
	v.add_child(UiTheme.label("Credits", 22, UiTheme.C_YELLOW))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(450, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(CreditsPanel.new())
	v.add_child(sc)
	_close_button(v)


func _process(delta: float) -> void:
	_t += delta
	_logo.position.y = 22.0 + roundf(sin(_t * 1.6) * 2.0) * 2.0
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
	var horizon := 105.0
	var park := 146.0
	var k := clampf(_t / 4.5, 0.0, 1.0)
	var arrive := 1.0 - pow(1.0 - k, 3.0)
	var fx := -44.0 + (park + 44.0) * arrive
	var moving := k < 1.0
	var fy := horizon + 4.0 + (0.0 if not moving else (1.0 if int(_t * 10.0) % 2 == 0 else 0.0))
	var red := Color("d62828")
	_px(fx, fy - 8, 32, 8, red)
	_px(fx + 22, fy - 14, 10, 6, red)
	_px(fx + 24, fy - 13, 7, 3, Color("8ecae6"))
	_px(fx + 2, fy - 5, 18, 1, Color("f1f1ec"))
	_px(fx + 2, fy - 2, 18, 1, Color("8c1c1c"))
	# Leiter auf dem Dach
	_px(fx + 1, fy - 10, 20, 1, Color("c9ccd6"))
	for lx in range(0, 20, 4):
		_px(fx + 1 + lx, fy - 11, 1, 1, Color("c9ccd6"))
	# Wechselndes Blaulicht mit Lichtschein
	var on := int(_t * 4.0) % 2 == 0
	_px(fx + 10, fy - 11, 6, 3, Color("2b6cb0") if on else Color("162a4a"))
	if on:
		_px(fx + 10, fy - 10, 6, 1, Color("8ecae6"))
		_fx.draw_rect(Rect2((fx + 6.0) * 4.0, (fy - 16.0) * 4.0, 56, 24), Color(0.3, 0.55, 1.0, 0.18))
	else:
		_px(fx + 8, fy - 12, 2, 2, Color(0.9, 0.2, 0.2, 0.9))
	# Räder drehen sich (Speichenkreuz)
	for wx in [fx + 6.0, fx + 25.0]:
		_px(wx - 3, fy - 3, 7, 7, Color("1d1f23"))
		_px(wx - 1, fy - 1, 3, 3, Color("55586a"))
		var ph := int(_t * (14.0 if moving else 0.0)) % 2
		if ph == 0:
			_px(wx - 1, fy - 3, 3, 1, Color("8a8d9a"))
		else:
			_px(wx - 3, fy - 1, 1, 3, Color("8a8d9a"))
	# Staub beim Bremsen und Fahren
	if moving:
		for i in 4:
			var d := fmod(_t * 3.0 + i * 0.27, 1.0)
			_px(fx - 3.0 - d * 12.0, fy - 1.0 - d * 4.0, 2, 2, Color(0.5, 0.5, 0.6, 0.5 * (1.0 - d)))
	else:
		# Wasserstrahl: laufende Tropfen auf dem Bogen zum brennenden Haus
		for i in 36:
			var tt := fmod(_t * 0.9 + i / 36.0, 1.0)
			var ax := fx + 8.0 + tt * 38.0
			var ay := fy - 12.0 - 4.0 * tt * (1.0 - tt) * 24.0 + tt * 8.0
			var c := Color("8ecae6") if i % 3 != 0 else Color("f1f1ec")
			_px(ax, ay, 1, 1, c)
		# Dampf, wo das Wasser auf das Haus trifft
		for i in 5:
			var d2 := fmod(_t * 0.7 + i * 0.2, 1.0)
			_px(fx + 46.0 + sin(_t * 3.0 + i) * 2.0, fy - 12.0 - d2 * 12.0, 2, 2, Color(0.85, 0.9, 0.95, 0.6 * (1.0 - d2)))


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
