extends WorldBuilder
## Die Lobby der BrandNeu Versand GmbH: Empfang mit Frau Funke, Stempelwand, Löscher-Ausstellung, Schulungsecke,
## Kaffeeecke mit Hausmeister Kowalski und dein PC-Arbeitsplatz. Einsätze startest du am PC in FireOS.

const N := Vector3(0, 0, -1)
const S := Vector3(0, 0, 1)
const W := Vector3(-1, 0, 0)
const E := Vector3(1, 0, 0)
const HALF_X := 7.0
const HALF_Z := 6.0
const HEIGHT := 3.2
const COUNTER_TOP := 1.0
const PC_POS := Vector3(6.62, 0.0, 3.4)      # Schreibtisch an der Ostwand
const CHAIR_POS := Vector3(5.72, 0.0, 3.4)

var player: Player
var hud: Hud
var os_layer: CanvasLayer
var funke: Interactable
var loeschi: Interactable
var kowalski: Interactable
var counter: Interactable
var plants: Array[Node3D] = []
var fan_blade: Node3D
var flicker_light: OmniLight3D
var exit_leaf: Interactable
var _t := 0.0
var _in_os := false
var _seat_cam: Camera3D
var _exit_busy := false
var _marker: QuestMarker
var _came_from_mission: bool = false
var _pc_marker: QuestMarker
var _lights_on := true
var _fan_on := true
var _sitting := false
var _lamps: Array[OmniLight3D] = []
var _tip_label: Label3D
var _funke_head: Node3D
var _funke_look := 0.0
var _key_timer := 0.0
var _ceremony := false

const TIPS := [
	"Fluchtwege und Notausgänge immer frei halten!",
	"Brandschutztüren nie mit einem Keil offen halten.",
	"Weißt du, wo der nächste Feuerlöscher hängt?",
	"Erst melden und in Sicherheit bringen, dann löschen.",
	"Fett brennt? Niemals Wasser! Deckel drauf.",
	"Aufgeblähte Akkus gehören in die Quarantänebox.",
]


func _ready() -> void:
	set_indoor_environment(Color("fff0dc"), 0.5)
	_build_shell()
	_build_reception()
	_build_stamp_wall()
	_build_extinguisher_display()
	_build_training_corner()
	_build_lounge()
	_build_workplace()
	_build_east_wall()
	_spawn_player()
	_add_lobby_life()
	Sfx.play_music("theme_lobby", 1.5)
	var first := Game.spawn_tag == ""
	var from_mission := Game.spawn_tag == "from_mission"
	_came_from_mission = from_mission
	Game.spawn_tag = ""
	if Game.intro_done:
		if first:
			hud.toast("WASD laufen · Maus umschauen · E benutzen · Shift rennen · Strg ducken · Esc Pause", 6.0)
		elif from_mission:
			hud.toast("Zurück an deinem Arbeitsplatz!", 4.0)
		else:
			hud.toast("Willkommen zurück, %s." % Game.player_name, 4.0)
	else:
		_lock_until_intro()
		hud.toast("Geh zum Empfang und sprich Frau Funke mit E an.", 9.0)
	_debug_hooks()
	if Game.intro_done and from_mission and Game.stamp_count() >= Game.mission_count() and not Game.ceremony_done:
		await get_tree().create_timer(1.0).timeout
		start_ceremony()
		return
	if Game.intro_done and FireApps.unread_count() > 0:
		await get_tree().create_timer(1.2).timeout
		var n := FireApps.unread_count()
		hud.notify("mail", "%d neue Mail%s" % [n, "s" if n > 1 else ""], "Setz dich an deinen PC und öffne das Postfach in FireOS.")
	audit_if_requested()


# ---------------------------------------------------------------- Raum
const WINDOW_X := [-5.0, -1.7, 1.7, 5.0]
const WIN_W := 1.22
const WIN_Y0 := 0.90
const WIN_Y1 := 2.02


func _south_wall(m: Material) -> void:
	## Südwand aus Teilen, damit die Fenster echte Öffnungen haben.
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


func _build_shell() -> void:
	var wall_m := pixel_material("wand")
	var base_m := pixel_material("sockel")
	solid_box(Vector3(14.6, 0.2, 12.6), Vector3(0, -0.1, 0), pixel_material("fliese"))
	solid_box(Vector3(14.6, 0.1, 12.6), Vector3(0, HEIGHT + 0.05, 0), pixel_material("decke"))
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
	# Himmel hinter den Fenstern
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color("9fd3f0")
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid_box(Vector3(14.6, 3.0, 0.04), Vector3(0, 1.6, HALF_Z + 0.4), sky, false)
	for x: float in WINDOW_X:
		var f := place("moebel_fenster", Vector3(x, 0, HALF_Z + 0.07), N, "floor", "", 1.0, null, false)
		f.position.y = WIN_Y0 - 0.04
		f.set_meta("audit_skip", true)   # sitzt bewusst in der Fensteröffnung
	# Sockelleisten (nur Optik, liegen flach an der Wand)
	for z in [-HALF_Z + 0.03, HALF_Z - 0.03]:
		solid_box(Vector3(14.0, 0.12, 0.06), Vector3(0, 0.06, z), base_m, false)
	solid_box(Vector3(0.06, 0.12, 12.0), Vector3(-HALF_X + 0.03, 0.06, 0), base_m, false)
	for zz in [-3.55, 3.55]:
		solid_box(Vector3(0.06, 0.12, 4.9), Vector3(HALF_X - 0.03, 0.06, zz), base_m, false)
	# Deckenlampen mit Licht, Rauchmelder, Sprinkler
	var i := 0
	for x in [-4.2, 0.0, 4.2]:
		for z in [-3.0, 2.6]:
			place("moebel_deckenlampe", Vector3(x, HEIGHT, z), S, "ceiling", "", 1.0, null, false)
			var l := omni(Vector3(x, 2.6, z), 0.75, 8.0)
			_lamps.append(l)
			if i == 5:
				flicker_light = l
			i += 1
	place("moebel_rauchmelder", Vector3(-2.0, HEIGHT, 0.0), S, "ceiling", "", 1.0, null, false)
	place("moebel_rauchmelder", Vector3(2.6, HEIGHT, 0.4), S, "ceiling", "", 1.0, null, false)
	place("moebel_sprinkler", Vector3(0.0, HEIGHT, -0.6), S, "ceiling", "", 1.0, null, false)
	# Läufer vom Eingangsbereich zum Empfang
	solid_box(Vector3(1.6, 0.01, 5.6), Vector3(0, 0.005, -0.1), pixel_material("teppich"), false)
	solid_box(Vector3(1.75, 0.008, 5.75), Vector3(0, 0.004, -0.1), pixel_material("dunkel"), false)


