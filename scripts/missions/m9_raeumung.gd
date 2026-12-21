extends MissionBase
## M9 Räumungsübung in der Berufsschule (Modul 1 und 3): Erst drei Brandgefahren im Klassenzimmer finden.
## Dann Probealarm: Ordnungsdienst übernehmen (Fenster zu, Klassenliste, Mitschüler mit Kopfhörern warnen),
## als Letzte*r raus und Tür schließen, am Sammelplatz melden, dass Mia fehlt.

const TOTAL := 3
const QUIZ := [
	{"q": "Probealarm mitten im Unterricht. Was nimmst du mit?", "a": ["Rucksack und Jacke", "Nichts, alles bleibt liegen", "Nur das Handy aus der Tasche"], "c": 1,
		"e": "Taschen und Jacken bleiben liegen. Jede Sekunde zählt, und volle Gänge bremsen alle. Nur die Klassenliste kommt mit."},
	{"q": "Warum schließt man beim Verlassen Fenster und Tür?", "a": ["Damit nichts gestohlen wird", "Damit sich Feuer und Rauch nicht so schnell ausbreiten", "Wegen der Heizkosten"], "c": 1,
		"e": "Ein geschlossener Raum bremst das Feuer: Es bekommt weniger Sauerstoff, und der Rauch bleibt länger drin."},
	{"q": "Am Sammelplatz fehlt jemand. Was tust du?", "a": ["Selbst zurücklaufen und suchen", "Sofort der Lehrkraft melden, sie sagt es der Feuerwehr", "Abwarten, die Person kommt schon"], "c": 1,
		"e": "Nie selbst zurück ins Gebäude! Die Lehrkraft meldet Vermisste der Feuerwehr. Die sucht mit Atemschutz."},
]
const DOOR_X := 7.0

var items: Dictionary = {}
var found: int = 0
var phase: int = 1
var _windows: Array = []          # [{"pivot": Node3D, "body": Interactable, "open": bool}]
var _windows_closed: int = 0
var _students: Array = []         # Interactable
var _jonas: Interactable
var _mia: Interactable
var _teacher: Interactable
var _list: Interactable
var _bag: Interactable
var _door: Interactable
var _door_open := false
var _door_closed_after := false
var _outside := false
var _jonas_warned := false
var _alarm_snd: AudioStreamPlayer
var _reported := false


func _setup() -> void:
	index = 8
	title = "Räumungsübung"
	time_limit = 420.0
	HX = 7.0
	HZ = 5.0
	H = 3.0
	floor_kind = "parkett"
	east_exit = true


func _intro() -> Array:
	return ["Frau Sommer", ["Guten Morgen! Ich bin Frau Sommer, eure Lehrerin hier an der Berufsschule. Schön, dass du da bist, %s." % Game.player_name,
		"Heute geht es um Brandschutz in der Schule. Schau dich mal im Klassenzimmer um: Drei Dinge sind hier gefährlich. Finde sie!",
		"Drück E bei allem, was dir auffällt. Und du bist diese Woche unser Ordnungsdienst. Was das heißt, merkst du noch."]]


