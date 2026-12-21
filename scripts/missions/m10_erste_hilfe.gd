extends MissionBase
## M10 Erste Hilfe bei Verbrennungen (Modul 7 "Erste Hilfe im Brandfall"), Kantine der BrandNeu Versand GmbH.
## Lage 1: Herr Yilmaz hat sich an der Pfanne die Hand verbrannt. Herd aus, kühlen (handwarm, 10 Minuten, kein Eis,
## keine Hausmittel), Wunde keimfrei abdecken, Mullbinde locker wickeln, Notruf 112.
## Lage 2: Die Schürze von Frau Brandt fängt Feuer. Stoppen, Löschdecke von oben nach unten, Decke wieder ab,
## kurz kühlen, Rettungsdecke. Danach übernimmt der Rettungsdienst.
## Die Nahansichten (Kühlen, Verbinden) sind Mitmach-Spiele in m10_hand_game.gd.
## Testeinstiege: LNA_DEBUG=m10:kuehlen | m10:halten | m10:verband | m10:wickeln | m10:brandt | m10:liegen

const HandGame := preload("res://scripts/missions/m10_hand_game.gd")

const NOTRUF := [
	{"q": "Notruf 112. WO ist der Notfall?", "a": ["In der Firma", "BrandNeu Versand GmbH, Kantine im Erdgeschoss", "Bei uns in der Küche"], "c": 1,
		"e": "Genauer Ort mit Firma, Gebäude und Stockwerk. Dann findet der Rettungsdienst sofort hin."},
	{"q": "WAS ist passiert?", "a": ["Ein Kollege hat sich an einer heißen Pfanne die Hand verbrannt", "Irgendwas mit Feuer", "Es ist schon alles gut"], "c": 0,
		"e": "Kurz und klar: Was ist passiert, wodurch?"},
	{"q": "WIE VIELE Verletzte gibt es, und WELCHE Verletzungen?", "a": ["Weiß ich nicht", "Ganz viele", "Eine Person, ansprechbar, Hand verbrannt mit Brandblasen. 10 Minuten gekühlt und keimfrei verbunden"], "c": 2,
		"e": "Die Leitstelle schickt die passende Hilfe und weiß, was schon getan wurde."},
	{"q": "Und dann?", "a": ["Auflegen und weiterarbeiten", "Auf Rückfragen warten. Die Leitstelle beendet das Gespräch"], "c": 1,
		"e": "Nie selbst auflegen. Die Leitstelle hat oft noch Fragen oder gibt dir Tipps."},
]
const QUIZ := [
	{"q": "Womit kühlst du eine kleine Verbrennung an der Hand?", "a": ["Mit Eiswürfeln aus dem Gefrierfach", "Unter fließendem, handwarmem Wasser, etwa 20 Grad, rund 10 Minuten", "Mit Butter oder Mehl"], "c": 1,
		"e": "Handwarmes Wasser holt die Hitze raus. Eis schädigt die Haut zusätzlich, Hausmittel verschmutzen die Wunde."},
	{"q": "Auf der Haut sind Brandblasen. Was ist richtig?", "a": ["Aufstechen, damit es schneller heilt", "Zahnpasta drauf, das kühlt", "Nicht öffnen, keimfrei abdecken und locker verbinden"], "c": 2,
		"e": "Die Blase schützt vor Keimen. Eine keimfreie Wundauflage und ein lockerer Verband sind richtig."},
	{"q": "Die Kleidung einer Person brennt. Was tust du?", "a": ["Person stoppen, Löschdecke von oben nach unten, Flammen ersticken", "Die Person rennen lassen, damit der Wind löscht", "Mit dem Feuerlöscher ins Gesicht sprühen"], "c": 0,
		"e": "Rennen facht das Feuer an. Die Decke von oben nach unten hält die Flammen vom Gesicht fern. Danach die Decke wieder abnehmen."},
]

var phase: int = 1
var _herd_a: Interactable
var _herd_b: Interactable
var _herd_on: bool = true
var _knob: Node3D
var _heat: OmniLight3D
var _steam: Node3D
var _yilmaz: Interactable
var _y_state: String = "herd"    # herd, sink, table, done
var _talked: bool = false
var _spuele: Interactable
var _lever: Node3D
var _stream: MeshInstance3D
var _tap_open: bool = false
var _cooled: bool = false
var _kasten: Interactable
var _kasten_tisch: Interactable
var _kasten_seen: bool = false
var _dressed: bool = false
var _called: bool = false
var _t1: Interactable
var _traps: Array = []
# Lage 2
var _brandt: Interactable
var _b_state: String = "away"    # away, walking, cooking, burning, running, stopped, out, cover_off, cooled, rescue
var _b_fire: Dictionary = {}
var _b_target: Vector3 = Vector3.ZERO
var _cloth: MeshInstance3D
var _decke: Interactable
var _sani: Interactable
var _head_dir: Vector3 = Vector3(0, 0, 1)


func _setup() -> void:
	index = 9
	title = "Erste Hilfe bei Verbrennungen"
	time_limit = 420.0
	HX = 7.0
	HZ = 5.0
	H = 3.0
	floor_kind = "fliese"
	wall_kind = "wand"


func _intro() -> Array:
	return ["Frau Funke", ["Mittagspause in der Kantine, %s. Heute geht es um Erste Hilfe im Brandfall." % Game.player_name,
		"Verbrennungen passieren schnell, gerade in der Küche. Wer dann ruhig bleibt und das Richtige tut, hilft sehr.",
		"Du packst heute selbst mit an: Dinge mit der Maus aufdrehen, auflegen und wickeln. Wenn du nicht weiterweißt, drück H für einen Tipp."]]


