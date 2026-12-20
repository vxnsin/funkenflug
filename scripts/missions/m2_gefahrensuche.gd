extends MissionBase
## M2 Gefahren-Detektiv (Büro): zehn versteckte Brandgefahren finden, ohne bei Harmlosem Alarm zu schlagen.

const TOTAL := 10
var items: Dictionary = {}
var found: int = 0
var _since_find := 0.0
var _hint_shown := false
## Tipps für noch nicht gefundene Gefahren (wo man suchen sollte, nicht die Lösung)
const HINTS := {
	"keil": "Schau dir mal die rote Tür zum Flur genau an. Warum bleibt die eigentlich offen?",
	"heiz": "Irgendwo läuft ein Gerät, das warm macht. Steht da etwas Brennbares direkt daneben?",
	"dose": "Folge mal den Kabeln am Boden unter den Schreibtischen. Wie viele Stecker hängen da dran?",
	"kabel": "Guck mal auf den Boden im Gang zwischen den Tischen.",
	"powerbank": "Auf einem der hinteren Schreibtische liegt etwas, das ganz schön dick aussieht.",
	"lader": "Auf einem Schreibtisch liegt ein Ladegerät auf einem Stapel Papier. Ist das eine gute Idee?",
	"verdeckt": "Wo hängt hier eigentlich ein Feuerlöscher? Kommst du da schnell dran?",
	"akku": "Wirf mal einen Blick in die Papiertonne. Gehört da alles hinein?",
	"melder": "Schau mal nach oben an die Decke. Sehen beide Rauchmelder gleich aus?",
	"flucht": "Geh mal durch die rote Tür in den Flur. Kommt man da gut nach draußen?",
}


func _setup() -> void:
	index = 1
	title = "Gefahren-Detektiv"
	time_limit = 300.0
	HX = 9.0
	HZ = 6.0
	floor_kind = "teppich"


func _intro() -> Array:
	return ["Frau Funke", ["Das hier ist unser Büro, %s. Sieht harmlos aus, oder?" % Game.player_name,
		"Von wegen! Hier verstecken sich zehn Brandgefahren, von der Steckdosenleiste bis zum zugeklebten Rauchmelder.",
		"Schau dir alles genau an und drück E bei allem, was dir komisch vorkommt. Dann entscheidest du: Gefahr melden oder alles okay.",
		"Aber Achtung: Manches ist völlig harmlos. Ein Fehlalarm kostet dich 15 Sekunden.",
		"Und wenn du mal nicht weiterweißt: Drück H, dann gebe ich dir einen Tipp!"]]


