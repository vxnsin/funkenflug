class_name PixelStars
extends Control
## Zeichnet 0 bis 3 Sterne als Pixelgrafik (volle Sterne gelb, leere grau).

const SHAPE := [
	"....#....",
	"....#....",
	"...###...",
	"#########",
	".#######.",
	"..#####..",
	"..##.##..",
	".##...##.",
	".#.....#.",
]

var filled: int = 0
var total: int = 3
var cell: float = 4.0


static func make(n: int, cell_px: float = 4.0, of: int = 3) -> PixelStars:
	var p := PixelStars.new()
	p.filled = n
	p.total = of
	p.cell = cell_px
	p.custom_minimum_size = Vector2(of * (9 * cell_px + cell_px * 3), 9 * cell_px)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _draw() -> void:
	for i in total:
		var ox := i * (9 * cell + cell * 3)
		var col := UiTheme.C_YELLOW if i < filled else Color("4a4f57")
		var edge := UiTheme.C_ORANGE if i < filled else Color("33363d")
		for y in SHAPE.size():
			var row: String = SHAPE[y]
			for x in row.length():
				if row[x] == "#":
					draw_rect(Rect2(ox + x * cell, y * cell, cell, cell), edge if y >= 6 else col)
