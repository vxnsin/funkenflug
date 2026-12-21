extends Control
## M10 Erste Hilfe: Nahansicht der verbrannten Hand im Pixel-Stil, ein Mitmach-Spiel mit echten Mausbewegungen.
## Modi: "cool"  = Wassertemperatur einstellen, Ring abnehmen, Hand in den Wasserstrahl halten (10 Minuten im Zeitraffer)
##       "short" = Brandstelle kurz mit handwarmem Wasser aus der Kanne kühlen (zweite Lage)
##       "dress" = Handschuhe an, keimfreie Wundauflage auf die Wunde ziehen, Mullbinde locker wickeln
## Wird per preload() benutzt (kein class_name). Signale: finished() am Ende, mistake(text) bei einem Fehler.

signal finished
signal mistake(text: String)

const CW := 560.0
const CH := 400.0
const SX := 200.0            # Mitte des Wasserstrahls
const STREAM_TOP := 86.0
const STREAM_BOT := 318.0
const HAND_C := Vector2(205, 178)   # Hand in der Verband-Ansicht
const HU := 11.0                     # Pixelgröße der Hand beim Verbinden
const CU := 6.0                      # Pixelgröße der Hand beim Kühlen
const TRAY_X := 422.0

const SKIN := Color("e9b98f")
const SKIN_D := Color("c98f66")
const LINE := Color("6b3f22")
const WOUND := Color("d9473f")
const WOUND_COOL := Color("e98a80")
const BLISTER := Color("fbeadc")

var mode: String = "cool"
var who: String = "Herr Yilmaz"
var sleeve: Color = Color("3a6ea5")
var stage: String = ""
var auto: bool = false

var canvas: Control
var lbl_head: Label
var lbl_text: Label
var lbl_status: Label
var bar: ProgressBar
var btn_box: VBoxContainer

var _t: float = 0.0
# Kühlen
var temp_t: float = 0.0          # 0..1 entspricht 5..45 °C
var temp_drag: bool = false
var ring_on: bool = true
var cool: float = 0.0
var cool_secs: float = 8.0       # echte Sekunden für 10 Minuten im Zeitraffer
var cool_minutes: int = 10
var hand_pos: Vector2 = Vector2(470, 236)
var hand_rest: Vector2 = Vector2(470, 236)
var hand_drag: bool = false
var in_stream: bool = false
# Verbinden
var gloves: bool = false
var pad_pos: Vector2 = Vector2.ZERO
var pad_drag: bool = false
var pad_on: bool = false
var wrap: float = 0.0
var wrap_hold: bool = false
var wrap_last: float = 0.0
var tension: float = 0.0
var _used: Dictionary = {}
var _mouse: Vector2 = Vector2.ZERO


func setup(m: String, person: String, sleeve_col: Color, is_auto: bool) -> void:
	mode = m
	who = person
	sleeve = sleeve_col
	auto = is_auto
	if mode == "cool":
		stage = "temp"
	elif mode == "short":
		stage = "hold"
		temp_t = 0.38
		ring_on = false
		cool_secs = 3.5
		cool_minutes = 2
	else:
		stage = "gloves"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.06, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	c.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.11, 0.14, 0.95), UiTheme.C_ORANGE, 3, 4))
	row.add_child(frame)
	canvas = Control.new()
	canvas.custom_minimum_size = Vector2(CW, CH)
	canvas.clip_contents = true
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_canvas)
	canvas.gui_input.connect(_canvas_input)
	frame.add_child(canvas)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_ORANGE, 4, 14))
	row.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(280, 0)
	p.add_child(v)
	lbl_head = UiTheme.label("", 21, UiTheme.C_YELLOW)
	lbl_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_head.custom_minimum_size = Vector2(270, 0)
	v.add_child(lbl_head)
	lbl_text = UiTheme.label("", 15, UiTheme.C_WHITE)
	lbl_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_text.custom_minimum_size = Vector2(270, 0)
	v.add_child(lbl_text)
	bar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(270, 16)
	v.add_child(bar)
	lbl_status = UiTheme.label("", 14, UiTheme.C_ORANGE)
	lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_status.custom_minimum_size = Vector2(270, 0)
	v.add_child(lbl_status)
	btn_box = VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 8)
	v.add_child(btn_box)
	_enter_stage()
	if auto:
		_auto_play.call_deferred()