# ---------------------------------------------------------------- Empfang (Norden)
func _build_reception() -> void:
	var red := pixel_material("rot")
	var wood := pixel_material("holz_hell")
	# Theke: Korpus und Platte, oben genau auf COUNTER_TOP
	solid_box(Vector3(3.6, COUNTER_TOP - 0.05, 0.55), Vector3(0, (COUNTER_TOP - 0.05) / 2.0, -3.6), red)
	counter = solid_box(Vector3(3.8, 0.05, 0.7), Vector3(0, COUNTER_TOP - 0.025, -3.6), wood) as Interactable
	sign_text("EMPFANG", Vector3(0, 0.62, -3.6 + 0.275), S, 0.2, Color("f6f2e6"))
	# Frau Funke hinter der Theke, ihr Bildschirm steht vor ihr
	funke = place("figur_frau_funke", Vector3(0, 0, -4.45), S, "floor", "Mit Frau Funke sprechen")
	funke.interacted.connect(_talk_funke)
	_funke_head = load_model("figur_frau_funke_kopf")
	_funke_head.position = Vector3(0, 1.5, 0)
	(funke.get_child(0) as Node3D).add_child(_funke_head)
	place("moebel_monitor", Vector3(0.62, 0, -3.72), N, "top", "", 1.0, counter, false)
	loeschi = place("deko_loeschi_maskottchen", Vector3(-1.35, 0, -3.62), S, "top", "Mit Löschi sprechen", 1.0, counter)
	loeschi.interacted.connect(_talk_loeschi)
	place("deko_brandschutzpass", Vector3(1.35, 0, -3.5), S, "top", "", 1.6, counter, false)
	place("deko_pass_stempel", Vector3(1.6, 0, -3.48), S, "top", "", 1.4, counter, false)
	place("deko_kaffeetasse", Vector3(-0.7, 0, -3.75), S, "top", "", 1.2, counter, false)
	# Rückwand: Firmenschild, Regal, Aktenschrank, Pflanze
	var plate := solid_box(Vector3(4.2, 0.7, 0.04), Vector3(0, 2.45, -HALF_Z + 0.02), pixel_material("dunkel"), false)
	plate.set_meta("audit_skip", true)
	sign_text("BrandNeu Versand GmbH", Vector3(0, 2.52, -HALF_Z + 0.04), S, 0.26, UiTheme.C_YELLOW)
	sign_text("Ausbildung · Brandschutz", Vector3(0, 2.24, -HALF_Z + 0.04), S, 0.13, UiTheme.C_CREAM)
	place("moebel_regal", Vector3(-1.4, 0, -HALF_Z), S, "wall_floor")
	place("moebel_aktenschrank", Vector3(1.3, 0, -HALF_Z), S, "wall_floor")
	plants.append(place("moebel_pflanze", Vector3(-2.45, 0, -5.5), S, "floor", "", 1.5))


# ---------------------------------------------------------------- Stempelwand (Nordwand rechts)
func _build_stamp_wall() -> void:
	var cx := 4.55
	var board := solid_box(Vector3(3.7, 1.55, 0.05), Vector3(cx, 1.62, -HALF_Z + 0.025), pixel_material("kork"), false)
	board.set_meta("audit_skip", true)
	sign_text("DEINE STEMPEL", Vector3(cx, 2.62, -HALF_Z + 0.03), S, 0.17, UiTheme.C_DARK_RED)
	var paper := pixel_material("papier")
	for i in Game.mission_count():
		var col := i % 4
		var row := i / 4
		var x := cx - 1.35 + col * 0.9
		var y := 2.0 - row * 0.72
		var card := solid_box(Vector3(0.74, 0.6, 0.02), Vector3(x, y, -HALF_Z + 0.06), paper, false)
		card.set_meta("audit_skip", true)
		var done: bool = Game.stamps[i]
		sign_text("M%d" % (i + 1), Vector3(x, y + 0.14, -HALF_Z + 0.07), S, 0.15, Color("1d1f23"))
		if done:
			var st := sign_text("ERLEDIGT", Vector3(x, y - 0.12, -HALF_Z + 0.07), S, 0.12, UiTheme.C_RED)
			st.rotation.z = 0.18
		else:
			sign_text("offen", Vector3(x, y - 0.12, -HALF_Z + 0.07), S, 0.12, Color("8d9199"))
	# Unsichtbare Fläche davor, damit man die Wand mit E ansehen kann
	var hit := Interactable.new()
	hit.position = Vector3(cx, 1.62, -HALF_Z + 0.09)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.7, 1.55, 0.1)
	cs.shape = bs
	hit.add_child(cs)
	add_child(hit)
	make_interactive(hit, "Stempelwand ansehen", func(_p: Node) -> void:
		_look("stempelwand")
		var n := Game.stamp_count()
		_say("Stempelwand", ["Hier hängt für jeden geschafften Einsatz ein Stempel. Du hast %d von %d, dein Rang: %s." % [n, Game.mission_count(), Game.rank_name()],
			"Deine Sterne, Bestzeiten und Erfolge findest du am PC im Brandschutz-Pass."]))
	place("moebel_pflanze", Vector3(6.45, 0, -5.5), S, "floor", "", 1.5)


