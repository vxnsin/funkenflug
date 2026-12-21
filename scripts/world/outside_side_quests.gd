extends Node
## Nebenaufträge in der Außenwelt (freiwillig, zählen nicht als Stempel):
##   "muell"    Glimmender Mülleimer an der Bushaltestelle: Eimer holen, am Brunnen füllen, ausgießen.
##   "loescher" Feuerlöscher-Check mit Hausmeister Kowalski: drei Löscher finden und Plaketten prüfen.
##   "gasse"    Rettungsgasse: Autos im Stau zur Seite lenken, damit das Löschfahrzeug durchkommt.
## Wird von outside.gd gebaut (build() vor den Bäumen, bind() nach dem Spieler).

const IDS := ["muell", "loescher", "gasse"]
const NAMES := {"muell": "Glimmender Mülleimer", "loescher": "Feuerlöscher-Check", "gasse": "Rettungsgasse"}
const S := Vector3(0, 0, 1)
const N := Vector3(0, 0, -1)
const W := Vector3(-1, 0, 0)
const E := Vector3(1, 0, 0)

## Drei Feuerlöscher draußen: Ort, Modell, Position, Blickrichtung, Plakette, abgelaufen?
const EXT := [
	{"id": "garage", "where": "an der Garage", "model": "item_feuerloescher_abc", "pos": Vector3(10.3, 0.0, -3.0), "face": Vector3(-1, 0, 0),
		"date": "09/2027", "bad": false},
	{"id": "kiosk", "where": "am Kiosk", "model": "item_feuerloescher_abc", "pos": Vector3(-32.4, 0.0, 33.4), "face": Vector3(-1, 0, 0),
		"date": "05/2024", "bad": true},
	{"id": "lager", "where": "an der Lagerhalle", "model": "item_feuerloescher_co2", "pos": Vector3(17.0, 0.04, -0.15), "face": Vector3(0, 0, 1),
		"date": "04/2028", "bad": false},
]

var w: WorldBuilder
var player: Player
var hud: Hud
var set_after: Callable      # setzt den Folge-Schritt nach dem nächsten Dialog (outside._after_dialog)
var set_traffic: Callable    # set_traffic(true) hält den normalen Verkehr an und blendet ihn aus
var on_change: Callable      # Rallye-Anzeige aktualisieren
var dbg := ""
var _markers := {}           # key -> QuestMarker

# Mülleimer
var _muell := 0              # 0 offen, 1 Eimer holen, 2 füllen, 3 ausgießen, 4 fertig
var _bin: Interactable
var _bin_smoke: Node3D
var _passantin: Interactable
var _bucket: Interactable
var _brunnen: Interactable
var _held: Node3D
var _held_water: MeshInstance3D

# Feuerlöscher
var _loe := 0                # 0 offen, 1 suchen, 2 melden, 3 fertig
var _kowalski: Interactable
var _ext_nodes := {}         # id -> Interactable
var _ext_ok := {}            # id -> true, wenn richtig beurteilt

# Rettungsgasse
var _gasse := 0              # 0 offen, 1 Stau, 2 fertig
var _kaya: Interactable
var _jam: Array[Dictionary] = []    # {"n": Interactable, "lane": "links"/"rechts", "moved": bool}
var _truck: Node3D
var _horn: AudioStreamPlayer
var _gasse_taught := false

# kleine Handbewegung (wie MissionBase.drag)
var _drag_apply := Callable()
var _drag_done := Callable()
var _drag_axis := Vector2.RIGHT
var _drag_t := 0.0
var _drag_hold := false
var _drag_ui: Control
var _drag_bar: ProgressBar


static func done_count() -> int:
	var n := 0
	for id: String in IDS:
		if Game.side_done.has(id):
			n += 1
	return n


# ---------------------------------------------------------------- Aufbau
func build(world: WorldBuilder) -> void:
	w = world
	dbg = OS.get_environment("LNA_DEBUG")
	_build_muell()
	_build_loescher()
	_build_gasse()


func bind(p: Player, h: Hud) -> void:
	player = p
	hud = h
	# Für Bilder: LNA_SIDE=gasse startet den Stau, LNA_SIDE=loescher öffnet die Nahansicht am Kiosk
	match OS.get_environment("LNA_SIDE"):
		"gasse":
			_gasse_start.call_deferred()
		"loescher":
			_loe = 1
			_loe_inspect.call_deferred("kiosk")
		"eimer":
			_muell = 1
			_muell_take.call_deferred()


