extends MissionBase
## M1 Das Branddreieck (Labor): drei Brände, jeweils durch Wegnehmen einer Seite des Branddreiecks löschen.

const QUIZ := [
	{"q": "Welche drei Dinge braucht ein Feuer?", "a": ["Holz, Wasser und Wind", "Brennstoff, Sauerstoff und Zündquelle (Wärme)", "Gas, Licht und Strom"], "c": 1,
		"e": "Das ist das Branddreieck. Fehlt eine Seite, geht das Feuer aus."},
	{"q": "Warum geht der Brand in der Tonne aus, wenn man den Deckel auflegt?", "a": ["Der Deckel kühlt das Papier", "Dem Feuer fehlt der Sauerstoff", "Das Papier verbrennt schneller"], "c": 1,
		"e": "Der Deckel sperrt die Luft aus. Ohne Sauerstoff erstickt das Feuer."},
	{"q": "Was musst du bei einem Brand an einer Gasleitung zuerst tun, wenn es gefahrlos geht?", "a": ["Mit Wasser löschen", "Die Gaszufuhr schließen", "Das Fenster zumachen"], "c": 1,
		"e": "Solange Gas nachströmt, brennt es weiter. Ventil zu nimmt dem Feuer den Brennstoff."},
	{"q": "Wasser löscht Feuer vor allem, weil es...", "a": ["die Zündquelle wegnimmt", "den Brennstoff verdünnt", "den brennenden Stoff abkühlt"], "c": 2,
		"e": "Wasser entzieht Wärme. Wird der Stoff kälter als seine Zündtemperatur, geht das Feuer aus."},
]

var f_tonne: Dictionary
var f_gas: Dictionary
var f_korb: Dictionary
var _solved: int = 0
# Anfassen: Gasventil, Deckel, Lötkolben-Stecker
var _valve: Interactable
var _wheel: Node3D
var _valve_t := 0.0
var _bottle_seen := false
var _deckel: Interactable
var _wasser: Interactable
var _ghost: Node3D                 # Deckel, der gerade mit der Maus über den Brand geschoben wird
var _ghost_fire: Dictionary = {}
var _solder: Interactable
var _tip: MeshInstance3D
var _plug: Node3D
var _plug_in := Vector3.ZERO
var _cable: Node3D
var _cable_from: Array = []        # feste Kabelpunkte vom Lötkolben bis zur Tischkante
var _unplugged := false
var _plug_t := 0.0


func _setup() -> void:
	index = 0
	title = "Das Branddreieck"
	time_limit = 300.0
	HX = 6.0
	HZ = 4.5
	floor_kind = "fliese"


func _intro() -> Array:
	return ["Frau Funke", ["Willkommen im Labor, %s! Schön, dass du da bist." % Game.player_name,
		"Kleine Frage vorweg: Was braucht ein Feuer zum Brennen? Genau drei Dinge: Brennstoff, Sauerstoff und Wärme. Das nennt man das Branddreieck.",
		"Hier brennt es an drei Stellen. Nimm jedem Feuer eine Seite des Dreiecks weg, dann geht es aus. Aber nicht jedes Mittel passt überall!",
		"Einen Löscher benutzt du so: Linke Maustaste gedrückt halten und auf die Glut unten zielen. Du hast 5 Minuten, falsche Versuche kosten Zeit."]]


