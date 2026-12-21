extends MissionBase
## M4 Fettbrand und Löscher-Training (Pausenküche): erst den Fettbrand richtig löschen, dann zu jedem Brand den passenden Löscher wählen.

const OK_TEXT := {
	"F": "Fettbrand gehört zur Brandklasse F. Richtig sind Deckel, Löschdecke oder ein Fettbrandlöscher. Niemals Wasser!",
	"A": "Papier ist ein fester Stoff, Brandklasse A. Wasser, Schaum und ABC-Pulver löschen ihn.",
	"B": "Brennende Flüssigkeiten sind Brandklasse B. Hier helfen Schaum, ABC-Pulver und CO2, aber kein Wasser.",
	"E": "Elektrobrände löschst du mit CO2 oder ABC-Pulver, nie mit Wasser. Wenn möglich, erst den Stecker ziehen.",
}
const QUIZ := [
	{"q": "Zu welcher Brandklasse gehören brennendes Speiseöl und Speisefett?", "a": ["Brandklasse A", "Brandklasse F", "Brandklasse D"], "c": 1,
		"e": "F wie Fett. Dafür gibt es spezielle Fettbrandlöscher."},
	{"q": "Was darfst du bei einem Elektrobrand auf keinen Fall benutzen?", "a": ["Wasser", "CO2-Löscher", "ABC-Pulverlöscher"], "c": 0,
		"e": "Wasser leitet Strom. Es besteht Stromschlaggefahr."},
]

var f_fett: Dictionary
var _herd_on: bool = true
var _herd: Interactable
var _outs: int = 0
var _phase2: bool = false
# Anfassen: Drehknopf am Herd, Deckel/Decke auflegen, Löscher ansehen, Sicherungsstift ziehen
const LABELS := {
	"wasser": {"name": "WASSER", "cls": ["A"], "extra": ""},
	"schaum": {"name": "SCHAUM", "cls": ["A", "B"], "extra": ""},
	"co2": {"name": "CO2", "cls": ["B"], "extra": "auch für Elektrogeräte"},
	"abc": {"name": "PULVER", "cls": ["A", "B", "C"], "extra": "auch für Elektrogeräte"},
	"fett": {"name": "FETTBRAND", "cls": ["F"], "extra": "für Speiseöl und Speisefett"},
}
const CLS_INFO := {"A": "A = feste Stoffe (Papier, Holz)", "B": "B = Flüssigkeiten (Benzin, Lösungsmittel)", "C": "C = Gase",
	"D": "D = Metalle", "F": "F = Speiseöl und Speisefett"}
var _knob: Node3D
var _knob_t := 0.0
var _deckel: Interactable
var _ext: Dictionary = {}          # Schlüssel -> Löscher an der Löscher-Wand
var _seen: Dictionary = {}         # Schlüssel -> schon genau angeschaut
var _ghost: Node3D                 # Deckel oder Decke, die gerade mit der Maus auf den Topf gezogen wird
var _ghost_fire: Dictionary = {}
var _pin: Node3D


func _setup() -> void:
	index = 3
	title = "Fettbrand und Löscher-Training"
	time_limit = 420.0
	HX = 8.0
	HZ = 6.0
	floor_kind = "fliese"
	wall_kind = "wand_gelb"


func _intro() -> Array:
	return ["Frau Funke", ["Das ist unsere Pausenküche, %s. Und oh nein, da hat jemand einen Topf mit Öl vergessen!" % Game.player_name,
		"Das Öl brennt. Das ist ein Fettbrand, und der ist ganz schön tückisch.",
		"Überleg gut, was du tun darfst und was auf keinen Fall. Danach üben wir mit den Löschern: Such dir zu jedem Feuer den passenden aus.",
		"Löscher: linke Maustaste gedrückt halten und auf die Glut zielen. Du hast 7 Minuten, falsche Löschmittel kosten Zeit."]]