# ---------------------------------------------------------------- Ablauf
func _enter_stage() -> void:
	for b in btn_box.get_children():
		b.queue_free()
	bar.visible = true
	match stage:
		"temp":
			lbl_head.text = "Wasser einstellen"
			lbl_text.text = "Das Wasser läuft. Zieh den Regler oben mit der Maus auf die richtige Temperatur. Kühlen ja, aber nicht eiskalt!"
			bar.visible = false
			_button("Temperatur passt so", func() -> void: _confirm_temp())
		"ring":
			lbl_head.text = "Ring abnehmen"
			lbl_text.text = "Die Hand schwillt gleich an. Klick auf den goldenen Ring, damit er abkommt, solange es noch geht."
			bar.visible = false
		"hold":
			lbl_head.text = "%d Minuten kühlen" % cool_minutes if mode == "cool" else "Brandstelle kurz kühlen"
			if mode == "cool":
				lbl_text.text = "Nimm die Hand von %s mit gedrückter Maustaste und halte die rote Stelle in den Wasserstrahl. Loslassen pausiert." % who
			else:
				lbl_text.text = "Du hast handwarmes Wasser in einer Kanne geholt. Zieh die Hand von %s unter den Strahl und halte sie dort. Nur kurz: Sie soll nicht auskühlen." % who
		"gloves":
			lbl_head.text = "Wunde versorgen"
			lbl_text.text = "Rechts liegt der Inhalt des Erste-Hilfe-Kastens. Zuerst schützt du dich selbst: Klick auf die Einmalhandschuhe."
			bar.visible = false
		"pad":
			lbl_head.text = "Keimfrei abdecken"
			lbl_text.text = "Zieh die keimfreie Wundauflage mit gedrückter Maustaste auf die Wunde und lass los. Sie muss die ganze rote Stelle abdecken."
			bar.visible = false
		"wrap":
			lbl_head.text = "Mullbinde locker wickeln"
			lbl_text.text = "Halte die Maustaste gedrückt und kreise ruhig um die Hand. Drei Runden. Nicht zu schnell, sonst wird der Verband zu fest."
		"knot":
			lbl_head.text = "Verband fertig machen"
			lbl_text.text = "Gleich hast du es. Wie machst du das Ende der Binde fest?"
			bar.visible = false
			_button("Locker mit Pflaster festkleben", func() -> void: _end_knot(true))
			_button("Ganz fest zuziehen, damit nichts verrutscht", func() -> void: _end_knot(false))
	_update_status()


func _button(text: String, cb: Callable) -> void:
	var b := UiTheme.button(text, Vector2(270, 38))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(cb)
	btn_box.add_child(b)


func _temp_c() -> int:
	return int(roundf(5.0 + temp_t * 40.0))


func _confirm_temp() -> void:
	if stage != "temp":
		return
	var c := _temp_c()
	if c < 15:
		Sfx.play("ui_error")
		mistake.emit("Viel zu kalt! Eiskaltes Wasser oder Eis lässt die Haut unterkühlen, das Gewebe wird noch mehr geschädigt. Nimm handwarmes Wasser, etwa 20 Grad.")
		return
	if c > 25:
		Sfx.play("ui_error")
		mistake.emit("Zu warm! Das Wasser soll die Hitze aus der Haut holen. Handwarm, etwa 20 Grad, ist richtig.")
		return
	Sfx.play("ui_confirm")
	stage = "ring"
	_enter_stage()


func _end_knot(ok: bool) -> void:
	if stage != "knot":
		return
	if not ok:
		Sfx.play("ui_error")
		mistake.emit("Nicht fest zuziehen! Die Hand schwillt nach einer Verbrennung an. Ein fester Verband drückt dann das Blut ab. Der Verband soll locker sitzen.")
		return
	Sfx.play("success", 1.0, -4.0)
	stage = "end"
	lbl_head.text = "Gut versorgt!"
	lbl_text.text = "Die Wunde ist keimfrei abgedeckt und locker verbunden."
	_close_soon()


func _close_soon() -> void:
	set_process(false)
	await get_tree().create_timer(0.7).timeout
	finished.emit()
	queue_free()


