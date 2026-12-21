extends CanvasLayer
## Touch-Steuerung für Handy und Tablet (als Autoload "Touch").
## Erscheint von selbst, sobald man den Bildschirm berührt, und verschwindet bei Maus oder Tastatur.
## Links: Stick zum Laufen (ganz nach vorn = rennen). Rechts: wischen zum Umschauen.
## Knöpfe schicken dieselben Tasten wie die Tastatur, damit das ganze Spiel ohne Sonderwege funktioniert.

const STICK_R := 62.0
const LOOK_SPEED := 1.7    # mal Maus-Empfindlichkeit, weil Finger kürzere Wege machen

## Knöpfe: id, Taste, Mitte, Radius, Beschriftung, Art (tap, hold, toggle)
const BUTTONS: Array = [
	{"id": "use", "key": KEY_E, "pos": Vector2(884, 446), "r": 46.0, "text": "Benutzen", "kind": "tap"},
	{"id": "spray", "key": KEY_NONE, "pos": Vector2(778, 470), "r": 38.0, "text": "Sprühen", "kind": "spray"},
	{"id": "crouch", "key": KEY_C, "pos": Vector2(900, 346), "r": 28.0, "text": "Ducken", "kind": "toggle"},
	{"id": "drop", "key": KEY_Q, "pos": Vector2(820, 384), "r": 24.0, "text": "Ablegen", "kind": "tap"},
	{"id": "pause", "key": KEY_ESCAPE, "pos": Vector2(930, 30), "r": 22.0, "text": "II", "kind": "tap"},
	{"id": "tablet", "key": KEY_TAB, "pos": Vector2(878, 30), "r": 22.0, "text": "Tablet", "kind": "tap"},
	{"id": "hint", "key": KEY_H, "pos": Vector2(826, 30), "r": 22.0, "text": "Tipp", "kind": "tap"},
]

