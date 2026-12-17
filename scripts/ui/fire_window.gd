class_name FireWindow
extends PanelContainer
## Verschiebbares Fenster im FireOS-Desktop mit Titelleiste und Schließen-Knopf.

signal close_requested(win: FireWindow)
signal focused(win: FireWindow)

var app_id: String = ""
var _drag := false
var _drag_off := Vector2.ZERO
var _title: Label


func setup(id: String, title: String, content: Control, min_size: Vector2) -> void:
	app_id = id
	custom_minimum_size = min_size
	add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_PANEL, UiTheme.C_ORANGE, 2, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_DARK_RED, UiTheme.C_DARK_RED, 0, 4))
	v.add_child(bar)
	var h := HBoxContainer.new()
	bar.add_child(h)
	_title = UiTheme.label(title, 15, UiTheme.C_WHITE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_title)
	var x := UiTheme.button(" X ")
	x.custom_minimum_size = Vector2(28, 22)
	x.pressed.connect(func() -> void: close_requested.emit(self))
	h.add_child(x)
	bar.gui_input.connect(_bar_input)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(pad)
	pad.add_child(content)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			focused.emit(self))


func _bar_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag = (e as InputEventMouseButton).pressed
		_drag_off = get_global_mouse_position() - global_position
		if _drag:
			focused.emit(self)
	elif e is InputEventMouseMotion and _drag:
		var p := get_global_mouse_position() - _drag_off
		var par := get_parent_control()
		if par:
			p.x = clampf(p.x, 0.0, par.size.x - 80.0)
			p.y = clampf(p.y, 0.0, par.size.y - 30.0)
		global_position = p
