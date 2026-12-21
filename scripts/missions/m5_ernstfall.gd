extends MissionBase
## M5 Ernstfall im Logistikzentrum: Großbrand mit Rauch. Alarm, Notruf, Kollegen warnen, Verletzte versorgen, Sammelplatz.

const NOTRUF := [
	{"q": "Notruf 112. WO brennt es?", "a": ["BrandNeu Versand GmbH, Logistikzentrum, Halle 1", "In der Stadt", "Bei der Feuerwehr"], "c": 0, "e": "Der genaue Ort steht an erster Stelle."},
	{"q": "WAS ist passiert?", "a": ["Es riecht komisch", "Großbrand in der Lagerhalle, starke Rauchentwicklung", "Ein Auto steht im Weg"], "c": 1, "e": "Kurz und klar sagen, was brennt."},
	{"q": "WIE VIELE Menschen sind betroffen oder verletzt?", "a": ["Das weiß ich nicht und sage nichts", "Eine verletzte Person, drei Kollegen sind noch in der Halle", "Es sind sehr viele"], "c": 1, "e": "Die Leitstelle schickt passend viele Rettungskräfte."},
	{"q": "Und danach?", "a": ["Sofort auflegen", "Auf Rückfragen warten: Die Leitstelle beendet das Gespräch", "Wieder in die Halle gehen"], "c": 1, "e": "Warten auf Rückfragen."},
]
const ERSTE_HILFE := [
	{"q": "Eine Kollegin hat Rauch eingeatmet. Sie ist ansprechbar und hustet stark. Was tust du?", "a": ["Sie aus dem Rauch bringen, beruhigen und an die frische Luft führen", "Sie liegen lassen und weiter nach Kollegen suchen", "Ihr etwas Milch zu trinken geben"], "c": 0,
		"e": "Ruhig bleiben, raus aus dem Gefahrenbereich, frische Luft."},
	{"q": "Draußen wird sie plötzlich bewusstlos, atmet aber normal. Was ist richtig?", "a": ["Auf den Rücken legen", "In die stabile Seitenlage bringen", "Aufsetzen und anlehnen"], "c": 1,
		"e": "Stabile Seitenlage: Die Atemwege bleiben frei. Danach Notruf und bei ihr bleiben."},
]

var _env: Environment
var _alarm_on: bool = false
var _called: bool = false
var _warned: int = 0
var _aid_done: bool = false
var _red: OmniLight3D
var _alarm_snd: AudioStreamPlayer
var _melder: Interactable
var _phone: Interactable
var _victim: Interactable
var _npcs: Array = []
var _big_fires: Array = []
var _dmg_cd: float = 0.0
var _hint_cd: float = 0.0
var _assembly_hint_t: float = 0.0
var _pane: MeshInstance3D        # Scheibe vor dem Druckknopfmelder
var _pane_x0: float = 0.0
var _fdoor: Interactable         # Brandschutztür zu Halle 2, mit Keil offen gehalten
var _keil: Interactable
var _keil_p0 := Vector3.ZERO
var _fdoor_shut := false
var _vic_lying := Transform3D()
var _vic_stand := Transform3D()
var _help_then: Callable
var _vic_t: float = 0.0
const FDOOR_OPEN := 1.75


func _setup() -> void:
	index = 4
	title = "Ernstfall im Logistikzentrum"
	time_limit = 420.0
	HX = 11.0
	HZ = 7.0
	H = 4.2
	floor_kind = "beton"


func _intro() -> Array:
	return ["Frau Funke", ["%s, das ist jetzt keine Übung!" % Game.player_name,
		"Im Logistikzentrum brennt es, und die Halle füllt sich mit Rauch. Jetzt kommt es auf alles an, was du gelernt hast.",
		"Löse den Alarm aus, ruf die 112, warne deine Kollegen, hilf der verletzten Person und geht zusammen raus zum Sammelplatz.",
		"Löschen ist hier nicht dein Job, dafür ist das Feuer viel zu groß. Halt Abstand!"]]


