extends WorldBuilder
## Die Lobby der BrandNeu Versand GmbH: begehbarer Hub mit Missionstüren, Frau Funke, Löschi und dem PC mit FireOS.

const N := Vector3(0, 0, -1)
const S := Vector3(0, 0, 1)
const W := Vector3(-1, 0, 0)
const E := Vector3(1, 0, 0)
const HALF_X := 7.0
const HALF_Z := 6.0
const HEIGHT := 3.2

var player: Player
var hud: Hud
var os_layer: CanvasLayer
var funke: Node3D
var loeschi: Node3D
var plants: Array[Node3D] = []
var fan_blade: Node3D
var flicker_light: OmniLight3D
var exit_leaf: Interactable
var _t := 0.0
var _in_os := false
var _seat_cam: Camera3D
var _exit_busy := false
var _marker: Label3D


func _ready() -> void:
	set_indoor_environment(Color("fff0dc"), 0.7)
	_build_shell()
	_build_furniture()
	_build_people()
	_spawn_player()
	Sfx.play_music("theme_lobby", 1.5)
	var dbg := OS.get_environment("LNA_DEBUG")
	if dbg != "":
		await get_tree().create_timer(0.6).timeout
		match dbg:
			"os": _sit_down()
			"pause": hud.set_paused(true)
			"talk": _talk_funke(null)
			"v1": _dbg_cam(Vector3(6.5, 2.9, 5.5), Vector3(-3, 1.0, -3))
			"v2": _dbg_cam(Vector3(-6.5, 2.9, -5.5), Vector3(3, 1.0, 3))
			"v3": _dbg_cam(Vector3(6.5, 2.9, -5.5), Vector3(-3, 1.0, 3))
			"v4": _dbg_cam(Vector3(-6.5, 2.9, 5.5), Vector3(3, 1.0, -3))
			"v5": _dbg_cam(Vector3(0, 1.6, 0.5), Vector3(-2, 1.4, 6))
			"name": _talk_funke(null); await get_tree().create_timer(0.3).timeout; hud.dialog_finished.emit()
			"m1": player.position = Vector3(-0.25, 0.05, -1.6)
			"m2": player.position = Vector3(0.0, 0.05, 5.0); player.look_at_point(Vector3(-1.4, 1.5, -4.3))
			"wb": _dbg_cam(Vector3(-4.6, 1.5, -2.0), Vector3(-7, 1.5, -2.0))
			"d1": _dbg_cam(Vector3(0.0, 1.75, -0.6), Vector3(0.0, 1.1, -4.0))
			"d2": _dbg_cam(Vector3(3.2, 1.7, -4.5), Vector3(3.5, 2.0, -6.0))
			"d3": _dbg_cam(Vector3(-4.5, 1.2, 4.0), Vector3(-7.0, 0.9, 4.0))
			"d4": _dbg_cam(Vector3(-1.0, 1.7, 3.5), Vector3(-1.7, 1.4, 6.0))
			"lo": _dbg_cam(Vector3(0.62, 1.35, -2.2), Vector3(0.62, 1.2, -3.3))
			"close": player.position = Vector3(-1.4, 0.05, -2.6); player.rotation.y = 0.0
	var first := Game.spawn_tag == ""
	Game.spawn_tag = ""
	if Game.intro_done:
		hud.toast("WASD laufen · Maus umschauen · E benutzen · Shift rennen · Strg ducken · Esc Pause" if first else "Willkommen zurück, %s." % Game.player_name, 6.0)
	else:
		_lock_until_intro()
		hud.toast("Geh zu Frau Funke und sprich sie mit E an.", 9.0)


const WINDOW_X := [-5.0, -1.7, 1.7, 5.0]
const WIN_W := 1.22
const WIN_Y0 := 0.90
const WIN_Y1 := 2.02


func _south_wall(m: Material) -> void:
	## Südwand aus Teilen, damit die Fenster echte Öffnungen haben und nicht in der Wand stecken.
	var z := HALF_Z + 0.15
	solid_box(Vector3(14.6, WIN_Y0, 0.3), Vector3(0, WIN_Y0 / 2, z), m)
	solid_box(Vector3(14.6, HEIGHT - WIN_Y1, 0.3), Vector3(0, WIN_Y1 + (HEIGHT - WIN_Y1) / 2, z), m)
	var edges: Array[float] = [-7.3]
	for x: float in WINDOW_X:
		edges.append(x - WIN_W / 2)
		edges.append(x + WIN_W / 2)
	edges.append(7.3)
	var i := 0
	while i < edges.size():
		var w: float = edges[i + 1] - edges[i]
		solid_box(Vector3(w, WIN_Y1 - WIN_Y0, 0.3), Vector3((edges[i] + edges[i + 1]) / 2.0, (WIN_Y0 + WIN_Y1) / 2.0, z), m)
		i += 2