# ---------------------------------------------------------------- Löscher-Ausstellung (Mitte rechts)
const EXHIBIT := [
	["WASSER", "A", Color("2a9d4f"), "Der Wasserlöscher ist für Sachen wie Holz, Papier und Stoff (Brandklasse A). Aber Achtung: Wasser niemals auf brennendes Fett!"],
	["SCHAUM", "A B", Color("f2e3b8"), "Der Schaumlöscher schafft feste Stoffe und brennende Flüssigkeiten (A und B). Der Schaum legt sich wie eine Decke drüber, und das Feuer bekommt keine Luft mehr."],
	["CO2", "B", Color("1d1f23"), "Der CO2-Löscher ist gut für Flüssigkeiten (B) und Elektrogeräte, weil er nichts verschmutzt. In kleinen Räumen aufpassen: CO2 verdrängt die Luft zum Atmen!"],
	["PULVER", "A B C", Color("3a86c8"), "Der ABC-Pulverlöscher ist ein Allrounder: feste Stoffe, Flüssigkeiten und Gase. Nachteil: Danach ist alles voller Pulver, und Elektronik kann kaputtgehen."],
	["FETT", "F", Color("f77f00"), "Der Fettbrandlöscher ist der Spezialist für brennendes Speiseöl und Fett in der Küche (Brandklasse F)."],
]


## Gerahmtes Wandbild an der Nordwand (links): welcher Löscher für welchen Brand?
func _build_extinguisher_display() -> void:
	var cx := -4.3
	var z := -HALF_Z
	var w := 3.5
	var h := 1.8
	var cy := 1.6
	var wood := pixel_material("holz")
	# Rahmen
	for f in [[Vector3(w + 0.16, 0.08, 0.06), Vector3(cx, cy + h / 2 + 0.04, z + 0.03)],
			[Vector3(w + 0.16, 0.08, 0.06), Vector3(cx, cy - h / 2 - 0.04, z + 0.03)],
			[Vector3(0.08, h, 0.06), Vector3(cx - w / 2 - 0.04, cy, z + 0.03)],
			[Vector3(0.08, h, 0.06), Vector3(cx + w / 2 + 0.04, cy, z + 0.03)]]:
		solid_box(f[0], f[1], wood, false).set_meta("audit_skip", true)
	var paper := solid_box(Vector3(w, h, 0.03), Vector3(cx, cy, z + 0.015), pixel_material("papier"), false)
	paper.set_meta("audit_skip", true)
	var band := solid_box(Vector3(w, 0.34, 0.01), Vector3(cx, cy + h / 2 - 0.17, z + 0.035), _flat(UiTheme.C_RED), false)
	band.set_meta("audit_skip", true)
	sign_text("WELCHER LÖSCHER WOFÜR?", Vector3(cx, cy + h / 2 - 0.17, z + 0.045), S, 0.15, UiTheme.C_WHITE)
	for i in EXHIBIT.size():
		var e: Array = EXHIBIT[i]
		var x := cx - w / 2 + 0.35 + i * (w - 0.7) / 4.0
		var spr := Sprite3D.new()
		spr.texture = PixelIcons.tex_with("loescher_gross", "x", e[2])
		spr.pixel_size = 0.042
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.position = Vector3(x, cy + 0.12, z + 0.04)
		add_child(spr)
		sign_text(e[0], Vector3(x, cy - 0.38, z + 0.04), S, 0.12, Color("1d1f23"))
		sign_text(e[1], Vector3(x, cy - 0.62, z + 0.04), S, 0.15, UiTheme.C_RED)
		var hit := Interactable.new()
		hit.position = Vector3(x, cy - 0.1, z + 0.08)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.6, 1.2, 0.08)
		cs.shape = bs
		hit.add_child(cs)
		add_child(hit)
		var text: String = e[3]
		var nm: String = str(e[0]).capitalize()
		make_interactive(hit, "%s-Löscher ansehen" % nm, func(_p: Node) -> void:
			_look("loescher_%d" % i)
			Sfx.play("pickup", 1.1, -6.0)
			_say("Wandbild: Welcher Löscher?", [text]))


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


# ---------------------------------------------------------------- Schulungsecke (Westen)
func _build_training_corner() -> void:
	var board := place("deko_tafel_klassenzimmer", Vector3(-HALF_X, 1.45, 0.2), E, "wall", "Tafel lesen")
	sign_text("TIPP DES TAGES", Vector3(-HALF_X + 0.08, 1.82, 0.2), E, 0.13, UiTheme.C_YELLOW)
	_tip_label = sign_text("", Vector3(-HALF_X + 0.08, 1.4, 0.2), E, 0.12, Color("f1f1ec"), 2.3)
	_new_tip()
	board.interacted.connect(func(_p: Node) -> void:
		_look("tafel")
		Sfx.play("interact", 1.1)
		_new_tip())
	for x in [-4.9, -3.4]:
		for z in [-0.55, 1.05]:
			place("deko_schulbank", Vector3(x, 0, z), W, "floor", "Schulbank ansehen")
	place("moebel_papierkorb", Vector3(-6.7, 0, -1.6), S)
	place("moebel_wasserspender", Vector3(-HALF_X, 0, 2.3), E, "wall_floor", "Wasser trinken")
	place("schild_brandschutzordnung", Vector3(-HALF_X, 1.5, -3.2), E, "wall", "Brandschutzordnung lesen")
	place("schild_fluchtplan", Vector3(-HALF_X, 1.5, -4.4), E, "wall", "Fluchtplan ansehen")
	plants.append(place("moebel_pflanze", Vector3(-6.45, 0, -5.45), S, "floor", "", 1.5))


