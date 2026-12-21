extends MissionBase
## M7 Brandschutzhelfer (Werkstatt): Azubi Tim an vier Stationen einweisen und seine Fehler korrigieren.
## Dann brennt die Lötstation: Strom aus, Tim eine Aufgabe geben, gemeinsam löschen, auf Rückzündung achten.
## Zum Anfassen: den benutzten Löscher von der Wand nehmen und genau ansehen (Plombe, Druckanzeiger),
## den Not-Aus mit der Maus eindrücken und vor dem Löschen den Sicherungsstift ziehen.

const STATIONS := [
	{"pos": Vector3(6.7, 0, -2.6), "face": Vector3(1, 0, 0),
		"tim": "Der Löscher hier wurde letzte Woche kurz benutzt. Der ist ja noch halb voll, ich hab ihn einfach zurück an die Wand gehängt.",
		"q": "Was sagst du Tim?",
		"a": ["Passt schon, halb voll reicht", "Nicht zurückhängen: benutzte Löscher melden und neu füllen lassen", "Weg damit in den Müll, ohne Bescheid zu sagen"], "c": 1,
		"e": "Ein angebrauchter Löscher verliert Druck und reicht im Ernstfall vielleicht nur ein paar Sekunden. Immer melden und austauschen lassen.",
		"ok": "Okay, ich sag dem Hausmeister Bescheid!"},
	{"pos": Vector3(1.2, 0, -3.4), "face": Vector3(1, 0, 0), "via": Vector3(2.5, 0, -2.3),
		"tim": "Für die Übung an der Feuerwanne stell ich mich hier hin. Der Ventilator bläst mir zwar ins Gesicht, aber so sehe ich die Flammen gut.",
		"q": "Wo soll Tim beim Löschen stehen?",
		"a": ["Mit dem Wind im Rücken", "Mit dem Wind von vorn, dann sieht er besser", "Egal, Hauptsache ganz nah dran"], "c": 0,
		"e": "Mit dem Wind im Rücken treiben Rauch, Hitze und Löschmittel vom Löschenden weg und zum Feuer hin.",
		"ok": "Stimmt, dann weht mir der Rauch nicht ins Gesicht."},
	{"pos": Vector3(-2.2, 0, -3.3), "face": Vector3(0, 0, -1),
		"tim": "Angenommen, an der Maschine tropft brennendes Öl herunter. Dann lösche ich zuerst die Pfütze unten am Boden.",
		"q": "Wie löscht man einen Tropf- oder Fließbrand?",
		"a": ["Erst die Pfütze unten, dann oben", "Von oben nach unten: erst die Austrittsstelle, dann die Pfütze", "Nur die Pfütze, oben geht es von allein aus"], "c": 1,
		"e": "Solange es oben nachtropft, brennt unten immer neues Öl. Darum löscht man von oben nach unten.",
		"ok": "Logisch, sonst tropft ja ständig Nachschub herunter."},
	{"pos": Vector3(-5.0, 0, -0.1), "face": Vector3(0, 0, -1),
		"tim": "Und wenn hier auf der markierten Fläche alles brennt, fange ich hinten an. Da sind die Flammen am höchsten.",
		"q": "Wie löscht man einen Flächenbrand?",
		"a": ["Von hinten nach vorn", "Von vorn nach hinten", "Immer in der Mitte anfangen"], "c": 1,
		"e": "Von vorn nach hinten: So arbeitet man sich vor und hat nie Flammen zwischen sich und dem Rückweg.",
		"ok": "Verstanden: vorn anfangen und mich vorarbeiten."},
]

var phase: int = 1
var _station: int = 0
var _all_correct: bool = true
var _tim_first_try: bool = true
var _tim_busy: bool = false
var _tim_tasked: bool = false
var _power_on: bool = true
var _rekindled: bool = false
var _tim: Interactable
var _tim_mark: QuestMarker
var _notaus: Interactable
var _used_ext: Interactable      # benutzter Löscher, den Tim zurückgehängt hat
var _used_floor: Interactable    # derselbe Löscher, nach der Prüfung am Boden abgestellt
var _used_mark: QuestMarker
var _pins: Dictionary = {}       # Löscher, an denen der Sicherungsstift schon gezogen ist
var _loet_bank: Interactable
var _korb: Interactable
var f_loet: Dictionary
var f_korb: Dictionary
var f_re: Dictionary
const HINTS_FIRE := ["Der rote Not-Aus hängt an der linken Wand, ein Stück vor der Lötstation. Drück E und drück ihn mit der Maus kräftig ein.",
	"Tim wartet in der Werkstatt. Sprich ihn an und gib ihm eine Aufgabe, bei der er sicher mithilft.",
	"Elektrobrand: Nimm den CO2-Löscher von der Löscher-Wand rechts, zieh den Sicherungsstift und ziel auf die Glut unten.",
	"Der Papierkorb steht neben der Lötstation. Am besten löscht ihn Tim mit dem Wasserlöscher, während du die Lötstation machst."]


