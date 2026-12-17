extends Node
## Globaler Zustand: Einstellungen, Brandschutz-Pass, Szenenwechsel mit Ladebildschirm.

const SAVE_PATH := "user://savegame.json"
const LOADING_SCENE := "res://scenes/ui/loading.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const LOBBY_SCENE := "res://scenes/lobby/lobby.tscn"

var mouse_sensitivity: float = 0.0025
var master_volume: float = 0.8
var fullscreen: bool = false
var player_name: String = "Azubi"
## Stempel im Brandschutz-Pass, einer pro Mission (M1 bis M5).
var stamps: Array = [false, false, false, false, false]
var next_scene_path: String = ""

const MISSIONS: Array = [
	{
		"id": "M1", "titel": "Das Branddreieck", "ort": "Labor",
		"text": "Drei Brände löschen, indem du jeweils eine Seite des Branddreiecks entfernst: Brennstoff, Sauerstoff oder Zündquelle. Danach ein kurzes Quiz.",
		"modul": "Modul 2: Wie entsteht ein Brand?",
	},
	{
		"id": "M2", "titel": "Gefahren-Detektiv", "ort": "Büro",
		"text": "Finde zehn versteckte Brandgefahren, bevor die Zeit abläuft: von der Steckdosenleiste bis zum abgeklebten Rauchmelder.",
		"modul": "Modul 3 und 4: Brandschutz im Betrieb, baulicher und technischer Brandschutz",
	},
	{
		"id": "M3", "titel": "Akku-Alarm", "ort": "Retourenlager",
		"text": "Prüfe zurückgeschickte Akkus. Beschädigte gehören in die Quarantänebox. Und dann gerät ein übersehener Akku außer Kontrolle.",
		"modul": "Modul 9: Elektrische Gefahren und Lithium-Ionen-Akkus",
	},
	{
		"id": "M4", "titel": "Fettbrand und Löscher-Training", "ort": "Pausenküche",
		"text": "Ein Topf mit Öl fängt Feuer. Lerne, was du tun darfst und was nicht, und wähle zu jedem Brand den passenden Löscher.",
		"modul": "Modul 8: Wie kann ein Brand gelöscht werden?",
	},
	{
		"id": "M5", "titel": "Ernstfall im Logistikzentrum", "ort": "Logistikzentrum",
		"text": "Großbrand mit Rauch. Melde den Brand, warne andere, hilf beim Evakuieren und finde den Sammelplatz.",
		"modul": "Modul 5, 6 und 7: Rollen, Verhalten im Brandfall, Erste Hilfe",
	},
]


func _ready() -> void:
	_register_inputs()
	load_game()
	apply_settings()


func _register_inputs() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C], "interact": [KEY_E, KEY_F],
		"pause": [KEY_ESCAPE],
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k: int in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k as Key
			InputMap.action_add_event(action, ev)


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"mouse_sensitivity": mouse_sensitivity, "master_volume": master_volume,
		"fullscreen": fullscreen, "player_name": player_name, "stamps": stamps,
	}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	mouse_sensitivity = float(data.get("mouse_sensitivity", mouse_sensitivity))
	master_volume = float(data.get("master_volume", master_volume))
	fullscreen = bool(data.get("fullscreen", fullscreen))
	player_name = str(data.get("player_name", player_name))
	var s: Variant = data.get("stamps", stamps)
	if typeof(s) == TYPE_ARRAY and (s as Array).size() == 5:
		stamps = s


func stamp_count() -> int:
	var n := 0
	for s: Variant in stamps:
		if s:
			n += 1
	return n


func goto_scene_with_loading(path: String) -> void:
	next_scene_path = path
	get_tree().paused = false
	get_tree().change_scene_to_file(LOADING_SCENE)
