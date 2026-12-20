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
	HX = 6.0
	HZ = 4.5
	floor_kind = "fliese"


func _intro() -> Array:
	return ["Frau Funke", ["Willkommen im Labor, %s! Schön, dass du da bist." % Game.player_name,
		"Kleine Frage vorweg: Was braucht ein Feuer zum Brennen? Genau drei Dinge: Brennstoff, Sauerstoff und Wärme. Das nennt man das Branddreieck.",
		"Hier brennt es an drei Stellen. Nimm jedem Feuer eine Seite des Dreiecks weg, dann geht es aus. Aber nicht jedes Mittel passt überall!",
		"Einen Löscher benutzt du so: Linke Maustaste gedrückt halten und auf die Glut unten zielen. Du hast 5 Minuten, falsche Versuche kosten Zeit."]]


func _build() -> void:
	# --- Nordwand: Branddreieck als große Lehrtafel
	var board := solid_box(Vector3(3.6, 1.5, 0.04), Vector3(0, 2.05, -HZ + 0.02), pixel_material("dunkel"), false)
	board.set_meta("audit_skip", true)
	sign_text("DAS BRANDDREIECK", Vector3(0, 2.66, -HZ + 0.04), S, 0.2, UiTheme.C_YELLOW)
	var tri := pixel_material("rot")
	for side in [[Vector3(-0.25, 1.9, 0), 1.04, PI / 3.0], [Vector3(0.25, 1.9, 0), 1.04, -PI / 3.0], [Vector3(0, 1.467, 0), 1.04, 0.0]]:
		var bar := solid_box(Vector3(side[1], 0.05, 0.02), Vector3(side[0].x, side[0].y, -HZ + 0.05), tri, false)
		bar.rotation.z = side[2]
		bar.set_meta("audit_skip", true)
	sign_text("BRENNSTOFF", Vector3(-1.0, 1.45, -HZ + 0.04), S, 0.13, UiTheme.C_CREAM)
	sign_text("SAUERSTOFF", Vector3(1.0, 1.45, -HZ + 0.04), S, 0.13, UiTheme.C_CREAM)
	sign_text("WÄRME", Vector3(0, 2.44, -HZ + 0.04), S, 0.13, UiTheme.C_CREAM)
	# --- Station 1 (Westen): Papier brennt in der Metalltonne, Deckel liegt auf der Werkbank
	var bench := place("moebel_werkbank", Vector3(-4.2, 0, -HZ), S, "wall_floor")
	place("moebel_werkzeugwand", Vector3(-4.2, 1.75, -HZ), S, "wall", "", 1.0, null, false)
	var tonne := place("moebel_metalltonne", Vector3(-4.2, 0, -1.9), S)
	f_tonne = fire_on(tonne, "A", "Papier in der Metalltonne", 1.6, 0.12)
	make_pickup("deckel", Vector3(-3.5, 0, -HZ + 0.35), S, 1.0, "top", bench)
	place("moebel_papierstapel", Vector3(-4.9, 0, -HZ + 0.35), S, "top", "", 1.0, bench, false)
	sign_text("1", Vector3(-4.2, 2.45, -HZ + 0.03), S, 0.3, UiTheme.C_ORANGE)
	# --- Station 2 (Mitte): Gasbrenner auf dem Labortisch, Gasflasche mit Ventil daneben
	var lab := place("moebel_labortisch", Vector3(0.0, 0, -2.0), S)
	var burner := place("moebel_gasbrenner", Vector3(0.0, 0, -2.0), S, "top", "", 1.0, lab, false)
	f_gas = fire_on(burner, "C", "Flamme am Gasbrenner", 1.1)
	var bottle := place("moebel_gasflasche", Vector3(1.5, 0, -2.25), S)
	var vm := pixel_material("rot")
	var vy := top_of(bottle)
	var valve := solid_box(Vector3(0.2, 0.1, 0.12), Vector3(1.5, vy + 0.05, -2.25), vm, true) as Interactable
	valve.remove_meta("solid")
	valve.prompt_text = "Gasventil schließen"
	valve.interacted.connect(func(_p: Node) -> void: _close_valve(valve))
	var hose := solid_box(Vector3(0.9, 0.03, 0.03), Vector3(1.0, 0.015, -2.25), pixel_material("dunkel"), false)
	hose.set_meta("audit_skip", true)
	place("schild_warnung_feuergefahr", Vector3(2.1, 1.6, -HZ), S, "wall", "", 1.0, null, false)
	sign_text("GAS", Vector3(2.1, 1.25, -HZ + 0.03), S, 0.13, UiTheme.C_RED)
	place("deko_stuhl_schlicht", Vector3(-0.6, 0, -1.2), N, "floor", "", 1.0, null, false)
	place("moebel_abzug_schrank", Vector3(3.05, 0, -HZ), S, "wall_floor")
	# --- Station 3 (Osten): brennender Papierkorb, Wasserlöscher an der Wand
	var korb := place("moebel_papierkorb", Vector3(4.3, 0, -1.9), S)
	f_korb = fire_on(korb, "A", "Brennender Papierkorb", 1.4, 0.05)
	make_pickup("wasser", Vector3(HX, 0.85, 0.0), W, 1.0, "wall")
	place("schild_loescher", Vector3(HX, 1.6, 0.0), W, "wall", "", 1.0, null, false)
	place("moebel_schreibtisch", Vector3(4.6, 0, -HZ), S, "wall_floor")
	var lap := models_named("moebel_schreibtisch")[0]
	place("moebel_laptop", Vector3(4.9, 0, -HZ + 0.35), S, "top", "", 1.0, lap, false)
	sign_text("3", Vector3(4.6, 2.45, -HZ + 0.03), S, 0.3, UiTheme.C_ORANGE)
	sign_text("2", Vector3(0, 2.98, -HZ + 0.03), S, 0.3, UiTheme.C_ORANGE)
	# --- Ausstattung: Regale an der Westwand, Lager in der Südostecke
	place("moebel_regal", Vector3(-HX, 0, -0.2), E, "wall_floor")
	place("moebel_regal", Vector3(-HX, 0, 1.2), E, "wall_floor")
	place("schild_rauchen_verboten", Vector3(-HX, 1.6, 2.6), E, "wall", "", 1.0, null, false)
	place("moebel_palette", Vector3(4.8, 0, 2.9), S)
	var stack := place("moebel_kartons_stapel", Vector3(4.8, 0, 2.9), S, "top", "", 1.0, models_named("moebel_palette")[0])
	stack.set_meta("support", models_named("moebel_palette")[0])
	place("moebel_pflanze", Vector3(-5.4, 0, 3.7), S, "floor", "", 1.5)
	place("moebel_rauchmelder", Vector3(-2.5, H, 0.5), S, "ceiling", "", 1.0, null, false)
	place("moebel_rauchmelder", Vector3(2.5, H, 0.5), S, "ceiling", "", 1.0, null, false)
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
