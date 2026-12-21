extends Node
## Globaler Zustand: Einstellungen, Brandschutz-Pass, Szenenwechsel mit Ladebildschirm.

## Testläufe (LNA_DEBUG / LNA_AUDIT) speichern in eine eigene Datei, damit der echte Spielstand sauber bleibt.
var SAVE_PATH := "user://savegame_test.json" if (OS.get_environment("LNA_DEBUG") != "" or OS.get_environment("LNA_AUDIT") != "") else "user://savegame.json"
const LOADING_SCENE := "res://scenes/ui/loading.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const LOBBY_SCENE := "res://scenes/lobby/lobby.tscn"
const OUTSIDE_SCENE := "res://scenes/world/outside.tscn"
const TUTORIAL_SCENE := "res://scenes/missions/m0_einweisung.tscn"
const MISSION_SCENES: Array = [
	"res://scenes/missions/m1_branddreieck.tscn", "res://scenes/missions/m2_gefahrensuche.tscn",
	"res://scenes/missions/m3_akku_alarm.tscn", "res://scenes/missions/m4_fettbrand.tscn",
	"res://scenes/missions/m5_ernstfall.tscn", "res://scenes/missions/m6_fluchtweg.tscn",
	"res://scenes/missions/m7_brandschutzhelfer.tscn", "res://scenes/missions/m8_nachtschicht.tscn",
	"res://scenes/missions/m9_raeumung.tscn", "res://scenes/missions/m10_erste_hilfe.tscn",
]

var mouse_sensitivity: float = 0.0025
var master_volume: float = 0.8
var music_volume: float = 0.8
var sfx_volume: float = 0.9
var fov: float = 75.0
var head_bob: bool = true
var vsync: bool = true
var show_fps: bool = false
var fps_limit: int = 0   # 0 = unbegrenzt
var _fps_layer: CanvasLayer
var _fps_label: Label
var fullscreen: bool = false
var player_name: String = "Azubi"
var intro_done: bool = false   # Frau Funke hat sich vorgestellt und nach dem Namen gefragt
## Stempel im Brandschutz-Pass, einer pro Mission.
var stamps: Array = [false, false, false, false, false, false, false, false, false, false]
## Bestes Ergebnis pro Mission: {"M1": {"stars": 3, "time": 142.0, "strikes": 0, "runs": 2}}
var results: Dictionary = {}
## Freigeschaltete Erfolge (id -> true) und Zähler für Kleinigkeiten in der Lobby.
var achievements: Dictionary = {}
var looked_at: Dictionary = {}
var quiz_best: int = 0
## Gelesene Mails (id -> true)
var mails_read: Dictionary = {}
## Draußen: gelöste Rallye-Stationen (id -> true) und gefundene Abzeichen ("0".."9" -> true)
var outside_done: Dictionary = {}
var badges: Dictionary = {}
## Wie oft eine Mission nicht geschafft wurde (id -> Anzahl), für den leichten Modus
var fails: Dictionary = {}

# ---------------------------------------------------------------- Maus oder Touch
## Wird automatisch umgeschaltet: Fingertipp -> Touch-Steuerung, echte Maus oder Tastatur -> Maus-Steuerung.
signal touch_mode_changed(on: bool)
## Browser hat den Mauszeiger freigegeben (Esc im Browser), das Spiel wollte ihn aber gefangen haben.
signal pointer_lost
const TOUCH_DEVICE := 77   # Geräte-Nummer für Tasten, die die Touch-Steuerung schickt
var touch_mode: bool = false
var touch_spray: bool = false      # Sprühknopf gedrückt (Touch)
var spray_tool_msec: int = -100000 # zuletzt einen Löscher in der Hand gehabt
var _look: bool = false
var _lock_seen: bool = false
## Nebenaufträge draußen (id -> true)
var side_done: Dictionary = {}
var tutorial_done: bool = false   # Grundlagen-Übung mit Löschi gemacht
var ceremony_done: bool = false   # Abschlussfeier nach allen Einsätzen gesehen
var next_scene_path: String = ""
## Wo der Spieler in der nächsten Szene startet, z. B. "from_outside".
var spawn_tag: String = ""

