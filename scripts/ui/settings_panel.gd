class_name SettingsPanel
extends VBoxContainer
## Einstellungen (Maus, Lautstärke, Vollbild). Wird im Hauptmenü, im Pausenmenü und in FireOS benutzt.


func _init() -> void:
	add_theme_constant_override("separation", 10)
	_row("Mausempfindlichkeit", 0.5, 6.0, Game.mouse_sensitivity * 1000.0, func(v: float) -> void:
		Game.mouse_sensitivity = v / 1000.0
		Game.save_game())
	_row("Lautstärke", 0.0, 1.0, Game.master_volume, func(v: float) -> void:
		Game.master_volume = v
		Game.apply_settings()
		Game.save_game())
	var fs := CheckButton.new()
	fs.text = "Vollbild"
	fs.button_pressed = Game.fullscreen
	fs.focus_mode = Control.FOCUS_NONE
	fs.toggled.connect(func(on: bool) -> void:
		Game.fullscreen = on
		Game.apply_settings()
		Game.save_game())
	add_child(fs)


func _row(title: String, lo: float, hi: float, value: float, cb: Callable) -> void:
	var l := UiTheme.label(title)
	add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 50.0
	s.value = value
	s.custom_minimum_size = Vector2(240, 20)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(cb)
	add_child(s)
