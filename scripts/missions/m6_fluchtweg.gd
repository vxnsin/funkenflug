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
var _chain: Node3D
var _notaus_t := 0.0
var _lock: Node3D
## Tipps für die noch nicht gemeldeten Mängel (Taste H zeigt den nächsten)
const HINTS := {
	"kette": "Geh im Flur ganz nach hinten zur grünen Notausgangstür am Ende. Drück dort E und schau dir die Tür genau an.",
	"plakat": "Schau oben an der Wand mit den Türen EINKAUF und CHEFIN. Hängt da überall ein grüner Pfeil? Drück E bei dem, was komisch aussieht.",
	"flur": "Neben der Tür EINKAUF steht etwas im Flur, das da nicht hingehört. Drück E am Kopierer.",
	"pruefung": "Neben der Tür BESPRECHUNG hängt ein Feuerlöscher. Nimm ihn mit E in die Hand und lies die Prüfplakette.",
	"plan_fehlt": "Zwischen den Türen IT und ARCHIV hängt ein Bilderrahmen. Drück E und schau, was drin ist.",
}
const ASK := ["Das ist ein Mangel: melden", "Das ist in Ordnung"]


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
	sign_plate("VERWALTUNG · 1. OG", Vector3(-1.0, 2.5, -HZ), S, 0.2, "room")
	sign_plate("TREPPENHAUS", Vector3(-1.45, 2.4, HZ), N, 0.12, "rescue")
	# --- Büros entlang des Flurs (Türen sind zu)
	var rooms := [[-8.5, true, "PERSONAL"], [-3.5, true, "BUCHHALTUNG"], [1.5, true, "EINKAUF"], [8.6, true, "CHEFIN"],
		[-8.0, false, "BESPRECHUNG"], [4.0, false, "IT"], [9.0, false, "ARCHIV"]]
	for r: Array in rooms:
		var north: bool = r[1]
		var x: float = r[0]
		make_door("buero", Vector3(x, 0, -HZ + 0.08 if north else HZ - 0.08), S if north else N, 0.95, "")
		sign_plate(str(r[2]), Vector3(x, 2.42, -HZ if north else HZ), S if north else N, 0.12, "room")
	place("moebel_bank", Vector3(-1.4, 0, HZ), N, "wall_floor")
	place("moebel_pflanze", Vector3(-11.3, 0, -1.8), S, "floor", "", 1.4)
	place("moebel_pflanze", Vector3(6.6, 0, -1.9), S, "floor", "", 1.4)
	# --- Grüne Wegweiser zum Notausgang (Osten)
	for a: Array in [[-10.2, -HZ, S], [-2.6, HZ, N], [2.6, HZ, N], [10.4, -HZ, S]]:
		_exit_arrow(Vector3(float(a[0]), 2.2, float(a[1])), a[2] as Vector3)
	# --- Mangel 1: Notausgang mit Kette verschlossen
	_notaus = make_door("flucht", Vector3(HX - 0.08, 0, 0), W, 1.0, "Untersuchen")
	_chain = Node3D.new()
	_notaus.add_child(_chain)
	_lock = _build_chain(_chain)
	_register(_notaus, "hazard", "kette", "Die Notausgangstür ist mit einer Kette und einem Vorhängeschloss gesichert.",
		"Notausgänge müssen sich jederzeit von innen ohne Schlüssel öffnen lassen. Eine Kette kann im Brandfall Leben kosten.",
		func(next: Callable) -> void:
			_vanish(_lock)
			toast("Kowalski knipst das Schloss auf. Die lose Kette hängt noch am Bügel, er holt gleich Werkzeug.", 4.5)
			next.call(),
		[{"pos": Vector3(-0.6, 0.1, -1), "label": "Kette", "text": "Eine dicke Kette quer über die Tür. So geht sie nicht auf."},
		 {"pos": Vector3(0.0, -0.1, -1), "label": "Schloss", "text": "Ein Vorhängeschloss. Wer hat den Schlüssel? Im Notfall niemand."}],
		_kette_node)
	var nl := place("schild_notausgang", Vector3(HX, 2.55, 0), W, "wall", "Untersuchen", 1.2)
	_register(nl, "safe", "leuchte", "Über der Tür leuchtet ein grünes Notausgangsschild.",
		"Rettungszeichenleuchten haben einen Akku und leuchten auch bei Stromausfall. Alles richtig.", Callable(),
		[{"pos": Vector3(0, 0.2, -1), "label": "Leuchte", "text": "Hell und grün. Das Akku-Lämpchen daneben ist an."},
		 {"pos": Vector3(0, -0.8, -1), "label": "Zeichen", "text": "Laufende Person zur Tür. Hier geht es raus."}])
	# --- Mangel 2: Rettungszeichen mit Plakat überklebt
	_exit_arrow(Vector3(5.5, 2.2, -HZ), S)
	var plakat := solid_box(Vector3(0.9, 0.5, 0.02), Vector3(5.5, 2.2, -HZ + 0.045), pixel_material("papier"), true) as Interactable
	plakat.remove_meta("solid")
	plakat.prompt_text = "Untersuchen"
	var pl_txt := sign_text("SOMMERFEST!", Vector3(5.5, 2.22, -HZ + 0.055), S, 0.11, UiTheme.C_RED)
	_register(plakat, "hazard", "plakat", "Über einem Schild hängt ein Plakat für das Sommerfest. Darunter schaut etwas Grünes hervor.",
		"Das Plakat verdeckt ein Rettungszeichen. Fluchtwegschilder müssen immer gut sichtbar sein, sonst findet im Rauch niemand den Weg.",
		func(next: Callable) -> void:
			var it: Dictionary = items["plakat"]
			it["next"] = next
			if not it.has("base"):
				it["base"] = [plakat.position.y, pl_txt.position.y]
			var y0: float = it["base"][0]
			var ty0: float = it["base"][1]
			_fix_drag("plakat", "Plakat vom Rettungszeichen abreißen", Vector2.DOWN, func(t: float) -> void:
				plakat.position.y = y0 - t * 0.45
				plakat.rotation.z = t * 0.5
				pl_txt.position.y = ty0 - t * 0.45
				pl_txt.rotation.z = t * 0.5, func() -> void:
				Sfx.play("pickup")
				_vanish(plakat)
				_vanish(pl_txt)
				toast("Ratsch! Jetzt sieht man den grünen Pfeil wieder.", 3.0)
				next.call(), 260.0),
		[{"pos": Vector3(0.2, 0.35, -1), "label": "Plakat", "text": "Werbung für das Sommerfest, einfach mit Klebeband an die Wand geklebt."},
		 {"pos": Vector3(0.0, -0.55, -1), "label": "Unterkante", "text": "Darunter schaut ein grünes Schild hervor: ein Rettungszeichen!"}],
		_plakat_node)
	# --- Mangel 3: Flur zugestellt
	var dr := place("moebel_drucker", Vector3(2.85, 0, -HZ + 0.45), S, "floor", "Untersuchen")
	var k1 := place("moebel_kartons_stapel", Vector3(3.9, 0, -HZ + 0.5), S)
	var k2 := place("moebel_kartons_stapel", Vector3(3.9, 0, -HZ + 0.5), S, "top", "", 1.0, k1)
	_register(dr, "hazard", "flur", "Ein ausrangierter Kopierer und Kartons stehen im Flur. Der Fluchtweg ist nur noch halb so breit.",
		"Fluchtwege dürfen nicht eingeengt werden. Im Ernstfall laufen hier viele Menschen gleichzeitig, auch im Rauch.",
		func(next: Callable) -> void:
			toast("Kowalski holt Kopierer und Kartons mit dem Rollwagen ab.", 3.5)
			_vanish(dr)
			_vanish(k1)
			_vanish(k2)
			next.call(),
		[{"pos": Vector3(0, 1, 0), "label": "Zettel", "text": "Auf dem Deckel klebt ein Zettel: Defekt, bitte abholen."},
		 {"pos": Vector3(1, -0.3, 0), "label": "Breite", "text": "Kopierer und Kartons nehmen den halben Flur ein."}])
	# --- Mangel 4: Feuerlöscher mit abgelaufener Prüfung
	var fl := place("item_feuerloescher_abc", Vector3(-5.8, 0.9, HZ), N, "wall", "Untersuchen", 1.2)
	place("schild_loescher", Vector3(-5.8, 1.75, HZ), N, "wall", "", 1.0, null, false)
	_register(fl, "hazard", "pruefung", "Ein Feuerlöscher. Auf der Prüfplakette steht: Nächste Prüfung 03/2019.",
		"Feuerlöscher müssen spätestens alle zwei Jahre geprüft werden. Ob dieser noch funktioniert, weiß niemand.",
		func(next: Callable) -> void:
			var it: Dictionary = items["pruefung"]
			it["next"] = next
			if not it.has("base"):
				it["base"] = fl.position.y
			var y0: float = it["base"]
			_fix_drag("pruefung", "Alten Löscher vom Haken heben", Vector2.UP, func(t: float) -> void:
				fl.position.y = y0 + t * 0.14, func() -> void:
				Sfx.play("pickup")
				_vanish(fl)
				toast("Den alten Löscher nimmt Kowalski mit. Er hängt gleich einen geprüften auf.", 3.5)
				get_tree().create_timer(2.5).timeout.connect(func() -> void:
					place("item_feuerloescher_abc", Vector3(-5.8, 0.9, HZ), N, "wall", "", 1.2, null, false))
				next.call(), 220.0),
		[{"pos": Vector3(0, 0.0, -1), "label": "Prüfplakette", "text": "Nächste Prüfung: 03/2019. Das ist seit Jahren abgelaufen!"},
		 {"pos": Vector3(0, 0.85, -1), "label": "Sicherung", "text": "Die Plombe ist dran. Aber ob er noch Druck hat, weiß niemand."}])
	# --- Mangel 5: Fluchtplan fehlt
	var rahmen := place("deko_bilderrahmen", Vector3(6.6, 1.5, HZ), N, "wall", "Untersuchen", 1.4)
	_register(rahmen, "hazard", "plan_fehlt", "Ein leerer Bilderrahmen. Darin klebt ein Zettel: Fluchtplan wird überarbeitet.",
		"In jedem Flur muss ein aktueller Flucht- und Rettungsplan hängen. Er zeigt, wo man ist und wie man nach draußen kommt.", Callable(),
		[{"pos": Vector3(0, 0.1, -1), "label": "Zettel", "text": "Fluchtplan wird überarbeitet. Der Rahmen ist leer."},
		 {"pos": Vector3(0.6, -0.6, -1), "label": "Ecke", "text": "Der Zettel ist schon ganz vergilbt. Das hängt hier seit Monaten."}])
	# --- In Ordnung
	var plan := place("schild_fluchtplan", Vector3(-1.4, 1.5, -HZ), S, "wall", "Untersuchen", 1.3)
	_register(plan, "safe", "plan", "Ein Flucht- und Rettungsplan. Ein roter Punkt zeigt: Sie sind hier.",
		"Der Plan ist aktuell und gut lesbar. Genau so soll es sein.", Callable(),
		[{"pos": Vector3(0, 0.1, -1), "label": "Roter Punkt", "text": "Sie sind hier: Verwaltung, 1. OG."},
		 {"pos": Vector3(0.8, -0.3, -1), "label": "Grüne Pfeile", "text": "Zwei Wege nach draußen: Treppenhaus und Notausgang am Flurende."}])
	var hyd := place("moebel_wandhydrant", Vector3(-6.0, 0.95, -HZ), S, "wall", "Untersuchen")
	_register(hyd, "safe", "hydrant", "Ein Wandhydrant mit Schlauch. Davor ist alles frei.",
		"Der Wandhydrant ist frei zugänglich. Alles in Ordnung.", Callable(),
		[{"pos": Vector3(0, 0.2, -1), "label": "Schlauch", "text": "Ordentlich aufgerollt und griffbereit."},
		 {"pos": Vector3(0, -0.9, -1), "label": "Davor", "text": "Nichts steht im Weg. Die Klappe geht sofort auf."}])
	# --- Aufzug an der Westwand
	var met := pixel_material("metall", 3.0)
	_aufzug = solid_box(Vector3(0.06, 2.1, 1.2), Vector3(-HX + 0.03, 1.05, -0.9), met, true) as Interactable
	_aufzug.remove_meta("solid")
	_aufzug.prompt_text = "Untersuchen"
	var slit := solid_box(Vector3(0.07, 2.1, 0.02), Vector3(-HX + 0.035, 1.05, -0.9), pixel_material("dunkel"), false)
	slit.set_meta("audit_skip", true)
	sign_plate("AUFZUG", Vector3(-HX, 2.38, -0.9), E, 0.14, "room")
	var plate := solid_box(Vector3(0.02, 0.5, 1.3), Vector3(-HX + 0.01, 1.45, 0.75), pixel_material("papier"), false)
	plate.set_meta("audit_skip", true)
	sign_plate("IM BRANDFALL\nAUFZUG NICHT BENUTZEN", Vector3(-HX, 1.45, 0.75), E, 0.11, "fire")
	_register(_aufzug, "safe", "aufzug", "Ein Aufzug. Daneben hängt das Schild: Im Brandfall Aufzug nicht benutzen.",
		"Das Schild ist Pflicht und richtig. Im Brandfall nimmt man immer die Treppe.", Callable(),
		[{"pos": Vector3(0.6, 0.38, -1), "label": "Schild", "text": "Im Brandfall Aufzug nicht benutzen. Gut sichtbar neben der Tür."},
		 {"pos": Vector3(-0.4, 0.0, -1), "label": "Tür", "text": "Ein ganz normaler Aufzug. Die Tür ist zu."}],
		_aufzug_node)
	# --- Draußen: Rasen und Sammelplatz hinter dem Notausgang
	solid_box(Vector3(14.0, 0.2, 16.0), Vector3(HX + 7.3, -0.1, 0), pixel_material("gras", 2.0), true)
	place("prop_sammelplatz_schild", Vector3(HX + 6.5, 0, 0), W)
	place("natur_baum_laub", Vector3(HX + 9.0, 0, -5.0), S)
	place("natur_baum_laub", Vector3(HX + 10.0, 0, 4.5), S)
	place("natur_hecke", Vector3(HX + 12.5, 0, 0), E)
	place("figur_kollegin", Vector3(HX + 5.6, 0, -1.4), W, "floor", "", 1.0, null, false)
	place("figur_kollege", Vector3(HX + 5.8, 0, 1.5), W, "floor", "", 1.0, null, false)
	set_tasks(["Mängel melden: 0 von %d" % TOTAL])
	_update_hints()
	if OS.get_environment("LNA_DEBUG").begins_with("m6:inspect"):
		_debug_inspect()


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


