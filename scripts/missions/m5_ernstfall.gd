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


func _setup() -> void:
	index = 4
	title = "Ernstfall im Logistikzentrum"
	time_limit = 420.0
	HX = 11.0
	HZ = 7.0
	H = 4.2
	floor_kind = "beton"


func _intro() -> Array:
	return ["Frau Funke", ["%s, das ist kein Test!" % Game.player_name,
		"Im Logistikzentrum brennt es und die Halle füllt sich mit Rauch. Jetzt zählt, was du gelernt hast.",
		"Löse den Alarm aus, setze den Notruf ab, warne deine Kollegen, hilf der verletzten Person und geh mit allen zum Sammelplatz vor der Halle.",
		"Löschen ist hier nicht deine Aufgabe, dafür ist der Brand zu groß. Halte Abstand zum Feuer!"]]


func _build() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
	_env.background_color = Color("8fc4ea")
	_env.fog_enabled = true
	_env.fog_light_color = Color("66605a")
	_env.fog_density = 0.0
	# Hallenausstattung
	for i in 3:
		prop("moebel_lagerregal", Vector3(-8.5 + i * 3.0, 0, 1.5), S, true)
		prop("moebel_lagerregal", Vector3(2.5 + i * 3.0, 0, 1.5), S, true)
	prop("deko_foerderband", Vector3(-6.0, 0, 5.0), E, true)
	prop("deko_gabelstapler", Vector3(7.5, 0, 4.0), W, true)
	prop("deko_hubwagen", Vector3(-1.5, 0, 4.5), N, true)
	prop("moebel_palette", Vector3(-9.5, 0, -2.0), S, true)
	prop("moebel_kartons_stapel", Vector3(-9.5, 0.15, -2.0), S, true)
	prop("moebel_palette", Vector3(9.5, 0, -1.0), S, true)
	prop("moebel_kartons_stapel", Vector3(9.5, 0.15, -1.0), S, true)
	prop("moebel_rollwagen", Vector3(5.0, 0, 5.5), S, true)
	prop("schild_fluchtweg_pfeil", Vector3(0, 2.8, HZ - 0.12), N, false)
	prop("schild_notausgang", Vector3(0, 2.8, HZ - 0.05), N, false)
	prop("schild_brandmelder", Vector3(HX - 0.05, 1.9, 4.0), W, false)
	label3d("LOGISTIKZENTRUM · HALLE 1", Vector3(0, 3.5, -HZ + 0.1), S, 0.018, 56, UiTheme.C_YELLOW)
	# Feuer hinten in der Halle
	var spots := [Vector3(-3.0, 0.15, -5.0), Vector3(0.5, 0.15, -5.4), Vector3(4.0, 0.15, -4.6), Vector3(-0.5, 0.15, -3.6)]
	prop("moebel_palette", Vector3(-3.0, 0, -5.0), S, true)
	prop("moebel_palette", Vector3(0.5, 0, -5.4), S, true)
	prop("moebel_kartons_stapel", Vector3(4.0, 0, -4.6), S, true)
	for sp: Vector3 in spots:
		var f := spawn_fire(sp + Vector3(0, 0.3, 0), "A", "Großbrand", 2.4)
		_big_fires.append(f)
	for k in 5:
		var cloud := load_model("bau_rauch_wolke")
		cloud.position = Vector3(-4.0 + k * 2.2, H - 1.0 - (k % 2) * 0.6, -4.0 + (k % 3) * 1.0)
		cloud.scale = Vector3.ONE * (3.0 + k * 0.4)
		add_child(cloud)
	_red = omni(Vector3(0, H - 0.6, 0), 0.0, 20.0, Color("ff2020"))
	# Alarm, Notruftelefon
	_melder = prop("moebel_druckknopfmelder", Vector3(HX - 0.06, 1.3, 2.0), W, true, "Alarm auslösen")
	prop("moebel_alarmsirene", Vector3(HX - 0.1, 3.0, 2.0), W, false)
	_melder.interacted.connect(func(_p: Node) -> void: _pull_alarm())
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("d62828")
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_phone = solid_box(Vector3(0.3, 0.4, 0.12), Vector3(-HX + 0.2, 1.3, 3.0), pm, true) as Interactable
	_phone.prompt_text = "Notruf 112 absetzen"
	_phone.rotation.y = yaw_for(E)
	label3d("112", Vector3(-HX + 0.27, 1.3, 3.0), E, 0.012, 56, UiTheme.C_YELLOW)
	_phone.interacted.connect(func(_p: Node) -> void: _call_112())
	# Kollegen
	var spots2 := [[Vector3(5.5, 0, -1.5), "figur_kollege"], [Vector3(-5.0, 0, -0.2), "figur_kollegin"], [Vector3(8.0, 0, 6.0 - 1.4), "figur_kollege"]]
	for s: Array in spots2:
		var n := prop(str(s[1]), s[0] as Vector3, S, true, "Kollegen warnen")
		n.interacted.connect(func(_p: Node) -> void: _warn(n))
		_npcs.append(n)
	_victim = prop("figur_kollegin", Vector3(-3.0, 0.3, 3.2), N, true, "Verletzte versorgen")
	_victim.rotation.x = -PI / 2.0
	_victim.interacted.connect(func(_p: Node) -> void: _first_aid())
	_exit_hook = _open_exit
	exit_leaf.prompt_text = "Halle verlassen"
	# Sammelplatz draußen
	var gm := pixel_material("gras", 2.0)
	solid_box(Vector3(34.0, 0.2, 16.0), Vector3(0, -0.1, HZ + 8.3), gm, true)
	prop("prop_sammelplatz_schild", Vector3(0, 0, HZ + 9.0), N, true)
	prop("natur_baum_laub", Vector3(-9.0, 0, HZ + 7.0), S, true)
	prop("natur_baum_laub", Vector3(9.0, 0, HZ + 6.0), S, true)
	prop("natur_hecke", Vector3(-4.0, 0, HZ + 15.0), S, true)
	prop("natur_hecke", Vector3(4.0, 0, HZ + 15.0), S, true)
	set_tasks(["Alarm auslösen", "Notruf 112 absetzen", "Kollegen warnen: 0 von 3", "Verletzte Person versorgen", "Sammelplatz erreichen"])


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
	say("Löschi", ["Du greifst zum Notruftelefon: 112."], func() -> void:
		run_quiz(NOTRUF, func(right: int, total: int) -> void:
			_called = true
			_phone.prompt_text = ""
			strikes += total - right
			task_done(1)
			say("Löschi", ["Notruf abgesetzt! Richtig beantwortet: %d von %d." % [right, total]])))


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
	n.collision_layer = 0
	var tw := create_tween()
	var door := Vector3(0, 0, HZ - 1.0)
	tw.tween_property(n, "global_position", Vector3(door.x, 0, door.z), maxf(n.global_position.distance_to(door) / 2.8, 0.3))
	tw.tween_property(n, "global_position", Vector3(0, 0, HZ + 2.0), 0.8)
	tw.tween_property(n, "global_position", Vector3(-3.0 + idx * 3.0, 0, HZ + 6.0), 1.6)


