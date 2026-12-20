extends Control
## Ladebildschirm: lädt die Zielszene im Hintergrund, zeigt Fortschritt und Brandschutz-Tipps.

const TIPS: Array[String] = [
	"Wenn es brennt: Ruhe bewahren, Brand melden, dich in Sicherheit bringen und erst dann löschen, wenn es gefahrlos geht.",
	"Feuer braucht drei Dinge: Brennstoff, Sauerstoff und Wärme. Nimm eins davon weg, und die Flamme geht aus.",
	"Wasser auf brennendes Fett? Bloß nicht! Das gibt eine riesige Stichflamme. Deckel drauf, Herd aus.",
	"Bei Feuer nie den Aufzug nehmen. Der kann stecken bleiben. Die Treppe ist dein Freund.",
	"Die Nummer für Feuerwehr und Rettungsdienst ist die 112, in ganz Europa.",
	"Fluchtwege müssen frei bleiben. Ein Karton im Flur kann im Ernstfall zur Stolperfalle werden.",
	"Brandschutztüren nie mit einem Keil offen halten. Sie sollen Feuer und Rauch aufhalten.",
	"Ein kaputter Akku gehört nicht ins Regal, sondern in eine spezielle Sicherheitsbox.",
	"Mehrfachsteckdosen nie hintereinander stecken. Sonst werden die Kabel heiß.",
	"Brandklassen merken: A = feste Stoffe, B = Flüssigkeiten, C = Gase, D = Metalle, F = Speisefett.",
	"Rauch ist gefährlicher als Flammen. Wenn es verraucht ist: tief bleiben, da ist die Luft besser.",
	"Feuerlöscher immer von vorn nach hinten und von unten nach oben einsetzen. Ziel auf die Glut!",
]
const MIN_SECONDS := 4.0

var _path: String
var _anim: LoadingAnim
var _shown: float = 0.0
var _tip: Label
var _status: Label
var _t := 0.0
var _tip_t := 0.0
var _tip_i := 0
var _done := false
var _fade: ColorRect
var _bar: Control


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play_music("theme_menu", 0.5)
	_path = Game.next_scene_path
	if _path == "" or not ResourceLoader.exists(_path):
		_path = Game.MENU_SCENE
	ResourceLoader.load_threaded_request(_path)

	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/menu_bg.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.modulate = Color(0.6, 0.55, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(326, 18)
	add_child(logo)
	_anim = LoadingAnim.new()
	_anim.position = Vector2(0, 240)
	_anim.size = Vector2(960, 220)
	add_child(_anim)

	_status = UiTheme.label("Lade …", 20, UiTheme.C_CREAM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_outline_color", UiTheme.C_BG)
	_status.add_theme_constant_override("outline_size", 8)
	_status.size = Vector2(960, 28)
	_status.position = Vector2(0, 148)
	add_child(_status)

	_bar = Control.new()
	_bar.position = Vector2(180, 186)
	_bar.size = Vector2(600, 26)
	_bar.draw.connect(_draw_bar)
	add_child(_bar)

	var box := PanelContainer.new()
	var sb := UiTheme.box(Color(0.12, 0.11, 0.16, 0.94), UiTheme.C_YELLOW, 3, 10)
	sb.border_width_left = 10
	box.add_theme_stylebox_override("panel", sb)
	box.position = Vector2(110, 448)
	box.custom_minimum_size = Vector2(740, 78)
	add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	box.add_child(h)
	var face := TextureRect.new()
	face.texture = load("res://assets/ui/loeschi.png")
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(56, 56)
	h.add_child(face)
	var v := VBoxContainer.new()
	h.add_child(v)
	v.add_child(UiTheme.label("Löschis Tipp", 15, UiTheme.C_YELLOW))
	_tip = UiTheme.label("", 15, UiTheme.C_WHITE)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(640, 0)
	v.add_child(_tip)
	_tip_i = randi() % TIPS.size()
	_tip.text = TIPS[_tip_i]

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.35)


func _process(delta: float) -> void:
	_t += delta
	_tip_t += delta
	_bar.queue_redraw()
	if _tip_t > 5.0:
		_tip_t = 0.0
		_tip_i = (_tip_i + 1) % TIPS.size()
		_tip.text = TIPS[_tip_i]
	var progress: Array = []
	var st := ResourceLoader.load_threaded_get_status(_path, progress)
	var real: float = progress[0] if progress.size() > 0 else 0.0
	var shown := minf(real, _t / MIN_SECONDS)
	_shown = lerpf(_shown, shown, 0.25)
	_anim.progress = _shown
	var dots := ".".repeat(int(_t * 3.0) % 4)
	_status.text = "Löschi löscht die Flammen%s" % dots
	if _done:
		return
	if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_status.text = "Fehler beim Laden von %s" % _path
		_done = true
		return
	if st == ResourceLoader.THREAD_LOAD_LOADED and _t >= MIN_SECONDS:
		_done = true
		_anim.progress = 1.0
		_anim.finished = true
		Sfx.play("loading_done")
		_status.text = "Alles gelöscht! Los geht's!"
		var tw := create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(_fade, "color:a", 1.0, 0.3)
		tw.tween_callback(func() -> void:
			var packed := ResourceLoader.load_threaded_get(_path) as PackedScene
			get_tree().change_scene_to_packed(packed))


## Pixel-Fortschrittsbalken: 24 Kästchen, die sich von Rot über Orange nach Gelb füllen.
func _draw_bar() -> void:
	var n := 24
	var w := _bar.size.x
	var hgt := _bar.size.y
	_bar.draw_rect(Rect2(-4, -4, w + 8, hgt + 8), UiTheme.C_BG)
	_bar.draw_rect(Rect2(-4, -4, w + 8, hgt + 8), UiTheme.C_YELLOW, false, 3.0)
	var cw := w / n
	var filled := _shown * n
	for i in n:
		var r := Rect2(i * cw + 2, 2, cw - 4, hgt - 4)
		if float(i) + 1.0 <= filled + 0.001:
			var k := float(i) / (n - 1)
			var c := UiTheme.C_RED.lerp(UiTheme.C_ORANGE, minf(k * 2.0, 1.0)).lerp(UiTheme.C_YELLOW, maxf(k * 2.0 - 1.0, 0.0))
			_bar.draw_rect(r, c)
			_bar.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), c.lightened(0.35))
		elif float(i) < filled:
			_bar.draw_rect(r, Color(UiTheme.C_ORANGE, 0.5 + 0.5 * sin(_t * 10.0)))
		else:
			_bar.draw_rect(r, Color("2a2d33"))
	_bar.draw_string(get_theme_default_font(), Vector2(w + 14, hgt - 6), "%d %%" % int(_shown * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiTheme.C_CREAM)
