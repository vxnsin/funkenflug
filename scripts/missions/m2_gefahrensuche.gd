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


const TOP := 0.76   # Höhe der Schreibtischplatte
const FL := 0.012   # Kabel auf dem Boden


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
	sign_text("BÜRO · VERTRIEB", Vector3(0.0, 2.6, -HZ + 0.03), S, 0.22, Color("2b3a55"))

	# --- Zwei Schreibtisch-Inseln mit Monitor, Tastatur, Maus und PC. Alle Kabel laufen zur Bodensteckdose.
	var desks := {}
	for isl in 2:
		var x0 := -6.3 if isl == 0 else 2.1
		var zc := -2.6
		var tank := Vector3(x0 + 2.1, 0, zc)
		place("moebel_bodentank", tank, S, "floor", "", 1.0, null, false)
		for row in 2:
			for col in 4:
				var x := x0 + col * 1.4
				var f := S if row == 0 else N
				var sg := 1.0 if row == 0 else -1.0
				var dz := zc + sg * 0.35
				var d := place("moebel_schreibtisch", Vector3(x, 0, dz), f)
				desks[Vector2i(col + isl * 4, row)] = d
				place("moebel_buerostuhl", Vector3(x, 0, zc + sg * 1.2), -f, "floor", "", 1.0, null, false)
				place("moebel_monitor", Vector3(x, 0, zc + sg * 0.14), f, "top", "", 1.0, d, false)
				place("moebel_tastatur", Vector3(x, 0, zc + sg * 0.45), f, "top", "", 1.0, d, false)
				place("moebel_maus", Vector3(x + 0.33, 0, zc + sg * 0.45), f, "top", "", 1.0, d, false)
				if col % 2 == 0:
					place("moebel_pc_tower", Vector3(x + 0.42, 0, zc + sg * 0.3), f, "floor", "", 1.0, null, false)
				# Monitor-Kabel: hinten über die Tischkante nach unten und am Boden zur Bodensteckdose
				var cz := zc + sg * (0.03 + col * 0.012)
				cable([Vector3(x, TOP + 0.05, zc + sg * 0.07), Vector3(x, TOP + 0.01, cz), Vector3(x, FL, cz),
					Vector3(tank.x + (col - 1.5) * 0.04, FL, cz), Vector3(tank.x + (col - 1.5) * 0.04, 0.03, zc)])

	# --- Gefahr: Mehrfachsteckdosen hintereinander an der Kaffee-Ecke
	var station := place("moebel_schreibtisch", Vector3(0, 0, -HZ), S, "wall_floor")
	var kaffee := place("moebel_kaffeemaschine", Vector3(-0.4, 0, -HZ + 0.3), S, "top", "", 1.0, station, false)
	var kocher := place("moebel_wasserkocher", Vector3(0.05, 0, -HZ + 0.3), S, "top", "", 1.0, station, false)
	place("deko_kaffeetasse", Vector3(0.4, 0, -HZ + 0.45), S, "top", "", 1.0, station, false)
	place("moebel_ventilator_stand", Vector3(1.15, 0, -HZ + 0.4), S, "floor", "", 1.0, null, false)
	var ws := _wall_socket(Vector3(-0.95, 0.3, -HZ), S)
	var la := place("moebel_mehrfachstecker", Vector3(-0.45, 0, -4.95), S, "floor", "", 1.0, null, false)
	var dose := place("moebel_mehrfachstecker", Vector3(0.35, 0, -4.7), S, "floor", "Untersuchen", 1.0)
	cable([ws, Vector3(ws.x, FL, ws.z + 0.02), Vector3(-0.95, FL, -4.95), Vector3(-0.68, 0.02, -4.95)])
	cable([Vector3(-0.6, 0.04, -4.95), Vector3(-0.6, FL, -4.82), Vector3(0.0, FL, -4.82), Vector3(0.0, FL, -4.7), Vector3(0.12, 0.02, -4.7)])
	var plugs := [[kaffee, -0.4, 0.2], [kocher, 0.05, 0.28], [null, 1.15, 0.36], [null, 0.6, 0.44]]
	for pl: Array in plugs:
		var px: float = pl[1]
		var sx: float = pl[2]
		if pl[0] != null:
			cable([Vector3(px, TOP + 0.05, -HZ + 0.12), Vector3(px, TOP, -HZ + 0.04), Vector3(px, FL, -HZ + 0.04), Vector3(px, FL, -4.6), Vector3(sx, FL, -4.6), Vector3(sx, 0.035, -4.7)])
		elif px > 1.0:
			cable([Vector3(px, 0.05, -HZ + 0.4), Vector3(px, FL, -4.6), Vector3(sx, FL, -4.6), Vector3(sx, 0.035, -4.7)])
		else:
			# Handyladekabel, hängt lose aus der Leiste nach oben auf den Tisch
			cable([Vector3(sx, 0.035, -4.7), Vector3(sx, FL, -4.62), Vector3(0.6, FL, -5.25), Vector3(0.6, TOP + 0.01, -5.3), Vector3(0.55, TOP + 0.01, -5.5)], Color("f1f1ec"), 0.01)
	_register(dose, "hazard", "dose", "An der Kaffee-Ecke steckt eine Steckdosenleiste in einer zweiten Steckdosenleiste. Kaffeemaschine, Wasserkocher, Ventilator und Ladekabel hängen alle dran.",
		"Hintereinander gesteckte Steckdosenleisten überlasten Leitung und Stecker. Gerade Kaffeemaschine und Wasserkocher ziehen viel Strom. Das kann Kabel überhitzen und einen Brand auslösen.")

	# --- Gefahr: Heizlüfter direkt neben Papier, an der Wandsteckdose
	var heiz := place("moebel_heizluefter", Vector3(-HX + 0.55, 0, -0.9), E, "floor", "Untersuchen", 1.2)
	place("moebel_papierstapel", Vector3(-HX + 0.55, 0, -0.38), E, "floor", "", 1.3, null, false)
	place("moebel_papierstapel", Vector3(-HX + 0.95, 0, -0.42), E, "floor", "", 1.1, null, false)
	var hs := _wall_socket(Vector3(-HX, 0.3, -1.5), E)
	cable([Vector3(-HX + 0.37, 0.05, -0.9), Vector3(-HX + 0.2, FL, -0.95), Vector3(-HX + 0.04, FL, -1.5), hs])
	_register(heiz, "hazard", "heiz", "Ein Heizlüfter bläst warme Luft, direkt daneben liegen Stapel mit Papier.",
		"Heizgeräte brauchen Abstand zu brennbaren Dingen wie Papier und Kartons. Sie gehören nicht unbeaufsichtigt neben Papierstapel.")

	# --- Gefahr: beschädigtes Druckerkabel quer über den Gang
	var dr := place("moebel_drucker", Vector3(-0.2, 0, 1.4), N, "floor", "Untersuchen")
	var ps := _wall_socket(Vector3(2.4, 0.3, z - 0.1), N)
	cable([Vector3(-0.2, 0.08, 1.63), Vector3(-0.2, FL, 1.75), Vector3(0.75, FL, 1.95), Vector3(1.05, FL, 1.95)])
	cable([Vector3(1.25, FL, 1.95), Vector3(2.4, FL, 1.95), Vector3(2.4, FL, ps.z), ps])
	var ex_m := StandardMaterial3D.new()
	ex_m.albedo_color = Color("e08a1e")
	ex_m.emission_enabled = true
	ex_m.emission = Color("e08a1e") * 0.4
	var kabel := Interactable.new()
	kabel.position = Vector3(1.15, 0, 1.95)
	kabel.prompt_text = "Untersuchen"
	add_child(kabel)
	for k in 2:
		var ex := MeshInstance3D.new()
		var exm := BoxMesh.new()
		exm.size = Vector3(0.16, 0.016, 0.012)
		ex.mesh = exm
		ex.material_override = ex_m
		ex.position = Vector3(0, FL, -0.006 + k * 0.012)
		ex.rotation.y = 0.25 - k * 0.5
		kabel.add_child(ex)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 0.12, 0.35)
	cs.shape = bs
	cs.position = Vector3(0, 0.06, 0)
	kabel.add_child(cs)
	_register(kabel, "hazard", "kabel", "Das Druckerkabel liegt quer über dem Gang. In der Mitte ist die Isolierung durchgescheuert, das Kupfer schaut raus.",
		"Beschädigte Kabel können Funken schlagen und Brände auslösen. Sie müssen sofort ausgetauscht werden. Außerdem sind sie eine Stolperfalle.")
	_register(dr, "safe", "drucker", "Ein Drucker steht frei im Raum, mit Abstand zur Wand.", "Der Drucker selbst hat genug Luft zum Kühlen. Alles in Ordnung.")

	# --- Gefahr: aufgeblähte Powerbank hängt am Monitor-USB
	var d_pb: Node3D = desks[Vector2i(7, 1)]
	var pb := place("item_powerbank_geblaeht", Vector3(6.72, 0, -3.05), N, "top", "Untersuchen", 1.4, d_pb)
	cable([Vector3(6.72, TOP + 0.02, -2.98), Vector3(6.55, TOP + 0.01, -2.85), Vector3(6.35, TOP + 0.06, -2.78)], Color("1d1f23"), 0.01)
	_register(pb, "hazard", "powerbank", "Eine Powerbank lädt am Monitor. Ihr Gehäuse ist dick aufgebläht.",
		"Ein aufgeblähter Akku ist defekt und kann sich selbst entzünden. Er gehört in eine Quarantänebox und nicht mehr ans Ladekabel.")

	# --- Gefahr: Billig-Ladegerät auf Papierstapel, Kabel zur Bodensteckdose
	var d_l: Node3D = desks[Vector2i(0, 0)]
	var stapel := place("moebel_papierstapel", Vector3(-6.72, 0, -2.15), S, "top", "", 1.0, d_l)
	var lad := place("item_steckernetzteil", Vector3(-6.72, 0, -2.15), S, "top", "Untersuchen", 1.6, stapel)
	var ly := combined_aabb(lad, self).end.y
	cable([Vector3(-6.72, ly - 0.02, -2.2), Vector3(-6.72, TOP + 0.01, -2.58), Vector3(-6.72, FL, -2.58), Vector3(-4.35, FL, -2.58), Vector3(-4.35, 0.03, -2.6)], Color("f1f1ec"), 0.01)
	cable([Vector3(-6.72, ly - 0.03, -2.1), Vector3(-6.6, TOP + 0.01, -1.95), Vector3(-6.45, TOP + 0.01, -1.98)], Color("f1f1ec"), 0.008)
	place("item_powerbank", Vector3(-6.4, 0, -1.98), S, "top", "", 1.6, d_l, false)
	_register(lad, "hazard", "lader", "Ein billiges Ladegerät ohne Prüfzeichen liegt auf einem Stapel Papier und lädt eine Powerbank. Es ist ganz heiß.",
		"Billige Ladegeräte ohne CE-Zeichen können überhitzen. Auf Papier staut sich die Wärme und das Papier kann sich entzünden.")

	# --- Harmlos: geprüftes Ladegerät auf freier Fläche
	var d_ok: Node3D = desks[Vector2i(5, 0)]
	var lg := place("item_steckernetzteil", Vector3(3.85, 0, -2.2), S, "top", "Untersuchen", 1.6, d_ok)
	cable([Vector3(3.85, TOP + 0.04, -2.25), Vector3(3.85, TOP + 0.01, -2.58), Vector3(3.85, FL, -2.58), Vector3(4.15, FL, -2.58), Vector3(4.15, 0.03, -2.6)], Color("f1f1ec"), 0.01)
	_register(lg, "safe", "lader_ok", "Ein Ladegerät mit Prüfzeichen liegt frei auf dem Schreibtisch.", "Ein geprüftes Ladegerät auf freier Fläche ist unbedenklich.")

	# --- Gefahr: Kartons vor dem Feuerlöscher
	place("moebel_regal", Vector3(-HX, 0, 0.9), E, "wall_floor")
	place("schild_loescher", Vector3(-HX, 1.75, 2.3), E, "wall", "", 1.0, null, false)
	place("item_feuerloescher_abc", Vector3(-HX, 0.8, 2.3), E, "wall", "", 1.0, null, false)
	var kart := place("moebel_kartons_stapel", Vector3(-HX + 0.6, 0, 2.3), W, "floor", "Untersuchen")
	place("moebel_kartons_stapel", Vector3(-HX + 0.6, 0, 2.3), W, "top", "", 1.0, kart, false)
	_register(kart, "hazard", "verdeckt", "Zwei Kartonstapel stehen direkt vor dem Feuerlöscher.",
		"Feuerlöscher müssen jederzeit frei zugänglich sein. Im Ernstfall zählt jede Sekunde.")

	# --- Gefahr: Akku im Papiermüll
	var korb := place("moebel_papierkorb", Vector3(HX - 0.45, 0, -0.6), W, "floor", "", 1.8)
	sign_text("PAPIER", Vector3(HX - 0.79, 0.45, -0.6), W, 0.14, UiTheme.C_WHITE, 0.0, Color("1d1f23"))
	var papier := place("moebel_papierstapel", Vector3(HX - 0.45, 0, -0.6), W, "top", "", 1.4, korb, false)
	var akku := place("item_akku_beschaedigt", Vector3(HX - 0.45, 0, -0.6), W, "top", "Untersuchen", 1.8, papier)
	_register(akku, "hazard", "akku", "Im Papierkorb liegt ein beschädigter Akku, obendrauf auf dem Altpapier.",
		"Defekte Akkus gehören nie in den normalen Müll. Sie können Kurzschlüsse bekommen und das Papier entzünden. Sie kommen in die Sammelbox für Altbatterien.")

	# --- Gefahr: zugeklebter Rauchmelder
	var rm := place("moebel_rauchmelder", Vector3(-3.0, H, -0.9), S, "ceiling", "Untersuchen", 1.5)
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

	# --- Gefahr: Kartons vor dem Notausgang im Flur
	var ex_door := make_door("flucht", Vector3(HX - 0.08, 0, 4.6), W, 1.0, "")
	place("schild_notausgang", Vector3(HX, 2.5, 4.6), W, "wall", "", 1.2, null, false)
	var blk := place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.36), E, "floor", "Untersuchen")
	var blk2 := place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.84), E, "floor", "", 1.0, null, true)
	place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.36), E, "top", "", 1.0, blk, false)
	place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.84), E, "top", "", 1.0, blk2, false)
	_register(blk, "hazard", "flucht", "Vor dem Notausgang türmen sich Kartons.",
		"Fluchtwege und Notausgänge müssen immer frei sein. Wer flüchten muss, darf nicht über Kartons klettern.")
	ex_door.interacted.connect(func(_p: Node) -> void: pass)

	# --- Harmloses
	var plan := place("schild_fluchtplan", Vector3(-HX, 1.5, -1.9), E, "wall", "Untersuchen", 1.3)
	_register(plan, "safe", "plan", "Ein Fluchtplan hängt an der Wand.", "Der Fluchtplan hängt gut sichtbar und zeigt die Fluchtwege. Das ist genau richtig.")
	var rm2 := place("moebel_rauchmelder", Vector3(3.0, H, -0.9), S, "ceiling", "Untersuchen", 1.5)
	_register(rm2, "safe", "melder_ok", "Ein Rauchmelder an der Decke. Das Lämpchen blinkt.", "Der Rauchmelder ist frei und funktionsbereit. Alles in Ordnung.")
	var fl := place("item_feuerloescher_abc", Vector3(HX, 0.8, -4.0), W, "wall", "Untersuchen")
	place("schild_loescher", Vector3(HX, 1.6, -4.0), W, "wall", "", 1.0, null, false)
	_register(fl, "safe", "loescher_ok", "Ein Feuerlöscher hängt an der Wand. Davor ist alles frei.", "Der Löscher ist gut sichtbar und frei zugänglich. Perfekt.")
	var ls := place("moebel_akku_ladeschrank", Vector3(HX, 0, -5.4), W, "wall_floor", "Untersuchen")
	var lss := _wall_socket(Vector3(HX, 0.3, -4.75), W)
	cable([Vector3(HX - 0.3, 0.2, -5.1), Vector3(HX - 0.04, FL + 0.1, -5.0), Vector3(HX - 0.03, FL, -4.85), lss])
	_register(ls, "safe", "ladeschrank", "Ein Schrank mit der Aufschrift Akku-Ladeschrank.", "Das ist ein feuerhemmender Ladeschrank. Hier dürfen Akkus geladen werden.")

	# --- Ausstattung
	place("moebel_pflanze", Vector3(HX - 0.5, 0, 2.5), S, "floor", "", 1.5)
	place("moebel_pflanze", Vector3(-HX + 0.5, 0, -5.4), S, "floor", "", 1.5)
	place("moebel_aktenschrank", Vector3(-4.6, 0, -HZ), S, "wall_floor")
	place("moebel_aktenschrank", Vector3(-4.0, 0, -HZ), S, "wall_floor")
	place("moebel_aktenschrank", Vector3(-3.4, 0, -HZ), S, "wall_floor")
	place("moebel_whiteboard", Vector3(4.4, 1.55, -HZ), S, "wall", "", 1.0, null, false)
	place("deko_wanduhr", Vector3(2.2, 2.3, -HZ), S, "wall", "", 1.0, null, false)
	place("moebel_wasserspender", Vector3(-HX, 0, -3.6), E, "wall_floor")
	for lx in [-5.0, 0.0, 5.5]:
		place("moebel_deckenlampe", Vector3(lx, H, 4.6), S, "ceiling", "", 1.0, null, false)
		omni(Vector3(lx, H - 0.5, 4.6), 0.55, 5.0)
	set_tasks(["Brandgefahren melden: 0 von %d" % TOTAL])


## Wandsteckdose 30 cm über dem Boden. Gibt den Punkt zurück, an dem ein Stecker steckt.
func _wall_socket(p: Vector3, facing: Vector3) -> Vector3:
	place("moebel_wandsteckdose", p, facing, "wall", "", 1.0, null, false)
	return p + facing * 0.03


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