const MISSIONS: Array = [
	{
		"id": "M1", "titel": "Das Branddreieck", "ort": "Labor",
		"text": "Im Labor brennt es gleich dreimal. Jedes Feuer braucht Brennstoff, Sauerstoff und Wärme. Nimm ihm eins davon weg, und es geht aus! Zum Schluss gibt es ein kleines Quiz.",
		"modul": "Modul 2: Wie entsteht ein Brand?",
	},
	{
		"id": "M2", "titel": "Gefahren-Detektiv", "ort": "Büro",
		"text": "Werde zum Detektiv: Im Büro verstecken sich zehn Brandgefahren. Ob überladene Steckdose oder zugeklebter Rauchmelder, finde sie alle, bevor die Zeit abläuft!",
		"modul": "Modul 3 und 4: Brandschutz im Betrieb, baulicher und technischer Brandschutz",
	},
	{
		"id": "M3", "titel": "Akku-Alarm", "ort": "Retourenlager",
		"text": "Im Lager stapeln sich zurückgeschickte Akkus. Kaputte gehören in die Sicherheitsbox. Aber was, wenn einer durchrutscht und plötzlich anfängt zu qualmen?",
		"modul": "Modul 9: Elektrische Gefahren und Lithium-Ionen-Akkus",
	},
	{
		"id": "M4", "titel": "Fettbrand und Löscher-Training", "ort": "Pausenküche",
		"text": "In der Pausenküche brennt ein Topf mit Öl. Jetzt bloß nichts falsch machen! Danach übst du, welcher Löscher zu welchem Feuer passt.",
		"modul": "Modul 8: Wie kann ein Brand gelöscht werden?",
	},
	{
		"id": "M5", "titel": "Ernstfall im Logistikzentrum", "ort": "Logistikzentrum",
		"text": "Ernstfall! In der Halle brennt es richtig, und überall ist Rauch. Jetzt heißt es: Alarm auslösen, Kollegen warnen, helfen und raus zum Sammelplatz.",
		"modul": "Modul 5, 6 und 7: Rollen, Verhalten im Brandfall, Erste Hilfe",
	},
	{
		"id": "M6", "titel": "Fluchtweg-Check", "ort": "Verwaltungsflur",
		"text": "Kontrollgang im Flur: Wo ist der Fluchtweg versperrt, wo fehlt ein Schild? Und dann geht plötzlich der Alarm los. Findest du den richtigen Weg nach draußen?",
		"modul": "Modul 4 und 6: Baulicher Brandschutz, Verhalten im Brandfall",
	},
	{
		"id": "M7", "titel": "Brandschutzhelfer", "ort": "Werkstatt",
		"text": "Jetzt bist du selbst Profi! Azubi Tim ist neu, und du zeigst ihm, wie Brandschutz geht. Er macht noch Fehler. Hilf ihm, es richtig zu machen.",
		"modul": "Modul 5 und 8: Rollen im Brandschutz, Löschtechnik",
	},
	{
		"id": "M8", "titel": "Nachtschicht", "ort": "Lager bei Nacht",
		"text": "Nachtschicht im dunklen Lager. Plötzlich piept die Brandmeldeanlage! Schnapp dir die Taschenlampe, finde die Ursache, ruf die 112 und lotse die Feuerwehr herein.",
		"modul": "Modul 4, 6 und 9: Technischer Brandschutz, Verhalten im Brandfall, Akkus",
	},
	{
		"id": "M9", "titel": "Räumungsübung", "ort": "Berufsschule",
		"text": "Brandschutz in der Berufsschule: Erst findest du drei Gefahren im Klassenzimmer. Dann gibt es Probealarm, und du bist Ordnungsdienst. Fenster zu, Klassenliste mit, und am Sammelplatz fehlt jemand ...",
		"modul": "Modul 1 und 3: Warum Brandschutz wichtig ist, Brandschutz in Betrieb und Berufsschule",
	},
	{
		"id": "M10", "titel": "Erste Hilfe bei Verbrennungen", "ort": "Kantine",
		"text": "In der Kantine verbrennt sich ein Kollege die Hand, und dann fängt auch noch eine Schürze Feuer. Jetzt hilfst du mit deinen eigenen Händen: kühlen, verbinden, Löschdecke drüber, Notruf.",
		"modul": "Modul 7: Erste Hilfe im Brandfall",
	},
]

