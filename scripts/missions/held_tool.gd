class_name HeldTool
extends Node3D
## Das, was man gerade in der Hand hält: sichtbar unten rechts im Bild.
## Feuerlöscher sprüht man selbst: linke Maustaste gedrückt halten und auf die Glut zielen.
## Der Inhalt ist begrenzt (Wasser/Schaum ca. 12 s, CO2 nur ca. 8 s).

const CAPACITY := {"wasser": 12.0, "schaum": 12.0, "co2": 8.0, "abc": 10.0, "fett": 10.0}
const SPRAY_COLORS := {
	"wasser": [Color("d8ecff"), Color(0.55, 0.75, 1.0, 0.0)],
	"schaum": [Color("ffffff"), Color(0.95, 0.95, 0.9, 0.0)],
	"co2": [Color("f4f7fa"), Color(0.85, 0.88, 0.92, 0.0)],
	"abc": [Color("fff2c4"), Color(0.95, 0.9, 0.7, 0.0)],
	"fett": [Color("ffe6ec"), Color(0.95, 0.85, 0.9, 0.0)],
}
const RANGE := 4.6
const CONE_DEG := 15.0

var key: String = ""
var content: float = 0.0
var capacity: float = 0.0
var spraying: bool = false
var mission: MissionBase
var _model: Node3D
var _jet: GPUParticles3D
var _snd_t := 0.0
var _hp: Dictionary = {}        # Feuer -> verbleibende Sprühzeit
var _blocked: bool = false      # nach Fehlversuch erst Taste loslassen
var _kick := 0.0
var _t := 0.0


static func is_spray(k: String) -> bool:
	return CAPACITY.has(k)


func setup(m: MissionBase, k: String) -> void:
	mission = m
	key = k
	capacity = CAPACITY.get(k, 0.0)
	content = capacity
	_build_model()
	if is_spray(k):
		_build_jet()


func _build_model() -> void:
	if MissionBase.HELD_MODELS.has(key):
		_model = mission.load_model(MissionBase.HELD_MODELS[key])
	else:
		_model = Node3D.new()
		var m := StandardMaterial3D.new()
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		if key == "eimer":
			m.albedo_color = Color("3a86c8")
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.15
			cyl.bottom_radius = 0.11
			cyl.height = 0.26
			cyl.radial_segments = 8
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = m
			mi.position.y = 0.13
			_model.add_child(mi)
			var water := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.135
			wm.bottom_radius = 0.135
			wm.height = 0.01
			wm.radial_segments = 8
			water.mesh = wm
			var wmat := StandardMaterial3D.new()
			wmat.albedo_color = Color("9fd3ff")
			water.material_override = wmat
			water.position.y = 0.24
			_model.add_child(water)
		else:   # Metalldeckel
			m.albedo_color = Color("9aa0a8")
			var bm := BoxMesh.new()
			bm.size = Vector3(0.4, 0.04, 0.4)
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.material_override = m
			_model.add_child(mi)
			var kb := BoxMesh.new()
			kb.size = Vector3(0.1, 0.06, 0.1)
			var knob := MeshInstance3D.new()
			knob.mesh = kb
			knob.material_override = m
			knob.position.y = 0.05
			_model.add_child(knob)
	add_child(_model)
	_no_shadows(_model)
	# Größe so anpassen, dass es im Bild gut aussieht
	var a := WorldBuilder.combined_aabb(_model, self)
	var hgt := maxf(a.size.y, 0.01)
	var want := 0.34
	match key:
		"decke":
			want = 0.3
		"deckel":
			want = 0.05
		"eimer":
			want = 0.26
	var k := want / hgt
	if key == "deckel":
		k = 1.0
	_model.scale = Vector3.ONE * k
	a = WorldBuilder.combined_aabb(_model, self)
	_model.position = -Vector3(a.get_center().x, a.position.y, a.get_center().z)
	match key:
		"deckel":
			position = Vector3(0.0, -0.36, -0.62)
			rotation = Vector3(deg_to_rad(70), 0, 0)
		"decke":
			position = Vector3(0.3, -0.42, -0.55)
			rotation = Vector3(deg_to_rad(10), deg_to_rad(-15), 0)
		"eimer":
			position = Vector3(0.3, -0.48, -0.6)
			rotation = Vector3(deg_to_rad(8), deg_to_rad(-10), 0)
		_:
			position = Vector3(0.34, -0.44, -0.62)
			rotation = Vector3(deg_to_rad(4), deg_to_rad(80), deg_to_rad(0))


func _no_shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadows(c)