## on_hit: Callable(next) zum Beheben nach dem Melden, ruft am Ende next auf. hs: Lupen-Punkte.
## model: null (Modell des Körpers) oder Callable, das ein Node3D für die Nahansicht baut.
func _register(body: Interactable, kind: String, id: String, desc: String, expl: String, on_hit: Callable = Callable(), hs: Array = [], model: Variant = null) -> void:
	items[id] = {"kind": kind, "desc": desc, "expl": expl, "done": false, "body": body, "on_hit": on_hit, "hs": hs, "model": model}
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
	if _busy > 0:
		return
	if it["done"]:
		if it.get("fixing", false):
			(it["on_hit"] as Callable).call(it["next"])  # Hand-Bewegung fortsetzen
		return
	var body: Interactable = it["body"]
	var model: Variant = null
	if it["model"] is Callable:
		model = (it["model"] as Callable).call()
	else:
		model = str(body.get_meta("model", "moebel_kartons_stapel"))
	inspect(model, "Du schaust genau hin", str(it["desc"]), it["hs"], ASK, func(a: int) -> void:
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
			toast("Hmm. Schau noch einmal ganz genau hin ...", 3.0), true)


func _hit(id: String) -> void:
	var it: Dictionary = items[id]
	found += 1
	rename_task(0, "Mängel melden: %d von %d" % [found, TOTAL])
	_update_hints()
	Sfx.play("success")
	var cb: Callable = it["on_hit"]
	var after := func() -> void:
		if found >= TOTAL:
			task_done(0)
			say("Löschi", ["Das waren alle fünf. Hausmeister Kowalski kümmert sich um den Rest."], _start_alarm)
	var lines := ["Mangel erkannt! %s" % it["expl"]]
	if found < TOTAL:
		lines.append("Kowalski ist informiert. Noch %d Mängel." % (TOTAL - found))
	say("Löschi", lines, func() -> void:
		if cb.is_valid():
			cb.call(after)
		else:
			after.call())


