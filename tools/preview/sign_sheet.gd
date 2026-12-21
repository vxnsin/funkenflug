extends Node3D
## Rendert eine Liste von Modellen nacheinander von vorne, ein Modell je Bild.
## LNA_MODELS=a,b,c Godot --path . res://tools/preview/sign_sheet.tscn --write-movie out/x.png --fixed-fps 4 --quit-after N
## Das Bild k (ab 1) zeigt Modell k-1 (jedes Modell 2 Bilder lang, damit das Laden fertig ist).
var _names: PackedStringArray
var _frame := 0
var _root: Node3D
var _cam: Camera3D
var _cur: Node3D
var _wb := WorldBuilder.new()


func _ready() -> void:
	_names = OS.get_environment("LNA_MODELS").split(",")
	_root = Node3D.new()
	add_child(_root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2a2f3a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	_root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, 15, 0)
	sun.light_energy = 0.6
	_root.add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_root.add_child(_cam)
	_cam.current = true
	_show(0)


func _show(i: int) -> void:
	if _cur:
		_cur.queue_free()
	if i >= _names.size():
		return
	if WorldBuilder.SIGN_INFO.has(_names[i]) and OS.get_environment("LNA_OLD") == "":
		_cur = _wb.make_sign(_names[i])
	else:
		var ps: PackedScene = load("res://assets/models/%s.glb" % _names[i])
		_cur = ps.instantiate()
	_root.add_child(_cur)
	var aabb := AABB()
	var first := true
	for mi in _cur.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	var c := aabb.get_center()
	var yaw := float(OS.get_environment("LNA_YAW") if OS.get_environment("LNA_YAW") != "" else "0")
	var dir := Vector3(sin(deg_to_rad(yaw)), 0.12, cos(deg_to_rad(yaw))).normalized()
	_cam.size = maxf(aabb.size.y, maxf(aabb.size.x, aabb.size.z)) * 1.25
	_cam.look_at_from_position(c + dir * 10.0, c)


func _process(_d: float) -> void:
	_frame += 1
	if _frame % 2 == 0:
		_show(_frame / 2)
