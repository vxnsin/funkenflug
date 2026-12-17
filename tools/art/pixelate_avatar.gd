extends SceneTree
## Macht aus einem Profilbild eine 8-Bit-Version (32x32, wenige Farbstufen).
## Aufruf: Godot --headless --path . -s tools/art/pixelate_avatar.gd -- <eingabe> <ausgabe.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	if img == null:
		push_error("Bild nicht lesbar")
		quit(1)
		return
	img.convert(Image.FORMAT_RGBA8)
	img.resize(32, 32, Image.INTERPOLATE_LANCZOS)
	# Farben auf wenige Stufen reduzieren (Posterize) für den 8-Bit-Look
	for y in 32:
		for x in 32:
			var c := img.get_pixel(x, y)
			c.r = roundf(c.r * 5.0) / 5.0
			c.g = roundf(c.g * 5.0) / 5.0
			c.b = roundf(c.b * 5.0) / 5.0
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.resize(192, 192, Image.INTERPOLATE_NEAREST)
	img.save_png(args[1])
	quit(0)