func _new_tip() -> void:
	if _tip_label:
		_tip_label.text = TIPS[randi() % TIPS.size()]


# ---------------------------------------------------------------- Sofa-Ecke und Kaffee (Süden)
func _build_lounge() -> void:
	place("deko_teppich", Vector3(-4.4, 0, 4.5), S, "floor", "", 1.0, null, false).set_meta("audit_skip", true)
	place("deko_sofa", Vector3(-4.4, 0, HALF_Z - 0.45), N, "floor", "Hinsetzen")
	var table := place("moebel_esstisch", Vector3(-4.4, 0, 4.3), N, "floor", "", 0.55)
	place("deko_kaffeetasse", Vector3(-4.3, 0, 4.3), N, "top", "", 1.0, table, false)
	var fan := place("moebel_ventilator_stand", Vector3(-2.75, 0, 5.6), N, "floor", "Ventilator an/aus")
	var blade := load_model("moebel_ventilator_blatt")
	blade.position = Vector3(0, 0.95, -0.09)
	(fan.get_child(0) as Node3D).add_child(blade)
	fan_blade = blade
	plants.append(place("moebel_pflanze", Vector3(-6.45, 0, 5.45), S, "floor", "Pflanze gießen", 1.5))
	# Kaffeetheke zwischen den Fenstern
	var wood := pixel_material("holz_hell")
	solid_box(Vector3(1.7, 0.86, 0.55), Vector3(0, 0.43, HALF_Z - 0.3), pixel_material("hell"))
	var top := solid_box(Vector3(1.8, 0.04, 0.6), Vector3(0, 0.88, HALF_Z - 0.3), wood) as Interactable
	place("moebel_kaffeemaschine", Vector3(-0.45, 0, HALF_Z - 0.35), N, "top", "Kaffee kochen", 1.0, top)
	place("moebel_wasserkocher", Vector3(0.2, 0, HALF_Z - 0.35), N, "top", "", 1.0, top, false)
	place("deko_kaffeetasse", Vector3(0.55, 0, HALF_Z - 0.4), N, "top", "", 1.0, top, false)
	sign_text("KAFFEE", Vector3(0, 0.5, HALF_Z - 0.575), N, 0.14, Color("a8743f"))
	# Hausmeister Kowalski
	kowalski = place("figur_kollege", Vector3(1.4, 0, 4.4), W, "floor", "Mit Hausmeister Kowalski sprechen")
	kowalski.interacted.connect(_talk_kowalski)


# ---------------------------------------------------------------- Dein Arbeitsplatz (Südosten)
func _build_workplace() -> void:
	var desk := place("moebel_schreibtisch", Vector3(HALF_X - 0.36, 0, PC_POS.z), W, "floor", "Am PC arbeiten (FireOS)")
	desk.interacted.connect(func(_p: Node) -> void: _sit_down())
	var screen := place("moebel_monitor", Vector3(HALF_X - 0.3, 0, PC_POS.z), W, "top", "Am PC arbeiten (FireOS)", 1.0, desk)
	screen.interacted.connect(func(_p: Node) -> void: _sit_down())
	place("moebel_tastatur", Vector3(HALF_X - 0.62, 0, PC_POS.z), W, "top", "", 1.0, desk, false)
	place("moebel_maus", Vector3(HALF_X - 0.62, 0, PC_POS.z + 0.34), W, "top", "", 1.0, desk, false)
	_build_screen(screen)
	place("moebel_buerostuhl", CHAIR_POS, E, "floor", "", 1.0, null, false)
	var sign_m := solid_box(Vector3(0.04, 0.55, 1.5), Vector3(HALF_X - 0.02, 2.1, PC_POS.z), pixel_material("dunkel"), false)
	sign_m.set_meta("audit_skip", true)
	sign_text("DEIN ARBEITSPLATZ", Vector3(HALF_X - 0.04, 2.22, PC_POS.z), W, 0.13, UiTheme.C_YELLOW)
	sign_text("FireOS · Einsätze starten", Vector3(HALF_X - 0.04, 1.98, PC_POS.z), W, 0.11, UiTheme.C_CREAM)
	place("moebel_aktenschrank", Vector3(HALF_X, 0, 4.75), W, "wall_floor", "Aktenschrank öffnen")
	plants.append(place("moebel_pflanze", Vector3(6.45, 0, 5.45), S, "floor", "", 1.5))


## Bildschirm-Inhalt am PC: FireOS-Hintergrund, bei ungelesener Post blinkt ein Mail-Hinweis.
var _mail_screen: Node3D
var _mail_label: Label3D
var _mail_check := 0.0