# ---------------------------------------------------------------- Raum
func _build_shell() -> void:
	var floor_m := pixel_material("fliese")
	var wall_m := pixel_material("wand")
	var ceil_m := pixel_material("decke")
	var base_m := pixel_material("sockel")
	var accent := pixel_material("wand_rot")
	solid_box(Vector3(14.6, 0.2, 12.6), Vector3(0, -0.1, 0), floor_m)
	solid_box(Vector3(14.6, 0.1, 12.6), Vector3(0, HEIGHT + 0.05, 0), ceil_m)
	solid_box(Vector3(14.6, HEIGHT, 0.3), Vector3(0, HEIGHT / 2, -HALF_Z - 0.15), wall_m)
	_south_wall(wall_m)
	solid_box(Vector3(0.3, HEIGHT, 12.0), Vector3(-HALF_X - 0.15, HEIGHT / 2, 0), wall_m)
	# Ostwand mit Türöffnung bei z = 0
	var gap := 1.1
	var seg := HALF_Z - gap / 2.0
	solid_box(Vector3(0.3, HEIGHT, seg), Vector3(HALF_X + 0.15, HEIGHT / 2, -(gap / 2.0 + seg / 2.0)), wall_m)
	solid_box(Vector3(0.3, HEIGHT, seg), Vector3(HALF_X + 0.15, HEIGHT / 2, gap / 2.0 + seg / 2.0), wall_m)
	solid_box(Vector3(0.3, HEIGHT - 2.2, gap), Vector3(HALF_X + 0.15, 2.2 + (HEIGHT - 2.2) / 2.0, 0), wall_m)
	var sun_m := StandardMaterial3D.new()
	sun_m.albedo_color = Color("fff6d8")
	sun_m.emission_enabled = true
	sun_m.emission = Color("fff0b8")
	sun_m.emission_energy_multiplier = 1.6
	sun_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid_box(Vector3(0.1, 2.4, 1.5), Vector3(HALF_X + 0.9, 1.2, 0), sun_m, false)
	# Sockelleisten und rotes Band (nur Optik)
	for z in [-HALF_Z + 0.05, HALF_Z - 0.05]:
		solid_box(Vector3(14.0, 0.14, 0.08), Vector3(0, 0.07, z), base_m, false)
		solid_box(Vector3(14.0, 0.12, 0.04), Vector3(0, 1.05, z), accent, false)
	for x in [-HALF_X + 0.05]:
		solid_box(Vector3(0.08, 0.14, 12.0), Vector3(x, 0.07, 0), base_m, false)
		solid_box(Vector3(0.04, 0.12, 12.0), Vector3(x, 1.05, 0), accent, false)
	solid_box(Vector3(0.08, 0.14, 4.9), Vector3(HALF_X - 0.05, 0.07, -3.55), base_m, false)
	solid_box(Vector3(0.08, 0.14, 4.9), Vector3(HALF_X - 0.05, 0.07, 3.55), base_m, false)
	# Deckenlampen mit Licht
	var i := 0
	for x in [-4.0, 0.0, 4.0]:
		for z in [-3.0, 3.0]:
			prop("moebel_deckenlampe", Vector3(x, HEIGHT - 0.05, z), S, false)
			var l := omni(Vector3(x, 2.7, z), 0.95, 8.0)
			if i == 3:
				flicker_light = l
			i += 1
	prop("moebel_rauchmelder", Vector3(-1.5, HEIGHT - 0.05, 0.5), S, false)
	prop("moebel_sprinkler", Vector3(2.0, HEIGHT - 0.09, -1.0), S, false)


