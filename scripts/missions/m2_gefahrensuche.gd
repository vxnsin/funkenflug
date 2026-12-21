extends MissionBase
## M2 Gefahren-Detektiv (Büro): zehn versteckte Brandgefahren finden, ohne bei Harmlosem Alarm zu schlagen.

const TOTAL := 10
var items: Dictionary = {}
var found: int = 0
var _since_find := 0.0
var _hint_shown := false
## Tipps für noch nicht gefundene Gefahren (wo man suchen sollte, nicht die Lösung). Taste H zeigt den nächsten.
const HINTS := {
	"keil": "Schau dir die rote Brandschutztür in der Wand zwischen Flur und Büro an (links). Unten am Boden steckt etwas. Drück dort E.",
	"heiz": "Ganz links an der Wand läuft ein Gerät, das warm macht. Steht da etwas Brennbares direkt daneben? Drück E am Gerät.",
	"dose": "Geh zur Kaffee-Ecke an der Wand ganz hinten. Folge den Kabeln am Boden: Wie viele Leisten hängen da hintereinander?",
	"kabel": "Guck auf den Boden im Gang beim Drucker. Da liegt ein Kabel quer. Drück E auf der orangen Stelle.",
	"powerbank": "Auf dem hintersten Schreibtisch rechts liegt etwas am Monitor, das ganz schön dick aussieht.",
	"lader": "Auf dem Schreibtisch ganz links vorne liegt ein Ladegerät auf einem Stapel Papier. Nimm es mit E in die Hand.",
	"verdeckt": "Links an der Wand, neben dem Regal, hängt ein Feuerlöscher. Kommst du da schnell dran?",
	"akku": "Rechts an der Wand steht die Papiertonne. Wirf mit E einen Blick hinein: Gehört da alles rein?",
	"melder": "Schau nach oben an die Decke über den linken Tischen. Sehen beide Rauchmelder gleich aus?",
	"flucht": "Im Flur, wo du losgegangen bist: Kommt man am grünen Notausgang ganz rechts gut nach draußen? Drück E bei dem, was davor steht.",
}
const ASK := ["Das ist eine Brandgefahr: melden", "Das ist in Ordnung"]
var _door_leaf: Interactable
var _keil: Interactable
var _tapes: Array = []
var _dose_cable: Node3D
var _kart: Array = []
var _blk: Array = []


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
	_door_leaf = make_door("brandschutz", Vector3(-4.0, 0, z), N, 0.95, "")
	_door_leaf.rotation.y = deg_to_rad(100.0)
	_keil = place("tuer_keil", Vector3(-3.4, 0, z - 0.55), S, "floor", "Untersuchen", 1.6)
	_register(_keil, "hazard", "keil", "Die Brandschutztür ist mit einem Holzkeil offen gehalten.",
		"Brandschutztüren müssen von selbst zufallen, damit sich Feuer und Rauch nicht ausbreiten. Ein Keil macht sie wirkungslos.",
		[{"pos": Vector3(0, 0.6, -1), "label": "Spitze", "text": "Der Keil ist fest unter das Türblatt geklemmt. So kann die Tür nicht zufallen."},
		 {"pos": Vector3(0.8, -0.6, 0), "label": "Abrieb", "text": "Ganz abgewetzt. Der Keil wird hier wohl jeden Tag benutzt."}],
		null, _fix_keil)
	place("schild_fluchtweg_pfeil", Vector3(4.0, 2.55, z - 0.1), N, "wall", "", 1.2, null, false)
	sign_plate("BÜRO · VERTRIEB", Vector3(0.0, 2.6, -HZ), S, 0.22, "room")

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
	place("moebel_mehrfachstecker", Vector3(-0.45, 0, -4.95), S, "floor", "", 1.0, null, false)
	var dose := place("moebel_mehrfachstecker", Vector3(0.35, 0, -4.7), S, "floor", "Untersuchen", 1.0)
	cable([ws, Vector3(ws.x, FL, ws.z + 0.02), Vector3(-0.95, FL, -4.95), Vector3(-0.68, 0.02, -4.95)])
	# Verbindungskabel: Stecker der zweiten Leiste steckt in der ersten (wird beim Beheben gezogen)
	_dose_cable = cable([Vector3(-0.6, 0.04, -4.95), Vector3(-0.6, FL, -4.82), Vector3(0.0, FL, -4.82), Vector3(0.0, FL, -4.7), Vector3(0.12, 0.02, -4.7)])
	var plug := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(0.05, 0.035, 0.06)
	plug.mesh = plm
	plug.material_override = pixel_material("dunkel")
	plug.position = Vector3(-0.6, 0.045, -4.95)
	_dose_cable.add_child(plug)
	_dose_cable.set_meta("audit_skip", true)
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
		"Hintereinander gesteckte Steckdosenleisten überlasten Leitung und Stecker. Gerade Kaffeemaschine und Wasserkocher ziehen viel Strom. Das kann Kabel überhitzen und einen Brand auslösen.",
		[{"pos": Vector3(-0.6, 0.9, -0.75), "label": "Stecker", "text": "In der vorderen Leiste steckt kein Gerät, sondern der Stecker einer zweiten Leiste."},
		 {"pos": Vector3(0.35, 0.9, 0.75), "label": "Belegung", "text": "Kaffeemaschine, Wasserkocher, Ventilator, Ladekabel. Alles hängt an einer einzigen Wandsteckdose."}],
		_dose_node, _fix_dose)

	# --- Gefahr: Heizlüfter direkt neben Papier, an der Wandsteckdose
	var heiz := place("moebel_heizluefter", Vector3(-HX + 0.55, 0, -0.9), E, "floor", "Untersuchen", 1.2)
	place("moebel_papierstapel", Vector3(-HX + 0.55, 0, -0.38), E, "floor", "", 1.3, null, false)
	place("moebel_papierstapel", Vector3(-HX + 0.95, 0, -0.42), E, "floor", "", 1.1, null, false)
	var hs := _wall_socket(Vector3(-HX, 0.3, -1.5), E)
	cable([Vector3(-HX + 0.37, 0.05, -0.9), Vector3(-HX + 0.2, FL, -0.95), Vector3(-HX + 0.04, FL, -1.5), hs])
	_register(heiz, "hazard", "heiz", "Ein Heizlüfter bläst warme Luft, direkt daneben liegen Stapel mit Papier.",
		"Heizgeräte brauchen Abstand zu brennbaren Dingen wie Papier und Kartons. Sie gehören nicht unbeaufsichtigt neben Papierstapel.",
		[{"pos": Vector3(-0.45, 0.1, -1), "label": "Lüftungsgitter", "text": "Ganz heiß! Hier kommt die warme Luft raus."},
		 {"pos": Vector3(0.6, -0.4, -1), "label": "Daneben", "text": "Nur eine Handbreit entfernt liegt ein Stapel Papier."}],
		_heiz_node)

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
		"Beschädigte Kabel können Funken schlagen und Brände auslösen. Sie müssen sofort ausgetauscht werden. Außerdem sind sie eine Stolperfalle.",
		[{"pos": Vector3(0, 0.8, 0), "label": "Bruchstelle", "text": "Die Isolierung ist durchgescheuert. Blanke Kupferdrähte schauen raus."},
		 {"pos": Vector3(0.5, 1, 0), "label": "Abdruck", "text": "Schuhabdrücke auf dem Kabel. Hier laufen jeden Tag alle drüber."}],
		_kabel_node)
	_register(dr, "safe", "drucker", "Ein Drucker steht frei im Raum, mit Abstand zur Wand.", "Der Drucker selbst hat genug Luft zum Kühlen. Alles in Ordnung.",
		[{"pos": Vector3(1, 0, 0), "label": "Lüftung", "text": "Die Lüftungsschlitze an der Seite sind frei."},
		 {"pos": Vector3(0, 0.2, 1), "label": "Rückseite", "text": "Genug Abstand zur Wand. Die Wärme kann weg."}])

	# --- Gefahr: aufgeblähte Powerbank hängt am Monitor-USB
	var d_pb: Node3D = desks[Vector2i(7, 1)]
	var pb := place("item_powerbank_geblaeht", Vector3(6.72, 0, -3.05), N, "top", "Untersuchen", 1.4, d_pb)
	cable([Vector3(6.72, TOP + 0.02, -2.98), Vector3(6.55, TOP + 0.01, -2.85), Vector3(6.35, TOP + 0.06, -2.78)], Color("1d1f23"), 0.01)
	_register(pb, "hazard", "powerbank", "Eine Powerbank lädt am Monitor. Ihr Gehäuse ist dick aufgebläht.",
		"Ein aufgeblähter Akku ist defekt und kann sich selbst entzünden. Er gehört in eine Quarantänebox und nicht mehr ans Ladekabel.",
		[{"pos": Vector3(0, 1, 0), "label": "Wölbung", "text": "Das Gehäuse ist dick aufgebläht wie ein Kissen. Die Naht geht schon auf."},
		 {"pos": Vector3(1, 0, 0), "label": "Ladebuchse", "text": "Sie hängt immer noch am Ladekabel und wird warm."}])

	# --- Gefahr: Billig-Ladegerät auf Papierstapel, Kabel zur Bodensteckdose
	var d_l: Node3D = desks[Vector2i(0, 0)]
	var stapel := place("moebel_papierstapel", Vector3(-6.72, 0, -2.15), S, "top", "", 1.0, d_l)
	var lad := place("item_steckernetzteil", Vector3(-6.72, 0, -2.15), S, "top", "Untersuchen", 1.6, stapel)
	var ly := combined_aabb(lad, self).end.y
	cable([Vector3(-6.72, ly - 0.02, -2.2), Vector3(-6.72, TOP + 0.01, -2.58), Vector3(-6.72, FL, -2.58), Vector3(-4.35, FL, -2.58), Vector3(-4.35, 0.03, -2.6)], Color("f1f1ec"), 0.01)
	cable([Vector3(-6.72, ly - 0.03, -2.1), Vector3(-6.6, TOP + 0.01, -1.95), Vector3(-6.45, TOP + 0.01, -1.98)], Color("f1f1ec"), 0.008)
	place("item_powerbank", Vector3(-6.4, 0, -1.98), S, "top", "", 1.6, d_l, false)
	_register(lad, "hazard", "lader", "Ein billiges Ladegerät ohne Prüfzeichen liegt auf einem Stapel Papier und lädt eine Powerbank. Es ist ganz heiß.",
		"Billige Ladegeräte ohne CE-Zeichen können überhitzen. Auf Papier staut sich die Wärme und das Papier kann sich entzünden.",
		[{"pos": Vector3(0, 0.75, -1), "label": "Typenschild", "text": "Kein CE-Zeichen, kein Prüfzeichen. Nur ein Fantasiename."},
		 {"pos": Vector3(0, -0.6, -1), "label": "Darunter", "text": "Ein Stapel Papier. Darunter staut sich die Wärme."}],
		_lader_node)

	# --- Harmlos: geprüftes Ladegerät auf freier Fläche
	var d_ok: Node3D = desks[Vector2i(5, 0)]
	var lg := place("item_steckernetzteil", Vector3(3.85, 0, -2.2), S, "top", "Untersuchen", 1.6, d_ok)
	cable([Vector3(3.85, TOP + 0.04, -2.25), Vector3(3.85, TOP + 0.01, -2.58), Vector3(3.85, FL, -2.58), Vector3(4.15, FL, -2.58), Vector3(4.15, 0.03, -2.6)], Color("f1f1ec"), 0.01)
	_register(lg, "safe", "lader_ok", "Ein Ladegerät mit Prüfzeichen liegt frei auf dem Schreibtisch.", "Ein geprüftes Ladegerät auf freier Fläche ist unbedenklich.",
		[{"pos": Vector3(0, 0.3, -1), "label": "Typenschild", "text": "CE-Zeichen und Prüfzeichen sind drauf."},
		 {"pos": Vector3(0, -1, 0), "label": "Unterseite", "text": "Nur handwarm. Es liegt frei auf dem Tisch."}])

	# --- Gefahr: Kartons vor dem Feuerlöscher
	place("moebel_regal", Vector3(-HX, 0, 0.9), E, "wall_floor")
	place("schild_loescher", Vector3(-HX, 1.75, 2.3), E, "wall", "", 1.0, null, false)
	place("item_feuerloescher_abc", Vector3(-HX, 0.8, 2.3), E, "wall", "", 1.0, null, false)
	var kart := place("moebel_kartons_stapel", Vector3(-HX + 0.6, 0, 2.3), W, "floor", "Untersuchen")
	_kart = [kart, place("moebel_kartons_stapel", Vector3(-HX + 0.6, 0, 2.3), W, "top", "", 1.0, kart, false)]
	_register(kart, "hazard", "verdeckt", "Zwei Kartonstapel stehen direkt vor dem Feuerlöscher.",
		"Feuerlöscher müssen jederzeit frei zugänglich sein. Im Ernstfall zählt jede Sekunde.",
		[{"pos": Vector3(0, 0.3, -1), "label": "Kartons", "text": "Voll mit Akten. Ganz schön schwer."},
		 {"pos": Vector3(0, 0.5, 1), "label": "Dahinter", "text": "Direkt dahinter hängt der Feuerlöscher. Man kommt nicht ran!"}],
		_kart_node, _fix_kart)

	# --- Gefahr: Akku im Papiermüll
	var korb := place("moebel_papierkorb", Vector3(HX - 0.45, 0, -0.6), W, "floor", "", 1.8)
	sign_text("PAPIER", Vector3(HX - 0.79, 0.45, -0.6), W, 0.14, UiTheme.C_WHITE, 0.0, Color("1d1f23"))
	var papier := place("moebel_papierstapel", Vector3(HX - 0.45, 0, -0.6), W, "top", "", 1.4, korb, false)
	var akku := place("item_akku_beschaedigt", Vector3(HX - 0.45, 0, -0.6), W, "top", "Untersuchen", 1.8, papier)
	_register(akku, "hazard", "akku", "Im Papierkorb liegt ein beschädigter Akku, obendrauf auf dem Altpapier.",
		"Defekte Akkus gehören nie in den normalen Müll. Sie können Kurzschlüsse bekommen und das Papier entzünden. Sie kommen in die Sammelbox für Altbatterien.",
		[{"pos": Vector3(0, 0.9, 0), "label": "Innen", "text": "Ein Akku mit Riss im Gehäuse, mitten im Altpapier."},
		 {"pos": Vector3(0, -0.3, -1), "label": "Tonne", "text": "Das ist die Papiertonne. Hier gehört nur Altpapier hinein."}],
		_korb_node)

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
		_tapes.append(tape)
	_register(rm, "hazard", "melder", "Der Rauchmelder an der Decke ist mit Klebeband zugeklebt.",
		"Ein zugeklebter Rauchmelder schlägt keinen Alarm. Das darf nie sein: Der Melder rettet im Ernstfall Leben.",
		[{"pos": Vector3(0.0, 0.0, -1), "label": "Klebeband", "text": "Zwei Streifen Klebeband über den Rauchöffnungen. Da kommt kein Rauch mehr rein."},
		 {"pos": Vector3(0.6, 0.12, -1), "label": "Lämpchen", "text": "Das Lämpchen leuchtet noch. Aber durch das Klebeband kommt kein Rauch an den Sensor."}],
		func() -> Node3D: return _melder_node(true), _fix_melder)

	# --- Gefahr: Kartons vor dem Notausgang im Flur
	var ex_door := make_door("flucht", Vector3(HX - 0.08, 0, 4.6), W, 1.0, "")
	place("schild_notausgang", Vector3(HX, 2.5, 4.6), W, "wall", "", 1.2, null, false)
	var blk := place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.36), E, "floor", "Untersuchen")
	var blk2 := place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.84), E, "floor", "", 1.0, null, true)
	_blk = [blk, blk2, place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.36), E, "top", "", 1.0, blk, false),
		place("moebel_kartons_stapel", Vector3(HX - 0.75, 0, 4.84), E, "top", "", 1.0, blk2, false)]
	_register(blk, "hazard", "flucht", "Vor dem Notausgang türmen sich Kartons.",
		"Fluchtwege und Notausgänge müssen immer frei sein. Wer flüchten muss, darf nicht über Kartons klettern.",
		[{"pos": Vector3(0, 0.6, -1), "label": "Kartons", "text": "Bis zur Brust gestapelt. Viel zu schwer, um sie im Notfall wegzuräumen."},
		 {"pos": Vector3(0, 0.2, 1), "label": "Dahinter", "text": "Direkt dahinter ist die grüne Notausgangstür. Da kommt keiner durch!"}],
		func() -> Node3D: return _stack("moebel_kartons_stapel", 2), _fix_flucht)
	ex_door.interacted.connect(func(_p: Node) -> void: pass)

	# --- Harmloses
	var plan := place("schild_fluchtplan", Vector3(-HX, 1.5, -1.9), E, "wall", "Untersuchen", 1.3)
	_register(plan, "safe", "plan", "Ein Fluchtplan hängt an der Wand.", "Der Fluchtplan hängt gut sichtbar und zeigt die Fluchtwege. Das ist genau richtig.",
		[{"pos": Vector3(0, 0.1, -1), "label": "Roter Punkt", "text": "Sie sind hier: Büro Vertrieb."},
		 {"pos": Vector3(0.7, -0.4, -1), "label": "Grüne Pfeile", "text": "Sie zeigen den Weg zu beiden Notausgängen."}])
	var rm2 := place("moebel_rauchmelder", Vector3(3.0, H, -0.9), S, "ceiling", "Untersuchen", 1.5)
	_register(rm2, "safe", "melder_ok", "Ein Rauchmelder an der Decke. Das Lämpchen blinkt.", "Der Rauchmelder ist frei und funktionsbereit. Alles in Ordnung.",
		[{"pos": Vector3(0.0, 0.0, -1), "label": "Öffnungen", "text": "Die Rauchöffnungen sind frei, nichts klebt drauf."},
		 {"pos": Vector3(0.6, 0.12, -1), "label": "Lämpchen", "text": "Blinkt kurz alle paar Sekunden: Der Melder ist bereit."}],
		func() -> Node3D: return _melder_node(false))
	var fl := place("item_feuerloescher_abc", Vector3(HX, 0.8, -4.0), W, "wall", "Untersuchen")
	place("schild_loescher", Vector3(HX, 1.6, -4.0), W, "wall", "", 1.0, null, false)
	_register(fl, "safe", "loescher_ok", "Ein Feuerlöscher hängt an der Wand. Davor ist alles frei.", "Der Löscher ist gut sichtbar und frei zugänglich. Perfekt.",
		[{"pos": Vector3(0, 0.0, -1), "label": "Prüfplakette", "text": "Nächste Prüfung: 06/2027. Noch gültig."},
		 {"pos": Vector3(0, 0.85, -1), "label": "Sicherung", "text": "Die Plombe ist dran. Der Löscher wurde nicht benutzt."}])
	var ls := place("moebel_akku_ladeschrank", Vector3(HX, 0, -5.4), W, "wall_floor", "Untersuchen")
	var lss := _wall_socket(Vector3(HX, 0.3, -4.75), W)
	cable([Vector3(HX - 0.3, 0.2, -5.1), Vector3(HX - 0.04, FL + 0.1, -5.0), Vector3(HX - 0.03, FL, -4.85), lss])
	_register(ls, "safe", "ladeschrank", "Ein Schrank mit der Aufschrift Akku-Ladeschrank.", "Das ist ein feuerhemmender Ladeschrank. Hier dürfen Akkus geladen werden.",
		[{"pos": Vector3(0, 0.7, -1), "label": "Aufschrift", "text": "Akku-Ladeschrank, feuerhemmend."},
		 {"pos": Vector3(0, -0.2, -1), "label": "Tür", "text": "Dicke Stahltür. Drinnen laden Akkus in eigenen Fächern."}])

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
	_update_hints()
	if OS.get_environment("LNA_DEBUG").begins_with("m2:inspect"):
		_debug_inspect()