func _build() -> void:
	# --- Küchenzeile an der Nordwand
	sign_plate("PAUSENKÜCHE", Vector3(0, 2.75, -HZ), S, 0.26, "room")
	place("deko_kuehlschrank", Vector3(-7.2, 0, -HZ), S, "wall_floor")
	_herd = place("moebel_herd", Vector3(-5.6, 0, -HZ), S, "wall_floor", "Herd ausschalten")
	_herd.interacted.connect(func(_p: Node) -> void: _herd_use())
	_build_knob()
	var topf := place("moebel_topf_oel", Vector3(-5.6, 0, -HZ + 0.35), S, "top", "", 1.0, _herd, false)
	f_fett = fire_on(topf, "F", "Topf mit brennendem Öl", 1.5, 0.04)
	var sp := place("moebel_spuele", Vector3(-3.6, 0, -HZ), S, "wall_floor", "Wasser holen")
	sp.interacted.connect(func(_p: Node) -> void:
		set_held("eimer")
		toast("Du füllst einen Eimer mit Wasser.", 3.0))
	# Arbeitsplatte mit Mikrowelle und Kaffeemaschine
	var korpus := solid_box(Vector3(3.0, 0.86, 0.6), Vector3(-1.05, 0.43, -HZ + 0.3), pixel_material("hell"))
	var platte := solid_box(Vector3(3.04, 0.05, 0.64), Vector3(-1.05, 0.885, -HZ + 0.32), pixel_material("holz_hell", 3.0))
	platte.set_meta("support_for", korpus)
	place("deko_mikrowelle", Vector3(-1.9, 0, -HZ + 0.3), S, "top", "", 1.0, platte, false)
	place("moebel_kaffeemaschine", Vector3(-0.4, 0, -HZ + 0.3), S, "top", "", 1.0, platte, false)
	place("moebel_haengeschrank", Vector3(-1.05, 1.95, -HZ), S, "wall", "", 1.0, null, false)
	place("moebel_wasserspender", Vector3(2.2, 0, -HZ), S, "wall_floor")
	place("moebel_pflanze", Vector3(HX - 0.6, 0, -5.3), S, "floor", "", 1.5)
	# --- Essbereich
	var t1 := place("moebel_esstisch", Vector3(-1.0, 0, -2.2), S)
	place("moebel_esstisch", Vector3(2.4, 0, -2.2), S)
	for cx in [-1.4, -0.6]:
		place("deko_stuhl_schlicht", Vector3(cx, 0, -1.4), N, "floor", "", 1.0, null, false)
	for cx in [2.0, 2.8]:
		place("deko_stuhl_schlicht", Vector3(cx, 0, -1.4), N, "floor", "", 1.0, null, false)
	_deckel = make_pickup("deckel", Vector3(-1.2, 0, -2.2), S, 1.0, "top", t1)
	# --- Westwand: Löschdecke, Verbotsschild
	make_pickup("decke", Vector3(-HX, 1.3, -3.0), E, 2.2, "wall")
	sign_plate("LÖSCHDECKE", Vector3(-HX, 1.9, -3.0), E, 0.13, "fire")
	place("schild_feuer_verboten", Vector3(-HX, 1.7, -0.6), E, "wall", "", 1.2, null, false)
	# Gemütliche Sitzecke und Fliesenspiegel, damit die Pausenküche bewohnt aussieht
	var tile := pixel_material("fliese", 4.0)
	var bs := solid_box(Vector3(8.6, 0.65, 0.03), Vector3(-3.7, 1.25, -HZ + 0.015), tile, false)
	bs.set_meta("audit_skip", true)
	place("deko_teppich", Vector3(5.6, 0, -4.4), S, "floor", "", 1.0, null, false)
	place("deko_sofa", Vector3(5.6, 0, -HZ), S, "wall_floor", "", 1.0, null, false)
	place("moebel_pflanze", Vector3(3.9, 0, -HZ + 0.55), S, "floor", "", 1.3, null, false)
	place("deko_bilderrahmen", Vector3(5.6, 1.75, -HZ), S, "wall", "", 1.0, null, false)
	place("deko_wanduhr", Vector3(-HX, 2.3, -3.0), E, "wall", "", 1.0, null, false)
	# --- Ostwand: Löscher-Wand mit Beschriftung
	var board := solid_box(Vector3(0.04, 1.9, 4.9), Vector3(HX - 0.02, 1.35, 0.0), pixel_material("hell"), false)
	board.set_meta("audit_skip", true)
	var rim := solid_box(Vector3(0.03, 0.32, 4.9), Vector3(HX - 0.04, 2.14, 0.0), pixel_material("rot"), false)
	rim.set_meta("audit_skip", true)
	sign_text("LÖSCHER-WAND", Vector3(HX - 0.06, 2.14, 0.0), W, 0.2, UiTheme.C_WHITE)
	var keys := ["wasser", "schaum", "co2", "abc", "fett"]
	var names := ["WASSER", "SCHAUM", "CO2", "PULVER", "FETT"]
	for i in keys.size():
		var z := -1.8 + i * 0.9
		var ext := make_pickup(keys[i], Vector3(HX - 0.04, 1.0, z), W, 1.35, "wall")
		sign_text(names[i], Vector3(HX - 0.07, 1.68, z), W, 0.12, Color("33363d"))
		# Erst genau anschauen (Etikett mit Brandklassen), dann mitnehmen
		for c: Dictionary in ext.interacted.get_connections():
			ext.interacted.disconnect(c["callable"])
		ext.prompt_text = "%s ansehen" % HELD_NAMES[keys[i]]
		ext.interacted.connect(func(_p: Node) -> void: _wall_use(ext))
		_ext[keys[i]] = ext
	set_tasks(["Fettbrand am Herd löschen"])
	set_hints(["Erst den Herd aus: Drück E am Herd links an der Küchenzeile und dreh den Knopf mit der Maus nach links auf 0. Dann den Deckel vom Esstisch oder die Löschdecke von der linken Wand holen, am Topf E drücken und mit der Maus darüberziehen. Niemals Wasser!"])
	if OS.get_environment("LNA_DEBUG").begins_with("m4:"):
		get_tree().create_timer(0.8).timeout.connect(_debug_view)