func _build() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.background_color = Color("8fc4ea")
	sign_plate("KANTINE", Vector3(4.6, 2.6, -HZ), S, 0.24, "room")
	# Fliesenspiegel hinter der Küchenzeile
	var bs := solid_box(Vector3(7.4, 0.7, 0.03), Vector3(-3.1, 1.25, -HZ + 0.015), pixel_material("fliese", 4.0), false)
	bs.set_meta("audit_skip", true)
	# --- Küchenzeile an der Nordwand
	var ks := place("deko_kuehlschrank", Vector3(-6.3, 0, -HZ), S, "wall_floor", "")
	_herd_a = place("moebel_herd", Vector3(-5.1, 0, -HZ), S, "wall_floor", "Herdschalter auf 0 drehen")
	_herd_a.interacted.connect(func(_p: Node) -> void: _herd_click())
	_herd_b = place("moebel_herd", Vector3(-4.0, 0, -HZ), S, "wall_floor", "")
	var ha := combined_aabb(_herd_a, self)
	var pfanne := place("moebel_pfanne", Vector3(ha.get_center().x, 0, ha.get_center().z), S, "top", "", 1.0, _herd_a, false)
	_heat = omni(Vector3(ha.get_center().x, ha.end.y + 0.25, ha.get_center().z), 0.9, 2.0, Color("ff6a2a"))
	_steam = smoke_cloud(Vector3(ha.get_center().x, top_of(pfanne) + 0.3, ha.get_center().z), 0.35)
	_steam.set_meta("audit_skip", true)
	_knob = _make_knob(Vector3(ha.end.x - 0.12, ha.end.y - 0.12, ha.end.z + 0.012))
	var hb := combined_aabb(_herd_b, self)
	place("moebel_topf_oel", Vector3(hb.get_center().x, 0, hb.get_center().z), S, "top", "", 1.0, _herd_b, false)
	_make_knob(Vector3(hb.end.x - 0.12, hb.end.y - 0.12, hb.end.z + 0.012))
	# Arbeitsplatte mit Hausmitteln (Fallen)
	var korpus := solid_box(Vector3(1.3, 0.86, 0.6), Vector3(-2.75, 0.43, -HZ + 0.3), pixel_material("hell"))
	var platte := solid_box(Vector3(1.34, 0.05, 0.64), Vector3(-2.75, 0.885, -HZ + 0.32), pixel_material("holz_hell", 3.0))
	platte.set_meta("support_for", korpus)
	var py := 0.91
	_trap(solid_box(Vector3(0.16, 0.07, 0.1), Vector3(-3.2, py + 0.035, -HZ + 0.32), _mat("f3d36b")) as Interactable, "Butter auf die Wunde schmieren",
		"Keine Butter! Fett hält die Hitze in der Haut fest und verschmutzt die Wunde. Kühlen geht nur mit handwarmem Wasser.")
	_trap(solid_box(Vector3(0.14, 0.24, 0.1), Vector3(-2.8, py + 0.12, -HZ + 0.3), _mat("efe9da")) as Interactable, "Mehl drüberstreuen",
		"Kein Mehl! Es klebt in der Wunde, hält die Hitze fest und bringt Keime hinein. Richtig ist handwarmes, fließendes Wasser.")
	_trap(solid_box(Vector3(0.2, 0.035, 0.05), Vector3(-2.35, py + 0.018, -HZ + 0.36), _mat("f4f4f2")) as Interactable, "Zahnpasta auftragen",
		"Keine Zahnpasta! Sie kühlt nur scheinbar, reizt die Wunde und muss später mühsam herausgewaschen werden.")
	var cap := solid_box(Vector3(0.04, 0.04, 0.04), Vector3(-2.23, py + 0.02, -HZ + 0.36), _mat("d62828"), false)
	cap.set_meta("audit_skip", true)
	_spuele = place("moebel_spuele", Vector3(-1.45, 0, -HZ), S, "wall_floor", "")
	_spuele.interacted.connect(func(_p: Node) -> void: _tap_click())
	var sa := combined_aabb(_spuele, self)
	_lever = Node3D.new()
	_lever.position = Vector3(sa.get_center().x + 0.18, sa.end.y + 0.02, sa.position.z + 0.12)
	_lever.set_meta("audit_skip", true)
	add_child(_lever)
	var lv := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.035, 0.035, 0.2)
	lv.mesh = lbm
	lv.material_override = pixel_material("metall", 6.0)
	lv.position = Vector3(0, 0.02, 0.09)
	_lever.add_child(lv)
	var lb := MeshInstance3D.new()
	var lcm := CylinderMesh.new()
	lcm.top_radius = 0.035
	lcm.bottom_radius = 0.045
	lcm.height = 0.05
	lcm.radial_segments = 10
	lb.mesh = lcm
	lb.material_override = pixel_material("metall", 6.0)
	lb.position = Vector3(0, -0.005, 0)
	_lever.add_child(lb)
	_stream = MeshInstance3D.new()
	var scm := CylinderMesh.new()
	scm.top_radius = 0.022
	scm.bottom_radius = 0.03
	scm.height = 0.32
	scm.radial_segments = 8
	_stream.mesh = scm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.62, 0.85, 1.0, 0.7)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.emission_enabled = true
	wm.emission = Color("9ad7ff")
	wm.emission_energy_multiplier = 0.4
	_stream.material_override = wm
	_stream.position = Vector3(sa.get_center().x, sa.end.y - 0.12, sa.get_center().z - 0.02)
	_stream.visible = false
	_stream.set_meta("audit_skip", true)
	add_child(_stream)
	var k2 := solid_box(Vector3(1.9, 0.86, 0.6), Vector3(0.55, 0.43, -HZ + 0.3), pixel_material("hell"))
	var p2 := solid_box(Vector3(1.94, 0.05, 0.64), Vector3(0.55, 0.885, -HZ + 0.32), pixel_material("holz_hell", 3.0))
	p2.set_meta("support_for", k2)
	place("deko_mikrowelle", Vector3(0.05, 0, -HZ + 0.3), S, "top", "", 1.0, p2, false)
	place("moebel_kaffeemaschine", Vector3(1.15, 0, -HZ + 0.3), S, "top", "", 1.0, p2, false)
	place("moebel_haengeschrank", Vector3(0.55, 2.0, -HZ), S, "wall", "", 1.0, null, false)
	place("moebel_wasserspender", Vector3(2.4, 0, -HZ), S, "wall_floor")
	place("moebel_pflanze", Vector3(HX - 0.6, 0, -HZ + 0.6), S, "floor", "", 1.4)
	place("deko_bilderrahmen", Vector3(4.6, 1.65, -HZ), S, "wall", "", 1.0, null, false)
	# Kühlschrank: Eiswürfel im Gefrierfach (Falle)
	ks.interacted.connect(func(_p: Node) -> void: _trap_use(ks))
	_traps.append(ks)
	ks.set_meta("trap_prompt", "Eiswürfel aus dem Gefrierfach holen")
	ks.set_meta("trap_text", "Kein Eis! Eis ist viel zu kalt: Die Haut unterkühlt, das Gewebe wird noch mehr geschädigt. Kühle mit handwarmem, fließendem Wasser, etwa 20 Grad.")
	# --- Westwand: Erste-Hilfe-Kasten, Löschdecke, Feuerlöscher
	_kasten = place("moebel_erste_hilfe_kasten", Vector3(-HX, 1.45, -2.2), E, "wall", "")
	_kasten.interacted.connect(func(_p: Node) -> void: _kasten_click())
	sign_plate("ERSTE HILFE", Vector3(-HX, 2.15, -2.2), E, 0.13, "rescue")
	_decke = make_pickup("decke", Vector3(-HX, 1.3, 0.3), E, 2.2, "wall")
	sign_plate("LÖSCHDECKE", Vector3(-HX, 1.95, 0.3), E, 0.13, "fire")
	make_pickup("abc", Vector3(-HX, 0.9, 2.4), E, 1.2, "wall")
	place("schild_loescher", Vector3(-HX, 1.75, 2.4), E, "wall", "", 1.0, null, false)
	# --- Ostwand
	place("schild_fluchtplan", Vector3(HX, 1.5, -2.2), W, "wall", "", 1.2, null, false)
	place("schild_brandschutzordnung", Vector3(HX, 1.5, 0.2), W, "wall", "", 1.0, null, false)
	place("deko_wanduhr", Vector3(HX, 2.35, 2.4), W, "wall", "", 1.0, null, false)
	# --- Essbereich
	_t1 = place("moebel_esstisch", Vector3(-3.6, 0, 1.2), S)
	for tp: Vector3 in [Vector3(2.0, 0, -1.4), Vector3(4.9, 0, -1.4), Vector3(2.0, 0, 2.0), Vector3(4.9, 0, 2.0)]:
		var t := place("moebel_esstisch", tp, S)
		for dz: float in [-0.8, 0.8]:
			for dx: float in [-0.4, 0.4]:
				place("deko_stuhl_schlicht", Vector3(tp.x + dx, 0, tp.z + dz), N if dz > 0 else S, "floor", "", 1.0, null, false)
		if tp.x < 3.0 and tp.z < 0.0:
			place("deko_kaffeetasse", Vector3(tp.x - 0.3, 0, tp.z), S, "top", "", 1.0, t, false)
	place("deko_stuhl_schlicht", Vector3(-3.6, 0, 2.0), N, "floor", "", 1.0, null, false)
	place("moebel_pflanze", Vector3(-HX + 0.6, 0, HZ - 0.6), S, "floor", "", 1.4)
	place("moebel_papierkorb", Vector3(HX - 0.5, 0, HZ - 0.5), S, "floor", "", 1.0, null, false)
	# --- Figuren
	_yilmaz = place("figur_kollege", Vector3(ha.get_center().x, 0, -HZ + 1.25), S, "floor", "Herrn Yilmaz helfen")
	_yilmaz.interacted.connect(func(_p: Node) -> void: _yilmaz_click())
	_brandt = place("figur_kollegin", Vector3(0, 0, HZ + 1.6), N, "floor", "")
	_brandt.visible = false
	_brandt.collision_layer = 0
	_brandt.set_meta("audit_skip", true)
	_brandt.interacted.connect(func(_p: Node) -> void: _brandt_act())
	_sani = place("figur_ersthelfer", Vector3(0.5, 0, HZ + 1.6), N, "floor", "")
	_sani.visible = false
	_sani.collision_layer = 0
	_sani.set_meta("audit_skip", true)
	set_tasks(["Herd ausschalten: Schalter auf 0", "Zu Herrn Yilmaz gehen", "Wasserhahn an der Spüle aufdrehen", "Hand 10 Minuten handwarm kühlen"])
	set_hints(["Der Herd mit der heißen Pfanne steht hinten links an der Wand. Schau auf den Herd, drück E und dreh den Schalter mit der Maus nach links auf 0.",
		"Herr Yilmaz steht vor dem Herd und hält sich die Hand. Geh zu ihm und drück E.",
		"Die Spüle ist an der hinteren Wand in der Mitte. Drück E und zieh den Hebel mit der Maus nach rechts.",
		"Stell den Regler in den grünen Bereich (handwarm, etwa 20 Grad), nimm den Ring ab und halte die Hand mit gedrückter Maustaste in den Wasserstrahl."])
	var dbg := OS.get_environment("LNA_DEBUG")
	if dbg.begins_with("m10:"):
		_dbg_m10.call_deferred(dbg.substr(4))