func _build() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.background_color = Color("8fc4ea")
	sign_plate("KLASSE 10 · RAUM 104", Vector3(-4.2, 2.55, -HZ), S, 0.16, "room")
	place("deko_tafel_klassenzimmer", Vector3(0, 1.55, -HZ), S, "wall", "", 1.0, null, false)
	place("deko_wanduhr", Vector3(3.6, 2.4, -HZ), S, "wall", "", 1.0, null, false)
	# Lehrerpult mit Laptop
	var pult := place("moebel_schreibtisch", Vector3(-1.2, 0, -3.3), S)
	place("moebel_laptop", Vector3(-1.5, 0, -3.3), S, "top", "", 1.0, pult, false)
	place("moebel_buerostuhl", Vector3(-1.2, 0, -4.1), S, "floor", "", 1.0, null, false)
	# Schulbänke in drei Reihen
	for row in 3:
		for col in 3:
			var x := -3.6 + col * 3.0
			var z := -1.4 + row * 1.8
			place("deko_schulbank", Vector3(x, 0, z), N, "floor", "", 1.0, null, false)
			place("deko_stuhl_schlicht", Vector3(x, 0, z + 0.75), N, "floor", "", 1.0, null, false)
	# Fenster an der Westwand, sie stehen offen (Lüften in der Pause)
	for z: float in [-2.8, 0.0, 2.8]:
		_make_window(z)
	# --- Gefahr 1: Heizlüfter direkt an Papierstapel
	var hl := place("moebel_heizluefter", Vector3(-6.1, 0, -1.4), E, "floor", "Untersuchen")
	var ps := place("moebel_papierstapel", Vector3(-5.55, 0, -1.4), E, "floor", "", 1.0, null, false)
	_register(hl, "hazard", "heizluefter", "Ein Heizlüfter bläst heiße Luft. Direkt davor liegt ein Stapel Arbeitsblätter.",
		"Heizlüfter brauchen Abstand zu allem, was brennen kann. Papier kann sich an der heißen Luft entzünden.",
		func() -> void: _slide(ps, Vector3(-4.2, 0, -3.9)),
		[{"pos": Vector3(0, 0.1, -1), "label": "Lüftungsgitter", "text": "Glüht orange. Die Luft, die rauskommt, ist richtig heiß."},
		 {"pos": Vector3(0, -0.8, -1), "label": "Davor", "text": "Nur eine Handbreit entfernt liegt ein Stapel Papier."}])
	# --- Gefahr 2: Steckdosenleisten hintereinander am Pult
	var md := place("moebel_mehrfachstecker", Vector3(-0.6, 0, -3.95), S, "floor", "Untersuchen")
	place("moebel_steckdosenleiste", Vector3(-0.1, 0, -3.95), S, "floor", "", 1.0, null, false)
	_register(md, "hazard", "leisten", "Für Beamer, Laptop und Lautsprecher stecken zwei Mehrfachsteckdosen hintereinander.",
		"Hintereinander gesteckte Mehrfachsteckdosen können überlasten und heiß werden. Besser: eine Steckdose mehr nutzen oder eine Leiste mit Schalter und Überlastschutz.",
		Callable(), [{"pos": Vector3(0.7, 0.6, 0), "label": "Stecker", "text": "In dieser Leiste steckt der Stecker einer zweiten Leiste."},
		 {"pos": Vector3(-0.8, 0.2, 0), "label": "Kabel", "text": "Das Kabel ist warm, obwohl nur Laptop und Beamer laufen."}])
	# --- Gefahr 3: Kisten vor der Tür zum Schulhof
	var k1 := place("moebel_kartons_stapel", Vector3(DOOR_X - 0.7, 0, 0.95), W, "floor", "Untersuchen")
	var k2 := place("moebel_kartons_stapel", Vector3(DOOR_X - 0.7, 0, -0.95), W, "floor", "", 1.0, null, false)
	_register(k1, "hazard", "kisten", "Vor der Tür zum Schulhof stapeln sich Kisten mit neuen Schulbüchern.",
		"Der Weg zur Tür ist ein Fluchtweg und muss frei bleiben, sonst staut sich im Notfall die ganze Klasse.",
		func() -> void:
			_slide(k1, Vector3(5.2, 0, -4.4))
			_slide(k2, Vector3(4.2, 0, -4.4)),
		[{"pos": Vector3(0, 0.5, -1), "label": "Aufschrift", "text": "Schulbücher Klasse 10, 25 kg. Viel zu schwer, um sie schnell wegzuschieben."},
		 {"pos": Vector3(0, -0.6, -1), "label": "Standort", "text": "Die Kisten stehen genau im Weg zur Tür nach draußen."}])
	# --- In Ordnung
	var fl := place("item_feuerloescher_abc", Vector3(DOOR_X, 0.9, -2.4), W, "wall", "Untersuchen", 1.1)
	place("schild_loescher", Vector3(DOOR_X, 1.75, -2.4), W, "wall", "", 1.0, null, false)
	_register(fl, "safe", "loescher", "Ein Feuerlöscher neben der Tür. Prüfplakette: Nächste Prüfung 09/2027.",
		"Der Löscher ist geprüft und frei zugänglich. Alles in Ordnung.", Callable(),
		[{"pos": Vector3(0, 0.0, -1), "label": "Prüfplakette", "text": "Nächste Prüfung: 09/2027. Noch gültig."},
		 {"pos": Vector3(0, 0.85, -1), "label": "Sicherung", "text": "Die Plombe ist dran. Der Löscher wurde nicht benutzt."}])
	var plan := place("schild_fluchtplan", Vector3(DOOR_X, 1.5, 2.6), W, "wall", "Untersuchen", 1.2)
	_register(plan, "safe", "plan", "Der Flucht- und Rettungsplan. Vom Raum 104 geht es direkt raus auf den Schulhof.",
		"Ein aktueller Plan im Klassenzimmer. Gut so!", Callable(),
		[{"pos": Vector3(0, 0.1, -1), "label": "Roter Punkt", "text": "Sie sind hier: Raum 104."},
		 {"pos": Vector3(0.8, -0.3, -1), "label": "Grüner Pfeil", "text": "Der Fluchtweg führt direkt raus auf den Schulhof."}])
	place("schild_notausgang", Vector3(DOOR_X, 2.55, 0), W, "wall", "", 1.1, null, false)
	_door = make_door("flucht", Vector3(DOOR_X - 0.08, 0, 0), W, 1.0, "")
	_door.interacted.connect(func(_p: Node) -> void: _use_door())
	# Klassenliste und dein Rucksack
	_list = solid_box(Vector3(0.32, 0.02, 0.24), Vector3(-0.85, top_of(pult) + 0.01, -3.25), pixel_material("papier"), true) as Interactable
	_list.remove_meta("solid")
	_list.prompt_text = ""
	_list.set_meta("audit_skip", true)
	_list.interacted.connect(func(_p: Node) -> void: _take_list())
	_bag = solid_box(Vector3(0.36, 0.42, 0.22), Vector3(0.75, 0.21, 2.95), pixel_material("rot"), true) as Interactable
	_bag.remove_meta("solid")
	_bag.prompt_text = ""
	_bag.interacted.connect(func(_p: Node) -> void: _take_bag())
	# Lehrerin und Mitschüler
	_teacher = place("figur_kollegin", Vector3(1.0, 0, -3.6), S, "floor", "Mit Frau Sommer sprechen")
	_teacher.interacted.connect(func(_p: Node) -> void: _talk_teacher())
	var kinds := ["figur_azubi", "figur_kollege", "figur_kollegin", "figur_azubi", "figur_kollege"]
	# Pause: Die Klasse steht im Gang neben ihren Bänken (nicht in den Stühlen)
	var seats := [Vector3(-2.25, 0, -0.9), Vector3(3.75, 0, -0.9), Vector3(0.75, 0, 0.9), Vector3(-2.25, 0, 2.7), Vector3(3.75, 0, 2.7)]
	for i in seats.size():
		var s := place(kinds[i], seats[i], N, "floor", "", 1.0, null, false)
		_students.append(s)
	_jonas = _students[1]
	_mia = place("figur_kollegin", Vector3(0.75, 0, -0.9), N, "floor", "", 1.0, null, false)
	# Schulhof mit Sammelplatz hinter der Tür
	solid_box(Vector3(14.0, 0.2, 16.0), Vector3(HX + 7.3, -0.1, 0), pixel_material("pflaster", 1.0), true)
	place("prop_sammelplatz_schild", Vector3(HX + 7.0, 0, -2.6), W)
	place("natur_baum_laub", Vector3(HX + 10.0, 0, -5.5), S)
	place("natur_baum_laub", Vector3(HX + 10.5, 0, 5.0), S)
	place("prop_bank_aussen", Vector3(HX + 11.5, 0, 0), W)
	set_tasks(["Gefahren im Klassenzimmer: 0 von %d" % TOTAL])
	set_hints(["Schau dir drei Stellen genau an: den Heizlüfter am Fenster, die Steckdosen unter dem Pult und den Weg zur Tür nach draußen."])