func _build_jet() -> void:
	_jet = GPUParticles3D.new()
	_jet.amount = 140
	_jet.lifetime = 0.55
	_jet.local_coords = false
	_jet.emitting = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0, -1)
	mat.spread = 7.0 if key != "co2" else 12.0
	mat.initial_velocity_min = 7.0
	mat.initial_velocity_max = 9.0
	mat.gravity = Vector3(0, -3.0 if key == "wasser" else -1.2, 0)
	mat.scale_min = 0.7
	mat.scale_max = 1.4
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.6))
	sc.add_point(Vector2(1, 2.2 if key in ["co2", "abc"] else 1.3))
	var sct := CurveTexture.new()
	sct.curve = sc
	mat.scale_curve = sct
	var grad := Gradient.new()
	var cols: Array = SPRAY_COLORS[key]
	grad.set_color(0, cols[0])
	grad.set_color(1, cols[1])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	_jet.process_material = mat
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.045
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = sm
	_jet.draw_pass_1 = bm
	# Düse etwas links vom Löscher, damit der Strahl zur Bildmitte geht
	get_parent().add_child.call_deferred(_jet)
	_jet.set_deferred("position", _nozzle())
	_jet.set_deferred("rotation", Vector3(deg_to_rad(6), deg_to_rad(14), 0))


## Vorderste Spitze des Modells (Schlauchende) in Kamera-Koordinaten.
func _nozzle() -> Vector3:
	var best := Vector3(0.2, -0.32, -0.9)
	var bz := 0.0
	var stack: Array = [_model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var a: AABB = transform * (_model.transform * (_rel(mi) * mi.get_aabb()))
			if a.position.z < bz:
				bz = a.position.z
				best = Vector3(a.get_center().x, a.get_center().y, a.position.z)
		stack.append_array(n.get_children())
	return best


func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != _model and cur is Node3D:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _exit_tree() -> void:
	if is_instance_valid(_jet):
		_jet.queue_free()


func can_act() -> bool:
	return mission.running and not mission.finished and mission.player.controls_enabled \
		and not mission.hud.is_dialog_open() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_t += delta
	var want := is_spray(key) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and can_act()
	if OS.get_environment("LNA_SPRAY") != "":
		want = true
		_blocked = false
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and OS.get_environment("LNA_SPRAY") == "":
		_blocked = false
	if want and _blocked and OS.get_environment("LNA_SPRAY") == "":
		want = false
	if want and content <= 0.0:
		want = false
		if _snd_t <= 0.0:
			mission.toast("Der Löscher ist leer. Nimm dir einen neuen.", 2.5)
			_snd_t = 2.5
	spraying = want
	if _jet:
		_jet.emitting = spraying
	_snd_t -= delta
	if spraying:
		content = maxf(content - delta, 0.0)
		if _snd_t <= 0.0:
			Sfx.play("spray", randf_range(0.95, 1.05), -4.0)
			_snd_t = 0.45
		_kick = lerpf(_kick, 1.0, minf(delta * 12.0, 1.0))
		_hit_fires(delta)
	else:
		_kick = lerpf(_kick, 0.0, minf(delta * 8.0, 1.0))
	# leichtes Wackeln beim Sprühen, Wiegen beim Gehen
	var shake := Vector3(sin(_t * 47.0), cos(_t * 53.0), 0) * 0.004 * _kick
	var sway := Vector3(0, sin(_t * 1.6) * 0.006, 0)
	if has_meta("base"):
		position = get_meta("base") + shake + sway + Vector3(0, 0, 0.03 * _kick)
	else:
		set_meta("base", position)


func _hit_fires(delta: float) -> void:
	var cam := mission.player.camera
	var fwd := -cam.global_transform.basis.z
	var from := cam.global_position
	for f: Dictionary in mission.fires:
		if f["out"]:
			continue
		var body: Node3D = f["body"]
		var base := body.global_position + Vector3(0, 0.15 * float(f["size"]), 0)
		var d := base - from
		var dist := d.length()
		if dist > RANGE:
			continue
		var ang := rad_to_deg(fwd.angle_to(d.normalized()))
		# großzügiger, je größer das Feuer und je näher man ist
		var cone := CONE_DEG + rad_to_deg(atan2(0.35 * float(f["size"]), dist))
		if ang > cone:
			continue
		if not _hp.has(f):
			# Erster Treffer: Passt das Löschmittel? Darf man hier überhaupt löschen?
			mission._spray_probe = true
			mission._spray_ok = false
			mission._on_fire_interact(f)
			mission._spray_probe = false
			if not mission._spray_ok:
				_blocked = true
				spraying = false
				_jet.emitting = false
				return
			_hp[f] = 1.4 + 1.1 * float(f["size"])
		# Auf die Glut unten zielen löscht schneller als in die Flammen oben
		var low := 1.6 if fwd.y < -0.12 else 1.0
		_hp[f] = float(_hp[f]) - delta * low
		var root: Node3D = f["root"]
		var k := clampf(float(_hp[f]) / (1.4 + 1.1 * float(f["size"])), 0.15, 1.0)
		root.scale = Vector3.ONE * (0.35 + 0.65 * k)
		if float(_hp[f]) <= 0.0:
			_hp.erase(f)
			mission.extinguish(f)
		return