func _build_screen(screen: Node3D) -> void:
	var top := screen.global_position.y
	var x := HALF_X - 0.3 - 0.035
	var cy := top + 0.335
	var bg := solid_box(Vector3(0.004, 0.27, 0.48), Vector3(x + 0.002, cy, PC_POS.z), _flat_unshaded(Color("1f4e80")), false)
	bg.set_meta("audit_skip", true)
	var os_l := sign_text("FireOS", Vector3(x - 0.002, cy + 0.085, PC_POS.z), W, 0.06, UiTheme.C_ORANGE)
	os_l.set_meta("small_ok", true)
	_mail_screen = Node3D.new()
	add_child(_mail_screen)
	var spr := Sprite3D.new()
	spr.texture = PixelIcons.tex("mail")
	spr.pixel_size = 0.008
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = false
	spr.position = Vector3(x - 0.003, cy + 0.005, PC_POS.z)
	spr.rotation.y = yaw_for(W) + PI
	_mail_screen.add_child(spr)
	_mail_label = sign_text("NEUE MAIL", Vector3(x - 0.003, cy - 0.085, PC_POS.z), W, 0.05, UiTheme.C_YELLOW)
	_mail_label.reparent(_mail_screen)
	_mail_label.set_meta("small_ok", true)
	_update_mail_screen()


func _flat_unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _update_mail_screen() -> void:
	if _mail_screen == null:
		return
	var n := FireApps.unread_count() if Game.intro_done else 0
	_mail_screen.visible = n > 0
	_mail_label.text = "%d NEUE MAIL%s" % [n, "S" if n > 1 else ""]


# ---------------------------------------------------------------- Ostwand: Ausgang und Sicherheitstechnik
func _build_east_wall() -> void:
	exit_leaf = make_door("flucht", Vector3(HALF_X - 0.08, 0, 0), W, 1.0, "Nach draußen gehen")
	exit_leaf.interacted.connect(func(_p: Node) -> void: _go_outside())
	place("schild_notausgang", Vector3(HALF_X, 2.55, 0), W, "wall", "", 1.3, null, false)
	place("moebel_druckknopfmelder", Vector3(HALF_X, 1.4, -1.2), W, "wall", "Druckknopfmelder ansehen", 1.5)
	place("schild_brandmelder", Vector3(HALF_X, 1.85, -1.2), W, "wall", "", 1.0, null, false)
	var ext := place("item_feuerloescher_abc", Vector3(HALF_X, 0.95, -2.3), W, "wall", "Feuerlöscher abnehmen")
	place("schild_loescher", Vector3(HALF_X, 1.65, -2.3), W, "wall", "", 1.0, null, false)
	place("moebel_wandhydrant", Vector3(HALF_X, 0.95, -4.2), W, "wall", "Wandhydrant ansehen")
	place("moebel_erste_hilfe_kasten", Vector3(HALF_X, 1.45, 1.3), W, "wall", "Erste-Hilfe-Kasten ansehen", 1.3)
	var sw := place("deko_tuer_klassenzimmer_schild", Vector3(HALF_X, 1.15, 0.85), W, "wall", "Licht an/aus", 0.5)
	sw.interacted.connect(func(_p: Node) -> void: _toggle_lights())
	ext.interacted.connect(func(_p: Node) -> void:
		_look("loescher_wand")
		Sfx.play("pickup")
		_squash(ext, 0.1)
		_say("Feuerlöscher (ABC)", ["So löschst du richtig: 1. Sicherungsstift ziehen. 2. Düse auf den Brandherd richten. 3. Hebel drücken. 4. Flammen von vorn nach hinten ablöschen.",
			"Immer mit dem Rücken zum Fluchtweg, und nur löschen, wenn du dich nicht gefährdest. Ich hänge ihn wieder auf."]))


# ---------------------------------------------------------------- Spieler
func _spawn_player() -> void:
	player = Player.new()
	add_child(player)
	match Game.spawn_tag:
		"from_mission":
			player.position = Vector3(5.0, 0.05, 2.3)
			player.rotation.y = yaw_for(W)
		"from_outside":
			player.position = Vector3(HALF_X - 1.4, 0.05, 0.0)
			player.rotation.y = yaw_for(W)
		_:
			player.position = Vector3(0, 0.05, 2.2)
			player.rotation.y = yaw_for(N)
	hud = Hud.new()
	add_child(hud)
	player.target_changed.connect(func(t: Interactable) -> void:
		hud.set_prompt(t.prompt_text if t != null else ""))
	hud.dialog_finished.connect(func() -> void:
		if not _in_os and not _sitting and not _ceremony:
			player.set_controls(true))
	hud.pause_changed.connect(func(paused: bool) -> void:
		if not paused and not _in_os and not _sitting and not _ceremony:
			player.set_controls(true))


func _all_interactables(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Interactable:
			out.append(c)
		_all_interactables(c, out)


func _lock_until_intro() -> void:
	## Bis Frau Funke sich vorgestellt hat, ist alles andere gesperrt.
	var all: Array = []
	_all_interactables(self, all)
	for it: Interactable in all:
		if it != funke and it.prompt_text != "":
			it.enabled = false
	_marker = _bang(funke, 1.8)


func _bang(target: Node3D, _h: float = 0.0) -> QuestMarker:
	return QuestMarker.attach(target)


func _unlock_all() -> void:
	if _marker:
		_marker.queue_free()
		_marker = null
	var all: Array = []
	_all_interactables(self, all)
	for it: Interactable in all:
		it.enabled = true
	# Nach der Einführung zeigt ein Ausrufezeichen den PC, bis man sich zum ersten Mal hinsetzt
	if Game.stamp_count() == 0:
		for s in models_named("moebel_monitor"):
			if s.prompt_text != "":
				_pc_marker = _bang(s, 1.0)


# ---------------------------------------------------------------- Leben in der Lobby
func _squash(n: Node3D, amount: float = 0.12) -> void:
	var base := n.scale
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3(base.x * (1.0 + amount), base.y * (1.0 - amount), base.z * (1.0 + amount)), 0.08)
	tw.tween_property(n, "scale", base, 0.25)


