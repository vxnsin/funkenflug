extends MissionBase
## M8 Nachtschicht (Lager bei Nacht): Die Brandmeldeanlage schlägt an. Mit der Taschenlampe die Ursache finden,
## Strom an der Ladezone abschalten, Entstehungsbrand am Ladegerät löschen, 112 rufen, Tor öffnen, Feuerwehr einweisen.
## Zum Anfassen: Brandmeldezentrale in der Nahansicht ablesen (Lupen), Not-Aus-Hauptschalter mit der Maus auf 0 drehen,
## Rolltor mit der Maus hochziehen.

const CALL := [
	{"q": "Leitstelle: Notruf Feuerwehr und Rettungsdienst. WO genau ist der Notfall?",
		"a": ["Irgendwo im Gewerbegebiet", "BrandNeu Versand GmbH, Lagerhalle, Industriestraße 12, Tor Ost", "Bei uns in der Firma"], "c": 1,
		"e": "Die genaue Adresse mit Gebäude und Zufahrt ist das Wichtigste. Sonst sucht die Feuerwehr."},
	{"q": "Leitstelle: WAS ist passiert?",
		"a": ["Das Ladegerät vom Gabelstapler hat gebrannt. Ich habe es mit CO2 gelöscht, der Akku raucht noch.", "Es ist alles schlimm!", "Weiß ich nicht genau"], "c": 0,
		"e": "Kurz und genau: was brennt oder gebrannt hat und was du schon getan hast."},
	{"q": "Leitstelle: Sind Menschen in Gefahr oder verletzt?",
		"a": ["Keine Ahnung", "Nein. Ich bin allein in der Nachtschicht und nicht verletzt.", "Bestimmt ganz viele"], "c": 1,
		"e": "Ob und wie viele Verletzte es gibt, entscheidet, wie viele Rettungskräfte kommen."},
	{"q": "Leitstelle: Danke. Die Feuerwehr ist unterwegs. Bitte bleiben Sie noch kurz dran.",
		"a": ["Sofort auflegen", "Am Telefon bleiben und auf Rückfragen warten", "Nochmal von vorn erzählen"], "c": 1,
		"e": "Nie selbst auflegen: Die Leitstelle beendet das Gespräch, wenn sie alles weiß."},
]

var phase: int = 0
var _bmz_read: bool = false
var _power_on: bool = true
var _called: bool = false
var _gate_open: bool = false
var _truck_here: bool = false
var _bmz: Interactable
var _phone: Interactable
var _notaus: Interactable
var _gate: Node3D
var _gate_btn: Interactable
var _switch_handle: Node3D
var _charger: Interactable
var _ff: Interactable
var _horn: AudioStreamPlayer
var _ff_mark: Node3D
var _trupp: Array = []
var _truck: Node3D
var _blue: Array = []
var _led: OmniLight3D
var _bmz_led: Label3D
var _lamp: SpotLight3D
var f_lader: Dictionary
var _alarm_snd: AudioStreamPlayer
# Löschfahrzeug: Die Mannschaft verlegt den Schlauch selbst (Animation im Hintergrund)
var _side := 1.0
var _shutter: Node3D
var _roll: Node3D
var _ma: Interactable
var _hose: Node3D
var _hose_phase := 0
var _comp_light: OmniLight3D


func _setup() -> void:
	index = 7
	title = "Nachtschicht"
	time_limit = 420.0
	HX = 11.0
	HZ = 7.0
	H = 4.2
	floor_kind = "beton"
	lamps_on = false
	ambient = 0.12
	east_exit = true


func _intro() -> Array:
	return ["Frau Funke", ["%s, du hast heute Nachtschicht im Lager. Ich bin nur am Telefon für dich da." % Game.player_name,
		"Uh-oh, gerade hat die Brandmeldeanlage ausgelöst! Das Licht ist aus, also nimm deine Taschenlampe.",
		"Geh zuerst zur Brandmeldezentrale neben der Tür. Die zeigt dir, welcher Melder piept.",
		"Dann: Ursache finden, wenn es sicher ist Strom aus und das Feuer löschen, die 112 rufen und die Feuerwehr am Tor Ost hereinlotsen."]]