func _mat(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.8
	return m


## Drehschalter vorne am Herd (zeigt erst auf Stufe 3, muss auf 0).
func _make_knob(pos: Vector3) -> Node3D:
	var k := Node3D.new()
	k.position = pos
	k.set_meta("audit_skip", true)
	add_child(k)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.045
	cm.height = 0.025
	cm.radial_segments = 12
	disc.mesh = cm
	disc.material_override = pixel_material("dunkel")
	disc.rotation.x = PI / 2.0
	k.add_child(disc)
	var mark := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.012, 0.05, 0.012)
	mark.mesh = mm
	var mw := StandardMaterial3D.new()
	mw.albedo_color = Color("ff5a3a")
	mw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = mw
	mark.position = Vector3(0, 0.022, 0.016)
	k.add_child(mark)
	k.rotation.z = -PI * 0.75
	return k


func _trap(b: Interactable, prompt: String, text: String) -> void:
	b.remove_meta("solid")
	b.prompt_text = ""
	b.set_meta("trap_prompt", prompt)
	b.set_meta("trap_text", text)
	b.interacted.connect(func(_p: Node) -> void: _trap_use(b))
	_traps.append(b)


func _set_traps(on: bool) -> void:
	for t: Interactable in _traps:
		t.prompt_text = str(t.get_meta("trap_prompt")) if on else ""


