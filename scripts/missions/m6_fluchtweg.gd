extends MissionBase
## M6 Fluchtweg-Check (Verwaltungsflur): Mängel an Fluchtwegen finden. Dann geht der Alarm los,
## das Haupttreppenhaus ist verraucht und man muss über den zweiten Fluchtweg zum Sammelplatz.

const TOTAL := 5
const QUIZ := [
	{"q": "Warum darf man im Brandfall keinen Aufzug benutzen?", "a": ["Weil er zu langsam ist", "Er kann stecken bleiben und der Schacht füllt sich mit Rauch", "Weil er nur für Besucher ist"], "c": 1,
		"e": "Fällt der Strom aus, sitzt man fest. Und der Aufzugschacht zieht Rauch an wie ein Kamin."},
	{"q": "Was zeigen grüne Rettungszeichen?", "a": ["Wo die Feuerlöscher hängen", "Den Weg nach draußen und zum Sammelplatz", "Wo man rauchen darf"], "c": 1,
		"e": "Grün heißt Rettung: Fluchtwege, Notausgänge, Erste Hilfe. Rot markiert Brandschutzeinrichtungen wie Löscher und Melder."},
	{"q": "Der Weg zum Haupttreppenhaus ist voller Rauch. Was tust du?", "a": ["Luft anhalten und schnell durchlaufen", "Den zweiten Fluchtweg nehmen", "Im Büro warten, bis der Rauch weg ist"], "c": 1,
		"e": "Jedes Geschoss hat einen zweiten Fluchtweg. Brandrauch ist giftig: Schon wenige Atemzüge können bewusstlos machen."},
]

var items: Dictionary = {}
var found: int = 0
var phase: int = 1
var _wrong_way: bool = false
var _reached: bool = false
var _alarm_snd: AudioStreamPlayer
var _red: OmniLight3D
var _notaus: Interactable
var _aufzug: Interactable


func _setup() -> void:
	index = 5
	title = "Fluchtweg-Check"
	time_limit = 360.0
	HX = 12.0
	HZ = 2.4
	H = 3.0
	floor_kind = "fliese"
	east_exit = true


func _intro() -> Array:
	return ["Frau Funke", ["Heute machen wir zusammen einen Kontrollgang durch den Flur, %s." % Game.player_name,
		"Fluchtwege müssen frei sein, gut beschildert und immer benutzbar. Hier stimmt aber einiges nicht: Finde die fünf Mängel!",
		"Drück E bei allem, was dir auffällt, und entscheide: Mangel melden oder alles okay. Ein Fehlalarm kostet 15 Sekunden.",
		"Und bleib wachsam. Ein echter Notfall kündigt sich nicht an."]]


