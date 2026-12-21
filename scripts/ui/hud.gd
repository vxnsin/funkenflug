class_name Hud
extends CanvasLayer
## Fadenkreuz, Hinweis ("E: ..."), Dialogfenster mit Schreibmaschinen-Effekt, Meldungen, Pausenmenü.

signal dialog_finished
signal name_entered(player_name: String)
signal pause_changed(paused: bool)

var _prompt: Label
var _cross: Control
var _dialog: PanelContainer
var _speaker: Label
var _text: Label
var _hint: Label
var _toast: Label
var _pause: Control
var _pause_box: VBoxContainer
var _lines: Array[String] = []
var _line_i := 0
var _shown := 0.0
var _speed := 45.0
var _active := false
var _blip_sound := "dialog_blip"
var _last_blip := -1
var _toast_t := 0.0
var _root: Control
var blocked: bool = false   # z. B. während FireOS offen ist, dann kein Pausenmenü


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.pointer_lost.connect(func() -> void:
		if not blocked and not _active and not get_tree().paused:
			set_paused(true))
	_root = Control.new()
	_root.theme = UiTheme.get_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_cross = Control.new()
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cross)
	_cross.draw.connect(_draw_cross)

	_prompt = UiTheme.label("", 18, UiTheme.C_YELLOW)
	_prompt.add_theme_color_override("font_outline_color", UiTheme.C_BG)
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-300, 22)
	_prompt.size = Vector2(600, 28)
	_root.add_child(_prompt)

	_toast = UiTheme.label("", 16, UiTheme.C_WHITE)
	_toast.add_theme_color_override("font_outline_color", UiTheme.C_BG)
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.position = Vector2(130, 24)
	_toast.size = Vector2(700, 24)
	_root.add_child(_toast)

	_dialog = PanelContainer.new()
	_dialog.visible = false
	_dialog.position = Vector2(100, 370)
	_dialog.custom_minimum_size = Vector2(760, 140)
	_dialog.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.1, 0.14, 0.94), UiTheme.C_YELLOW, 3, 10))
	_root.add_child(_dialog)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_dialog.add_child(v)
	_speaker = UiTheme.label("", 18, UiTheme.C_ORANGE)
	v.add_child(_speaker)
	_text = UiTheme.label("", 17, UiTheme.C_WHITE)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(730, 70)
	v.add_child(_text)
	_hint = UiTheme.label("E oder Klick: weiter", 12, UiTheme.C_GREY)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)

	_build_pause()


func _draw_cross() -> void:
	var c := Color(1, 1, 1, 0.9)
	_cross.draw_rect(Rect2(-1, -1, 3, 3), c)
	_cross.draw_rect(Rect2(-5, -1, 2, 3), Color(1, 1, 1, 0.45))
	_cross.draw_rect(Rect2(4, -1, 2, 3), Color(1, 1, 1, 0.45))


func set_prompt(text: String) -> void:
	if text == "":
		_prompt.text = ""
	else:
		_prompt.text = ("Benutzen:  " if Game.touch_mode else "[E]  ") + Game.t(text)


