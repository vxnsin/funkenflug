extends WorldBuilder
## Außenbereich: Firmengelände der BrandNeu Versand GmbH mit Straße, Nachbarschaft und Feuerwache.

const S := Vector3(0, 0, 1)
const N := Vector3(0, 0, -1)
const W := Vector3(-1, 0, 0)
const E := Vector3(1, 0, 0)

var player: Player
var hud: Hud
var _t := 0.0
var _cars: Array[Dictionary] = []
var _trees: Array[Node3D] = []
var _go_busy := false


func _ready() -> void:
	set_outdoor_environment()
	_build_ground()
	_build_company()
	_build_street()
	_build_neighbourhood()
	_build_nature()
	_spawn_player()
	Sfx.play_music("theme_lobby", 1.5)
	if OS.get_environment("LNA_DEBUG") == "top":
		var cam := Camera3D.new()
		add_child(cam)
		cam.position = Vector3(10, 38, 62)
		cam.look_at(Vector3(-4, 0, 8))
		cam.far = 400.0
		cam.make_current()
	hud.toast("Du bist draußen. Geh zurück zur Firma, um in die Lobby zu kommen.", 6.0)
	audit_if_requested()


func _build_ground() -> void:
	solid_box(Vector3(220, 0.4, 220), Vector3(0, -0.2, 0), pixel_material("gras", 1.0))
	solid_box(Vector3(80, 0.04, 14), Vector3(0, 0.02, 9), pixel_material("pflaster", 1.0), false)     # Vorplatz
	solid_box(Vector3(220, 0.06, 9), Vector3(0, 0.03, 26), pixel_material("asphalt", 0.5), false)      # Straße
	solid_box(Vector3(220, 0.08, 0.3), Vector3(0, 0.05, 26), _yellow(), false)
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


func _yellow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("fcbf49")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _build_company() -> void:
	var hq := prop("haus_buero_hq", Vector3(0, 0, -6), S, true)
	prop("prop_firmenschild_standfuss", Vector3(-7, 0, 5), S, true)
	label3d("BrandNeu Versand GmbH", Vector3(-7, 2.3, 5.2), S, 0.01, 52, UiTheme.C_CREAM)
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
	prop("prop_ueberflurhydrant", Vector3(-5, 0, 6), S, true, "Überflurhydrant ansehen").interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Überflurhydrant", ["Hydranten müssen für die Feuerwehr immer frei zugänglich sein. Nicht zuparken, nichts davorstellen!"]))
	# Sammelplatz
	var sp := prop("prop_sammelplatz_schild", Vector3(-22, 0, 9), E, true, "Sammelplatz ansehen")
	sp.interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Sammelplatz", ["Hier treffen sich alle Beschäftigten bei einer Räumung. Dort wird durchgezählt, damit niemand im Gebäude vergessen wird.", "Den Sammelplatz sollte jeder vorher kennen."]))
	solid_box(Vector3(8, 0.03, 8), Vector3(-24, 0.04, 9), pixel_material("kies", 1.0), false)
	# Lager und Tor
	prop("haus_lagerhalle", Vector3(30, 0, -10), W, true)
	prop("haus_garage", Vector3(12.5, 0, -5), S, true)
	prop("prop_tor_firma", Vector3(40, 0, 15), S, true)
	# Parkplatz
	var colors := ["fahrzeug_auto_rot", "fahrzeug_auto_blau", "fahrzeug_auto_weiss", "fahrzeug_auto_gruen", "fahrzeug_transporter"]
	for i in 5:
		prop(colors[i], Vector3(14 + i * 4.2, 0, 11), S if i % 2 == 0 else N, true)
	prop("fahrzeug_lkw", Vector3(37, 0, 8.6), W, true)


func _build_street() -> void:
	for i in 4:
		var x := -24.0 + i * 18.0
		prop("prop_laterne", Vector3(x, 0, 20.2), S, true)
	prop("prop_verkehrsschild_stop", Vector3(-14, 0, 19.8), S, true)
	prop("haus_bushaltestelle", Vector3(14, 0, 33.2), N, true)
	prop("prop_litfasssaeule", Vector3(-8, 0, 20.2), S, true)
	prop("prop_ampel", Vector3(24, 0, 20.4), S, true)
	# Fahrende Autos (hin und her auf der Straße)
	var cars := [["fahrzeug_auto_gruen", -40.0, 6.0, 24.2], ["fahrzeug_krankenwagen", 30.0, -5.5, 28.0], ["fahrzeug_auto_blau", 10.0, 7.5, 24.2], ["fahrzeug_lkw", -20.0, -4.5, 28.0]]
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
	prop("fahrzeug_feuerwehr", Vector3(-37.5, 0, 8), E, true)
	prop("fahrzeug_feuerwehr", Vector3(-37.5, 0, 16), E, true)
	prop("prop_verkehrsschild_feuerwehr", Vector3(-30, 0, 4), E, true)
	for i in 3:
		prop("haus_gartenhaus", Vector3(-44 + i * 6.0, 0, 56), N, true)
	prop("prop_brunnen", Vector3(2, 0, 40), S, true)
	prop("natur_teich", Vector3(54, 0, 30), S, false)


func _build_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var kinds := ["natur_baum_laub", "natur_baum_birke", "natur_baum_tanne"]
	for i in 46:
		var p := Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		if absf(p.z - 26.0) < 8.0 or (absf(p.x) < 18.0 and p.z > -20.0 and p.z < 18.0) or (p.x < -30 and p.x > -56 and absf(p.z - 10.0) < 12.0):
			continue
		var t := prop(kinds[rng.randi() % 3], p, S, false, "", rng.randf_range(0.9, 1.35))
		t.rotation.y = rng.randf() * TAU
		_trees.append(t)
	for x in range(-24, 25, 6):
		if absf(x) < 8:
			continue
		prop("natur_busch", Vector3(x, 0, -0.5), S, false)
	for i in 6:
		prop("natur_blumenbeet", Vector3(-9 + i * 3.6, 0, 3.6), S, false)
	for i in 8:
		prop("natur_hecke", Vector3(-14 + i * 4.0, 0, 18.8), S, true)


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
	hud.dialog_finished.connect(func() -> void: player.set_controls(true))
	hud.pause_changed.connect(func(paused: bool) -> void:
		if not paused:
			player.set_controls(true))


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
		var n: Node3D = c["n"]
		n.position.x += float(c["v"]) * delta
		if absf(n.position.x) > 56.0:
			n.position.x = -sign(float(c["v"])) * 55.0
	for i in _trees.size():
		_trees[i].rotation.z = sin(_t * 0.9 + i) * 0.012