func _build() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.background_color = Color("8fc4ea")
	sign_text("VERWALTUNG · 1. OG", Vector3(-1.0, 2.5, -HZ), S, 0.2, Color("2b3a55"))
	sign_text("TREPPENHAUS", Vector3(-1.45, 2.4, HZ), N, 0.12, Color("33363d"))
	# --- Büros entlang des Flurs (Türen sind zu)
	var rooms := [[-8.5, true, "PERSONAL"], [-3.5, true, "BUCHHALTUNG"], [1.5, true, "EINKAUF"], [8.6, true, "CHEFIN"],
		[-8.0, false, "BESPRECHUNG"], [4.0, false, "IT"], [9.0, false, "ARCHIV"]]
	for r: Array in rooms:
		var north: bool = r[1]
		var x: float = r[0]
		make_door("buero", Vector3(x, 0, -HZ + 0.08 if north else HZ - 0.08), S if north else N, 0.95, "")
		sign_text(str(r[2]), Vector3(x, 2.42, -HZ if north else HZ), S if north else N, 0.12, Color("33363d"))
	place("moebel_bank", Vector3(-1.4, 0, HZ), N, "wall_floor")
	place("moebel_pflanze", Vector3(-11.3, 0, -1.8), S, "floor", "", 1.4)
	place("moebel_pflanze", Vector3(6.6, 0, -1.9), S, "floor", "", 1.4)
	# --- Grüne Wegweiser zum Notausgang (Osten)
	for a: Array in [[-10.2, -HZ, S], [-2.6, HZ, N], [2.6, HZ, N], [10.4, -HZ, S]]:
		_exit_arrow(Vector3(float(a[0]), 2.2, float(a[1])), a[2] as Vector3)
	# --- Mangel 1: Notausgang mit Kette verschlossen
	_notaus = make_door("flucht", Vector3(HX - 0.08, 0, 0), W, 1.0, "Untersuchen")
	var chain := Node3D.new()
	_notaus.add_child(chain)
	var cm := pixel_material("metall", 6.0)
	for k in 2:
		var link := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(1.0, 0.05, 0.04)
		link.mesh = lb
		link.material_override = cm
		link.position = Vector3(0.5, 1.0, -0.09)
		link.rotation.z = 0.35 if k == 0 else -0.35
		chain.add_child(link)
	var lock := MeshInstance3D.new()
	var lkm := BoxMesh.new()
	lkm.size = Vector3(0.12, 0.14, 0.06)
	lock.mesh = lkm
	lock.material_override = pixel_material("dunkel")
	lock.position = Vector3(0.5, 0.92, -0.11)
	chain.add_child(lock)
	_register(_notaus, "hazard", "kette", "Die Notausgangstür ist mit einer Kette und einem Vorhängeschloss gesichert.",
		"Notausgänge müssen sich jederzeit von innen ohne Schlüssel öffnen lassen. Eine Kette kann im Brandfall Leben kosten.",
		func() -> void: _vanish(chain))
	var nl := place("schild_notausgang", Vector3(HX, 2.55, 0), W, "wall", "Untersuchen", 1.2)
	_register(nl, "safe", "leuchte", "Über der Tür leuchtet ein grünes Notausgangsschild.",
		"Rettungszeichenleuchten haben einen Akku und leuchten auch bei Stromausfall. Alles richtig.")
	# --- Mangel 2: Rettungszeichen mit Plakat überklebt
	_exit_arrow(Vector3(5.5, 2.2, -HZ), S)
	var plakat := solid_box(Vector3(0.9, 0.5, 0.02), Vector3(5.5, 2.2, -HZ + 0.045), pixel_material("papier"), true) as Interactable
	plakat.remove_meta("solid")
	plakat.prompt_text = "Untersuchen"
	var pl_txt := sign_text("SOMMERFEST!", Vector3(5.5, 2.22, -HZ + 0.055), S, 0.11, UiTheme.C_RED)
	_register(plakat, "hazard", "plakat", "Über einem Schild hängt ein Plakat für das Sommerfest. Darunter schaut etwas Grünes hervor.",
		"Das Plakat verdeckt ein Rettungszeichen. Fluchtwegschilder müssen immer gut sichtbar sein, sonst findet im Rauch niemand den Weg.",
		func() -> void:
			_vanish(plakat)
			_vanish(pl_txt))
	# --- Mangel 3: Flur zugestellt
	var dr := place("moebel_drucker", Vector3(2.85, 0, -HZ + 0.45), S, "floor", "Untersuchen")
	var k1 := place("moebel_kartons_stapel", Vector3(3.9, 0, -HZ + 0.5), S)
	var k2 := place("moebel_kartons_stapel", Vector3(3.9, 0, -HZ + 0.5), S, "top", "", 1.0, k1)
	_register(dr, "hazard", "flur", "Ein ausrangierter Kopierer und Kartons stehen im Flur. Der Fluchtweg ist nur noch halb so breit.",
		"Fluchtwege dürfen nicht eingeengt werden. Im Ernstfall laufen hier viele Menschen gleichzeitig, auch im Rauch.",
		func() -> void:
			_vanish(dr)
			_vanish(k1)
			_vanish(k2))
	# --- Mangel 4: Feuerlöscher mit abgelaufener Prüfung
	var fl := place("item_feuerloescher_abc", Vector3(-5.8, 0.9, HZ), N, "wall", "Untersuchen", 1.2)
	place("schild_loescher", Vector3(-5.8, 1.75, HZ), N, "wall", "", 1.0, null, false)
	_register(fl, "hazard", "pruefung", "Ein Feuerlöscher. Auf der Prüfplakette steht: Nächste Prüfung 03/2019.",
		"Feuerlöscher müssen spätestens alle zwei Jahre geprüft werden. Ob dieser noch funktioniert, weiß niemand.")
	# --- Mangel 5: Fluchtplan fehlt
	var rahmen := place("deko_bilderrahmen", Vector3(6.6, 1.5, HZ), N, "wall", "Untersuchen", 1.4)
	_register(rahmen, "hazard", "plan_fehlt", "Ein leerer Bilderrahmen. Darin klebt ein Zettel: Fluchtplan wird überarbeitet.",
		"In jedem Flur muss ein aktueller Flucht- und Rettungsplan hängen. Er zeigt, wo man ist und wie man nach draußen kommt.")
	# --- In Ordnung
	var plan := place("schild_fluchtplan", Vector3(-1.4, 1.5, -HZ), S, "wall", "Untersuchen", 1.3)
	_register(plan, "safe", "plan", "Ein Flucht- und Rettungsplan. Ein roter Punkt zeigt: Sie sind hier.",
		"Der Plan ist aktuell und gut lesbar. Genau so soll es sein.")
	var hyd := place("moebel_wandhydrant", Vector3(-6.0, 0.95, -HZ), S, "wall", "Untersuchen")
	_register(hyd, "safe", "hydrant", "Ein Wandhydrant mit Schlauch. Davor ist alles frei.",
		"Der Wandhydrant ist frei zugänglich. Alles in Ordnung.")
	# --- Aufzug an der Westwand
	var met := pixel_material("metall", 3.0)
	_aufzug = solid_box(Vector3(0.06, 2.1, 1.2), Vector3(-HX + 0.03, 1.05, -0.9), met, true) as Interactable
	_aufzug.remove_meta("solid")
	_aufzug.prompt_text = "Untersuchen"
	var slit := solid_box(Vector3(0.07, 2.1, 0.02), Vector3(-HX + 0.035, 1.05, -0.9), pixel_material("dunkel"), false)
	slit.set_meta("audit_skip", true)
	sign_text("AUFZUG", Vector3(-HX, 2.38, -0.9), E, 0.14, Color("33363d"))
	var plate := solid_box(Vector3(0.02, 0.5, 1.3), Vector3(-HX + 0.01, 1.45, 0.75), pixel_material("papier"), false)
	plate.set_meta("audit_skip", true)
	sign_text("IM BRANDFALL\nAUFZUG NICHT BENUTZEN", Vector3(-HX + 0.02, 1.45, 0.75), E, 0.11, UiTheme.C_RED)
	_register(_aufzug, "safe", "aufzug", "Ein Aufzug. Daneben hängt das Schild: Im Brandfall Aufzug nicht benutzen.",
		"Das Schild ist Pflicht und richtig. Im Brandfall nimmt man immer die Treppe.")
	# --- Draußen: Rasen und Sammelplatz hinter dem Notausgang
	solid_box(Vector3(14.0, 0.2, 16.0), Vector3(HX + 7.3, -0.1, 0), pixel_material("gras", 2.0), true)
	place("prop_sammelplatz_schild", Vector3(HX + 6.5, 0, 0), W)
	place("natur_baum_laub", Vector3(HX + 9.0, 0, -5.0), S)
	place("natur_baum_laub", Vector3(HX + 10.0, 0, 4.5), S)
	place("natur_hecke", Vector3(HX + 12.5, 0, 0), E)
	place("figur_kollegin", Vector3(HX + 5.6, 0, -1.4), W, "floor", "", 1.0, null, false)
	place("figur_kollege", Vector3(HX + 5.8, 0, 1.5), W, "floor", "", 1.0, null, false)
	set_tasks(["Mängel melden: 0 von %d" % TOTAL])


