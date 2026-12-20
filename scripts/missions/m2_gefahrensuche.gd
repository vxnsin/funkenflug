extends MissionBase
## M2 Gefahren-Detektiv (Büro): zehn versteckte Brandgefahren finden, ohne bei Harmlosem Alarm zu schlagen.

const TOTAL := 10
var items: Dictionary = {}
var found: int = 0
var DT: float = 0.75   # Höhe der Schreibtischplatte


func _setup() -> void:
	index = 1
	title = "Gefahren-Detektiv"
	time_limit = 300.0
	HX = 9.0
	HZ = 6.0
	floor_kind = "teppich"


func _intro() -> Array:
	return ["Frau Funke", ["Das hier ist das Büro der BrandNeu Versand GmbH, %s." % Game.player_name,
		"Hier sind zehn Brandgefahren versteckt: von der Steckdosenleiste bis zum abgeklebten Rauchmelder.",
		"Schau dir alles genau an und sprich mit E einen Gegenstand an. Dann entscheidest du: Brandgefahr melden oder in Ordnung.",
		"Aber Vorsicht: Manches ist völlig harmlos. Bei Fehlalarm gibt es 15 Sekunden Zeitstrafe."]]


func _build() -> void:
	# Trennwand mit Brandschutztür und Durchgang, dahinter der Flur mit dem Ausgang
	var wm := pixel_material("wand")
	var z := 3.2
	solid_box(Vector3(4.45, H, 0.2), Vector3(-HX + 2.225, H / 2.0, z), wm)
	solid_box(Vector3(6.45, H, 0.2), Vector3(-3.45 + 3.225, H / 2.0, z), wm)
	solid_box(Vector3(4.0, H, 0.2), Vector3(HX - 2.0, H / 2.0, z), wm)
	solid_box(Vector3(1.1, H - 2.15, 0.2), Vector3(-4.0, 2.15 + (H - 2.15) / 2.0, z), wm, false)
	solid_box(Vector3(2.0, H - 2.15, 0.2), Vector3(4.0, 2.15 + (H - 2.15) / 2.0, z), wm, false)
	var leaf := make_door("brandschutz", Vector3(-4.0, 0, z), N, 0.95, "")
	leaf.rotation.y = deg_to_rad(105.0)
	var keil := prop("tuer_keil", Vector3(-3.55, 0, z - 0.45), S, true, "Untersuchen")
	_register(keil, "hazard", "keil", "Die Brandschutztür ist mit einem Holzkeil offen gehalten.",
		"Brandschutztüren müssen von selbst zufallen, damit sich Feuer und Rauch nicht ausbreiten. Ein Keil macht sie wirkungslos.")
	prop("schild_fluchtweg_pfeil", Vector3(0, 2.4, z + 0.12), S, false)
	# Schreibtischreihen
	for row in 2:
		for col in 4:
			var x := -6.0 + col * 4.0
			var dz := -4.3 + row * 3.0
			prop("moebel_schreibtisch", Vector3(x, 0, dz), S, true)
			prop("moebel_buerostuhl", Vector3(x, 0, dz + 0.9), N, false)
			prop("moebel_laptop", Vector3(x - 0.2, DT, dz), S, false)
	# Gefahren
	var heiz := prop("moebel_heizluefter", Vector3(-6.0, 0, -3.4), N, true, "Untersuchen")
	prop("moebel_papierstapel", Vector3(-5.5, 0, -3.5), S, false)
	_register(heiz, "hazard", "heiz", "Ein Heizlüfter läuft direkt neben einem Stapel Papier.",
		"Heizgeräte brauchen Abstand zu brennbaren Dingen wie Papier und Kartons. Sie gehören nicht unbeaufsichtigt unter den Schreibtisch.")
	var dose := prop("moebel_steckdosenleiste", Vector3(-2.0, 0, -3.5), S, true, "Untersuchen")
	prop("moebel_steckdosenleiste", Vector3(-1.55, 0, -3.5), S, false)
	_register(dose, "hazard", "dose", "Eine Mehrfachsteckdose hängt an einer weiteren Mehrfachsteckdose, mit vielen Geräten dran.",
		"Hintereinander gesteckte Steckdosenleisten überlasten Leitung und Stecker. Das kann Kabel überhitzen und einen Brand auslösen.")
	var kab_m := StandardMaterial3D.new()
	kab_m.albedo_color = Color("1d1f23")
	var kabel := solid_box(Vector3(2.4, 0.03, 0.05), Vector3(2.0, 0.02, -2.6), kab_m, false) as Interactable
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
	ex.position = Vector3(0.2, 0.01, 0)
	kabel.add_child(ex)
	_register(kabel, "hazard", "kabel", "Ein Stromkabel liegt quer über dem Gang. Die Isolierung ist durchgescheuert, Kupfer liegt frei.",
		"Beschädigte Kabel können Funken schlagen und Brände auslösen. Sie müssen sofort ausgetauscht werden. Außerdem sind sie eine Stolperfalle.")
	var pb := prop("item_powerbank_geblaeht", Vector3(6.0, DT, -4.3), S, true, "Untersuchen", 2.5)
	_register(pb, "hazard", "powerbank", "Eine Powerbank liegt auf dem Schreibtisch. Ihr Gehäuse ist aufgebläht.",
		"Ein aufgeblähter Akku ist defekt und kann sich selbst entzünden. Er gehört in eine Quarantänebox und nicht mehr an die Steckdose.")
	prop("moebel_papierstapel", Vector3(-6.2, DT, -1.3), S, false)
	var lad := prop("item_ladegeraet", Vector3(-6.2, DT + 0.18, -1.3), S, true, "Untersuchen", 2.2)
	_register(lad, "hazard", "lader", "Ein billiges Ladegerät ohne Prüfzeichen steckt in der Dose und liegt auf einem Papierstapel. Es ist heiß.",
		"Billige Ladegeräte ohne CE-Zeichen können überhitzen. Auf Papier staut sich die Wärme und das Papier kann sich entzünden.")
	prop("moebel_regal", Vector3(-HX + 0.4, 0, 0.8), E, true)
	prop("schild_loescher", Vector3(-HX + 0.06, 1.8, 2.3), E, false)
	prop("item_feuerloescher_abc", Vector3(-HX + 0.4, 0, 2.3), E, false)
	var kart := prop("moebel_kartons_stapel", Vector3(-HX + 1.1, 0, 2.3), W, true, "Untersuchen")
	_register(kart, "hazard", "verdeckt", "Ein Stapel Kartons steht direkt vor dem Feuerlöscher.",
		"Feuerlöscher müssen jederzeit frei zugänglich sein. Im Ernstfall zählt jede Sekunde.")
	var tonne := prop("moebel_metalltonne", Vector3(8.2, 0, -0.6), S, true)
	var akku := prop("item_akku_beschaedigt", Vector3(8.2, 0.64, -0.6), S, true, "Untersuchen", 2.5)
	_register(akku, "hazard", "akku", "In der Papiertonne liegt ein beschädigter Akku, obenauf zwischen Papier.",
		"Defekte Akkus gehören nie in den normalen Müll. Sie können Kurzschlüsse bekommen und das Papier entzünden. Sie kommen in die Sammelbox für Altbatterien.")
	tonne.prompt_text = ""
	var rm := prop("moebel_rauchmelder", Vector3(-3.0, H - 0.05, -0.9), S, true, "Untersuchen")
	var tape_m := StandardMaterial3D.new()
	tape_m.albedo_color = Color("b8b8c0")
	var tape := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.24, 0.02, 0.24)
	tape.mesh = tm
	tape.material_override = tape_m
	tape.position = Vector3(0, -0.075, 0)
	rm.add_child(tape)
	_register(rm, "hazard", "melder", "Der Rauchmelder an der Decke ist mit Klebeband zugeklebt.",
		"Ein zugeklebter Rauchmelder schlägt keinen Alarm. Das darf nie sein: Der Melder rettet im Ernstfall Leben.")
	# Zweiter Notausgang, davor Kartons
	var ex_door := make_door("flucht", Vector3(HX - 0.08, 0, 4.6), W, 1.0, "")
	prop("schild_notausgang", Vector3(HX - 0.05, 2.38, 4.6), W, false)
	var blk := prop("moebel_kartons_stapel", Vector3(HX - 1.2, 0, 4.6), E, true, "Untersuchen")
	prop("moebel_kartons_stapel", Vector3(HX - 1.2, 0.78, 4.6), E, false)
	_register(blk, "hazard", "flucht", "Vor dem Notausgang türmen sich Kartons.",
		"Fluchtwege und Notausgänge müssen immer frei sein. Wer flüchten muss, darf nicht über Kartons klettern.")
	ex_door.interacted.connect(func(_p: Node) -> void: pass)
	# Harmloses
	var plan := prop("schild_fluchtplan", Vector3(-HX + 0.05, 1.5, -1.0), E, true, "Untersuchen")
	_register(plan, "safe", "plan", "Ein Fluchtplan hängt an der Wand.", "Der Fluchtplan hängt gut sichtbar und zeigt die Fluchtwege. Das ist genau richtig.")
	var rm2 := prop("moebel_rauchmelder", Vector3(3.0, H - 0.05, -0.9), S, true, "Untersuchen")
	_register(rm2, "safe", "melder_ok", "Ein Rauchmelder an der Decke. Das Lämpchen blinkt.", "Der Rauchmelder ist frei und funktionsbereit. Alles in Ordnung.")
	prop("moebel_feuerloescher_halter", Vector3(HX - 0.1, 0.5, -3.0), W, false)
	var fl := prop("item_feuerloescher_abc", Vector3(HX - 0.3, 0.95, -3.0), W, true, "Untersuchen")
	_register(fl, "safe", "loescher_ok", "Ein Feuerlöscher hängt an der Wand. Davor ist alles frei.", "Der Löscher ist gut sichtbar und frei zugänglich. Perfekt.")
	var ls := prop("moebel_akku_ladeschrank", Vector3(HX - 0.5, 0, -5.2), W, true, "Untersuchen")
	_register(ls, "safe", "ladeschrank", "Ein Schrank mit der Aufschrift Akku-Ladeschrank.", "Das ist ein feuerhemmender Ladeschrank. Hier dürfen Akkus geladen werden.")
	var lg := prop("item_ladegeraet", Vector3(2.0, DT, -4.3), S, true, "Untersuchen", 2.2)
	_register(lg, "safe", "lader_ok", "Ein Ladegerät mit Prüfzeichen liegt frei auf dem Schreibtisch.", "Ein geprüftes Ladegerät auf freier Fläche ist unbedenklich.")
	var dr := prop("moebel_drucker", Vector3(-0.2, 0, 1.4), S, true, "Untersuchen")
	_register(dr, "safe", "drucker", "Ein Drucker steht frei im Raum, mit Abstand zur Wand.", "Der Drucker hat genug Luft zum Kühlen. Alles in Ordnung.")
	prop("moebel_pflanze", Vector3(HX - 0.5, 0, 2.0), S, true)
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


func _debug_auto() -> void:
	for id: String in items:
		if items[id]["kind"] == "hazard":
			_hit(id)
			await get_tree().create_timer(0.15).timeout
