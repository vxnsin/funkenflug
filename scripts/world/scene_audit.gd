class_name SceneAudit
extends RefCounted
## Automatische Prüfung einer gebauten Szene. Meldet:
##  FLOAT   Modell schwebt (Unterkante weder auf dem Boden noch auf etwas anderem)
##  CLIP    Modell steckt in einer Wand, Decke oder einem anderen festen Teil
##  OVERLAP zwei Modelle stecken ineinander
##  WALLGAP Wandmodell hängt nicht an der Wand
##  REACH   Benutzbares Objekt kann man mit E nicht anvisieren
##  LABEL   Schild zu klein oder zur Wand gedreht

const TOL := 0.025


static func _aabb(n: Node3D, root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var inv := root.global_transform.affine_inverse()
	var stack: Array[Node] = [n]
	while stack.size() > 0:
		var x: Node = stack.pop_back()
		if x is MeshInstance3D and (x as MeshInstance3D).mesh and (x as MeshInstance3D).visible:
			var mi := x as MeshInstance3D
			var a: AABB = (inv * mi.global_transform) * mi.get_aabb()
			out = a if first else out.merge(a)
			first = false
		for c in x.get_children():
			if not (c is Interactable and c != n):
				stack.append(c)
	return out


static func _overlap(a: AABB, b: AABB) -> Vector3:
	var lo := a.position.max(b.position)
	var hi := a.end.min(b.end)
	return hi - lo


static var others: Array = []


static func _collect(n: Node, props: Array, solids: Array, labels: Array) -> void:
	for c in n.get_children():
		if c is Interactable:
			if c.has_meta("model"):
				props.append(c)
			elif c.has_meta("solid"):
				solids.append(c)
			elif (c as Interactable).prompt_text != "":
				others.append(c)
		if c is Label3D and (c as Label3D).visible:
			labels.append(c)
		if not (c is Interactable and c.has_meta("model")):
			_collect(c, props, solids, labels)


static func _has_shape(b: Node) -> bool:
	for c in b.get_children():
		if c is CollisionShape3D:
			return true
	return false


static func run(root: Node3D) -> int:
	var props: Array = []
	var solids: Array = []
	var labels: Array = []
	others = []
	_collect(root, props, solids, labels)
	var fails := 0
	var boxes := {}
	for p: Interactable in props:
		boxes[p] = _aabb(p, root)
	var sboxes := {}
	for s: Interactable in solids:
		sboxes[s] = _aabb(s, root)
	var space := root.get_world_3d().direct_space_state
	for p: Interactable in props:
		var a: AABB = boxes[p]
		var nm := "%s@(%.2f,%.2f,%.2f)" % [p.get_meta("model"), p.global_position.x, p.global_position.y, p.global_position.z]
		var mount: String = p.get_meta("mount", "?")
		if p.has_meta("audit_skip"):
			continue
		# --- Schweben
		if mount in ["floor", "top", "?"] and a.position.y > TOL:
			var held := false
			for q: Interactable in props:
				if q == p:
					continue
				var b: AABB = boxes[q]
				var o := _overlap(a, b)
				if absf(b.end.y - a.position.y) < 0.04 and o.x > 0.02 and o.z > 0.02:
					held = true
					break
			if not held:
				for s: Interactable in solids:
					var b2: AABB = sboxes[s]
					var o2 := _overlap(a, b2)
					if absf(b2.end.y - a.position.y) < 0.04 and o2.x > 0.02 and o2.z > 0.02:
						held = true
						break
			if not held and mount != "?":
				print("AUDIT FAIL FLOAT %s unterkante=%.3f" % [nm, a.position.y])
				fails += 1
			elif not held:
				print("AUDIT WARN FLOAT %s unterkante=%.3f (alte prop()-Platzierung)" % [nm, a.position.y])
		# --- Wand-/Deckenteile durchdringen
		for s: Interactable in solids:
			var b3: AABB = sboxes[s]
			var o3 := _overlap(a, b3)
			if o3.x > TOL and o3.y > TOL and o3.z > TOL:
				print("AUDIT FAIL CLIP %s steckt %.2f/%.2f/%.2f m in %s" % [nm, o3.x, o3.y, o3.z, s.name])
				fails += 1
				break
		# --- Wandmontage: Rückseite muss an einer Wand liegen
		if mount in ["wall", "wall_floor"]:
			var back := -p.global_transform.basis.z.normalized() * -1.0
			var from := p.global_position + Vector3(0, 0.0 if mount == "wall" else 0.5, 0) - back * 0.02
			var q := PhysicsRayQueryParameters3D.create(from, from + back * 0.12)
			q.exclude = [p.get_rid()]
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				print("AUDIT FAIL WALLGAP %s keine Wand direkt dahinter" % nm)
				fails += 1
	# --- Modelle ineinander
	for i in props.size():
		var p1: Interactable = props[i]
		if not _has_shape(p1) or p1.has_meta("audit_skip"):
			continue
		for j in range(i + 1, props.size()):
			var p2: Interactable = props[j]
			if not _has_shape(p2) or p2.has_meta("audit_skip"):
				continue
			if (p1.has_meta("support") and p1.get_meta("support") == p2) or (p2.has_meta("support") and p2.get_meta("support") == p1):
				continue
			var o4 := _overlap(boxes[p1], boxes[p2])
			if o4.x > 0.04 and o4.y > 0.04 and o4.z > 0.04:
				print("AUDIT FAIL OVERLAP %s <-> %s (%.2f/%.2f/%.2f)" % [p1.get_meta("model"), p2.get_meta("model"), o4.x, o4.y, o4.z])
				fails += 1
	# --- Erreichbarkeit mit E
	var caps := CapsuleShape3D.new()
	caps.radius = 0.3
	caps.height = 1.7
	for p: Interactable in props + solids + others:
		if p.prompt_text == "" or p.has_meta("audit_skip"):
			continue
		var c: Vector3
		if boxes.has(p):
			c = boxes[p].get_center()
		elif sboxes.has(p):
			c = sboxes[p].get_center()
		else:
			c = _aabb(p, root).get_center() if _aabb(p, root).size.length() > 0.01 else p.global_position
		var ok := false
		for d in [0.8, 1.2, 1.7, 2.2]:
			for k in 16:
				var ang := k * TAU / 16.0
				var stand := Vector3(c.x + cos(ang) * d, 0.0, c.z + sin(ang) * d)
				var sq := PhysicsShapeQueryParameters3D.new()
				sq.shape = caps
				sq.transform = Transform3D(Basis.IDENTITY, stand + Vector3(0, 0.95, 0))
				if not space.intersect_shape(sq, 1).is_empty():
					continue
				for eye_h in [1.62, 1.15]:
					var eye := stand + Vector3(0, eye_h, 0)
					if eye.distance_to(c) > 2.55:
						continue
					var rq := PhysicsRayQueryParameters3D.create(eye, eye + (c - eye).normalized() * 2.6)
					var h := space.intersect_ray(rq)
					if not h.is_empty() and h["collider"] == p:
						ok = true
						break
				if ok:
					break
			if ok:
				break
		if not ok:
			print("AUDIT FAIL REACH '%s' (%s) nicht anvisierbar" % [p.prompt_text, p.get_meta("model", p.name)])
			fails += 1
	# --- Schilder
	for l: Label3D in labels:
		if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			continue
		var h := l.font_size * l.pixel_size * l.global_transform.basis.get_scale().y
		if h < 0.109 and not l.has_meta("small_ok"):
			print("AUDIT FAIL LABEL '%s' zu klein (%.3f m Zeichenhöhe)" % [l.text.left(24), h])
			fails += 1
		var nrm := l.global_transform.basis.z.normalized()
		var rq2 := PhysicsRayQueryParameters3D.create(l.global_position + nrm * 0.03, l.global_position + nrm * 0.6)
		if not space.intersect_ray(rq2).is_empty() and not l.has_meta("small_ok"):
			print("AUDIT FAIL LABEL '%s' zeigt in eine Wand oder ist verdeckt" % l.text.left(24))
			fails += 1
	return fails