func _build() -> void:
	# --- Nordwand: Branddreieck als große Lehrtafel
	var board := solid_box(Vector3(3.6, 1.5, 0.04), Vector3(0, 2.05, -HZ + 0.02), pixel_material("dunkel"), false)
	board.set_meta("audit_skip", true)
	sign_text("DAS BRANDDREIECK", Vector3(0, 2.66, -HZ + 0.04), S, 0.2, UiTheme.C_YELLOW)
	var tri := pixel_material("rot")
	for side in [[Vector3(-0.25, 1.9, 0), 1.04, PI / 3.0], [Vector3(0.25, 1.9, 0), 1.04, -PI / 3.0], [Vector3(0, 1.467, 0), 1.04, 0.0]]:
		var bar := solid_box(Vector3(side[1], 0.05, 0.02), Vector3(side[0].x, side[0].y, -HZ + 0.05), tri, false)
		bar.rotation.z = side[2]
		bar.set_meta("audit_skip", true)
	sign_text("BRENNSTOFF", Vector3(-1.0, 1.45, -HZ + 0.04), S, 0.13, UiTheme.C_CREAM)
	sign_text("SAUERSTOFF", Vector3(1.0, 1.45, -HZ + 0.04), S, 0.13, UiTheme.C_CREAM)
	sign_text("WÄRME", Vector3(0, 2.44, -HZ + 0.04), S, 0.13, UiTheme.C_CREAM)
	# --- Station 1 (Westen): Papier brennt in der Metalltonne, Deckel liegt auf der Werkbank
	var bench := place("moebel_werkbank", Vector3(-4.2, 0, -HZ), S, "wall_floor")
	place("moebel_werkzeugwand", Vector3(-4.2, 1.75, -HZ), S, "wall", "", 1.0, null, false)
	var tonne := place("moebel_metalltonne", Vector3(-4.2, 0, -1.9), S)
	f_tonne = fire_on(tonne, "A", "Papier in der Metalltonne", 1.6, 0.12)
	_deckel = make_pickup("deckel", Vector3(-3.5, 0, -HZ + 0.35), S, 1.0, "top", bench)
	place("moebel_papierstapel", Vector3(-4.9, 0, -HZ + 0.35), S, "top", "", 1.0, bench, false)
	sign_plate("1", Vector3(-4.2, 2.45, -HZ), S, 0.3, "number")
	# --- Station 2 (Mitte): Gasbrenner auf dem Labortisch, Gasflasche mit Ventil daneben
	var lab := place("moebel_labortisch", Vector3(0.0, 0, -2.0), S)
	var burner := place("moebel_gasbrenner", Vector3(0.0, 0, -2.0), S, "top", "", 1.0, lab, false)
	f_gas = fire_on(burner, "C", "Flamme am Gasbrenner", 1.1)
	var bottle := place("moebel_gasflasche", Vector3(1.5, 0, -2.25), S)
	_valve = _make_valve(Vector3(1.5, top_of(bottle), -2.25))
	_valve.interacted.connect(func(_p: Node) -> void: _use_valve())
	var hose := solid_box(Vector3(0.9, 0.03, 0.03), Vector3(1.0, 0.015, -2.25), pixel_material("dunkel"), false)
	hose.set_meta("audit_skip", true)
	place("schild_warnung_feuergefahr", Vector3(2.1, 1.6, -HZ), S, "wall", "", 1.0, null, false)
	sign_plate("GAS", Vector3(2.1, 1.25, -HZ), S, 0.13, "warn")
	place("deko_stuhl_schlicht", Vector3(-0.6, 0, -1.2), N, "floor", "", 1.0, null, false)
	place("moebel_abzug_schrank", Vector3(3.05, 0, -HZ), S, "wall_floor")
	# --- Station 3 (Osten): brennender Papierkorb, Wasserlöscher an der Wand
	# Der Lötkolben liegt nicht in seiner Ablage: heißes Lötzinn ist in den Papierkorb vor dem Tisch getropft.
	var korb := place("moebel_papierkorb", Vector3(4.0, 0, -HZ + 1.0), S)
	f_korb = fire_on(korb, "A", "Brennender Papierkorb", 1.4, 0.05)
	_wasser = make_pickup("wasser", Vector3(HX, 0.85, 0.0), W, 1.0, "wall")
	place("schild_loescher", Vector3(HX, 1.6, 0.0), W, "wall", "", 1.0, null, false)
	var lap := place("moebel_schreibtisch", Vector3(4.6, 0, -HZ), S, "wall_floor")
	place("moebel_laptop", Vector3(4.9, 0, -HZ + 0.35), S, "top", "", 1.0, lap, false)
	_build_solder(lap)
	sign_plate("3", Vector3(4.6, 2.45, -HZ), S, 0.3, "number")
	sign_plate("2", Vector3(0, 2.98, -HZ), S, 0.3, "number")
	# --- Ausstattung: Regale an der Westwand, Lager in der Südostecke
	place("moebel_regal", Vector3(-HX, 0, -0.2), E, "wall_floor")
	place("moebel_regal", Vector3(-HX, 0, 1.2), E, "wall_floor")
	place("schild_rauchen_verboten", Vector3(-HX, 1.6, 2.6), E, "wall", "", 1.0, null, false)
	place("moebel_palette", Vector3(4.8, 0, 2.9), S)
	var stack := place("moebel_kartons_stapel", Vector3(4.8, 0, 2.9), S, "top", "", 1.0, models_named("moebel_palette")[0])
	stack.set_meta("support", models_named("moebel_palette")[0])
	place("moebel_pflanze", Vector3(-5.4, 0, 3.7), S, "floor", "", 1.5)
	place("moebel_rauchmelder", Vector3(-2.5, H, 0.5), S, "ceiling", "", 1.0, null, false)
	place("moebel_rauchmelder", Vector3(2.5, H, 0.5), S, "ceiling", "", 1.0, null, false)
	set_tasks(["Papier in der Tonne löschen", "Gasflamme löschen", "Papierkorb löschen", "Quiz zum Branddreieck"])
	set_hints(["Station 1 links: Der Metalldeckel liegt auf der Werkbank an der Wand. Nimm ihn mit E, geh zur Tonne, drück E und schieb den Deckel mit der Maus nach vorne über das Feuer.",
		"Station 2 in der Mitte: Rechts neben dem Labortisch steht die rote Gasflasche. Drück E am roten Handrad oben und dreh es mit der Maus nach rechts zu.",
		"Station 3 rechts: Zuerst den Lötkolben auf dem Schreibtisch ansehen (E) und den Stecker mit der Maus aus der Steckdose ziehen. Dann den Wasserlöscher von der rechten Wand nehmen und mit gedrückter linker Maustaste auf die Glut sprühen.",
		"Lies jede Frage in Ruhe. Denk an die drei Seiten des Dreiecks: Brennstoff, Sauerstoff und Wärme."])
	if OS.get_environment("LNA_DEBUG").begins_with("m1:"):
		get_tree().create_timer(0.8).timeout.connect(_debug_view)