func _build() -> void:
	# Trennwand mit Brandschutztür und Durchgang, dahinter der Flur mit dem zweiten Notausgang
	var wm := pixel_material("wand")
	var z := 3.2
	solid_box(Vector3(4.45, H, 0.2), Vector3(-HX + 2.225, H / 2.0, z), wm)
	solid_box(Vector3(6.45, H, 0.2), Vector3(-3.45 + 3.225, H / 2.0, z), wm)
	solid_box(Vector3(4.0, H, 0.2), Vector3(HX - 2.0, H / 2.0, z), wm)
	solid_box(Vector3(1.1, H - 2.15, 0.2), Vector3(-4.0, 2.15 + (H - 2.15) / 2.0, z), wm)
	solid_box(Vector3(2.0, H - 2.15, 0.2), Vector3(4.0, 2.15 + (H - 2.15) / 2.0, z), wm)
	var leaf := make_door("brandschutz", Vector3(-4.0, 0, z), N, 0.95, "")
	leaf.rotation.y = deg_to_rad(100.0)
	var keil := place("tuer_keil", Vector3(-3.4, 0, z - 0.55), S, "floor", "Untersuchen", 1.6)
	_register(keil, "hazard", "keil", "Die Brandschutztür ist mit einem Holzkeil offen gehalten.",
		"Brandschutztüren müssen von selbst zufallen, damit sich Feuer und Rauch nicht ausbreiten. Ein Keil macht sie wirkungslos.")
	place("schild_fluchtweg_pfeil", Vector3(4.0, 2.55, z - 0.1), N, "wall", "", 1.2, null, false)
	sign_text("BÜRO · VERTRIEB", Vector3(0.0, 2.55, -HZ + 0.03), S, 0.2, Color("2b3a55"))
	# Schreibtischreihen mit Stühlen und Laptops
	var desks := {}
	for row in 2:
		for col in 4:
			var x := -6.0 + col * 4.0
			var dz := -4.3 + row * 3.0
			var d := place("moebel_schreibtisch", Vector3(x, 0, dz), S)
			desks[Vector2i(col, row)] = d
			place("moebel_buerostuhl", Vector3(x, 0, dz + 0.85), N, "floor", "", 1.0, null, false)
			if not (col == 3 and row == 0) and not (col == 0 and row == 1):
				place("moebel_laptop", Vector3(x - 0.25, 0, dz), S, "top", "", 1.0, d, false)
	# --- Gefahren
	var heiz := place("moebel_heizluefter", Vector3(-4.85, 0, -4.35), W, "floor", "Untersuchen", 1.2)
	place("moebel_papierstapel", Vector3(-4.35, 0, -4.35), S, "floor", "", 1.3, null, false)
	_register(heiz, "hazard", "heiz", "Ein Heizlüfter läuft direkt neben einem Stapel Papier.",
		"Heizgeräte brauchen Abstand zu brennbaren Dingen wie Papier und Kartons. Sie gehören nicht unbeaufsichtigt neben den Schreibtisch.")
	var dose := place("moebel_steckdosenleiste", Vector3(-0.45, 0, -4.3), S, "floor", "Untersuchen", 1.3)
	var dose2 := place("moebel_steckdosenleiste", Vector3(0.35, 0, -4.05), S, "floor", "", 1.3, null, false)
	dose2.rotation.y = yaw_for(S) + 0.5
	_register(dose, "hazard", "dose", "Eine Mehrfachsteckdose hängt an einer weiteren Mehrfachsteckdose, mit vielen Geräten dran.",
		"Hintereinander gesteckte Steckdosenleisten überlasten Leitung und Stecker. Das kann Kabel überhitzen und einen Brand auslösen.")
	var kab_m := pixel_material("dunkel")
	var kabel := solid_box(Vector3(2.4, 0.03, 0.05), Vector3(2.0, 0.015, -2.6), kab_m, false) as Interactable
	kabel.prompt_text = "Untersuchen"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 0.2, 0.3)
	cs.shape = bs
	kabel.add_child(cs)
	var ex_m := StandardMaterial3D.new()
	ex_m.albedo_color = Color("e08a1e")
	ex_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ex := MeshInstance3D.new()
	var exm := BoxMesh.new()
	exm.size = Vector3(0.14, 0.035, 0.06)
	ex.mesh = exm
	ex.material_override = ex_m
	ex.position = Vector3(0.2, 0.0, 0)
	kabel.add_child(ex)
	_register(kabel, "hazard", "kabel", "Ein Stromkabel liegt quer über dem Gang. Die Isolierung ist durchgescheuert, Kupfer liegt frei.",
		"Beschädigte Kabel können Funken schlagen und Brände auslösen. Sie müssen sofort ausgetauscht werden. Außerdem sind sie eine Stolperfalle.")
	var pb := place("item_powerbank_geblaeht", Vector3(6.1, 0, -4.3), S, "top", "Untersuchen", 2.5, desks[Vector2i(3, 0)])
	_register(pb, "hazard", "powerbank", "Eine Powerbank liegt auf dem Schreibtisch. Ihr Gehäuse ist aufgebläht.",
		"Ein aufgeblähter Akku ist defekt und kann sich selbst entzünden. Er gehört in eine Quarantänebox und nicht mehr an die Steckdose.")
	var stapel := place("moebel_papierstapel", Vector3(-6.2, 0, -1.3), S, "top", "", 1.0, desks[Vector2i(0, 1)])
	var lad := place("item_ladegeraet", Vector3(-6.2, 0, -1.3), S, "top", "Untersuchen", 2.0, stapel)
	_register(lad, "hazard", "lader", "Ein billiges Ladegerät ohne Prüfzeichen steckt in der Dose und liegt auf einem Papierstapel. Es ist heiß.",
		"Billige Ladegeräte ohne CE-Zeichen können überhitzen. Auf Papier staut sich die Wärme und das Papier kann sich entzünden.")
	place("moebel_regal", Vector3(-HX, 0, 0.6), E, "wall_floor")
	place("schild_loescher", Vector3(-HX, 1.75, 2.2), E, "wall", "", 1.0, null, false)
	place("item_feuerloescher_abc", Vector3(-HX, 0.8, 2.2), E, "wall", "", 1.0, null, false)
	var kart := place("moebel_kartons_stapel", Vector3(-HX + 0.65, 0, 2.2), W, "floor", "Untersuchen")
	_register(kart, "hazard", "verdeckt", "Ein Stapel Kartons steht direkt vor dem Feuerlöscher.",
		"Feuerlöscher müssen jederzeit frei zugänglich sein. Im Ernstfall zählt jede Sekunde.")
	var tonne := place("moebel_metalltonne", Vector3(HX - 0.6, 0, -0.6), S)
	sign_text("PAPIER", Vector3(HX - 0.6, 0.42, -0.6 + 0.27), S, 0.11, UiTheme.C_WHITE, 0.0, Color("1d1f23"))
	var akku := place("item_akku_beschaedigt", Vector3(HX - 0.6, 0, -0.6), S, "top", "Untersuchen", 2.5, tonne)
	_register(akku, "hazard", "akku", "In der Papiertonne liegt ein beschädigter Akku, obenauf zwischen Papier.",
		"Defekte Akkus gehören nie in den normalen Müll. Sie können Kurzschlüsse bekommen und das Papier entzünden. Sie kommen in die Sammelbox für Altbatterien.")
	var rm := place("moebel_rauchmelder", Vector3(-3.0, H, -0.9), S, "ceiling", "Untersuchen", 1.5)
	# Gelbes Klebeband als dickes X über dem Melder, von unten gut zu sehen
	var tape_m := StandardMaterial3D.new()
	tape_m.albedo_color = Color("ffd23f")
	tape_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 2:
		var tape := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.46, 0.025, 0.09)
		tape.mesh = tm
		tape.material_override = tape_m
		tape.position = Vector3(0, -0.09 - k * 0.004, 0)
		tape.rotation.y = PI / 4 if k == 0 else -PI / 4
		rm.add_child(tape)
	_register(rm, "hazard", "melder", "Der Rauchmelder an der Decke ist mit Klebeband zugeklebt.",
		"Ein zugeklebter Rauchmelder schlägt keinen Alarm. Das darf nie sein: Der Melder rettet im Ernstfall Leben.")
	# Zweiter Notausgang im Flur, davor Kartons
	var ex_door := make_door("flucht", Vector3(HX - 0.08, 0, 4.6), W, 1.0, "")
	place("schild_notausgang", Vector3(HX, 2.5, 4.6), W, "wall", "", 1.2, null, false)
	var blk := place("moebel_kartons_stapel", Vector3(HX - 0.9, 0, 4.6), E, "floor", "Untersuchen")
	place("moebel_kartons_stapel", Vector3(HX - 0.9, 0, 4.6), E, "top", "", 1.0, blk, false)
	_register(blk, "hazard", "flucht", "Vor dem Notausgang türmen sich Kartons.",
		"Fluchtwege und Notausgänge müssen immer frei sein. Wer flüchten muss, darf nicht über Kartons klettern.")
	ex_door.interacted.connect(func(_p: Node) -> void: pass)
	# --- Harmloses
	var plan := place("schild_fluchtplan", Vector3(-HX, 1.5, -1.2), E, "wall", "Untersuchen", 1.3)
	_register(plan, "safe", "plan", "Ein Fluchtplan hängt an der Wand.", "Der Fluchtplan hängt gut sichtbar und zeigt die Fluchtwege. Das ist genau richtig.")
	var rm2 := place("moebel_rauchmelder", Vector3(3.0, H, -0.9), S, "ceiling", "Untersuchen", 1.5)
	_register(rm2, "safe", "melder_ok", "Ein Rauchmelder an der Decke. Das Lämpchen blinkt.", "Der Rauchmelder ist frei und funktionsbereit. Alles in Ordnung.")
	var fl := place("item_feuerloescher_abc", Vector3(HX, 0.8, -3.0), W, "wall", "Untersuchen")
	place("schild_loescher", Vector3(HX, 1.6, -3.0), W, "wall", "", 1.0, null, false)
	_register(fl, "safe", "loescher_ok", "Ein Feuerlöscher hängt an der Wand. Davor ist alles frei.", "Der Löscher ist gut sichtbar und frei zugänglich. Perfekt.")
	var ls := place("moebel_akku_ladeschrank", Vector3(HX, 0, -5.1), W, "wall_floor", "Untersuchen")
	_register(ls, "safe", "ladeschrank", "Ein Schrank mit der Aufschrift Akku-Ladeschrank.", "Das ist ein feuerhemmender Ladeschrank. Hier dürfen Akkus geladen werden.")
	var lg := place("item_ladegeraet", Vector3(2.3, 0, -4.3), S, "top", "Untersuchen", 2.0, desks[Vector2i(2, 0)])
	_register(lg, "safe", "lader_ok", "Ein Ladegerät mit Prüfzeichen liegt frei auf dem Schreibtisch.", "Ein geprüftes Ladegerät auf freier Fläche ist unbedenklich.")
	var dr := place("moebel_drucker", Vector3(-0.2, 0, 1.5), S, "floor", "Untersuchen")
	_register(dr, "safe", "drucker", "Ein Drucker steht frei im Raum, mit Abstand zur Wand.", "Der Drucker hat genug Luft zum Kühlen. Alles in Ordnung.")
	# --- Ausstattung
	place("moebel_pflanze", Vector3(HX - 0.5, 0, 2.3), S, "floor", "", 1.5)
	place("moebel_pflanze", Vector3(-HX + 0.5, 0, -5.4), S, "floor", "", 1.5)
	place("moebel_aktenschrank", Vector3(-2.0, 0, -HZ), S, "wall_floor")
	place("moebel_aktenschrank", Vector3(-1.4, 0, -HZ), S, "wall_floor")
	place("moebel_whiteboard", Vector3(2.4, 1.6, -HZ), S, "wall", "", 1.0, null, false)
	place("deko_wanduhr", Vector3(-4.0, 2.3, -HZ), S, "wall", "", 1.0, null, false)
	place("moebel_wasserspender", Vector3(-HX, 0, -3.2), E, "wall_floor")
	for lx in [-5.0, 0.0, 5.5]:
		place("moebel_deckenlampe", Vector3(lx, H, 4.6), S, "ceiling", "", 1.0, null, false)
		omni(Vector3(lx, H - 0.5, 4.6), 0.55, 5.0)
	set_tasks(["Brandgefahren melden: 0 von %d" % TOTAL])


