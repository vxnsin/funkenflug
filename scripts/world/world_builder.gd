class_name WorldBuilder
extends Node3D
## Gemeinsame Helfer zum Bauen von Szenen aus den Blender-Modellen: Modelle platzieren, Kollision aus der
## Modellgröße, Pixel-Materialien, Türen mit Angel, Beschriftungen, Licht.

const MODEL_PATH := "res://assets/models/%s.glb"
static var _mat_cache: Dictionary = {}


# ---------------------------------------------------------------- Hilfen
static func yaw_for(dir: Vector3) -> float:
	## Modelle schauen mit der Vorderseite nach -Z (lokal). Liefert den Drehwinkel, damit sie in Richtung dir schauen.
	return atan2(-dir.x, -dir.z)


static func pixel_material(kind: String, tiles_per_m: float = 2.0) -> StandardMaterial3D:
	var key := "%s_%s" % [kind, tiles_per_m]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var base: Color
	var style := "plain"
	match kind:
		"fliese": base = Color("b9bdc4"); style = "fliese"
		"parkett": base = Color("b98a54"); style = "parkett"
		"wand": base = Color("ebe4d2")
		"wand_gelb": base = Color("f0cf7a")
		"wand_rot": base = Color("a8362e")
		"sockel": base = Color("4a4f57")
		"decke": base = Color("f1f1ec"); style = "decke"
		"teppich": base = Color("2b6cb0"); style = "teppich"
		"gras": base = Color("4f9d4a"); style = "gras"
		"asphalt": base = Color("3b3e44"); style = "asphalt"
		"pflaster": base = Color("9a8f84"); style = "fliese"
		"beton": base = Color("a3a6ab")
		"kies": base = Color("b8ad9a"); style = "asphalt"
		"hell": base = Color("f1f1ec")
		"holz": base = Color("a8743f"); style = "parkett"
		"holz_hell": base = Color("d2a669"); style = "parkett"
		"kork": base = Color("c39a62"); style = "teppich"
		"papier": base = Color("f6f2e6")
		"tafel": base = Color("2f5a3f")
		"metall": base = Color("8d939c")
		"rot": base = Color("c0302a")
		"gruen": base = Color("2a9d4f")
		"dunkel": base = Color("33363d")
		"karton": base = Color("c8955a")
		"halle_wand": base = Color("c9ccd0"); style = "block"
		"hallendecke": base = Color("6b7079"); style = "decke"
		"stahl": base = Color("3d4a5c")
		_: base = Color.WHITE
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	for y in 16:
		for x in 16:
			var f := 1.0 + rng.randf_range(-0.04, 0.04)
			match style:
				"fliese":
					if x == 0 or y == 0:
						f = 0.78
				"parkett":
					f = 1.0 + (0.07 if (y / 4) % 2 == 0 else -0.05) + rng.randf_range(-0.03, 0.03)
					if y % 4 == 0 or (x == 0 and (y / 4) % 2 == 0) or (x == 8 and (y / 4) % 2 == 1):
						f *= 0.72
				"decke":
					if x == 0 or y == 0:
						f = 0.9
				"block":
					# Kalksandstein-Mauerwerk: versetzte Fugen
					if y % 8 == 0 or (x % 16 == 0 and (y / 8) % 2 == 0) or (x == 8 and (y / 8) % 2 == 1):
						f = 0.8
				"teppich":
					f = 1.0 + rng.randf_range(-0.1, 0.1)
					if (x + y) % 4 == 0:
						f *= 1.12
				"gras":
					f = 1.0 + rng.randf_range(-0.13, 0.13)
					if rng.randf() < 0.08:
						f *= 1.25
				"asphalt":
					f = 1.0 + rng.randf_range(-0.1, 0.1)
			img.set_pixel(x, y, Color(clampf(base.r * f, 0, 1), clampf(base.g * f, 0, 1), clampf(base.b * f, 0, 1)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * tiles_per_m
	m.roughness = 1.0
	_mat_cache[key] = m
	return m


static func fix_materials(node: Node) -> void:
	## glTF-Materialien auf Pixel-Look (Nearest) stellen.
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if m:
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					m.roughness = 1.0
					m.metallic = 0.0
	for c in node.get_children():
		fix_materials(c)


static func combined_aabb(root: Node3D, body: Node3D) -> AABB:
	## Gesamte Ausdehnung aller Meshes unter root, im lokalen Raum von body.
	var out := AABB()
	var first := true
	var inv := body.global_transform.affine_inverse()
	var stack: Array[Node] = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			var a: AABB = (inv * mi.global_transform) * mi.get_aabb()
			if first:
				out = a
				first = false
			else:
				out = out.merge(a)
		for c in n.get_children():
			stack.append(c)
	return out


## Sicherheitsschilder: Pixel-Piktogramm (tools/art/make_signs.py) + Zusatztext darunter.
## [Breite, Höhe des Bildes in Metern, Zusatztext ("" = keiner), Kopfzeile (in den oberen Rand geschrieben)]
const SIGN_INFO := {
	"schild_loescher": [0.30, 0.30, "Feuerlöscher", ""],
	"schild_notausgang": [0.30, 0.30, "Notausgang", ""],
	"schild_fluchtweg_pfeil": [0.30, 0.30, "Fluchtweg", ""],
	"schild_feuer_verboten": [0.30, 0.30, "Feuer verboten", ""],
	"schild_rauchen_verboten": [0.30, 0.30, "Rauchen verboten", ""],
	"schild_warnung_feuergefahr": [0.30, 0.30, "Feuergefahr", ""],
	"schild_warnung_elektrisch": [0.30, 0.30, "Strom-Gefahr", ""],
	"schild_warnung_akku": [0.30, 0.30, "Akku-Gefahr", ""],
	"schild_brandmelder": [0.30, 0.30, "Brandmelder", ""],
	"schild_fluchtplan": [0.60, 0.4167, "", "Flucht- und Rettungsplan"],
	"schild_brandschutzordnung": [0.45, 0.60, "", "Brandschutzordnung"],
}
const SIGN_TEX := "res://assets/textures/signs/%s.png"


func make_sign(name: String) -> Node3D:
	## Vorderseite zeigt nach -Z (wie bei den Modellen), Rückseite liegt bei z = 0.
	var info: Array = SIGN_INFO[name]
	var w: float = info[0]
	var h: float = info[1]
	var cap: String = info[2]
	var head: String = info[3]
	var band := 0.075 if cap != "" else 0.0
	var root := Node3D.new()
	root.set_meta("sign", name)
	var d := 0.014
	# Trägerplatte (weiß, auch für den Zusatztext)
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(w + 0.012, h + band + 0.012, d)
	plate.mesh = pm
	plate.position = Vector3(0, -band / 2.0, -d / 2.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("f4f4f2")
	mat.roughness = 0.7
	mat.emission_enabled = true
	mat.emission = Color("f4f4f2")
	mat.emission_energy_multiplier = 0.25
	plate.material_override = mat
	root.add_child(plate)
	# Piktogramm
	var pic := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	pic.mesh = q
	pic.position = Vector3(0, 0, -d - 0.001)
	pic.rotation.y = PI
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = load(SIGN_TEX % name)
	pmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pmat.roughness = 0.6
	pmat.emission_enabled = true
	pmat.emission_texture = pmat.albedo_texture
	pmat.emission_energy_multiplier = 0.25
	pic.material_override = pmat
	root.add_child(pic)
	var mk_label := func(text: String, y: float, em: float, col: Color, maxw: float) -> void:
		var l := Label3D.new()
		l.text = text
		l.font_size = 64
		l.pixel_size = em / 64.0
		var tw := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 64).x * l.pixel_size
		if tw > maxw:
			l.pixel_size *= maxw / tw
		l.modulate = col
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		l.position = Vector3(0, y, -d - 0.003)
		l.rotation.y = PI
		root.add_child(l)
	if cap != "":
		mk_label.call(cap, -h / 2.0 - band / 2.0, 0.042, Color("1a1a1a"), w * 0.92)
	if head != "":
		# Kopfzeile liegt im farbigen oberen Rand des Bildes (9 bzw. 10 von 50 bzw. 60 Pixeln)
		mk_label.call(head, h / 2.0 - h * 0.085, 0.034, Color.WHITE, w * 0.92)
	return root


func load_model(name: String) -> Node3D:
	if SIGN_INFO.has(name) and ResourceLoader.exists(SIGN_TEX % name):
		return make_sign(name)
	var path := MODEL_PATH % name
	if not ResourceLoader.exists(path):
		push_warning("Modell fehlt: " + path)
		return Node3D.new()
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	fix_materials(inst)
	return inst


## Platziert ein Modell. facing = Richtung, in die die Vorderseite zeigt. Gibt den Körper zurück.
func prop(name: String, pos: Vector3, facing: Vector3 = Vector3(0, 0, 1), collide: bool = true,
		prompt: String = "", scale_f: float = 1.0, parent: Node = null) -> Interactable:
	var body := Interactable.new()
	body.position = pos
	body.rotation.y = yaw_for(facing)
	body.prompt_text = prompt
	body.set_meta("model", name)
	(parent if parent else self).add_child(body)
	var inst := load_model(name)
	if scale_f != 1.0:
		inst.scale = Vector3.ONE * scale_f
	body.add_child(inst)
	if pos.y == 0.0 and (name.begins_with("fahrzeug_") or name.begins_with("haus_") or name == "prop_fahrrad"):
		# Fahrzeuge und Häuser stehen sonst leicht über dem Boden: Unterkante auf y = 0 setzen
		var low := combined_aabb(inst, body).position.y
		if (low > 0.005 and low < 0.6) or (name.begins_with("fahrzeug_") and low < -0.005 and low > -0.6):
			inst.position.y -= low
	if collide or prompt != "":
		var a := combined_aabb(inst, body)
		if a.size.length() > 0.01:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = a.size.max(Vector3(0.08, 0.08, 0.08))
			cs.shape = bs
			cs.position = a.get_center()
			body.add_child(cs)
	if OS.get_environment("LNA_AUDIT") != "" and parent == null:
		var wa := combined_aabb(inst, self)
		print("AUDIT %s pos=%s ymin=%.2f ymax=%.2f x=[%.2f,%.2f] z=[%.2f,%.2f]" % [name, pos, wa.position.y, wa.end.y, wa.position.x, wa.end.x, wa.position.z, wa.end.z])
	return body


## Platziert ein Modell sauber an einer Fläche, unabhängig davon, wo der Ursprung im Modell liegt.
## on: "floor" (Unterkante auf pos.y), "top" (auf support stellen), "wall" (Rückseite an die Wandfläche in pos,
## pos.y = Mitte), "wall_floor" (Rückseite an die Wand, Unterkante auf den Boden), "ceiling" (Oberkante an pos.y).
## Die Grundfläche wird auf pos zentriert. facing = Richtung der Vorderseite (bei Wandmontage: in den Raum).
func place(name: String, pos: Vector3, facing: Vector3 = Vector3(0, 0, 1), on: String = "floor",
		prompt: String = "", scale_f: float = 1.0, support: Node3D = null, collide: bool = true) -> Interactable:
	var body := Interactable.new()
	body.position = pos
	body.rotation.y = yaw_for(facing)
	body.prompt_text = prompt
	body.set_meta("model", name)
	body.set_meta("mount", on)
	add_child(body)
	var inst := load_model(name)
	if scale_f != 1.0:
		inst.scale = Vector3.ONE * scale_f
	body.add_child(inst)
	var a := combined_aabb(inst, body)
	var c := a.get_center()
	match on:
		"floor", "top":
			inst.position += Vector3(-c.x, -a.position.y, -c.z)
			if on == "top" and support:
				body.position.y = combined_aabb(support, self).end.y
				body.set_meta("support", support)
		"wall":
			inst.position += Vector3(-c.x, -c.y, -a.end.z)
		"wall_floor":
			inst.position += Vector3(-c.x, -a.position.y, -a.end.z)
		"ceiling":
			inst.position += Vector3(-c.x, -a.end.y, -c.z)
	if collide or prompt != "":
		var b := combined_aabb(inst, body)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b.size.max(Vector3(0.08, 0.08, 0.08))
		cs.shape = bs
		cs.position = b.get_center()
		body.add_child(cs)
	return body


func make_interactive(body: Interactable, prompt: String, cb: Callable) -> void:
	## Macht ein Modell benutzbar: Hinweistext, Kollisionsform (falls noch keine da ist) und Aktion.
	body.prompt_text = prompt
	var has_shape := false
	for c in body.get_children():
		if c is CollisionShape3D:
			has_shape = true
	if not has_shape:
		var a := combined_aabb(body, body)
		if a.size.length() > 0.01:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = a.size.max(Vector3(0.12, 0.12, 0.12))
			cs.shape = bs
			cs.position = a.get_center()
			body.add_child(cs)
	body.interacted.connect(func(p: Node) -> void: cb.call(p))


func models_named(model: String) -> Array[Interactable]:
	var out: Array[Interactable] = []
	for n in get_children():
		if n is Interactable and n.has_meta("model") and n.get_meta("model") == model:
			out.append(n)
	return out


func solid_box(size: Vector3, pos: Vector3, material: Material, collide: bool = true) -> StaticBody3D:
	var body := Interactable.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		body.set_meta("solid", true)
	add_child(body)
	return body


func audit_if_requested() -> void:
	## LNA_AUDIT=1: prüft die fertige Szene (Schweben, Clipping, Erreichbarkeit, Schilder) und beendet das Spiel.
	if OS.get_environment("LNA_AUDIT") == "":
		return
	for i in 4:
		await get_tree().physics_frame
	var fails := SceneAudit.run(self)
	print("AUDIT SUMMARY fails=%d" % fails)
	if OS.get_environment("LNA_AUDIT") != "keep":
		get_tree().quit()


func label3d(text: String, pos: Vector3, facing: Vector3, px: float = 0.01, size: int = 48, color: Color = Color("f1f1ec"), outline: Color = Color("1d1f23")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = px
	l.font_size = size
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 8
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = pos
	l.rotation.y = yaw_for(facing) + PI   # Label3D schaut nach +Z
	l.double_sided = false
	add_child(l)
	return l


## Gut lesbares Schild an einer Fläche: em = Schriftgröße in Metern (0.12 ist aus 3 m gut lesbar).
## width > 0 bricht den Text auf diese Breite (in Metern) um.
func sign_text(text: String, pos: Vector3, facing: Vector3, em: float = 0.14, color: Color = Color("1d1f23"),
		width: float = 0.0, outline: Color = Color(0, 0, 0, 0)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = em / 64.0
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 10 if outline.a > 0.0 else 0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.position = pos + facing.normalized() * 0.012
	l.rotation.y = yaw_for(facing) + PI
	l.double_sided = false
	l.shaded = false
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = width / l.pixel_size
	add_child(l)
	return l


func omni(pos: Vector3, energy: float = 1.0, rng: float = 7.0, color: Color = Color("fff1d6")) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_energy = energy
	l.omni_range = rng
	l.light_color = color
	l.shadow_enabled = false
	add_child(l)
	return l


## Tür mit Rahmen und beweglichem Blatt (Angel links). kind: buero, brandschutz, flucht, glas.
## pos = Mitte des Rahmens am Boden, facing = Richtung der Raumseite (dorthin schwingt sie auf).
func make_door(kind: String, pos: Vector3, facing: Vector3, width: float, prompt: String = "") -> Interactable:
	var frame := load_model("tuer_rahmen_" + kind)
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw_for(facing)
	add_child(root)
	root.add_child(frame)
	var leaf := Interactable.new()
	leaf.position = Vector3(-width / 2.0, 0, 0)
	leaf.prompt_text = prompt
	root.add_child(leaf)
	leaf.add_child(load_model("tuer_blatt_" + kind))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 2.05, 0.12)
	cs.shape = bs
	cs.position = Vector3(width / 2.0, 1.025, 0)
	leaf.add_child(cs)
	return leaf


func door_rattle(leaf: Node3D) -> void:
	var tw := create_tween()
	for a in [0.06, -0.04, 0.03, 0.0]:
		tw.tween_property(leaf, "rotation:y", a, 0.05)
	Sfx.play("door_locked")


func door_open(leaf: Node3D, open: bool = true) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(leaf, "rotation:y", deg_to_rad(105.0) if open else 0.0, 0.55)
	Sfx.play("door_open" if open else "door_close")


func set_indoor_environment(ambient: Color, energy: float = 0.75, fog: bool = false) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0a18")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func set_outdoor_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("4a88d8")
	sky_mat.sky_horizon_color = Color("bfe0f5")
	sky_mat.ground_horizon_color = Color("bfe0f5")
	sky_mat.ground_bottom_color = Color("6b9a5a")
	sky_mat.sun_angle_max = 8.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color("cfe6f5")
	env.fog_density = 0.004
	# Der Browser-Renderer (Compatibility) macht direktes Sonnenlicht viel heller: dort etwas dämpfen
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if compat:
		env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.15
	if compat:
		sun.light_energy = 0.4
	sun.light_color = Color("fff4dc")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


## Füllt ein Lagerregal (moebel_lagerregal) mit Kartons auf seinen drei Böden. Nur Optik, ohne Kollision.
func fill_shelf(regal: Node3D, seed_v: int = 1, fill: float = 0.8) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var a := combined_aabb(regal, self)
	var along_x := a.size.x >= a.size.z
	var length: float = maxf(a.size.x, a.size.z) - 0.2
	var depth: float = minf(a.size.x, a.size.z) - 0.2
	var mats := [pixel_material("karton", 3.0), pixel_material("holz_hell", 3.0)]
	var c := a.get_center()
	for shelf_y in [0.15, 0.95, 1.75]:
		var cur := -length / 2.0
		while cur < length / 2.0 - 0.25:
			var w := rng.randf_range(0.28, 0.55)
			if cur + w > length / 2.0:
				break
			if rng.randf() > fill:
				cur += w
				continue
			var h := rng.randf_range(0.22, 0.6 if shelf_y < 1.7 else 0.5)
			var d := rng.randf_range(0.4, depth)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, d) if along_x else Vector3(d, h, w)
			mi.mesh = bm
			mi.material_override = mats[rng.randi() % 2]
			var along := cur + w / 2.0
			mi.position = Vector3(c.x + (along if along_x else 0.0), a.position.y + shelf_y + h / 2.0, c.z + (0.0 if along_x else along))
			add_child(mi)
			cur += w + 0.05



## Kabel als Linienzug aus dünnen Quadern (z. B. vom Gerät über die Tischkante zur Steckdose).
func cable(pts: Array, col: Color = Color("2a2c31"), th: float = 0.016) -> Node3D:
	var root := Node3D.new()
	root.set_meta("audit_skip", true)
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 1.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var l := d.length()
		if l < 0.001:
			continue
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(th, th, l + th)
		mi.mesh = bm
		mi.material_override = mat
		var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
		mi.transform = Transform3D(Basis.looking_at(d, up), (a + b) * 0.5)
		root.add_child(mi)
	return root


## Richtiges Schild: Platte mit Rand und Schrauben, Text darauf. pos liegt auf der Wandfläche.
## style: header (dunkel, gelb), room (weiß, blau), fire (rot, weiß), rescue (grün, weiß), warn (gelb, schwarz), ok (grün), number (orange, groß)
const PLATE_STYLES := {
	"header": [Color("1d1f23"), Color("fcbf49"), Color("fcbf49")],
	"room": [Color("f4f2ec"), Color("24345a"), Color("24345a")],
	"fire": [Color("c62828"), Color("ffffff"), Color("ffffff")],
	"rescue": [Color("1f7a43"), Color("ffffff"), Color("ffffff")],
	"warn": [Color("fcbf49"), Color("1d1f23"), Color("1d1f23")],
	"ok": [Color("1f7a43"), Color("ffffff"), Color("cfe9d6")],
	"number": [Color("f77f00"), Color("ffffff"), Color("ffffff")],
}


func sign_plate(text: String, pos: Vector3, facing: Vector3, em: float = 0.14, style: String = "room") -> Label3D:
	var st: Array = PLATE_STYLES.get(style, PLATE_STYLES["room"])
	var font := ThemeDB.fallback_font
	var px := em / 64.0
	var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 64) * px
	var pad := em * (0.55 if style != "number" else 0.35)
	var w := sz.x + pad * 2.0
	var h := sz.y + pad * 1.2
	if style == "number":
		w = maxf(w, h)
	var root := Node3D.new()
	root.set_meta("audit_skip", true)
	root.set_meta("plate", true)
	root.position = pos
	root.rotation.y = yaw_for(facing)
	add_child(root)
	var bw := maxf(0.012, em * 0.12)
	var mk := func(size: Vector3, z: float, col: Color) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.8
		mi.material_override = m
		mi.position = Vector3(0, 0, z)
		root.add_child(mi)
	mk.call(Vector3(w + bw * 2.0, h + bw * 2.0, 0.02), -0.012, (st[2] as Color).darkened(0.1))
	mk.call(Vector3(w, h, 0.02), -0.022, st[0])
	# Schrauben in den Ecken
	if h > 0.16:
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				var sc := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(0.018, 0.018, 0.006)
				sc.mesh = sm
				var smat := StandardMaterial3D.new()
				smat.albedo_color = Color("b9bec6")
				sc.material_override = smat
				sc.position = Vector3(sx * (w / 2.0 - 0.03), sy * (h / 2.0 - 0.03), -0.034)
				root.add_child(sc)
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.modulate = st[1]
	l.outline_size = 0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector3(0, 0, -0.0335)
	l.rotation.y = PI
	l.double_sided = false
	l.shaded = false
	root.add_child(l)
	return l


## Kurzer Hüpfer. Mehrfaches Drücken stapelt sich nicht: Es geht immer von der Ruheposition aus.
func bounce(n: Node3D, height: float = 0.25) -> void:
	if not n.has_meta("rest_y"):
		n.set_meta("rest_y", n.position.y)
	var y0: float = n.get_meta("rest_y")
	if n.has_meta("fx_tw"):
		var old: Tween = n.get_meta("fx_tw")
		if old and old.is_valid():
			old.kill()
	n.position.y = y0
	var tw := create_tween()
	tw.tween_property(n, "position:y", y0 + height, 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:y", y0, 0.2).set_ease(Tween.EASE_IN)
	n.set_meta("fx_tw", tw)


## Kurzes Zusammenquetschen, ebenfalls ohne Aufschaukeln.
func squash(n: Node3D, amount: float = 0.12) -> void:
	if not n.has_meta("rest_scale"):
		n.set_meta("rest_scale", n.scale)
	var base: Vector3 = n.get_meta("rest_scale")
	if n.has_meta("fx_tw"):
		var old: Tween = n.get_meta("fx_tw")
		if old and old.is_valid():
			old.kill()
	n.scale = base
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3(base.x * (1.0 + amount), base.y * (1.0 - amount), base.z * (1.0 + amount)), 0.08)
	tw.tween_property(n, "scale", base, 0.25)
	n.set_meta("fx_tw", tw)