func _build_furniture() -> void:
	# --- Nordwand: fünf Missionstüren
	var kinds := ["brandschutz", "buero", "glas", "buero", "brandschutz"]
	var widths := {"buero": 0.9, "brandschutz": 0.95, "flucht": 1.0, "glas": 0.9}
	for i in 5:
		var x := -5.0 + i * 2.5
		var m: Dictionary = Game.MISSIONS[i]
		var leaf := make_door(kinds[i], Vector3(x, 0, -HALF_Z + 0.08), S, widths[kinds[i]], "%s anschauen" % m["id"])
		leaf.interacted.connect(func(_p: Node) -> void: _mission_door(i, leaf))
		label3d(m["id"], Vector3(x, 2.62, -HALF_Z + 0.12), S, 0.012, 56, UiTheme.C_YELLOW)
	# --- Ostwand: Notausgang nach draußen
	exit_leaf = make_door("flucht", Vector3(HALF_X - 0.08, 0, 0), W, 1.0, "Nach draußen gehen")
	exit_leaf.interacted.connect(func(_p: Node) -> void: _go_outside())
	prop("schild_notausgang", Vector3(HALF_X - 0.05, 2.38, 0), W, false)
	prop("schild_brandschutzordnung", Vector3(HALF_X - 0.05, 1.3, -2.4), W, false, "Brandschutzordnung lesen").interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Brandschutzordnung", ["Teil A: Ruhe bewahren. Brand melden. In Sicherheit bringen. Löschversuch unternehmen.", "Mehr dazu findest du am Computer in FireOS."]))
	prop("moebel_wandhydrant", Vector3(HALF_X - 0.13, 0, -4.6), W, true, "Wandhydrant ansehen").interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Wandhydrant", ["Wandhydranten sind Löschwasser-Entnahmestellen für geschulte Personen. Sie müssen immer frei zugänglich bleiben."]))
	prop("moebel_erste_hilfe_kasten", Vector3(HALF_X - 0.08, 0, 4.2), W, true, "Erste-Hilfe-Kasten ansehen").interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Erste-Hilfe-Kasten", ["Der Verbandkasten hängt gut sichtbar und frei zugänglich. Der Standort ist mit dem grünen Kreuz gekennzeichnet."]))
	# --- Westwand: Whiteboard, Fluchtplan, Löscher
	prop("moebel_whiteboard", Vector3(-HALF_X + 0.05, 0, -2.0), E, false)
	label3d("Willkommen!", Vector3(-HALF_X + 0.11, 1.68, -2.0), E, 0.0042, 48, Color("1d1f23"), Color(0, 0, 0, 0))
	label3d("Missionen M1 bis M5", Vector3(-HALF_X + 0.11, 1.38, -2.0), E, 0.003, 44, Color("d62828"), Color(0, 0, 0, 0))
	var plan := prop("schild_fluchtplan", Vector3(-HALF_X + 0.05, 1.3, 1.5), E, false, "Fluchtplan ansehen")
	plan.interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Flucht- und Rettungsplan", ["Der Plan zeigt dir, wo du bist, wo die Fluchtwege verlaufen und wo der Sammelplatz liegt.", "Grüne Zeichen zeigen den Rettungsweg, rote Zeichen Brandschutz-Einrichtungen."]))
	var ext := prop("item_feuerloescher_abc", Vector3(-HALF_X + 0.14, 0.62, 4.0), E, true, "Feuerlöscher ansehen")
	ext.interacted.connect(func(_p: Node) -> void:
		hud.show_dialog("Feuerlöscher (ABC)", ["Ein Pulverlöscher für die Brandklassen A, B und C. Er hängt hier gut sichtbar mit Hinweisschild.", "Wichtig: Nach jedem Einsatz melden, auch wenn er nur teilweise benutzt wurde."]))
	prop("schild_loescher", Vector3(-HALF_X + 0.04, 1.75, 4.0), E, false)
	prop("schild_feuer_verboten", Vector3(-HALF_X + 0.04, 1.3, 5.3), E, false)
	# --- Südwand: Fenster, Sofa-Ecke
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color("9fd3f0")
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid_box(Vector3(14.6, 3.0, 0.04), Vector3(0, 1.6, HALF_Z + 0.27), sky, false)
	for x: float in WINDOW_X:
		prop("moebel_fenster", Vector3(x, 0, HALF_Z + 0.10), N, false)
	prop("deko_teppich", Vector3(-4.2, 0.0, 4.0), S, false, "", 1.0).position.y = 0.0
	prop("deko_sofa", Vector3(-4.2, -0.1, 5.3), N, true)
	prop("moebel_esstisch", Vector3(-4.2, 0, 3.3), N, true, "", 0.55)
	prop("deko_kaffeetasse", Vector3(-4.2, 0.42, 3.3), N, false)
	var plant1 := prop("moebel_pflanze", Vector3(-6.3, 0, 5.3), S, true, "", 1.6)
	var plant2 := prop("moebel_pflanze", Vector3(6.3, 0, 5.3), S, true, "", 1.6)
	var plant3 := prop("moebel_pflanze", Vector3(-6.3, 0, -5.3), S, true, "", 1.6)
	plants = [plant1, plant2, plant3]
	prop("moebel_wasserspender", Vector3(-6.3, 0, 2.6), E, true)
	prop("moebel_papierkorb", Vector3(-6.4, 0, 1.0), S, true)
	# Ventilator neben dem Sofa: Ständer und drehendes Blatt
	var fan := prop("moebel_ventilator_stand", Vector3(-2.2, 0, 5.4), N, true)
	var blade := load_model("moebel_ventilator_blatt")
	blade.position = Vector3(0, 0.95, -0.09)
	fan.add_child(blade)
	fan_blade = blade
	# --- Mitte: Missionstisch
	var table := prop("deko_missionstisch", Vector3(0, 0, -3.1), S, true, "Missionstisch benutzen")
	table.interacted.connect(_table_dialog)
	prop("moebel_monitor", Vector3(-0.25, 0.93, -3.25), N, false)
	var kb := StandardMaterial3D.new()
	kb.albedo_color = Color("2a2d33")
	solid_box(Vector3(0.36, 0.025, 0.12), Vector3(-0.25, 0.945, -3.52), kb, false)
	solid_box(Vector3(0.30, 0.004, 0.08), Vector3(-0.25, 0.959, -3.52), pixel_material("sockel", 4.0), false)
	prop("deko_pass_stempel", Vector3(0.28, 0.93, -2.95), S, false)
	prop("deko_brandschutzpass", Vector3(0.28, 0.93, -3.15), S, false)
	# --- Ecke Nordost: PC-Arbeitsplatz
	var desk := prop("moebel_schreibtisch", Vector3(6.35, 0, 3.0), W, true)
	var screen := prop("moebel_monitor", Vector3(6.5, 0.76, 3.0), W, true, "Am PC arbeiten (FireOS)")
	screen.interacted.connect(func(_p: Node) -> void: _sit_down())
	desk.interacted.connect(func(_p: Node) -> void: _sit_down())
	desk.prompt_text = "Am PC arbeiten (FireOS)"
	prop("moebel_buerostuhl", Vector3(5.55, 0, 3.0), E, false)
	prop("moebel_kaffeemaschine", Vector3(6.55, 0.76, 4.0), W, false)
	prop("moebel_steckdosenleiste", Vector3(6.85, 0.0, 2.4), W, false)
	prop("moebel_aktenschrank", Vector3(6.7, 0, 1.7), W, true)
	# Pflanze im Missionsbereich und Bilder
	prop("deko_bilderrahmen", Vector3(-3.0, 1.7, -HALF_Z + 0.03), S, false)
	prop("deko_wanduhr", Vector3(3.5, 2.1, -HALF_Z + 0.03), S, false)
	prop("moebel_regal", Vector3(3.5, 0, 5.7), N, true)
	prop("deko_schulbank", Vector3(2.0, 0, 3.4), N, true)
	prop("deko_schulbank", Vector3(2.0, 0, 4.7), N, true)