func _marker(key: String, target: Node3D) -> void:
	_unmark(key)
	_markers[key] = QuestMarker.attach(target)


func _unmark(key: String) -> void:
	if _markers.has(key):
		var m: Node = _markers[key]
		if is_instance_valid(m):
			m.queue_free()
		_markers.erase(key)


func _build_muell() -> void:
	_bin = w.place("prop_muelltonne", Vector3(11.3, 0.0, 31.9), N, "floor", "")
	_passantin = w.place("figur_kollegin", Vector3(9.7, 0.0, 31.2), N, "floor", "")
	_bucket = w.place("item_eimer", Vector3(0.0, 0.0, 39.6), E, "floor", "")
	var br := w.models_named("prop_brunnen")
	_brunnen = br[0] if not br.is_empty() else null
	_passantin.interacted.connect(func(_p: Node) -> void: _muell_talk())
	_bin.interacted.connect(func(_p: Node) -> void: _muell_bin())
	_bucket.interacted.connect(func(_p: Node) -> void: _muell_take())
	if _brunnen:
		_brunnen.interacted.connect(func(_p: Node) -> void: _muell_fill())
	if Game.side_done.has("muell"):
		_muell = 4
		_passantin.prompt_text = "Mit der Passantin sprechen"
		_bucket.position = Vector3(10.3, 0.0, 32.3)
		return
	_passantin.prompt_text = "Mit der Passantin sprechen"
	_bin.prompt_text = "Mülleimer ansehen"
	_bin_smoke = Node3D.new()
	var top := WorldBuilder.combined_aabb(_bin, w).end.y
	_bin_smoke.position = Vector3(11.3, top + 0.05, 31.9)
	w.add_child(_bin_smoke)
	var sm := PixelFire.smoke(1.6)
	sm.position.y = 0.8
	_bin_smoke.add_child(sm)
	var sm2 := PixelFire.smoke(1.1)
	sm2.position = Vector3(0.1, 1.7, 0.05)
	_bin_smoke.add_child(sm2)
	_bin_smoke.add_child(PixelFire.embers(0.3))
	var gl := PixelFire.glow(0.5)
	gl.modulate = Color(1.0, 0.45, 0.15, 0.5)
	gl.position.y = 0.05
	_bin_smoke.add_child(gl)
	_marker("muell", _passantin)


func _build_loescher() -> void:
	_kowalski = w.place("figur_kollege", Vector3(-2.8, 0.0, 6.6), S, "floor", "Mit Hausmeister Kowalski sprechen")
	_kowalski.interacted.connect(func(_p: Node) -> void: _loe_talk())
	for e: Dictionary in EXT:
		var id: String = e["id"]
		var n := w.place(str(e["model"]), e["pos"], e["face"], "floor", "")
		n.interacted.connect(func(_p: Node) -> void: _loe_inspect(id))
		_ext_nodes[id] = n
	if Game.side_done.has("loescher"):
		_loe = 3
		return
	_marker("loescher", _kowalski)


func _build_gasse() -> void:
	_kaya = w.place("figur_ersthelfer", Vector3(-11.0, 0.0, 21.0), S, "floor", "Mit Fahrlehrer Herrn Kaya sprechen")
	_kaya.interacted.connect(func(_p: Node) -> void: _gasse_talk())
	if Game.side_done.has("gasse"):
		_gasse = 2
		return
	_marker("gasse", _kaya)


# ---------------------------------------------------------------- Hilfen
func _say(who: String, lines: Array, then: Callable = Callable()) -> void:
	player.set_controls(false)
	if then.is_valid():
		set_after.call(then)
	hud.show_dialog(who, lines)


func _finish(id: String, who: String, lines: Array) -> void:
	if Game.side_done.has(id):
		return
	Game.side_done[id] = true
	Game.save_game()
	_unmark(id)
	Sfx.play("fanfare", 1.1, -4.0)
	on_change.call()
	var n := done_count()
	if n >= IDS.size():
		Game.unlock("nebenauftraege")
		hud.notify("star", "Hilfsbereit!", "Alle drei Nebenaufträge erledigt. Die Nachbarschaft ist dir dankbar!", 8.0)
	else:
		hud.notify("check", "Nebenauftrag erledigt!", "%s: %d von %d Nebenaufträgen geschafft." % [NAMES[id], n, IDS.size()])
	if player != null:
		_say(who, lines)