func _build() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			var env := (c as WorldEnvironment).environment
			env.ambient_light_color = Color("6a7ab0")
			env.background_color = Color("070914")
	call_deferred("_attach_flashlight")
	_dim(sign_plate("LAGER · HALLE 2", Vector3(-HX, 3.3, -1.0), E, 0.3, "header"))
	# --- Regalreihen
	for i in 4:
		fill_shelf(place("moebel_lagerregal", Vector3(-8.6 + i * 2.1, 0, -HZ), S, "wall_floor"), 80 + i)
		fill_shelf(place("moebel_lagerregal", Vector3(-8.6 + i * 2.1, 0, -1.6), S), 90 + i)
		fill_shelf(place("moebel_lagerregal", Vector3(-8.6 + i * 2.1, 0, 1.6), N), 100 + i)
	var pal := place("moebel_palette", Vector3(-2.2, 0, 4.6), S)
	place("moebel_kartons_stapel", Vector3(-2.2, 0, 4.6), S, "top", "", 1.0, pal)
	place("deko_hubwagen", Vector3(-0.6, 0, 3.2), W)
	place("moebel_rollwagen", Vector3(-7.5, 0, 5.4), S)
	# --- Ladezone Nordost mit Gabelstapler und Ladegerät
	place("deko_gabelstapler", Vector3(8.6, 0, -4.9), S)
	_charger = solid_box(Vector3(0.4, 1.0, 0.7), Vector3(HX - 0.2, 0.5, -4.9), pixel_material("metall", 3.0), true) as Interactable
	_charger.remove_meta("solid")
	var kab := solid_box(Vector3(1.3, 0.04, 0.05), Vector3(HX - 1.05, 0.02, -4.9), pixel_material("dunkel"), false)
	kab.set_meta("audit_skip", true)
	_dim(sign_text("LADEGERÄT", Vector3(HX - 0.4, 0.8, -4.9), W, 0.11, UiTheme.C_WHITE, 0.0, Color("1d1f23")))
	var tape := pixel_material("wand_gelb")
	for t: Array in [[Vector3(4.0, 0.012, 0.08), Vector3(HX - 2.0, 0.006, -2.6)], [Vector3(0.08, 0.012, 4.4), Vector3(HX - 4.0, 0.006, -4.8)]]:
		var tb := solid_box(t[0], t[1], tape, false)
		tb.set_meta("audit_skip", true)
	_dim(sign_plate("LADEZONE", Vector3(8.6, 3.0, -HZ), S, 0.3, "header"))
	place("schild_rauchen_verboten", Vector3(HX, 1.9, -3.3), W, "wall", "", 1.2, null, false)
	# Rauchmelder 07 über der Ladezone mit blinkender LED
	place("moebel_rauchmelder", Vector3(9.4, H, -4.9), S, "ceiling", "", 1.5, null, false)
	_led = omni(Vector3(9.4, H - 0.25, -4.9), 0.0, 3.0, Color("ff2020"))
	# Not-Aus Ladezone an der Nordwand
	# Not-Aus-Hauptschalter: roter Drehgriff auf gelber Platte, steht auf I (Strom an)
	var np := solid_box(Vector3(0.44, 0.44, 0.04), Vector3(6.3, 1.4, -HZ + 0.02), pixel_material("wand_gelb"), false)
	np.set_meta("audit_skip", true)
	_notaus = solid_box(Vector3(0.13, 0.13, 0.06), Vector3(6.3, 1.4, -HZ + 0.07), pixel_material("rot"), true) as Interactable
	_notaus.remove_meta("solid")
	_notaus.prompt_text = "Not-Aus-Hauptschalter auf 0 drehen"
	_notaus.interacted.connect(func(_p: Node) -> void: _press_notaus())
	_switch_handle = Node3D.new()
	_switch_handle.position = Vector3(0, 0, 0.05)
	_notaus.add_child(_switch_handle)
	var hm := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.06, 0.26, 0.05)
	hm.mesh = hb
	hm.material_override = pixel_material("rot")
	_switch_handle.add_child(hm)
	# Schalterstellungen I und 0 (kleine Aufschrift direkt am Schalter, man steht ja davor)
	sign_text("I", Vector3(6.3, 1.59, -HZ + 0.04), S, 0.08, Color("1d1f23")).set_meta("small_ok", true)
	sign_text("0", Vector3(6.49, 1.4, -HZ + 0.04), S, 0.08, Color("1d1f23")).set_meta("small_ok", true)
	_dim(sign_plate("NOT-AUS LADEZONE", Vector3(6.3, 1.82, -HZ), S, 0.12, "fire"))
	# CO2-Löscher bei der Ladezone, ABC-Löscher in der Halle
	make_pickup("co2", Vector3(4.9, 0.9, -HZ), S, 1.2, "wall")
	place("schild_loescher", Vector3(4.9, 1.75, -HZ), S, "wall", "", 1.0, null, false)
	make_pickup("wasser", Vector3(-HX, 0.9, 4.0), E, 1.2, "wall")
	place("schild_loescher", Vector3(-HX, 1.75, 4.0), E, "wall", "", 1.0, null, false)
	# --- Brandmeldezentrale und Telefon an der Südwand
	_bmz = solid_box(Vector3(0.8, 0.6, 0.12), Vector3(2.4, 1.5, HZ - 0.06), pixel_material("rot"), true) as Interactable
	_bmz.remove_meta("solid")
	_bmz.prompt_text = "Brandmeldezentrale ablesen"
	_bmz.interacted.connect(func(_p: Node) -> void: _read_bmz())
	var scr := solid_box(Vector3(0.6, 0.26, 0.02), Vector3(2.4, 1.56, HZ - 0.125), pixel_material("dunkel"), false)
	scr.set_meta("audit_skip", true)
	_bmz_led = sign_text("ALARM", Vector3(2.4, 1.56, HZ - 0.135), N, 0.12, UiTheme.C_RED)
	sign_plate("BRANDMELDEZENTRALE", Vector3(2.4, 1.95, HZ), N, 0.11, "fire")
	_phone = solid_box(Vector3(0.3, 0.4, 0.12), Vector3(3.6, 1.4, HZ - 0.06), pixel_material("rot"), true) as Interactable
	_phone.remove_meta("solid")
	_phone.prompt_text = "Notruf 112"
	_phone.interacted.connect(func(_p: Node) -> void: _call_112())
	var hr := solid_box(Vector3(0.08, 0.3, 0.06), Vector3(3.5, 1.4, HZ - 0.15), pixel_material("dunkel"), false)
	hr.set_meta("audit_skip", true)
	sign_plate("NOTRUF 112", Vector3(3.6, 1.8, HZ), N, 0.12, "fire")
	# --- Rolltor Ost mit Taster
	_gate = solid_box(Vector3(0.12, 2.2, 1.1), Vector3(HX + 0.15, 1.1, 0), pixel_material("metall", 4.0), true)
	_gate.remove_meta("solid")
	_gate.set_meta("audit_skip", true)
	var gp := solid_box(Vector3(0.04, 0.3, 0.22), Vector3(HX - 0.02, 1.35, 1.2), pixel_material("wand_gelb"), false)
	gp.set_meta("audit_skip", true)
	_gate_btn = solid_box(Vector3(0.1, 0.12, 0.12), Vector3(HX - 0.08, 1.35, 1.2), pixel_material("gruen"), true) as Interactable
	_gate_btn.remove_meta("solid")
	_gate_btn.prompt_text = "Rolltor hochziehen"
	_gate_btn.interacted.connect(func(_p: Node) -> void: _open_gate())
	_dim(sign_plate("TOR OST", Vector3(HX, 2.5, 0), W, 0.16, "header"))
	# Notausgangsschilder leuchten (Notbeleuchtung)
	omni(Vector3(0, 2.6, HZ - 0.3), 0.5, 3.0, Color("3cff7a"))
	# --- Draußen: Hof mit Zufahrt
	solid_box(Vector3(18.0, 0.2, 44.0), Vector3(HX + 9.3, -0.1, -10.0), pixel_material("asphalt", 1.0), true)
	place("prop_laterne", Vector3(HX + 4.0, 0, 3.5), S)
	omni(Vector3(HX + 4.0, 3.6, 3.5), 1.2, 9.0, Color("ffd49a"))
	# --- Gabelstapler-Ladegerät brennt
	f_lader = fire_on(_charger, "E", "Ladegerät (Strom an!)", 1.0)
	set_tasks(["Brandmeldezentrale ablesen", "Ursache finden", "Strom abschalten (Not-Aus)", "Entstehungsbrand löschen", "Notruf 112", "Tor öffnen, Feuerwehr einweisen"])
	set_hints(["Die Brandmeldezentrale ist der rote Kasten an der Südwand, gleich neben dem Notruf-Telefon. Drück E und klick die Lupen an.",
		"Melder 07 hängt in der Ladezone Nordost, also hinten rechts in der Halle. Leuchte mit der Taschenlampe den Weg aus und geh hin.",
		"Der rot-gelbe Not-Aus-Hauptschalter hängt an der Nordwand bei der Ladezone. Drück E und dreh ihn mit der Maus auf 0.",
		"Elektrobrand: Der CO2-Löscher hängt an der Nordwand links vom Not-Aus. Halte die linke Maustaste und ziel auf die Glut unten am Ladegerät.",
		"Das rote Notruf-Telefon hängt an der Südwand direkt neben der Brandmeldezentrale. Drück E und wähl 112.",
		"Das Tor Ost ist in der Mitte der rechten Wand. Drück E am grünen Griff und zieh das Tor mit der Maus hoch. Dann sprich mit dem Einsatzleiter."])