func _build_people() -> void:
	funke = prop("figur_frau_funke", Vector3(-0.25, 0, -4.05), S, true, "Mit Frau Funke sprechen", 1.0)
	funke.interacted.connect(_talk_funke)
	loeschi = prop("deko_loeschi_maskottchen", Vector3(0.62, 0.93, -3.25), S, true, "Mit Löschi sprechen", 1.0)
	loeschi.interacted.connect(_talk_loeschi)


func _spawn_player() -> void:
	player = Player.new()
	add_child(player)
	if Game.spawn_tag == "from_outside":
		player.position = Vector3(HALF_X - 1.4, 0.05, 0.0)
		player.rotation.y = yaw_for(W)
	else:
		player.position = Vector3(0, 0.05, 4.4)
	hud = Hud.new()
	add_child(hud)
	player.target_changed.connect(func(t: Interactable) -> void:
		hud.set_prompt(t.prompt_text if t != null else ""))
	hud.dialog_finished.connect(func() -> void:
		if not _in_os:
			player.set_controls(true))
	hud.pause_changed.connect(func(paused: bool) -> void:
		if not paused and not _in_os:
			player.set_controls(true))


func _lock_until_intro() -> void:
	## Bis Frau Funke sich vorgestellt hat, ist alles andere gesperrt.
	for n in get_children():
		if n is Interactable and n != funke and (n as Interactable).prompt_text != "":
			(n as Interactable).enabled = false
		elif n is Node3D and not (n is Interactable):
			for c in n.get_children():
				if c is Interactable and (c as Interactable).prompt_text != "":
					(c as Interactable).enabled = false
	_marker = Label3D.new()
	_marker.text = "!"
	_marker.pixel_size = 0.0035
	_marker.font_size = 80
	_marker.modulate = UiTheme.C_YELLOW
	_marker.outline_modulate = UiTheme.C_DARK_RED
	_marker.outline_size = 14
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_marker.no_depth_test = true
	_marker.position = Vector3(0, 2.3, 0)
	funke.add_child(_marker)