func _trap_use(b: Interactable) -> void:
	if b.prompt_text == "" or _cooled:
		return
	b.prompt_text = ""
	penalty(15, str(b.get_meta("trap_text")))


func _is_auto() -> bool:
	var d := OS.get_environment("LNA_DEBUG")
	return d == "auto" or d.begins_with("loop:")


# ---------------------------------------------------------------- Lage 1: Herr Yilmaz
func _on_start() -> void:
	await get_tree().create_timer(0.4).timeout
	if not running or OS.get_environment("LNA_DEBUG").begins_with("m10:"):
		return
	Sfx.play("ui_error")
	say("Herr Yilmaz", ["Aaah! Meine Hand! Ich hab an den Griff der heißen Pfanne gefasst. Das brennt wie verrückt!"],
		func() -> void: say("Löschi", ["Schnell, aber mit Köpfchen: Erst sorgst du dafür, dass dir selbst nichts passiert. Der Herd ist noch an!"]))


func _herd_click() -> void:
	if not _herd_on:
		return
	drag("Herdschalter auf 0 drehen", Vector2.LEFT, func(t: float) -> void:
		_knob.rotation.z = lerpf(-PI * 0.75, 0.0, t)
		_heat.light_energy = 0.9 * (1.0 - t), func() -> void:
			_herd_off(), 240.0, inverse_lerp(-PI * 0.75, 0.0, _knob.rotation.z))


func _herd_off() -> void:
	if not _herd_on:
		return
	_herd_on = false
	_herd_a.prompt_text = ""
	_heat.visible = false
	if is_instance_valid(_steam):
		_steam.visible = false
	Sfx.play("ui_confirm")
	task_done(0)
	_set_traps(true)
	toast("Herd aus. Jetzt kann sich niemand mehr verbrennen. Hilf Herrn Yilmaz!", 3.5)


func _yilmaz_click() -> void:
	match _y_state:
		"herd":
			if _herd_on:
				say("Löschi", ["Moment! Erst den Herd ausschalten. Eigenschutz geht vor, sonst verbrennt sich gleich noch jemand.",
					"Schau auf den Herd und drück E."])
				return
			if _talked:
				return
			_talked = true
			choose("Herr Yilmaz hat Schmerzen", "Seine Hand ist rot, es bilden sich schon Blasen. Was tust du als Erstes?",
				["Eiswürfel aus dem Gefrierfach drauflegen", "Die Hand sofort unter fließendes, handwarmes Wasser halten", "Butter draufschmieren, das hilft bestimmt"],
				func(a: int) -> void:
					if a == 0:
						_talked = false
						penalty(15, "Kein Eis! Eis ist viel zu kalt und schädigt die Haut zusätzlich. Richtig: fließendes, handwarmes Wasser, etwa 20 Grad.")
						return
					if a == 2:
						_talked = false
						penalty(15, "Keine Hausmittel wie Butter, Mehl oder Zahnpasta! Sie halten die Hitze fest und verschmutzen die Wunde. Richtig: handwarmes Wasser.")
						return
					task_done(1)
					say("Herr Yilmaz", ["Okay. Ich komm mit zur Spüle."], func() -> void:
						var sa := combined_aabb(_spuele, self)
						npc_walk(_yilmaz, [Vector3(_yilmaz.global_position.x + 0.4, 0, -HZ + 1.4), Vector3(sa.get_center().x - 0.45, 0, -HZ + 1.0)], 1.6, func() -> void:
							_y_state = "sink"
							_spuele.prompt_text = "Wasserhahn aufdrehen"
							toast("Dreh das Wasser an der Spüle auf.", 3.0), N)))
		"sink":
			say("Herr Yilmaz", ["Mach bitte das Wasser an, schnell!"])
		"table":
			if _kasten_seen and not _dressed:
				_dress()
			elif not _kasten_seen:
				say("Herr Yilmaz", ["Hast du was zum Verbinden? Der Erste-Hilfe-Kasten hängt da drüben an der Wand."])


func _tap_click() -> void:
	if _y_state != "sink" or _tap_open:
		return
	drag("Wasserhahn aufdrehen", Vector2.RIGHT, func(t: float) -> void:
		_lever.rotation.y = -t * 1.2
		_stream.visible = t > 0.15
		_stream.scale = Vector3(0.5 + 0.5 * t, 1.0, 0.5 + 0.5 * t), func() -> void:
			_tap_on(), 220.0, -_lever.rotation.y / 1.2)


func _tap_on() -> void:
	if _tap_open:
		return
	_tap_open = true
	_spuele.prompt_text = ""
	task_done(2)
	Sfx.play("spray", 0.6, -10.0)
	_open_game("cool", "Herrn Yilmaz", Color("3a6ea5"), _cool_done)


func _open_game(m: String, person: String, sleeve: Color, then: Callable, prep: Callable = Callable()) -> Control:
	_busy += 1
	player.set_controls(false)
	var g := HandGame.new()
	_ui_root.add_child(g)
	g.setup(m, person, sleeve, _is_auto())
	if prep.is_valid():
		prep.call(g)
	g.mistake.connect(func(t: String) -> void: penalty(15, t))
	g.finished.connect(func() -> void:
		_busy -= 1
		_refresh_controls()
		then.call())
	return g


func _cool_done() -> void:
	_cooled = true
	_set_traps(false)
	task_done(3)
	_stream.visible = false
	_lever.rotation.y = 0.0
	say("Herr Yilmaz", ["Puh, das tut gut. Der Schmerz lässt nach.", "Aber die Blasen sind noch da. Ich setz mich mal an den Tisch."], func() -> void:
		_phase_b()
		var ta := combined_aabb(_t1, self)
		npc_walk(_yilmaz, [Vector3(-1.6, 0, -2.6), Vector3(ta.get_center().x, 0, ta.position.z - 0.45)], 1.6, func() -> void:
			_y_state = "table"
			_yilmaz.collision_layer = 1
			_yilmaz.prompt_text = "Wunde versorgen", S))