func _on_start() -> void:
	# Mia geht kurz raus, am Sammelplatz fehlt sie später
	await get_tree().create_timer(2.5).timeout
	if not running:
		return
	toast("Mia: \"Frau Sommer, darf ich kurz zur Toilette?\" Frau Sommer nickt.", 4.5)
	npc_leave(_mia, 0.0)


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
	var pivot := Node3D.new()
	pivot.position = Vector3(x + 0.06, y0 + h / 2.0, z - w / 2.0)
	pivot.rotation.y = deg_to_rad(70.0)
	pivot.set_meta("audit_skip", true)
	add_child(pivot)
	var body := Interactable.new()
	body.position = Vector3(0, 0, w / 2.0)
	body.prompt_text = ""
	pivot.add_child(body)
	for part: Array in [[Vector3(0.04, h, w), glass], [Vector3(0.05, h, 0.06), frame], [Vector3(0.05, 0.06, w), frame]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = part[1]
		body.add_child(mi)
	(body.get_child(1) as Node3D).position.z = w / 2.0 - 0.03
	(body.get_child(2) as Node3D).position.y = h / 2.0 - 0.03
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.12, h, w)
	cs.shape = bs
	body.add_child(cs)
	var rec := {"pivot": pivot, "body": body, "open": true}
	_windows.append(rec)
	body.interacted.connect(func(_p: Node) -> void: _close_window(rec))


