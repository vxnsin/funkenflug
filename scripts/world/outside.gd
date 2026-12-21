extends WorldBuilder
## Außenbereich: Firmengelände der BrandNeu Versand GmbH mit Straße, Nachbarschaft und Feuerwache.
## Draußen gibt es eine Brandschutz-Rallye (7 Stationen mit Fragen) und 10 versteckte Löschi-Abzeichen.

const S := Vector3(0, 0, 1)
const N := Vector3(0, 0, -1)
const W := Vector3(-1, 0, 0)
const E := Vector3(1, 0, 0)

## Rallye-Stationen: wer spricht, was erzählt wird, Frage, Antworten, richtige Antwort.
const STATIONS := {
	"feuerwehr": {
		"who": "Feuerwehrmann Paul",
		"intro": ["Hey, schön dich zu sehen! Ich bin Paul von der Feuerwache.", "Wir sind in wenigen Minuten da, wenn es brennt. Aber nur, wenn uns jemand ruft!"],
		"q": "Es brennt! Welche Nummer rufst du?",
		"a": ["110", "112", "115"], "ok": 1,
		"yes": "Genau, die 112! Sag dann ruhig: Wo ist es? Was ist passiert? Wie viele Verletzte? Und dann warte auf Rückfragen.",
		"no": "Hmm, das ist nicht die Feuerwehr. Überleg noch mal!",
		"after": ["Weißt du noch? Bei Feuer immer die 112. Die Nummer funktioniert sogar ohne Guthaben!"],
	},
	"zufahrt": {
		"who": "Falschparker",
		"intro": ["Oh nein! Dieses Auto steht mitten in der Feuerwehrzufahrt.", "Wenn es jetzt brennt, kommt das Löschfahrzeug hier nicht raus."],
		"q": "Was machst du?",
		"a": ["Egal, brennt ja gerade nicht", "Selbst wegschieben", "Bescheid geben, damit es weggefahren wird"], "ok": 2,
		"yes": "Super! Der Fahrer wurde gefunden und fährt das Auto weg. Feuerwehrzufahrten müssen immer frei bleiben.",
		"no": "Lieber nicht. Ein Feuer wartet nicht, bis man umgeparkt hat. Und schieben ist zu gefährlich. Probier es noch mal!",
		"after": ["Die Zufahrt ist frei. So muss das sein!"],
	},
	"grill": {
		"who": "Nachbar Herr Brösel",
		"intro": ["Hilfe! Ich wollte nur Würstchen grillen, und jetzt brennt das Fett im Grill lichterloh!", "Ich hab hier einen Eimer Wasser, soll ich den drüberkippen?"],
		"q": "Was hilft beim brennenden Fett im Grill?",
		"a": ["Deckel drauf und Luft wegnehmen", "Eimer Wasser drüberkippen", "Kräftig reinpusten"], "ok": 0,
		"yes": "Puh, danke! Deckel drauf, und schon geht das Feuer aus. Wasser auf brennendes Fett gibt eine riesige Stichflamme!",
		"no": "Oh oh, das macht es noch schlimmer! Denk ans Branddreieck: Was braucht das Feuer zum Brennen?",
		"after": ["Die Würstchen sind gerettet! Und ich weiß jetzt: niemals Wasser auf brennendes Fett."],
	},
	"kiosk": {
		"who": "Kioskbesitzerin Frau Lind",
		"intro": ["Hallo! Ich hab gerade neue Rauchmelder für zu Hause bekommen.", "Aber wo hänge ich die am besten hin?"],
		"q": "Wo gehört ein Rauchmelder hin?",
		"a": ["Auf den Boden neben das Bett", "Oben an die Decke, mitten im Raum", "In den Kleiderschrank"], "ok": 1,
		"yes": "Danke! Rauch steigt nach oben, also gehört der Melder an die Decke. Am besten in jedes Schlafzimmer und in den Flur.",
		"no": "Hm, da würde er den Rauch erst sehr spät bemerken. Wohin zieht Rauch denn?",
		"after": ["Meine Rauchmelder hängen jetzt alle an der Decke. Einmal im Jahr teste ich sie mit dem Knopf!"],
	},
	"roller": {
		"who": "Ben",
		"intro": ["Äh... mein E-Roller qualmt! Der Akku ist ganz heiß geworden.", "Soll ich ihn mal schütteln oder einfach weiter aufladen?"],
		"q": "Ein Akku wird heiß und qualmt. Was ist richtig?",
		"a": ["Weiter aufladen", "Anfassen und schütteln", "Abstand halten und Hilfe holen"], "ok": 2,
		"yes": "Okay, ich gehe weg und hole Hilfe. Ein kaputter Akku kann plötzlich brennen oder sogar knallen.",
		"no": "Das klingt gefährlich! Ein heißer Akku kann jeden Moment Feuer fangen. Was wäre sicherer?",
		"after": ["Die Feuerwehr hat sich den Roller angeschaut. Mir geht's gut, weil ich Abstand gehalten habe!"],
	},
	"sammelplatz": {
		"who": "Sammelplatz",
		"intro": ["Das grüne Schild zeigt den Sammelplatz der Firma."],
		"q": "Warum treffen sich bei Alarm alle am Sammelplatz?",
		"a": ["Damit gezählt wird, ob alle draußen sind", "Zum gemeinsamen Picknick", "Weil man dort parken darf"], "ok": 0,
		"yes": "Richtig! Am Sammelplatz wird durchgezählt. So weiß die Feuerwehr, ob noch jemand im Gebäude ist.",
		"no": "Nicht ganz. Überleg mal, was die Feuerwehr unbedingt wissen muss.",
		"after": ["Hier treffen sich alle bei einer Räumung. Dort wird durchgezählt, damit niemand vergessen wird."],
	},
	"hydrant": {
		"who": "Überflurhydrant",
		"intro": ["Das ist ein Überflurhydrant. Hier schließt die Feuerwehr ihre Schläuche an und bekommt Löschwasser."],
		"q": "Darf man ein Auto direkt vor den Hydranten stellen?",
		"a": ["Ja, für fünf Minuten", "Nein, er muss immer frei bleiben", "Nur nachts"], "ok": 1,
		"yes": "Stimmt! Hydranten müssen immer frei zugänglich sein. Im Notfall zählt jede Sekunde.",
		"no": "Lieber nicht. Was, wenn genau dann die Feuerwehr kommt?",
		"after": ["Hydranten müssen für die Feuerwehr immer frei zugänglich sein. Nicht zuparken, nichts davorstellen!"],
	},
}
const STATION_ORDER := ["feuerwehr", "zufahrt", "grill", "kiosk", "roller", "sammelplatz", "hydrant"]
const SideQuests := preload("res://scripts/world/outside_side_quests.gd")