var _draw_node: Control
var _rotate_node: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _look_id := -1
var _btn_touch: Dictionary = {}    # Finger-Index -> Knopf-id
var _crouch_on := false
var _flash: Dictionary = {}        # Knopf-id -> Restzeit fürs Aufleuchten


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_node = Control.new()
	_draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_node.draw.connect(_on_draw)
	add_child(_draw_node)
	# Hinweis im Hochformat
	_rotate_node = ColorRect.new()
	(_rotate_node as ColorRect).color = Color(0.05, 0.04, 0.08, 0.96)
	_rotate_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_node.mouse_filter = Control.MOUSE_FILTER_STOP
	_rotate_node.visible = false
	add_child(_rotate_node)
	var l := UiTheme.label("Bitte dreh dein Gerät quer.\nFunkenflug spielt man im Querformat.", 30, UiTheme.C_ORANGE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_node.add_child(l)
	Game.touch_mode_changed.connect(func(_on: bool) -> void: _reset())


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


## Sind die Spiel-Knöpfe gerade sichtbar? (nur beim Spielen, nicht in Menüs, Dialogfenstern oder auf dem Tablet)
func active() -> bool:
	return Game.touch_mode and Game.is_look() and not get_tree().paused


func _can_move() -> bool:
	var p := _player()
	return active() and p != null and p.controls_enabled


func _visible_buttons() -> Array:
	var out: Array = []
	if not active():
		return out
	var moving := _can_move()
	for b: Dictionary in BUTTONS:
		match b["id"]:
			"spray":
				if Time.get_ticks_msec() - Game.spray_tool_msec > 300:
					continue
			"crouch", "drop":
				if not moving:
					continue
		out.append(b)
	return out


func _button_at(pos: Vector2) -> Dictionary:
	for b: Dictionary in _visible_buttons():
		if pos.distance_to(b["pos"]) <= float(b["r"]) + 10.0:
			return b
	return {}


func _input(event: InputEvent) -> void:
	if not Game.touch_mode:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if not active():
				return
			var b := _button_at(t.position)
			if not b.is_empty():
				_btn_touch[t.index] = b["id"]
				_press_button(b, true)
			elif _can_move() and t.position.x < 380.0 and t.position.y > 150.0 and _stick_id < 0:
				_stick_id = t.index
				_stick_origin = t.position
				_stick_vec = Vector2.ZERO
			elif _can_move() and _look_id < 0:
				_look_id = t.index
		else:
			if _btn_touch.has(t.index):
				var id: String = _btn_touch[t.index]
				_btn_touch.erase(t.index)
				for b: Dictionary in BUTTONS:
					if b["id"] == id:
						_press_button(b, false)
			if t.index == _stick_id:
				_stick_id = -1
				_stick_vec = Vector2.ZERO
			if t.index == _look_id:
				_look_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			var v := d.position - _stick_origin
			if v.length() > STICK_R:
				# Der Stick wandert mit, wenn der Finger weiter rausrutscht
				_stick_origin = d.position - v.normalized() * STICK_R
				v = v.normalized() * STICK_R
			_stick_vec = v / STICK_R
		elif d.index == _look_id:
			var p := _player()
			if p and p.controls_enabled:
				p.touch_look(d.relative * Game.mouse_sensitivity * LOOK_SPEED)


func _press_button(b: Dictionary, down: bool) -> void:
	match str(b["kind"]):
		"tap":
			if down:
				_flash[b["id"]] = 0.15
				_send_key(b["key"], true)
				_send_key(b["key"], false)
		"spray":
			Game.touch_spray = down
		"toggle":
			if down:
				_crouch_on = not _crouch_on
				_send_key(b["key"], _crouch_on)


func _send_key(k: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = pressed
	ev.device = Game.TOUCH_DEVICE
	Input.parse_input_event(ev)


func _reset() -> void:
	_stick_id = -1
	_look_id = -1
	_stick_vec = Vector2.ZERO
	_btn_touch.clear()
	Game.touch_spray = false
	if _crouch_on:
		_crouch_on = false
		_send_key(KEY_C, false)
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint"]:
		Input.action_release(a)


func _process(delta: float) -> void:
	var win := get_viewport().get_visible_rect().size
	var screen := DisplayServer.window_get_size()
	_rotate_node.visible = Game.touch_mode and screen.y > screen.x
	for k: String in _flash.keys():
		_flash[k] = float(_flash[k]) - delta
		if float(_flash[k]) <= 0.0:
			_flash.erase(k)
	if Game.touch_mode:
		if not _can_move():
			if _stick_id >= 0 or _look_id >= 0:
				_stick_id = -1
				_look_id = -1
				_stick_vec = Vector2.ZERO
			if _crouch_on and not active():
				_crouch_on = false
				_send_key(KEY_C, false)
		_apply_stick()
		if not active():
			Game.touch_spray = false
	_draw_node.visible = Game.touch_mode and win.x > 0.0
	_draw_node.queue_redraw()


func _apply_stick() -> void:
	var v := _stick_vec
	var dead := 0.15
	_set_axis("move_right", v.x)
	_set_axis("move_left", -v.x)
	_set_axis("move_back", v.y)
	_set_axis("move_forward", -v.y)
	if v.length() > 0.96 and v.y < -0.6:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	if v.length() < dead:
		for a in ["move_forward", "move_back", "move_left", "move_right"]:
			Input.action_release(a)


func _set_axis(action: String, val: float) -> void:
	if val > 0.15:
		Input.action_press(action, clampf(val, 0.0, 1.0))
	else:
		Input.action_release(action)


func _on_draw() -> void:
	if not active():
		return
	var font := ThemeDB.fallback_font
	if _can_move():
		# Stick: im Ruhezustand blass unten links, beim Drücken dort, wo der Finger ist
		var base := _stick_origin if _stick_id >= 0 else Vector2(120, 420)
		var a := 0.55 if _stick_id >= 0 else 0.28
		_draw_node.draw_circle(base, STICK_R, Color(0.1, 0.09, 0.13, a * 0.8))
		_draw_node.draw_arc(base, STICK_R, 0, TAU, 40, Color(1, 0.55, 0.2, a), 3.0)
		_draw_node.draw_circle(base + _stick_vec * STICK_R, 26.0, Color(1, 0.55, 0.2, a + 0.2))
		if _stick_id < 0:
			_text(font, "Laufen", base + Vector2(0, STICK_R + 16), 14, Color(1, 1, 1, 0.5))
			_text(font, "Wischen zum Umschauen", Vector2(600, 520), 13, Color(1, 1, 1, 0.35))
	for b: Dictionary in _visible_buttons():
		var held: bool = _btn_touch.values().has(b["id"]) or _flash.has(b["id"]) or (b["id"] == "crouch" and _crouch_on)
		var col := Color("d62828") if b["id"] in ["use", "spray"] else Color("3a3e46")
		if b["id"] == "spray":
			col = Color("2b6cb0")
		var r: float = b["r"]
		var p: Vector2 = b["pos"]
		_draw_node.draw_circle(p, r, Color(col, 0.85 if held else 0.55))
		_draw_node.draw_arc(p, r, 0, TAU, 36, Color(1, 1, 1, 0.9 if held else 0.45), 2.5)
		var txt: String = b["text"]
		if b["id"] == "use" and Game.drag_active:
			txt = "Loslassen"
		_text(font, txt, p, 13 if r < 30.0 else 15, Color(1, 1, 1, 0.95))


func _text(font: Font, s: String, center: Vector2, size: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := center + Vector2(-w / 2.0, size * 0.35)
	_draw_node.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.8))
	_draw_node.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
