extends SceneTree
## Gibt die Ausmaße aller Modelle aus: godot --headless --path . -s tools/godot/model_bounds.gd

var _done := false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var root := Node3D.new()
	get_root().add_child(root)
	var d := DirAccess.open("res://assets/models")
	var names: Array = []
	for f in d.get_files():
		if f.ends_with(".glb"):
			names.append(f.get_basename())
	names.sort()
	for n: String in names:
		var inst := (load("res://assets/models/%s.glb" % n) as PackedScene).instantiate() as Node3D
		root.add_child(inst)
		var a := _aabb(inst)
		print("%-34s size=(%.2f, %.2f, %.2f) min=(%.2f, %.2f, %.2f)" % [n, a.size.x, a.size.y, a.size.z, a.position.x, a.position.y, a.position.z])
		inst.free()
	return true


func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array[Node] = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			var a: AABB = mi.global_transform * mi.get_aabb()
			out = a if first else out.merge(a)
			first = false
		for c in n.get_children():
			stack.append(c)
	return out