func _dim(l: Label3D) -> void:
	## Nachts leuchten nur Notbeleuchtung und Anzeigen. Normale Schilder sieht man nur im Lampenlicht.
	l.shaded = true


func _attach_flashlight() -> void:
	if player == null or player.camera == null:
		return
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color("fff3d6")
	_lamp.light_energy = 3.0
	_lamp.spot_range = 16.0
	_lamp.spot_angle = 26.0
	_lamp.spot_attenuation = 0.8
	_lamp.position = Vector3(0.15, -0.15, 0)
	player.camera.add_child(_lamp)
	var near := OmniLight3D.new()
	near.light_energy = 0.25
	near.omni_range = 3.0
	player.camera.add_child(near)


func _on_start() -> void:
	_alarm_snd = Sfx.loop("alarm_loop", -12.0)


func _tick(_delta: float) -> void:
	if _led:
		_led.light_energy = 1.6 if fmod(_t, 1.0) < 0.5 and not f_lader.get("out", false) else 0.0
	if _bmz_led:
		_bmz_led.visible = fmod(_t, 0.8) < 0.5
	for i in _blue.size():
		(_blue[i] as OmniLight3D).light_energy = 3.0 if (int(_t * 4.0) + i) % 2 == 0 else 0.0
	if phase >= 1 and phase < 2 and not f_lader.get("out", false):
		var d := player.global_position.distance_to((f_lader["body"] as Node3D).global_position)
		if d < 4.5:
			phase = 2
			task_done(1)
			say("Löschi", ["Da! Das Ladegerät vom Gabelstapler qualmt und brennt. Das ist ein Entstehungsbrand.",
				"Bevor du löschst: Strom weg! Der Not-Aus für die Ladezone ist an der Nordwand."])