func _look(what: String) -> void:
	if Game.note_looked_at(what):
		hud.toast("Neuer Erfolg: Neugierig! (zehn Dinge angesehen)", 4.0)
		Sfx.play("stamp")


func _add_lobby_life() -> void:
	for n in models_named("moebel_kaffeemaschine"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("kaffee")
			_squash(n)
			Sfx.play("pickup")
			Sfx.play("interact", 0.7)
			hud.toast("Ein frischer Kaffee für %s! Kaffeemaschinen nach Feierabend immer ausschalten." % Game.player_name, 4.0))
	for n in models_named("moebel_wasserspender"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("wasser")
			_squash(n, 0.05)
			Sfx.play("spray", 1.6, -10.0)
			hud.toast("Glug glug. Wasser löscht übrigens nur Brandklasse A, bei Fett oder Strom nie!", 4.5))
	for n in models_named("moebel_ventilator_stand"):
		n.interacted.connect(func(_p: Node) -> void:
			_fan_on = not _fan_on
			Sfx.play("interact", 1.0 if _fan_on else 0.7)
			hud.toast("Ventilator %s." % ("an" if _fan_on else "aus"), 2.0))
	for n in models_named("moebel_pflanze"):
		if n.prompt_text == "":
			continue
		n.interacted.connect(func(_p: Node) -> void:
			_look("pflanze")
			Sfx.play("spray", 1.8, -12.0)
			var tw := create_tween()
			for a in [0.12, -0.1, 0.07, -0.04, 0.0]:
				tw.tween_property(n, "rotation:z", a, 0.09)
			hud.toast("Die Pflanze freut sich. Pflanzen und Töpfe gehören nie in den Fluchtweg.", 4.0))
	for n in models_named("moebel_aktenschrank"):
		if n.prompt_text == "":
			continue
		n.interacted.connect(func(_p: Node) -> void:
			_look("akten")
			Sfx.play("door_open", 1.4, -8.0)
			_squash(n, 0.04)
			_say("Aktenschrank", ["Viel Papier ist viel Brandlast. Deshalb heben wir nur auf, was wir wirklich brauchen, und der Gang davor bleibt frei."]))
	for n in models_named("deko_schulbank"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("schulbank")
			Sfx.play("interact", 1.2)
			hud.toast("Hier finden die Brandschutz-Unterweisungen statt. Mindestens einmal im Jahr ist Pflicht!", 4.0))
	for n in models_named("schild_brandschutzordnung"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("bso")
			_say("Brandschutzordnung", ["Teil A für alle: Ruhe bewahren. Brand melden. In Sicherheit bringen. Löschversuch unternehmen.", "Die ganze Ordnung findest du am PC in FireOS."]))
	for n in models_named("schild_fluchtplan"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("fluchtplan")
			_say("Flucht- und Rettungsplan", ["Der Plan zeigt dir, wo du bist, wo die Fluchtwege verlaufen und wo der Sammelplatz liegt.",
				"Grüne Zeichen zeigen den Rettungsweg, rote Zeichen Brandschutzeinrichtungen wie Löscher und Druckknopfmelder."]))
	for n in models_named("moebel_druckknopfmelder"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("melder")
			_say("Druckknopfmelder", ["Mit dem Druckknopfmelder löst du den Hausalarm aus: Scheibe einschlagen, Knopf drücken.", "Nur im Ernstfall, deshalb lasse ich jetzt die Finger davon!"]))
	for n in models_named("moebel_wandhydrant"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("hydrant")
			_say("Wandhydrant", ["Wandhydranten sind Löschwasser-Entnahmestellen für geschulte Personen. Sie müssen immer frei zugänglich bleiben."]))
	for n in models_named("moebel_erste_hilfe_kasten"):
		n.interacted.connect(func(_p: Node) -> void:
			_look("erste_hilfe")
			_say("Erste-Hilfe-Kasten", ["Der Verbandkasten hängt gut sichtbar und frei zugänglich, markiert mit dem grünen Kreuz.", "Brandwunden kühlst du mit handwarmem Wasser, nicht mit Eis."]))
	for n in models_named("deko_sofa"):
		n.interacted.connect(func(_p: Node) -> void: _sit_on_sofa())
	loeschi.interacted.connect(func(_p: Node) -> void:
		var tw := create_tween()
		var y0 := loeschi.position.y
		tw.tween_property(loeschi, "position:y", y0 + 0.3, 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(loeschi, "position:y", y0, 0.18).set_ease(Tween.EASE_IN)
		Sfx.play("pickup", 1.4))


func _toggle_lights() -> void:
	_lights_on = not _lights_on
	Sfx.play("interact", 1.3 if _lights_on else 0.6)
	for l in _lamps:
		l.light_energy = 0.75 if _lights_on else 0.0
	for c in get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.ambient_light_energy = 0.5 if _lights_on else 0.12
	hud.toast("Licht %s." % ("an" if _lights_on else "aus"), 1.5)


func _sit_on_sofa() -> void:
	if _sitting:
		return
	_sitting = true
	player.set_controls(false)
	hud.set_prompt("")
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player, "position", Vector3(-4.4, 0.05, 5.05), 0.6)
	tw.parallel().tween_property(player, "rotation:y", yaw_for(N), 0.6)
	tw.parallel().tween_property(player.head, "position:y", player.head.position.y - 0.55, 0.6)
	tw.tween_callback(func() -> void: hud.toast("Du sitzt auf dem Sofa. E drücken zum Aufstehen.", 4.0))


