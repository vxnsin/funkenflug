extends MissionBase
## M4 Fettbrand und Löscher-Training (Pausenküche): erst den Fettbrand richtig löschen, dann zu jedem Brand den passenden Löscher wählen.

const OK_TEXT := {
	"F": "Fettbrand gehört zur Brandklasse F. Richtig sind Deckel, Löschdecke oder ein Fettbrandlöscher. Niemals Wasser!",
	"A": "Papier ist ein fester Stoff, Brandklasse A. Wasser, Schaum und ABC-Pulver löschen ihn.",
	"B": "Brennende Flüssigkeiten sind Brandklasse B. Hier helfen Schaum, ABC-Pulver und CO2, aber kein Wasser.",
	"E": "Elektrobrände löschst du mit CO2 oder ABC-Pulver, nie mit Wasser. Wenn möglich, erst den Stecker ziehen.",
}
const QUIZ := [
	{"q": "Zu welcher Brandklasse gehören brennendes Speiseöl und Speisefett?", "a": ["Brandklasse A", "Brandklasse F", "Brandklasse D"], "c": 1,
		"e": "F wie Fett. Dafür gibt es spezielle Fettbrandlöscher."},
	{"q": "Was darfst du bei einem Elektrobrand auf keinen Fall benutzen?", "a": ["Wasser", "CO2-Löscher", "ABC-Pulverlöscher"], "c": 0,
		"e": "Wasser leitet Strom. Es besteht Stromschlaggefahr."},
]

var f_fett: Dictionary
var _herd_on: bool = true
var _herd: Interactable
var _outs: int = 0
var _phase2: bool = false


func _setup() -> void:
	index = 3
	title = "Fettbrand und Löscher-Training"
	time_limit = 420.0
	HX = 8.0
	HZ = 6.0
	floor_kind = "fliese"
	wall_kind = "wand_gelb"


func _intro() -> Array:
	return ["Frau Funke", ["Das ist unsere Pausenküche, %s." % Game.player_name,
		"Hier ist ein Topf mit Öl vergessen worden und hat Feuer gefangen. Ein klassischer Fettbrand!",
		"Überlege, was du tun darfst und was auf keinen Fall. Danach üben wir mit den Löschern: Wähle zu jedem Brand den passenden.",
		"Du hast 7 Minuten. Falsche Löschmittel kosten Zeit."]]


func _build() -> void:
	# Küchenzeile an der Nordwand
	prop("deko_kuehlschrank", Vector3(-7.2, 0, -5.2), S, true)
	prop("moebel_haengeschrank", Vector3(-4.4, 1.5, -HZ + 0.2), S, false)
	_herd = prop("moebel_herd", Vector3(-5.0, 0, -5.0), S, true, "Herd ausschalten")
	_herd.interacted.connect(func(_p: Node) -> void: _herd_off())
	prop("moebel_topf_oel", Vector3(-5.0, 0.92, -5.0), S, false)
	f_fett = spawn_fire(Vector3(-5.0, 1.15, -5.0), "F", "Topf mit brennendem Öl", 1.5)
	prop("moebel_spuele", Vector3(-2.8, 0, -5.2), S, true, "Wasser holen")
	var sp := models_named("moebel_spuele")[0]
	sp.interacted.connect(func(_p: Node) -> void:
		set_held("eimer")
		toast("Du füllst einen Eimer mit Wasser.", 3.0))
	prop("deko_mikrowelle", Vector3(-1.2, 0.92, -5.4), S, false)
	prop("moebel_kaffeemaschine", Vector3(0.2, 0.92, -5.4), S, false)
	prop("moebel_esstisch", Vector3(-1.0, 0, -2.6), S, true)
	prop("moebel_esstisch", Vector3(1.8, 0, -2.6), S, true)
	prop("moebel_buerostuhl", Vector3(-1.0, 0, -1.7), N, false)
	prop("moebel_wasserspender", Vector3(3.5, 0, -5.4), S, true)
	prop("moebel_pflanze", Vector3(HX - 0.6, 0, -5.4), S, true)
	prop("schild_feuer_verboten", Vector3(-HX + 0.05, 1.8, -1.5), E, false)
	label3d("PAUSENKÜCHE", Vector3(0, 2.7, -HZ + 0.1), S, 0.014, 56, UiTheme.C_RED)
	# Hilfsmittel: Deckel auf dem Tisch, Löschdecke an der Wand
	make_pickup("deckel", Vector3(-1.4, 0.8, -2.6))
	prop("schild_loescher", Vector3(-HX + 0.05, 1.45, -3.5), E, false)
	make_pickup("decke", Vector3(-HX + 0.3, 1.0, -3.5), E)
	# Löscherwand an der Ostwand
	var keys := ["wasser", "schaum", "co2", "abc", "fett"]
	for i in keys.size():
		var z := -1.8 + i * 0.9
		prop("moebel_feuerloescher_halter", Vector3(HX - 0.1, 0.5, z), W, false)
		make_pickup(keys[i], Vector3(HX - 0.3, 0.95, z), W)
	label3d("LÖSCHER-WAND", Vector3(HX - 0.12, 2.3, 0.1), W, 0.008, 56, UiTheme.C_YELLOW)
	set_tasks(["Fettbrand am Herd löschen"])