## Verstecke der Löschi-Abzeichen
const BADGES := [
	Vector3(4.6, 0.0, 40.0), Vector3(50.0, 0.0, 42.5), Vector3(-52.0, 0.0, -52.0), Vector3(52.0, 0.0, -50.0),
	Vector3(-50.0, 0.0, 20.6), Vector3(46.8, 0.0, 6.0), Vector3(-26.5, 0.0, -37.0), Vector3(8.0, 0.0, 55.0),
	Vector3(-55.0, 0.0, 32.0), Vector3(20.0, 0.0, -42.0),
]

var player: Player
var hud: Hud
var _t := 0.0
var _cars: Array[Dictionary] = []
var _trees: Array[Node3D] = []
var _go_busy := false
var _tablet: TabletOS
var _targets := {}            # Station-id -> Interactable
var _markers := {}            # Station-id -> QuestMarker
var _badge_nodes := {}        # "i" -> Sprite3D
var _after_dialog := Callable()
var _grill_fire: Node3D
var _roller_smoke: Node3D
var _parker: Node3D
var _lbl_rallye: Label
var _lbl_badges: Label
var _free_rects: Array[Rect2] = []   # dort wachsen keine Bäume (Wege, Gebäude)
var _side: Node                      # Nebenaufträge (outside_side_quests.gd)
var _lbl_side: Label
var _traffic_paused := false


func _ready() -> void:
	set_outdoor_environment()
	_build_ground()
	_build_company()
	_build_street()
	_build_neighbourhood()
	_build_rallye()
	_side = SideQuests.new()
	add_child(_side)
	_side.build(self)
	_side.set_after = func(c: Callable) -> void: _after_dialog = c
	_side.set_traffic = _set_traffic
	_side.on_change = _update_ui
	_build_paths()
	_build_nature()
	_spawn_player()
	_side.bind(player, hud)
	_build_ui()
	_build_badges()
	Sfx.play_music("theme_lobby", 1.5)
	var dbg := OS.get_environment("LNA_DEBUG")
	if dbg.begins_with("cam:"):
		var q := dbg.substr(4).split(",")
		var c2 := Camera3D.new()
		c2.fov = 75.0
		c2.far = 400.0
		add_child(c2)
		c2.position = Vector3(float(q[0]), float(q[1]), float(q[2]))
		c2.look_at(Vector3(float(q[3]), float(q[4]), float(q[5])))
		c2.make_current()
		if OS.get_environment("LNA_HUD") == "":
			hud.visible = false
	if dbg == "top":
		var cam := Camera3D.new()
		add_child(cam)
		cam.position = Vector3(10, 38, 62)
		cam.look_at(Vector3(-4, 0, 8))
		cam.far = 400.0
		cam.make_current()
	if dbg == "rallye":
		_debug_rallye()
	if dbg == "side":
		_side.debug_run()
	if dbg == "foot":
		for n in get_children():
			if n is Interactable and n.has_meta("model"):
				var a := combined_aabb(n, self)
				print("FOOT %s x %.1f..%.1f z %.1f..%.1f h %.1f" % [n.get_meta("model"), a.position.x, a.end.x, a.position.z, a.end.z, a.end.y])
		get_tree().quit()
	if Game.outside_done.size() < STATIONS.size():
		hud.notify("flame", "Brandschutz-Rallye", "Folge den Ausrufezeichen! %d von %d Stationen geschafft." % [Game.outside_done.size(), STATIONS.size()], 7.0)
	hud.toast("Zurück in die Lobby kommst du durch die Eingangstür der Firma.", 6.0)
	audit_if_requested()