func _unlock_all() -> void:
	if _marker:
		_marker.queue_free()
		_marker = null
	for n in get_children():
		if n is Interactable:
			(n as Interactable).enabled = true
		elif n is Node3D:
			for c in n.get_children():
				if c is Interactable:
					(c as Interactable).enabled = true


func _dbg_cam(from: Vector3, to: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 85.0
	add_child(cam)
	cam.position = from
	cam.look_at(to)
	cam.make_current()


# ---------------------------------------------------------------- Interaktionen
func _say(who: String, lines: Array, blip: String = "dialog_blip") -> void:
	player.set_controls(false)
	hud.show_dialog(who, lines, blip)


func _talk_funke(_p: Node) -> void:
	if not Game.intro_done:
		_say("Frau Funke", ["Hallo und willkommen bei der BrandNeu Versand GmbH! Ich bin Frau Funke, unsere Brandschutzbeauftragte.",
			"Du bist neu im Team? Dann lernst du bei mir, wie man Brände verhindert, erkennt und richtig bekämpft.",
			"Bevor wir loslegen: Wie heißt du eigentlich?"], "dialog_blip_high")
		hud.dialog_finished.connect(_ask_name, CONNECT_ONE_SHOT)
		return
	var n := Game.stamp_count()
	if n == 0:
		_say("Frau Funke", ["%s, schau dir die Missionen hinter den Türen an der Nordwand an. Am Computer in der Ecke findest du außerdem FireOS." % Game.player_name], "dialog_blip_high")
	elif n < 5:
		_say("Frau Funke", ["Du hast schon %d von 5 Stempeln im Brandschutz-Pass, %s. Weiter so!" % [n, Game.player_name]], "dialog_blip_high")
	else:
		_say("Frau Funke", ["Alle fünf Stempel! Ich bin stolz auf dich, %s. Du bist jetzt offiziell Brandschutzprofi." % Game.player_name], "dialog_blip_high")


func _ask_name() -> void:
	player.set_controls(false)
	hud.name_entered.connect(func(nm: String) -> void:
		Game.player_name = nm
		Game.intro_done = true
		Game.save_game()
		_unlock_all()
		_say("Frau Funke", ["%s, ein schöner Name! Ich trage ihn gleich in deinen Brandschutz-Pass ein." % nm,
			"Hinter den fünf Türen an der Nordwand warten deine Missionen. Fehler sind hier erlaubt, ich erkläre dir danach immer, warum.",
			"Am Computer in der Ecke findest du FireOS mit Missionen, Pass und Brandschutzordnung. Und Löschi hilft dir auch gern weiter.",
			"Dann mal los, %s!" % nm], "dialog_blip_high"), CONNECT_ONE_SHOT)
	hud.ask_name(Game.player_name if Game.player_name != "Azubi" else "")


func _talk_loeschi(_p: Node) -> void:
	var tips := [
		"Im Brandfall: Ruhe bewahren, Brand melden, in Sicherheit bringen, Löschversuch unternehmen.",
		"Das Branddreieck: Brennstoff, Sauerstoff und Zündquelle. Nimmst du eines weg, geht das Feuer aus.",
		"Fettbrände niemals mit Wasser löschen! Deckel drauf oder Löschdecke benutzen.",
		"Fluchtwege sind heilig. Hier darf nie etwas im Weg stehen.",
	]
	_say("Löschi", ["Hallo %s, ich bin Löschi!" % Game.player_name, tips[randi() % tips.size()]], "dialog_blip_low")


func _table_dialog(_p: Node) -> void:
	_say("Missionstisch", ["Hier liegt dein Brandschutz-Pass. Du hast %d von 5 Stempeln." % Game.stamp_count(),
		"Die Missionen M1 bis M5 stehen hinter den Türen an der Nordwand. Details findest du auch in FireOS."])


func _mission_door(i: int, leaf: Interactable) -> void:
	door_rattle(leaf)
	var m: Dictionary = Game.MISSIONS[i]
	_say("%s · %s" % [m["id"], m["titel"]], ["Ort: %s." % m["ort"], m["text"],
		"Diese Mission ist noch in Arbeit und öffnet sich bald. Schau später wieder vorbei!"])


func _go_outside() -> void:
	if _exit_busy:
		return
	_exit_busy = true
	player.set_controls(false)
	door_open(exit_leaf, true)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		Game.spawn_tag = "from_lobby"
		if ResourceLoader.exists(Game.OUTSIDE_SCENE):
			Game.goto_scene_with_loading(Game.OUTSIDE_SCENE)
		else:
			door_open(exit_leaf, false)
			_exit_busy = false
			player.set_controls(true)
			hud.toast("Draußen wird noch gebaut."))