func _first_aid() -> void:
	if _aid_done:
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
			_victim.rotation.x = 0.0
			_victim.position.y = 0.0
			_walk_out(_victim, 1)
			say("Löschi", ["Sie ist in guten Händen. Ihr bringt sie gemeinsam nach draußen."])
			return
		var q: Dictionary = ERSTE_HILFE[i[0]]
		choose("Erste Hilfe %d von %d" % [i[0] + 1, ERSTE_HILFE.size()], str(q["q"]), q["a"] as Array, func(a: int) -> void:
			i[0] += 1
			if a == int(q["c"]):
				Sfx.play("success", 1.0, -6.0)
				say("Löschi", ["Richtig! %s" % q["e"]], func() -> void: step[0].call())
			else:
				strikes += 1
				time_left = maxf(time_left - 10.0, 1.0)
				Sfx.play("fail")
				say("Löschi", ["Nicht ganz. Richtig wäre: %s" % q["e"], "Zeitstrafe: 10 Sekunden."], func() -> void: step[0].call()))
	step[0].call()


func _open_exit() -> void:
	if exit_leaf.rotation.y < 0.5:
		door_open(exit_leaf, true)
		exit_leaf.prompt_text = ""
		toast("Tür offen. Raus aus der Halle zum Sammelplatz!", 3.5)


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
		if _tasks[0]["d"] and _tasks[1]["d"] and _tasks[2]["d"] and _tasks[3]["d"]:
			task_done(4)
			finish(true, "Mission 5 bestanden", ["Alarm, Notruf, Kollegen gewarnt, Verletzte versorgt und alle am Sammelplatz: Das war ein vorbildlicher Ernstfall.",
				"Am Sammelplatz meldest du der Einsatzleitung, ob alle da sind. Niemand geht zurück in die Halle.",
				"Merke: Brand melden, in Sicherheit bringen, Löschversuch nur wenn es gefahrlos geht."])
		elif _hint_cd <= 0.0:
			_hint_cd = 8.0
			var missing := []
			for k in 4:
				if not _tasks[k]["d"]:
					missing.append(str(_tasks[k]["t"]))
			toast("Du bist in Sicherheit, aber es fehlt noch: " + ", ".join(missing), 5.0)


func _debug_auto() -> void:
	_pull_alarm()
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
	while hud.is_dialog_open() or _busy > 0:
		await get_tree().create_timer(0.1).timeout
	player.global_position = Vector3(0, 0.05, HZ + 5.0)