func _build_ground() -> void:
	solid_box(Vector3(220, 0.4, 220), Vector3(0, -0.2, 0), pixel_material("gras", 1.0))
	solid_box(Vector3(88, 0.04, 14), Vector3(4, 0.02, 9), pixel_material("pflaster", 1.0), false)     # Vorplatz
	solid_box(Vector3(30, 0.04, 4.2), Vector3(31, 0.02, -0.15), pixel_material("beton", 1.0), false)   # Ladehof vor der Halle
	solid_box(Vector3(220, 0.06, 9), Vector3(0, 0.03, 26), pixel_material("asphalt", 0.5), false)      # Straße
	solid_box(Vector3(220, 0.08, 0.3), Vector3(0, 0.05, 26), _flat_col(Color("fcbf49")), false)
	solid_box(Vector3(220, 0.1, 2.5), Vector3(0, 0.05, 31.4), pixel_material("pflaster", 1.0), false)    # Gehweg
	solid_box(Vector3(220, 0.1, 2.5), Vector3(0, 0.05, 20.6), pixel_material("pflaster", 1.0), false)
	# Unsichtbare Außengrenze
	for pos: Vector3 in [Vector3(0, 2, -60), Vector3(0, 2, 60), Vector3(-60, 2, 0), Vector3(60, 2, 0)]:
		var wall := StaticBody3D.new()
		wall.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(120, 4, 1) if absf(pos.z) > 1 else Vector3(1, 4, 120)
		cs.shape = bs
		wall.add_child(cs)
		add_child(wall)


func _flat_col(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _build_company() -> void:
	prop("haus_buero_hq", Vector3(0, 0, -6), S, true)
	var fs := prop("prop_firmenschild_standfuss", Vector3(-7, 0, 5), S, true)
	var fa := combined_aabb(fs, self)
	var fl := label3d("BrandNeu\nVersand GmbH", Vector3(-7, fa.end.y * 0.66, fa.end.z + 0.02), S, 0.0062, 52, UiTheme.C_CREAM)
	fl.set_meta("audit_skip", true)
	# Eingang: unsichtbarer Auslöser vor der Tür
	var door := Interactable.new()
	door.position = Vector3(0, 1.0, 1.4)
	door.prompt_text = "Firma betreten (Lobby)"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 2.0, 0.5)
	cs.shape = bs
	door.add_child(cs)
	add_child(door)
	door.interacted.connect(func(_p: Node) -> void: _enter_company())
	prop("prop_flaggenmast", Vector3(8, 0, 3), S, true)
	prop("prop_fahrradstaender", Vector3(-12, 0, 4), S, true)
	place("prop_fahrrad", Vector3(-12.45, 0, 4.15), S, "floor", "", 1.0, null, false)
	place("prop_fahrrad", Vector3(-11.55, 0, 4.15), S, "floor", "", 1.0, null, false)
	prop("prop_bank_aussen", Vector3(10, 0, 4), S, true)
	prop("prop_muelltonne", Vector3(13, 0, -1), S, true)
	prop("prop_gelbe_tonne", Vector3(14, 0, -1), S, true)
	_targets["hydrant"] = prop("prop_ueberflurhydrant", Vector3(-5, 0, 6), S, true, "Überflurhydrant ansehen")
	# Sammelplatz
	_targets["sammelplatz"] = prop("prop_sammelplatz_schild", Vector3(-22, 0, 9), E, true, "Sammelplatz ansehen")
	solid_box(Vector3(8, 0.03, 8), Vector3(-24, 0.04, 9), pixel_material("kies", 1.0), false)
	# Lager und Tor
	prop("haus_lagerhalle", Vector3(31, 0, -12.6), S, true)
	prop("haus_garage", Vector3(12.5, 0, -5), S, true)
	_build_yard_fence()
	# Parkplatz mit Markierungen
	var colors := ["fahrzeug_auto_rot", "fahrzeug_auto_blau", "fahrzeug_auto_weiss", "fahrzeug_auto_gruen", "fahrzeug_transporter"]
	for i in 6:
		solid_box(Vector3(0.12, 0.02, 5.0), Vector3(11.9 + i * 4.2, 0.05, 11), _flat_col(Color("f1f1ec")), false)
	for i in 5:
		prop(colors[i], Vector3(14 + i * 4.2, 0, 11), S if i % 2 == 0 else N, true)
	prop("fahrzeug_lkw", Vector3(37, 0, 8.6), W, true)