# ---------------------------------------------------------------- PC / FireOS
func _sit_down() -> void:
	if _in_os:
		return
	_in_os = true
	player.set_controls(false)
	hud.blocked = true
	hud.set_prompt("")
	_seat_cam = Camera3D.new()
	_seat_cam.fov = 70.0
	add_child(_seat_cam)
	_seat_cam.global_transform = player.camera.global_transform
	_seat_cam.make_current()
	var target := Transform3D(Basis.IDENTITY, Vector3(5.68, 1.32, 3.0)).looking_at(Vector3(6.5, 1.05, 3.0), Vector3.UP)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_seat_cam, "global_transform", target, 0.8)
	tw.tween_callback(_open_os)
	Sfx.play("window_open")


func _open_os() -> void:
	Sfx.play_music("theme_os", 1.0)
	os_layer = CanvasLayer.new()
	os_layer.layer = 20
	add_child(os_layer)
	var os := FireOS.new()
	os_layer.add_child(os)
	os.shutdown_requested.connect(_stand_up)


func _stand_up() -> void:
	if os_layer:
		os_layer.queue_free()
		os_layer = null
	Sfx.play_music("theme_lobby", 1.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_seat_cam, "global_transform", player.camera.global_transform, 0.7)
	tw.tween_callback(func() -> void:
		player.camera.make_current()
		_seat_cam.queue_free()
		_in_os = false
		hud.blocked = false
		player.set_controls(true))


# ---------------------------------------------------------------- Animationen
func _process(delta: float) -> void:
	_t += delta
	if _marker and player and funke:
		# Je weiter weg der Spieler ist, desto größer das Zeichen; nah dran wird es klein. Immer über dem Kopf.
		var dist := player.global_position.distance_to(funke.global_position)
		var k := clampf(dist / 4.0, 0.5, 3.0)
		_marker.scale = Vector3.ONE * k
		_marker.position.y = 2.0 + 0.22 * k + sin(_t * 3.0) * 0.05
	if fan_blade:
		fan_blade.rotation.z += delta * 14.0
	for i in plants.size():
		plants[i].rotation.z = sin(_t * 1.3 + i * 1.7) * 0.022
	if flicker_light:
		flicker_light.light_energy = 0.95 - (0.45 if sin(_t * 31.0) * sin(_t * 7.3) > 0.82 else 0.0)
	_animate_npc(funke, delta, 0.0)
	_animate_npc(loeschi, delta, 1.3)


func _animate_npc(n: Node3D, delta: float, phase: float) -> void:
	if n == null or player == null:
		return
	var d := player.global_position - n.global_position
	if d.length() < 8.0:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(delta * 3.0, 1.0))
	var s := 1.0 + sin(_t * 2.4 + phase) * 0.012
	n.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s))
	if n == loeschi:
		n.position.y = 0.93 + absf(sin(_t * 1.6)) * 0.015