func _herd_off() -> void:
	if not _herd_on:
		return
	_herd_on = false
	_herd.prompt_text = ""
	Sfx.play("ui_confirm")
	toast("Herd aus. Das Fett wird nicht weiter erhitzt.", 3.0)


# ---------------------------------------------------------------- Drehknopf am Herd
func _build_knob() -> void:
	var a := combined_aabb(_herd, self)
	_knob = Node3D.new()
	_knob.set_meta("audit_skip", true)
	add_child(_knob)
	_knob.position = Vector3(a.end.x - 0.13, a.end.y - 0.1, a.end.z + 0.02)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.04
	cm.height = 0.035
	cm.radial_segments = 10
	cap.mesh = cm
	cap.material_override = pixel_material("dunkel")
	cap.rotation.x = PI / 2.0
	_knob.add_child(cap)
	var grip := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.016, 0.07, 0.02)
	grip.mesh = gm
	grip.material_override = pixel_material("dunkel")
	grip.position.z = 0.02
	_knob.add_child(grip)
	var mark := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.008, 0.026, 0.006)
	mark.mesh = mm
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("ff3b2f")
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = red
	mark.position = Vector3(0, 0.022, 0.032)
	_knob.add_child(mark)
	# Skala: 0 oben, 3 rechts unten (Knopf steht auf Stufe 3)
	# kleine Skala direkt am Knopf (darf klein sein, man steht davor)
	sign_text("0", _knob.position + Vector3(0, 0.065, -0.012), S, 0.035, Color("f1f1ec"), 0.0, Color("1d1f23")).set_meta("small_ok", true)
	sign_text("3", _knob.position + Vector3(0.06, -0.03, -0.012), S, 0.035, Color("ff8a2a"), 0.0, Color("1d1f23")).set_meta("small_ok", true)
	_knob_apply(0.0)