## Zaun ums Firmengelände mit Tor zur Einfahrt, Einfahrt über den Gehweg bis zur Straße.
func _build_yard_fence() -> void:
	prop("prop_tor_firma", Vector3(40, 0, 17.4), S, true)
	solid_box(Vector3(6.2, 0.12, 5.0), Vector3(40, 0.06, 19.6), pixel_material("asphalt", 0.5), false)
	solid_box(Vector3(6.2, 0.05, 1.6), Vector3(40, 0.03, 16.4), pixel_material("asphalt", 0.5), false)
	_fence_line("prop_zaun_metall", Vector3(15.5, 0, 17.4), Vector3(36.8, 0, 17.4))
	_fence_line("prop_zaun_metall", Vector3(43.2, 0, 17.4), Vector3(48.2, 0, 17.4))
	_fence_line("prop_zaun_metall", Vector3(48.2, 0, 17.25), Vector3(48.2, 0, -24.0))
	for x: float in [36.4, 43.6]:
		prop("prop_poller", Vector3(x, 0, 21.0), S, true)


func _fence_line(model: String, a: Vector3, b: Vector3) -> void:
	var probe := load_model(model)
	add_child(probe)
	var w := maxf(0.5, combined_aabb(probe, self).size.x)
	probe.queue_free()
	var d := b - a
	var n := maxi(1, int(round(d.length() / w)))
	var dir := d.normalized()
	var facing := Vector3(-dir.z, 0, dir.x)
	for i in n:
		var p := a + dir * (w * (i + 0.5)) * (d.length() / (w * n))
		var f := prop(model, p, facing, true)
		f.scale.x = d.length() / (w * n)


## Gepflasterter Weg zwischen zwei Punkten (nur gerade in x- oder z-Richtung).
func _path(a: Vector2, b: Vector2, width: float = 1.8) -> void:
	var c := (a + b) / 2.0
	var sz := Vector2(absf(b.x - a.x) + width, absf(b.y - a.y) + width)
	solid_box(Vector3(sz.x, 0.05, sz.y), Vector3(c.x, 0.025, c.y), pixel_material("pflaster", 1.0), false)
	_free_rects.append(Rect2(c - sz / 2.0, sz).grow(1.2))


func _build_paths() -> void:
	# Wege vom Gehweg zu den Haustüren
	for x: float in [-45.0, -31.0, -17.0, -3.0, 11.0, 25.0, 36.0, 44.0]:
		_path(Vector2(x, 32.6), Vector2(x, 41.4), 1.5)
	# Schulweg: vom Vorplatz an der Firma vorbei zur Berufsschule und zum Hochhaus
	_path(Vector2(-14.5, 2.0), Vector2(-14.5, -24.0), 2.2)
	_path(Vector2(-38.0, -24.0), Vector2(-8.0, -24.0), 2.2)
	_path(Vector2(-8.0, -24.0), Vector2(-8.0, -26.6), 2.6)
	_path(Vector2(-38.0, -24.0), Vector2(-38.0, -26.8), 2.6)
	for p: Vector3 in [Vector3(-16.2, 0, -6.0), Vector3(-16.2, 0, -18.0), Vector3(-26.0, 0, -22.4), Vector3(-2.0, 0, -22.4)]:
		prop("prop_laterne", p, E if p.x < -15.0 and p.z > -20.0 else S, true)
	prop("prop_bank_aussen", Vector3(-22.0, 0, -22.6), S, true)
	prop("prop_bank_aussen", Vector3(-30.0, 0, -22.6), S, true)
	prop("prop_fahrradstaender", Vector3(-3.0, 0, -25.6), S, true)
	place("prop_fahrrad", Vector3(-3.45, 0, -25.45), S, "floor", "", 1.0, null, false)
	# Spielplatz hinter dem Hochhaus und Glascontainer am Kiosk
	prop("prop_sandkasten", Vector3(-26.0, 0, -46.0), S, true)
	prop("prop_bank_aussen", Vector3(-26.0, 0, -42.0), N, true)
	prop("prop_altglas_container", Vector3(-36.5, 0, 34.0), N, true)


