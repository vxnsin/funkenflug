extends SceneTree
## Vorschau eines Modells: LNA_MODEL=name LNA_ORBIT=dist,height Godot --path . -s tools/preview/model_preview.gd --write-movie out.png
var _t := 0.0
var _pivot: Node3D

func _initialize() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("3a4255")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	var m: Node3D = load("res://assets/models/%s.glb" % OS.get_environment("LNA_MODEL")).instantiate()
	root.add_child(m)
	var aabb := AABB()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((mi as MeshInstance3D).get_aabb()) if aabb.size != Vector3.ZERO else (mi as MeshInstance3D).get_aabb()
	_pivot = Node3D.new()
	_pivot.position = aabb.get_center()
	root.add_child(_pivot)
	var cam := Camera3D.new()
	var d := aabb.size.length() * 1.1
	cam.position = Vector3(0, aabb.size.y * 0.15, d)
	_pivot.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO)
	cam.current = true

func _process(delta: float) -> bool:
	_t += delta
	_pivot.rotation.y = _t * 1.2
	return false
