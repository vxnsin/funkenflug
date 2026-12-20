class_name PixelFire
extends RefCounted
## Animierte Pixel-Flammen und Rauchwolken als Billboards (immer zur Kamera gedreht), passend zum 8-Bit-Look.
## Die Bilder werden einmal beim ersten Gebrauch erzeugt und dann wiederverwendet.

const W := 16
const H := 24
const FRAMES := 8
static var _fire_frames: SpriteFrames
static var _smoke_frames: SpriteFrames

const FIRE_COLS := [Color("fff6d0"), Color("ffd84a"), Color("ff9a1f"), Color("e8471c"), Color("9c1f14")]


static func _fire() -> SpriteFrames:
	if _fire_frames:
		return _fire_frames
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 10.0)
	sf.set_animation_loop("default", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for f in FRAMES:
		var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var ph := f * TAU / FRAMES
		for y in H:
			var t := float(y) / (H - 1)               # 0 unten, 1 oben
			var yy := H - 1 - y
			var half := (1.0 - pow(t, 0.75)) * 6.8 + 0.6
			var sway := sin(ph + t * 5.0) * t * 2.4 + sin(ph * 2.0 + t * 9.0) * t * 0.8
			for x in W:
				var dx := absf(x + 0.5 - (W / 2.0 + sway)) / half
				var heat := 1.0 - dx - t * 0.55 + rng.randf_range(-0.12, 0.12)
				if heat <= 0.05:
					continue
				var idx := 0
				if heat > 0.85: idx = 0
				elif heat > 0.62: idx = 1
				elif heat > 0.38: idx = 2
				elif heat > 0.18: idx = 3
				else: idx = 4
				img.set_pixel(x, yy, FIRE_COLS[idx])
		# Funken
		for k in 3:
			var sx := rng.randi_range(3, W - 4)
			var sy := rng.randi_range(0, 6)
			img.set_pixel(sx, sy, FIRE_COLS[rng.randi_range(1, 2)])
		sf.add_frame("default", ImageTexture.create_from_image(img))
	_fire_frames = sf
	return sf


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
