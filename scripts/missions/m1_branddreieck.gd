extends MissionBase
## M1 Das Branddreieck (Labor): drei Brände, jeweils durch Wegnehmen einer Seite des Branddreiecks löschen.

const QUIZ := [
	{"q": "Welche drei Dinge braucht ein Feuer?", "a": ["Holz, Wasser und Wind", "Brennstoff, Sauerstoff und Zündquelle (Wärme)", "Gas, Licht und Strom"], "c": 1,
		"e": "Das ist das Branddreieck. Fehlt eine Seite, geht das Feuer aus."},
	{"q": "Warum geht der Brand in der Tonne aus, wenn man den Deckel auflegt?", "a": ["Der Deckel kühlt das Papier", "Dem Feuer fehlt der Sauerstoff", "Das Papier verbrennt schneller"], "c": 1,
		"e": "Der Deckel sperrt die Luft aus. Ohne Sauerstoff erstickt das Feuer."},
	{"q": "Was musst du bei einem Brand an einer Gasleitung zuerst tun, wenn es gefahrlos geht?", "a": ["Mit Wasser löschen", "Die Gaszufuhr schließen", "Das Fenster zumachen"], "c": 1,
		"e": "Solange Gas nachströmt, brennt es weiter. Ventil zu nimmt dem Feuer den Brennstoff."},
	{"q": "Wasser löscht Feuer vor allem, weil es...", "a": ["die Zündquelle wegnimmt", "den Brennstoff verdünnt", "den brennenden Stoff abkühlt"], "c": 2,
		"e": "Wasser entzieht Wärme. Wird der Stoff kälter als seine Zündtemperatur, geht das Feuer aus."},
]

var f_tonne: Dictionary
var f_gas: Dictionary
var f_korb: Dictionary
var _solved: int = 0


func _setup() -> void:
	index = 0
	title = "Das Branddreieck"
	time_limit = 300.0
	HX = 7.0
	HZ = 5.0
	floor_kind = "fliese"


func _intro() -> Array:
	return ["Frau Funke", ["Willkommen im Labor, %s!" % Game.player_name,
		"Feuer braucht drei Dinge: Brennstoff, Sauerstoff und eine Zündquelle. Das ist das Branddreieck.",
		"Hier brennt es an drei Stellen. Nimm bei jedem Brand eine Seite des Dreiecks weg. Aber Vorsicht: Nicht jedes Mittel passt!",
		"Du hast 5 Minuten. Falsche Versuche kosten Zeit. Danach gibt es ein kurzes Quiz."]]