## Wandsteckdose 30 cm über dem Boden. Gibt den Punkt zurück, an dem ein Stecker steckt.
func _wall_socket(p: Vector3, facing: Vector3) -> Vector3:
	place("moebel_wandsteckdose", p, facing, "wall", "", 1.0, null, false)
	return p + facing * 0.03


## hs: Lupen-Punkte für die 3D-Nahansicht. model: null (Modell des Körpers) oder Callable, das ein Node3D baut.
## fix: Callable(next) zum Selbst-Beheben nach dem Melden (meist ein drag), ruft am Ende next auf.
func _register(body: Interactable, kind: String, id: String, desc: String, expl: String, hs: Array = [], model: Variant = null, fix: Callable = Callable()) -> void:
	items[id] = {"kind": kind, "desc": desc, "expl": expl, "done": false, "body": body, "hs": hs, "model": model, "fix": fix}
	body.interacted.connect(func(_p: Node) -> void: _inspect(id))


func _inspect(id: String) -> void:
	var it: Dictionary = items[id]
	if _busy > 0:
		return
	if it["done"]:
		if it.get("fixing", false):
			(it["fix"] as Callable).call(it["next"])  # Hand-Bewegung fortsetzen
		return
	var body: Interactable = it["body"]
	var model: Variant = null
	if it["model"] is Callable:
		model = (it["model"] as Callable).call()
	elif body.has_meta("model"):
		model = str(body.get_meta("model"))
	else:
		model = _stack("moebel_kartons_stapel", 1)
	inspect(model, "Du schaust genau hin", str(it["desc"]), it["hs"], ASK, func(a: int) -> void:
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
			toast("Hmm. Schau noch einmal ganz genau hin ...", 3.0), true)