## Benachrichtigungs-Karte, die oben rechts hereinrutscht (z. B. neue Mail).
func notify(icon: String, title: String, text: String, seconds: float = 6.0) -> void:
	var card := PanelContainer.new()
	var sb := UiTheme.box(Color(0.12, 0.11, 0.16, 0.95), Color("2f7fc1"), 3, 10)
	sb.border_width_left = 8
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(320, 0)
	_root.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	card.add_child(h)
	h.add_child(PixelIcons.rect(icon, 40))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	v.add_child(UiTheme.label(title, 17, UiTheme.C_YELLOW))
	var l := UiTheme.label(text, 13, UiTheme.C_WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, 0)
	v.add_child(l)
	card.position = Vector2(980, 60)
	Sfx.play("ui_confirm", 1.2)
	var tw := card.create_tween()
	tw.tween_property(card, "position:x", 960.0 - 340.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_property(card, "position:x", 980.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(card.queue_free)


func toast(text: String, seconds: float = 3.0) -> void:
	_toast.text = Game.t(text)
	_toast_t = seconds


func show_dialog(speaker: String, lines: Array, blip: String = "dialog_blip") -> void:
	_lines.clear()
	for l in lines:
		_lines.append(str(l))
	_speaker.text = speaker
	_blip_sound = blip
	_line_i = 0
	_shown = 0.0
	_active = true
	_dialog.visible = true
	_prompt.text = ""
	_show_line()


func ask_name(default_name: String = "") -> void:
	## Kleines Eingabefenster für den Spielernamen. Ergebnis kommt über das Signal name_entered.
	Game.set_look(false)
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_ORANGE, 4, 16))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(360, 0)
	p.add_child(v)
	v.add_child(UiTheme.label("Wie heißt du?", 24, UiTheme.C_YELLOW))
	v.add_child(UiTheme.label("Frau Funke trägt es in deinen Brandschutz-Pass ein.", 13, UiTheme.C_CREAM))
	var edit := LineEdit.new()
	edit.max_length = 16
	edit.placeholder_text = "Dein Name"
	edit.text = default_name
	edit.add_theme_font_size_override("font_size", 20)
	v.add_child(edit)
	var ok := UiTheme.button("Das bin ich!", Vector2(0, 38))
	v.add_child(ok)
	var submit := func() -> void:
		var n := edit.text.strip_edges()
		if n == "":
			Sfx.play("ui_error")
			return
		Sfx.play("ui_confirm")
		layer.queue_free()
		name_entered.emit(n)
	ok.pressed.connect(submit)
	edit.text_submitted.connect(func(_t: String) -> void: submit.call())
	edit.grab_focus()
	Sfx.play("window_open")


func choose_box(heading: String, options: Array, cb: Callable) -> void:
	## Kleines Auswahlfenster (Antwortknöpfe), cb bekommt die Nummer der Antwort.
	Game.set_look(false)
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_ORANGE, 4, 16))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(340, 0)
	p.add_child(v)
	v.add_child(UiTheme.label(heading, 22, UiTheme.C_YELLOW))
	for i in options.size():
		var b := UiTheme.button(str(options[i]), Vector2(0, 38))
		b.pressed.connect(func() -> void:
			layer.queue_free()
			cb.call(i))
		v.add_child(b)
	Sfx.play("window_open")


func is_dialog_open() -> bool:
	return _active


func _show_line() -> void:
	_text.text = Game.t(_lines[_line_i])
	_text.visible_characters = 0
	_shown = 0.0
	_last_blip = -1
	_hint.text = Game.t("E oder Klick: weiter" if _line_i < _lines.size() - 1 else "E oder Klick: schließen")


func _advance() -> void:
	if _text.visible_characters != -1 and _text.visible_characters < _text.get_total_character_count():
		_text.visible_characters = -1
		_shown = 9999.0
		return
	_line_i += 1
	if _line_i >= _lines.size():
		_active = false
		_dialog.visible = false
		Sfx.play("ui_back", 1.0, -6.0)
		# Kurz warten, sonst löst dasselbe E gleich wieder die Interaktion aus (man hing im Dialog fest)
		await get_tree().create_timer(0.2).timeout
		dialog_finished.emit()
	else:
		Sfx.play("ui_click", 1.2, -8.0)
		_show_line()


func _unhandled_input(event: InputEvent) -> void:
	if _active:
		if event.is_action_pressed("interact") or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
			_advance()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and not blocked:
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast.text = ""
	if _active and _text.visible_characters != -1:
		_shown += delta * _speed
		var n := int(_shown)
		_text.visible_characters = n
		if n != _last_blip and n % 2 == 0 and n < _text.get_total_character_count():
			_last_blip = n
			Sfx.play(_blip_sound, randf_range(0.92, 1.1), -8.0)
		if n >= _text.get_total_character_count():
			_text.visible_characters = -1