# ---------------------------------------------------------------- Station 2: Gasventil
func _make_valve(top: Vector3) -> Interactable:
	var v := Interactable.new()
	v.position = top
	v.prompt_text = "Gasventil ansehen"
	v.set_meta("audit_skip", true)
	add_child(v)
	var stem := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.018
	sm.bottom_radius = 0.022
	sm.height = 0.05
	sm.radial_segments = 8
	stem.mesh = sm
	stem.material_override = pixel_material("stahl")
	stem.position.y = 0.025
	v.add_child(stem)
	_wheel = Node3D.new()
	_wheel.position.y = 0.06
	v.add_child(_wheel)
	var red := pixel_material("rot")
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.055
	tm.outer_radius = 0.08
	tm.rings = 16
	tm.ring_segments = 6
	rim.mesh = tm
	rim.material_override = red
	_wheel.add_child(rim)
	for k in 2:
		var sp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.018, 0.022)
		sp.mesh = bm
		sp.material_override = red
		sp.rotation.y = k * PI / 2.0
		_wheel.add_child(sp)
	# kleiner weißer Strich: so sieht man, dass sich das Rad dreht
	var mark := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.03, 0.02, 0.012)
	mark.mesh = mm
	mark.material_override = pixel_material("hell")
	mark.position = Vector3(0.067, 0.008, 0)
	_wheel.add_child(mark)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.24, 0.14, 0.24)
	cs.shape = bs
	cs.position.y = 0.06
	v.add_child(cs)
	return v