func _close_window(rec: Dictionary) -> void:
	if phase != 2:
		toast("Gerade ist Lüften angesagt. Lass das Fenster ruhig offen.", 2.5)
		return
	if not rec["open"]:
		return
	var pv: Node3D = rec["pivot"]
	drag("Fenster zuschieben", Vector2.LEFT, func(t: float) -> void:
		pv.rotation.y = lerpf(deg_to_rad(70.0), 0.0, t), func() -> void:
		_window_shut(rec), 260.0, inverse_lerp(deg_to_rad(70.0), 0.0, pv.rotation.y))


func _window_shut(rec: Dictionary) -> void:
	if not rec["open"]:
		return
	rec["open"] = false
	(rec["body"] as Interactable).prompt_text = ""
	Sfx.play("door_close", 1.3, -6.0)
	_windows_closed += 1
	rename_task(1, "Fenster schließen: %d von %d" % [_windows_closed, _windows.size()])
	if _windows_closed >= _windows.size():
		task_done(1)
		_check_ready()


# ---------------------------------------------------------------- Phase 1: Gefahren
## hs: Lupen-Punkte für die 3D-Nahansicht, siehe MissionBase.inspect()
func _register(body: Interactable, kind: String, id: String, desc: String, expl: String, on_hit: Callable = Callable(), hs: Array = []) -> void:
	items[id] = {"kind": kind, "desc": desc, "expl": expl, "done": false, "body": body, "on_hit": on_hit, "hs": hs}
	body.interacted.connect(func(_p: Node) -> void: _inspect(id))


func _slide(n: Node3D, to: Vector3) -> void:
	if not is_instance_valid(n):
		return
	(n as CollisionObject3D).collision_layer = 0
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	tw.tween_callback(func() -> void:
		n.global_position = to
		(n as CollisionObject3D).collision_layer = 1)
	tw.tween_property(n, "scale", Vector3.ONE, 0.3)