# ---------------------------------------------------------------- Pause
func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	_root.add_child(_pause)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_ORANGE, 4, 14))
	c.add_child(p)
	_pause_box = VBoxContainer.new()
	_pause_box.add_theme_constant_override("separation", 8)
	_pause_box.custom_minimum_size = Vector2(330, 0)
	p.add_child(_pause_box)
	_pause_main()


func _pause_header(title: String) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_pause_box.add_child(head)
	var l := TextureRect.new()
	l.texture = load("res://assets/ui/loeschi.png")
	l.custom_minimum_size = Vector2(36, 48)
	l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(l)
	var tv := VBoxContainer.new()
	head.add_child(tv)
	var t := UiTheme.label(title, 26, UiTheme.C_YELLOW)
	t.add_theme_color_override("font_outline_color", UiTheme.C_DARK_RED)
	t.add_theme_constant_override("outline_size", 6)
	tv.add_child(t)
	tv.add_child(UiTheme.label("Brandschutz-Pass: %d von %d Stempeln" % [Game.stamp_count(), Game.mission_count()], 12, UiTheme.C_CREAM))
	var sep := ColorRect.new()
	sep.color = UiTheme.C_DARK_RED
	sep.custom_minimum_size = Vector2(0, 3)
	_pause_box.add_child(sep)


func _pause_main() -> void:
	for ch in _pause_box.get_children():
		ch.queue_free()
	_pause_header("PAUSE")
	var items := [["Weiter", func() -> void: set_paused(false)],
		["Einstellungen", _pause_settings],
		["Steuerung", _pause_controls],
		["Zum Hauptmenü", func() -> void:
			set_paused(false)
			Sfx.stop_music()
			Sfx.stop_loops(); get_tree().change_scene_to_file(Game.MENU_SCENE)]]
	if not OS.has_feature("web"):   # im Browser schließt man einfach den Tab
		items.append(["Spiel beenden", func() -> void: get_tree().quit()])
	for it: Array in items:
		var b := UiTheme.button(it[0], Vector2(300, 36))
		b.pressed.connect(it[1])
		_pause_box.add_child(b)
	_pause_box.add_child(UiTheme.label("Esc: zurück ins Spiel", 12, UiTheme.C_GREY))


func _pause_back_button() -> void:
	var back := UiTheme.button("Zurück", Vector2(300, 34))
	back.pressed.connect(func() -> void:
		Sfx.play("ui_back")
		_pause_main())
	_pause_box.add_child(back)


func _pause_settings() -> void:
	for ch in _pause_box.get_children():
		ch.queue_free()
	_pause_header("EINSTELLUNGEN")
	var sp := SettingsPanel.new()
	_pause_box.add_child(sp)
	_pause_back_button()


func _pause_controls() -> void:
	for ch in _pause_box.get_children():
		ch.queue_free()
	_pause_header("STEUERUNG")
	var rows := [["W A S D", "Laufen"], ["Maus", "Umschauen"], ["E", "Benutzen, Sprechen, Weiter"], ["Shift", "Rennen"],
		["Strg", "Ducken"], ["Tab", "Tablet (FireOS) nehmen / weglegen"], ["Esc", "Pause / Tablet weglegen"]]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 6)
	for r: Array in rows:
		g.add_child(UiTheme.label(r[0], 15, UiTheme.C_ORANGE))
		g.add_child(UiTheme.label(r[1], 15, UiTheme.C_WHITE))
	_pause_box.add_child(g)
	_pause_back_button()


func set_paused(on: bool) -> void:
	get_tree().paused = on
	_pause.visible = on
	Game.set_look(not on)
	if on:
		_pause_main()
		Sfx.play("window_open")
	pause_changed.emit(on)