# ---------------------------------------------------------------- Lage 1: Versorgen und Notruf
func _phase_b() -> void:
	phase = 2
	set_tasks(["Erste-Hilfe-Kasten von der Wand nehmen", "Wunde keimfrei abdecken und locker verbinden", "Notruf 112 wählen"])
	set_hints(["Der Erste-Hilfe-Kasten hängt an der linken Wand unter dem grünen Schild ERSTE HILFE. Drück E und klick alle Lupen an.",
		"Herr Yilmaz sitzt am Tisch links. Drück E bei ihm: Handschuhe anklicken, Wundauflage auf die rote Stelle ziehen, dann mit gedrückter Maus ruhig im Kreis wickeln.",
		"Tipp die 112 ins Telefon und beantworte die W-Fragen."])
	_kasten.prompt_text = "Erste-Hilfe-Kasten nehmen"


func _kasten_click() -> void:
	if phase != 2 or _kasten_seen:
		return
	inspect("moebel_erste_hilfe_kasten", "Erste-Hilfe-Kasten", "Schau nach, was drin ist. Klick alle Lupen an.",
		[{"pos": Vector3(-0.55, 0.45, -1), "label": "Wundauflage", "text": "Keimfreie Brandwunden-Kompresse. Sie klebt nicht an der Wunde fest."},
		 {"pos": Vector3(0.55, 0.45, -1), "label": "Mullbinde", "text": "Damit befestigst du die Wundauflage. Immer locker wickeln."},
		 {"pos": Vector3(-0.55, -0.45, -1), "label": "Handschuhe", "text": "Einmalhandschuhe schützen dich und die Wunde vor Keimen."},
		 {"pos": Vector3(0.55, -0.45, -1), "label": "Rettungsdecke", "text": "Gold und silbern. Hält warm, damit Verletzte nicht auskühlen."},
		 {"pos": Vector3(0.0, 0.0, -1), "label": "Inhalt", "text": "Nach DIN 13157. Was fehlt, wird sofort nachgefüllt."}],
		["Kasten mitnehmen"], func(_a: int) -> void:
			_kasten_seen = true
			_kasten.prompt_text = ""
			_kasten.visible = false
			_kasten.collision_layer = 0
			_kasten_tisch = place("moebel_erste_hilfe_kasten", Vector3(-3.15, 0, 1.2), S, "top", "", 0.8, _t1, false)
			task_done(0)
			toast("Kasten liegt bereit. Jetzt zu Herrn Yilmaz an den Tisch.", 3.0), true)


func _dress() -> void:
	if _dressed:
		return
	_open_game("dress", "Herrn Yilmaz", Color("3a6ea5"), func() -> void:
		_dressed = true
		_yilmaz.prompt_text = ""
		task_done(1)
		say("Herr Yilmaz", ["Danke! Das fühlt sich schon viel besser an."], func() -> void:
			say("Löschi", ["Verbrennungen an der Hand mit Blasen muss sich immer ein Arzt ansehen. Bei großen Verbrennungen sowieso: sofort Notruf.",
				"Ruf jetzt die 112. Der Betriebssanitäter ist auch schon informiert."], _call_112)))


func _call_112() -> void:
	if _called:
		return
	dial("112", func() -> void:
		_run_quiz(NOTRUF, func(right: int, total: int) -> void:
			_called = true
			strikes += total - right
			task_done(2)
			say("Leitstelle", ["Danke, das war sehr gut. Ein Rettungswagen ist unterwegs. Bleiben Sie bei Ihrem Kollegen."], _phase_c), "tablet", "Notruf 112 · Leitstelle"))


## run_quiz mit Testhilfe: Im Testmodus wird immer die richtige Antwort gewählt.
func _run_quiz(qs: Array, done: Callable, device: String = "tablet", app_title: String = "Brandschutz-Quiz") -> void:
	run_quiz(qs, done, device, app_title)
	if not _is_auto():
		return
	_dbg_answer = int(qs[0]["c"])
	var last := _choose_pick
	var k := 1
	while k < qs.size() and not finished:
		await get_tree().process_frame
		if _choose_n > 0 and _choose_pick != last:
			last = _choose_pick
			_dbg_answer = int(qs[k]["c"])
			k += 1


# ---------------------------------------------------------------- Lage 2: Frau Brandt
func _phase_c() -> void:
	phase = 3
	set_tasks(["Frau Brandt stoppen", "Löschdecke von der Wand holen", "Flammen mit der Decke ersticken", "Decke wieder abnehmen", "Brandstelle kurz kühlen", "Rettungsdecke umlegen"])
	set_hints(["Frau Brandt rennt in Panik los. Lauf zu ihr und drück E: Sie muss stehen bleiben!",
		"Die Löschdecke hängt an der linken Wand unter dem roten Schild LÖSCHDECKE. Drück E zum Nehmen.",
		"Geh mit der Decke zu Frau Brandt, drück E und zieh die Maus von oben nach unten.",
		"Drück E bei Frau Brandt und zieh die Decke mit der Maus nach oben weg.",
		"Drück E bei Frau Brandt und halte ihre Hand mit gedrückter Maustaste unter das Wasser.",
		"Drück E bei Frau Brandt und zieh die Rettungsdecke mit der Maus über sie."])
	_brandt.visible = true
	_brandt.global_position = Vector3(0, 0, HZ + 1.3)
	var hb := combined_aabb(_herd_b, self)
	door_open(exit_leaf, true)
	_b_state = "walking"
	npc_walk(_brandt, [Vector3(0, 0, HZ - 1.2), Vector3(-1.0, 0, -1.6), Vector3(hb.get_center().x, 0, -HZ + 1.05)], 1.9, func() -> void:
		door_open(exit_leaf, false)
		_b_state = "cooking"
		_brandt.collision_layer = 1, N)
	say("Frau Brandt", ["Oh je, Herr Yilmaz, was ist denn passiert? Ich mach schnell die Suppe für die anderen warm."])
	get_tree().create_timer(6.5).timeout.connect(_apron_fire)


