extends MissionBase
## Einweisung (Tutorial): Löschi zeigt im Übungsraum Schritt für Schritt die Steuerung.
## Laufen, rennen, ducken, mit E sprechen, Löscher nehmen, mit Q ablegen und wieder nehmen, Übungsfeuer löschen, Tablet mit Tab.
## Kein Stempel, keine Zeitwertung. Danach geht es zurück in die Lobby.

const STEPS := [
	["Mit W A S D zur gelben Markierung laufen", "Schau dich mit der Maus um und lauf mit W A S D zur gelben Markierung auf dem Boden."],
	["Mit Shift rennen", "Halte Shift gedrückt, während du läufst. So rennst du."],
	["Mit Strg ducken", "Halte Strg (oder C) gedrückt. So duckst du dich, zum Beispiel unter Rauch."],
	["Löschi mit E ansprechen", "Schau mich an und drück E. Mit E sprichst du mit Leuten und benutzt Dinge."],
	["Feuerlöscher von der Wand nehmen", "Nimm den ABC-Löscher von der Wand: hingehen, anschauen, E drücken."],
	["Mit Q ablegen und wieder aufheben", "Drück Q, dann legst du ihn vor dir ab. Danach nimmst du ihn mit E wieder auf."],
	["Übungsfeuer löschen", "Jetzt das Übungsfeuer in der Tonne: Linke Maustaste gedrückt halten und auf die Glut unten zielen."],
	["Mit Tab das Tablet öffnen und weglegen", "Zum Schluss dein Tablet: Drück Tab. Mit Tab oder Esc legst du es wieder weg."],
]

var _step := -1
var _hold := 0.0
var _spot: Node3D
var _loeschi: Interactable
var _ext: Interactable
var _tonne: Node3D
var _mark: QuestMarker
var _dropped := false
var _fire: Dictionary
var _tablet: TabletOS
var _hint: Label


func _setup() -> void:
	index = -1
	title = "Grundlagen"
	time_limit = 3600.0
	HX = 5.0
	HZ = 4.0
	floor_kind = "fliese"


func _intro() -> Array:
	return ["Löschi", ["Hallo %s, ich bin Löschi! Frau Funke hat mich gebeten, dir kurz die Grundlagen zu zeigen." % Game.player_name,
		"Oben links siehst du immer, was als Nächstes dran ist. Keine Sorge: Hier gibt es keine Zeit und keine Fehler."]]


func _build() -> void:
	# Tafel an der Nordwand
	var board := solid_box(Vector3(3.6, 1.3, 0.04), Vector3(0, 2.05, -HZ + 0.02), pixel_material("dunkel"), false)
	board.set_meta("audit_skip", true)
	sign_text("ÜBUNGSRAUM", Vector3(0, 2.48, -HZ + 0.04), S, 0.22, UiTheme.C_YELLOW)
	sign_text("E benutzen   Q ablegen", Vector3(0, 2.12, -HZ + 0.04), S, 0.16, UiTheme.C_CREAM)
	sign_text("Tab Tablet   Maus links löschen", Vector3(0, 1.84, -HZ + 0.04), S, 0.16, UiTheme.C_CREAM)
	# Löschi auf einem Tisch
	var desk := place("deko_missionstisch", Vector3(-2.6, 0, -2.6), S)
	_loeschi = place("deko_loeschi_maskottchen", Vector3(-2.6, 0, -2.6), S, "top", "", 1.0, desk)
	_loeschi.interacted.connect(func(_p: Node) -> void: _talk())
	# Löscher an der Ostwand
	_ext = make_pickup("abc", Vector3(HX, 0.85, 0.6), W, 1.0, "wall")
	place("schild_loescher", Vector3(HX, 1.6, 0.6), W, "wall", "", 1.0, null, false)
	# Übungstonne (das Feuer kommt erst in Schritt 7)
	_tonne = place("moebel_metalltonne", Vector3(2.6, 0, -2.4), S)
	place("schild_warnung_feuergefahr", Vector3(2.6, 1.6, -HZ), S, "wall", "", 1.0, null, false)
	place("moebel_pflanze", Vector3(-HX + 0.4, 0, HZ - 0.4), S, "floor", "", 1.3)
	# Gelbe Bodenmarkierung für den ersten Schritt
	_spot = Node3D.new()
	add_child(_spot)
	_spot.position = Vector3(0, 0.0, -1.2)
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 0.02
	cm.radial_segments = 16
	ring.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = UiTheme.C_YELLOW
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = m
	ring.position.y = 0.012
	_spot.add_child(ring)
	set_tasks(STEPS.map(func(s: Array) -> String: return s[0]))