## Nachbau der Brandmeldezentrale für die Nahansicht: Gehäuse, Display, LEDs und Tasten (Vorderseite -Z).
func _bmz_model() -> Node3D:
	var root := Node3D.new()
	var parts: Array = [[Vector3(0.8, 0.6, 0.12), Vector3.ZERO, "c0302a"],
		[Vector3(0.62, 0.24, 0.01), Vector3(0, 0.09, -0.065), "141820"],
		[Vector3(0.05, 0.05, 0.02), Vector3(-0.3, -0.13, -0.07), "ff2a2a"],
		[Vector3(0.05, 0.05, 0.02), Vector3(-0.3, -0.21, -0.07), "4a4420"],
		[Vector3(0.05, 0.05, 0.02), Vector3(-0.3, -0.05 - 0.24, -0.07), "2fd35a"],
		[Vector3(0.13, 0.07, 0.03), Vector3(0.12, -0.2, -0.075), "e8e4da"],
		[Vector3(0.13, 0.07, 0.03), Vector3(0.29, -0.2, -0.075), "e8e4da"]]
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(str(p[2]))
		if str(p[2]) in ["ff2a2a", "2fd35a", "141820"]:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		mi.position = p[1]
		root.add_child(mi)
	for t: Array in [["FEUER\nMELDER 07\nLADEZONE NORDOST", Vector3(0, 0.09, -0.071), 0.042, Color("ff5a3a")],
			["BRANDMELDEZENTRALE", Vector3(0, 0.25, -0.061), 0.03, Color("ffffff")],
			["Feuer", Vector3(-0.21, -0.13, -0.061), 0.026, Color("ffffff")],
			["Störung", Vector3(-0.2, -0.21, -0.061), 0.026, Color("ffffff")],
			["Betrieb", Vector3(-0.2, -0.29, -0.061), 0.026, Color("ffffff")],
			["AKUSTIK\nAUS", Vector3(0.12, -0.2, -0.091), 0.02, Color("1d1f23")],
			["RÜCK-\nSTELLEN", Vector3(0.29, -0.2, -0.091), 0.02, Color("1d1f23")]]:
		var l := Label3D.new()
		l.text = t[0]
		l.font_size = 64
		l.pixel_size = float(t[2]) / 64.0
		l.modulate = t[3]
		l.position = t[1]
		l.rotation.y = PI
		l.shaded = false
		l.double_sided = false
		root.add_child(l)
	return root


func _read_bmz() -> void:
	if _bmz_read:
		say("Löschi", ["Die Zentrale zeigt: Melder 07, Ladezone Nordost."])
		return
	inspect(_bmz_model(), "Brandmeldezentrale", "Auf dem Display blinkt etwas. Schau genau hin: Welcher Melder hat ausgelöst? Klick die Lupen an.\nWas machst du dann?",
		[{"pos": Vector3(-0.72, 0.42, -1), "label": "Display", "text": "FEUER · MELDER 07 · LADEZONE NORDOST. Melder 07 hängt in der Ladezone, hinten rechts in der Halle."},
		 {"pos": Vector3(-0.97, -0.43, -1), "label": "Anzeigen", "text": "Die rote Anzeige Feuer leuchtet. Es ist ein Brandalarm und keine Störung."},
		 {"pos": Vector3(0.5, -0.65, -1), "label": "Tasten", "text": "Zwei Tasten: AKUSTIK AUS und RÜCKSTELLEN."}],
		["Alarm zurücksetzen, ist bestimmt ein Fehlalarm", "Merken, welcher Melder ausgelöst hat, und hingehen", "Nichts, ich warte, bis jemand kommt"], func(a: int) -> void:
			if a == 0:
				penalty(15, "Einen Alarm nie selbst zurücksetzen! Erst muss geklärt sein, was los ist. Das entscheidet die Feuerwehr.")
				return
			if a == 2:
				penalty(15, "Wer allein arbeitet, muss selbst handeln: nachsehen, wenn es gefahrlos geht, und Hilfe holen.")
				return
			_bmz_read = true
			phase = max(phase, 1)
			task_done(0)
			_bmz.prompt_text = "Brandmeldezentrale"
			Sfx.play("success", 1.0, -6.0)
			say("Löschi", ["Melder 07, Ladezone Nordost. Das ist hinten rechts in der Halle. Leuchte mit der Taschenlampe den Weg aus."]), true)