func _apron_fire() -> void:
	if _b_state != "cooking":
		get_tree().create_timer(0.5).timeout.connect(_apron_fire)
		return
	var a := combined_aabb(_brandt, self)
	_b_fire = spawn_fire(Vector3(a.get_center().x, a.position.y + a.size.y * 0.36, a.position.z - 0.06), "A", "Brennende Schürze", 0.85)
	(_b_fire["body"] as Node3D).reparent(_brandt)
	(_b_fire["body"] as Interactable).prompt_text = "Frau Brandt helfen"
	_brandt.prompt_text = "Frau Brandt helfen"
	_b_state = "burning"
	flash(Color(1.0, 0.4, 0.0))
	Sfx.play("whoosh")
	say("Frau Brandt", ["AAAH! Meine Schürze brennt! Ich muss raus hier!"], func() -> void:
		_b_state = "running"
		_b_target = Vector3(0.3, 0, HZ - 1.0))
	audit_late("m10_brandt")


func _on_fire_interact(fire: Dictionary) -> void:
	if fire == _b_fire:
		if _spray_probe:
			penalty(15, "Nicht mit dem Feuerlöscher auf einen Menschen, schon gar nicht ins Gesicht! Pulver nimmt die Luft zum Atmen und verletzt die Augen. Bei brennender Kleidung nimmst du die Löschdecke.")
			return
		_brandt_act()
		return
	try_extinguish(fire)


func _brandt_act() -> void:
	match _b_state:
		"burning", "running":
			choose("Frau Brandt brennt!", "Ihre Schürze steht in Flammen und sie will in Panik losrennen. Was tust du?",
				["Rufen: \"Lauf schnell raus an die frische Luft!\"", "Rufen: \"Stopp! Bleib stehen!\" und sie festhalten", "Mit dem Feuerlöscher direkt ins Gesicht sprühen"],
				func(a: int) -> void:
					if a == 0:
						penalty(15, "Nein! Wer rennt, facht die Flammen mit dem Luftzug an. Die Person muss sofort stehen bleiben.")
						return
					if a == 2:
						penalty(15, "Nicht ins Gesicht sprühen! Das Pulver nimmt die Luft zum Atmen und verletzt die Augen. Bei brennender Kleidung nimmst du die Löschdecke.")
						return
					_stop_brandt(false))
		"stopped":
			if held == "decke":
				_cover()
			elif held != "":
				penalty(15, "Nicht mit dem Feuerlöscher auf einen Menschen, schon gar nicht ins Gesicht! Pulver nimmt die Luft zum Atmen und verletzt die Augen. Nimm die Löschdecke.")
			else:
				say("Löschi", ["Schnell, hol die Löschdecke! Sie hängt an der linken Wand unter dem roten Schild."])
		"out":
			var lift := func(t: float) -> void:
				if is_instance_valid(_cloth):
					_cloth.position.y = _cloth.get_meta("y0", _cloth.position.y) + t * 0.9
					_cloth.transparency = t * 0.8
			_cloth.set_meta("y0", _cloth.position.y)
			drag("Löschdecke wieder abnehmen", Vector2.UP, lift, _cover_off, 220.0)
		"cover_off":
			_open_game("short", "Frau Brandt", Color("b0485a"), func() -> void:
				_b_state = "cooled"
				task_done(4)
				_brandt.prompt_text = "Rettungsdecke umlegen"
				say("Frau Brandt", ["Danke ... mir ist ein bisschen kalt."], func() -> void:
					say("Löschi", ["Genau deshalb nur kurz kühlen. Jetzt die Rettungsdecke aus dem Erste-Hilfe-Kasten umlegen, damit sie nicht auskühlt."])))
		"cooled":
			_rescue_blanket()


func _stop_brandt(auto_stop: bool) -> void:
	if _b_state not in ["burning", "running"]:
		return
	_b_state = "stopped"
	task_done(0)
	_brandt.rotation.y = yaw_for((player.global_position - _brandt.global_position) * Vector3(1, 0, 1)) if not auto_stop else _brandt.rotation.y
	if held == "decke":
		task_done(1)
	if not auto_stop:
		say("Frau Brandt", ["Okay ... okay! Ich bleib stehen! Schnell!"], func() -> void:
			if held != "decke":
				say("Löschi", ["Gut! Jetzt schnell die Löschdecke von der linken Wand holen."]))


func _cover() -> void:
	task_done(1)
	var a := combined_aabb(_brandt, self)
	# Die Decke reicht von den Schultern bis zu den Füßen, das Gesicht bleibt frei
	var hgt := a.size.y * 0.82
	_cloth = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.66, 1.0, 0.36)
	_cloth.mesh = bm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("e7e1d2")
	cm.roughness = 1.0
	_cloth.material_override = cm
	_cloth.set_meta("audit_skip", true)
	_brandt.add_child(_cloth)
	var fire_root: Node3D = _b_fire["root"]
	drag("Löschdecke von oben nach unten über sie ziehen", Vector2.DOWN, func(t: float) -> void:
		var h := maxf(0.04, hgt * t)
		_cloth.scale = Vector3(1.0, h, 1.0)
		_cloth.position = Vector3(0, hgt - h / 2.0, 0)
		fire_root.scale = Vector3.ONE * maxf(0.05, 1.0 - t * 0.9), func() -> void:
			_smother(), 260.0)


func _smother() -> void:
	extinguish(_b_fire)
	var src := _held_src
	_held_src = null
	if src and is_instance_valid(src):
		src.queue_free()
	set_held("")
	task_done(2)
	_b_state = "lying"
	_brandt.prompt_text = ""
	# Sie legt sich auf den Boden, die Decke bleibt drauf. Der Kopf zeigt in eine freie Richtung (nicht in Herd oder Wand).
	_head_dir = _free_dir(_brandt.global_position)
	_brandt.rotation.y = yaw_for(-_head_dir)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_brandt, "rotation:x", PI / 2.0, 0.6)
	tw.parallel().tween_property(_brandt, "position:y", 0.2, 0.6)
	tw.tween_callback(func() -> void:
		_brandt.position.y -= combined_aabb(_brandt.get_child(0) as Node3D, self).position.y
		_b_state = "out"
		if _is_auto():
			print("M10 FRAME liegt %d" % Engine.get_frames_drawn())
		_brandt.prompt_text = "Löschdecke abnehmen"
		_brandt.collision_layer = 1
		say("Löschi", ["Super, die Flammen sind aus! Sie liegt am Boden, so kann nichts mehr aufflammen.",
			"Jetzt die Decke gleich wieder abnehmen. Darunter staut sich sonst die Hitze. Eingebrannte Kleidung bleibt aber auf der Haut."]))