func _build() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
	_env.background_color = Color("8fc4ea")
	_env.fog_enabled = true
	_env.fog_light_color = Color("66605a")
	_env.fog_density = 0.0
	# --- Hallenausstattung: zwei Regalreihen, Förderband, Stapler
	for i in 3:
		fill_shelf(place("moebel_lagerregal", Vector3(-8.5 + i * 2.1, 0, 1.5), S), 20 + i)
		fill_shelf(place("moebel_lagerregal", Vector3(4.3 + i * 2.1, 0, 1.5), S), 30 + i)
	place("deko_foerderband", Vector3(-6.0, 0, 5.2), E)
	place("deko_gabelstapler", Vector3(7.6, 0, 4.4), W)
	place("deko_hubwagen", Vector3(-1.8, 0, 4.8), N)
	for px in [-9.6, 9.6]:
		var pal := place("moebel_palette", Vector3(px, 0, -1.6), S)
		place("moebel_kartons_stapel", Vector3(px, 0, -1.6), S, "top", "", 1.0, pal)
	place("moebel_rollwagen", Vector3(4.4, 0, 5.6), S)
	place("schild_fluchtweg_pfeil", Vector3(2.2, 2.6, HZ), N, "wall", "", 1.4, null, false)
	sign_plate("LOGISTIKZENTRUM · HALLE 1", Vector3(-HX, 3.3, -1.0), E, 0.3, "header")
	# --- Feuer hinten in der Halle: brennende Paletten mit Ware
	var spots := [Vector3(-3.2, 0, -5.4), Vector3(0.6, 0, -5.6), Vector3(4.2, 0, -5.0), Vector3(-0.8, 0, -3.4)]
	for sp: Vector3 in spots:
		var pal := place("moebel_palette", sp, S)
		var st := place("moebel_kartons_stapel", sp, S, "top", "", 1.0, pal)
		var f := fire_on(st, "A", "Großbrand", 2.4, 0.3)
		_big_fires.append(f)
	for k in 5:
		smoke_cloud(Vector3(-4.0 + k * 2.2, H - 0.9 - (k % 2) * 0.4, -4.6 + (k % 3) * 0.8), 2.4 + k * 0.3)
	_red = omni(Vector3(0, H - 0.6, 0), 0.0, 20.0, Color("ff2020"))
	# --- Ostwand: Druckknopfmelder mit Sirene
	_melder = place("moebel_druckknopfmelder", Vector3(HX, 1.4, 2.4), W, "wall", "Alarm auslösen", 1.3)
	_melder.interacted.connect(func(_p: Node) -> void: _press_melder())
	_build_pane()
	_build_fire_door()
	place("moebel_alarmsirene", Vector3(HX, 3.1, 2.4), W, "wall", "", 1.2, null, false)
	place("schild_brandmelder", Vector3(HX, 2.2, 2.4), W, "wall", "", 1.2, null, false)
	# --- Westwand: Notruftelefon
	_phone = solid_box(Vector3(0.3, 0.4, 0.12), Vector3(-HX + 0.06, 1.35, 3.0), pixel_material("rot"), true) as Interactable
	_phone.remove_meta("solid")
	_phone.rotation.y = yaw_for(E)
	_phone.prompt_text = "Notruf 112 absetzen"
	var hoerer := solid_box(Vector3(0.08, 0.3, 0.06), Vector3(-HX + 0.15, 1.35, 2.92), pixel_material("dunkel"), false)
	hoerer.set_meta("audit_skip", true)
	sign_plate("NOTRUF 112", Vector3(-HX, 1.8, 3.0), E, 0.14, "fire")
	_phone.interacted.connect(func(_p: Node) -> void: _call_112())
	# Kollegen
	var spots2 := [[Vector3(5.5, 0, -1.5), "figur_kollege"], [Vector3(-5.0, 0, -0.2), "figur_kollegin"], [Vector3(9.4, 0, 6.0), "figur_kollege"]]
	for s: Array in spots2:
		var n := place(str(s[1]), s[0] as Vector3, S, "floor", "Kollegen warnen")
		n.interacted.connect(func(_p: Node) -> void: _warn(n))
		_npcs.append(n)
	# Verletzte liegt auf dem Rücken: erst drehen, dann genau auf den Boden setzen
	_victim = place("figur_kollegin", Vector3(-3.0, 0, 3.4), E, "floor", "Verletzte versorgen")
	_vic_stand = _victim.transform
	_victim.rotation.x = PI / 2.0
	var vb := combined_aabb(_victim, self)
	_victim.position.y -= vb.position.y
	_victim.position.z += 3.4 - vb.get_center().z
	_vic_lying = _victim.transform
	_victim.interacted.connect(func(_p: Node) -> void: _first_aid())
	_exit_hook = _open_exit
	exit_leaf.prompt_text = "Halle verlassen"
	# Sammelplatz draußen
	var gm := pixel_material("gras", 2.0)
	solid_box(Vector3(34.0, 0.2, 16.0), Vector3(0, -0.1, HZ + 8.3), gm, true)
	place("prop_sammelplatz_schild", Vector3(0, 0, HZ + 9.0), N)
	place("natur_baum_laub", Vector3(-9.0, 0, HZ + 7.0), S)
	place("natur_baum_laub", Vector3(9.0, 0, HZ + 6.0), S)
	place("natur_hecke", Vector3(-4.0, 0, HZ + 15.0), S)
	place("natur_hecke", Vector3(4.0, 0, HZ + 15.0), S)
	set_tasks(["Alarm auslösen", "Notruf 112 absetzen", "Kollegen warnen: 0 von 3", "Verletzte Person versorgen", "Brandschutztür zu Halle 2 schließen", "Sammelplatz erreichen"])
	set_hints(["Der rote Druckknopfmelder hängt an der rechten Wand. Drück E und drück die Scheibe mit der Maus nach oben ein.",
		"Das rote Notruftelefon hängt vorne an der linken Wand. Drück E und wähl die 112.",
		"Drei Kolleg*innen sind noch in der Halle: einer bei den rechten Regalen, eine bei den linken Regalen und einer vorne rechts beim Stapler. Geh zu allen und drück E.",
		"Die verletzte Kollegin liegt vorne links beim Förderband auf dem Boden. Drück E, beantworte die Fragen und hilf ihr mit der Maus hoch.",
		"Die Brandschutztür zu Halle 2 ist hinten an der linken Wand. Ein Keil hält sie offen. Drück E und zieh sie mit der Maus zu. Halte Abstand zum Feuer!",
		"Der Ausgang ist in der Mitte der vorderen Wand unter dem grünen Schild. Drück E, schieb die Tür auf und geh raus zum Sammelplatz-Schild auf der Wiese."])
	if OS.get_environment("LNA_DEBUG").begins_with("m5:"):
		get_tree().create_timer(0.8).timeout.connect(_debug_view)