func _build() -> void:
	# Rückwand: Werkzeugwand, Abzug, Regale
	prop("moebel_werkzeugwand", Vector3(4.0, 0.0, -HZ + 0.06), S, false)
	prop("moebel_abzug_schrank", Vector3(1.8, 0, -HZ + 0.5), S, true)
	prop("moebel_regal", Vector3(-6.5, 0, -3.5), E, true)
	prop("moebel_regal", Vector3(-6.5, 0, -1.5), E, true)
	prop("moebel_palette", Vector3(6.3, 0, 3.4), S, true)
	prop("moebel_kartons_stapel", Vector3(6.2, 0, 2.0), W, true)
	prop("schild_warnung_feuergefahr", Vector3(-HX + 0.05, 1.7, 1.5), E, false)
	label3d("DAS BRANDDREIECK", Vector3(-0.5, 2.8, -HZ + 0.1), S, 0.012, 56, UiTheme.C_YELLOW)
	label3d("Brennstoff + Sauerstoff + Zündquelle", Vector3(-0.5, 2.45, -HZ + 0.1), S, 0.008, 56, UiTheme.C_WHITE)
	# Station 1: Papier in der Metalltonne, Deckel liegt auf der Werkbank
	prop("moebel_werkbank", Vector3(-4.5, 0, -HZ + 0.6), S, true)
	prop("moebel_metalltonne", Vector3(-4.5, 0, -2.0), S, true)
	f_tonne = spawn_fire(Vector3(-4.5, 0.62, -2.0), "A", "Papier in der Metalltonne", 1.7)
	make_pickup("deckel", Vector3(-3.7, 0.94, -HZ + 0.6))
	# Station 2: Gasbrenner mit Gasflasche und Ventil
	prop("moebel_labortisch", Vector3(0.6, 0, -2.4), S, true)
	prop("moebel_gasbrenner", Vector3(0.6, 0.9, -2.4), S, false)
	f_gas = spawn_fire(Vector3(0.75, 1.05, -2.4), "C", "Flamme am Gasbrenner", 1.2)
	prop("moebel_gasflasche", Vector3(2.4, 0, -2.6), S, true)
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color("d62828")
	vm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var valve := solid_box(Vector3(0.22, 0.12, 0.12), Vector3(2.4, 1.18, -2.45), vm, true) as Interactable
	valve.prompt_text = "Gasventil schließen"
	valve.interacted.connect(func(_p: Node) -> void: _close_valve(valve))
	label3d("GAS", Vector3(2.4, 1.38, -2.62), S, 0.006, 56, UiTheme.C_YELLOW)
	# Station 3: brennender Papierkorb, Wasserlöscher an der Wand
	prop("moebel_papierkorb", Vector3(4.5, 0, -2.0), S, true)
	f_korb = spawn_fire(Vector3(4.5, 0.3, -2.0), "A", "Brennender Papierkorb", 1.5)
	prop("moebel_feuerloescher_halter", Vector3(HX - 0.1, 0.5, 0.4), W, false)
	make_pickup("wasser", Vector3(HX - 0.3, 0.95, 0.4), W)
	prop("schild_loescher", Vector3(HX - 0.04, 1.8, 0.4), W, false)
	set_tasks(["Papier in der Tonne löschen", "Gasflamme löschen", "Papierkorb löschen", "Quiz zum Branddreieck"])


func _close_valve(valve: Interactable) -> void:
	if f_gas["out"]:
		return
	valve.prompt_text = ""
	f_gas["cause"] = "valve"
	extinguish(f_gas)


func _on_fire_interact(fire: Dictionary) -> void:
	if fire == f_gas:
		if held == "":
			toast("Tipp: Woher kommt hier der Brennstoff?", 3.0)
		else:
			try_extinguish(fire)
		return
	try_extinguish(fire)


func _on_fire_out(fire: Dictionary) -> void:
	var cause := "valve"
	if fire != f_gas or not fire.has("cause"):
		cause = held
	var msg := ""
	match cause:
		"deckel", "decke":
			msg = "Der Deckel sperrt die Luft aus. Du hast den SAUERSTOFF entzogen."
		"wasser", "schaum":
			msg = "Das Wasser kühlt das Papier unter die Zündtemperatur. Du hast die WÄRME entzogen."
		"abc":
			msg = "Das Pulver erstickt die Flamme. Das war ein guter Löschversuch."
		"valve":
			msg = "Ohne nachströmendes Gas geht die Flamme aus. Du hast den BRENNSTOFF entzogen."
		_:
			msg = "Das Feuer ist aus."
	var idx := 0
	if fire == f_gas:
		idx = 1
	elif fire == f_korb:
		idx = 2
	task_done(idx)
	_solved += 1
	if _solved >= 3:
		say("Löschi", [msg, "Alle drei Brände sind aus! Jetzt noch ein kurzes Quiz."], _start_quiz)
	else:
		say("Löschi", [msg, "Noch %d Brand%s." % [3 - _solved, "" if 3 - _solved == 1 else "e"]])


func _start_quiz() -> void:
	run_quiz(QUIZ, func(right: int, total: int) -> void:
		task_done(3)
		strikes += total - right
		finish(true, "Mission 1 bestanden", ["Du hast alle drei Seiten des Branddreiecks kennengelernt: Sauerstoff, Brennstoff und Wärme.",
			"Quiz: %d von %d richtig." % [right, total],
			"Merke: Fehlt eine Seite, geht das Feuer aus."]))


func _debug_auto() -> void:
	set_held("deckel")
	try_extinguish(f_tonne)
	await get_tree().create_timer(0.3).timeout
	_close_valve(null if false else Interactable.new())
	await get_tree().create_timer(0.3).timeout
	set_held("wasser")
	try_extinguish(f_korb)
	_dbg_answer = 1