func _hit(id: String) -> void:
	var it: Dictionary = items[id]
	it["done"] = true
	var b: Interactable = it["body"]
	b.prompt_text = ""
	found += 1
	_since_find = 0.0
	_hint_shown = false
	rename_task(0, "Brandgefahren melden: %d von %d" % [found, TOTAL])
	_update_hints()
	Sfx.play("success")
	var fix: Callable = it["fix"]
	var after := func() -> void:
		_mark(_blk[2] if id == "flucht" else (_kart[1] if id == "verdeckt" else b))
		if found >= TOTAL:
			task_done(0)
			if strikes == 0:
				earn("detektiv")
			say("Löschi", ["Das war die zehnte. Du hast alle Gefahren gefunden!"], func() -> void:
				finish(true, "Mission 2 bestanden", ["Du hast alle zehn Brandgefahren im Büro gefunden.",
					"Fehlalarme: %d" % strikes, "Merke: Hinschauen lohnt sich. Die meisten Brände entstehen durch Kleinigkeiten."]))
		elif fix.is_valid():
			toast("Behoben! Noch %d zu finden." % (TOTAL - found), 3.0)
	if fix.is_valid():
		say("Löschi", ["Gefahr erkannt! %s" % it["expl"], "Das kannst du gleich selbst beheben. Pack mit der Maus an!"], func() -> void: fix.call(after))
	else:
		var rest := "Noch %d zu finden." % (TOTAL - found) if found < TOTAL else "Ich gebe es gleich an den Hausmeister weiter."
		say("Löschi", ["Gefahr erkannt! %s" % it["expl"], rest], after)