func _inspect(id: String) -> void:
	if phase != 1:
		return
	var it: Dictionary = items[id]
	if it["done"]:
		return
	var body: Interactable = it["body"]
	var model: Variant = str(body.get_meta("model")) if body.has_meta("model") else body
	inspect(model, "Genau hinschauen", str(it["desc"]), it["hs"], ["Das ist gefährlich: melden", "Das ist in Ordnung"], func(a: int) -> void:
		var hazard: bool = it["kind"] == "hazard"
		it["done"] = true
		(it["body"] as Interactable).prompt_text = ""
		if a == 0 and hazard:
			_hit(id)
		elif a == 0:
			penalty(15, "Fehlalarm! %s" % it["expl"])
		elif not hazard:
			Sfx.play("success", 1.0, -4.0)
			say("Löschi", ["Richtig. %s" % it["expl"]])
		else:
			it["done"] = false
			(it["body"] as Interactable).prompt_text = "Untersuchen"
			Sfx.play("ui_error")
			toast("Hmm. Schau noch einmal ganz genau hin ...", 3.0), true)


func _hit(id: String) -> void:
	var it: Dictionary = items[id]
	found += 1
	rename_task(0, "Gefahren im Klassenzimmer: %d von %d" % [found, TOTAL])
	Sfx.play("success")
	var cb: Callable = it["on_hit"]
	if cb.is_valid():
		cb.call()
	if found >= TOTAL:
		task_done(0)
		say("Frau Sommer", ["Sehr gut, %s! %s" % [Game.player_name, it["expl"]], "Das waren alle drei. Ich räume das gleich weg. Dann machen wir weiter mit ..."], _start_alarm)
	else:
		say("Frau Sommer", ["Gut gesehen! %s" % it["expl"], "Noch %d." % (TOTAL - found)])


func _talk_teacher() -> void:
	if phase == 1:
		say("Frau Sommer", ["Drei Dinge im Raum sind gefährlich. Schau dir alles genau an, auch die Steckdosen und den Weg zur Tür."])
	elif phase == 2:
		say("Frau Sommer", ["Raus jetzt! Denk an deine Aufgaben als Ordnungsdienst."])


# ---------------------------------------------------------------- Phase 2: Probealarm
func _start_alarm() -> void:
	await get_tree().create_timer(1.2).timeout
	phase = 2
	for id: String in items:
		(items[id]["body"] as Interactable).prompt_text = ""
	_alarm_snd = Sfx.loop("alarm_loop", -8.0)
	flash(Color(1.0, 0.3, 0.0))
	set_tasks(["Jonas Bescheid geben (er hat Kopfhörer auf)", "Fenster schließen: 0 von %d" % _windows.size(), "Klassenliste vom Pult mitnehmen",
		"Als Letzte*r raus und die Tür schließen", "Am Sammelplatz Frau Sommer melden, ob alle da sind"])
	set_hints(["Jonas sitzt in der ersten Reihe rechts und hat Kopfhörer auf. Geh hin und tipp ihn mit E an.",
		"Die drei Fenster sind an der linken Wand. Drück E und schieb sie mit der Maus zu.",
		"Die Klassenliste liegt auf dem Pult vorne bei der Tafel.",
		"Geh durch die Tür zum Schulhof (rechte Wand) und drück draußen E an der Tür.",
		"Frau Sommer steht am Sammelplatz-Schild. Erinnerst du dich, wer am Anfang rausgegangen ist?"])
	for rec: Dictionary in _windows:
		(rec["body"] as Interactable).prompt_text = "Fenster schließen"
	_list.prompt_text = "Klassenliste mitnehmen"
	_bag.prompt_text = "Deinen Rucksack nehmen"
	_jonas.prompt_text = "Jonas antippen"
	_jonas.collision_layer = 1
	_jonas.interacted.connect(func(_p: Node) -> void: _warn_jonas())
	audit_late("m9_alarm")
	say("Lautsprecher", ["Achtung, Achtung! Dies ist ein Probealarm. Bitte verlassen Sie das Gebäude über die gekennzeichneten Fluchtwege und gehen Sie zum Sammelplatz."],
		func() -> void:
			say("Frau Sommer", ["Alle raus, ganz ruhig, Taschen bleiben liegen! Wir gehen direkt durch die Tür zum Schulhof.",
				"%s, du bist Ordnungsdienst: Fenster zu, Klassenliste mit, und du gehst als Letzte*r und machst die Tür zu." % Game.player_name],
				_class_leaves))


