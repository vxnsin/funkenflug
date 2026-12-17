class_name SettingsPanel
extends VBoxContainer
## Einstellungen: Steuerung, Ton, Anzeige. Wird im Hauptmenü, im Pausenmenü und in FireOS benutzt.


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_section("Steuerung")
	_slider("Mausempfindlichkeit", 0.5, 6.0, Game.mouse_sensitivity * 1000.0, func(v: float) -> String: return "%.1f" % v, func(v: float) -> void:
		Game.mouse_sensitivity = v / 1000.0)
	_slider("Sichtfeld", 60.0, 100.0, Game.fov, func(v: float) -> String: return "%d°" % int(v), func(v: float) -> void:
		Game.fov = v)
	_check("Kopfwippen beim Laufen", Game.head_bob, func(on: bool) -> void: Game.head_bob = on)
	_section("Ton")
	_slider("Gesamt", 0.0, 1.0, Game.master_volume, _pct, func(v: float) -> void: Game.master_volume = v)
	_slider("Musik", 0.0, 1.0, Game.music_volume, _pct, func(v: float) -> void: Game.music_volume = v)
	_slider("Effekte", 0.0, 1.0, Game.sfx_volume, _pct, func(v: float) -> void: Game.sfx_volume = v)
	_section("Anzeige")
	_check("FPS anzeigen", Game.show_fps, func(on: bool) -> void: Game.show_fps = on)
	_check("Vollbild", Game.fullscreen, func(on: bool) -> void: Game.fullscreen = on)
	_check("VSync", Game.vsync, func(on: bool) -> void: Game.vsync = on)
	var row := HBoxContainer.new()
	row.add_child(UiTheme.label("FPS-Begrenzung", 14, UiTheme.C_WHITE))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	var limits := [0, 30, 60, 120, 144]
	for l: int in limits:
		opt.add_item("unbegrenzt" if l == 0 else "%d" % l)
	opt.select(maxi(limits.find(Game.fps_limit), 0))
	opt.item_selected.connect(func(i: int) -> void:
		Game.fps_limit = limits[i]
		_commit())
	row.add_child(opt)
	add_child(row)


func _pct(v: float) -> String:
	return "%d %%" % int(v * 100.0)


func _commit() -> void:
	Game.apply_settings()
	Game.save_game()


func _section(title: String) -> void:
	var l := UiTheme.label(title, 14, UiTheme.C_ORANGE)
	add_child(l)
	var line := ColorRect.new()
	line.color = UiTheme.C_PANEL_LIGHT
	line.custom_minimum_size = Vector2(0, 2)
	add_child(line)


func _slider(title: String, lo: float, hi: float, value: float, fmt: Callable, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := UiTheme.label(title, 14, UiTheme.C_WHITE)
	l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 50.0
	s.value = value
	s.custom_minimum_size = Vector2(120, 20)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	row.add_child(s)
	var val := UiTheme.label(fmt.call(value), 13, UiTheme.C_CREAM)
	val.custom_minimum_size = Vector2(52, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	s.value_changed.connect(func(v: float) -> void:
		cb.call(v)
		val.text = fmt.call(v)
		_commit())
	s.drag_ended.connect(func(_c: bool) -> void: Sfx.play("ui_hover"))
	add_child(row)


func _check(title: String, on: bool, cb: Callable) -> void:
	var c := CheckButton.new()
	c.text = title
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 14)
	c.toggled.connect(func(v: bool) -> void:
		cb.call(v)
		Sfx.play("ui_click")
		_commit())
	add_child(c)