## Gasflasche zum Anschauen: Flasche, rotes Handrad oben, Etikett vorne.
func _bottle_model() -> Node3D:
	var root := Node3D.new()
	add_child(root)   # nur kurz in den Baum, damit die Maße stimmen
	var b := load_model("moebel_gasflasche")
	root.add_child(b)
	var a := combined_aabb(b, root)
	var wheel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.045
	tm.outer_radius = 0.07
	tm.rings = 16
	tm.ring_segments = 6
	wheel.mesh = tm
	wheel.material_override = pixel_material("rot")
	wheel.position = Vector3(a.get_center().x, a.end.y + 0.04, a.get_center().z)
	root.add_child(wheel)
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.13, 0.15, 0.004)
	plate.mesh = pm
	plate.material_override = pixel_material("papier")
	plate.position = Vector3(a.get_center().x, a.position.y + a.size.y * 0.5, a.position.z - 0.003)
	root.add_child(plate)
	var lbl := Label3D.new()
	lbl.text = "PROPAN\n\nentzündlich"
	lbl.font_size = 48
	lbl.pixel_size = 0.00045
	lbl.modulate = Color("b71c1c")
	lbl.outline_size = 0
	lbl.shaded = false
	lbl.position = plate.position + Vector3(0, 0, -0.004)
	lbl.rotation.y = PI
	root.add_child(lbl)
	remove_child(root)
	return root


func _use_valve() -> void:
	if f_gas["out"] or _busy > 0:
		return
	if _bottle_seen:
		_turn_valve()
		return
	inspect(_bottle_model(), "Gasflasche am Brenner", "Aus dieser Flasche strömt Gas durch den Schlauch zum Brenner. Solange Gas nachkommt, brennt die Flamme weiter.",
		[{"pos": Vector3(0, 1.0, 0), "label": "Handrad", "text": "Das rote Handrad ist das Ventil. Im Uhrzeigersinn (nach rechts) dreht man es zu."},
		 {"pos": Vector3(0.7, -0.15, -1), "label": "Etikett", "text": "Propan, hochentzündlich. Das Gas ist der BRENNSTOFF für die Flamme."}],
		["Ventil zudrehen", "Erst mal nicht"], func(a: int) -> void:
			if a == 0:
				_bottle_seen = true
				_turn_valve()
			else:
				toast("Das Ventil ist oben an der Gasflasche. Drück E, wenn du so weit bist.", 3.0), true)


func _turn_valve() -> void:
	drag("Gasventil zudrehen (im Uhrzeigersinn)", Vector2.RIGHT, _valve_apply, _close_valve, 360.0, _valve_t)


func _valve_apply(t: float) -> void:
	_valve_t = t
	_wheel.rotation.y = -t * TAU * 1.25
	if not f_gas["out"]:
		(f_gas["root"] as Node3D).scale = Vector3.ONE * (1.0 - 0.8 * t)
		(f_gas["light"] as OmniLight3D).light_energy = 1.0 - 0.7 * t


func _close_valve() -> void:
	if f_gas["out"]:
		return
	_valve.prompt_text = ""
	Sfx.play("ui_confirm", 0.8)
	f_gas["cause"] = "valve"
	extinguish(f_gas)