## 3D-Nahansicht wie MissionBase.inspect(): Gegenstand drehen, Lupen anklicken, dann antworten.
func _inspect(model: String, heading: String, body: String, hotspots: Array, options: Array, cb: Callable, dbg_pick: int) -> void:
	player.set_controls(false)
	hud.blocked = true
	var layer := Control.new()
	layer.theme = UiTheme.get_theme()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.06, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	c.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.11, 0.14, 0.9), UiTheme.C_ORANGE, 3, 4))
	row.add_child(frame)
	var view := InspectView.new()
	frame.add_child(view)
	view.setup(w.load_model(model), hotspots, Vector2(420, 390))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_ORANGE, 4, 14))
	row.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(390, 0)
	p.add_child(v)
	v.add_child(UiTheme.label(heading, 21, UiTheme.C_YELLOW))
	var b := UiTheme.label(body, 15, UiTheme.C_WHITE)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(380, 0)
	v.add_child(b)
	var how := UiTheme.label(Game.t("Maus gedrückt halten: drehen · Mausrad: zoomen · Lupen anklicken"), 12, UiTheme.C_GREY)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(380, 0)
	v.add_child(how)
	view.detail = UiTheme.label("", 15, UiTheme.C_ORANGE)
	view.detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	view.detail.custom_minimum_size = Vector2(380, 0)
	v.add_child(view.detail)
	var progress := UiTheme.label("Entdeckt: 0 von %d" % hotspots.size(), 13, UiTheme.C_CREAM)
	v.add_child(progress)
	var btns: Array[Button] = []
	var picked := [false]
	var pick := func(i: int) -> void:
		if picked[0]:
			return
		picked[0] = true
		layer.queue_free()
		hud.blocked = false
		cb.call(i)
	for i in options.size():
		var btn := UiTheme.button("%d  %s" % [i + 1, options[i]], Vector2(0, 36))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(380, 36)
		btn.disabled = true
		btn.pressed.connect(func() -> void: pick.call(i))
		v.add_child(btn)
		btns.append(btn)
	view.hotspot_found.connect(func(n: int, total: int) -> void:
		progress.text = "Entdeckt: %d von %d" % [n, total]
		if n >= total:
			for b2: Button in btns:
				b2.disabled = false)
	Sfx.play("pickup")
	if dbg == "side":
		await get_tree().create_timer(0.3).timeout
		view.reveal_all()
		pick.call(dbg_pick)


## Echte Handbewegung: linke Maustaste halten und Maus in Richtung axis ziehen. apply(t) bekommt 0..1.
func _drag(text: String, axis: Vector2, apply: Callable, done: Callable, length_px: float = 300.0) -> void:
	if _drag_apply.is_valid():
		return
	player.set_controls(false)
	player.controls_enabled = false
	Game.set_look(true)
	hud.blocked = true
	_drag_apply = apply
	Game.drag_active = true
	_drag_done = done
	_drag_axis = axis.normalized()
	_drag_t = 0.0
	_drag_hold = false
	_drag_ui = PanelContainer.new()
	_drag_ui.theme = UiTheme.get_theme()
	_drag_ui.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.09, 0.13, 0.9), UiTheme.C_YELLOW, 3, 10))
	_drag_ui.position = Vector2(250, 360)
	_drag_ui.custom_minimum_size = Vector2(460, 0)
	hud.add_child(_drag_ui)
	var vb := VBoxContainer.new()
	_drag_ui.add_child(vb)
	var key := Vector2(roundf(_drag_axis.x), roundf(_drag_axis.y))
	var arrow: String = {Vector2.RIGHT: "→", Vector2.LEFT: "←", Vector2.UP: "↑", Vector2.DOWN: "↓"}.get(key, "↔")
	var word: String = {Vector2.RIGHT: "nach rechts", Vector2.LEFT: "nach links", Vector2.UP: "nach oben", Vector2.DOWN: "nach unten"}.get(key, "")
	var l := UiTheme.label("%s   %s" % [arrow, text], 16, UiTheme.C_YELLOW)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(440, 0)
	vb.add_child(l)
	vb.add_child(UiTheme.label(Game.t("Linke Maustaste halten und Maus %s ziehen · Esc: loslassen") % word, 12, UiTheme.C_GREY))
	_drag_bar = ProgressBar.new()
	_drag_bar.max_value = 1.0
	_drag_bar.step = 0.0
	_drag_bar.show_percentage = false
	_drag_bar.custom_minimum_size = Vector2(440, 14)
	vb.add_child(_drag_bar)
	apply.call(0.0)
	_drag_ui.set_meta("len", length_px)
	if dbg == "side":
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void: _drag_step(t - _drag_t), 0.0, 1.0, 0.4)