const ACHIEVEMENTS: Array = [
	{"id": "erster_einsatz", "name": "Erster Einsatz", "text": "Die erste Mission bestanden."},
	{"id": "fehlerfrei", "name": "Fehlerfrei", "text": "Eine Mission ohne einen einzigen Fehler bestanden."},
	{"id": "blitzschnell", "name": "Blitzschnell", "text": "Eine Mission in unter zwei Minuten bestanden."},
	{"id": "detektiv", "name": "Meisterdetektiv", "text": "In M2 alle zehn Gefahren ohne Fehlalarm gefunden."},
	{"id": "akku_profi", "name": "Akku-Profi", "text": "In M3 alle Retouren richtig sortiert."},
	{"id": "fettprofi", "name": "Kein Wasser aufs Fett", "text": "M4 ohne einen Fehler beim Fettbrand bestanden."},
	{"id": "ersthelfer", "name": "Ersthelfer", "text": "In M5 die Erste Hilfe ohne Fehler geleistet."},
	{"id": "fluchtweg", "name": "Fluchtweg-Kenner", "text": "In M6 ohne falschen Weg zum Sammelplatz gefunden."},
	{"id": "ausbilder", "name": "Guter Ausbilder", "text": "In M7 alle Fehler von Tim richtig korrigiert."},
	{"id": "nachteule", "name": "Nachteule", "text": "M8 mit drei Sternen bestanden."},
	{"id": "raeumung", "name": "Ordnungsdienst", "text": "In M9 die Räumungsübung ohne Fehler geschafft."},
	{"id": "kuehlen", "name": "Kühler Kopf", "text": "In M10 die Erste Hilfe ohne Fehler geleistet."},
	{"id": "nebenauftraege", "name": "Hilfsbereit", "text": "Draußen alle drei Nebenaufträge erledigt."},
	{"id": "sterne", "name": "Sternensammler", "text": "Insgesamt 15 Sterne gesammelt."},
	{"id": "quizmeister", "name": "Quizmeister", "text": "Im Quiz-Training alle zehn Fragen richtig beantwortet."},
	{"id": "neugierig", "name": "Neugierig", "text": "Zehn verschiedene Dinge in der Lobby angesehen."},
	{"id": "profi", "name": "Brandschutz-Profi", "text": "Alle zehn Stempel gesammelt."},
	{"id": "gefeiert", "name": "Ausgezeichnet!", "text": "Bei der Abschlussfeier die Urkunde bekommen."},
	{"id": "rallye", "name": "Rallye-Champion", "text": "Draußen alle sieben Stationen der Brandschutz-Rallye geschafft."},
	{"id": "entdecker", "name": "Stadtentdecker", "text": "Draußen alle zehn versteckten Löschi-Abzeichen gefunden."},
]

