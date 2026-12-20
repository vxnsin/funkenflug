class_name QuestMarker
extends Node3D
## Großes Pixel-Ausrufezeichen mit hüpfendem Pfeil über wichtigen Personen/Dingen.
## Sitzt automatisch über der Oberkante des Ziels und bleibt aus der Ferne gut sichtbar.

const BANG := [
	"..OOOOO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OOOOO..",
	".........",
	"..OOOOO..",
	"..OYYYO..",
	"..OYYYO..",
	"..OOOOO..",
]
const ARROW := [
	"OOOOOOOOOOO",
	"OYYYYYYYYYO",
	".OYYYYYYYO.",
	"..OYYYYYO..",
	"...OYYYO...",
	"....OYO....",
	".....O.....",
]
const PX := 0.045          # Weltgröße eines Pixels in der Nähe
const GAP := 0.45          # Abstand über der Oberkante

var _bang: Sprite3D
var _arrow: Sprite3D
var _t := 0.0
var _base_y := 0.0
var _target: Node3D


static func attach(target: Node3D, extra: float = 0.0) -> QuestMarker:
	var m := QuestMarker.new()
	target.add_child(m)
	m.top_level = true   # Skalierung/Drehung des Ziels nicht erben
	m._target = target
	m._base_y = m._top_of(target) - target.global_position.y + GAP + extra
	m.global_position = target.global_position + Vector3(0, m._base_y, 0)
	return m


func _ready() -> void:
	set_meta("audit_skip", true)
	_bang = _sprite(BANG)
	_bang.position.y = 0.58
	_arrow = _sprite(ARROW)
	_arrow.position.y = 0.0


func _sprite(rows: Array) -> Sprite3D:
	var w: int = rows[0].length()
	var h: int = rows.size()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			var c: String = rows[y][x]
			if c == "O":
				img.set_pixel(x, y, UiTheme.C_DARK_RED)
			elif c == "Y":
				img.set_pixel(x, y, UiTheme.C_YELLOW)
	var s := Sprite3D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.pixel_size = PX
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = 10
	add_child(s)
	return s


func _top_of(target: Node3D) -> float:
	var top := target.global_position.y
	var stack: Array = [target]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == self:
			continue
		if n is VisualInstance3D and not (n is Label3D) and not (n is Sprite3D) and not (n is Light3D):
			var vi := n as VisualInstance3D
			var a: AABB = vi.global_transform * vi.get_aabb()
			top = maxf(top, a.end.y)
		stack.append_array(n.get_children())
	return top


func _process(delta: float) -> void:
	_t += delta
	# Aus der Ferne mitwachsen, damit es nie winzig wird
	var cam := get_viewport().get_camera_3d()
	var k := 1.0
	if cam:
		k = clampf(cam.global_position.distance_to(global_position) / 5.0, 1.0, 3.0)
	scale = Vector3.ONE * k
	if is_instance_valid(_target):
		global_position = _target.global_position + Vector3(0, _base_y + sin(_t * 2.6) * 0.08, 0)
	_arrow.position.y = absf(sin(_t * 4.0)) * -0.12
	_bang.scale = Vector3.ONE * (1.0 + sin(_t * 5.2) * 0.04)