func _drag_step(dt: float) -> void:
	if not _drag_apply.is_valid():
		return
	_drag_t = clampf(_drag_t + dt, 0.0, 1.0)
	_drag_apply.call(_drag_t)
	if is_instance_valid(_drag_bar):
		_drag_bar.value = _drag_t
	if _drag_t >= 1.0:
		var d := _drag_done
		_drag_end()
		if d.is_valid():
			d.call()


func _drag_end() -> void:
	Game.drag_active = false
	_drag_apply = Callable()
	_drag_done = Callable()
	if is_instance_valid(_drag_ui):
		_drag_ui.queue_free()
	hud.blocked = false
	if not hud.is_dialog_open():
		player.set_controls(true)


func _input(event: InputEvent) -> void:
	if not _drag_apply.is_valid():
		return
	var len_px: float = float(_drag_ui.get_meta("len", 300.0)) if is_instance_valid(_drag_ui) else 300.0
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag_hold = (event as InputEventMouseButton).pressed
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _drag_hold:
		var rel := (event as InputEventMouseMotion).relative
		_drag_step(maxf(0.0, rel.dot(_drag_axis)) / len_px)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and ((event as InputEventKey).physical_keycode in [KEY_ESCAPE, KEY_E]):
		_drag_end()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 1. Glimmender Mülleimer
func _muell_talk() -> void:
	match _muell:
		0:
			_say("Passantin", ["Hey, du! Schau mal, aus dem Mülleimer qualmt es!",
				"Da hat bestimmt jemand eine Zigarette reingeworfen. Soll ich mal reingreifen und die Kippe rausholen?"], _muell_ask)
		1:
			_say("Passantin", ["Am Brunnen auf der anderen Seite steht ein Eimer. Holst du ihn?"])
		2:
			_say("Passantin", ["Füll den Eimer am Brunnen mit Wasser, schnell!"])
		3:
			_say("Passantin", ["Super, Wasser! Gieß es oben in den Mülleimer."])
		_:
			_say("Passantin", ["Danke nochmal! Kippen kommen nur noch in den Aschenbecher, und zwar ganz ausgedrückt."])


func _muell_bin() -> void:
	if _muell == 3:
		_muell_pour()
	elif _muell == 0:
		_muell_talk()
	else:
		player.set_controls(false)
		hud.show_dialog("Mülleimer", ["Es qualmt und riecht verbrannt. Unten im Müll glimmt es. Nicht reingreifen!"])


func _muell_ask() -> void:
	hud.choose_box("Was ist jetzt richtig?", ["Reingreifen und die Kippe rausholen", "Kräftig reinpusten", "Nicht reingreifen. Wasser holen und reingießen"],
		func(i: int) -> void:
			if i == 2:
				Sfx.play("success")
				_muell_accept()
				_say("Passantin", ["Gute Idee! Da drüben am Brunnen steht ein Eimer. Füll ihn mit Wasser und gieß es oben in den Mülleimer."])
			elif i == 0:
				Sfx.play("ui_error")
				_say("Passantin", ["Lieber nicht! Glut ist richtig heiß, du verbrennst dich. Und wenn du im Müll wühlst, bekommt das Feuer Luft und flammt auf."], _muell_ask)
			else:
				Sfx.play("ui_error")
				_say("Passantin", ["Oh nein! Pusten bringt Sauerstoff. Dann wird aus der Glut ganz schnell eine Flamme."], _muell_ask))


func _muell_accept() -> void:
	_muell = 1
	_passantin.prompt_text = "Mit der Passantin sprechen"
	_bucket.prompt_text = "Eimer nehmen"
	_marker("muell", _bucket)


