class_name TabletOS
extends CanvasLayer
## Dein FireOS-Tablet: mit Tab jederzeit hochnehmen, mit Tab oder Esc wieder weglegen.
## Darauf läuft FireOS (Einsätze, Postfach, Pass, Quiz, Einstellungen, Credits).

signal closed

const SCALE := 0.82
const BEZEL_X := 34.0
const BEZEL_Y := 24.0

var _player: Player
var _hud: Hud
var _os: FireOS
var _frame: Panel
var _dim: ColorRect
var _closing := false
var _rest_y := 0.0
var _music_before := ""


## Öffnet das Tablet über der Szene. Gibt null zurück, wenn es gerade nicht geht.
static func open(host: Node, player: Player, hud: Hud) -> TabletOS:
	var t := TabletOS.new()
	t._player = player
	t._hud = hud
	host.add_child(t)
	return t


func _ready() -> void:
	layer = 20
	_player.set_controls(false)
	_hud.blocked = true
	_hud.set_prompt("")
	Sfx.play("window_open")
	_music_before = Sfx._current_music
	Sfx.play_music("theme_os", 1.0)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.03, 0.07, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.modulate.a = 0.0
	root.add_child(_dim)
	# Gehäuse im Querformat, wie beim Telefon und Videoanruf (DeviceUI)
	var sw := 960.0 * SCALE
	var sh := 540.0 * SCALE
	_frame = Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("1b1c21")
	fs.border_color = Color("5a5f6b")
	fs.set_border_width_all(4)
	fs.set_corner_radius_all(30)
	fs.shadow_color = Color(0, 0, 0, 0.5)
	fs.shadow_size = 18
	_frame.add_theme_stylebox_override("panel", fs)
	_frame.size = Vector2(sw + BEZEL_X * 2.0, sh + BEZEL_Y * 2.0)
	_rest_y = (540.0 - _frame.size.y) / 2.0
	_frame.position = Vector2((960.0 - _frame.size.x) / 2.0, 560.0)
	root.add_child(_frame)
	# Frontkamera links am Rand, Lichtsensor daneben
	var cam := ColorRect.new()
	cam.color = Color("050507")
	cam.size = Vector2(9, 9)
	cam.position = Vector2(BEZEL_X / 2.0 - 4.5, _frame.size.y / 2.0 - 4.5)
	_frame.add_child(cam)
	var lens := ColorRect.new()
	lens.color = Color("2a3550")
	lens.size = Vector2(3, 3)
	lens.position = Vector2(3, 3)
	cam.add_child(lens)
	# Bildschirm: FireOS in voller Größe, verkleinert dargestellt
	var screen := Control.new()
	screen.position = Vector2(BEZEL_X, BEZEL_Y)
	screen.size = Vector2(960, 540)
	screen.scale = Vector2(SCALE, SCALE)
	screen.clip_contents = true
	_frame.add_child(screen)
	_os = FireOS.new()
	_os.quick_start = true
	screen.add_child(_os)
	_os.shutdown_requested.connect(_put_away)
	_os.mission_requested.connect(func(i: int) -> void:
		Game.spawn_tag = "mission"
		Game.goto_scene_with_loading(Game.MISSION_SCENES[i]))
	# Hochnehmen
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_frame, "position:y", _rest_y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("tablet") and not _closing:
		get_viewport().set_input_as_handled()
		_os.shutdown()


func _put_away() -> void:
	if _closing:
		return
	_closing = true
	Sfx.play("window_close")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 0.0, 0.25)
	tw.tween_property(_frame, "position:y", 560.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		Sfx.play_music(_music_before if _music_before != "" else "theme_lobby", 1.0)
		_hud.blocked = false
		_player.set_controls(true)
		closed.emit()
		queue_free())
