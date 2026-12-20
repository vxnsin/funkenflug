class_name PixelIcons
extends RefCounted
## Kleine Pixel-Icons fürs HUD, direkt aus Zeichen-Rastern erzeugt (kein Bild-Import nötig).
## Buchstaben = Farben aus PAL, "." = durchsichtig.

const PAL := {
	"k": Color("1d1f23"), "w": Color("f1f1ec"), "c": Color("f2e3b8"), "g": Color("8d9199"),
	"d": Color("5a5e66"), "r": Color("d62828"), "R": Color("8c1c1c"), "o": Color("f77f00"),
	"y": Color("fcbf49"), "Y": Color("fff3b0"), "G": Color("2a9d4f"), "b": Color("3a86c8"),
	"B": Color("1f4e80"), "n": Color("8a5a2b"),
}

const ICONS := {
	"clock": [
		"...kkkk...",
		".kkwwwwkk.",
		".kwwwkwwk.",
		"kwwwwkwwwk",
		"kwwwwkwwwk",
		"kwwwwkkkwk",
		"kwwwwwwwwk",
		".kwwwwwwk.",
		".kkwwwwkk.",
		"...kkkk...",
	],
	"flame": [
		"....r.....",
		"....rr....",
		"...rro....",
		"..rroor...",
		"..roooor..",
		".rrooyor..",
		".roooyyor.",
		".rooyYyor.",
		"..royYyr..",
		"...rrrr...",
	],
	"check": [
		"kkkkkkkkkk",
		"kGGGGGGGGk",
		"kGGGGGGwGk",
		"kGGGGGwwGk",
		"kGwGGwwGGk",
		"kGwwwwGGGk",
		"kGGwwGGGGk",
		"kGGGGGGGGk",
		"kGGGGGGGGk",
		"kkkkkkkkkk",
	],
	"box": [
		"kkkkkkkkkk",
		"kddddddddk",
		"kd......dk",
		"kd......dk",
		"kd......dk",
		"kd......dk",
		"kd......dk",
		"kd......dk",
		"kddddddddk",
		"kkkkkkkkkk",
	],
	"cross": [
		"rr......rr",
		"rRr....rRr",
		".rRr..rRr.",
		"..rRrrRr..",
		"...rRRr...",
		"...rRRr...",
		"..rRrrRr..",
		".rRr..rRr.",
		"rRr....rRr",
		"rr......rr",
	],
	"star": [
		"....yy....",
		"....yy....",
		"...yYYy...",
		"yyyyYYyyyy",
		".yyYYYYyy.",
		"..yyYYyy..",
		"..yyyyyy..",
		".yyy..yyy.",
		".yy....yy.",
		"y........y",
	],
	"loescher": [
		"...kkk....",
		"..kgggkkk.",
		"...kgk..k.",
		"..krrrk.k.",
		".krwwrrk..",
		".krrrrrk..",
		".krrrrrk..",
		".krrrrrk..",
		".krrrrrk..",
		"..kkkkk...",
	],
	"loescher_gross": [
		"....kkkk......",
		"...kggggkkkkk.",
		"....kkgk....k.",
		"....kggk....k.",
		"..kkkkkkkk..k.",
		".krrrrrrrrk.k.",
		".krwwrrrrrk.k.",
		".krwrrrrrrk.kk",
		".krrrrrrrrk..k",
		".kxxxxxxxxk..k",
		".kxxxxxxxxk...",
		".krrrrrrrrk...",
		".krrrrrrrrk...",
		".krrrrrrrrk...",
		".krrrrrrrrk...",
		".kRRRRRRRRk...",
		"..kkkkkkkk....",
	],
	"mail": [
		"..........",
		"kkkkkkkkkk",
		"kwkwwwwkwk",
		"kwwkwwkwwk",
		"kwwwkkwwwk",
		"kwwwwwwwwk",
		"kwwwwwwwwk",
		"kwwwwwwwwk",
		"kkkkkkkkkk",
		"..........",
	],
	"gear": [
		"....kk....",
		".kk.ww.kk.",
		".kwwwwwwk.",
		"..wwkkww..",
		"kwwk..kwwk",
		"kwwk..kwwk",
		"..wwkkww..",
		".kwwwwwwk.",
		".kk.ww.kk.",
		"....kk....",
	],
	"book": [
		"kkkkkkkkk.",
		"kwwwwwwwkk",
		"kwkkkkwwkw",
		"kwwwwwwwkw",
		"kwkkkwwwkw",
		"kwwwwwwwkw",
		"kwkkkkwwkw",
		"kwwwwwwwkw",
		"kkkkkkkkkw",
		".wwwwwwwww",
	],
	"question": [
		"..kkkkkk..",
		".kwwwwwwk.",
		"kwwkkkwwwk",
		".kk...kwwk",
		".....kwwk.",
		"....kwwk..",
		"....kwwk..",
		".....kk...",
		"....kwwk..",
		".....kk...",
	],
	"info": [
		"....kk....",
		"...kwwk...",
		"....kk....",
		"..........",
		"..kkkkk...",
		"...kwwk...",
		"...kwwk...",
		"...kwwk...",
		"..kwwwwk..",
		"..kkkkkk..",
	],
	"decke": [
		"..kkkkkk..",
		".krrrrrrk.",
		".krwwwwrk.",
		".krwrrwrk.",
		".krwwwwrk.",
		".krrrrrrk.",
		".krrrrrrk.",
		".krrrrrrk.",
		".kkkkkkkk.",
		"...k..k...",
	],
	"deckel": [
		"..........",
		"..........",
		"....kk....",
		"...kggk...",
		".kkkkkkkk.",
		"kggggggggk",
		"kwwwwwwwwk",
		".kkkkkkkk.",
		"..........",
		"..........",
	],
	"eimer": [
		"..kkkkkk..",
		".k......k.",
		"kkkkkkkkkk",
		"kbbbbbbbbk",
		"kBbbbbbbBk",
		".kBbbbbBk.",
		".kBbbbbBk.",
		".kBBbbBBk.",
		"..kBBBBk..",
		"..kkkkkk..",
	],
	"pass": [
		"kkkkkkkkkk",
		"kooooooook",
		"kocccccook",
		"kocrrrccok",
		"kocrrrccok",
		"kocccccook",
		"kocwwwwcok",
		"kocccccook",
		"kooooooook",
		"kkkkkkkkkk",
	],
}

static var _cache: Dictionary = {}


static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var rows: Array = ICONS.get(name, ICONS["box"])
	var h := rows.size()
	var w: int = (rows[0] as String).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row: String = rows[y]
		for x in w:
			var ch := row[x]
			if PAL.has(ch):
				img.set_pixel(x, y, PAL[ch])
	var t := ImageTexture.create_from_image(img)
	_cache[name] = t
	return t


## Variante mit ersetzter Farbe für ein Zeichen (z. B. das Farbband "x" am Löscher).
static func tex_with(name: String, ch: String, col: Color) -> Texture2D:
	var key := "%s/%s/%s" % [name, ch, col.to_html()]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = ICONS[name]
	var img := Image.create((rows[0] as String).length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var c := row[x]
			if c == ch:
				img.set_pixel(x, y, col)
			elif PAL.has(c):
				img.set_pixel(x, y, PAL[c])
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## TextureRect mit scharfen Pixeln in der gewünschten Größe.
static func rect(name: String, px: int = 20, tint: Color = Color.WHITE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.modulate = tint
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