## Rotes Ausrufezeichen über einer gemeldeten Gefahr.
func _mark(b: Node3D) -> void:
	if not is_instance_valid(b):
		return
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
	m.position = Vector3(a.get_center().x, minf(a.end.y + 0.3, H - 0.15), a.get_center().z)
	add_child(m)


## Tipp für die erste noch nicht gefundene Gefahr (Taste H, im leichten Modus automatisch).
func _update_hints() -> void:
	for id: String in HINTS:
		if not items.has(id) or not items[id]["done"]:
			set_hints([str(HINTS[id])])
			return
	set_hints([""])


# ---------------------------------------------------------------- Selbst beheben (drag)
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


func _fix_keil(next: Callable) -> void:
	var it: Dictionary = items["keil"]
	it["next"] = next
	if not it.has("base"):
		it["base"] = [_keil.position, _keil.rotation.y]
	var p0: Vector3 = it["base"][0]
	var r0: float = it["base"][1]
	_fix_drag("keil", "Keil unter der Tür herausziehen", Vector2.DOWN, func(t: float) -> void:
		_keil.position = p0 + Vector3(0, 0, -0.7 * t)
		_keil.rotation.y = r0 + t * 0.6, func() -> void:
		door_open(_door_leaf, false)
		toast("Rums! Die Brandschutztür fällt von selbst zu. Genau so soll es sein.", 3.5)
		next.call(), 260.0)