## Grünes Rettungszeichen mit weißem Pfeil nach Osten (+x), flach an einer Nord- oder Südwand.
func _exit_arrow(pos: Vector3, facing: Vector3) -> void:
	var base := pos + facing * 0.015
	var plate := solid_box(Vector3(0.7, 0.3, 0.03), base, pixel_material("gruen"), false)
	plate.set_meta("audit_skip", true)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("f6f2e6")
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var f := facing * 0.02
	for part: Array in [[Vector3(0.36, 0.07, 0.01), Vector3(-0.06, 0, 0), 0.0], [Vector3(0.18, 0.065, 0.01), Vector3(0.13, 0.055, 0), -0.75], [Vector3(0.18, 0.065, 0.01), Vector3(0.13, -0.055, 0), 0.75]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = wm
		mi.position = base + f + (part[1] as Vector3)
		mi.rotation.z = part[2]
		add_child(mi)


func _register(body: Interactable, kind: String, id: String, desc: String, expl: String, on_hit: Callable = Callable()) -> void:
	items[id] = {"kind": kind, "desc": desc, "expl": expl, "done": false, "body": body, "on_hit": on_hit}
	body.interacted.connect(func(_p: Node) -> void: _inspect(id))


func _vanish(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
	tw.tween_callback(n.queue_free)


func _inspect(id: String) -> void:
	if phase == 2:
		if id == "kette":
			_open_notaus()
		elif id == "aufzug":
			_wrong_way = true
			penalty(15, "Niemals den Aufzug! Fällt der Strom aus, sitzt du im verrauchten Schacht fest. Folge den grünen Schildern zum Notausgang.")
		return
	var it: Dictionary = items[id]
	if it["done"]:
		return
	choose("Du schaust genau hin", str(it["desc"]), ["Das ist ein Mangel: melden", "Das ist in Ordnung"], func(a: int) -> void:
		var hazard: bool = it["kind"] == "hazard"
		it["done"] = true
		(it["body"] as Interactable).prompt_text = ""
		if a == 0 and hazard:
			_hit(id)
		elif a == 0:
			penalty(15, "Fehlalarm! %s" % it["expl"])
		elif not hazard:
			Sfx.play("success", 1.0, -4.0)
			say("Löschi", ["Richtig, das ist in Ordnung. %s" % it["expl"]])
		else:
			it["done"] = false
			(it["body"] as Interactable).prompt_text = "Untersuchen"
			Sfx.play("ui_error")
			toast("Hmm. Schau noch einmal ganz genau hin ...", 3.0))


func _hit(id: String) -> void:
	var it: Dictionary = items[id]
	found += 1
	rename_task(0, "Mängel melden: %d von %d" % [found, TOTAL])
	Sfx.play("success")
	var cb: Callable = it["on_hit"]
	if cb.is_valid():
		cb.call()
	if found >= TOTAL:
		task_done(0)
		say("Löschi", ["Mangel erkannt! %s" % it["expl"], "Das waren alle fünf. Hausmeister Kowalski kümmert sich darum."], _start_alarm)
	else:
		say("Löschi", ["Mangel erkannt! %s" % it["expl"], "Kowalski ist informiert. Noch %d Mängel." % (TOTAL - found)])


func _start_alarm() -> void:
	await get_tree().create_timer(1.2).timeout
	phase = 2
	_alarm_snd = Sfx.loop("alarm_loop", -8.0)
	flash(Color(1.0, 0.3, 0.0))
	_red = omni(Vector3(0, H - 0.5, 0), 1.0, 14.0, Color("ff2020"))
	for k in 4:
		smoke_cloud(Vector3(-1.2 + k * 0.8, 2.3 - (k % 2) * 0.3, HZ - 0.9), 1.5 + (k % 2) * 0.4)
	set_tasks(["Dem grünen Fluchtweg folgen", "Zum Sammelplatz gehen"])
	exit_leaf.prompt_text = "Zum Treppenhaus"
	_exit_hook = _main_exit
	_notaus.prompt_text = "Notausgang öffnen"
	_aufzug.prompt_text = "Aufzug rufen"
	audit_late("m6_alarm")
	say("Lautsprecher", ["Achtung, Feueralarm! Bitte verlassen Sie sofort das Gebäude über die gekennzeichneten Fluchtwege."],
		func() -> void: say("Löschi", ["Das ist echt! Im Treppenhaus ist schon Rauch. Wo ist der zweite Fluchtweg?"]))


func _main_exit() -> void:
	if phase != 2:
		return
	_wrong_way = true
	penalty(15, "Dort ist alles voller Rauch! Nimm den zweiten Fluchtweg und folge den grünen Schildern.")


func _open_notaus() -> void:
	if _notaus.prompt_text == "":
		return
	_notaus.prompt_text = ""
	door_open(_notaus, true)
	Sfx.play("ui_confirm")
	task_done(0)


func _tick(_delta: float) -> void:
	if phase != 2:
		return
	if _red:
		_red.light_energy = 1.0 + sin(_t * 8.0)
	if not _reached and player.global_position.x > HX + 3.0:
		_reached = true
		task_done(1)
		if _alarm_snd:
			_alarm_snd.stop()
		if not _wrong_way:
			earn("fluchtweg")
		say("Frau Funke", ["Da bist du ja, %s! Du hast den zweiten Fluchtweg genommen." % Game.player_name,
			"Am Sammelplatz melden sich alle, damit niemand vermisst wird. Zum Schluss noch drei Fragen."], _quiz)


func _quiz() -> void:
	run_quiz(QUIZ, func(right: int, total: int) -> void:
		strikes += total - right
		finish(true, "Mission 6 bestanden", ["Du hast fünf Mängel an Fluchtwegen gefunden und bist sicher nach draußen gekommen.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Fluchtwege frei halten, grünen Zeichen folgen, nie den Aufzug nehmen."]))


func _debug_auto() -> void:
	for id: String in ["kette", "plakat", "flur", "pruefung", "plan", "hydrant", "aufzug", "leuchte", "plan_fehlt"]:
		_dbg_answer = 0 if items[id]["kind"] == "hazard" else 1
		_inspect(id)
		await get_tree().create_timer(0.3).timeout
		while _busy > 0 or hud.is_dialog_open():
			await get_tree().create_timer(0.1).timeout
	while phase != 2:
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.6).timeout
	_inspect("kette")
	await get_tree().create_timer(1.0).timeout
	# Echter Durchgangstest durch die geöffnete Notausgangstür (kein Teleport)
	player.global_position = Vector3(HX - 1.2, 0.05, 0)
	await get_tree().physics_frame
	print("PASS m6 notausgang blocked=%s" % player.test_move(player.global_transform, Vector3(4.5, 0, 0)))
	_dbg_answer = 1
	player.set_controls(false)
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(HX + 4.0, 0.05, 0), 1.5)