func _ready() -> void:
	super()
	_lbl_title.text = "Übung · Grundlagen"
	# keine Zeit, keine Fehlerzählung anzeigen
	_lbl_time.get_parent().get_parent().visible = false
	# Löschis Erklärung zum aktuellen Schritt steht direkt unter der Aufgabenliste
	_hint = UiTheme.label("", 14, UiTheme.C_CREAM)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(296, 0)
	_tasks_box.get_parent().add_child(_hint)


func _on_start() -> void:
	_next()


func _next() -> void:
	if _step >= 0:
		task_done(_step)
		Sfx.play("ui_confirm")
	_step += 1
	_hold = 0.0
	if _mark:
		_mark.queue_free()
		_mark = null
	if _step >= STEPS.size():
		_hint.text = ""
		_done()
		return
	_hint.text = "Löschi: " + str(STEPS[_step][1])
	Sfx.play("dialog_blip_low")
	match _step:
		0:
			_mark = QuestMarker.attach(_spot, -0.45)
		3:
			_loeschi.prompt_text = "Mit Löschi sprechen"
			_mark = QuestMarker.attach(_loeschi)
		4:
			if held == "abc":
				_next.call_deferred()
				return
			_mark = QuestMarker.attach(_ext)
		6:
			_fire = fire_on(_tonne, "A", "Übungsfeuer in der Tonne", 1.2, 0.12)
			_mark = QuestMarker.attach(_tonne, 0.6)
			if held != "abc":
				_hint.text += " Nimm dir dafür zuerst wieder den Löscher!"


func _tick(delta: float) -> void:
	match _step:
		0:
			var d := player.global_position - _spot.global_position
			if Vector2(d.x, d.z).length() < 0.6:
				_spot.visible = false
				_next()
		1:
			var v := Vector2(player.velocity.x, player.velocity.z).length()
			if Input.is_action_pressed("sprint") and v > 2.5:
				_hold += delta
				if _hold > 0.6:
					_next()
		2:
			if Input.is_action_pressed("crouch"):
				_hold += delta
				if _hold > 0.5:
					_next()
		4:
			if held == "abc":
				_next()
		5:
			if held == "" and not _dropped:
				_dropped = true
				_hint.text = "Löschi: Gut! Und jetzt nimm ihn mit E wieder auf."
			elif held == "abc" and _dropped:
				_next()


func _talk() -> void:
	if _step == 3:
		say("Löschi", ["Genau so! Mit E redest du mit Leuten, öffnest Türen und nimmst Sachen in die Hand."], _next)
	else:
		say("Löschi", ["Ich bin da, wenn du mich brauchst. Schau oben links, was als Nächstes dran ist."])


func _on_fire_out(_f: Dictionary) -> void:
	if _step == 6:
		say("Löschi", ["Super gelöscht! Merke: immer auf die Glut unten zielen, nicht in die Flammen oben."], _next)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("tablet") and _step == 7 and _tablet == null and not hud.is_dialog_open() and player.controls_enabled:
		get_viewport().set_input_as_handled()
		_open_tablet()


func _open_tablet() -> void:
	_tablet = TabletOS.open(self, player, hud)
	_tablet.closed.connect(func() -> void:
		_tablet = null
		if _step == 7:
			_next())


func _done() -> void:
	Game.tutorial_done = true
	Game.save_game()
	finished = true
	running = false
	say("Löschi", ["Das war's schon! Jetzt kennst du alles, was du für die Einsätze brauchst.",
		"Deine Einsätze startest du auf dem Tablet im Programm Einsätze. Fang mit M1 an. Viel Erfolg, %s!" % Game.player_name], func() -> void:
			_go_lobby())


func _debug_auto() -> void:
	await get_tree().create_timer(0.3).timeout
	player.global_position = Vector3(0, 0.05, -1.2)
	await get_tree().create_timer(0.4).timeout
	_next()   # rennen
	_next()   # ducken
	_talk()
	while hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	_take(_ext)
	await get_tree().create_timer(0.3).timeout
	drop_held()
	await get_tree().create_timer(0.3).timeout
	_take(_ext)
	await get_tree().create_timer(0.3).timeout
	extinguish(_fire)
	while hud.is_dialog_open() or _step < 7:
		await get_tree().create_timer(0.1).timeout
	_open_tablet()
	await get_tree().create_timer(1.0).timeout
	print("TUT tablet_open=%s" % (_tablet != null))
	_tablet._os.shutdown()