func _knob_apply(t: float) -> void:
	_knob_t = t
	_knob.rotation.z = lerpf(-2.1, 0.0, t)


func _herd_use() -> void:
	if not _herd_on or _busy > 0:
		return
	drag("Drehknopf am Herd auf 0 drehen", Vector2.LEFT, _knob_apply, _herd_off, 280.0, _knob_t)


# ---------------------------------------------------------------- Löscher-Wand: ansehen, nehmen, Sicherungsstift
func _ext_model(key: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)   # nur kurz in den Baum, damit die Maße stimmen
	var m := load_model(PICKUP_MODELS[key])
	root.add_child(m)
	var a := combined_aabb(m, root)
	var info: Dictionary = LABELS[key]
	var cx := a.position.x + a.size.z * 0.5   # Mitte des runden Körpers (auf der +X-Seite hängen Schlauch und Griff)
	var fz := a.position.z - 0.004
	var cy := a.position.y + a.size.y * 0.42
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(a.size.z * 0.8, 0.17, 0.004)
	plate.mesh = pm
	plate.material_override = pixel_material("papier")
	plate.position = Vector3(cx, cy, fz)
	root.add_child(plate)
	var title_l := _tiny_label(str(info["name"]), Vector3(cx, cy + 0.058, fz - 0.003), Color("b71c1c"), 0.0006)
	root.add_child(title_l)
	var cls: Array = info["cls"]
	var w := 0.036
	var x0 := cx - (cls.size() - 1) * (w + 0.006) * 0.5
	for i in cls.size():
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, w, 0.003)
		box.mesh = bm
		box.material_override = pixel_material("dunkel")
		box.position = Vector3(x0 + (cls.size() - 1 - i) * (w + 0.006), cy + 0.005, fz - 0.003)   # gespiegelt, weil das Etikett nach -Z schaut
		root.add_child(box)
		root.add_child(_tiny_label(str(cls[i]), box.position + Vector3(0, 0, -0.003), Color("ffffff"), 0.0007))
	if str(info["extra"]) != "":
		var ex := _tiny_label(str(info["extra"]), Vector3(cx, cy - 0.05, fz - 0.003), Color("1d1f23"), 0.00028)
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ex.width = 0.13 / ex.pixel_size
		root.add_child(ex)
	remove_child(root)
	return root