func _build_street() -> void:
	for i in 4:
		var x := -24.0 + i * 18.0
		prop("prop_laterne", Vector3(x, 0, 20.2), S, true)
	prop("prop_verkehrsschild_stop", Vector3(-14, 0, 19.8), S, true)
	prop("haus_bushaltestelle", Vector3(14, 0, 33.2), N, true)
	prop("prop_litfasssaeule", Vector3(-8, 0, 20.2), S, true)
	prop("prop_ampel", Vector3(24, 0, 20.4), S, true)
	# Zebrastreifen vor der Firma
	for i in 6:
		solid_box(Vector3(0.6, 0.02, 7.6), Vector3(-2.75 + i * 1.1, 0.07, 26), _flat_col(Color("f1f1ec")), false)
	# Fahrende Autos (hin und her auf der Straße)
	# Rechtsverkehr: Richtung Osten (+x) fährt auf der südlichen Spur (z 28), Richtung Westen auf der nördlichen (z 24)
	var cars := [["fahrzeug_auto_gruen", -40.0, 6.0, 28.0], ["fahrzeug_krankenwagen", 30.0, -5.5, 24.0], ["fahrzeug_auto_blau", 10.0, 7.5, 28.0], ["fahrzeug_lkw", -20.0, -4.5, 24.0]]
	for c: Array in cars:
		var dir := E if c[2] > 0 else W
		var car := prop(c[0], Vector3(c[1], 0, c[3]), dir, false)
		_cars.append({"n": car, "v": c[2], "x": c[1]})


func _build_neighbourhood() -> void:
	var houses := ["haus_wohn_gelb", "haus_wohn_ziegel", "haus_wohn_blau", "haus_wohn_gruen", "haus_wohn_creme", "haus_flachdach_modern"]
	for i in houses.size():
		prop(houses[i], Vector3(-45 + i * 14.0, 0, 46), N, true)
	prop("haus_reihenhaus", Vector3(40, 0, 46), N, true)
	prop("haus_hochhaus", Vector3(-38, 0, -34), S, true)
	prop("haus_berufsschule", Vector3(-8, 0, -34), S, true)
	prop("haus_kiosk", Vector3(-30, 0, 33.5), N, true)
	prop("haus_feuerwache", Vector3(-48, 0, 8), E, true)
	# Hof vor der Feuerwache
	solid_box(Vector3(14, 0.04, 16), Vector3(-37, 0.025, 12), pixel_material("pflaster", 1.0), false)
	for z: float in [8.0, 16.0]:
		prop("fahrzeug_feuerwehr", Vector3(-37.5, 0, z), E, true, "Löschfahrzeug ansehen").interacted.connect(func(_p: Node) -> void:
			player.set_controls(false)
			hud.show_dialog("Löschfahrzeug", ["Im Löschfahrzeug sind Schläuche, Atemschutz, Leitern und ein großer Wassertank.", "Im Einsatz fährt es mit Blaulicht und Martinshorn. Dann heißt es: Platz machen und die Rettungsgasse bilden!"]))
	prop("prop_verkehrsschild_feuerwehr", Vector3(-28.4, 0, 19.4), S, true)
	for i in 3:
		prop("haus_gartenhaus", Vector3(-44 + i * 6.0, 0, 56), N, true)
	prop("prop_brunnen", Vector3(2, 0, 40), S, true)
	prop("natur_teich", Vector3(50, 0, 37), S, false)
	prop("prop_briefkasten", Vector3(-24, 0, 31.2), N, true)