func _press_notaus() -> void:
	if not _power_on or _drag_apply.is_valid():
		return
	# Drehgriff mit der Maus von I (senkrecht) auf 0 (waagerecht) drehen
	drag("Not-Aus-Hauptschalter auf 0 drehen", Vector2.RIGHT, func(t: float) -> void:
		_switch_handle.rotation.z = -PI / 2.0 * t, _switch_off, 220.0, -_switch_handle.rotation.z / (PI / 2.0))


func _switch_off() -> void:
	if not _power_on:
		return
	_power_on = false
	_notaus.prompt_text = ""
	Sfx.play("ui_confirm")
	task_done(2)
	if not f_lader["out"]:
		f_lader["title"] = "Ladegerät"
		(f_lader["body"] as Interactable).prompt_text = "Brand (Ladegerät)"
	toast("Strom an der Ladezone ist aus.", 2.5)


func _on_fire_interact(fire: Dictionary) -> void:
	if _power_on:
		penalty(10, "Erst den Strom abschalten! Solange das Ladegerät Strom bekommt, brennt es immer wieder an. Der Not-Aus ist an der Nordwand.", fire)
		return
	try_extinguish(fire)


func _on_fire_out(_fire: Dictionary) -> void:
	task_done(3)
	if phase < 2:
		phase = 2
		task_done(1)
	say("Löschi", ["Gut gelöscht! Aber Akkus können sich wieder entzünden und giftige Gase bilden.",
		"Jetzt Abstand halten und den Notruf 112 absetzen. Das Telefon hängt neben der Brandmeldezentrale."])


func _call_112() -> void:
	if _called:
		say("Löschi", ["Die Feuerwehr ist unterwegs. Öffne das Tor Ost für die Zufahrt."])
		return
	if not f_lader["out"] and phase < 2:
		say("Löschi", ["Gute Idee, aber du weißt noch gar nicht, was los ist. Finde zuerst die Ursache, wenn es gefahrlos geht."])
		return
	var state := {"i": 0}
	var step := [Callable()]
	step[0] = func() -> void:
		var i: int = state["i"]
		if i >= CALL.size():
			_called = true
			task_done(4)
			_phone.prompt_text = ""
			Sfx.play("success", 1.0, -6.0)
			say("Löschi", ["Notruf abgesetzt. Die Feuerwehr kommt zum Tor Ost. Öffne das Rolltor, damit sie gleich hineinkann."])
			_truck_arrive()
			return
		var q: Dictionary = CALL[i]
		_dbg_answer = int(q["c"])
		choose("Notruf 112 · Leitstelle", str(q["q"]), q["a"] as Array, func(a: int) -> void:
			if a == int(q["c"]):
				Sfx.play("dialog_blip", 1.0, -6.0)
				state["i"] += 1
				step[0].call()
			else:
				strikes += 1
				time_left = maxf(time_left - 10.0, 1.0)
				Sfx.play("ui_error")
				say("Löschi", ["Nicht ganz. %s" % q["e"]], func() -> void: step[0].call()), "tablet")
	dial("112", func() -> void: step[0].call())


func _open_gate() -> void:
	if _gate_open:
		return
	if not _called:
		say("Löschi", ["Erst den Notruf absetzen. Dann das Tor für die Feuerwehr öffnen."])
		return
	if _drag_apply.is_valid():
		return
	# Rolltor von Hand hochziehen
	drag("Rolltor hochziehen", Vector2.UP, func(t: float) -> void:
		_gate.position.y = lerpf(1.1, 3.35, t), func() -> void:
			_gate_open = true
			_gate_btn.prompt_text = ""
			Sfx.play("ui_confirm")
			toast("Das Tor ist offen. Jetzt kann die Feuerwehr rein.", 3.0),
		300.0, inverse_lerp(1.1, 3.35, _gate.position.y))