func _muell_take() -> void:
	if _muell != 1:
		return
	_muell = 2
	_bucket.prompt_text = ""
	_bucket.visible = false
	_bucket.position.y = -50.0
	_held = w.load_model("item_eimer")
	player.camera.add_child(_held)
	_held.scale = Vector3.ONE * 0.7
	_held.position = Vector3(0.38, -0.42, -0.75)
	_held.rotation = Vector3(0.1, 0.3, 0)
	_held_water = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var a := WorldBuilder.combined_aabb(_held, _held)
	cm.top_radius = a.size.x * 0.4
	cm.bottom_radius = a.size.x * 0.4
	cm.height = 0.02
	_held_water.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.6, 0.95)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_held_water.material_override = mat
	_held_water.position = Vector3(a.get_center().x, a.end.y - 0.04, a.get_center().z)
	_held_water.visible = false
	_held.add_child(_held_water)
	Sfx.play("pickup")
	if _brunnen:
		_brunnen.prompt_text = "Eimer am Brunnen füllen"
		_marker("muell", _brunnen)
	if hud:
		hud.toast("Eimer genommen. Jetzt am Brunnen mit Wasser füllen!", 4.0)


func _muell_fill() -> void:
	if _muell != 2:
		return
	_drag("Eimer ins Wasser tauchen und füllen", Vector2.DOWN, func(t: float) -> void:
		_held.position.y = -0.42 - t * 0.25
		_held_water.visible = t > 0.3
		_held_water.scale = Vector3.ONE * (0.4 + t * 0.6), _muell_filled, 260.0)


func _muell_filled() -> void:
	_muell = 3
	_held.position.y = -0.42
	_held_water.visible = true
	_held_water.scale = Vector3.ONE
	Sfx.play("whoosh", 0.7, -6.0)
	if _brunnen:
		_brunnen.prompt_text = ""
	_bin.prompt_text = "Wasser in den Mülleimer gießen"
	_marker("muell", _bin)
	hud.toast("Der Eimer ist voll. Jetzt zurück zum qualmenden Mülleimer!", 4.0)


func _muell_pour() -> void:
	if _muell != 3:
		return
	player.look_at_point(_bin.global_position + Vector3(0, 1.0, 0))
	_drag("Eimer kippen und das Wasser oben in den Mülleimer gießen", Vector2.DOWN, func(t: float) -> void:
		_held.rotation.x = 0.1 + t * 1.5
		_held_water.visible = t < 0.85, _muell_poured, 280.0)


func _muell_poured() -> void:
	Sfx.play("extinguish_hiss")
	if is_instance_valid(_held):
		_held.queue_free()
	_held = null
	_bucket.position = Vector3(10.3, 0.0, 32.3)
	_bucket.visible = true
	_bin.prompt_text = ""
	if _bin_smoke:
		var sm := _bin_smoke
		_bin_smoke = null
		var tw := create_tween()
		tw.tween_property(sm, "scale", Vector3(1.0, 0.3, 1.0), 2.5)
		tw.tween_callback(sm.queue_free)
	_muell = 4
	_finish("muell", "Passantin", ["Puh, es zischt und qualmt nicht mehr. Danke dir!",
		"Zigarettenkippen gehören nie in den Mülleimer. Die Glut kann im Müll stundenlang weiterglimmen und dann plötzlich brennen.",
		"Kippen immer ganz ausdrücken und in einen Aschenbecher werfen. Und wenn es schon richtig brennt: Abstand halten und die 112 rufen."])


# ---------------------------------------------------------------- 2. Feuerlöscher-Check
func _loe_talk() -> void:
	match _loe:
		0:
			_say("Hausmeister Kowalski", ["Moin! Ich bin Kowalski, der Hausmeister. Draußen stehen drei Feuerlöscher: an der Garage, am Kiosk und an der Lagerhalle.",
				"Feuerlöscher müssen mindestens alle zwei Jahre von einer Fachkraft geprüft werden. Das steht auf der Prüfplakette.",
				"Kannst du dir alle drei genau anschauen? Wenn einer abgelaufen ist, sag mir Bescheid!"], _loe_start)
		1:
			var left: Array = []
			for e: Dictionary in EXT:
				if not _ext_ok.has(e["id"]):
					left.append(e["where"])
			_say("Hausmeister Kowalski", ["Noch offen: " + ", ".join(left) + ". Schau auf die Prüfplakette!"])
		2:
			_say("Hausmeister Kowalski", ["Und, hast du alle drei angeschaut?"], _loe_report)
		_:
			_say("Hausmeister Kowalski", ["Der neue Löscher am Kiosk ist schon bestellt. Danke für deine Hilfe!"])