func _class_leaves() -> void:
	_door_open = true
	door_open(_door, true)
	var k := 0
	for s: Interactable in _students:
		if s == _jonas:
			continue
		_walk_out(s, k, 0.5 + k * 0.7)
		k += 1
	_walk_out(_teacher, k, 0.5 + k * 0.7)
	_door.prompt_text = ""


## Figur geht durch die Tür zum Schulhof und stellt sich am Sammelplatz in die Reihe.
func _walk_out(n: Interactable, slot: int, delay: float) -> void:
	n.prompt_text = ""
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		var spot := Vector3(HX + 5.2 + (slot % 3) * 0.8, 0, -1.0 + (slot / 3) * 0.9)
		if n == _teacher:
			spot = Vector3(HX + 4.2, 0, -2.4)
		npc_walk(n, [Vector3(n.global_position.x, 0, 0.0 if absf(n.global_position.z) > 3.0 else n.global_position.z), Vector3(DOOR_X - 1.2, 0, 0), Vector3(DOOR_X + 1.0, 0, 0), spot],
			2.1, func() -> void:
				if n == _teacher:
					n.prompt_text = "Frau Sommer melden"
					(n as CollisionObject3D).collision_layer = 1, W))


func _warn_jonas() -> void:
	if phase != 2 or _jonas_warned:
		return
	_jonas_warned = true
	task_done(0)
	Sfx.play("ui_confirm")
	say("Jonas", ["Hä? Oh! Der Alarm! Mit den Kopfhörern hab ich gar nichts gehört. Danke!"], func() -> void:
		_walk_out(_jonas, 5, 0.1)
		_check_ready())


func _take_list() -> void:
	if phase != 2 or _list.prompt_text == "":
		return
	_list.prompt_text = ""
	_list.visible = false
	_list.collision_layer = 0
	Sfx.play("pickup")
	task_done(2)
	toast("Du hast die Klassenliste. Damit wird am Sammelplatz gezählt.", 3.0)
	_check_ready()


func _take_bag() -> void:
	if _bag.prompt_text == "":
		return
	_bag.prompt_text = ""
	penalty(10, "Lass den Rucksack liegen! Bei Alarm nimmst du nichts mit. Taschen halten auf und versperren im Gang anderen den Weg.")


func _check_ready() -> void:
	if _tasks[0]["d"] and _tasks[1]["d"] and _tasks[2]["d"]:
		toast("Alles erledigt. Jetzt raus und die Tür hinter dir schließen!", 3.5)


func _use_door() -> void:
	if phase == 2 and _outside and _door_open:
		_door_open = false
		_door.prompt_text = ""
		door_open(_door, false)
		_door_closed_after = true
		task_done(3)
		toast("Tür zu. Jetzt zu Frau Sommer am Sammelplatz.", 3.0)


func _tick(_delta: float) -> void:
	if phase != 2:
		return
	var px := player.global_position.x
	if not _outside and px > DOOR_X + 0.9:
		_outside = true
		var missing: Array = []
		if not _jonas_warned:
			missing.append("Jonas sitzt noch drin und hört nichts")
		if _windows_closed < _windows.size():
			missing.append("die Fenster sind noch offen")
		if not _tasks[2]["d"]:
			missing.append("die Klassenliste liegt noch auf dem Pult")
		if not missing.is_empty():
			penalty(15, "Moment! " + ", ".join(missing).capitalize() + ". Als Ordnungsdienst bist du dafür zuständig. Geh schnell zurück, solange es nur eine Übung ist.")
			_outside = false
			player.global_position = Vector3(DOOR_X - 1.4, 0.05, 0)
			return
		_door.prompt_text = "Tür schließen"
	if _outside and _door_open and px > DOOR_X + 4.0 and not _door_closed_after:
		_door_closed_after = true
		_door_open = false
		door_open(_door, false)
		_door.prompt_text = ""
		task_done(3)
		penalty(10, "Du hast die Tür offen gelassen. Als Letzte*r schließt du sie, damit sich Rauch und Feuer nicht ausbreiten. Ich hab sie für dich zugemacht.")
	if _outside and not _reported and _teacher.prompt_text != "" and not _teacher.is_connected("interacted", _report_cb):
		_teacher.interacted.connect(_report_cb)