func _truck_arrive() -> void:
	_truck = load_model("fahrzeug_feuerwehr")
	_truck.position = Vector3(HX + 8.0, 0, -30.0)
	_truck.rotation.y = yaw_for(S)
	add_child(_truck)
	_build_compartment()
	_horn = Sfx.loop("martinshorn_loop", -6.0)
	for k in 2:
		var b := OmniLight3D.new()
		b.light_color = Color("2a6cff")
		b.omni_range = 9.0
		b.position = Vector3(-0.6 + k * 1.2, 3.2, 0)
		_truck.add_child(b)
		_blue.append(b)
	var tw := create_tween()
	tw.tween_property(_truck, "position:z", -2.0, 9.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func() -> void:
		_truck_here = true
		if _horn:
			var ft := create_tween()
			ft.tween_property(_horn, "volume_db", -40.0, 1.2)
			ft.tween_callback(_horn.stop)
		# Die Mannschaft steigt aus: Einsatzleiter kommt zum Tor, Atemschutztrupp macht sich bereit, Maschinist an der Pumpe
		_ff = place("figur_feuerwehr", Vector3(HX + 6.4, 0, -1.0), W, "floor", "")
		npc_walk(_ff, [Vector3(HX + 2.6, 0, 0.8)], 1.8, func() -> void:
			if _tasks[5]["d"]:
				return
			_ff.collision_layer = 1
			_ff.prompt_text = "Einsatzleiter einweisen"
			_ff_mark = QuestMarker.attach(_ff), W)
		_ff.interacted.connect(func(_p: Node) -> void: _brief())
		for k in 2:
			var tr := place("figur_feuerwehr_trupp", Vector3(HX + 6.4, 0, -2.2 - k * 0.6), W, "floor", "", 1.0, null, false)
			_trupp.append(tr)
			npc_walk(tr, [Vector3(HX + 3.6 + k * 0.7, 0, 2.0 + k * 0.4)], 1.5, Callable(), W)
		_truck_parked()
		audit_late("m8_truck"))


func _brief() -> void:
	if not _gate_open:
		say("Einsatzleiter", ["Bitte das Tor öffnen, dann können wir rein!"])
		return
	choose("Feuerwehr einweisen", "Der Einsatzleiter fragt: Was ist los?",
		["Brand am Ladegerät des Gabelstaplers, Ladezone hinten rechts. Strom ist aus, mit CO2 gelöscht, der Akku raucht noch. Niemand mehr in der Halle.",
		"Da hinten irgendwo hat es gebrannt.", "Ich glaube, es war ein Fehlalarm."], func(a: int) -> void:
			if a != 0:
				penalty(10, "Die Feuerwehr braucht genaue Infos: Wo, was, was hast du schon getan, sind noch Menschen drin?")
				return
			if _alarm_snd:
				_alarm_snd.stop()
			_ff.prompt_text = ""
			if _ff_mark:
				_ff_mark.visible = false
			task_done(5)
			say("Einsatzleiter", ["Danke, das ist eine super Einweisung! Wir übernehmen.",
				"Bleib hier am Tor stehen und schau zu, wie wir loslegen. Du hast genug geleistet heute Nacht!"], _hose_start))


# ---------------------------------------------------------------- Geräteraum, Schlauch, Pumpe
func _tl(v: Vector3) -> Vector3:
	return _truck.to_global(v)


const TRUCK_COLS := {"hellgrau": "b9bcc2", "grau": "6f747c", "dunkelgrau": "3b3f46", "metall": "8d939c", "silber": "d5d9de", "rot": "c0302a"}
var _col_mats := {}