func _fix_melder(next: Callable) -> void:
	var it: Dictionary = items["melder"]
	it["next"] = next
	if not it.has("base"):
		var ys: Array = []
		for tp: MeshInstance3D in _tapes:
			ys.append(tp.position.y)
		it["base"] = ys
	var y0: Array = it["base"]
	_fix_drag("melder", "Klebeband vom Rauchmelder abziehen", Vector2.DOWN, func(t: float) -> void:
		for k in _tapes.size():
			var tp: MeshInstance3D = _tapes[k]
			if is_instance_valid(tp):
				tp.position.y = float(y0[k]) - t * 0.35 * (1.0 + k * 0.4)
				tp.rotation.x = t * (0.9 if k == 0 else -0.7)
				tp.scale = Vector3.ONE * (1.0 - t * 0.5), func() -> void:
		for tp: MeshInstance3D in _tapes:
			if is_instance_valid(tp):
				tp.queue_free()
		_tapes.clear()
		Sfx.play("pickup")
		toast("Das Klebeband ist ab. Der Rauchmelder kann wieder Alarm schlagen.", 3.5)
		next.call(), 280.0)


func _fix_dose(next: Callable) -> void:
	items["dose"]["next"] = next
	_fix_drag("dose", "Stecker der zweiten Leiste herausziehen", Vector2.UP, func(t: float) -> void:
		_dose_cable.position = Vector3(0, t * 0.18, t * 0.12), func() -> void:
		_dose_cable.visible = false
		Sfx.play("pickup")
		toast("Ausgesteckt. Die zweite Leiste kommt weg, der Wasserkocher bekommt eine eigene Wandsteckdose.", 4.0)
		next.call(), 240.0)


