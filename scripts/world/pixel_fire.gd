class_name PixelFire
extends RefCounted
## Animierte Pixel-Flammen und Rauchwolken als Billboards (immer zur Kamera gedreht), passend zum 8-Bit-Look.
## Die Bilder werden einmal beim ersten Gebrauch erzeugt und dann wiederverwendet.

const W := 24
const H := 32
const FRAMES := 12
static var _fire_frames: SpriteFrames
static var _smoke_frames: SpriteFrames
static var _glow_tex: Texture2D

# Kern -> Rand: weißgelb, gelb, orange, rot, dunkelrot
const FIRE_COLS := [Color("fff8d6"), Color("ffd23f"), Color("ff8c1a"), Color("e0401a"), Color("8e1a12")]


static func _heat(x: float, y: float, ph: float) -> float:
	## Wärme an einer Pixelstelle (0 = nichts, 1 = heißester Kern). Ganz ohne Zufall,
	## damit klare Pixel-Flächen statt Rauschen entstehen.
	var t := y / float(H)                                   # 0 unten, 1 oben
	var cx := W / 2.0 + sin(ph + t * 3.2) * t * 2.0         # Flamme wiegt oben hin und her
	var dx := absf(x + 0.5 - cx)
	var half := (8.6 * pow(maxf(1.0 - t, 0.0), 0.6) + 0.4) * minf(1.0, 0.75 + t * 2.5)
	var body := 1.0 - dx / half
	# zwei Wellen ergeben Flammenzungen, die nach oben züngeln
	var tong := 0.6 * sin((x + 0.5) * 0.95 - ph * 2.0 + t * 1.5) + 0.4 * sin((x + 0.5) * 1.7 + ph * 3.0 - t * 2.0)
	var h := body * (1.15 - t * 0.9)
	if body > -0.6:
		h += tong * 0.55 * t
	return h


static func _fire() -> SpriteFrames:
	if _fire_frames:
		return _fire_frames
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 12.0)
	sf.set_animation_loop("default", true)
	for f in FRAMES:
		var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var ph := f * TAU / FRAMES
		for y in H:
			for x in W:
				var h := _heat(x, y, ph)
				# abgelöste Flammenstücke, die nach oben steigen
				for k in 2:
					var life := fposmod(float(f) / FRAMES + k * 0.5, 1.0)
					var by := H * (0.6 + life * 0.36)
					var bx := W / 2.0 + (k * 2 - 1) * (1.5 + life * 1.5)
					var r := 2.2 * (1.0 - life) + 0.3
					var d := Vector2(x + 0.5 - bx, y + 0.5 - by).length()
					h = maxf(h, (1.0 - d / r) * 0.5)
				var idx := -1
				if h > 0.78: idx = 0
				elif h > 0.56: idx = 1
				elif h > 0.34: idx = 2
				elif h > 0.16: idx = 3
				elif h > 0.06: idx = 4
				if idx >= 0:
					img.set_pixel(x, H - 1 - y, FIRE_COLS[idx])
		sf.add_frame("default", ImageTexture.create_from_image(img))
	_fire_frames = sf
	return sf


## Weicher, runder Lichtschein hinter den Flammen.
static func glow(size_m: float) -> Sprite3D:
	if _glow_tex == null:
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = floorf(a * a * 5.0) / 5.0          # in Stufen, passend zum Pixel-Look
				img.set_pixel(x, y, Color(1.0, 0.55, 0.15, a * 0.55))
		_glow_tex = ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.texture = _glow_tex
	s.pixel_size = size_m / 32.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.transparent = true
	return s


## Aufsteigende Funken (kleine Pixel-Würfel).
static func embers(size_m: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = int(10 * size_m) + 4
	p.lifetime = 1.2
	p.local_coords = false
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(0.18, 0.05, 0.18) * size_m
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 18.0
	mat.initial_velocity_min = 0.6 * size_m
	mat.initial_velocity_max = 1.3 * size_m
	mat.gravity = Vector3(0, 0.3, 0)
	mat.scale_min = 0.6
	mat.scale_max = 1.2
	var grad := Gradient.new()
	grad.set_color(0, Color("ffd23f"))
	grad.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	p.process_material = mat
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.035
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = sm
	p.draw_pass_1 = bm
	return p


static func _smoke() -> SpriteFrames:
	if _smoke_frames:
		return _smoke_frames
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 4.0)
	sf.set_animation_loop("default", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var s := 24
	for f in 4:
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var blobs: Array = []
		for b in 6:
			blobs.append([rng.randf_range(6, 18), rng.randf_range(7, 17), rng.randf_range(4.0, 7.5)])
		for y in s:
			for x in s:
				var v := 0.0
				for bl: Array in blobs:
					var d := Vector2(x - bl[0] + sin(f * 1.6 + bl[2]) * 0.8, y - bl[1]).length() / float(bl[2])
					v = maxf(v, 1.0 - d)
				if v <= 0.0:
					continue
				var g := 0.18 + 0.14 * floorf(v * 3.0) / 3.0
				img.set_pixel(x, y, Color(g, g, g * 1.05, 0.85 if v > 0.3 else 0.55))
		sf.add_frame("default", ImageTexture.create_from_image(img))
	_smoke_frames = sf
	return sf


static func _sprite(frames: SpriteFrames, height_m: float, px: int) -> AnimatedSprite3D:
	var sp := AnimatedSprite3D.new()
	sp.sprite_frames = frames
	sp.pixel_size = height_m / float(px)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.centered = true
	sp.play("default")
	sp.frame = randi() % frames.get_frame_count("default")
	return sp


## Eine Flamme, unten auf y = 0 stehend.
static func flame(height_m: float) -> AnimatedSprite3D:
	var sp := _sprite(_fire(), height_m, H)
	sp.offset = Vector2(0, H / 2.0)
	sp.speed_scale = randf_range(0.85, 1.2)
	return sp


static func smoke(size_m: float) -> AnimatedSprite3D:
	var sp := _sprite(_smoke(), size_m, 24)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.modulate = Color(1, 1, 1, 0.9)
	return sp