func _setup() -> void:
	index = 6
	title = "Brandschutzhelfer"
	time_limit = 420.0
	HX = 8.0
	HZ = 5.5
	floor_kind = "beton"


func _intro() -> Array:
	return ["Frau Funke", ["Herzlichen Glückwunsch, %s: Ab heute bist du offiziell für den Brandschutz mit zuständig!" % Game.player_name,
		"Das heißt: Kleine Brände darfst du löschen, du hilfst, wenn alle raus müssen, und du gibst dein Wissen weiter.",
		"Das ist Tim, unser neuer Azubi. Geh mit ihm die vier Stationen durch. Er hat ein paar falsche Ideen im Kopf, also hilf ihm!",
		"Sprich ihn mit E an. Er wartet schon an der Löscher-Wand."]]


func _build() -> void:
	sign_plate("WERKSTATT · HAUSTECHNIK", Vector3(-0.2, 2.78, -HZ), S, 0.24, "header")
	# --- Station 1: Löscher-Wand (Ostwand)
	sign_plate("1", Vector3(HX, 2.6, -2.6), W, 0.3, "number")
	place("schild_loescher", Vector3(HX, 1.75, -2.9), W, "wall", "", 1.1, null, false)
	for p: Array in [["wasser", -3.6], ["co2", -2.9], ["abc", -2.2]]:
		make_pickup(str(p[0]), Vector3(HX, 0.9, float(p[1])), W, 1.2, "wall")
	# Den benutzten Löscher hat Tim schon zurückgehängt. Nach der Prüfung steht er am Boden (zum Befüllen).
	_used_ext = place("item_feuerloescher_abc", Vector3(HX, 0.9, -1.5), W, "wall", "", 1.2)
	_used_ext.interacted.connect(func(_p: Node) -> void: _inspect_used())
	_used_floor = place("item_feuerloescher_abc", Vector3(HX - 0.45, 0, -1.4), W, "floor", "", 1.2, null, false)
	_used_floor.visible = false
	# --- Station 2: Feuerwanne mit Ventilator (Wind von Osten)
	sign_plate("2", Vector3(2.5, 2.6, -HZ), S, 0.3, "number")
	var wanne := solid_box(Vector3(1.0, 0.16, 0.7), Vector3(2.5, 0.08, -3.4), pixel_material("metall", 3.0))
	wanne.set_meta("audit_skip", true)
	for k in 2:
		var fl := PixelFire.flame(0.55 - k * 0.12)
		fl.position = Vector3(2.4 + k * 0.25, 0.16, -3.4 + k * 0.1)
		add_child(fl)
	omni(Vector3(2.5, 0.8, -3.4), 0.9, 4.0, Color("ff8a2a"))
	place("moebel_ventilator_stand", Vector3(4.1, 0, -3.4), W)
	sign_text("ÜBUNG", Vector3(2.5, 0.35, -3.05), S, 0.11, UiTheme.C_WHITE, 0.0, Color("1d1f23"))
	# --- Station 3: Maschine mit Tropfstelle
	sign_plate("3", Vector3(-2.2, 2.6, -HZ), S, 0.3, "number")
	place("moebel_werkbank", Vector3(-2.2, 0, -HZ), S, "wall_floor")
	place("moebel_rollwagen", Vector3(-0.6, 0, -4.4), S)
	var pfuetze := solid_box(Vector3(0.6, 0.01, 0.45), Vector3(-2.2, 0.005, -4.35), pixel_material("dunkel"), false)
	pfuetze.set_meta("audit_skip", true)
	place("schild_warnung_feuergefahr", Vector3(-2.2, 1.6, -HZ), S, "wall", "", 1.2, null, false)
	# --- Station 4: markierte Fläche
	sign_plate("4", Vector3(-5.0, 2.6, -HZ), S, 0.3, "number")
	var tape := pixel_material("rot")
	for t: Array in [[Vector3(2.0, 0.012, 0.06), Vector3(-5.0, 0.006, -2.6)], [Vector3(2.0, 0.012, 0.06), Vector3(-5.0, 0.006, -1.0)],
			[Vector3(0.06, 0.012, 1.6), Vector3(-6.0, 0.006, -1.8)], [Vector3(0.06, 0.012, 1.6), Vector3(-4.0, 0.006, -1.8)]]:
		var tb := solid_box(t[0], t[1], tape, false)
		tb.set_meta("audit_skip", true)
	place("moebel_werkzeugwand", Vector3(-5.6, 1.75, -HZ), S, "wall", "", 1.0, null, false)
	# --- Lötstation an der Westwand (Phase 2)
	_loet_bank = place("moebel_werkbank", Vector3(-HX, 0, 2.7), E, "wall_floor")
	place("moebel_loetkolben", Vector3(-HX + 0.35, 0, 2.5), E, "top", "", 1.4, _loet_bank, false)
	place("moebel_steckdosenleiste", Vector3(-HX + 0.3, 0, 3.1), E, "top", "", 1.2, _loet_bank, false)
	place("schild_warnung_elektrisch", Vector3(-HX, 1.7, 2.7), E, "wall", "", 1.2, null, false)
	sign_plate("LÖTSTATION", Vector3(-HX, 2.2, 2.7), E, 0.13, "room")
	_korb = place("moebel_papierkorb", Vector3(-HX + 0.45, 0, 4.1), E, "floor", "", 1.2)
	# Not-Aus neben der Lötstation
	var np := solid_box(Vector3(0.04, 0.34, 0.34), Vector3(-HX + 0.02, 1.4, 0.9), pixel_material("wand_gelb"), false)
	np.set_meta("audit_skip", true)
	_notaus = solid_box(Vector3(0.12, 0.18, 0.18), Vector3(-HX + 0.1, 1.4, 0.9), pixel_material("rot"), true) as Interactable
	_notaus.remove_meta("solid")
	_notaus.prompt_text = "Not-Aus ansehen"
	_notaus.set_meta("x0", _notaus.position.x)
	_notaus.interacted.connect(func(_p: Node) -> void: _press_notaus())
	sign_plate("NOT-AUS", Vector3(-HX, 1.78, 0.9), E, 0.12, "fire")
	# --- Ausstattung Süd
	var wb := place("moebel_werkbank", Vector3(4.6, 0, HZ), N, "wall_floor")
	place("moebel_werkzeugwand", Vector3(4.6, 1.75, HZ), N, "wall", "", 1.0, null, false)
	place("moebel_laptop", Vector3(4.3, 0, HZ - 0.35), N, "top", "", 1.0, wb, false)
	place("moebel_regal", Vector3(HX, 0, 2.6), W, "wall_floor")
	place("moebel_metalltonne", Vector3(6.9, 0, 4.7), S)
	fill_shelf(place("moebel_lagerregal", Vector3(-4.4, 0, HZ), N, "wall_floor"), 71)
	var pal := place("moebel_palette", Vector3(2.0, 0, 3.6), S)
	place("moebel_kartons_stapel", Vector3(2.0, 0, 3.6), S, "top", "", 1.0, pal)
	place("moebel_erste_hilfe_kasten", Vector3(-3.0, 1.5, HZ), N, "wall", "", 1.0, null, false)
	# --- Tim
	var st: Dictionary = STATIONS[0]
	_tim = place("figur_azubi", st["pos"], st["face"], "floor", "Mit Tim sprechen")
	_tim.interacted.connect(func(_p: Node) -> void: _talk_tim())
	_tim_mark = QuestMarker.attach(_tim)
	set_tasks(["Tim einweisen: 0 von 4 Stationen"])
	_station_hint()