func _fix_kart(next: Callable) -> void:
	var it: Dictionary = items["verdeckt"]
	it["next"] = next
	if not it.has("base"):
		var ps: Array = []
		for n: Node3D in _kart:
			ps.append(n.position)
		it["base"] = ps
	var p0: Array = it["base"]
	_fix_drag("verdeckt", "Kartons vom Feuerlöscher wegschieben", Vector2.RIGHT, func(t: float) -> void:
		for k in _kart.size():
			(_kart[k] as Node3D).position = (p0[k] as Vector3) + Vector3(1.3 * t, 0, 0), func() -> void:
		toast("Frei! Jetzt kommt man sofort an den Feuerlöscher.", 3.0)
		next.call(), 300.0)


func _fix_flucht(next: Callable) -> void:
	# Die beiden Stapel wandern an die Flurwand neben dem Notausgang, der Weg zur Tür wird frei
	var it: Dictionary = items["flucht"]
	it["next"] = next
	if not it.has("base"):
		var ps: Array = []
		for n: Node3D in _blk:
			ps.append(n.position)
		it["base"] = ps
	var p0: Array = it["base"]
	var sz := combined_aabb(_blk[0], self).size
	var tz := HZ - sz.z / 2.0 - 0.06
	var tx := [HX - 1.6, HX - 1.6 - sz.x - 0.08]
	_fix_drag("flucht", "Kartons vom Notausgang wegschieben", Vector2.LEFT, func(t: float) -> void:
		for k in _blk.size():
			var a: Vector3 = p0[k]
			var b := Vector3(float(tx[k % 2]), a.y, tz)
			(_blk[k] as Node3D).position = a.lerp(b, t), func() -> void:
		toast("Der Notausgang ist wieder frei. Die Kartons holt gleich jemand ab.", 3.5)
		next.call(), 320.0)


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