func _box_mesh(parent: Node3D, size: Vector3, pos: Vector3, col: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	if not _col_mats.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(TRUCK_COLS.get(col, "ffffff"))
		m.roughness = 0.8
		_col_mats[col] = m
	mi.material_override = _col_mats[col]
	mi.position = pos
	parent.add_child(mi)
	return mi


func _make_roll() -> Node3D:
	# Aufgerollter B-Schlauch: flache Scheibe mit Lagen und Kupplung
	var r := Node3D.new()
	var outer := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.24
	cm.height = 0.11
	cm.radial_segments = 12
	outer.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d8cfb8")
	outer.material_override = m
	r.add_child(outer)
	for rad: float in [0.17, 0.1]:
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = rad
		rm.bottom_radius = rad
		rm.height = 0.115
		rm.radial_segments = 12
		ring.mesh = rm
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color("b9ae94") if rad > 0.12 else Color("2a2c31")
		ring.material_override = mm
		r.add_child(ring)
	var cpl := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.045
	km.bottom_radius = 0.045
	km.height = 0.08
	cpl.mesh = km
	cpl.material_override = pixel_material("metall")
	cpl.rotation.x = PI / 2
	cpl.position = Vector3(0, 0, 0.26)
	r.add_child(cpl)
	return r


func _build_compartment() -> void:
	var lx := 1.26
	_side = 1.0 if _tl(Vector3(lx, 0, 0)).x < _tl(Vector3(-lx, 0, 0)).x else -1.0
	var root := Node3D.new()
	root.set_meta("audit_skip", true)
	_truck.add_child(root)
	# Rollläden vor dem Geräteraum G3 (Drehpunkt oben am Rollladenkasten)
	for s: float in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(s * 1.268, 2.7, 0.2)
		root.add_child(sh)
		_box_mesh(sh, Vector3(0.03, 1.5, 1.3), Vector3(0, -0.75, 0), "hellgrau")
		for k in 5:
			_box_mesh(sh, Vector3(0.03, 0.05, 1.3), Vector3(s * 0.022, -0.12 - k * 0.28, 0), "grau")
		_box_mesh(sh, Vector3(0.06, 0.05, 0.5), Vector3(s * 0.02, -1.45, 0), "dunkelgrau")
		if s == _side:
			_shutter = sh
	# Inhalt auf der Hallenseite: zwei B-Schläuche, Verteiler, Strahlrohre
	var xin := _side * 0.95
	for k in 2:
		var r := _make_roll()
		r.rotation.z = PI / 2
		r.position = Vector3(xin, 1.215 + 0.24, 0.2 - 0.3 + k * 0.6)
		root.add_child(r)
		if k == 0:
			_roll = r
	_box_mesh(root, Vector3(0.3, 0.12, 0.22), Vector3(xin, 1.955, 0.0), "metall")      # Verteiler
	for k in 3:
		_box_mesh(root, Vector3(0.12, 0.05, 0.05), Vector3(xin + _side * 0.15, 1.96, -0.07 + k * 0.07), "silber")
	for k in 2:
		_box_mesh(root, Vector3(0.07, 0.07, 0.42), Vector3(xin - _side * 0.05, 1.95, 0.45 - k * 0.12), "dunkelgrau")  # Strahlrohre
	_comp_light = OmniLight3D.new()
	_comp_light.light_color = Color("fff2cc")
	_comp_light.omni_range = 2.2
	_comp_light.light_energy = 0.0
	_comp_light.position = Vector3(_side * 1.0, 2.5, 0.2)
	root.add_child(_comp_light)


func _truck_parked() -> void:
	# Fahrzeug ist fest: Man läuft nicht mehr hindurch
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.5, 3.0, 8.0)
	cs.shape = bs
	cs.position = Vector3(0, 1.5, 0)
	body.add_child(cs)
	body.set_meta("audit_skip", true)
	_truck.add_child(body)
	# Maschinist wartet am Druckabgang
	var pump := _tl(Vector3(_side * 1.42, 0, 1.7))
	var mpos := _tl(Vector3(_side * 2.05, 0, 2.4))
	_ma = place("figur_feuerwehr_maschinist", mpos, (pump - mpos).normalized(), "floor", "", 1.0, null, false)
	_ma.set_meta("audit_skip", true)


func _hose_start() -> void:
	## Ablauf ohne Spieler-Eingaben: Maschinist öffnet G3, holt den B-Schlauch, kuppelt ihn an, der Schlauch wird ausgerollt.
	_hose_phase = 1
	hud.toast("Die Feuerwehr legt los. Schau zu!", 3.5)
	var at_comp := _tl(Vector3(_side * 1.9, 0, 0.2))
	var at_pump := _tl(Vector3(_side * 1.9, 0, 1.7))
	var face_truck := (_tl(Vector3.ZERO) - _tl(Vector3(_side, 0, 0))).normalized()
	face_truck.y = 0.0
	npc_walk(_ma, [at_comp], 1.4, func() -> void:
		_open_compartment(func() -> void:
			_take_roll(func() -> void:
				npc_walk(_ma, [at_pump], 1.2, func() -> void:
					_couple(), face_truck))), face_truck)


func _open_compartment(then: Callable) -> void:
	_hose_phase = 2
	Sfx.play("interact", 0.55)
	Sfx.play("ui_click", 0.6, -4.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.4)
	tw.tween_property(_shutter, "scale:y", 0.05, 1.1)
	tw.parallel().tween_property(_comp_light, "light_energy", 0.5, 0.6)
	tw.tween_interval(0.4)
	tw.tween_callback(then)


func _take_roll(then: Callable) -> void:
	_hose_phase = 3
	Sfx.play("pickup", 0.8, -6.0)
	# Der Maschinist zieht die Rolle heraus und trägt sie vor dem Bauch
	var g := _roll.global_transform
	_roll.reparent(self)
	_roll.global_transform = g
	var hold := _ma.global_transform * Vector3(0, 1.05, -0.38)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_roll, "global_position", hold, 0.6)
	tw.parallel().tween_property(_roll, "rotation", Vector3(0, _ma.rotation.y, PI / 2), 0.6)
	tw.tween_callback(func() -> void:
		_roll.reparent(_ma)
		then.call())