func _herd_off() -> void:
	if not _herd_on:
		return
	_herd_on = false
	_herd.prompt_text = ""
	Sfx.play("ui_confirm")
	toast("Herd aus. Das Fett wird nicht weiter erhitzt.", 3.0)


func _on_fire_interact(fire: Dictionary) -> void:
	if fire == f_fett and _herd_on and held != "":
		say("Löschi", ["Halt! Der Herd heizt noch. Dann entzündet sich das Fett gleich wieder.", "Schalte zuerst den Herd aus, dann löschst du."])
		return
	try_extinguish(fire)


func _on_fire_out(fire: Dictionary) -> void:
	_outs += 1
	var cls: String = fire["cls"]
	var done_i := 0
	if cls == "A":
		done_i = 1
	elif cls == "B":
		done_i = 2
	elif cls == "E":
		done_i = 3
	task_done(done_i)
	if fire == f_fett:
		say("Frau Funke", ["Sehr gut!", OK_TEXT["F"], "Jetzt wird geübt: Auf dem Hof stehen weitere Brände. Hol dir an der Löscher-Wand den passenden Löscher."], _start_phase2)
	elif _outs >= 4:
		say("Löschi", [OK_TEXT[cls], "Alle Brände sind gelöscht! Jetzt noch zwei kurze Fragen."], _quiz)
	else:
		say("Löschi", [OK_TEXT[cls], "Weiter so!"])


func _start_phase2() -> void:
	_phase2 = true
	if strikes == 0:
		earn("fettprofi")
	set_tasks(["Fettbrand am Herd löschen", "Papierkorb löschen", "Brennende Flüssigkeit löschen", "Elektrobrand löschen"])
	task_done(0)
	prop("moebel_papierkorb", Vector3(3.0, 0, -0.5), S, true)
	spawn_fire(Vector3(3.0, 0.32, -0.5), "A", "Papierkorb", 1.3)
	prop("moebel_metalltonne", Vector3(3.0, 0, 2.0), S, true)
	label3d("Lösungsmittel", Vector3(3.0, 0.9, 1.7), S, 0.006, 48, UiTheme.C_YELLOW)
	spawn_fire(Vector3(3.0, 0.62, 2.0), "B", "Fass mit Lösungsmittel", 1.4)
	prop("moebel_schreibtisch", Vector3(-1.0, 0, 3.0), S, true)
	prop("moebel_steckdosenleiste", Vector3(-1.0, 0.76, 3.0), S, false)
	prop("moebel_laptop", Vector3(-1.5, 0.76, 3.0), S, false)
	spawn_fire(Vector3(-1.0, 0.84, 3.0), "E", "Brennende Steckdosenleiste", 1.2)


func _quiz() -> void:
	run_quiz(QUIZ, func(right: int, total: int) -> void:
		strikes += total - right
		finish(true, "Mission 4 bestanden", ["Du weißt jetzt, was bei einem Fettbrand zu tun ist und welche Löscher zu welchem Brand passen.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Fettbrand nie mit Wasser. Elektrobrand nie mit Wasser. Flüssigkeiten nie mit Wasser."]))


func _debug_auto() -> void:
	_herd_off()
	set_held("decke")
	_on_fire_interact(f_fett)
	await get_tree().create_timer(2.0).timeout
	while hud.is_dialog_open() or _busy > 0:
		await get_tree().create_timer(0.1).timeout
	var want := {"A": "wasser", "B": "schaum", "E": "co2"}
	for f: Dictionary in fires:
		if f["out"]:
			continue
		set_held("eimer" if f["cls"] == "E" else want[f["cls"]])
		try_extinguish(f)   # Fehlversuch bei E (Wasser)
		await get_tree().create_timer(0.5).timeout
		set_held(want[f["cls"]])
		try_extinguish(f)
		await get_tree().create_timer(0.8).timeout
		while hud.is_dialog_open() or _busy > 0:
			await get_tree().create_timer(0.1).timeout