func _register(body: Interactable, kind: String, id: String, desc: String, expl: String) -> void:
	items[id] = {"kind": kind, "desc": desc, "expl": expl, "done": false, "body": body}
	body.interacted.connect(func(_p: Node) -> void: _inspect(id))


func _inspect(id: String) -> void:
	var it: Dictionary = items[id]
	if it["done"]:
		return
	choose("Du schaust genau hin", str(it["desc"]), ["Das ist eine Brandgefahr: melden", "Das ist in Ordnung"], func(a: int) -> void:
		var hazard: bool = it["kind"] == "hazard"
		if a == 0 and hazard:
			_hit(id)
		elif a == 0 and not hazard:
			it["done"] = true
			(it["body"] as Interactable).prompt_text = ""
			penalty(15, "Fehlalarm! %s" % it["expl"])
		elif a == 1 and not hazard:
			it["done"] = true
			(it["body"] as Interactable).prompt_text = ""
			Sfx.play("success", 1.0, -4.0)
			say("Löschi", ["Richtig, das ist in Ordnung. %s" % it["expl"]])
		else:
			Sfx.play("ui_error")
			toast("Hmm. Schau noch einmal ganz genau hin ...", 3.0))


func _hit(id: String) -> void:
	var it: Dictionary = items[id]
	it["done"] = true
	var b: Interactable = it["body"]
	b.prompt_text = ""
	found += 1
	_since_find = 0.0
	_hint_shown = false
	rename_task(0, "Brandgefahren melden: %d von %d" % [found, TOTAL])
	Sfx.play("success")
	var m := Label3D.new()
	m.text = "!"
	m.pixel_size = 0.004
	m.font_size = 80
	m.modulate = UiTheme.C_RED
	m.outline_modulate = UiTheme.C_YELLOW
	m.outline_size = 12
	m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var a := combined_aabb(b, self)
	m.position = Vector3(a.get_center().x, a.end.y + 0.3, a.get_center().z)
	add_child(m)
	if found >= TOTAL:
		task_done(0)
		if strikes == 0:
			earn("detektiv")
		say("Löschi", ["Gefahr erkannt! %s" % it["expl"], "Das war die zehnte. Du hast alle Gefahren gefunden!"], func() -> void:
			finish(true, "Mission 2 bestanden", ["Du hast alle zehn Brandgefahren im Büro gefunden.",
				"Fehlalarme: %d" % strikes, "Merke: Hinschauen lohnt sich. Die meisten Brände entstehen durch Kleinigkeiten."]))
	else:
		say("Löschi", ["Gefahr erkannt! %s" % it["expl"], "Noch %d zu finden." % (TOTAL - found)])


func _process(delta: float) -> void:
	super._process(delta)
	if not running or finished:
		return
	_since_find += delta
	if _since_find > 75.0 and not _hint_shown:
		_hint_shown = true
		toast("Nicht weitergekommen? Drück H für einen Tipp von Löschi.", 6.0)


func _unhandled_input(event: InputEvent) -> void:
	if not running or finished:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_H and not (event as InputEventKey).echo:
		_give_hint()


func _give_hint() -> void:
	for id: String in HINTS:
		if not items[id]["done"]:
			_since_find = 0.0
			say("Löschi", ["Tipp: %s" % HINTS[id]])
			return


func _debug_auto() -> void:
	for id: String in items:
		if items[id]["kind"] == "hazard":
			_hit(id)
			await get_tree().create_timer(0.15).timeout