func _couple() -> void:
	_hose_phase = 4
	Sfx.play("ui_click", 0.7)
	Sfx.play("interact", 1.2)
	# Rolle wird am Druckabgang angesetzt und rollt dann über den Hof bis zum Verteiler vor dem Tor aus
	var p0 := _tl(Vector3(_side * 1.48, 0.96, 1.7))
	var p1 := _tl(Vector3(_side * 1.75, 0.05, 1.7))
	var pts: Array = [p0, p1, Vector3(HX + 4.8, 0.05, -1.4), Vector3(HX + 3.4, 0.05, 1.9), Vector3(HX + 1.9, 0.05, 2.0)]
	var verteiler := Node3D.new()
	verteiler.set_meta("audit_skip", true)
	add_child(verteiler)
	verteiler.position = Vector3(HX + 1.6, 0, 2.0)
	_box_mesh(verteiler, Vector3(0.36, 0.14, 0.24), Vector3(0, 0.07, 0), "metall")
	for k in 3:
		_box_mesh(verteiler, Vector3(0.05, 0.08, 0.05), Vector3(-0.12 + k * 0.12, 0.17, 0), "rot")
	verteiler.visible = false
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i + 1] as Vector3).distance_to(pts[i])
	var lay := func(t: float, th: float) -> Vector3:
		if _hose:
			_hose.queue_free()
		var left := total * t
		var part: Array = [pts[0]]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var l := a.distance_to(b)
			if left >= l:
				part.append(b)
				left -= l
			else:
				part.append(a.lerp(b, left / l))
				break
		_hose = cable(part, Color("d8cfb8"), th)
		return part[-1]
	# Die Rolle rollt vor dem Schlauchende her und wird dabei kleiner
	var g := _roll.global_transform
	_roll.reparent(self)
	_roll.global_transform = g
	_roll.rotation = Vector3(0, 0, PI / 2)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var tip: Vector3 = lay.call(t, 0.05)
		_roll.global_position = tip + Vector3(0, 0.24 * (1.0 - t) + 0.02, 0)
		_roll.scale = Vector3.ONE * maxf(1.0 - t * 0.85, 0.15)
		_roll.rotate_object_local(Vector3.UP, 0.25), 0.0, 1.0, 3.0)
	tw.tween_callback(func() -> void:
		_roll.visible = false
		verteiler.visible = true
		Sfx.play("pickup", 0.8)
		hud.toast("Maschinist: Gekuppelt! Wasser marsch!", 3.0)
		Sfx.play("spray", 0.5, -6.0)
		# Schlauch füllt sich mit Wasser und wird prall
		var fill := create_tween()
		fill.tween_method(func(th: float) -> void: lay.call(1.0, th), 0.05, 0.09, 1.2)
		fill.tween_interval(0.8)
		fill.tween_callback(_crew_go_in))


func _crew_go_in() -> void:
	for k in _trupp.size():
		npc_walk(_trupp[k], [Vector3(HX + 1.0, 0, 0.3 - k * 0.5), Vector3(HX - 1.5, 0, -k * 0.5), Vector3(8.2 - k * 0.6, 0, -3.2)], 1.6)
	say("Einsatzleiter", ["Angriffstrupp: Akku kühlen, Halle kontrollieren! Und dir nochmal danke, mit deiner Einweisung ging das richtig schnell."], func() -> void:
		finish(true, "Mission 8 bestanden", ["Allein in der Nachtschicht hast du alles richtig gemacht: Anzeige gelesen, Ursache gefunden, Strom aus, gelöscht, Notruf und die Feuerwehr genau eingewiesen.",
			"Merke: Brandmeldeanlage nie selbst zurücksetzen. Bei Elektrobränden erst den Strom weg. Die Feuerwehr an der Zufahrt erwarten."]))


func _debug_auto() -> void:
	_dbg_answer = 1
	_read_bmz()
	await get_tree().create_timer(0.6).timeout
	while _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	player.global_position = Vector3(8.0, 0.05, -2.0)
	await get_tree().create_timer(0.6).timeout
	while _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	_press_notaus()
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
	print("M8 switch power_on=%s rot=%.2f" % [_power_on, _switch_handle.rotation.z])
	set_held("co2")
	_on_fire_interact(f_lader)
	await get_tree().create_timer(0.6).timeout
	while _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	_call_112()
	while not _called:
		await get_tree().create_timer(0.2).timeout
	_open_gate()
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
	print("M8 gate open=%s y=%.2f" % [_gate_open, _gate.position.y])
	await get_tree().create_timer(0.5).timeout
	player.global_position = Vector3(HX - 1.2, 0.05, 0)
	await get_tree().physics_frame
	print("PASS m8 tor blocked=%s" % player.test_move(player.global_transform, Vector3(4.0, 0, 0)))
	while not _truck_here:
		await get_tree().create_timer(0.3).timeout
	_dbg_answer = 0
	_brief()


func _dbg_cam(from: Vector3, to: Vector3) -> void:
	super(from, to)
	# Testbild wie aus Spielersicht: Taschenlampe an der Testkamera
	var cam := get_viewport().get_camera_3d()
	if _lamp and cam:
		_lamp.reparent(cam, false)