func _update_status() -> void:
	match stage:
		"temp":
			var c := _temp_c()
			lbl_status.text = "%d °C · %s" % [c, "eiskalt, zu kalt!" if c < 15 else ("zu warm" if c > 25 else "handwarm, gut so")]
		"hold":
			lbl_status.text = ("Gut so. Das Wasser holt die Hitze aus der Haut. %d von %d Minuten" % [int(cool * cool_minutes), cool_minutes]) if in_stream \
				else ("Die Hand ist nicht im Wasser. %d von %d Minuten" % [int(cool * cool_minutes), cool_minutes])
			bar.value = cool
		"wrap":
			lbl_status.text = ("Zu fest! Ruhiger und lockerer wickeln." if tension >= 1.0 else "Runde %d von 3" % mini(3, int(wrap * 3.0) + 1)) if wrap_hold or wrap > 0.0 else "Maustaste halten und im Kreis um die Hand ziehen."
			bar.value = wrap
		"gloves", "pad", "ring", "knot":
			pass


func _process(delta: float) -> void:
	_t += delta
	if stage == "hold":
		if not hand_drag:
			hand_pos = hand_pos.lerp(hand_rest, minf(1.0, delta * 5.0))
		var wound := _cool_wound()
		in_stream = hand_drag and absf(wound.x - SX) < 26.0 and wound.y > STREAM_TOP + 20.0 and wound.y < STREAM_BOT - 10.0
		if in_stream:
			cool = minf(1.0, cool + delta / cool_secs)
			if cool >= 1.0:
				stage = "cooled"
				Sfx.play("success", 1.0, -4.0)
				lbl_status.text = "Geschafft: %d Minuten gekühlt." % cool_minutes
				bar.value = 1.0
				_close_soon()
				canvas.queue_redraw()
				return
		_update_status()
	elif stage == "wrap":
		tension = maxf(0.0, tension - delta * 1.7)
		_update_status()
	canvas.queue_redraw()


func _cool_wound() -> Vector2:
	# Wunde liegt bei (0.5, -1) Einheiten in der Hand, die Hand ist um -90 Grad gedreht (Finger nach links)
	return hand_pos + Vector2(-1.0, -0.5) * CU


# ---------------------------------------------------------------- Eingabe
func _canvas_input(ev: InputEvent) -> void:
	if auto:
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := ev as InputEventMouseButton
		_mouse = mb.position
		if mb.pressed:
			_press(mb.position)
		else:
			_release(mb.position)
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		_mouse = mm.position
		_motion(mm.position, mm.relative)


func _press(p: Vector2) -> void:
	match stage:
		"temp":
			if Rect2(300, 14, 240, 50).has_point(p):
				temp_drag = true
				_set_temp_x(p.x)
		"ring":
			var rp := _ring_screen()
			if p.distance_to(rp) < 22.0:
				ring_on = false
				Sfx.play("pickup")
				stage = "hold"
				_enter_stage()
		"hold":
			if p.distance_to(hand_pos) < 80.0 or p.distance_to(_cool_wound()) < 50.0:
				hand_drag = true
		"gloves", "pad", "wrap", "knot":
			var slot := _slot_at(p)
			if slot != "":
				_use_slot(slot, p)
			elif stage == "wrap" and p.x < TRAY_X:
				wrap_hold = true
				wrap_last = (p - HAND_C).angle()


func _release(p: Vector2) -> void:
	temp_drag = false
	hand_drag = false
	wrap_hold = false
	if pad_drag:
		pad_drag = false
		_drop_pad(p)


func _motion(p: Vector2, _rel: Vector2) -> void:
	if temp_drag:
		_set_temp_x(p.x)
	if hand_drag:
		hand_pos = Vector2(clampf(p.x, 120.0, 520.0), clampf(p.y, 120.0, 300.0))
	if pad_drag:
		pad_pos = p
	if wrap_hold and stage == "wrap":
		var r := (p - HAND_C).length()
		var a := (p - HAND_C).angle()
		var d := absf(wrapf(a - wrap_last, -PI, PI))
		wrap_last = a
		if r < 70.0:
			lbl_status.text = "Weiter außen um die ganze Hand herum kreisen."
			return
		tension += d * 0.33
		if tension < 1.0:
			_add_wrap(d / (TAU * 3.0))