const RANKS: Array = [
	[0, "Neu im Team"], [1, "Azubi"], [3, "Brandschutz-Azubi"], [5, "Brandschutzhelfer"], [7, "Brandschutz-Vorbild"], [10, "Brandschutz-Profi"],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_mode = DisplayServer.is_touchscreen_available() or OS.get_environment("LNA_TOUCH") != ""
	_register_inputs()
	load_game()
	apply_settings()
	# Oberflächen werden in voller Fensterauflösung gezeichnet (scharfe Schrift), die 3D-Welt dagegen
	# mit 540 Zeilen und Nearest-Hochskalierung, damit der Pixel-Look erhalten bleibt.
	get_tree().root.size_changed.connect(_update_3d_scale)
	_update_3d_scale()


## Umschauen mit gefangenem Mauszeiger an oder aus. Bei Touch bleibt der Zeiger frei.
func set_look(on: bool) -> void:
	_look = on
	_lock_seen = false
	if touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func is_look() -> bool:
	return _look


## Sprühen: linke Maustaste, bei Touch der Sprühknopf.
func spray_pressed() -> bool:
	if touch_mode:
		return touch_spray
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


var drag_active: bool = false   # gerade wird etwas mit Maus oder Finger gezogen

## Bedienhinweise für Touch umschreiben (Maus und Tasten -> Finger und Knöpfe).
const TOUCH_TEXT: Array = [
	["WASD laufen · Maus umschauen · E benutzen · Tab Tablet · Shift rennen · Esc Pause",
		"Links laufen · rechts wischen zum Umschauen · Benutzen-Knopf · Stick ganz nach vorn: rennen"],
	["Linke Maustaste halten und Maus ", "Mit dem Finger "],
	[" ziehen · Esc: loslassen", " wischen · Loslassen-Knopf: aufhören"],
	["halte die linke Maustaste und zieh die Maus nach links", "wisch mit dem Finger nach links"],
	["Linke Maustaste gedrückt halten", "Sprühen-Knopf gedrückt halten"],
	["linke Maustaste gedrückt halten", "Sprühen-Knopf gedrückt halten"],
	["Halte die linke Maustaste gedrückt", "Halte den Sprühen-Knopf gedrückt"],
	["halte die linke Maustaste gedrückt", "halte den Sprühen-Knopf gedrückt"],
	["Halte die linke Maustaste", "Halte den Sprühen-Knopf"],
	["Linke Maustaste halten: sprühen", "Sprühen-Knopf halten"],
	["linke Maustaste halten", "Sprühen-Knopf halten"],
	["Maus gedrückt halten: drehen · Mausrad: zoomen", "Wischen: drehen"],
	["Lupen anklicken", "Lupen antippen"],
	["E am Brand: benutzen", "Benutzen am Brand"],
	["Q: ablegen", "Ablegen-Knopf"],
	["H: Tipp von Löschi", "Tipp-Knopf: Hilfe von Löschi"],
	["E oder Klick: weiter", "Tippen: weiter"],
	["E oder Klick: schließen", "Tippen: schließen"],
	["Drück E", "Tipp auf Benutzen"],
	["drück E", "tipp auf Benutzen"],
	["drücke E", "tippe auf Benutzen"],
	["mit E ", "mit Benutzen "],
	["Mit E ", "Mit Benutzen "],
	["Taste H", "Tipp-Knopf"],
	["mit der Maus", "mit dem Finger"],
	["Mit der Maus", "Mit dem Finger"],
]


func t(s: String) -> String:
	if not touch_mode:
		return s
	for r: Array in TOUCH_TEXT:
		s = s.replace(str(r[0]), str(r[1]))
	return s


func set_touch_mode(on: bool) -> void:
	if on == touch_mode or OS.get_environment("LNA_TOUCH") != "":
		return
	touch_mode = on
	touch_spray = false
	set_look(_look)
	touch_mode_changed.emit(on)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		set_touch_mode(true)
	elif not touch_mode:
		return
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and (event as InputEventMouseMotion).relative.length() > 3.0:
		set_touch_mode(false)
	elif event is InputEventKey and (event as InputEventKey).pressed and event.device != TOUCH_DEVICE:
		# Bildschirmtastatur beim Namen-Eingeben zählt nicht als echte Tastatur
		if not (get_viewport().gui_get_focus_owner() is LineEdit):
			set_touch_mode(false)


func _update_3d_scale() -> void:
	var vp := get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
	vp.scaling_3d_scale = clampf(540.0 / maxf(float(vp.size.y), 1.0), 0.1, 1.0)


func _register_inputs() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "crouch": [KEY_C] if OS.has_feature("web") else [KEY_CTRL, KEY_C], "interact": [KEY_E, KEY_F],
		"pause": [KEY_ESCAPE], "drop": [KEY_Q, KEY_G], "tablet": [KEY_TAB],
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k: int in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k as Key
			InputMap.action_add_event(action, ev)


func _process(_delta: float) -> void:
	# Im Browser gibt Esc den Mauszeiger frei, ohne dass das Spiel davon erfährt: dann Pause anbieten.
	if OS.has_feature("web") and _look and not touch_mode:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_lock_seen = true
		elif _lock_seen:
			_lock_seen = false
			pointer_lost.emit()
	if _fps_label and _fps_layer.visible:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _ensure_fps_overlay() -> void:
	if _fps_layer:
		return
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 100
	_fps_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fps_layer)
	_fps_label = Label.new()
	_fps_label.position = Vector2(880, 6)
	_fps_label.size = Vector2(76, 20)
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.add_theme_font_size_override("font_size", 14)
	_fps_label.add_theme_color_override("font_color", Color("fcbf49"))
	_fps_label.add_theme_color_override("font_outline_color", Color("1d1f23"))
	_fps_label.add_theme_constant_override("outline_size", 5)
	_fps_layer.add_child(_fps_label)


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	Sfx.apply_volumes()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = fps_limit
	_ensure_fps_overlay()
	_fps_layer.visible = show_fps
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"mouse_sensitivity": mouse_sensitivity, "master_volume": master_volume, "music_volume": music_volume,
		"sfx_volume": sfx_volume, "fov": fov, "head_bob": head_bob, "vsync": vsync, "show_fps": show_fps, "fps_limit": fps_limit,
		"fullscreen": fullscreen, "player_name": player_name, "intro_done": intro_done, "tutorial_done": tutorial_done, "stamps": stamps,
		"results": results, "achievements": achievements, "looked_at": looked_at, "quiz_best": quiz_best, "mails_read": mails_read,
		"outside_done": outside_done, "badges": badges, "ceremony_done": ceremony_done, "fails": fails, "side_done": side_done,
	}))


## Das Spiel hieß früher anders, Godot legt Spielstände nach dem Projektnamen ab.
## Gibt es hier noch keinen Spielstand, wird der alte einmalig übernommen.
func _migrate_old_save() -> void:
	if SAVE_PATH != "user://savegame.json" or FileAccess.file_exists(SAVE_PATH):
		return
	var old := OS.get_user_data_dir().get_base_dir().path_join("Lass nichts anbrennen").path_join("savegame.json")
	if FileAccess.file_exists(old):
		DirAccess.copy_absolute(old, ProjectSettings.globalize_path(SAVE_PATH))