# ---------------------------------------------------------------- Tim
func _walk_tim(to: Vector3, face: Vector3, then: Callable = Callable()) -> void:
	_tim_busy = true
	_tim_mark.visible = false
	var from := _tim.global_position
	var d := Vector3(to.x - from.x, 0, to.z - from.z)
	if d.length() > 0.05:
		_tim.rotation.y = yaw_for(d.normalized())
	var tw := create_tween()
	tw.tween_property(_tim, "global_position", Vector3(to.x, from.y, to.z), maxf(d.length() / 1.8, 0.2))
	tw.tween_callback(func() -> void:
		_tim.rotation.y = yaw_for(face)
		_tim_busy = false
		_tim_mark.visible = true
		if then.is_valid():
			then.call())


func _talk_tim() -> void:
	if _tim_busy or finished:
		return
	if phase == 1:
		_station_talk()
	elif phase == 2 and not _tim_tasked:
		_task_tim()
	else:
		say("Tim", ["Ich bin bereit. Sag Bescheid, wenn du noch etwas brauchst!"])


func _station_talk() -> void:
	var st: Dictionary = STATIONS[_station]
	if _station == 0:
		# Station 1: Erst den Löscher selbst von der Wand nehmen und genau ansehen
		if _used_ext.prompt_text != "":
			say("Löschi", ["Schau dir den Löscher erst genau an: Er hängt neben den anderen an der Wand. Drück E daran."])
			return
		say("Tim", [str(st["tim"])], func() -> void:
			say("Löschi", ["Moment! Nimm den Löscher, den Tim zurückgehängt hat, von der Wand und schau ihn dir genau an. Drück E daran."], func() -> void:
				_used_ext.prompt_text = "Benutzten Löscher von der Wand nehmen"
				_tim_mark.visible = false
				_used_mark = QuestMarker.attach(_used_ext, 0.2)))
		return
	say("Tim", [str(st["tim"])], func() -> void:
		choose(str(st["q"]), "", st["a"] as Array, _station_answer))


