class_name LoadingAnim
extends Control
## Ladeanimation: Löschi, der kleine Feuerlöscher, läuft von links nach rechts und löscht eine Reihe
## Pixel-Flammen. Der Fortschritt ist die Zahl der gelöschten Flammen. Alles wird aus Rechtecken
## gezeichnet, damit es zum Pixel-Look passt.

var progress: float = 0.0
var finished: bool = false

const PX := 5
const FLAMES := 36
const FLAME_W := 20
const X0 := 110.0
const GROUND := 196.0   # y der Standlinie in diesem Control
const COL: Dictionary = {
	"R": Color("d62828"), "D": Color("8c1c1c"), "W": Color("f1f1ec"), "K": Color("1d1f23"),
	"Y": Color("fcbf49"), "G": Color("8d9199"), "B": Color("8ecae6"),
}
const SPRITE: Array[String] = [
	"...KKKKK....",
	"....GGG.KK..",
	"...RRRRR.K..",
	"..RRRRRRR.K.",
	"..RWKRWKR.K.",
	"..RWWRWWR...",
	"..RRRRRRR...",
	"..RRDDDRR...",
	"..YYYYYYY...",
	"..YYKYKYY...",
	"..YYYYYYY...",
	"..RRRRRRR...",
	"..RRRRRRR...",
	"..RRRRRRR...",
	"..DDDDDDD...",
	"..KK...KK...",
]
const FLAME_COLORS: Array[Color] = [Color("8c1c1c"), Color("d62828"), Color("f77f00"), Color("fcbf49"), Color("f1f1ec")]

var _t: float = 0.0
var _out_at: PackedFloat32Array = PackedFloat32Array()
var _spray: Array = []   # [x, y, vx, vy, life]
var _rng := RandomNumberGenerator.new()
var _walk_x: float = X0 - 70.0


func _ready() -> void:
	_out_at.resize(FLAMES)
	_out_at.fill(-1.0)
	_rng.seed = 3
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	var target := X0 + progress * FLAMES * FLAME_W - 70.0
	if finished:
		target = X0 + FLAMES * FLAME_W * 0.5
	_walk_x = lerpf(_walk_x, target, minf(delta * 5.0, 1.0))
	for i in FLAMES:
		if _out_at[i] < 0.0 and (float(i) + 1.0) / FLAMES <= progress + 0.0001:
			_out_at[i] = _t
	if not finished:
		var nozzle := Vector2(_walk_x + 11.0 * PX, GROUND - 2.0 * PX - _hop())
		for k in 3:
			_spray.append([nozzle.x, nozzle.y, _rng.randf_range(170.0, 240.0), _rng.randf_range(-120.0, -60.0), 0.0])
	var keep: Array = []
	for p: Array in _spray:
		p[3] += 260.0 * delta
		p[0] += p[2] * delta
		p[1] += p[3] * delta
		p[4] += delta
		if p[1] < GROUND and p[4] < 1.2:
			keep.append(p)
	_spray = keep
	queue_redraw()


func _hop() -> float:
	if finished:
		return absf(sin(_t * 9.0)) * 22.0
	return absf(sin(_t * 8.0)) * 7.0


func _draw() -> void:
	# Boden
	draw_rect(Rect2(X0 - 10, GROUND, FLAMES * FLAME_W + 20, 6), Color("3a3e46"))
	draw_rect(Rect2(X0 - 10, GROUND + 6, FLAMES * FLAME_W + 20, 3), Color("1d1f23"))
	# Flammen und gelöschte Stellen
	for i in FLAMES:
		var fx := X0 + i * FLAME_W
		if _out_at[i] < 0.0:
			_draw_flame(i, fx)
		else:
			_draw_out(i, fx, _t - _out_at[i])
	# Löschschaum
	for p: Array in _spray:
		var a := 1.0 - float(p[4]) / 1.2
		draw_rect(Rect2(floorf(p[0] / 3.0) * 3.0, floorf(p[1] / 3.0) * 3.0, 6, 6), Color(0.75, 0.9, 1.0, clampf(a + 0.3, 0.0, 1.0)))
	# Löschi
	_draw_sprite(Vector2(floorf(_walk_x / PX) * PX, GROUND - SPRITE.size() * PX - floorf(_hop() / PX) * PX))
	if finished:
		for s in 6:
			var ang := _t * 2.0 + s * TAU / 6.0
			draw_rect(Rect2(floorf(_walk_x + 30 + cos(ang) * 50.0), floorf(GROUND - 90 + sin(ang) * 30.0), 6, 6), Color("fcbf49"))


func _draw_sprite(pos: Vector2) -> void:
	for ry in SPRITE.size():
		var row := SPRITE[ry]
		for cx in row.length():
			var ch := row[cx]
			if ch == ".":
				continue
			draw_rect(Rect2(pos.x + cx * PX, pos.y + ry * PX, PX, PX), COL[ch])


func _draw_flame(i: int, fx: float) -> void:
	var cell := 5
	for c in 4:
		var x := float(i * 4 + c)
		var h := 0.55 + 0.3 * sin(x * 0.9 + _t * 6.0) + 0.15 * sin(x * 2.3 - _t * 9.0)
		var rows := int(clampf(h, 0.2, 1.0) * 14.0)
		for r in rows:
			var k := float(r) / maxf(rows, 1)
			var idx := clampi(int((1.0 - k) * 4.0 + sin(_t * 12.0 + x + r) * 0.5), 0, 4)
			if k > 0.75 and (int(x + r + _t * 8.0) % 2 == 0):
				continue
			draw_rect(Rect2(fx + c * cell, GROUND - (r + 1) * cell, cell, cell), FLAME_COLORS[idx])


func _draw_out(i: int, fx: float, since: float) -> void:
	# Schaumhäufchen bleibt liegen, Rauch steigt kurz auf und verschwindet
	draw_rect(Rect2(fx + 2, GROUND - 5, 16, 5), Color("f1f1ec"))
	draw_rect(Rect2(fx + 6, GROUND - 10, 8, 5), Color("c4c7cc"))
	if since < 1.6:
		var a := 1.0 - since / 1.6
		for s in 3:
			var yy := GROUND - 12.0 - since * 38.0 - s * 14.0
			var xx := fx + 6.0 + sin(since * 5.0 + s * 2.0 + i) * 5.0
			draw_rect(Rect2(floorf(xx / 4.0) * 4.0, floorf(yy / 4.0) * 4.0, 6, 6), Color(0.55, 0.57, 0.6, a * (0.8 - s * 0.2)))