## Rallye: Feuerwehrmann, Falschparker, Grill, Kiosk, E-Roller (Hydrant und Sammelplatz sind schon gebaut)
func _build_rallye() -> void:
	_build_board(Vector3(4.6, 0, 6.6))
	_targets["feuerwehr"] = place("figur_feuerwehr", Vector3(-35, 0, 12), E, "floor", "Mit Feuerwehrmann Paul sprechen")
	# Feuerwehrzufahrt mit roten Rändern und Schrift auf dem Boden
	for x: float in [-32.9, -28.5]:
		solid_box(Vector3(0.25, 0.02, 7.5), Vector3(x, 0.06, 16.2), _flat_col(Color("d62828")), false)
	var zl := Label3D.new()
	zl.text = "FEUERWEHR\nZUFAHRT"
	zl.font_size = 64
	zl.pixel_size = 0.012
	zl.modulate = Color("d62828")
	zl.outline_size = 0
	zl.position = Vector3(-30.7, 0.08, 14.2)
	zl.rotation = Vector3(-PI / 2, 0, 0)
	zl.set_meta("audit_skip", true)
	add_child(zl)
	_parker = prop("fahrzeug_auto_rot", Vector3(-30.7, 0, 17.6), S, true, "Falschparker ansehen")
	_targets["zufahrt"] = _parker
	if Game.outside_done.has("zufahrt"):
		_parker.position = Vector3(500, -50, 0)
		_parker.prompt_text = ""
	# Grillen im Garten
	var grill := place("prop_grill", Vector3(-41, 0, 55.0), S, "floor", "Grill ansehen")
	_targets["grill"] = place("figur_kollege", Vector3(-41.2, 0, 53.4), N, "floor", "Mit Herrn Brösel sprechen")
	grill.interacted.connect(func(_p: Node) -> void: _station("grill"))
	if not Game.outside_done.has("grill"):
		_grill_fire = Node3D.new()
		_grill_fire.position = Vector3(-41, 0.82, 55.0)
		add_child(_grill_fire)
		_grill_fire.add_child(PixelFire.flame(0.55))
		var sm := PixelFire.smoke(0.8)
		sm.position.y = 0.7
		_grill_fire.add_child(sm)
	# Kiosk
	_targets["kiosk"] = place("figur_kollegin", Vector3(-27.6, 0, 31.4), N, "floor", "Mit Frau Lind sprechen")
	# Bushaltestelle: E-Roller mit heißem Akku
	_targets["roller"] = place("figur_azubi", Vector3(17.6, 0, 31.6), N, "floor", "Mit Ben sprechen")
	place("prop_eroller", Vector3(19.0, 0, 31.8), E, "floor", "", 1.0, null, false)
	if not Game.outside_done.has("roller"):
		_roller_smoke = PixelFire.smoke(1.1)
		_roller_smoke.position = Vector3(19.0, 0.9, 31.8)
		add_child(_roller_smoke)
	for id: String in STATION_ORDER:
		var t: Interactable = _targets[id]
		t.interacted.connect(func(_p: Node) -> void: _station(id))
		if not Game.outside_done.has(id):
			_markers[id] = QuestMarker.attach(t)


func _build_board(p: Vector3) -> void:
	for dx: float in [-1.0, 1.0]:
		solid_box(Vector3(0.12, 2.1, 0.12), p + Vector3(dx, 1.05, 0), pixel_material("holz", 2.0))
	var board := solid_box(Vector3(2.4, 1.4, 0.1), p + Vector3(0, 1.55, 0.02), _flat_col(Color("2b2d42")))
	board.prompt_text = "Rallye-Tafel lesen"
	board.interacted.connect(func(_p: Node) -> void:
		player.set_controls(false)
		var left: Array = []
		for id: String in STATION_ORDER:
			if not Game.outside_done.has(id):
				left.append(STATIONS[id]["who"])
		var lines := ["Willkommen zur Brandschutz-Rallye! Draußen warten sieben Stationen auf dich. Lauf zu den Ausrufezeichen und beantworte die Fragen.",
			"Außerdem sind zehn goldene Löschi-Abzeichen versteckt. Schau auch mal in die Ecken!",
			"Freiwillige Nebenaufträge: Hausmeister Kowalski vor der Firma, eine Passantin an der Bushaltestelle und Fahrlehrer Herr Kaya an der Straße brauchen deine Hilfe."]
		if left.is_empty():
			lines.append("Du hast alle Stationen geschafft. Klasse!")
		else:
			lines.append("Noch offen: " + ", ".join(left) + ".")
		hud.show_dialog("Rallye-Tafel", lines))
	solid_box(Vector3(2.5, 0.28, 0.12), p + Vector3(0, 2.3, 0.03), _flat_col(Color("d62828")), false)
	sign_text("RALLYE", p + Vector3(0, 2.44, 0.1), S, 0.2, Color("fff3c4"))
	sign_text("Brandschutz-Rallye\n7 Stationen\n10 Abzeichen\nFolge den  !", p + Vector3(0, 1.58, 0.08), S, 0.2, Color("f1f1ec"))


func _build_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var kinds := ["natur_baum_laub", "natur_baum_birke", "natur_baum_tanne"]
	var keep_free: Array = [Vector3(-41, 0, 54), Vector3(50, 0, 37), Vector3(-30.7, 0, 14)]
	keep_free.append_array(BADGES)
	_free_rects.append(Rect2(-41, 1, 90, 16))       # Vorplatz und Parkplatz
	_free_rects.append(Rect2(14, -26, 36, 44))      # Firmenhof hinter dem Zaun
	_free_rects.append(Rect2(-56, -4, 26, 26))      # Feuerwache mit Hof
	for n in get_children():
		if n is Interactable and n.has_meta("model"):
			var a := combined_aabb(n, self)
			_free_rects.append(Rect2(a.position.x, a.position.z, a.size.x, a.size.z).grow(2.2))
	for i in 70:
		var p := Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		if absf(p.z - 26.0) < 8.0 or (absf(p.x) < 18.0 and p.z > -20.0 and p.z < 18.0) or (p.x < -30 and p.x > -56 and absf(p.z - 10.0) < 12.0):
			continue
		var blocked := false
		for k: Vector3 in keep_free:
			if Vector2(p.x - k.x, p.z - k.z).length() < 4.5:
				blocked = true
		for r: Rect2 in _free_rects:
			if r.has_point(Vector2(p.x, p.z)):
				blocked = true
		if blocked:
			continue
		var t := prop(kinds[rng.randi() % 3], p, S, false, "", rng.randf_range(0.9, 1.35))
		t.rotation.y = rng.randf() * TAU
		_trees.append(t)
	for x in range(-24, 25, 6):
		if absf(x) < 8 or x > 14 or x == -12:
			continue
		prop("natur_busch", Vector3(x, 0, -0.5), S, false)
	for i in 6:
		prop("natur_blumenbeet", Vector3(-9 + i * 3.6, 0, 3.6), S, false)
	for i in 8:
		prop("natur_hecke", Vector3(-14 + i * 4.0, 0, 18.8), S, true)
	for p: Vector3 in [Vector3(45.5, 0, 34), Vector3(54, 0, 40), Vector3(-53, 0, -49)]:
		prop("natur_felsen", p, S, true)