func _add_wrap(x: float) -> void:
	var before := int(wrap * 3.0)
	wrap = minf(1.0, wrap + x)
	if int(wrap * 3.0) > before and wrap < 1.0:
		Sfx.play("ui_click", 0.8, -4.0)
	if wrap >= 1.0:
		wrap_hold = false
		stage = "knot"
		_enter_stage()


func _set_temp_x(x: float) -> void:
	temp_t = clampf((x - 300.0) / 240.0, 0.0, 1.0)
	_update_status()


func _ring_screen() -> Vector2:
	# Ring am Ringfinger, Einheit (1.8, -8.0), gedreht um -90 Grad
	return hand_pos + Vector2(-8.0, -1.8) * CU


# ---------------------------------------------------------------- Verbandkasten-Ablage
const SLOTS := ["gloves", "pad", "binde", "watte", "nadel"]
const SLOT_NAMES := {"gloves": "Einmalhandschuhe", "pad": "Wundauflage", "binde": "Mullbinde", "watte": "Watte", "nadel": "Nadel"}


func _slot_rect(i: int) -> Rect2:
	return Rect2(TRAY_X + 6.0, 8.0 + i * 77.0, 124.0, 70.0)


func _slot_at(p: Vector2) -> String:
	for i in SLOTS.size():
		if _slot_rect(i).has_point(p):
			return SLOTS[i]
	return ""


func _use_slot(slot: String, p: Vector2) -> void:
	match slot:
		"gloves":
			if not gloves:
				gloves = true
				Sfx.play("pickup")
				if stage == "gloves":
					stage = "pad"
					_enter_stage()
		"pad":
			if not gloves:
				Sfx.play("ui_error")
				lbl_status.text = "Erst die Handschuhe anziehen. Eigenschutz geht vor!"
			elif stage == "pad":
				pad_drag = true
				pad_pos = p
		"binde":
			if stage == "pad" or stage == "gloves":
				Sfx.play("ui_error")
				lbl_status.text = "Erst die keimfreie Wundauflage auf die Wunde legen."
			elif stage == "wrap":
				lbl_status.text = "Die Binde hast du schon. Jetzt um die Hand kreisen."
		"watte":
			if not _used.has("watte"):
				_used["watte"] = true
				mistake.emit("Keine Watte auf eine Brandwunde! Sie fasert und klebt in der Wunde fest. Nimm immer eine keimfreie Wundauflage.")
		"nadel":
			if not _used.has("nadel"):
				_used["nadel"] = true
				mistake.emit("Brandblasen niemals aufstechen! Die Blase schützt die Wunde vor Keimen. Ist sie offen, kann sie sich leicht entzünden.")


func _pad_rect(center: Vector2) -> Rect2:
	return Rect2(center - Vector2(5.5, 4.5) * HU, Vector2(11, 9) * HU)


func _wound_rect() -> Rect2:
	return Rect2(HAND_C + Vector2(-4, -4) * HU, Vector2(9, 6) * HU)


func _drop_pad(p: Vector2) -> void:
	var pr := _pad_rect(p)
	if pr.grow(6.0).encloses(_wound_rect()):
		pad_on = true
		pad_pos = _wound_rect().get_center()
		Sfx.play("pickup", 0.9, -2.0)
		stage = "wrap"
		_enter_stage()
	else:
		Sfx.play("ui_error")
		lbl_status.text = "Daneben. Die Wundauflage muss die ganze rote Stelle abdecken. Versuch es noch einmal."


# ---------------------------------------------------------------- Zeichnen
func _draw_canvas() -> void:
	if mode == "dress":
		_draw_dress()
	else:
		_draw_cool()


func _r(r: Rect2, c: Color) -> void:
	canvas.draw_rect(r, c)


