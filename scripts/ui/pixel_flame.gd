class_name PixelFlame
extends Control
## Animierte Pixel-Flammen, werden mit Rechtecken gezeichnet (passt zum Pixel-Look, keine Textur nötig).

@export var cell: int = 6
@export var strength: float = 1.0
var _t: float = 0.0
const COLORS: Array[Color] = [Color("8c1c1c"), Color("d62828"), Color("f77f00"), Color("fcbf49"), Color("f1f1ec")]


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var cols := int(size.x / cell)
	var rows := int(size.y / cell)
	for cx in cols:
		var x := float(cx)
		var h := 0.5 + 0.28 * sin(x * 0.55 + _t * 3.1) + 0.2 * sin(x * 1.37 - _t * 4.7) + 0.12 * sin(x * 3.1 + _t * 8.3)
		h = clampf(h * strength, 0.05, 1.0)
		var ch := int(h * rows)
		for ry in ch:
			var k := float(ry) / maxf(ch, 1)
			# unten dunkel, in der Mitte orange, an der Spitze hell
			var idx := clampi(int((1.0 - k) * 4.0 + sin(_t * 9.0 + x + ry) * 0.4), 0, 4)
			if k > 0.8 and (int(x + ry + _t * 6.0) % 2 == 0):
				continue
			draw_rect(Rect2(cx * cell, size.y - (ry + 1) * cell, cell, cell), COLORS[idx])