func _station_answer(a: int) -> void:
	var st: Dictionary = STATIONS[_station]
	var ok := a == int(st["c"])
	if ok:
		Sfx.play("success", 1.0, -4.0)
		say("Tim", [str(st["ok"])], _next_station)
	else:
		_all_correct = false
		strikes += 1
		time_left = maxf(time_left - 10.0, 1.0)
		Sfx.play("ui_error")
		say("Löschi", ["Das stimmt so nicht. %s" % st["e"], "Erklär es Tim richtig. Zeitstrafe: 10 Sekunden."], _next_station)


## Station 1: Den benutzten Löscher in die Hand nehmen. Plombe ab, Zeiger im Roten: Der muss neu befüllt werden.
func _inspect_used() -> void:
	if phase != 1 or _station != 0 or _used_ext.prompt_text == "":
		return
	_used_ext.prompt_text = ""
	if _used_mark:
		_used_mark.queue_free()
		_used_mark = null
	_used_ext.visible = false
	_used_ext.collision_layer = 0
	var st: Dictionary = STATIONS[0]
	inspect("item_feuerloescher_abc", "Der benutzte Löscher", "Tim: \"Der ist ja noch halb voll.\" Dreh den Löscher und klick die Lupen an. " + str(st["q"]),
		[{"pos": Vector3(0, 0.85, -1), "label": "Sicherungsstift", "text": "Die Plombe ist abgerissen und der Sicherungsstift fehlt. Der Löscher wurde benutzt."},
		 {"pos": Vector3(0.45, 0.62, -1), "label": "Druckanzeiger", "text": "Der Zeiger steht im roten Bereich. Es ist kaum noch Druck drin."},
		 {"pos": Vector3(0, 0.0, -1), "label": "Prüfplakette", "text": "Nächste Prüfung: 11/2027. Die Plakette sagt aber nichts darüber, ob er schon benutzt wurde."}],
		st["a"] as Array, func(a: int) -> void:
			# Der Löscher kommt nicht zurück an die Wand: Er wird zum Befüllen am Boden abgestellt
			_used_floor.visible = true
			_tim_mark.visible = true
			_station_answer(a), true)


func _station_hint() -> void:
	set_hints([["Tim steht an der Löscher-Wand rechts. Sprich ihn mit E an. Dann nimm den benutzten Löscher von der Wand und schau dir die Lupen an.",
		"Tim steht jetzt an der Feuerwanne mit dem Ventilator. Sprich ihn an. Überleg: Woher kommt der Wind, und wohin soll der Rauch ziehen?",
		"Tim steht an der Maschine an der hinteren Wand. Sprich ihn an. Denk daran: Von oben tropft immer Nachschub.",
		"Tim steht an der rot markierten Fläche hinten links. Sprich ihn an. Wo kommt man sicher wieder raus?",
		"Gleich geschafft!"][mini(_station, 4)]])


func _next_station() -> void:
	_station += 1
	rename_task(0, "Tim einweisen: %d von 4 Stationen" % _station)
	_station_hint()
	if _station >= STATIONS.size():
		task_done(0)
		_walk_tim(Vector3(-4.6, 0, 2.2), W, _start_fire)
		return
	var st: Dictionary = STATIONS[_station]
	if st.has("via"):
		# Umweg um Feuerwanne und Ventilator herum
		_walk_tim(st["via"], st["face"], func() -> void:
			_tim_mark.visible = false
			_walk_tim(st["pos"], st["face"]))
	else:
		_walk_tim(st["pos"], st["face"])


