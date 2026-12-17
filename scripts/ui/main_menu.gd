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
	queue_redraw()


func _draw() -> void:
	# Rauchsäule über dem brennenden Haus
	for i in 9:
		var k := fmod(_t * 0.28 + i / 9.0, 1.0)
		var sz := 12.0 + k * 26.0
		var px := floorf((850.0 + sin(_t * 0.9 + i * 1.7) * 14.0 + k * 40.0) / 4.0) * 4.0
		var py := floorf((262.0 - k * 210.0) / 4.0) * 4.0
		draw_rect(Rect2(px, py, sz, sz), Color(0.16, 0.14, 0.2, 0.55 * (1.0 - k)))
	# Sterne funkeln im Takt, Mond-Schimmer, Sternschnuppe: alles aus Rechtecken
	for s in _stars:
		var tw := 0.5 + 0.5 * sin(_t * 2.2 + s.z)
		if tw > 0.35:
			draw_rect(Rect2(s.x, s.y, 4, 4), Color(1, 1, 0.9, 0.25 + 0.6 * tw))
	if _shoot.z > 0.0:
		for i in 6:
			draw_rect(Rect2(floorf((_shoot.x + i * 16.0) / 4.0) * 4.0, floorf((_shoot.y - i * 6.0) / 4.0) * 4.0, 4, 4), Color(1, 0.95, 0.8, 1.0 - i * 0.16))