# ---------------------------------------------------------------- Station 3: Lötkolben
func _build_solder(desk: Node3D) -> void:
	_solder = place("moebel_loetkolben", Vector3(4.12, 0, -HZ + 0.5), N, "top", "Lötkolben ansehen", 1.0, desk)
	_solder.interacted.connect(func(_p: Node) -> void: _inspect_solder())
	var a := combined_aabb(_solder, self)
	# glühende Spitze (zeigt zum Papierkorb, nach links)
	_tip = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.016
	sp.height = 0.032
	_tip.mesh = sp
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("ff7a1a")
	gm.emission_enabled = true
	gm.emission = Color("ff5a00")
	gm.emission_energy_multiplier = 2.0
	_tip.material_override = gm
	_tip.position = Vector3(a.position.x + 0.01, a.position.y + 0.02, a.get_center().z)
	_tip.set_meta("audit_skip", true)
	add_child(_tip)
	# Steckdose an der Wand über dem Tisch, Stecker steckt noch drin
	var sock := place("moebel_wandsteckdose", Vector3(4.45, 1.02, -HZ), S, "wall", "", 1.0, null, false)
	var sa := combined_aabb(sock, self)
	_plug_in = Vector3(sa.get_center().x, sa.get_center().y, sa.end.z + 0.025)
	_plug = Node3D.new()
	_plug.set_meta("audit_skip", true)
	add_child(_plug)
	_plug.position = _plug_in
	var pb := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(0.045, 0.045, 0.05)
	pb.mesh = pbm
	pb.material_override = pixel_material("dunkel")
	_plug.add_child(pb)
	var ty := top_of(desk)
	_cable_from = [Vector3(a.end.x, ty + 0.012, a.get_center().z), Vector3(a.end.x + 0.15, ty + 0.012, -HZ + 0.12)]
	_update_cable()


func _update_cable() -> void:
	if is_instance_valid(_cable):
		_cable.queue_free()
	var pts: Array = _cable_from.duplicate()
	var p := _plug.position
	var edge: Vector3 = _cable_from[1]
	pts.append(Vector3(p.x, edge.y, -HZ + 0.08))
	pts.append(p + Vector3(0, 0, -0.02) if _plug_t < 0.99 else p)
	_cable = cable(pts, Color("2a2c31"), 0.012)


func _solder_model() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var m := load_model("moebel_loetkolben")
	root.add_child(m)
	var a := combined_aabb(m, root)
	var tip := MeshInstance3D.new()
	tip.mesh = _tip.mesh
	tip.material_override = _tip.material_override
	tip.position = Vector3(a.end.x - 0.01, a.position.y + 0.02, a.get_center().z)
	root.add_child(tip)
	remove_child(root)
	return root


func _inspect_solder() -> void:
	if _unplugged or _busy > 0:
		return
	inspect(_solder_model(), "Lötkolben", "Jemand hat hier gelötet und den Lötkolben einfach liegen lassen. Direkt davor brennt der Papierkorb.",
		[{"pos": Vector3(1, 0, -1), "label": "Spitze", "text": "Sie glüht noch, gut 350 Grad heiß. Heißes Lötzinn ist in den Papierkorb getropft."},
		 {"pos": Vector3(-1, 0.5, -1), "label": "Kabel", "text": "Das Kabel steckt noch in der Steckdose. Der Lötkolben heizt die ganze Zeit weiter: Das ist die WÄRME für das Feuer."}],
		["Stecker ziehen", "Liegen lassen"], func(a: int) -> void:
			if a == 0:
				_pull_plug()
			else:
				toast("Solange der Lötkolben heizt, kann sich das Papier immer wieder entzünden.", 3.0), true)


func _pull_plug() -> void:
	drag("Stecker aus der Steckdose ziehen", Vector2.DOWN, _plug_apply, _unplug_done, 240.0, _plug_t)


func _plug_apply(t: float) -> void:
	_plug_t = t
	_plug.position = _plug_in + Vector3(0, -0.06 * t, 0.2 * t)
	_update_cable()


func _unplug_done() -> void:
	if _unplugged:
		return
	_unplugged = true
	_solder.prompt_text = ""
	Sfx.play("ui_confirm")
	var p0: Vector3 = _cable_from[0]
	var desk_y := p0.y
	var tw := create_tween()
	tw.tween_property(_plug, "position", Vector3(_plug.position.x, desk_y + 0.012, _plug.position.z), 0.25)
	tw.parallel().tween_property(_tip.material_override, "emission_energy_multiplier", 0.0, 1.5)
	tw.parallel().tween_property(_tip.material_override, "albedo_color", Color("6b6f76"), 1.5)
	tw.tween_callback(_update_cable)
	toast("Stecker raus! Der Lötkolben heizt nicht mehr nach. Jetzt den Papierkorb löschen.", 3.5)