func _build_badges() -> void:
	var tex := PixelIcons.tex("star")
	for i in BADGES.size():
		if Game.badges.has(str(i)):
			continue
		var s := Sprite3D.new()
		s.texture = tex
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.pixel_size = 0.05
		s.modulate = Color("ffd23f")
		s.shaded = false
		s.position = BADGES[i] + Vector3(0, 0.9, 0)
		s.set_meta("audit_skip", true)
		add_child(s)
		var glow := PixelFire.glow(1.0)
		glow.modulate = Color(1.0, 0.85, 0.3, 0.55)
		s.add_child(glow)
		_badge_nodes[str(i)] = s


func _build_ui() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.09, 0.13, 0.85), UiTheme.C_ORANGE, 3, 8))
	p.position = Vector2(12, 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_child(PixelIcons.rect("flame", 22))
	h.add_child(UiTheme.label("Brandschutz-Rallye", 16, UiTheme.C_YELLOW))
	box.add_child(h)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 6)
	r1.add_child(PixelIcons.rect("check", 18))
	_lbl_rallye = UiTheme.label("", 14, UiTheme.C_WHITE)
	r1.add_child(_lbl_rallye)
	box.add_child(r1)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	r2.add_child(PixelIcons.rect("star", 18, Color("ffd23f")))
	_lbl_badges = UiTheme.label("", 14, UiTheme.C_WHITE)
	r2.add_child(_lbl_badges)
	box.add_child(r2)
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 6)
	r3.add_child(PixelIcons.rect("flame", 18))
	_lbl_side = UiTheme.label("", 14, UiTheme.C_WHITE)
	r3.add_child(_lbl_side)
	box.add_child(r3)
	_update_ui()


func _update_ui() -> void:
	_lbl_rallye.text = "Stationen: %d / %d" % [Game.outside_done.size(), STATIONS.size()]
	_lbl_badges.text = "Abzeichen: %d / %d" % [Game.badges.size(), BADGES.size()]
	_lbl_side.text = "Nebenaufträge: %d von %d" % [SideQuests.done_count(), SideQuests.IDS.size()]


## Normaler Verkehr anhalten und ausblenden (während der Rettungsgasse) oder wieder fahren lassen.
func _set_traffic(paused: bool) -> void:
	_traffic_paused = paused
	for c: Dictionary in _cars:
		(c["n"] as Node3D).visible = not paused


# ---------------------------------------------------------------- Stationen
func _station(id: String) -> void:
	var st: Dictionary = STATIONS[id]
	player.set_controls(false)
	if Game.outside_done.has(id):
		hud.show_dialog(st["who"], st["after"])
		return
	_after_dialog = func() -> void: _ask(id)
	hud.show_dialog(st["who"], st["intro"])


func _ask(id: String) -> void:
	var st: Dictionary = STATIONS[id]
	hud.choose_box(st["q"], st["a"], func(i: int) -> void:
		if i == int(st["ok"]):
			Sfx.play("success")
			_solve(id)
			hud.show_dialog(st["who"], [st["yes"]])
		else:
			Sfx.play("ui_error")
			_after_dialog = func() -> void: _ask(id)
			hud.show_dialog(st["who"], [st["no"]]))


func _on_dialog_done() -> void:
	if _after_dialog.is_valid():
		var f := _after_dialog
		_after_dialog = Callable()
		f.call()
		return
	player.set_controls(true)