func _loe_start() -> void:
	_loe = 1
	_unmark("loescher")
	for e: Dictionary in EXT:
		var id: String = e["id"]
		var n: Interactable = _ext_nodes[id]
		n.prompt_text = "Feuerlöscher %s prüfen" % e["where"]
		_marker("ext_" + id, n)
	if hud:
		hud.toast("Finde die drei Feuerlöscher: Garage, Kiosk, Lagerhalle.", 5.0)


func _loe_inspect(id: String) -> void:
	if _loe != 1:
		if _loe >= 2:
			player.set_controls(false)
			hud.show_dialog("Feuerlöscher", ["Den hast du schon geprüft."])
		return
	var e: Dictionary = {}
	for x: Dictionary in EXT:
		if x["id"] == id:
			e = x
	var bad: bool = e["bad"]
	var plak := "Nächste Prüfung: %s." % e["date"]
	var hs := [
		{"pos": Vector3(0, 0.0, -1), "label": "Prüfplakette", "text": plak},
		{"pos": Vector3(-0.4, 0.6, -0.8), "label": "Manometer", "text": "Der Zeiger steht im grünen Bereich. Druck ist da."},
		{"pos": Vector3(0.6, 0.95, 0.0), "label": "Sicherungsstift", "text": "Stift und Plombe sind dran. Der Löscher wurde nicht benutzt."},
	]
	_inspect(str(e["model"]), "Feuerlöscher %s" % e["where"], "Dreh den Löscher und schau dir alle drei Stellen genau an. Ist er in Ordnung?",
		hs, ["Alles in Ordnung", "Abgelaufen! Kowalski Bescheid sagen"],
		func(i: int) -> void: _loe_judge(id, i == 1), 1 if bad else 0)


func _loe_judge(id: String, says_bad: bool) -> void:
	var e: Dictionary = {}
	for x: Dictionary in EXT:
		if x["id"] == id:
			e = x
	var bad: bool = e["bad"]
	if says_bad != bad:
		Sfx.play("ui_error")
		if bad:
			_say("Feuerlöscher", ["Schau noch mal auf die Plakette: %s. Das Datum ist schon vorbei! Dieser Löscher ist abgelaufen." % e["date"]])
		else:
			_say("Feuerlöscher", ["Schau noch mal genau: Die nächste Prüfung ist erst %s. Druck ist da, die Plombe ist dran. Der ist in Ordnung." % e["date"]])
		return
	Sfx.play("success")
	_ext_ok[id] = true
	(_ext_nodes[id] as Interactable).prompt_text = ""
	_unmark("ext_" + id)
	player.set_controls(true)
	if _ext_ok.size() >= EXT.size():
		_loe = 2
		_marker("loescher", _kowalski)
		hud.toast("Alle drei geprüft! Geh zurück zu Hausmeister Kowalski vor der Firma.", 5.0)
	else:
		hud.toast("Geprüft: %d von %d Feuerlöschern." % [_ext_ok.size(), EXT.size()], 3.5)


func _loe_report() -> void:
	var opts: Array = []
	for e: Dictionary in EXT:
		opts.append("Der Löscher %s" % e["where"])
	opts.append("Alle sind in Ordnung")
	hud.choose_box("Welcher Feuerlöscher ist abgelaufen?", opts, func(i: int) -> void:
		if i < EXT.size() and bool(EXT[i]["bad"]):
			_loe_done()
		else:
			Sfx.play("ui_error")
			_say("Hausmeister Kowalski", ["Hm, bist du sicher? Denk an die Plaketten. Bei einem war das Datum schon vorbei."], _loe_report))


func _loe_done() -> void:
	_loe = 3
	Sfx.play("success")
	_finish("loescher", "Hausmeister Kowalski", ["Der am Kiosk, Prüfung schon im Mai 2024 fällig? Gut, dass du das gesehen hast!",
		"Ein abgelaufener Löscher funktioniert im Notfall vielleicht nicht. Darum: Plakette anschauen und Bescheid geben, wenn das Datum vorbei ist.",
		"Und nach jeder Benutzung muss ein Löscher neu gefüllt werden, auch wenn nur ganz kurz gesprüht wurde. Danke, du hast ein gutes Auge!"])


