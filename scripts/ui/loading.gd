extends Control
## Ladebildschirm: lädt die Zielszene im Hintergrund, zeigt Fortschritt und Brandschutz-Tipps.

const TIPS: Array[String] = [
	"Im Brandfall: Ruhe bewahren, Brand melden, in Sicherheit bringen, Löschversuch unternehmen.",
	"Das Branddreieck: Brennstoff, Sauerstoff und Zündquelle. Fehlt eines davon, erlischt das Feuer.",
	"Fettbrände niemals mit Wasser löschen. Das gibt eine Fettexplosion.",
	"Im Brandfall keinen Aufzug benutzen. Nimm immer die Treppe.",
	"Der europaweite Notruf lautet 112.",
	"Fluchtwege müssen immer frei sein, auch von Kartons.",
	"Brandschutztüren dürfen nie mit einem Keil offen gehalten werden.",
	"Beschädigte Akkus gehören in eine Quarantänebox, nicht ins Regal.",
	"Mehrfachsteckdosen nie hintereinander stecken. Das kann Kabel überhitzen.",
	"Brandklassen: A fest, B flüssig, C Gase, D Metalle, F Speisefette.",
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
	logo.position = Vector2(320, 24)
	add_child(logo)
	_anim = LoadingAnim.new()
	_anim.position = Vector2(0, 240)
	_anim.size = Vector2(960, 220)
	add_child(_anim)

	_status = UiTheme.label("Lade …", 18, UiTheme.C_CREAM)
	_status.position = Vector2(110, 182)
	add_child(_status)

	var box := PanelContainer.new()
	box.position = Vector2(110, 456)
	box.custom_minimum_size = Vector2(740, 0)
	add_child(box)
	var v := VBoxContainer.new()
	box.add_child(v)
	v.add_child(UiTheme.label("Wusstest du?", 14, UiTheme.C_ORANGE))
	_tip = UiTheme.label("", 14, UiTheme.C_WHITE)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(720, 0)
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
	if _tip_t > 3.5:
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
	_status.text = "Löschi löscht die Flammen%s  %d %%" % [dots, int(_shown * 100.0)]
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
		_status.text = "Fertig! Viel Erfolg, Azubi."
		var tw := create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(_fade, "color:a", 1.0, 0.3)
		tw.tween_callback(func() -> void:
			var packed := ResourceLoader.load_threaded_get(_path) as PackedScene
			get_tree().change_scene_to_packed(packed))