## Testansichten: LNA_DEBUG=m5:door (Brandschutztür offen), m5:door_shut, m5:pane (Scheibe halb eingedrückt), m5:up (Verletzte steht halb)
func _debug_view() -> void:
	hud._active = false
	hud._dialog.visible = false
	hud.dialog_finished.emit()
	await get_tree().create_timer(0.3).timeout
	match OS.get_environment("LNA_DEBUG"):
		"m5:door":
			_dbg_cam(Vector3(-7.0, 1.8, -1.5), Vector3(-10.5, 0.8, -4.0))
		"m5:door_shut":
			_shut_step(1.0)
			_dbg_cam(Vector3(-7.0, 1.8, -1.5), Vector3(-10.5, 0.8, -4.0))
		"m5:pane":
			_pane.position.x = _pane_x0 + 0.012
			_dbg_cam(Vector3(10.3, 1.5, 2.1), Vector3(11.0, 1.45, 2.4))
		"m5:up":
			_victim.transform = _vic_lying.interpolate_with(_vic_stand, 0.5)
			_dbg_cam(Vector3(-0.5, 1.6, 1.5), Vector3(-3.0, 0.5, 3.4))


# ---------------------------------------------------------------- Anfassen
func _mesh(size: Vector3, mat: Material, parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_pane() -> void:
	## Glasscheibe vor dem Druckknopfmelder. Zum Auslösen wird sie eingedrückt.
	var a := combined_aabb(_melder, self)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.1
	_pane_x0 = a.position.x - 0.004
	_pane = _mesh(Vector3(0.006, a.size.y * 0.6, a.size.z * 0.6), gm, self, Vector3(_pane_x0, a.get_center().y, a.get_center().z))
	_pane.set_meta("audit_skip", true)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("f2f2f2")
	for dz: float in [-1.0, 1.0]:
		_mesh(Vector3(0.008, a.size.y * 0.66, 0.008), wm, self, Vector3(_pane_x0 - 0.001, a.get_center().y, a.get_center().z + dz * a.size.z * 0.31)).set_meta("audit_skip", true)


func _press_melder() -> void:
	if _alarm_on:
		return
	drag("Scheibe am Melder kräftig eindrücken", Vector2.UP, func(t: float) -> void:
		_pane.position.x = _pane_x0 + t * 0.018
		_pane.scale = Vector3.ONE * (1.0 - t * 0.15), func() -> void:
		_pane.visible = false
		Sfx.play("door_locked", 2.2, -2.0)
		_pull_alarm(), 200.0, (_pane.position.x - _pane_x0) / 0.018)


func _build_fire_door() -> void:
	## Brandschutztür in der Westwand zu Halle 2. Sie steht offen, ein Holzkeil hält sie fest.
	var z := -4.0
	var back := StandardMaterial3D.new()
	back.albedo_color = Color("16161b")
	_mesh(Vector3(0.02, 2.05, 0.96), back, self, Vector3(-HX + 0.012, 1.025, z)).set_meta("audit_skip", true)
	sign_plate("HALLE 2", Vector3(-HX, 2.5, z), E, 0.13, "room")
	_fdoor = make_door("brandschutz", Vector3(-HX + 0.08, 0, z), E, 0.95, "Brandschutztür schließen")
	_fdoor.rotation.y = FDOOR_OPEN
	_fdoor.interacted.connect(func(_p: Node) -> void: _shut_fire_door())
	var edge := _fdoor.global_transform * Vector3(0.78, 0, 0.12)
	_keil = place("tuer_keil", Vector3(edge.x, 0, edge.z), N, "floor", "Brandschutztür schließen", 1.6)
	_keil.set_meta("audit_skip", true)
	_keil.interacted.connect(func(_p: Node) -> void: _shut_fire_door())
	_keil_p0 = _keil.position


func _shut_step(t: float) -> void:
	var k := clampf(t / 0.25, 0.0, 1.0)
	_keil.position = _keil_p0 + Vector3(0.55 * k, 0, 0.35 * k)
	_keil.rotation.y = k * 2.0
	_fdoor.rotation.y = lerpf(FDOOR_OPEN, 0.0, clampf((t - 0.25) / 0.75, 0.0, 1.0))


func _shut_fire_door() -> void:
	if _fdoor_shut:
		return
	var t0 := 0.0
	if _keil.position.distance_to(_keil_p0) > 0.01:
		t0 = 0.25 + 0.75 * (1.0 - _fdoor.rotation.y / FDOOR_OPEN)
	drag("Keil wegschieben und Brandschutztür zuziehen", Vector2.LEFT, _shut_step, func() -> void:
		_fdoor_shut = true
		_fdoor.prompt_text = ""
		_keil.prompt_text = ""
		Sfx.play("door_close")
		task_done(4)
		say("Löschi", ["Zu! Brandschutztüren dürfen nie mit einem Keil offen gehalten werden.",
			"Geschlossen halten sie Feuer und Rauch auf. So bleibt Halle 2 geschützt."]), 300.0, t0)

func _on_fire_interact(_fire: Dictionary) -> void:
	say("Löschi", ["Viel zu groß! Bei so einem Brand versucht niemand zu löschen.",
		"Alarm, Notruf, andere warnen und in Sicherheit bringen."])


func _pull_alarm() -> void:
	if _alarm_on:
		return
	_alarm_on = true
	_melder.prompt_text = ""
	_alarm_snd = Sfx.loop("alarm_loop", -8.0)
	task_done(0)
	toast("Alarm ausgelöst!", 3.0)


func _call_112() -> void:
	if _called:
		return
	say("Löschi", ["Du greifst zum Tablet. Wähl die Nummer!"], func() -> void:
		dial("112", func() -> void:
			run_quiz(NOTRUF, func(right: int, total: int) -> void:
				_called = true
				_phone.prompt_text = ""
				strikes += total - right
				task_done(1)
				say("Löschi", ["Notruf abgesetzt! Richtig beantwortet: %d von %d." % [right, total]]), "tablet", "Notruf 112 · Leitstelle")))


func _warn(n: Interactable) -> void:
	if not n.prompt_text.begins_with("Kollegen"):
		return
	n.prompt_text = ""
	_warned += 1
	rename_task(2, "Kollegen warnen: %d von 3" % _warned)
	if _warned >= 3:
		task_done(2)
	var idx := _npcs.find(n)
	say("Kollegin" if idx == 1 else "Kollege", ["Ein Brand?! Ich bin schon weg. Danke für die Warnung!"], func() -> void:
		_walk_out(n, idx))


func _walk_out(n: Node3D, idx: int) -> void:
	npc_leave(n, float(idx - 1))


func _first_aid() -> void:
	if _aid_done:
		return
	if _help_then.is_valid():
		if _busy == 0:
			_help_up(_help_then)
		return
	_victim.prompt_text = ""
	var step := [Callable()]
	var i := [0]
	var strikes_before := strikes
	step[0] = func() -> void:
		if i[0] >= ERSTE_HILFE.size():
			_aid_done = true
			if strikes == strikes_before:
				earn("ersthelfer")
			task_done(3)
			_victim.transform = _vic_stand
			_walk_out(_victim, 1)
			say("Löschi", ["Sie ist in guten Händen. Ihr bringt sie gemeinsam nach draußen."])
			return
		var q: Dictionary = ERSTE_HILFE[i[0]]
		# Nach der ersten Frage: ihr wirklich aufhelfen, raus aus dem Rauch
		var next := func() -> void:
			if i[0] == 1:
				_help_up(func() -> void: step[0].call())
			else:
				step[0].call()
		choose("Erste Hilfe %d von %d" % [i[0] + 1, ERSTE_HILFE.size()], str(q["q"]), q["a"] as Array, func(a: int) -> void:
			i[0] += 1
			if a == int(q["c"]):
				Sfx.play("success", 1.0, -6.0)
				say("Löschi", ["Richtig! %s" % q["e"]], next)
			else:
				strikes += 1
				time_left = maxf(time_left - 10.0, 1.0)
				Sfx.play("fail")
				say("Löschi", ["Nicht ganz. Richtig wäre: %s" % q["e"], "Zeitstrafe: 10 Sekunden."], next))
	step[0].call()


func _help_up(then: Callable) -> void:
	## Der Kollegin aufhelfen: Maus nach oben ziehen, sie richtet sich langsam auf.
	_help_then = then
	_victim.prompt_text = "Kollegin aufhelfen"   # falls man mit Esc loslässt, geht es hier weiter
	drag("Pack sie unter den Armen und hilf ihr hoch", Vector2.UP, func(t: float) -> void:
		_vic_t = t
		_victim.transform = _vic_lying.interpolate_with(_vic_stand, t), func() -> void:
		_victim.prompt_text = ""
		_help_then = Callable()
		Sfx.play("ui_confirm", 0.9, -6.0)
		say("Kollegin", ["*hust* Danke ... Ich krieg kaum Luft. Bring mich hier raus!"], then), 260.0, _vic_t)


func _open_exit() -> void:
	## Ausgang: kurz mit dem Handrücken fühlen, dann die Tür mit der Maus aufdrücken.
	if exit_leaf.rotation.y >= 1.4 or _busy > 0:
		return
	toast("Du fühlst mit dem Handrücken an der Tür: Sie ist kühl. Dahinter brennt es nicht.", 3.5)
	var open := deg_to_rad(105.0)
	drag("Klinke runter und die Tür aufdrücken", Vector2.UP, func(t: float) -> void:
		exit_leaf.rotation.y = lerpf(0.0, open, t), func() -> void:
		Sfx.play("door_open")
		exit_leaf.prompt_text = ""
		toast("Tür offen. Raus aus der Halle zum Sammelplatz!", 3.5), 220.0, clampf(exit_leaf.rotation.y / open, 0.0, 1.0))


func _tick(delta: float) -> void:
	_dmg_cd = maxf(_dmg_cd - delta, 0.0)
	_hint_cd = maxf(_hint_cd - delta, 0.0)
	if _alarm_on:
		_red.light_energy = 1.0 + sin(_t * 8.0)
	# Rauch nur in der Halle
	var inside := player.global_position.z < HZ - 0.5
	var target := 0.022 if inside else 0.0
	_env.fog_density = lerpf(_env.fog_density, target, minf(delta * 2.0, 1.0))
	# Zu nah am Feuer
	for f: Dictionary in _big_fires:
		if player.global_position.distance_to((f["body"] as Node3D).global_position) < 2.2 and _dmg_cd <= 0.0:
			_dmg_cd = 4.0
			var away := (player.global_position - (f["body"] as Node3D).global_position)
			away.y = 0.0
			player.global_position += away.normalized() * 1.5
			penalty(10, "Zu nah am Feuer! Hitze und Rauch sind lebensgefährlich. Halte Abstand und bring dich in Sicherheit.")
			break
	# Sammelplatz
	if player.global_position.z > HZ + 4.0:
		if _tasks[0]["d"] and _tasks[1]["d"] and _tasks[2]["d"] and _tasks[3]["d"] and _tasks[4]["d"]:
			task_done(5)
			finish(true, "Mission 5 bestanden", ["Alarm, Notruf, Kollegen gewarnt, Verletzte versorgt, Brandschutztür zu und alle am Sammelplatz: Das war ein vorbildlicher Ernstfall.",
				"Am Sammelplatz meldest du der Einsatzleitung, ob alle da sind. Niemand geht zurück in die Halle.",
				"Merke: Brand melden, in Sicherheit bringen, Löschversuch nur wenn es gefahrlos geht."])
		elif _hint_cd <= 0.0:
			_hint_cd = 8.0
			var missing := []
			for k in 5:
				if not _tasks[k]["d"]:
					missing.append(str(_tasks[k]["t"]))
			toast("Du bist in Sicherheit, aber es fehlt noch: " + ", ".join(missing), 5.0)


func _dbg_wait() -> void:
	await get_tree().create_timer(0.2).timeout
	while _busy > 0 or hud.is_dialog_open() or _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout


func _debug_auto() -> void:
	_press_melder()
	await _dbg_wait()
	_shut_fire_door()
	await _dbg_wait()
	print("M5 alarm=%s firedoor=%s door_rot=%.2f" % [_alarm_on, _fdoor_shut, _fdoor.rotation.y])
	for n: Interactable in _npcs:
		_warn(n)
		while hud.is_dialog_open():
			await get_tree().create_timer(0.1).timeout
	_call_112()
	await get_tree().create_timer(4.0).timeout
	while hud.is_dialog_open() or _busy > 0:
		await get_tree().create_timer(0.1).timeout
	_first_aid()
	await get_tree().create_timer(4.0).timeout
	while hud.is_dialog_open() or _busy > 0 or not _aid_done:
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(3.0).timeout
	_open_exit()
	await _dbg_wait()
	print("M5 aid=%s exit_rot=%.2f tasks=%s" % [_aid_done, exit_leaf.rotation.y, str(_tasks.map(func(x: Dictionary) -> bool: return x["d"]))])
	player.global_position = Vector3(0, 0.05, HZ + 5.0)