func _solve(id: String) -> void:
	if Game.outside_done.has(id):
		return
	Game.outside_done[id] = true
	Game.save_game()
	if _markers.has(id):
		(_markers[id] as Node).queue_free()
		_markers.erase(id)
	match id:
		"zufahrt":
			_parker.prompt_text = ""
			var tw := create_tween()
			tw.tween_interval(2.5)
			tw.tween_property(_parker, "position:z", 24.2, 2.0).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_parker, "rotation:y", yaw_for(E), 0.8)
			tw.tween_property(_parker, "position:x", 70.0, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(_parker, "position", Vector3(500, -50, 0), 0.0)
		"grill":
			if _grill_fire != null:
				_grill_fire.queue_free()
				_grill_fire = null
				Sfx.play("extinguish_hiss")
		"roller":
			if _roller_smoke != null:
				var tw2 := create_tween()
				tw2.tween_property(_roller_smoke, "modulate:a", 0.0, 3.0)
				tw2.tween_callback(_roller_smoke.queue_free)
				_roller_smoke = null
	_update_ui()
	var n := Game.outside_done.size()
	if n >= STATIONS.size():
		Game.unlock("rallye")
		hud.notify("star", "Rallye-Champion!", "Du hast alle Stationen geschafft. Der Erfolg steht jetzt in deinem Brandschutz-Pass.", 8.0)
	else:
		hud.notify("check", "Station geschafft!", "%d von %d Stationen. Weiter so!" % [n, STATIONS.size()])


func _collect_badge(key: String) -> void:
	var s: Sprite3D = _badge_nodes[key]
	_badge_nodes.erase(key)
	Game.badges[key] = true
	Game.save_game()
	Sfx.play("pickup", 1.3)
	var tw := create_tween().set_parallel()
	tw.tween_property(s, "position:y", s.position.y + 1.2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(s.queue_free)
	_update_ui()
	if Game.badges.size() >= BADGES.size():
		Game.unlock("entdecker")
		hud.notify("star", "Stadtentdecker!", "Alle zehn Löschi-Abzeichen gefunden. Super aufgepasst!", 8.0)
	else:
		hud.toast("Löschi-Abzeichen gefunden! (%d / %d)" % [Game.badges.size(), BADGES.size()], 3.0)


func _debug_rallye() -> void:
	## Test: alle Stationen lösen und alle Abzeichen einsammeln, dann Ergebnis ausgeben.
	await get_tree().create_timer(1.0).timeout
	for id: String in STATION_ORDER:
		_solve(id)
	for k: String in _badge_nodes.keys():
		_collect_badge(k)
	await get_tree().create_timer(14.0).timeout
	print("RALLYE done=%d badges=%d rallye=%s entdecker=%s parker_x=%.0f" % [Game.outside_done.size(), Game.badges.size(),
		Game.achievements.has("rallye"), Game.achievements.has("entdecker"), _parker.position.x])
	get_tree().quit()


func _spawn_player() -> void:
	player = Player.new()
	add_child(player)
	player.position = Vector3(0, 0.05, 4.5)
	if Game.spawn_tag == "from_lobby":
		player.position = Vector3(0, 0.05, 3.2)
	Game.spawn_tag = ""
	hud = Hud.new()
	add_child(hud)
	player.target_changed.connect(func(t: Interactable) -> void:
		hud.set_prompt(t.prompt_text if t != null else ""))
	hud.dialog_finished.connect(_on_dialog_done)
	hud.pause_changed.connect(func(paused: bool) -> void:
		if not paused:
			player.set_controls(true))


func _input(event: InputEvent) -> void:
	## Tab: FireOS-Tablet nehmen (auch draußen)
	if event.is_action_pressed("tablet") and _tablet == null and not _go_busy and Game.intro_done \
			and not hud.is_dialog_open() and not get_tree().paused and player.controls_enabled:
		get_viewport().set_input_as_handled()
		_tablet = TabletOS.open(self, player, hud)
		_tablet.closed.connect(func() -> void: _tablet = null)


func _enter_company() -> void:
	if _go_busy:
		return
	_go_busy = true
	player.set_controls(false)
	Sfx.play("door_open")
	Game.spawn_tag = "from_outside"
	Game.goto_scene_with_loading(Game.LOBBY_SCENE)


func _process(delta: float) -> void:
	_t += delta
	for c: Dictionary in _cars:
		if _traffic_paused:
			break
		var n: Node3D = c["n"]
		n.position.x += float(c["v"]) * delta
		if absf(n.position.x) > 56.0:
			n.position.x = -sign(float(c["v"])) * 55.0
	for i in _trees.size():
		_trees[i].rotation.z = sin(_t * 0.9 + i) * 0.012
	var pp := player.global_position
	for k: String in _badge_nodes.keys():
		var s: Sprite3D = _badge_nodes[k]
		var base: Vector3 = BADGES[int(k)]
		s.position.y = base.y + 0.9 + sin(_t * 2.5 + int(k)) * 0.12
		s.rotation.y = _t * 2.0
		if Vector2(pp.x - base.x, pp.z - base.z).length() < 1.4:
			_collect_badge(k)