## Freie Richtung für ihren Kopf: erst zur Raummitte, dann die vier Achsen. Strahl in 0,3 m Höhe über 1,9 m.
func _free_dir(p: Vector3) -> Vector3:
	var cands: Array = []
	var mid := Vector3(-p.x, 0, -p.z)
	if mid.length() > 0.3:
		cands.append(mid.normalized())
	cands.append_array([S, E, W, N])
	var space := get_world_3d().direct_space_state
	for d: Vector3 in cands:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p + Vector3(0, 0.3, 0) + d * 1.9)
		q.exclude = [_brandt.get_rid(), player.get_rid()]
		var end := p + d * 1.9
		if space.intersect_ray(q).is_empty() and absf(end.x) < HX - 0.2 and absf(end.z) < HZ - 0.2:
			return d
	return cands[0]


## Platz für den Rettungsdienst: 0,8 m neben ihrem Oberkörper, im Raum.
func _sani_spot() -> Vector3:
	var p := _brandt.global_position + _head_dir * 1.0
	var side := Vector3(_head_dir.z, 0, -_head_dir.x)
	for sgn: float in [1.0, -1.0]:
		var c := p + side * 0.8 * sgn
		if absf(c.x) < HX - 0.6 and absf(c.z) < HZ - 0.6:
			return Vector3(c.x, 0, c.z)
	return Vector3(clampf(p.x, -HX + 0.6, HX - 0.6), 0, clampf(p.z - 0.8, -HZ + 0.6, HZ - 0.6))


func _cover_off() -> void:
	if is_instance_valid(_cloth):
		_cloth.queue_free()
	_b_state = "cover_off"
	task_done(3)
	_brandt.prompt_text = "Brandstelle kühlen"
	toast("An der Hand hat sie eine kleine Brandstelle. Kurz kühlen!", 3.5)