func _tiny_label(text: String, pos: Vector3, col: Color, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.position = pos
	l.rotation.y = PI   # Vorderseite zeigt nach -Z
	return l


func _wall_use(body: Interactable) -> void:
	if _busy > 0 or finished:
		return
	var key: String = body.get_meta("key")
	if _seen.get(key, false):
		_take_ext(body)
		return
	var info: Dictionary = LABELS[key]
	var cls: Array = info["cls"]
	var legend: Array = []
	for c: String in cls:
		legend.append(CLS_INFO[c])
	var etikett := "Brandklassen: %s · %s" % [" ".join(cls), str(info["name"]).capitalize() if key != "co2" else "CO2"]
	if str(info["extra"]) != "":
		etikett += ", " + str(info["extra"])
	inspect(_ext_model(key), HELD_NAMES[key], "Auf jedem Löscher steht, wofür er taugt. Die Buchstaben sind die Brandklassen: A fest, B flüssig, C Gas, D Metall, F Speisefett.",
		[{"pos": Vector3(-0.75, -0.3, -1), "label": "Etikett", "text": etikett + ". " + ", ".join(legend) + "."},
		 {"pos": Vector3(0, 0.95, -0.3), "label": "Sicherungsstift", "text": "Der gelbe Stift mit Plombe sichert den Griff. Erst ziehen, dann kannst du sprühen."}],
		["Mitnehmen", "Zurückhängen"], func(a: int) -> void:
			_seen[key] = true
			if a == 0:
				_take_ext(body)
			else:
				Sfx.play("ui_back", 1.0, -6.0), true)


func _take_ext(body: Interactable) -> void:
	_take(body)
	if held == str(body.get_meta("key")) and not body.get_meta("pinned", false):
		_pin_drag(body)


## Gelber Sicherungsstift oben am Löscher in deiner Hand: mit der Maus nach links herausziehen.
func _pin_drag(body: Interactable) -> void:
	if _drag_apply.is_valid():
		return
	_make_pin()
	drag("Sicherungsstift ziehen", Vector2.LEFT, _pin_apply, func() -> void:
		body.set_meta("pinned", true)
		Sfx.play("ui_confirm", 1.3)
		if is_instance_valid(_pin):
			_pin.set_meta("falling", true)
			var tw := create_tween()
			tw.tween_property(_pin, "position", _pin.position + Vector3(-0.1, -0.35, 0), 0.4)
			tw.tween_callback(_pin.queue_free)
		toast("Stift raus! Jetzt: linke Maustaste halten und auf die Glut zielen.", 3.0), 220.0)


func _make_pin() -> void:
	if is_instance_valid(_pin):
		_pin.queue_free()
	_pin = Node3D.new()
	player.camera.add_child(_pin)
	var yel := StandardMaterial3D.new()
	yel.albedo_color = Color("ffd23f")
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.014
	tm.outer_radius = 0.022
	tm.rings = 12
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = yel
	ring.rotation.x = PI / 2.0
	ring.position.x = -0.03
	_pin.add_child(ring)
	var rod := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.05, 0.005, 0.005)
	rod.mesh = rm
	rod.material_override = pixel_material("stahl")
	rod.position.x = 0.0
	_pin.add_child(rod)
	_pin.set_meta("base", Vector3(0.385, -0.115, -0.6))
	_pin_apply(0.0)


func _pin_apply(t: float) -> void:
	if is_instance_valid(_pin):
		_pin.position = (_pin.get_meta("base") as Vector3) + Vector3(-0.09 * t, 0, 0)


# ---------------------------------------------------------------- Deckel oder Decke auf den Topf ziehen
func _lid_drag(fire: Dictionary) -> void:
	var kind := held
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
	if kind == "deckel":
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
	else:
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color("e7e1d2")
		cloth.roughness = 1.0
		var c := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w + 0.2, 0.02, w + 0.2)
		c.mesh = bm
		c.material_override = cloth
		_ghost.add_child(c)
	if _tool:
		_tool.visible = false
	var from := top + to_p * 0.7 + Vector3(0, 0.55, 0)
	var to := top + Vector3(0, 0.45, 0)
	var sgn := 1.0 if to_p.z >= 0.0 else -1.0
	var apply := func(t: float) -> void:
		if is_instance_valid(_ghost):
			_ghost.global_position = from.lerp(to, t)
			_ghost.rotation.x = lerpf(-0.6, 0.0, t) * sgn
			(fire["root"] as Node3D).scale = Vector3.ONE * (1.0 - 0.3 * t)
	if OS.get_environment("LNA_DEBUG") == "m4:lid":
		apply.call(0.6)
		return
	drag("Deckel auf den Topf ziehen" if kind == "deckel" else "Löschdecke über den Topf ziehen", Vector2.UP, apply, func() -> void:
		_drop_ghost()
		try_extinguish(fire), 300.0)


func _drop_ghost() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	if _tool and is_instance_valid(_tool):
		_tool.visible = true


