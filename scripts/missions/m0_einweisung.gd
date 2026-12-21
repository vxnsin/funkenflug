extends MissionBase
## Einweisung (Tutorial): Löschi zeigt im Übungsraum Schritt für Schritt die Steuerung.
## Laufen, rennen, ducken, mit E sprechen, mit H einen Tipp holen, einen Löscher genau anschauen (3D-Nahansicht),
## Löscher nehmen, mit Q ablegen und wieder nehmen, ein Fenster mit der Maus zuschieben, Übungsfeuer löschen, Tablet mit Tab.
## Kein Stempel, keine Zeitwertung. Danach geht es zurück in die Lobby.

const STEPS := [
	["Mit W A S D zur gelben Markierung laufen", "Schau dich mit der Maus um und lauf mit W A S D zur gelben Markierung auf dem Boden."],
	["Mit Shift rennen", "Halte Shift gedrückt, während du läufst. So rennst du."],
	["Mit Strg ducken", "Halte Strg (oder C) gedrückt. So duckst du dich, zum Beispiel unter Rauch."],
	["Löschi mit E ansprechen", "Schau mich an und drück E. Mit E sprichst du mit Leuten und benutzt Dinge."],
	["Mit H einen Tipp holen", "Wenn du mal nicht weiterweißt: Drück H. Dann sag ich dir, was zu tun ist. Probier es gleich aus!"],
	["Den Löscher am Tisch genau anschauen", "Manche Dinge nimmst du in die Hand: Geh zum Löscher neben meinem Tisch und drück E. Dreh ihn mit der Maus und klick die Lupen an."],
	["Feuerlöscher von der Wand nehmen", "Nimm den ABC-Löscher von der Wand: hingehen, anschauen, E drücken."],
	["Mit Q ablegen und wieder aufheben", "Drück Q, dann legst du ihn vor dir ab. Danach nimmst du ihn mit E wieder auf."],
	["Fenster mit der Maus zuschieben", "Manches bewegst du mit der Maus: Geh zum offenen Fenster, drück E, halte die linke Maustaste und zieh die Maus nach links."],
	["Übungsfeuer löschen", "Jetzt das Übungsfeuer in der Tonne: Linke Maustaste gedrückt halten und auf die Glut unten zielen."],
	["Mit Tab das Tablet öffnen und weglegen", "Zum Schluss dein Tablet: Drück Tab. Mit Tab oder Esc legst du es wieder weg."],
]
const S_TALK := 3
const S_HINT := 4
const S_LOOK := 5
const S_TAKE := 6
const S_DROP := 7
const S_WINDOW := 8
const S_FIRE := 9
const S_TABLET := 10