func _rescue_blanket() -> void:
	# Goldene Rettungsdecke: von den Füßen bis zu den Schultern, an den Seiten bis auf den Boden, Gesicht frei
	var a := combined_aabb(_brandt.get_child(0) as Node3D, self)
	var hd := _head_dir
	var full := absf(a.size.x * hd.x) + absf(a.size.z * hd.z)
	var wid := clampf(absf(a.size.x * hd.z) + absf(a.size.z * hd.x), 0.5, 0.8) + 0.12
	var ln := full - 0.28
	var top := a.end.y + 0.02
	var c := a.get_center()
	var root := Node3D.new()
	root.set_meta("audit_skip", true)
	add_child(root)
	root.global_position = Vector3(c.x, 0, c.z) - hd * (full / 2.0)
	root.rotation.y = yaw_for(-hd)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("f2c94c")
	gm.metallic = 0.3
	gm.roughness = 0.35
	gm.emission_enabled = true
	gm.emission = Color("6b4f10")
	for part: Array in [[Vector3(wid, 0.02, ln), Vector3(0, top, ln / 2.0), 0.0], [Vector3(0.02, top, ln), Vector3(wid / 2.0 + 0.04, top / 2.0, ln / 2.0), 0.18],
			[Vector3(0.02, top, ln), Vector3(-wid / 2.0 - 0.04, top / 2.0, ln / 2.0), -0.18]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = gm
		mi.position = part[1]
		mi.rotation.z = part[2]
		root.add_child(mi)
	root.scale = Vector3(1, 1, 0.03)
	drag("Rettungsdecke über sie ziehen", Vector2.DOWN, func(t: float) -> void:
		root.scale = Vector3(1.0, 1.0, maxf(0.03, t)), func() -> void:
			_blanket_done(), 240.0)


func _blanket_done() -> void:
	_b_state = "rescue"
	_brandt.prompt_text = ""
	task_done(5)
	Sfx.play("ui_confirm")
	if strikes == 0:
		earn("kuehlen")
	say("Frau Brandt", ["Danke. Jetzt ist mir wärmer."], _sani_comes)


func _sani_comes() -> void:
	_sani.visible = true
	_sani.global_position = Vector3(0.3, 0, HZ + 1.3)
	door_open(exit_leaf, true)
	var spot := _sani_spot()
	var torso := _brandt.global_position + _head_dir * 1.0
	if _is_auto():
		print("M10 FRAME sani %d" % Engine.get_frames_drawn())
	npc_walk(_sani, [Vector3(0.3, 0, HZ - 0.6), Vector3(spot.x, 0, HZ - 0.6), spot], 2.0, func() -> void:
		door_open(exit_leaf, false)
		say("Rettungsdienst", ["Hallo! Wir übernehmen jetzt. Wer hat hier Erste Hilfe geleistet?",
			"Herd aus, gekühlt, keimfrei verbunden, Notruf gemacht und die brennende Kleidung gelöscht. Richtig gut, %s!" % Game.player_name,
			"Frau Brandt und Herr Yilmaz kommen beide ins Krankenhaus zur Kontrolle."], func() -> void:
				say("Frau Funke", ["Toll gemacht! Zum Schluss noch drei Fragen."], _quiz)), (torso - spot) * Vector3(1, 0, 1))


func _quiz() -> void:
	_run_quiz(QUIZ, func(right: int, total: int) -> void:
		strikes += total - right
		finish(true, "Mission 10 bestanden", ["Du hast Herrn Yilmaz richtig versorgt und die brennende Schürze von Frau Brandt gelöscht.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Eigenschutz, handwarm kühlen, keimfrei und locker verbinden, Notruf 112. Brennt Kleidung: stoppen, Decke von oben nach unten."]))


func _tick(delta: float) -> void:
	if phase == 3 and held == "decke" and _b_state in ["burning", "running", "stopped"]:
		task_done(1)
	if _b_state == "running":
		var p := _brandt.global_position
		var d := Vector3(_b_target.x - p.x, 0, _b_target.z - p.z)
		if d.length() < 0.15:
			_stop_brandt(true)
			penalty(15, "Frau Brandt ist bis zur Tür gerannt! Der Luftzug facht die Flammen an. Halte brennende Personen sofort auf. Jetzt bleibt sie stehen: hol die Löschdecke!")
			return
		var dir := d.normalized()
		_brandt.global_position = p + dir * 0.95 * delta
		_brandt.rotation.y = yaw_for(dir)
		var fr: Node3D = _b_fire["root"]
		fr.scale = fr.scale.lerp(Vector3.ONE * 1.5, delta * 0.4)


# ---------------------------------------------------------------- Test
func _debug_auto() -> void:
	var tree := get_tree()
	await tree.create_timer(0.3).timeout
	while hud.is_dialog_open():
		await tree.create_timer(0.1).timeout
	_herd_click()
	while _drag_apply.is_valid():
		await tree.create_timer(0.1).timeout
	_dbg_answer = 1
	_yilmaz_click()
	while _y_state != "sink":
		await tree.create_timer(0.2).timeout
	await tree.create_timer(0.3).timeout
	_tap_click()
	while not _cooled:
		await tree.create_timer(0.2).timeout
	while phase != 2 or hud.is_dialog_open():
		await tree.create_timer(0.2).timeout
	_dbg_answer = 0
	_kasten_click()
	while not _kasten_seen or _busy > 0:
		await tree.create_timer(0.2).timeout
	while _y_state != "table":
		await tree.create_timer(0.2).timeout
	_yilmaz_click()
	while phase != 3:
		await tree.create_timer(0.2).timeout
	while _b_state not in ["burning", "running"]:
		await tree.create_timer(0.2).timeout
	await tree.create_timer(0.3).timeout
	_dbg_answer = 1
	_brandt_act()
	while _b_state != "stopped" or _busy > 0:
		await tree.create_timer(0.2).timeout
	_dbg_answer = 0
	_take(_decke)
	await tree.create_timer(0.3).timeout
	while hud.is_dialog_open():
		await tree.create_timer(0.1).timeout
	_brandt_act()
	while _b_state != "out":
		await tree.create_timer(0.2).timeout
	while hud.is_dialog_open():
		await tree.create_timer(0.1).timeout
	_brandt_act()
	while _drag_apply.is_valid():
		await tree.create_timer(0.1).timeout
	_brandt_act()
	while _b_state != "cooled":
		await tree.create_timer(0.2).timeout
	while hud.is_dialog_open():
		await tree.create_timer(0.1).timeout
	_brandt_act()
	while _drag_apply.is_valid():
		await tree.create_timer(0.1).timeout
	print("M10 herd=%s cooled=%s dressed=%s called=%s brandt=%s strikes=%d" % [not _herd_on, _cooled, _dressed, _called, _b_state, strikes])


## Eigene Testeinstiege für Bilder der Mitmach-Spiele (lösen nichts automatisch).
func _dbg_close() -> void:
	if hud.is_dialog_open():
		hud._active = false
		hud._dialog.visible = false
		hud.dialog_finished.emit()


func _dbg_m10(what: String) -> void:
	await get_tree().create_timer(0.5).timeout
	_dbg_close()
	await get_tree().create_timer(0.1).timeout
	_dbg_close()
	match what:
		"kuehlen":
			_open_game("cool", "Herrn Yilmaz", Color("3a6ea5"), func() -> void: pass)
		"halten":
			_open_game("cool", "Herrn Yilmaz", Color("3a6ea5"), func() -> void: pass, func(g: Control) -> void:
				g.set("temp_t", 0.38)
				g.set("ring_on", false)
				g.set("stage", "hold")
				g.call("_enter_stage")
				g.set("hand_drag", true)
				g.set("hand_pos", Vector2(206, 222))
				g.set("cool", 0.4))
		"verband":
			_open_game("dress", "Herrn Yilmaz", Color("3a6ea5"), func() -> void: pass)
		"wickeln":
			_open_game("dress", "Herrn Yilmaz", Color("3a6ea5"), func() -> void: pass, func(g: Control) -> void:
				g.set("gloves", true)
				g.set("pad_on", true)
				g.set("stage", "wrap")
				g.call("_enter_stage")
				g.set("wrap", 0.45))
		"tuer":
			_herd_off()
			_cooled = true
			_phase_c()
			while _b_state != "cooking":
				await get_tree().create_timer(0.1).timeout
				_dbg_close()
			_apron_fire()
			_dbg_close()
			while _b_state != "stopped":
				await get_tree().create_timer(0.1).timeout
				_dbg_close()
			await get_tree().create_timer(0.3).timeout
			_dbg_close()
			set_held("decke")
			_cover()
			await get_tree().create_timer(1.6).timeout
			_dbg_close()
			_cover_off()
			_rescue_blanket()
			await get_tree().create_timer(0.8).timeout
			_dbg_close()
			_sani_comes()
			for i in 50:
				await get_tree().create_timer(0.1).timeout
				if i < 40:
					_dbg_close()
			_dbg_cam(Vector3(3.0, 2.2, 1.0), Vector3(0.3, 0.3, 3.2))
		"brandt", "liegen", "rettung":
			_herd_off()
			_cooled = true
			_phase_c()
			while _b_state != "cooking":
				await get_tree().create_timer(0.1).timeout
				_dbg_close()
			var bp := _brandt.global_position
			_apron_fire()
			_dbg_close()
			_b_state = "stopped"
			if what != "brandt":
				set_held("decke")
				_cover()
				await get_tree().create_timer(1.6).timeout
				_dbg_close()
			if what == "rettung":
				_cover_off()
				_rescue_blanket()
				await get_tree().create_timer(0.8).timeout
				_dbg_close()
			if what == "brandt":
				_brandt.rotation.y = yaw_for(S)
			_dbg_cam(bp + Vector3(1.6, 1.6, 2.4), bp + Vector3(0, 0.9, 0))
		"wasser":
			_stream.visible = true
			_lever.rotation.y = -1.2
			var sa := combined_aabb(_spuele, self)
			_dbg_cam(sa.get_center() + Vector3(0.9, 1.0, 1.4), sa.get_center() + Vector3(0, 0.3, 0))