# ---------------------------------------------------------------- Phase 2: echter Brand
func _start_fire() -> void:
	phase = 2
	_tim_mark.visible = false
	say("Tim", ["Super, danke für die Einweisung! Ich glaub, ich hab ... Moment. Riechst du das?"], func() -> void:
		Sfx.play("smoke_detector")
		flash(Color(1.0, 0.5, 0.0))
		var kolben := models_named("moebel_loetkolben")[0]
		f_loet = fire_on(kolben, "E", "Lötstation (Strom an!)", 1.1)
		f_korb = fire_on(_korb, "A", "Papierkorb", 1.1, 0.05)
		smoke_cloud(Vector3(-HX + 0.8, 2.6, 3.2), 1.6)
		set_tasks(["Strom abschalten (Not-Aus)", "Tim eine Aufgabe geben", "Lötstation löschen", "Papierkorb löschen"])
		set_hints(HINTS_FIRE)
		_notaus.prompt_text = "Not-Aus drücken"
		_tim.prompt_text = "Tim eine Aufgabe geben"
		_tim_mark.visible = true
		audit_late("m7_fire")
		say("Tim", ["Die Lötstation brennt! Und der Papierkorb daneben auch!"], func() -> void:
			say("Löschi", ["Jetzt bist du dran, Brandschutzhelfer! Erst den Strom weg, dann löschen. Und Tim kann dir helfen.",
				"Denk dran: Bevor ein Löscher spritzt, ziehst du den Sicherungsstift."])))


func _press_notaus() -> void:
	if phase != 2:
		say("Löschi", ["Der Not-Aus schaltet den Strom in der ganzen Werkstatt ab. Nur im Notfall drücken!"])
		return
	if not _power_on or _drag_apply.is_valid():
		return
	# Den Pilzknopf mit der Maus kräftig eindrücken
	var x0: float = _notaus.get_meta("x0")
	drag("Not-Aus kräftig eindrücken", Vector2.DOWN, func(t: float) -> void:
		_notaus.position.x = x0 - 0.06 * t, _notaus_pressed, 180.0)


func _notaus_pressed() -> void:
	if not _power_on:
		return
	_power_on = false
	_notaus.prompt_text = ""
	Sfx.play("ui_confirm")
	flash(Color(0.1, 0.1, 0.2))
	task_done(0)
	if not f_loet.get("out", true):
		f_loet["title"] = "Lötstation"
		(f_loet["body"] as Interactable).prompt_text = "Brand (Lötstation)"
	toast("Der Strom ist aus.", 2.5)


func _task_tim() -> void:
	choose("Was soll Tim tun?", "", ["Nimm den Wasserlöscher und lösch den Papierkorb", "Hol einen Eimer Wasser für die Lötstation", "Geh einfach raus und warte draußen"], func(a: int) -> void:
		if a == 0:
			_tim_tasked = true
			_tim.prompt_text = ""
			_tim_mark.visible = false
			task_done(1)
			say("Tim", ["Mach ich!"])
			_walk_tim(Vector3(HX - 1.0, 0, -3.6), E, func() -> void:
				_tim_mark.visible = false
				_walk_tim(Vector3(-HX + 1.7, 0, 4.1), W, func() -> void:
					_tim_mark.visible = false
					if not f_korb["out"]:
						Sfx.play("spray")
						extinguish(f_korb)))
		else:
			_tim_first_try = false
			if a == 1:
				penalty(10, "Wasser auf eine Elektro-Lötstation? Lebensgefahr! Wasser leitet Strom. Gib Tim eine sinnvolle Aufgabe.")
			else:
				penalty(10, "Zu zweit löscht man besser: Mehrere Löscher gleichzeitig sind viel wirksamer als nacheinander."))


func _on_fire_interact(fire: Dictionary) -> void:
	if fire == f_loet and _power_on:
		penalty(10, "Stopp! Erst den Strom abschalten. Der rote Not-Aus ist an der Wand neben der Lötstation.", fire)
		return
	if HeldTool.is_spray(held) and not _pins.has(held):
		# Erst den Sicherungsstift ziehen, dann spritzt der Löscher
		if not _drag_apply.is_valid():
			_pull_pin.call_deferred(fire)
		return
	try_extinguish(fire)