func _tick(_delta: float) -> void:
	# Mit Esc losgelassen: Deckel wieder in die Hand, Stift bleibt stecken
	if not _drag_apply.is_valid() and not OS.get_environment("LNA_DEBUG").begins_with("m4:"):
		if _ghost != null:
			_drop_ghost()
			if not _ghost_fire.is_empty() and not _ghost_fire["out"]:
				(_ghost_fire["root"] as Node3D).scale = Vector3.ONE
		# Stift nur zeigen, solange der Löscher in der Hand noch gesichert ist
		if is_instance_valid(_pin) and not _pin.has_meta("falling") and (held == "" or _held_src == null or not is_instance_valid(_held_src) or _held_src.get_meta("pinned", false)):
			_pin.queue_free()


func _on_fire_interact(fire: Dictionary) -> void:
	if fire == f_fett and _herd_on and held != "":
		say("Löschi", ["Halt! Der Herd heizt noch. Dann entzündet sich das Fett gleich wieder.", "Schalte zuerst den Herd aus, dann löschst du."])
		return
	if HeldTool.is_spray(held) and _held_src and is_instance_valid(_held_src) and not _held_src.get_meta("pinned", false):
		Sfx.play("ui_error")
		toast("Der Sicherungsstift steckt noch! Zieh ihn erst heraus.", 3.0)
		_pin_drag(_held_src)
		return
	if held in ["deckel", "decke"] and not _spray_probe and _busy == 0 and str((RULES.get(fire["cls"], {}) as Dictionary).get(held, "")) == "ok":
		_lid_drag(fire)
		return
	try_extinguish(fire)


func _on_fire_out(fire: Dictionary) -> void:
	_outs += 1
	var cls: String = fire["cls"]
	var done_i := 0
	if cls == "A":
		done_i = 1
	elif cls == "B":
		done_i = 2
	elif cls == "E":
		done_i = 3
	task_done(done_i)
	if fire == f_fett:
		say("Frau Funke", ["Sehr gut!", OK_TEXT["F"], "Jetzt wird geübt: Auf dem Hof stehen weitere Brände. Hol dir an der Löscher-Wand den passenden Löscher."], _start_phase2)
	elif _outs >= 4:
		say("Löschi", [OK_TEXT[cls], "Alle Brände sind gelöscht! Jetzt noch zwei kurze Fragen."], _quiz)
	else:
		say("Löschi", [OK_TEXT[cls], "Weiter so!"])


func _start_phase2() -> void:
	_phase2 = true
	if strikes == 0:
		earn("fettprofi")
	set_tasks(["Fettbrand am Herd löschen", "Papierkorb löschen", "Brennende Flüssigkeit löschen", "Elektrobrand löschen"])
	set_hints(["", "Der Papierkorb ist ein fester Stoff, Brandklasse A. Schau an der Löscher-Wand rechts aufs Etikett: Wo steht ein A drauf?",
		"Das Fass mit Lösungsmittel ist eine brennende Flüssigkeit, Brandklasse B. Such an der Löscher-Wand einen Löscher mit B. Kein Wasser!",
		"Die Steckdosenleiste auf dem Schreibtisch brennt: ein Elektrobrand. Nimm CO2 oder Pulver (\"auch für Elektrogeräte\"), niemals Wasser."])
	task_done(0)
	var korb := place("moebel_papierkorb", Vector3(3.2, 0, 0.4), S)
	fire_on(korb, "A", "Papierkorb", 1.3, 0.05)
	var fass := place("moebel_metalltonne", Vector3(4.2, 0, 2.6), S)
	sign_text("BRENNBAR", Vector3(4.2, 0.42, 2.6 + 0.29), S, 0.12, UiTheme.C_YELLOW, 0.0, Color("1d1f23"))
	fire_on(fass, "B", "Fass mit Lösungsmittel", 1.4, 0.1)
	var desk := place("moebel_schreibtisch", Vector3(-1.5, 0, 3.0), S)
	var leiste := place("moebel_steckdosenleiste", Vector3(-1.3, 0, 3.0), S, "top", "", 1.3, desk, false)
	place("moebel_laptop", Vector3(-1.9, 0, 3.0), S, "top", "", 1.0, desk, false)
	fire_on(leiste, "E", "Brennende Steckdosenleiste", 1.2)
	audit_late("m4_phase2")