# ---------------------------------------------------------------- 3. Rettungsgasse
func _gasse_talk() -> void:
	match _gasse:
		0:
			_say("Fahrlehrer Herr Kaya", ["Hallo! Ich bin Fahrlehrer. Hörst du das? Ein Martinshorn!",
				"Oh je, auf der Straße steht alles im Stau, auf beiden Spuren Richtung Stadt. Da kommt das Löschfahrzeug nicht durch!"], _gasse_start)
		1:
			_say("Fahrlehrer Herr Kaya", ["Klick die Autos an und zeig den Fahrer*innen, wohin sie fahren müssen. Wir brauchen eine Gasse in der Mitte!"])
		_:
			_say("Fahrlehrer Herr Kaya", ["Weißt du noch? Linke Spur nach links, alle anderen nach rechts. Und die Gasse schon bilden, wenn der Verkehr stockt."])


func _gasse_start() -> void:
	if _gasse != 0:
		return
	_gasse = 1
	_unmark("gasse")
	set_traffic.call(true)
	# Der Stau steht westlich vom Zebrastreifen (x -3 bis 3), versetzt, damit die Ausrufezeichen nicht übereinander hängen
	var cars := [["fahrzeug_auto_blau", -13.0, 23.8, "links"], ["fahrzeug_auto_weiss", -7.5, 23.8, "links"],
		["fahrzeug_auto_gruen", -10.5, 28.2, "rechts"], ["fahrzeug_auto_rot", -5.0, 28.2, "rechts"]]
	_jam.clear()
	for c: Array in cars:
		var n := w.prop(str(c[0]), Vector3(float(c[1]), 0, float(c[2])), E, true, "")
		var rec := {"n": n, "lane": str(c[3]), "moved": false}
		_jam.append(rec)
		n.prompt_text = "Auto auf der %s Spur lenken" % ("linken" if c[3] == "links" else "rechten")
		n.interacted.connect(func(_p: Node) -> void: _gasse_car(rec))
		_marker("car_%d" % _jam.size(), n)
		rec["key"] = "car_%d" % _jam.size()
	_truck = w.prop("fahrzeug_feuerwehr", Vector3(-58.0, 0, 26.0), E, false)
	_horn = Sfx.loop("martinshorn_loop", -14.0)
	var tw := create_tween()
	tw.tween_property(_truck, "position:x", -20.5, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _horn:
		tw.parallel().tween_property(_horn, "volume_db", Sfx.sfx_db - 4.0, 6.0)
	if hud:
		hud.notify("flame", "Rettungsgasse!", "Das Löschfahrzeug steckt fest. Klick die Autos an und lenke sie zur Seite.", 7.0)


func _gasse_car(rec: Dictionary) -> void:
	if _gasse != 1 or rec["moved"] or _drag_apply.is_valid():
		return
	player.set_controls(false)
	var lane: String = rec["lane"]
	if _gasse_taught:
		_gasse_steer(rec)
		return
	hud.choose_box("Dieses Auto steht auf der %s Spur. Wohin fährt es?" % ("linken" if lane == "links" else "rechten"),
		["Ganz nach links", "Ganz nach rechts", "Stehen bleiben, wo es ist"], func(i: int) -> void:
			var ok := (i == 0 and lane == "links") or (i == 1 and lane == "rechts")
			if ok:
				Sfx.play("success")
				_gasse_taught = true
				_gasse_steer(rec)
			else:
				Sfx.play("ui_error")
				_say("Fahrlehrer Herr Kaya", ["Nicht ganz! Die Regel ist: Die ganz linke Spur fährt nach links, alle anderen Spuren fahren nach rechts. So entsteht in der Mitte eine Gasse."]))


func _gasse_steer(rec: Dictionary) -> void:
	var n: Interactable = rec["n"]
	var left: bool = rec["lane"] == "links"
	var z0 := n.position.z
	var z1 := 22.9 if left else 29.1
	var yaw0 := n.rotation.y
	_drag("Lenkrad %s drehen und das Auto an den Rand rollen" % ("nach links" if left else "nach rechts"), Vector2.LEFT if left else Vector2.RIGHT,
		func(t: float) -> void:
			n.position.z = lerpf(z0, z1, t)
			n.rotation.y = yaw0 + sin(t * PI) * (0.18 if left else -0.18),
		func() -> void: _gasse_moved(rec), 260.0)


func _gasse_moved(rec: Dictionary) -> void:
	rec["moved"] = true
	(rec["n"] as Interactable).prompt_text = ""
	_unmark(str(rec["key"]))
	Sfx.play("ui_confirm")
	var left := 0
	for r: Dictionary in _jam:
		if not r["moved"]:
			left += 1
	if left > 0:
		hud.toast("Gut so! Noch %d Auto%s." % [left, "" if left == 1 else "s"], 3.0)
		return
	_gasse_pass()


func _gasse_pass() -> void:
	hud.toast("Die Gasse ist frei! Das Löschfahrzeug fährt durch.", 4.0)
	var tw := create_tween()
	tw.tween_property(_truck, "position:x", 70.0, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _horn:
		tw.parallel().tween_property(_horn, "volume_db", -60.0, 6.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(_gasse_cleanup)
	_gasse = 2
	_finish("gasse", "Fahrlehrer Herr Kaya", ["Klasse, das Löschfahrzeug ist durch! So geht die Rettungsgasse:",
		"Die ganz linke Spur fährt nach links, alle anderen Spuren fahren nach rechts. Die Gasse entsteht zwischen der linken und den anderen Spuren.",
		"Wichtig: Die Gasse schon bilden, wenn der Verkehr stockt, nicht erst, wenn das Martinshorn da ist. Und niemals hinter dem Einsatzfahrzeug durch die Gasse fahren!",
		"Gibt es nur eine Spur pro Richtung, fahren alle so weit wie möglich nach rechts und halten an."])


func _gasse_cleanup() -> void:
	if _horn:
		_horn.stop()
		_horn.queue_free()
		_horn = null
	if is_instance_valid(_truck):
		_truck.queue_free()
	_truck = null
	var tw := create_tween().set_parallel()
	for r: Dictionary in _jam:
		var n: Node3D = r["n"]
		tw.tween_property(n, "rotation:y", WorldBuilder.yaw_for(E), 0.6)
		tw.tween_property(n, "position:x", 75.0, 7.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.6)
	tw.chain().tween_callback(func() -> void:
		for r: Dictionary in _jam:
			(r["n"] as Node).queue_free()
		_jam.clear()
		set_traffic.call(false))


# ---------------------------------------------------------------- Test
## LNA_DEBUG=side: alle drei Aufträge über die echten Schritte lösen, Ergebnis ausgeben, Spiel beenden.
func debug_run() -> void:
	for id: String in IDS:
		Game.side_done.erase(id)
	await get_tree().create_timer(1.0).timeout
	# 1. Mülleimer
	_muell_accept()
	_muell_take()
	_muell_fill()
	await _wait_drag()
	_muell_pour()
	await _wait_drag()
	print("SIDE muell=%s smoke_gone=%s" % [Game.side_done.has("muell"), _bin_smoke == null])
	# 2. Feuerlöscher
	_loe_start()
	for e: Dictionary in EXT:
		_loe_inspect(str(e["id"]))
		await get_tree().create_timer(0.6).timeout
	print("SIDE loescher_checked=%d state=%d" % [_ext_ok.size(), _loe])
	_loe_done()
	# 3. Rettungsgasse
	_gasse_start()
	await get_tree().create_timer(6.5).timeout
	_gasse_taught = true
	for r: Dictionary in _jam.duplicate():
		_gasse_steer(r)
		await _wait_drag()
	var zs: Array = []
	for r: Dictionary in _jam:
		zs.append("%.1f" % (r["n"] as Node3D).position.z)
	print("SIDE gasse=%s car_z=%s" % [Game.side_done.has("gasse"), ",".join(zs)])
	await get_tree().create_timer(15.0).timeout
	print("SIDE done=%d jam_left=%d truck=%s" % [done_count(), _jam.size(), _truck != null])
	for id: String in IDS:
		Game.side_done.erase(id)
	Game.save_game()
	get_tree().quit()


func _wait_drag() -> void:
	await get_tree().create_timer(0.1).timeout
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