## n Modelle übereinander gestapelt.
func _stack(model: String, n: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)  # combined_aabb braucht den Baum
	var y := 0.0
	for k in n:
		var m := load_model(model)
		root.add_child(m)
		var a := combined_aabb(m, root)
		m.position = Vector3(-a.get_center().x, y - a.position.y, -a.get_center().z)
		y += a.size.y
	remove_child(root)
	return root


## Rauchmelder, so gedreht, dass die Unterseite (mit den Öffnungen) nach vorne zeigt.
func _melder_node(taped: bool) -> Node3D:
	var outer := Node3D.new()
	add_child(outer)  # combined_aabb braucht den Baum
	var root := Node3D.new()
	outer.add_child(root)
	var m := load_model("moebel_rauchmelder")
	root.add_child(m)
	var a := combined_aabb(m, root)
	m.position -= a.get_center()
	a = combined_aabb(m, root)
	if taped:
		var tm := StandardMaterial3D.new()
		tm.albedo_color = Color("ffd23f")
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for k in 2:
			var t := _box(Vector3(a.size.x * 1.05, a.size.y * 0.12, a.size.x * 0.2), Vector3(0, a.position.y - a.size.y * 0.04 - k * 0.002, 0), tm, root)
			t.rotation.y = PI / 4 if k == 0 else -PI / 4
	root.rotation.x = PI / 2.0
	remove_child(outer)
	return outer


func _heiz_node() -> Node3D:
	var root := Node3D.new()
	add_child(root)  # combined_aabb braucht den Baum
	var h := load_model("moebel_heizluefter")
	root.add_child(h)
	var a := combined_aabb(h, root)
	h.position = Vector3(-a.get_center().x, -a.position.y, -a.get_center().z)
	var p := load_model("moebel_papierstapel")
	p.scale = Vector3.ONE * 1.3
	root.add_child(p)
	var b := combined_aabb(p, root)
	p.position = Vector3(a.size.x / 2.0 + 0.03 - b.position.x, -b.position.y, -b.get_center().z)
	remove_child(root)
	return root


func _kabel_node() -> Node3D:
	var root := Node3D.new()
	add_child(root)  # combined_aabb braucht den Baum
	var iso := pixel_material("dunkel")
	var cu := StandardMaterial3D.new()
	cu.albedo_color = Color("e08a1e")
	cu.emission_enabled = true
	cu.emission = Color("e08a1e") * 0.4
	_box(Vector3(0.4, 0.07, 0.07), Vector3(-0.28, 0, 0), iso, root)
	_box(Vector3(0.4, 0.07, 0.07), Vector3(0.28, 0, 0), iso, root)
	# Ausgefranste Enden der Isolierung und blanke Kupferdrähte
	for side: float in [-1.0, 1.0]:
		var fr := _box(Vector3(0.03, 0.06, 0.08), Vector3(side * 0.075, 0.004, 0), iso, root)
		fr.rotation.z = side * 0.25
	for k in 3:
		var w := _box(Vector3(0.17, 0.018, 0.018), Vector3(0, -0.02 + k * 0.02, -0.02 + k * 0.02), cu, root)
		w.rotation.y = 0.25 - k * 0.25
		w.rotation.z = 0.12 - k * 0.12
	# Schuhabdruck auf der Isolierung
	_box(Vector3(0.14, 0.006, 0.06), Vector3(0.3, 0.036, 0), pixel_material("beton"), root)
	remove_child(root)
	return root


## Zwei Steckdosenleisten: vorne die an der Wand, dahinter die zweite, deren Stecker in der ersten steckt.
func _dose_node() -> Node3D:
	var root := Node3D.new()
	add_child(root)  # combined_aabb braucht den Baum
	var dark := pixel_material("dunkel")
	var a := load_model("moebel_mehrfachstecker")
	root.add_child(a)
	var aa := combined_aabb(a, root)
	var l := aa.size.x
	var w := aa.size.z
	a.position = Vector3(-aa.get_center().x, -aa.position.y, -aa.get_center().z - 1.5 * w)
	var b := load_model("moebel_mehrfachstecker")
	root.add_child(b)
	b.position = Vector3(-aa.get_center().x + 0.5 * l - 0.25 * l, -aa.position.y, -aa.get_center().z + 1.5 * w)
	var hy := aa.size.y
	# Stecker der zweiten Leiste steckt in der ersten, Kabel läuft nach hinten
	_box(Vector3(w * 0.5, hy * 0.9, w * 0.5), Vector3(-0.25 * l, hy * 1.4, -1.5 * w), dark, root)
	_box(Vector3(w * 0.14, w * 0.14, 3.0 * w), Vector3(-0.25 * l, w * 0.07, 0), dark, root)
	# In der zweiten Leiste stecken vier Stecker (Kaffeemaschine, Wasserkocher, Ventilator, Ladekabel)
	for k in 4:
		var px := -0.25 * l + l * (0.2 + 0.18 * k)
		_box(Vector3(w * 0.45, hy * 0.9, w * 0.45), Vector3(px, hy * 1.4, 1.5 * w), pixel_material("hell" if k == 3 else "dunkel"), root)
		_box(Vector3(w * 0.12, w * 0.12, w * 1.2), Vector3(px, hy * 1.4, 1.5 * w + w * 0.8), dark, root)
	remove_child(root)
	return root


