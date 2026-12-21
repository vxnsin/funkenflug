class_name InspectView
extends Control
## 3D-Nahansicht eines Gegenstands: Das Modell schwebt groß vor dir, du drehst es mit gedrückter
## linker Maustaste und zoomst mit dem Mausrad. Hotspots (kleine Lupen) kannst du anklicken,
## dann erscheint ein Detail, z. B. die Prüfplakette am Feuerlöscher.
## Wird von MissionBase.inspect() gebaut; die Antwortknöpfe liegen rechts daneben.

signal hotspot_found(i: int, total: int)

var pivot: Node3D
var cam: Camera3D
var vp: SubViewport
var hotspots: Array = []        # [{"pos": Vector3 (lokal, Modellraum), "label": String, "text": String, "seen": bool, "btn": Button}]
var detail: Label
var _drag := false
var _yaw := PI - 0.6   # Modelle schauen nach -Z: Kamera startet vorne
var _pitch := -0.25
var _dist := 2.6
var _auto := true
var _radius := 1.0


## model: ein fertig geladener Node3D (wird übernommen). hs: [{"pos": Vector3 relativ zur Box -1..1, "label", "text"}]
func setup(model: Node3D, hs: Array, view_size: Vector2) -> void:
	custom_minimum_size = view_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.size = Vector2i(view_size)
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.9
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 0.9
	vp.add_child(sun)
	pivot = Node3D.new()
	vp.add_child(pivot)
	# Modell mittig in den Drehpunkt setzen und auf eine einheitliche Größe bringen
	pivot.add_child(model)
	var aabb := WorldBuilder.combined_aabb(model, pivot)
	var s := 1.6 / maxf(0.05, maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z)))
	model.scale *= s
	aabb = WorldBuilder.combined_aabb(model, pivot)
	model.position -= aabb.get_center()
	aabb = WorldBuilder.combined_aabb(model, pivot)
	_radius = aabb.size.length() / 2.0
	cam = Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	for h: Dictionary in hs:
		var rel: Vector3 = h["pos"]
		var p := aabb.get_center() + aabb.size * 0.5 * rel
		var b := Button.new()
		b.text = "🔍"
		b.tooltip_text = str(h["label"])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(34, 34)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", UiTheme.box(Color(0.98, 0.75, 0.2, 0.92), Color("1d1f23"), 2, 2))
		b.add_theme_stylebox_override("hover", UiTheme.box(Color(1.0, 0.9, 0.4, 1.0), Color("1d1f23"), 2, 2))
		add_child(b)
		# Normale der Box-Seite, auf der die Lupe sitzt (größte Komponente von rel)
		var ax := rel.abs()
		var nrm := Vector3(signf(rel.x), 0, 0) if ax.x >= ax.y and ax.x >= ax.z else (Vector3(0, signf(rel.y), 0) if ax.y >= ax.z else Vector3(0, 0, signf(rel.z)))
		var rec := {"pos": p, "nrm": nrm, "label": h["label"], "text": h["text"], "seen": false, "btn": b}
		hotspots.append(rec)
		b.pressed.connect(func() -> void: _reveal(rec))
	_update_cam()


func _reveal(rec: Dictionary) -> void:
	if not rec["seen"]:
		rec["seen"] = true
		(rec["btn"] as Button).add_theme_stylebox_override("normal", UiTheme.box(Color(0.3, 0.75, 0.45, 0.92), Color("1d1f23"), 2, 2))
		Sfx.play("ui_confirm", 1.2, -4.0)
	if detail:
		detail.text = "%s: %s" % [rec["label"], rec["text"]]
	var n := 0
	for h: Dictionary in hotspots:
		if h["seen"]:
			n += 1
	hotspot_found.emit(n, hotspots.size())


func reveal_all() -> void:
	for h: Dictionary in hotspots:
		_reveal(h)


func all_seen() -> bool:
	for h: Dictionary in hotspots:
		if not h["seen"]:
			return false
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
			_auto = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_dist = maxf(1.3, _dist - 0.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_dist = minf(4.5, _dist + 0.2)
	elif event is InputEventMouseMotion and _drag:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.012
		_pitch = clampf(_pitch - mm.relative.y * 0.01, -1.3, 1.3)
	_update_cam()


func _process(delta: float) -> void:
	if _auto:
		_yaw += delta * 0.5
	_update_cam()


func _update_cam() -> void:
	if cam == null:
		return
	var d := _dist * maxf(1.0, _radius)
	var dir := Vector3(sin(_yaw) * cos(_pitch), -sin(_pitch), cos(_yaw) * cos(_pitch))
	cam.position = dir * d
	cam.look_at(Vector3.ZERO, Vector3.UP)
	# Hotspots auf den Bildschirm projizieren, verdeckte (Rückseite) ausblenden
	for h: Dictionary in hotspots:
		var b: Button = h["btn"]
		var p: Vector3 = h["pos"]
		var to_cam := (cam.position - p).normalized()
		var nrm: Vector3 = h["nrm"]
		var facing := nrm == Vector3.ZERO or nrm.dot(to_cam) > -0.2
		var sp := cam.unproject_position(p)
		b.visible = facing and not cam.is_position_behind(p)
		b.position = sp - b.custom_minimum_size / 2.0
