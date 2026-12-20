class_name DevPortrait
extends Control
## Pixel-Porträt des Entwicklers für den Videoanruf: blinzelt und bewegt den Mund, solange talking an ist.

const SPRITE := [
	"........................",
	".........hhhhhh.........",
	".......hhhhhhhhhh.......",
	"......hhhhhhhhhhhh......",
	".....hhhhhhhhhhhhhh.....",
	".....hhhhhhsssshhhh.....",
	"....gghsssssssssshgg....",
	"....GgssbbssssbbssgG....",
	"....GgssepssssepssgG....",
	"....GgssepssssepssgG....",
	".....gssssssnsssssg.....",
	"......sssssnnsssssg.....",
	".......sssmmmmsssg......",
	".......ssssssssgg.......",
	"........SSSSSSGS........",
	"..........SSSS..........",
	"......kkkkSSSSkkkk......",
	"....kkkkkkwkkwkkkkkk....",
	"...kkkkkkkwkkwkkkkkkk...",
	"..kkkkkkkkkookkkkkkkkk..",
	"..kkkkkkkkoyyokkkkkkkk..",
	"..kkkkkkkkoyyokkkkkkkk..",
	"..KKkkkkkkkkkkkkkkkkKK..",
	"..KKkkkkkkkkkkkkkkkkKK.."
]
const COLORS := {
	"h": Color("3b2a20"), "s": Color("e8b890"), "S": Color("c99a72"), "e": Color("ffffff"), "p": Color("1d1f23"),
	"b": Color("3b2a20"), "n": Color("c99a72"), "m": Color("8c3b3b"), "g": Color("2a2c31"), "G": Color("f77f00"),
	"k": Color("1f2430"), "K": Color("161a24"), "w": Color("e6e6e6"), "o": Color("f77f00"), "y": Color("fcbf49"),
}
var talking := false
var _t := 0.0
var _blink := 0.0
var _next_blink := 2.5


func _process(delta: float) -> void:
	_t += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.14
		_next_blink = randf_range(2.0, 4.5)
	_blink = maxf(_blink - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var px := floorf(minf(size.x, size.y) / 24.0)
	var off := Vector2(floorf((size.x - px * 24.0) / 2.0), size.y - px * 24.0)
	# Hintergrund: Zimmer mit Regal und warmem Licht
	draw_rect(Rect2(Vector2.ZERO, size), Color("243049"))
	draw_rect(Rect2(Vector2(0, size.y * 0.62), Vector2(size.x, size.y * 0.38)), Color("1b2438"))
	draw_rect(Rect2(Vector2(size.x * 0.06, size.y * 0.12), Vector2(size.x * 0.22, size.y * 0.3)), Color("3a2c24"))
	for i in 4:
		draw_rect(Rect2(Vector2(size.x * 0.08 + i * size.x * 0.05, size.y * 0.16), Vector2(size.x * 0.03, size.y * 0.1)), [Color("d62828"), Color("2b6cb0"), Color("fcbf49"), Color("2a9d4f")][i])
	draw_rect(Rect2(Vector2(size.x * 0.76, size.y * 0.1), Vector2(size.x * 0.16, size.y * 0.16)), Color("f77f00").darkened(0.3))
	draw_rect(Rect2(Vector2(size.x * 0.78, size.y * 0.12), Vector2(size.x * 0.12, size.y * 0.12)), Color("fcbf49").darkened(0.2))
	var bob := floorf(sin(_t * 2.0) * 0.6) * px if talking else 0.0
	var mouth_open := talking and int(_t * 9.0) % 3 != 0
	for y in SPRITE.size():
		var row: String = SPRITE[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			if _blink > 0.0 and (ch == "e" or ch == "p"):
				ch = "s" if y == 8 else "b"
			if ch == "m" and mouth_open and y == 12:
				ch = "m"
			draw_rect(Rect2(off + Vector2(x * px, y * px + bob), Vector2(px, px)), COLORS[ch])
		if y == 12 and mouth_open:
			for x in range(10, 14):
				draw_rect(Rect2(off + Vector2(x * px, 13 * px + bob), Vector2(px, px)), COLORS["m"] if x == 10 or x == 13 else Color("d66a6a"))