## Startet (oder setzt nach Loslassen fort) eine Hand-Bewegung zum Beheben. Der Fortschritt bleibt im Eintrag,
## der Körper zeigt so lange den Hinweis, bis die Bewegung fertig ist (dann E drücken zum Weitermachen).
func _fix_drag(id: String, text: String, axis: Vector2, apply: Callable, done: Callable, len_px: float) -> void:
	var it: Dictionary = items[id]
	it["fixing"] = true
	var body: Interactable = it["body"]
	body.prompt_text = text
	drag(text, axis, func(t: float) -> void:
		it["t"] = t
		apply.call(t), func() -> void:
		it["fixing"] = false
		body.prompt_text = ""
		done.call(), len_px, float(it.get("t", 0.0)))


func _update_hints() -> void:
	for id: String in HINTS:
		if not items.has(id) or not items[id]["done"]:
			set_hints([str(HINTS[id])])
			return
	set_hints([""])


# ---------------------------------------------------------------- Modelle für die Nahansicht
func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Kette quer über das Türblatt (lokale Koordinaten der Tür), gibt das Vorhängeschloss zurück.
func _build_chain(chain: Node3D) -> Node3D:
	var cm := pixel_material("metall", 6.0)
	for k in 2:
		var link := _box(Vector3(1.0, 0.05, 0.04), Vector3(0.5, 1.0, -0.09), cm, chain)
		link.rotation.z = 0.35 if k == 0 else -0.35
	return _box(Vector3(0.12, 0.14, 0.06), Vector3(0.5, 0.92, -0.11), pixel_material("dunkel"), chain)


