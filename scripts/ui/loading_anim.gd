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
	"Y": Color("fcbf49"), "G": Color("8d9199"), "S": Color("dfe6ee"), "H": Color("ff6b6b"), "L": Color("6b7480"),
}
## Löschi schaut nach rechts, hält den Schlauch mit der Düse (S) nach vorne
const SPRITE: Array[String] = [
	"....KKKK.......",
	".....GG........",
	"...RRRRRR......",
	"..RRRRRRRR.....",
	"..RWWRRWWR.....",
	"..RWKRRWKR.....",
	"..RHRRRRHRLL...",
	"..RRDDDDRR.L...",
	"..YYYYYYYY.L...",
	"..YRRYYRRY.L...",
	"..YYYYYYYY.LLLS",
	"..RRRRRRRR...SS",
	"..RRRRRRRR.....",
	"..RRRRRRRR.....",
	"..DDDDDDDD.....",
]
const FEET_A := "..KK....KK....."
const FEET_B := "...KK..KK......"
const NOZZLE := Vector2(15, 10.5)   # in Pixeln des Sprites
const FLAME_COLORS: Array[Color] = [Color("8c1c1c"), Color("d62828"), Color("f77f00"), Color("fcbf49"), Color("f1f1ec")]

var _t: float = 0.0
var _out_at: PackedFloat32Array = PackedFloat32Array()
var _spray: Array = []   # [x, y, vx, vy, life]
var _rng := RandomNumberGenerator.new()
var _walk_x: float = X0 - 120.0
var _walking := false
const GRAV := 420.0


func _ready() -> void:
	_out_at.resize(FLAMES)
	_out_at.fill(-1.0)
	_rng.seed = 3
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var _steam: Array = []   # [x, y, life]


func _front_x() -> float:
	## x der vordersten noch brennenden Flamme
	for i in FLAMES:
		if _out_at[i] < 0.0:
			return X0 + i * FLAME_W + FLAME_W * 0.5
	return X0 + FLAMES * FLAME_W


func _process(delta: float) -> void:
	_t += delta
	var target := _front_x() - 95.0 - NOZZLE.x * PX
	if finished:
		target = X0 + FLAMES * FLAME_W * 0.5 - 40.0
	var prev := _walk_x
	_walk_x = lerpf(_walk_x, target, minf(delta * 7.0, 1.0))
	_walking = absf(_walk_x - prev) > delta * 8.0
	for i in FLAMES:
		if _out_at[i] < 0.0 and (float(i) + 1.0) / FLAMES <= progress + 0.0001:
			_out_at[i] = _t
	if not finished:
		var nz := _sprite_pos() + NOZZLE * PX
		var aim := Vector2(_front_x() + 8.0, GROUND - 14.0)
		for k in 5:
			var tt := _rng.randf_range(0.24, 0.32)
			var d := aim - nz + Vector2(_rng.randf_range(-6, 10), _rng.randf_range(-4, 4))
			var vx := d.x / tt
			var vy := (d.y - 0.5 * GRAV * tt * tt) / tt
			_spray.append([nz.x, nz.y, vx, vy, 0.0, tt])
	var keep: Array = []
	for p: Array in _spray:
		p[3] += GRAV * delta
		p[0] += p[2] * delta
		p[1] += p[3] * delta
		p[4] += delta
		if p[4] < p[5]:
			keep.append(p)
		elif _rng.randf() < 0.25:
			_steam.append([p[0], p[1] - 4.0, 0.0])
	_spray = keep
	var st2: Array = []
	for s2: Array in _steam:
		s2[2] += delta
		s2[1] -= 40.0 * delta
		s2[0] += sin(_t * 4.0 + s2[1] * 0.1) * 12.0 * delta
		if s2[2] < 0.9:
			st2.append(s2)
	_steam = st2
	queue_redraw()


func _sprite_pos() -> Vector2:
	return Vector2(floorf(_walk_x / PX) * PX, GROUND - (SPRITE.size() + 1) * PX - floorf(_hop() / PX) * PX)


func _hop() -> float:
	if finished:
		return absf(sin(_t * 9.0)) * 22.0
	return absf(sin(_t * 10.0)) * 5.0 if _walking else 0.0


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
	# Wasserstrahl (dicht, hell und bläulich) und Dampf beim Auftreffen
	for p: Array in _spray:
		var a := 1.0 - float(p[4]) / float(p[5]) * 0.4
		var c := Color(0.85, 0.95, 1.0, a) if int(p[0]) % 2 == 0 else Color(0.45, 0.75, 1.0, a)
		draw_rect(Rect2(floorf(p[0] / 3.0) * 3.0, floorf(p[1] / 3.0) * 3.0, 6, 6), c)
	for s2: Array in _steam:
		var sa := 1.0 - float(s2[2]) / 0.9
		draw_rect(Rect2(floorf(s2[0] / 4.0) * 4.0, floorf(s2[1] / 4.0) * 4.0, 8, 8), Color(0.82, 0.84, 0.88, sa * 0.7))
	# Löschi
	_draw_sprite(_sprite_pos())
	if finished:
		for s in 6:
			var ang := _t * 2.0 + s * TAU / 6.0
			draw_rect(Rect2(floorf(_walk_x + 30 + cos(ang) * 50.0), floorf(GROUND - 90 + sin(ang) * 30.0), 6, 6), Color("fcbf49"))


func _draw_sprite(pos: Vector2) -> void:
	var rows: Array[String] = SPRITE.duplicate()
	rows.append(FEET_B if (_walking and int(_t * 8.0) % 2 == 1) else FEET_A)
	for ry in rows.size():
		var row := rows[ry]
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