func load_game() -> void:
	_migrate_old_save()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	mouse_sensitivity = float(data.get("mouse_sensitivity", mouse_sensitivity))
	master_volume = float(data.get("master_volume", master_volume))
	music_volume = float(data.get("music_volume", music_volume))
	sfx_volume = float(data.get("sfx_volume", sfx_volume))
	fov = float(data.get("fov", fov))
	head_bob = bool(data.get("head_bob", head_bob))
	vsync = bool(data.get("vsync", vsync))
	show_fps = bool(data.get("show_fps", show_fps))
	fps_limit = int(data.get("fps_limit", fps_limit))
	fullscreen = bool(data.get("fullscreen", fullscreen))
	player_name = str(data.get("player_name", player_name))
	intro_done = bool(data.get("intro_done", intro_done))
	tutorial_done = bool(data.get("tutorial_done", tutorial_done))
	var s: Variant = data.get("stamps", stamps)
	if typeof(s) == TYPE_ARRAY:
		# Alte Spielstände hatten nur fünf Stempel: auffüllen statt verwerfen
		for i in mini((s as Array).size(), stamps.size()):
			stamps[i] = bool((s as Array)[i])
	for key in ["results", "achievements", "looked_at", "mails_read", "outside_done", "badges", "fails", "side_done"]:
		var d: Variant = data.get(key, {})
		if typeof(d) == TYPE_DICTIONARY:
			set(key, d)
	quiz_best = int(data.get("quiz_best", 0))
	ceremony_done = bool(data.get("ceremony_done", false))


func mission_count() -> int:
	return MISSIONS.size()


func star_total() -> int:
	var n := 0
	for k: String in results:
		n += int((results[k] as Dictionary).get("stars", 0))
	return n


func rank_name() -> String:
	var r := "Neu im Team"
	for e: Array in RANKS:
		if stamp_count() >= int(e[0]):
			r = e[1]
	return r


func next_rank() -> Array:
	## [Stempel, Name] des nächsten Rangs oder [] wenn schon ganz oben.
	for e: Array in RANKS:
		if stamp_count() < int(e[0]):
			return e
	return []


func achievement_def(id: String) -> Dictionary:
	for a: Dictionary in ACHIEVEMENTS:
		if a["id"] == id:
			return a
	return {}


## Schaltet einen Erfolg frei. Gibt true zurück, wenn er neu ist.
func unlock(id: String) -> bool:
	if achievements.has(id) or achievement_def(id).is_empty():
		return false
	achievements[id] = true
	save_game()
	return true


func note_looked_at(what: String) -> bool:
	## Zählt angesehene Dinge in der Lobby. true, wenn dadurch ein Erfolg frei wurde.
	looked_at[what] = true
	if looked_at.size() >= 10:
		return unlock("neugierig")
	save_game()
	return false


func stars_for(time_used: float, time_limit: float, strikes: int) -> int:
	if strikes == 0 and time_used <= time_limit * 0.6:
		return 3
	if strikes <= 2:
		return 2
	return 1


## Trägt ein bestandenes Ergebnis ein (nur Verbesserungen bleiben) und liefert neu freigeschaltete Erfolge.
func record_result(index: int, time_used: float, time_limit: float, strikes: int) -> Dictionary:
	var id: String = MISSIONS[index]["id"]
	var stars := stars_for(time_used, time_limit, strikes)
	var old: Dictionary = results.get(id, {})
	var best := {
		"stars": maxi(stars, int(old.get("stars", 0))),
		"time": minf(time_used, float(old.get("time", 99999.0))),
		"strikes": mini(strikes, int(old.get("strikes", 999))),
		"runs": int(old.get("runs", 0)) + 1,
	}
	results[id] = best
	stamps[index] = true
	var new_ach: Array = []
	for a in [["erster_einsatz", true], ["fehlerfrei", strikes == 0], ["blitzschnell", time_used < 120.0],
			["sterne", star_total() >= 15], ["profi", stamp_count() >= MISSIONS.size()],
			["nachteule", id == "M8" and stars == 3]]:
		if a[1] and unlock(a[0]):
			new_ach.append(a[0])
	save_game()
	return {"stars": stars, "best": best, "new": new_ach, "improved": stars > int(old.get("stars", 0))}


func stamp_count() -> int:
	var n := 0
	for s: Variant in stamps:
		if s:
			n += 1
	return n


func goto_scene_with_loading(path: String) -> void:
	next_scene_path = path
	get_tree().paused = false
	Sfx.stop_loops()
	get_tree().change_scene_to_file(LOADING_SCENE)