# ---------------------------------------------------------------- Deckel auflegen (Station 1)
func _lid_drag(fire: Dictionary) -> void:
	var base: AABB = fire["base"]
	var top := Vector3(base.get_center().x, base.end.y, base.get_center().z)
	var to_p := player.global_position - top
	to_p.y = 0.0
	to_p = to_p.normalized() if to_p.length() > 0.05 else Vector3(0, 0, 1)
	var w := maxf(base.size.x, base.size.z)
	_ghost_fire = fire
	_ghost = Node3D.new()
	_ghost.set_meta("audit_skip", true)
	add_child(_ghost)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("9aa0a8")
	m.metallic = 0.4
	var lid := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = w * 0.5 + 0.03
	cm.bottom_radius = w * 0.5 + 0.03
	cm.height = 0.025
	cm.radial_segments = 12
	lid.mesh = cm
	lid.material_override = m
	_ghost.add_child(lid)
	var knob := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.035
	km.bottom_radius = 0.045
	km.height = 0.05
	km.radial_segments = 8
	knob.mesh = km
	knob.material_override = pixel_material("dunkel")
	knob.position.y = 0.04
	_ghost.add_child(knob)
	if _tool:
		_tool.visible = false
	var from := top + to_p * 0.7 + Vector3(0, 0.6, 0)
	var to := top + Vector3(0, 0.45, 0)
	var apply := func(t: float) -> void:
		if is_instance_valid(_ghost):
			_ghost.global_position = from.lerp(to, t)
			_ghost.rotation.x = lerpf(-0.5, 0.0, t) * (1.0 if to_p.z >= 0.0 else -1.0)
			(fire["root"] as Node3D).scale = Vector3.ONE * (1.0 - 0.3 * t)
	if OS.get_environment("LNA_DEBUG") == "m1:lid":
		apply.call(0.6)
		return
	drag("Deckel über das Feuer schieben", Vector2.UP, apply, func() -> void:
		_drop_ghost()
		try_extinguish(fire), 300.0)


func _drop_ghost() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	if _tool and is_instance_valid(_tool):
		_tool.visible = true


func _tick(_delta: float) -> void:
	# Mit Esc losgelassen: Deckel wieder in die Hand
	if _ghost != null and not _drag_apply.is_valid() and not OS.get_environment("LNA_DEBUG").begins_with("m1:"):
		_drop_ghost()
		if not _ghost_fire.is_empty() and not _ghost_fire["out"]:
			(_ghost_fire["root"] as Node3D).scale = Vector3.ONE


func _on_fire_interact(fire: Dictionary) -> void:
	if fire == f_gas:
		if held == "":
			if not _spray_probe:
				toast("Tipp: Woher kommt hier der Brennstoff? Schau dir die Gasflasche daneben an.", 3.0)
		else:
			try_extinguish(fire)
		return
	if fire == f_korb and not _unplugged and held != "":
		if _spray_probe:
			Sfx.play("ui_error")
			toast("Halt! Erst den Stecker vom Lötkolben ziehen, sonst entzündet sich das Papier gleich wieder.", 3.5)
			return
		say("Löschi", ["Halt! Der Lötkolben auf dem Schreibtisch ist noch an und glüht. Er ist die Wärmequelle für dieses Feuer.",
			"Zieh zuerst den Stecker. Sonst entzündet sich das Papier gleich wieder."])
		return
	if held == "deckel" and not _spray_probe and str((RULES.get(fire["cls"], {}) as Dictionary).get("deckel", "")) == "ok" and _busy == 0:
		_lid_drag(fire)
		return
	try_extinguish(fire)