## Kartonstapel, dahinter (auf der Rückseite) der Feuerlöscher.
func _kart_node() -> Node3D:
	var root := _stack("moebel_kartons_stapel", 2)
	add_child(root)
	var a := combined_aabb(root, root)
	var fl := load_model("item_feuerloescher_abc")
	root.add_child(fl)
	var b := combined_aabb(fl, root)
	fl.position = Vector3(-b.get_center().x, a.size.y * 0.35 - b.position.y, a.end.z + 0.05 - b.position.z)
	remove_child(root)
	return root


func _lader_node() -> Node3D:
	var root := Node3D.new()
	add_child(root)  # combined_aabb braucht den Baum
	var p := load_model("moebel_papierstapel")
	root.add_child(p)
	var a := combined_aabb(p, root)
	p.position = Vector3(-a.get_center().x, -a.position.y, -a.get_center().z)
	var l := load_model("item_steckernetzteil")
	l.scale = Vector3.ONE * 1.6
	root.add_child(l)
	var b := combined_aabb(l, root)
	l.position = Vector3(-b.get_center().x, a.size.y - b.position.y, -b.get_center().z)
	remove_child(root)
	return root


func _korb_node() -> Node3D:
	var root := Node3D.new()
	add_child(root)  # combined_aabb braucht den Baum
	var k := load_model("moebel_papierkorb")
	root.add_child(k)
	var a := combined_aabb(k, root)
	k.position = Vector3(-a.get_center().x, -a.position.y, -a.get_center().z)
	var top := a.size.y
	for m: String in ["moebel_papierstapel", "item_akku_beschaedigt"]:
		var n := load_model(m)
		root.add_child(n)
		var b := combined_aabb(n, root)
		var s := minf(1.0, a.size.x * 0.75 / maxf(0.01, maxf(b.size.x, b.size.z)))
		n.scale = Vector3.ONE * s
		b = combined_aabb(n, root)
		n.position = Vector3(-b.get_center().x, top - b.position.y - (a.size.y * 0.25 if m == "moebel_papierstapel" else 0.0), -b.get_center().z)
		top = combined_aabb(n, root).end.y
	remove_child(root)
	return root


func _process(delta: float) -> void:
	super._process(delta)
	if not running or finished:
		return
	_since_find += delta
	if _since_find > 75.0 and not _hint_shown:
		_hint_shown = true
		toast("Nicht weitergekommen? Drück H für einen Tipp von Löschi.", 6.0)


func _debug_auto() -> void:
	for id: String in ["keil", "drucker", "heiz", "dose", "kabel", "powerbank", "lader", "lader_ok", "verdeckt", "akku", "melder", "melder_ok", "plan", "loescher_ok", "ladeschrank", "flucht"]:
		if finished:
			return
		_dbg_answer = 0 if items[id]["kind"] == "hazard" else 1
		_inspect(id)
		if id == "flucht":
			# Test: Loslassen mitten in der Bewegung, dann mit E weitermachen
			while not _drag_apply.is_valid():
				await get_tree().create_timer(0.05).timeout
			await get_tree().create_timer(0.15).timeout
			_drag_end()
			print("M2 cancel t=%.2f prompt='%s'" % [float(items[id].get("t", 0.0)), (items[id]["body"] as Interactable).prompt_text])
			await get_tree().create_timer(0.5).timeout
			_inspect(id)
		for k in 3:
			await get_tree().create_timer(0.2).timeout
			while _busy > 0 or hud.is_dialog_open() or _drag_apply.is_valid():
				await get_tree().create_timer(0.1).timeout
	audit_late("m2_fixed")
	print("M2 found=%d tapes=%d door=%.2f dose_unplugged=%s" % [found, _tapes.size(), _door_leaf.rotation.y, not _dose_cable.visible])


## Testhilfe: LNA_DEBUG=m2:inspect (Rauchmelder) oder m2:inspect:<id> öffnet die Nahansicht.
func _debug_inspect() -> void:
	await get_tree().create_timer(1.0).timeout
	for k in 12:
		if hud.is_dialog_open():
			hud._advance()
		await get_tree().create_timer(0.1).timeout
	var parts := OS.get_environment("LNA_DEBUG").split(":")
	_inspect(parts[2] if parts.size() > 2 else "melder")