func _stand_up_sofa() -> void:
	_sitting = false
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player, "position", Vector3(-4.4, 0.05, 3.4), 0.5)
	tw.parallel().tween_property(player.head, "position:y", player.head.position.y + 0.55, 0.5)
	tw.tween_callback(func() -> void: player.set_controls(true))


func _unhandled_input(event: InputEvent) -> void:
	if _sitting and event.is_action_pressed("interact"):
		_stand_up_sofa()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Gespräche
## Abschlussfeier nach allen acht Einsätzen (siehe ceremony.gd)
func start_ceremony() -> void:
	if _ceremony:
		return
	_ceremony = true
	if _marker:
		_marker.visible = false
	var c := Ceremony.new()
	add_child(c)
	c.start(self, player, hud, funke, func() -> void:
		_ceremony = false
		player.set_controls(true))


func _say(who: String, lines: Array, blip: String = "dialog_blip") -> void:
	player.set_controls(false)
	hud.show_dialog(who, lines, blip)


func _talk_funke(_p: Node) -> void:
	if not Game.intro_done:
		_say("Frau Funke", ["Hallo und willkommen bei der BrandNeu Versand GmbH! Ich bin Frau Funke, die Brandschutzbeauftragte.",
			"Du bist neu im Team? Dann lernst du bei mir, wie man Brände verhindert, erkennt und richtig bekämpft.",
			"Bevor wir loslegen: Wie heißt du eigentlich?"], "dialog_blip_high")
		hud.dialog_finished.connect(_ask_name, CONNECT_ONE_SHOT)
		return
	var n := Game.stamp_count()
	var total := Game.mission_count()
	var lines: Array = []
	if n == 0:
		lines = ["%s, deine Einsätze startest du am PC an deinem Arbeitsplatz, drüben an der Ostwand. Fang am besten mit M1 an." % Game.player_name]
	elif n < total:
		var nr := Game.next_rank()
		lines = ["Du hast schon %d von %d Stempeln, %s. Dein Rang: %s." % [n, total, Game.player_name, Game.rank_name()]]
		if not nr.is_empty():
			lines.append("Noch %d Stempel, dann bist du %s. Schau auch ins Postfach, ich schreibe dir nach jedem Einsatz." % [int(nr[0]) - n, nr[1]])
	else:
		lines = ["Alle %d Stempel! Ich bin stolz auf dich, %s. Deine Urkunde liegt im Brandschutz-Pass." % [total, Game.player_name]]
		_say("Frau Funke", lines, "dialog_blip_high")
		hud.dialog_finished.connect(func() -> void:
			hud.choose_box("Abschlussfeier noch einmal?", ["Ja, feiern!", "Nein, danke"], func(i: int) -> void:
				if i == 0:
					start_ceremony()
				else:
					player.set_controls(true)), CONNECT_ONE_SHOT)
		return
	_say("Frau Funke", lines, "dialog_blip_high")


func _ask_name() -> void:
	player.set_controls(false)
	hud.name_entered.connect(func(nm: String) -> void:
		Game.player_name = nm
		Game.intro_done = true
		Game.save_game()
		_unlock_all()
		_say("Frau Funke", ["%s, ein schöner Name! Ich trage ihn gleich in deinen Brandschutz-Pass ein." % nm,
			"Deine Einsätze startest du am PC an deinem Arbeitsplatz, drüben an der Ostwand. Dort findest du auch deinen Pass, dein Postfach und ein Quiz-Training.",
			"Fehler sind erlaubt, ich erkläre dir danach immer, warum. Und Löschi hier hilft dir gern weiter.",
			"Dann mal los, %s!" % nm], "dialog_blip_high"), CONNECT_ONE_SHOT)
	hud.ask_name(Game.player_name if Game.player_name != "Azubi" else "")


func _talk_loeschi(_p: Node) -> void:
	_look("loeschi")
	var tips := [
		"Im Brandfall: Ruhe bewahren, Brand melden, in Sicherheit bringen, Löschversuch unternehmen.",
		"Das Branddreieck: Brennstoff, Sauerstoff und Wärme. Nimmst du eines weg, geht das Feuer aus.",
		"Fettbrände niemals mit Wasser löschen! Deckel drauf oder Löschdecke benutzen.",
		"Fluchtwege sind heilig. Hier darf nie etwas im Weg stehen.",
		"Schau dir mal die Löscher-Ausstellung an. Jeder Löscher passt zu anderen Bränden.",
	]
	_say("Löschi", ["Hallo %s, ich bin Löschi!" % Game.player_name, tips[randi() % tips.size()]], "dialog_blip_low")


func _talk_kowalski(_p: Node) -> void:
	_look("kowalski")
	var lines := [
		["Moin! Ich bin Kowalski, der Hausmeister. Ich schaue regelmäßig, ob alle Feuerlöscher an ihrem Platz hängen.", "Alle zwei Jahre prüft ein Fachbetrieb sie richtig durch. Das steht dann auf dem Prüfetikett."],
		["Weißt du, was mich ärgert? Keile unter Brandschutztüren. Die Türen sollen im Brandfall zufallen, sonst zieht der Rauch durchs ganze Haus."],
		["Wenn du einen Löscher benutzt hast, auch nur kurz: Sag mir Bescheid! Angebrauchte Löscher hängen wir nicht zurück."],
		["Die Steckdosenleisten im Büro habe ich alle getauscht. Hintereinander gesteckt? Nicht in meinem Haus!"],
	]
	_say("Hausmeister Kowalski", lines[randi() % lines.size()], "dialog_blip_low")


