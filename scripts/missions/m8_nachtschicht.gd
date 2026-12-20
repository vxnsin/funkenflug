extends MissionBase
## M8 Nachtschicht (Lager bei Nacht): Die Brandmeldeanlage schlägt an. Mit der Taschenlampe die Ursache finden,
## Strom an der Ladezone abschalten, Entstehungsbrand am Ladegerät löschen, 112 rufen, Tor öffnen, Feuerwehr einweisen.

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
	var np := solid_box(Vector3(0.34, 0.34, 0.04), Vector3(6.3, 1.4, -HZ + 0.02), pixel_material("wand_gelb"), false)
	np.set_meta("audit_skip", true)
	_notaus = solid_box(Vector3(0.18, 0.18, 0.12), Vector3(6.3, 1.4, -HZ + 0.1), pixel_material("rot"), true) as Interactable
	_notaus.remove_meta("solid")
	_notaus.prompt_text = "Not-Aus Ladezone drücken"
	_notaus.interacted.connect(func(_p: Node) -> void: _press_notaus())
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
	_gate_btn.prompt_text = "Rolltor öffnen"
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


func _read_bmz() -> void:
	if _bmz_read:
		say("Löschi", ["Die Zentrale zeigt: Melder 07, Ladezone Nordost."])
		return
	choose("Brandmeldezentrale", "Auf dem Display blinkt: FEUER · MELDER 07 · LADEZONE NORDOST.\nWas machst du?",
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
			say("Löschi", ["Melder 07, Ladezone Nordost. Das ist hinten rechts in der Halle. Leuchte mit der Taschenlampe den Weg aus."]))


func _press_notaus() -> void:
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
	_gate_open = true
	_gate_btn.prompt_text = ""
	Sfx.play("ui_confirm")
	var tw := create_tween()
	tw.tween_property(_gate, "position:y", 3.35, 2.5)


func _truck_arrive() -> void:
	_truck = load_model("fahrzeug_feuerwehr")
	_truck.position = Vector3(HX + 8.0, 0, -30.0)
	_truck.rotation.y = yaw_for(S)
	add_child(_truck)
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
			_ff.collision_layer = 1
			_ff.prompt_text = "Einsatzleiter einweisen"
			_ff_mark = QuestMarker.attach(_ff), W)
		_ff.interacted.connect(func(_p: Node) -> void: _brief())
		for k in 2:
			var tr := place("figur_feuerwehr_trupp", Vector3(HX + 6.4, 0, -2.2 - k * 0.6), W, "floor", "", 1.0, null, false)
			_trupp.append(tr)
			npc_walk(tr, [Vector3(HX + 3.6 + k * 0.7, 0, 2.0 + k * 0.4)], 1.5, Callable(), W)
		var ma := place("figur_feuerwehr_maschinist", Vector3(HX + 6.3, 0, 1.6), E, "floor", "", 1.0, null, false)
		ma.set_meta("audit_skip", true)
		# B-Schlauch von der Pumpe bis vor das Tor
		cable([Vector3(HX + 6.7, 0.5, 1.2), Vector3(HX + 6.5, 0.04, 1.4), Vector3(HX + 5.0, 0.04, 2.9), Vector3(HX + 2.2, 0.04, 2.6), Vector3(HX + 1.2, 0.04, 1.6)], Color("d8cfb8"), 0.07)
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
			for k in _trupp.size():
				npc_walk(_trupp[k], [Vector3(HX + 1.0, 0, 0.3 - k * 0.5), Vector3(HX - 1.5, 0, -k * 0.5), Vector3(8.2 - k * 0.6, 0, -3.2)], 1.6)
			say("Einsatzleiter", ["Danke, das ist eine super Einweisung! Wir übernehmen. Angriffstrupp: Akku kühlen, Halle kontrollieren!"], func() -> void:
				finish(true, "Mission 8 bestanden", ["Allein in der Nachtschicht hast du alles richtig gemacht: Anzeige gelesen, Ursache gefunden, Strom aus, gelöscht, Notruf, Feuerwehr eingewiesen.",
					"Merke: Brandmeldeanlage nie selbst zurücksetzen. Bei Elektrobränden erst den Strom weg. Die Feuerwehr an der Zufahrt erwarten."])))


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
	set_held("co2")
	_on_fire_interact(f_lader)
	await get_tree().create_timer(0.6).timeout
	while _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	_call_112()
	while not _called:
		await get_tree().create_timer(0.2).timeout
	_open_gate()
	await get_tree().create_timer(3.0).timeout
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