func _on_fire_out(fire: Dictionary) -> void:
	var cause := "valve"
	if fire != f_gas or not fire.has("cause"):
		cause = held
	var msg := ""
	match cause:
		"deckel", "decke":
			msg = "Der Deckel sperrt die Luft aus. Du hast den SAUERSTOFF entzogen."
		"wasser", "schaum":
			msg = "Das Wasser kühlt das Papier unter die Zündtemperatur. Du hast die WÄRME entzogen."
		"abc":
			msg = "Das Pulver erstickt die Flamme. Das war ein guter Löschversuch."
		"valve":
			msg = "Ohne nachströmendes Gas geht die Flamme aus. Du hast den BRENNSTOFF entzogen."
		_:
			msg = "Das Feuer ist aus."
	var idx := 0
	if fire == f_gas:
		idx = 1
	elif fire == f_korb:
		idx = 2
	task_done(idx)
	_solved += 1
	if _solved >= 3:
		say("Löschi", [msg, "Alle drei Brände sind aus! Jetzt noch ein kurzes Quiz."], _start_quiz)
	else:
		say("Löschi", [msg, "Noch %d Brand%s." % [3 - _solved, "" if 3 - _solved == 1 else "e"]])


func _start_quiz() -> void:
	run_quiz(QUIZ, func(right: int, total: int) -> void:
		task_done(3)
		strikes += total - right
		finish(true, "Mission 1 bestanden", ["Du hast alle drei Seiten des Branddreiecks kennengelernt: Sauerstoff, Brennstoff und Wärme.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Fehlt eine Seite, geht das Feuer aus."]))


func _debug_auto() -> void:
	# Station 1: Deckel nehmen und mit der Maus über die Tonne schieben
	_take(_deckel)
	await get_tree().create_timer(0.3).timeout
	_on_fire_interact(f_tonne)
	await _dbg_wait()
	# Station 2: Gasflasche ansehen (Antwort 0: zudrehen), Ventil zudrehen
	_dbg_answer = 0
	_use_valve()
	await _dbg_wait()
	# Station 3: erst ohne Stecker ziehen löschen wollen (Löschi hält dich auf), dann Stecker ziehen und löschen
	_take(_wasser)
	await get_tree().create_timer(0.3).timeout
	_on_fire_interact(f_korb)
	await _dbg_wait()
	_inspect_solder()
	await _dbg_wait()
	_dbg_answer = 1   # Quiz startet gleich nach dem letzten Brand
	_on_fire_interact(f_korb)
	await get_tree().create_timer(0.3).timeout
	print("M1 tonne=%s gas=%s korb=%s unplugged=%s valve_t=%.2f" % [f_tonne["out"], f_gas["out"], f_korb["out"], _unplugged, _valve_t])


## Wartet, bis Ziehen, Nahansicht und Dialoge vorbei sind.
func _dbg_wait() -> void:
	await get_tree().create_timer(0.4).timeout
	while _drag_apply.is_valid() or _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.2).timeout


## Testbilder: LNA_DEBUG=m1:valve (Gasflasche in der Hand), m1:solder (Lötkolben), m1:lid (Deckel halb drüber),
## m1:plug (Stecker halb gezogen), m1:station3 (Blick auf Station 3)
func _debug_view() -> void:
	hud._active = false
	hud._dialog.visible = false
	hud.dialog_finished.emit()
	var mode := OS.get_environment("LNA_DEBUG").substr(3)
	match mode:
		"valve":
			_use_valve()
		"solder":
			_inspect_solder()
		"lid":
			player.global_position = Vector3(-4.2, 0.05, -0.7)
			_take(_deckel)
			await get_tree().create_timer(0.3).timeout
			_on_fire_interact(f_tonne)
			_dbg_cam(Vector3(-3.3, 1.7, -0.6), Vector3(-4.2, 0.7, -1.9))
		"plug", "station3":
			if mode == "plug":
				_plug_apply(0.6)
			_dbg_cam(Vector3(5.5, 1.5, -2.9), Vector3(4.2, 0.85, -4.2))
		"valve2":
			_valve_apply(0.5)
			_dbg_cam(Vector3(0.9, 1.5, -1.2), Vector3(1.4, 0.8, -2.25))