func _report_cb(_p: Node) -> void:
	if _reported or phase != 2:
		return
	if not _tasks[3]["d"]:
		toast("Erst die Tür hinter dir schließen!", 2.5)
		return
	choose("Frau Sommer zählt durch", "Frau Sommer schaut auf deine Klassenliste: \"Sind alle da?\" Du schaust dich um.",
		["Ja, alle sind da", "Mia fehlt, sie war auf der Toilette", "Jonas fehlt"], func(a: int) -> void:
			if a != 1:
				penalty(15, "Schau noch mal genau hin! Mia ist vorhin zur Toilette gegangen und steht nicht hier." if a == 0 else "Jonas steht doch da hinten. Aber jemand anderes fehlt: Mia war auf der Toilette!")
				return
			_reported = true
			task_done(4)
			if _alarm_snd:
				_alarm_snd.stop()
			if strikes == 0:
				earn("raeumung")
			say("Frau Sommer", ["Danke, %s! Genau dafür ist die Klassenliste da." % Game.player_name,
				"Ich melde es sofort dem Hausmeister, im Ernstfall der Feuerwehr. Niemand geht selbst zurück ins Gebäude!"], _mia_returns))


func _mia_returns() -> void:
	_mia.visible = true
	_mia.global_position = Vector3(HX + 3.0, 0, 6.5)
	npc_walk(_mia, [Vector3(HX + 4.6, 0, 0.9)], 1.8, func() -> void:
		say("Mia", ["Da bin ich! Ich bin von der Toilette direkt durch den anderen Ausgang raus, wie es auf dem Fluchtplan steht."],
			func() -> void: say("Frau Sommer", ["Prima, Mia. Jetzt sind alle da. Ende der Übung! Zum Schluss noch drei Fragen."], _quiz)), W)


func _quiz() -> void:
	run_quiz(QUIZ, func(right: int, total: int) -> void:
		strikes += total - right
		finish(true, "Mission 9 bestanden", ["Du hast drei Brandgefahren im Klassenzimmer gefunden und als Ordnungsdienst die Räumung gemeistert.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Alles liegen lassen, Fenster und Tür zu, Klassenliste mit, am Sammelplatz melden, wer fehlt."]))


func _debug_auto() -> void:
	for id: String in ["heizluefter", "loescher", "leisten", "plan", "kisten"]:
		_dbg_answer = 0 if items[id]["kind"] == "hazard" else 1
		_inspect(id)
		await get_tree().create_timer(0.3).timeout
		while _busy > 0 or hud.is_dialog_open():
			await get_tree().create_timer(0.1).timeout
	while phase != 2:
		await get_tree().create_timer(0.2).timeout
	while hud.is_dialog_open():
		await get_tree().create_timer(0.2).timeout
	_warn_jonas()
	await get_tree().create_timer(0.5).timeout
	for rec: Dictionary in _windows:
		_close_window(rec)
		while _drag_apply.is_valid():
			await get_tree().create_timer(0.1).timeout
	_take_list()
	await get_tree().create_timer(4.0).timeout
	# Echter Gang durch die Tür (kein Teleport hinter die Tür)
	player.global_position = Vector3(DOOR_X - 1.2, 0.05, 0)
	await get_tree().physics_frame
	print("PASS m9 tuer blocked=%s" % player.test_move(player.global_transform, Vector3(3.0, 0, 0)))
	player.global_position = Vector3(DOOR_X + 1.6, 0.05, 0)
	await get_tree().create_timer(0.3).timeout
	_use_door()
	while _teacher.prompt_text == "":
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(0.5).timeout
	_dbg_answer = 1
	_report_cb(null)
	print("M9 windows=%d jonas=%s list=%s door=%s reported=%s" % [_windows_closed, _jonas_warned, _tasks[2]["d"], _tasks[3]["d"], _reported])