func _quiz() -> void:
	run_quiz(QUIZ, func(right: int, total: int) -> void:
		strikes += total - right
		finish(true, "Mission 4 bestanden", ["Du weißt jetzt, was bei einem Fettbrand zu tun ist und welche Löscher zu welchem Brand passen.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Fettbrand nie mit Wasser. Elektrobrand nie mit Wasser. Flüssigkeiten nie mit Wasser."]))


func _debug_auto() -> void:
	# Herd per Drehknopf aus, Deckel vom Esstisch auf den Topf ziehen
	_herd_use()
	await _dbg_wait()
	_take(_deckel)
	await get_tree().create_timer(0.3).timeout
	_on_fire_interact(f_fett)
	await get_tree().create_timer(2.0).timeout
	await _dbg_wait()
	var want := {"A": "wasser", "B": "schaum", "E": "co2"}
	for f: Dictionary in fires:
		if f["out"]:
			continue
		if f["cls"] == "E":
			set_held("eimer")
			try_extinguish(f)   # Fehlversuch bei E (Wasser)
			await get_tree().create_timer(0.5).timeout
		# Löscher an der Wand ansehen (Antwort 0: mitnehmen), Sicherungsstift ziehen, löschen
		_dbg_answer = 0
		_wall_use(_ext[want[f["cls"]]])
		await _dbg_wait()
		_on_fire_interact(f)
		print("M4 %s held=%s pinned=%s out=%s herd_on=%s knob=%.2f" % [f["cls"], held, _held_src.get_meta("pinned", false) if _held_src else false, f["out"], _herd_on, _knob_t])
		await get_tree().create_timer(0.8).timeout
		await _dbg_wait()
	print("M4 herd_on=%s knob=%.2f fires_out=%d pinned=%s" % [_herd_on, _knob_t, _outs, [_ext["wasser"].get_meta("pinned", false), _ext["schaum"].get_meta("pinned", false), _ext["co2"].get_meta("pinned", false)]])


## Wartet, bis Ziehen, Nahansicht und Dialoge vorbei sind.
func _dbg_wait() -> void:
	await get_tree().create_timer(0.4).timeout
	while _drag_apply.is_valid() or _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.2).timeout


## Testbilder: LNA_DEBUG=m4:inspect (Schaumlöscher in der Hand), m4:inspect_co2, m4:knob (Herd mit Drehknopf),
## m4:lid (Löschdecke halb über dem Topf), m4:pin (Löscher in der Hand, Stift halb gezogen)
func _debug_view() -> void:
	hud._active = false
	hud._dialog.visible = false
	hud.dialog_finished.emit()
	var mode := OS.get_environment("LNA_DEBUG").substr(3)
	match mode:
		"inspect":
			_wall_use(_ext["schaum"])
		"inspect_co2":
			_wall_use(_ext["co2"])
		"knob":
			_knob_apply(0.35)
			_dbg_cam(Vector3(-5.2, 1.3, -4.6), Vector3(-5.5, 0.8, -HZ))
		"lid":
			_herd_off()
			player.global_position = Vector3(-5.6, 0.05, -4.3)
			_seen["decke"] = true
			set_held("decke")
			_on_fire_interact(f_fett)
			_dbg_cam(Vector3(-4.6, 1.8, -4.0), Vector3(-5.6, 0.9, -HZ + 0.3))
		"pin":
			player.global_position = Vector3(5.5, 0.05, 0.0)
			player.look_at_point(Vector3(HX, 1.2, 0.0))
			_take(_ext["schaum"])
			_make_pin()
			_pin_apply(0.5)
