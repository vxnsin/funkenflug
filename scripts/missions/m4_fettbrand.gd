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
	return ["Frau Funke", ["Das ist unsere Pausenküche, %s. Und oh nein, da hat jemand einen Topf mit Öl vergessen!" % Game.player_name,
		"Das Öl brennt. Das ist ein Fettbrand, und der ist ganz schön tückisch.",
		"Überleg gut, was du tun darfst und was auf keinen Fall. Danach üben wir mit den Löschern: Such dir zu jedem Feuer den passenden aus.",
		"Löscher: linke Maustaste gedrückt halten und auf die Glut zielen. Du hast 7 Minuten, falsche Löschmittel kosten Zeit."]]


func _build() -> void:
	# --- Küchenzeile an der Nordwand
	sign_text("PAUSENKÜCHE", Vector3(0, 2.75, -HZ + 0.03), S, 0.26, UiTheme.C_RED)
	place("deko_kuehlschrank", Vector3(-7.2, 0, -HZ), S, "wall_floor")
	_herd = place("moebel_herd", Vector3(-5.6, 0, -HZ), S, "wall_floor", "Herd ausschalten")
	_herd.interacted.connect(func(_p: Node) -> void: _herd_off())
	var topf := place("moebel_topf_oel", Vector3(-5.6, 0, -HZ + 0.35), S, "top", "", 1.0, _herd, false)
	f_fett = fire_on(topf, "F", "Topf mit brennendem Öl", 1.5, 0.04)
	var sp := place("moebel_spuele", Vector3(-3.6, 0, -HZ), S, "wall_floor", "Wasser holen")
	sp.interacted.connect(func(_p: Node) -> void:
		set_held("eimer")
		toast("Du füllst einen Eimer mit Wasser.", 3.0))
	# Arbeitsplatte mit Mikrowelle und Kaffeemaschine
	var korpus := solid_box(Vector3(3.0, 0.86, 0.6), Vector3(-1.05, 0.43, -HZ + 0.3), pixel_material("hell"))
	var platte := solid_box(Vector3(3.04, 0.05, 0.64), Vector3(-1.05, 0.885, -HZ + 0.32), pixel_material("holz_hell", 3.0))
	platte.set_meta("support_for", korpus)
	place("deko_mikrowelle", Vector3(-1.9, 0, -HZ + 0.3), S, "top", "", 1.0, platte, false)
	place("moebel_kaffeemaschine", Vector3(-0.4, 0, -HZ + 0.3), S, "top", "", 1.0, platte, false)
	place("moebel_haengeschrank", Vector3(-1.05, 1.95, -HZ), S, "wall", "", 1.0, null, false)
	place("moebel_wasserspender", Vector3(2.2, 0, -HZ), S, "wall_floor")
	place("moebel_pflanze", Vector3(HX - 0.6, 0, -5.3), S, "floor", "", 1.5)
	# --- Essbereich
	var t1 := place("moebel_esstisch", Vector3(-1.0, 0, -2.2), S)
	place("moebel_esstisch", Vector3(2.4, 0, -2.2), S)
	for cx in [-1.4, -0.6]:
		place("deko_stuhl_schlicht", Vector3(cx, 0, -1.4), N, "floor", "", 1.0, null, false)
	for cx in [2.0, 2.8]:
		place("deko_stuhl_schlicht", Vector3(cx, 0, -1.4), N, "floor", "", 1.0, null, false)
	make_pickup("deckel", Vector3(-1.2, 0, -2.2), S, 1.0, "top", t1)
	# --- Westwand: Löschdecke, Verbotsschild
	make_pickup("decke", Vector3(-HX, 1.3, -3.0), E, 2.2, "wall")
	sign_text("LÖSCHDECKE", Vector3(-HX + 0.03, 1.9, -3.0), E, 0.13, UiTheme.C_RED)
	place("schild_feuer_verboten", Vector3(-HX, 1.7, -0.6), E, "wall", "", 1.2, null, false)
	# Gemütliche Sitzecke und Fliesenspiegel, damit die Pausenküche bewohnt aussieht
	var tile := pixel_material("fliese", 4.0)
	var bs := solid_box(Vector3(8.6, 0.65, 0.03), Vector3(-3.7, 1.25, -HZ + 0.015), tile, false)
	bs.set_meta("audit_skip", true)
	place("deko_teppich", Vector3(5.6, 0, -4.4), S, "floor", "", 1.0, null, false)
	place("deko_sofa", Vector3(5.6, 0, -HZ), S, "wall_floor", "", 1.0, null, false)
	place("moebel_pflanze", Vector3(3.9, 0, -HZ + 0.55), S, "floor", "", 1.3, null, false)
	place("deko_bilderrahmen", Vector3(5.6, 1.75, -HZ), S, "wall", "", 1.0, null, false)
	place("deko_wanduhr", Vector3(-HX, 2.3, -3.0), E, "wall", "", 1.0, null, false)
	# --- Ostwand: Löscher-Wand mit Beschriftung
	var board := solid_box(Vector3(0.04, 1.9, 4.9), Vector3(HX - 0.02, 1.35, 0.0), pixel_material("hell"), false)
	board.set_meta("audit_skip", true)
	var rim := solid_box(Vector3(0.03, 0.32, 4.9), Vector3(HX - 0.04, 2.14, 0.0), pixel_material("rot"), false)
	rim.set_meta("audit_skip", true)
	sign_text("LÖSCHER-WAND", Vector3(HX - 0.06, 2.14, 0.0), W, 0.2, UiTheme.C_WHITE)
	var keys := ["wasser", "schaum", "co2", "abc", "fett"]
	var names := ["WASSER", "SCHAUM", "CO2", "PULVER", "FETT"]
	for i in keys.size():
		var z := -1.8 + i * 0.9
		make_pickup(keys[i], Vector3(HX - 0.04, 1.0, z), W, 1.35, "wall")
		sign_text(names[i], Vector3(HX - 0.07, 1.68, z), W, 0.12, Color("33363d"))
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
	var korb := place("moebel_papierkorb", Vector3(3.2, 0, 0.4), S)
	fire_on(korb, "A", "Papierkorb", 1.3, 0.05)
	var fass := place("moebel_metalltonne", Vector3(4.2, 0, 2.6), S)
	sign_text("BRENNBAR", Vector3(4.2, 0.42, 2.6 + 0.29), S, 0.12, UiTheme.C_YELLOW, 0.0, Color("1d1f23"))
	fire_on(fass, "B", "Fass mit Lösungsmittel", 1.4, 0.1)
	var desk := place("moebel_schreibtisch", Vector3(-1.5, 0, 3.0), S)
	var leiste := place("moebel_steckdosenleiste", Vector3(-1.3, 0, 3.0), S, "top", "", 1.3, desk, false)
	place("moebel_laptop", Vector3(-1.9, 0, 3.0), S, "top", "", 1.0, desk, false)
	fire_on(leiste, "E", "Brennende Steckdosenleiste", 1.2)
	audit_late("m4_phase2")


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