func _pull_pin(fire: Dictionary) -> void:
	if _drag_apply.is_valid() or held == "" or _pins.has(held):
		return
	var key := held
	toast("Erst den Sicherungsstift ziehen, sonst spritzt der Löscher nicht!", 3.0)
	drag("Sicherungsstift ziehen", Vector2.RIGHT, func(_t: float) -> void: pass, func() -> void:
		_pins[key] = true
		Sfx.play("ui_click", 1.2)
		if OS.get_environment("LNA_DEBUG") != "":
			try_extinguish(fire)
		else:
			toast("Stift ist raus! Jetzt linke Maustaste halten und auf die Glut zielen.", 3.0), 200.0)


func _on_fire_out(fire: Dictionary) -> void:
	if fire == f_loet:
		task_done(2)
	elif fire == f_korb:
		task_done(3)
		if not _tim_tasked:
			_tim_tasked = true
			_tim.prompt_text = ""
			_tim_mark.visible = false
			task_done(1)
	elif fire == f_re:
		_final_question()
		return
	if f_loet.get("out", false) and f_korb.get("out", false) and not _rekindled:
		_rekindled = true
		await get_tree().create_timer(3.0).timeout
		Sfx.play("fail", 1.0, -8.0)
		f_re = fire_on(_korb, "A", "Glutnest im Papierkorb", 0.8, 0.05)
		set_tasks(["Strom abschalten (Not-Aus)", "Tim eine Aufgabe geben", "Lötstation löschen", "Papierkorb löschen", "Glutnest löschen"])
		set_hints(HINTS_FIRE + ["Im Papierkorb neben der Lötstation glüht es wieder. Lösch ihn noch einmal, zum Beispiel mit dem ABC-Löscher."])
		for i in 4:
			task_done(i)
		say("Tim", ["Da! Im Papierkorb qualmt es schon wieder!"], func() -> void:
			say("Löschi", ["Eine Rückzündung! Deshalb beobachtet man die Brandstelle nach dem Löschen immer noch eine Weile."]))


func _final_question() -> void:
	task_done(4)
	choose("Alles aus. Und jetzt?", "Zwei Löscher sind angebraucht. Was passiert mit ihnen?",
		["Zurück an die Wand hängen, die sind ja noch nicht leer", "Dem Hausmeister melden, damit sie neu gefüllt werden", "In den Müll werfen"], func(a: int) -> void:
			if a != 1:
				strikes += 1
				Sfx.play("ui_error")
			if _all_correct and _tim_first_try and a == 1:
				earn("ausbilder")
			var lines := ["Du hast Tim richtig eingewiesen und mit ihm zusammen gelöscht: Strom aus, Aufgaben verteilt, auf Rückzündung geachtet.",
				"Merke: Mit dem Wind löschen, von vorn nach hinten, von oben nach unten, mehrere Löscher gleichzeitig."]
			if a != 1:
				lines.insert(1, "Benutzte Löscher werden immer gemeldet und neu befüllt, nie einfach zurückgehängt.")
			finish(true, "Mission 7 bestanden", lines))


func _debug_auto() -> void:
	for i in STATIONS.size():
		while _tim_busy or _busy > 0 or hud.is_dialog_open():
			await get_tree().create_timer(0.1).timeout
		_dbg_answer = int(STATIONS[i]["c"])
		_talk_tim()
		await get_tree().create_timer(0.4).timeout
		if i == 0:
			while _used_ext.prompt_text == "" or hud.is_dialog_open():
				await get_tree().create_timer(0.1).timeout
			_inspect_used()
			await get_tree().create_timer(0.4).timeout
			print("M7 used_ext inspected floor_visible=%s station=%d" % [_used_floor.visible, _station])
	while phase != 2 or f_loet.is_empty():
		await get_tree().create_timer(0.2).timeout
	while _busy > 0 or hud.is_dialog_open():
		await get_tree().create_timer(0.1).timeout
	_press_notaus()
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
	print("M7 notaus power_on=%s" % _power_on)
	_dbg_answer = 0
	_talk_tim()
	await get_tree().create_timer(0.5).timeout
	set_held("co2")
	_on_fire_interact(f_loet)
	await get_tree().create_timer(0.2).timeout
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
	print("M7 pin co2=%s loet_out=%s" % [_pins.has("co2"), f_loet["out"]])
	while f_re.is_empty():
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.5).timeout
	set_held("abc")
	_dbg_answer = 1
	_on_fire_interact(f_re)
	await get_tree().create_timer(0.2).timeout
	while _drag_apply.is_valid():
		await get_tree().create_timer(0.1).timeout