var _step := -1
var _hold := 0.0
var _spot: Node3D
var _loeschi: Interactable
var _ext: Interactable
var _look_ext: Interactable
var _win_pivot: Node3D
var _win_body: Interactable
var _win_closed := false
var _tonne: Node3D
var _mark: QuestMarker
var _dropped := false
var _hints0 := 0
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
	sign_text("E benutzen   Q ablegen   H Tipp", Vector3(0, 2.12, -HZ + 0.04), S, 0.16, UiTheme.C_CREAM)
	sign_text("Tab Tablet   Maus links löschen", Vector3(0, 1.84, -HZ + 0.04), S, 0.16, UiTheme.C_CREAM)
	# Löschi auf einem Tisch
	var desk := place("deko_missionstisch", Vector3(-2.6, 0, -2.6), S)
	_loeschi = place("deko_loeschi_maskottchen", Vector3(-2.6, 0, -2.6), S, "top", "", 1.0, desk)
	_loeschi.interacted.connect(func(_p: Node) -> void: _talk())
	# Übungs-Löscher zum genauen Anschauen neben dem Tisch
	_look_ext = place("item_feuerloescher_abc", Vector3(-1.45, 0, -2.6), S, "floor", "", 1.1)
	_look_ext.interacted.connect(func(_p: Node) -> void: _look())
	# Löscher an der Ostwand
	_ext = make_pickup("abc", Vector3(HX, 0.85, 0.6), W, 1.0, "wall")
	place("schild_loescher", Vector3(HX, 1.6, 0.6), W, "wall", "", 1.0, null, false)
	# Offenes Fenster an der Westwand (wird mit der Maus zugeschoben)
	_make_window(0.6)
	# Übungstonne (das Feuer kommt erst später)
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
	set_hints(["Die gelbe Markierung liegt mitten im Raum auf dem Boden. Dreh dich mit der Maus, bis du sie siehst, und lauf mit W hin.",
		"Lauf los und halte dabei Shift gedrückt.",
		"Halte Strg oder C gedrückt, bis der Haken kommt.",
		"Ich stehe auf dem Tisch hinten links. Schau mich an und drück E.",
		"Genau so! Mit H bekommst du in jeder Mission einen Tipp zur Aufgabe, die gerade dran ist. Wenn eine Mission mal nicht klappt, kannst du beim nächsten Versuch den leichten Modus nehmen.",
		"Der Löscher steht rechts neben meinem Tisch auf dem Boden. Drück E, dann klick die beiden Lupen an.",
		"Der Löscher hängt an der rechten Wand unter dem roten Schild. Schau ihn an und drück E.",
		"Drück Q zum Ablegen. Dann schau den Löscher am Boden an und drück E.",
		"Das offene Fenster ist an der linken Wand. Drück E davor, halte die linke Maustaste und zieh die Maus nach links.",
		"Die Tonne steht hinten rechts. Halte den Löscher, ziel auf die Glut unten und halte die linke Maustaste gedrückt.",
		"Drück Tab. Dann noch einmal Tab oder Esc zum Weglegen."])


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
	_hints0 = hints_used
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
		S_TALK:
			_loeschi.prompt_text = "Mit Löschi sprechen"
			_mark = QuestMarker.attach(_loeschi)
		S_HINT:
			_loeschi.prompt_text = ""
		S_LOOK:
			_look_ext.prompt_text = "Genau anschauen"
			_mark = QuestMarker.attach(_look_ext)
		S_TAKE:
			if held == "abc":
				_next.call_deferred()
				return
			_mark = QuestMarker.attach(_ext)
		S_WINDOW:
			_win_body.prompt_text = "Fenster schließen"
			_mark = QuestMarker.attach(_win_body, 0.4)
		S_FIRE:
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
		S_HINT:
			# Der Tipp wurde angezeigt und weggeklickt
			if hints_used > _hints0 and not hud.is_dialog_open():
				_next()
		S_TAKE:
			if held == "abc":
				_next()
		S_DROP:
			if held == "" and not _dropped:
				_dropped = true
				_hint.text = "Löschi: Gut! Und jetzt nimm ihn mit E wieder auf."
			elif held == "abc" and _dropped:
				_next()


func _talk() -> void:
	if _step == S_TALK:
		say("Löschi", ["Genau so! Mit E redest du mit Leuten, öffnest Türen und nimmst Sachen in die Hand."], _next)
	elif _step == S_HINT:
		say("Löschi", ["Drück einfach H, dann bekommst du einen Tipp."])
	else:
		say("Löschi", ["Ich bin da, wenn du mich brauchst. Schau oben links, was als Nächstes dran ist. Oder drück H für einen Tipp."])


# ---------------------------------------------------------------- Genau anschauen
func _look() -> void:
	if _step != S_LOOK:
		if _step < S_LOOK:
			toast("Gleich! Schau oben links, was gerade dran ist.", 2.5)
		return
	inspect("item_feuerloescher_abc", "Genau hinschauen", "Das ist die Nahansicht. Dreh den Löscher mit gedrückter Maustaste und klick auf die beiden Lupen. Ist er einsatzbereit?",
		[{"pos": Vector3(0, 0.0, -1), "label": "Prüfplakette", "text": "Nächste Prüfung: 05/2027. Die Plakette ist noch gültig."},
		 {"pos": Vector3(0, 0.85, -1), "label": "Sicherungsstift", "text": "Stift und Plombe sind dran. Der Löscher wurde noch nie benutzt."}],
		["Ja: geprüft und unbenutzt", "Nein, der ist kaputt"], func(a: int) -> void:
			_look_ext.prompt_text = ""
			if a == 0:
				say("Löschi", ["Richtig! Plakette gültig, Plombe dran: Der Löscher ist einsatzbereit.",
					"So schaust du dir in den Einsätzen viele Dinge genau an. Die Lupen zeigen dir, worauf es ankommt."], _next)
			else:
				say("Löschi", ["Fast! Die Plakette ist noch gültig und die Plombe ist dran. Also ist der Löscher einsatzbereit.",
					"So schaust du dir in den Einsätzen viele Dinge genau an. Die Lupen zeigen dir, worauf es ankommt."], _next), true)