func _text(pos: Vector2, s: String, size: int, col: Color, w: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(ThemeDB.fallback_font, pos, s, align, w, size, col)


func _draw_cool() -> void:
	# Fliesenwand
	_r(Rect2(0, 0, CW, CH), Color("dfe7ea"))
	for x in range(0, int(CW), 40):
		_r(Rect2(x, 0, 2, 300), Color("c5d0d4"))
	for y in range(0, 300, 40):
		_r(Rect2(0, y, CW, 2), Color("c5d0d4"))
	# Spülbecken
	_r(Rect2(0, 300, CW, 100), Color("aeb3ba"))
	_r(Rect2(70, 312, 330, 80), Color("7f868f"))
	_r(Rect2(76, 318, 318, 74), Color("6d747d"))
	_r(Rect2(SX - 14, 360, 28, 10), Color("3e434a"))
	_r(Rect2(0, 300, CW, 6), Color("d4d8dd"))
	var warm := clampf((temp_t - 0.2) / 0.4, 0.0, 1.0)
	var water := Color("3d8ff0").lerp(Color("9ad7ff"), warm)
	if temp_t > 0.55:
		water = Color("9ad7ff").lerp(Color("ffd2c4"), clampf((temp_t - 0.55) / 0.45, 0.0, 1.0))
	if mode == "short":
		# Kanne, aus der handwarmes Wasser läuft
		_r(Rect2(SX - 70, 14, 84, 62), Color("5d636b"))
		_r(Rect2(SX - 66, 18, 76, 54), Color("e8edf2"))
		_r(Rect2(SX - 66, 40, 76, 32), Color("9ad7ff"))
		_r(Rect2(SX + 10, 56, 22, 12), Color("5d636b"))
		_r(Rect2(SX - 6, 66, 18, 20), Color("5d636b"))
		_r(Rect2(SX - 98, 22, 30, 10), Color("5d636b"))
		_r(Rect2(SX - 98, 22, 10, 40), Color("5d636b"))
	else:
		# Wasserhahn
		_r(Rect2(SX - 14, 0, 28, 62), Color("5d636b"))
		_r(Rect2(SX - 11, 0, 22, 60), Color("c3c8cf"))
		_r(Rect2(SX - 18, 60, 36, 26), Color("5d636b"))
		_r(Rect2(SX - 15, 62, 30, 20), Color("a7adb5"))
		_r(Rect2(SX - 60, 18, 46, 14), Color("5d636b"))
		_r(Rect2(SX - 58, 20, 42, 10), Color("d62828").lerp(Color("2a7de1"), 1.0 - temp_t))
	# Wasserstrahl
	var sw := 18.0
	_r(Rect2(SX - sw / 2.0, STREAM_TOP, sw, STREAM_BOT - STREAM_TOP), Color(water, 0.75))
	for i in 14:
		var yy := STREAM_TOP + fmod(_t * 420.0 + i * 41.0, STREAM_BOT - STREAM_TOP)
		_r(Rect2(SX - sw / 2.0 + float((i * 7) % 12), yy, 4, 10), Color(1, 1, 1, 0.55))
	for i in 6:
		var k := fmod(_t * 3.0 + i * 0.37, 1.0)
		_r(Rect2(SX - 30.0 + i * 11.0, STREAM_BOT - k * 16.0, 5, 5), Color(water.lightened(0.3), 1.0 - k))
	if temp_t > 0.6:
		for i in 5:
			var k := fmod(_t * 0.7 + i * 0.2, 1.0)
			_r(Rect2(SX - 40.0 + i * 18.0 + sin(_t * 2.0 + i) * 6.0, 280.0 - k * 200.0, 10, 10), Color(1, 1, 1, 0.35 * (1.0 - k)))
	# Thermostat oben rechts
	if mode == "cool":
		_text(Vector2(300, 12), "Wassertemperatur", 13, Color("33363d"))
		for i in 48:
			var tt := float(i) / 47.0
			var cc := 5.0 + tt * 40.0
			var col := Color("2a7de1") if cc < 15.0 else (Color("2a9d4f") if cc <= 25.0 else Color("d62828"))
			_r(Rect2(300 + i * 5, 22, 5, 20), col.lightened(0.15 if i % 2 == 0 else 0.0))
		_r(Rect2(298, 20, 244, 2), Color("33363d"))
		_r(Rect2(298, 42, 244, 2), Color("33363d"))
		_text(Vector2(300, 58), "eiskalt", 12, Color("2a7de1"))
		_text(Vector2(360, 58), "handwarm", 12, Color("1f7a43"))
		_text(Vector2(496, 58), "heiß", 12, Color("b02020"))
		var kx := 300.0 + temp_t * 240.0
		_r(Rect2(kx - 8, 14, 16, 36), Color("1d1f23"))
		_r(Rect2(kx - 5, 17, 10, 30), Color("f1f1ec") if stage == "temp" else Color("b9bec6"))
		_text(Vector2(kx - 20, 82), "%d °C" % _temp_c(), 15, Color("1d1f23"))
	# Hand und Arm, Finger zeigen nach links
	canvas.draw_set_transform(hand_pos, -PI / 2.0, Vector2.ONE)
	_r(Rect2(Vector2(-7.5, 11) * CU, Vector2(15, 60) * CU), sleeve)
	_r(Rect2(Vector2(-7.5, 11) * CU, Vector2(15, 2) * CU), sleeve.lightened(0.25))
	_draw_hand(CU, 1.0 - cool * 0.8, ring_on, false, 0.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if stage == "ring":
		var rp := _ring_screen()
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		canvas.draw_arc(rp, 18.0 + pulse * 4.0, 0, TAU, 24, Color(UiTheme.C_YELLOW, 0.9), 3.0)
	if stage == "hold" and not hand_drag and cool < 0.02:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		canvas.draw_arc(hand_pos, 70.0 + pulse * 6.0, 0, TAU, 32, Color(UiTheme.C_YELLOW, 0.8), 3.0)
		_text(hand_pos + Vector2(-60, 96), "Hand greifen", 14, Color("1d1f23"))
	if in_stream:
		for i in 8:
			var a := _t * 4.0 + i * TAU / 8.0
			_r(Rect2(_cool_wound() + Vector2(cos(a), sin(a)) * 26.0 - Vector2(3, 3), Vector2(6, 6)), Color(water.lightened(0.4), 0.8))


func _draw_dress() -> void:
	# Tisch
	_r(Rect2(0, 0, CW, CH), Color("a8794e"))
	for y in range(0, int(CH), 34):
		_r(Rect2(0, y, TRAY_X, 2), Color("8c613b"))
		_r(Rect2(float((y * 7) % 300) + 40.0, y + 10, 60, 2), Color("966843"))
	# Arm und Hand
	canvas.draw_set_transform(HAND_C, 0.0, Vector2.ONE)
	_r(Rect2(Vector2(-7.5, 11) * HU, Vector2(15, 30) * HU), sleeve)
	_r(Rect2(Vector2(-7.5, 11) * HU, Vector2(15, 1.5) * HU), sleeve.lightened(0.25))
	_draw_hand(HU, 0.25, false, pad_on, wrap)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Wickel-Hilfe
	if stage == "wrap":
		var col := Color(UiTheme.C_YELLOW, 0.8) if tension < 1.0 else Color(UiTheme.C_RED, 0.9)
		for i in 24:
			if i % 2 == 0:
				var a0 := _t * 0.8 + i * TAU / 24.0
				canvas.draw_arc(HAND_C, 150.0, a0, a0 + TAU / 24.0, 4, col, 4.0)
		var ah := _t * 0.8 + TAU * 0.25
		var tip := HAND_C + Vector2(cos(ah), sin(ah)) * 150.0
		canvas.draw_circle(tip, 9.0, col)
		# Zug-Anzeige
		_r(Rect2(10, 10, 130, 46), Color(0.1, 0.1, 0.12, 0.75))
		_text(Vector2(18, 28), "Zug am Verband", 12, Color("f1f1ec"))
		_r(Rect2(18, 36, 110, 10), Color("2a2d33"))
		var tw := clampf(tension, 0.0, 1.0)
		_r(Rect2(18, 36, 110 * tw, 10), Color("2a9d4f").lerp(Color("d62828"), tw))
	# Ablage mit dem Inhalt des Erste-Hilfe-Kastens
	_r(Rect2(TRAY_X, 0, CW - TRAY_X, CH), Color("e8e3d6"))
	_r(Rect2(TRAY_X, 0, 4, CH), Color("2a9d4f"))
	for i in SLOTS.size():
		var s: String = SLOTS[i]
		var r := _slot_rect(i)
		var active := (s == "gloves" and stage == "gloves") or (s == "pad" and stage == "pad" and not pad_drag) or (s == "binde" and stage == "wrap")
		_r(r, Color("fbfaf6"))
		var border := UiTheme.C_YELLOW if active and fmod(_t, 0.8) < 0.5 else Color("b9b3a3")
		canvas.draw_rect(r, border, false, 3.0 if active else 2.0)
		var ic := r.position + Vector2(10, 10)
		match s:
			"gloves":
				var gc := Color("5aa0e6") if not gloves else Color("b9bec6")
				_r(Rect2(ic, Vector2(22, 26)), gc)
				for f in 4:
					_r(Rect2(ic + Vector2(f * 5.5, -8), Vector2(4, 9)), gc)
				_r(Rect2(ic + Vector2(30, 0), Vector2(22, 26)), gc)
				for f in 4:
					_r(Rect2(ic + Vector2(30 + f * 5.5, -8), Vector2(4, 9)), gc)
				if gloves:
					_text(ic + Vector2(62, 22), "an", 13, Color("1f7a43"))
			"pad":
				if not pad_drag and not pad_on:
					_r(Rect2(ic + Vector2(0, -2), Vector2(40, 32)), Color("ffffff"))
					canvas.draw_rect(Rect2(ic + Vector2(0, -2), Vector2(40, 32)), Color("6b8fb8"), false, 2.0)
					_r(Rect2(ic + Vector2(4, 22), Vector2(32, 5)), Color("d62828"))
			"binde":
				if wrap <= 0.0:
					_r(Rect2(ic + Vector2(0, 0), Vector2(26, 28)), Color("f4f1e8"))
					canvas.draw_rect(Rect2(ic, Vector2(26, 28)), Color("b9b3a3"), false, 2.0)
					_r(Rect2(ic + Vector2(8, 8), Vector2(10, 12)), Color("d9d3c3"))
					_r(Rect2(ic + Vector2(26, 18), Vector2(30, 10)), Color("f4f1e8"))
			"watte":
				for k in 5:
					canvas.draw_circle(ic + Vector2(12 + k * 7, 14 + (k % 2) * 6), 9.0, Color("ffffff"))
			"nadel":
				_r(Rect2(ic + Vector2(0, 14), Vector2(50, 3)), Color("8d939b"))
				_r(Rect2(ic + Vector2(46, 13), Vector2(6, 5)), Color("5d636b"))
		_text(Vector2(r.position.x + 6, r.end.y - 8), str(SLOT_NAMES[s]), 11, Color("33363d"), r.size.x - 10)
	# Wundauflage, die man gerade zieht
	if pad_drag:
		var pr := _pad_rect(pad_pos)
		_r(pr.grow(3.0), Color(0, 0, 0, 0.25))
		_r(pr, Color("ffffff"))
		canvas.draw_rect(pr, Color("6b8fb8"), false, 3.0)
		_text(pr.position + Vector2(10, 22), "steril", 14, Color("6b8fb8"))
	if stage == "pad" and not pad_drag:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		canvas.draw_rect(_wound_rect().grow(8.0 + pulse * 4.0), Color(UiTheme.C_YELLOW, 0.8), false, 3.0)
	if not gloves and stage == "gloves":
		_text(Vector2(12, CH - 14), "Deine Hände: noch ohne Handschuhe", 14, Color("fbe9c8"))
	elif gloves:
		_text(Vector2(12, CH - 14), "Deine Hände: Handschuhe an", 14, Color("d9f2df"))


## Pixel-Hand (Handrücken, Finger nach oben) um den Ursprung. u = Pixel je Einheit.
## heat 1 = frische Brandwunde, 0 = gut gekühlt. dressed: Wundauflage liegt drauf. wrapped 0..1: Mullbinde.
func _draw_hand(u: float, heat: float, ring: bool, dressed: bool, wrapped: float) -> void:
	var parts := [Rect2(-8, -6, 16, 12.5), Rect2(-8, -13, 3.6, 7.5), Rect2(-4, -14.2, 3.6, 8.6), Rect2(0, -13.4, 3.6, 7.8),
		Rect2(4, -11.4, 3.4, 5.8), Rect2(-11.2, -3.5, 3.6, 6.5), Rect2(-9.6, 1.5, 3.0, 4.5), Rect2(-6, 6, 12, 6)]
	for p: Rect2 in parts:
		_r(Rect2(p.position * u, p.size * u).grow(u * 0.35), LINE)
	for p: Rect2 in parts:
		_r(Rect2(p.position * u, p.size * u), SKIN)
	# Schatten und Knöchel
	_r(Rect2(Vector2(-8, 4.5) * u, Vector2(16, 2) * u), SKIN_D)
	for kx: float in [-6.6, -2.6, 1.4, 5.3]:
		_r(Rect2(Vector2(kx, -6.6) * u, Vector2(0.9, 0.5) * u), SKIN_D)
	# Fingernägel
	for n: Vector2 in [Vector2(-7.3, -12.6), Vector2(-3.3, -13.8), Vector2(0.7, -13.0), Vector2(4.6, -11.0), Vector2(-10.6, -3.1)]:
		_r(Rect2(n * u, Vector2(2.2, 1.6) * u), Color("f6d9c2"))
	if ring:
		_r(Rect2(Vector2(-0.2, -8.6) * u, Vector2(4.0, 1.2) * u), Color("8a6a12"))
		_r(Rect2(Vector2(0, -8.4) * u, Vector2(3.6, 0.8) * u), Color("f0cd4a"))
	# Brandwunde mit Blasen
	var wc := WOUND_COOL.lerp(WOUND, clampf(heat, 0.0, 1.0))
	_r(Rect2(Vector2(-4, -3) * u, Vector2(9, 4) * u), wc)
	_r(Rect2(Vector2(-3, -4) * u, Vector2(7, 6) * u), wc)
	_r(Rect2(Vector2(-2, -3) * u, Vector2(5, 4) * u), wc.lightened(0.2))
	for b: Vector2 in [Vector2(-1.6, -2.6), Vector2(1.6, -1.2), Vector2(-0.2, 0.2)]:
		_r(Rect2(b * u, Vector2(1.6, 1.3) * u).grow(u * 0.15), wc.darkened(0.2))
		_r(Rect2(b * u, Vector2(1.6, 1.3) * u), BLISTER)
		_r(Rect2((b + Vector2(0.3, 0.2)) * u, Vector2(0.5, 0.4) * u), Color("ffffff"))
	if heat > 0.6:
		for i in 3:
			var k := fmod(_t * 1.2 + i * 0.33, 1.0)
			_r(Rect2(Vector2(-2.0 + i * 2.2, -5.0 - k * 5.0) * u, Vector2(0.8, 0.8) * u), Color(1, 1, 1, 0.5 * (1.0 - k)))
	if dressed:
		var pr := Rect2(Vector2(-5.5, -5.5) * u, Vector2(11, 9) * u)
		_r(pr.grow(u * 0.2), Color("9fb7d1"))
		_r(pr, Color("ffffff"))
		_r(Rect2(pr.position + Vector2(0.6, 0.6) * u, Vector2(3, 0.5) * u), Color("dfe7ef"))
	if wrapped > 0.0:
		var bands := int(ceilf(wrapped * 9.0))
		for i in bands:
			var y := -7.0 + i * 1.75
			var x0 := -8.6 if y > -6.0 else -8.4
			var col := Color("f7f4ec") if i % 2 == 0 else Color("ebe6da")
			_r(Rect2(Vector2(x0, y) * u, Vector2(17.2, 1.9) * u), col)
			_r(Rect2(Vector2(x0, y + 1.6) * u, Vector2(17.2, 0.3) * u), Color("cfc8b6"))


# ---------------------------------------------------------------- Testmodus
func _auto_play() -> void:
	var tree := get_tree()
	if mode == "cool":
		for i in 10:
			temp_t = 0.1 + i * 0.03
			_update_status()
			await tree.create_timer(0.05).timeout
		_confirm_temp()
		await tree.create_timer(0.3).timeout
		_press(_ring_screen())
	await tree.create_timer(0.2).timeout
	if mode != "dress":
		hand_drag = true
		while stage == "hold":
			hand_pos = hand_pos.lerp(Vector2(SX + 6.0, 220.0), 0.3)
			await tree.process_frame
		hand_drag = false
		return
	_use_slot("gloves", Vector2.ZERO)
	await tree.create_timer(0.3).timeout
	_use_slot("pad", _slot_rect(1).get_center())
	for i in 8:
		pad_pos = pad_pos.lerp(_wound_rect().get_center(), 0.4)
		await tree.create_timer(0.04).timeout
	pad_drag = false
	_drop_pad(_wound_rect().get_center())
	await tree.create_timer(0.3).timeout
	while stage == "wrap":
		_add_wrap(0.05)
		await tree.create_timer(0.05).timeout
	await tree.create_timer(0.3).timeout
	_end_knot(true)