# ---------------------------------------------------------------- Draußen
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
		Game.goto_scene_with_loading(Game.OUTSIDE_SCENE))


# ---------------------------------------------------------------- PC / FireOS
func _sit_down() -> void:
	if _in_os:
		return
	_in_os = true
	if _pc_marker:
		_pc_marker.queue_free()
		_pc_marker = null
	player.set_controls(false)
	hud.blocked = true
	hud.set_prompt("")
	_seat_cam = Camera3D.new()
	_seat_cam.fov = 70.0
	add_child(_seat_cam)
	_seat_cam.global_transform = player.camera.global_transform
	_seat_cam.make_current()
	var target := Transform3D(Basis.IDENTITY, Vector3(CHAIR_POS.x + 0.1, 1.3, CHAIR_POS.z)).looking_at(Vector3(HALF_X - 0.3, 1.05, CHAIR_POS.z), Vector3.UP)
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
	os.mission_requested.connect(func(i: int) -> void:
		Game.spawn_tag = "mission"
		Game.goto_scene_with_loading(Game.MISSION_SCENES[i]))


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
	_mail_check -= delta
	if _mail_check <= 0.0:
		_mail_check = 1.0
		_update_mail_screen()
	if _mail_screen and _mail_screen.visible:
		_mail_label.modulate.a = 1.0 if int(_t * 2.0) % 2 == 0 else 0.35
	if fan_blade and _fan_on:
		fan_blade.rotation.z += delta * 14.0
	for i in plants.size():
		plants[i].rotation.z = sin(_t * 1.3 + i * 1.7) * 0.02
	if flicker_light and _lights_on:
		flicker_light.light_energy = 0.75 - (0.45 if sin(_t * 31.0) * sin(_t * 7.3) > 0.82 else 0.0)
	_animate_funke(delta)
	_turn_to_player(loeschi, delta)
	_turn_to_player(kowalski, delta)


func _animate_funke(delta: float) -> void:
	## Frau Funke tippt am Bildschirm. Kommt der Spieler näher, dreht sie sich zu ihm und schaut ihn an.
	if funke == null or player == null:
		return
	var d := player.global_position - funke.global_position
	var near := d.length() < 3.6 or hud.is_dialog_open()
	_funke_look = move_toward(_funke_look, 1.0 if near else 0.0, delta * (2.5 if near else 1.4))
	var k := smoothstep(0.0, 1.0, _funke_look)
	var work_yaw := yaw_for(Vector3(0.45, 0, 1).normalized())   # leicht zum Bildschirm rechts gedreht
	funke.rotation.y = lerp_angle(work_yaw, atan2(-d.x, -d.z), k)
	var typing := 1.0 - k
	var burst := 0.5 + 0.5 * sin(_t * 1.7)
	var tap := sin(_t * 17.0) * 0.012 * burst * typing
	var glance := smoothstep(0.55, 0.9, sin(_t * 0.45))
	var pitch := -0.3 * typing * (1.0 - glance * 0.7) + tap * 3.0 + sin(_t * 1.1) * 0.02
	var yaw := sin(_t * 0.9) * 0.14 * typing
	if _funke_head:
		_funke_head.rotation = Vector3(pitch, yaw, 0.0)
	if typing > 0.9 and d.length() < 9.0:
		_key_timer -= delta
		if _key_timer <= 0.0:
			_key_timer = randf_range(0.07, 0.22) if burst > 0.35 else randf_range(0.5, 1.2)
			if burst > 0.35:
				Sfx.play("key_tick", randf_range(0.9, 1.3), -22.0 - clampf(d.length() * 1.2, 0.0, 12.0))


func _turn_to_player(n: Node3D, delta: float) -> void:
	if n == null or player == null:
		return
	var d := player.global_position - n.global_position
	if d.length() < 6.0:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(delta * 3.0, 1.0))


# ---------------------------------------------------------------- Testhilfen
func _debug_hooks() -> void:
	## LNA_DEBUG=cam:x,y,z,tx,ty,tz (Standbild), os (am PC), talk (Frau Funke)
	var dbg := OS.get_environment("LNA_DEBUG")
	if dbg == "":
		return
	await get_tree().create_timer(0.4).timeout
	if dbg.begins_with("cam:"):
		var p := dbg.substr(4).split(",")
		var cam := Camera3D.new()
		cam.fov = 75.0
		add_child(cam)
		cam.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		cam.look_at(Vector3(float(p[3]), float(p[4]), float(p[5])))
		cam.make_current()
		player.set_controls(false)
		hud.visible = false
	elif dbg.begins_with("ceremony"):
		Game.intro_done = true
		_unlock_all()
		start_ceremony()
		if dbg == "ceremony_auto":
			for k in 400:
				await get_tree().create_timer(0.5).timeout
				if hud.is_dialog_open():
					hud._active = false
					hud._dialog.visible = false
					hud.dialog_finished.emit()
	elif dbg == "os":
		Game.intro_done = true
		_unlock_all()
		_sit_down()
	elif dbg == "talk":
		_talk_funke(null)
	elif dbg.begins_with("loop:"):
		# Testlauf wie ein Spieler: PC -> FireOS -> Einsatz starten -> Mission -> zurück in die Lobby
		if _came_from_mission:
			print("LOOP lobby spawn=from_mission pos=%s stamps=%s results=%s" % [player.global_position, Game.stamps, Game.results.keys()])
			await get_tree().create_timer(0.5).timeout
			get_tree().quit()
			return
		Game.intro_done = true
		_unlock_all()
		_sit_down()
		await get_tree().create_timer(5.0).timeout
		FireApps.start_mission.call(int(dbg.substr(5)))