func _kette_node() -> Node3D:
	var root := Node3D.new()
	root.add_child(load_model("tuer_blatt_flucht"))
	var ch := Node3D.new()
	root.add_child(ch)
	var lk := _build_chain(ch)
	if not is_instance_valid(_lock) or _lock.is_queued_for_deletion():
		lk.queue_free()
	return root


func _plakat_node() -> Node3D:
	var root := Node3D.new()
	# Stück Flurwand dahinter, damit man sieht, wo das Plakat klebt
	_box(Vector3(1.2, 0.9, 0.3), Vector3(0, 0, 0.185), pixel_material("wand"), root)
	_box(Vector3(0.7, 0.3, 0.03), Vector3(0, -0.14, 0.02), pixel_material("gruen"), root)
	_box(Vector3(0.9, 0.5, 0.02), Vector3(0, 0.06, 0), pixel_material("papier"), root)
	var l := Label3D.new()
	l.text = "SOMMERFEST!"
	l.font_size = 64
	l.pixel_size = 0.0016
	l.modulate = UiTheme.C_RED
	l.outline_size = 0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = Vector3(0, 0.1, -0.012)
	l.rotation.y = PI
	root.add_child(l)
	var l2 := l.duplicate() as Label3D
	l2.text = "Freitag, 15 Uhr, Innenhof"
	l2.font_size = 28
	l2.modulate = Color("1d1f23")
	l2.position = Vector3(0, -0.04, -0.012)
	root.add_child(l2)
	return root