# ---------------------------------------------------------------- Fenster
func _make_window(z: float) -> void:
	var x := -HX + 0.02
	var y0 := 1.0
	var w := 1.3
	var h := 1.2
	var frame := pixel_material("dunkel")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.62, 0.83, 0.9, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color("9fd3e6")
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for b: Node3D in [solid_box(Vector3(0.03, h + 0.12, w + 0.12), Vector3(x, y0 + h / 2.0, z), frame, false),
			solid_box(Vector3(0.02, h, w), Vector3(x + 0.02, y0 + h / 2.0, z), sky, false),
			solid_box(Vector3(0.3, 0.05, w + 0.2), Vector3(x + 0.15, y0 - 0.03, z), pixel_material("hell"), false)]:
		b.set_meta("audit_skip", true)
	# Fensterflügel: Scharnier an der Nordkante, offen ins Zimmer gedreht
	_win_pivot = Node3D.new()
	_win_pivot.position = Vector3(x + 0.06, y0 + h / 2.0, z - w / 2.0)
	_win_pivot.rotation.y = deg_to_rad(70.0)
	_win_pivot.set_meta("audit_skip", true)
	add_child(_win_pivot)
	_win_body = Interactable.new()
	_win_body.position = Vector3(0, 0, w / 2.0)
	_win_body.prompt_text = ""
	_win_pivot.add_child(_win_body)
	for part: Array in [[Vector3(0.04, h, w), glass], [Vector3(0.05, h, 0.06), frame], [Vector3(0.05, 0.06, w), frame]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = part[1]
		_win_body.add_child(mi)
	(_win_body.get_child(1) as Node3D).position.z = w / 2.0 - 0.03
	(_win_body.get_child(2) as Node3D).position.y = h / 2.0 - 0.03
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.12, h, w)
	cs.shape = bs
	_win_body.add_child(cs)
	_win_body.interacted.connect(func(_p: Node) -> void: _close_window())


func _close_window() -> void:
	if _win_closed:
		return
	if _step != S_WINDOW:
		toast("Das Fenster kommt gleich dran. Schau oben links, was gerade dran ist.", 2.5)
		return
	drag("Fenster zuschieben", Vector2.LEFT, func(t: float) -> void:
		_win_pivot.rotation.y = lerpf(deg_to_rad(70.0), 0.0, t), func() -> void:
		_win_closed = true
		_win_body.prompt_text = ""
		Sfx.play("door_close", 1.3, -6.0)
		say("Löschi", ["Zu! So bewegst du in den Einsätzen Dinge mit der Hand: Fenster zuschieben, Ventile zudrehen, Stecker ziehen.",
			"Wenn du loslassen willst, drück Esc. Dein Fortschritt bleibt dann erhalten."], _next),
		260.0, inverse_lerp(deg_to_rad(70.0), 0.0, _win_pivot.rotation.y))


func _on_fire_out(_f: Dictionary) -> void:
	if _step == S_FIRE:
		say("Löschi", ["Super gelöscht! Merke: immer auf die Glut unten zielen, nicht in die Flammen oben."], _next)


func _input(event: InputEvent) -> void:
	super(event)   # Ziehen mit der Maus (drag) läuft über MissionBase._input
	if event.is_action_pressed("tablet") and _step == S_TABLET and _tablet == null and not hud.is_dialog_open() and player.controls_enabled:
		get_viewport().set_input_as_handled()
		_open_tablet()


func _open_tablet() -> void:
	_tablet = TabletOS.open(self, player, hud)
	_tablet.closed.connect(func() -> void:
		_tablet = null
		if _step == S_TABLET:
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
	# Tipp mit H
	await get_tree().create_timer(0.3).timeout
	show_hint()
	while _step == S_HINT:
		await get_tree().create_timer(0.1).timeout
	print("TUT hint hints_used=%d step=%d" % [hints_used, _step])
	# Genau anschauen
	_dbg_answer = 0
	_look()
	while _step == S_LOOK:
		await get_tree().create_timer(0.1).timeout
	_take(_ext)
	await get_tree().create_timer(0.3).timeout
	drop_held()
	await get_tree().create_timer(0.3).timeout
	_take(_ext)
	await get_tree().create_timer(0.3).timeout
	# Fenster zuschieben
	_close_window()
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
	while _step == S_WINDOW:
		await get_tree().create_timer(0.1).timeout
	print("TUT window closed=%s rot=%.2f" % [_win_closed, _win_pivot.rotation.y])
	await get_tree().create_timer(0.3).timeout
	extinguish(_fire)
	while hud.is_dialog_open() or _step < S_TABLET:
		await get_tree().create_timer(0.1).timeout
	_open_tablet()
	await get_tree().create_timer(1.0).timeout
	print("TUT tablet_open=%s" % (_tablet != null))
	_tablet._os.shutdown()