func _aufzug_node() -> Node3D:
	var root := Node3D.new()
	_box(Vector3(1.2, 2.1, 0.06), Vector3(-0.55, 0, 0), pixel_material("metall", 3.0), root)
	_box(Vector3(0.02, 2.1, 0.07), Vector3(-0.55, 0, 0), pixel_material("dunkel"), root)
	_box(Vector3(0.9, 0.5, 0.02), Vector3(0.65, 0.4, 0), pixel_material("papier"), root)
	var l := Label3D.new()
	l.text = "IM BRANDFALL\nAUFZUG NICHT\nBENUTZEN"
	l.font_size = 48
	l.pixel_size = 0.0025
	l.modulate = UiTheme.C_RED
	l.outline_size = 0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = Vector3(0.65, 0.4, -0.015)
	l.rotation.y = PI
	root.add_child(l)
	return root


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
	set_hints(["Am Treppenhaus ist Rauch. Folge den grünen Pfeilen nach rechts bis zum Notausgang am Flurende. Drück E an der Tür und schieb die Kette mit der Maus weg.",
		"Geh durch den Notausgang raus auf die Wiese zum Sammelplatz-Schild."])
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
	if _notaus.prompt_text == "" or _drag_apply.is_valid():
		return
	var cy := 0.0
	drag("Kette vom Bügel schieben und die Tür aufdrücken", Vector2.RIGHT, func(t: float) -> void:
		_notaus_t = t
		if is_instance_valid(_chain):
			var c := clampf(t / 0.5, 0.0, 1.0)
			_chain.position.y = cy - c * 0.9
			_chain.rotation.z = c * 0.6
			_chain.visible = c < 1.0
		_notaus.rotation.y = deg_to_rad(105.0) * clampf((t - 0.5) / 0.5, 0.0, 1.0), func() -> void:
		_notaus.prompt_text = ""
		Sfx.play("door_open")
		task_done(0)
		toast("Die Tür ist offen. Raus und weiter zum Sammelplatz!", 3.0), 320.0, _notaus_t)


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
	for id: String in ["kette", "plakat", "flur", "plan", "hydrant", "aufzug", "leuchte", "plan_fehlt", "pruefung"]:
		_dbg_answer = 0 if items[id]["kind"] == "hazard" else 1
		_inspect(id)
		if id == "pruefung":
			await _dbg_cancel(id)
		for k in 3:
			await get_tree().create_timer(0.2).timeout
			while _busy > 0 or hud.is_dialog_open() or _drag_apply.is_valid():
				await get_tree().create_timer(0.1).timeout
	while phase != 2:
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.6).timeout
	_inspect("kette")
	await _dbg_cancel("kette")
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.3).timeout
	# Echter Durchgangstest durch die geöffnete Notausgangstür (kein Teleport)
	player.global_position = Vector3(HX - 1.2, 0.05, 0)
	await get_tree().physics_frame
	print("PASS m6 notausgang blocked=%s" % player.test_move(player.global_transform, Vector3(4.5, 0, 0)))
	_dbg_answer = 1
	player.set_controls(false)
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(HX + 4.0, 0.05, 0), 1.5)


## Testhilfe: LNA_DEBUG=m6:inspect (Feuerlöscher) oder m6:inspect:<id> öffnet die Nahansicht.
func _debug_inspect() -> void:
	await get_tree().create_timer(1.0).timeout
	for k in 12:
		if hud.is_dialog_open():
			hud._advance()
		await get_tree().create_timer(0.1).timeout
	var parts := OS.get_environment("LNA_DEBUG").split(":")
	_inspect(parts[2] if parts.size() > 2 else "pruefung")


## Testhilfe: Loslassen mitten in der Hand-Bewegung, dann mit E weitermachen.
func _dbg_cancel(id: String) -> void:
	while not _drag_apply.is_valid():
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(0.15).timeout
	_drag_end()
	var b: Interactable = items[id]["body"]
	print("M6 cancel %s prompt='%s' door=%.2f" % [id, b.prompt_text, _notaus.rotation.y])
	await get_tree().create_timer(0.5).timeout
	_inspect(id)
