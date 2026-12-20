extends MissionBase
## M3 Akku-Alarm (Retourenlager): Retouren prüfen, beschädigte Akkus in die Quarantänebox. Dann brennt ein übersehener Akku.

const RETOUREN := [
	{"m": "item_akku", "d": "Ein Akku-Pack aus einer Retoure. Das Gehäuse ist unbeschädigt, er ist nicht warm und riecht nach nichts.", "bad": false,
		"e": "Unauffällig. Er darf ins normale Regal."},
	{"m": "item_akku_geblaeht", "d": "Ein Akku-Pack. Das Gehäuse ist deutlich aufgebläht, wie ein kleines Kissen.", "bad": true,
		"e": "Ein aufgeblähter Akku hat im Inneren Gas gebildet. Er kann jederzeit in Brand geraten und gehört sofort in die Quarantänebox."},
	{"m": "item_powerbank", "d": "Eine Powerbank. Alles sieht normal aus, sie ist kühl und das Gehäuse ist unbeschädigt.", "bad": false,
		"e": "Unauffällig. Sie darf ins Regal."},
	{"m": "item_akku_beschaedigt", "d": "Ein Akku. Das Gehäuse ist eingedrückt, an den Kontakten sind schwarze Spuren und es riecht süßlich.", "bad": true,
		"e": "Mechanisch beschädigte Akkus können Kurzschlüsse bekommen. Quarantänebox!"},
	{"m": "item_powerbank_geblaeht", "d": "Eine Powerbank. Sie wackelt auf dem Tisch, weil sie sich nach außen wölbt.", "bad": true,
		"e": "Wölbt sich das Gehäuse, ist der Akku defekt. Quarantänebox!"},
	{"m": "item_ladegeraet", "d": "Ein Ladegerät mit Prüfzeichen. Kabel und Stecker sind heil.", "bad": false,
		"e": "Unauffällig. Es darf ins Regal."},
]

var phase: int = 1
var checked: int = 0
var _shown: Node3D
var _table_y: float = 0.94
var f_fire: Dictionary
var _fire_t: float = 0.0
var _alarm_on: bool = false
var _warned: bool = false
var _alarm_snd: AudioStreamPlayer
var _melder: Interactable
var _kollegin: Interactable
var _red: OmniLight3D


func _setup() -> void:
	index = 2
	title = "Akku-Alarm"
	time_limit = 480.0
	HX = 8.0
	HZ = 6.0
	floor_kind = "beton"


func _intro() -> Array:
	return ["Frau Funke", ["Willkommen im Retourenlager, %s." % Game.player_name,
		"Hier kommen täglich Pakete zurück, auch mit Akkus und Powerbanks. Du prüfst sie am Prüftisch.",
		"Beschädigte Akkus gehören in die Quarantänebox, intakte ins Regal. Achte auf aufgeblähte Gehäuse, Dellen, Wärme und Geruch.",
		"Und noch etwas: Bleib wachsam. Wenn etwas passiert, zählt jede Sekunde."]]


func _build() -> void:
	prop("moebel_lagerregal", Vector3(-7.4, 0, -1.0), E, true)
	prop("moebel_lagerregal", Vector3(-7.4, 0, 1.5), E, true)
	prop("moebel_lagerregal", Vector3(7.4, 0, 1.0), W, true)
	prop("moebel_palette", Vector3(-5.0, 0, 3.0), S, true)
	prop("moebel_kartons_stapel", Vector3(-5.0, 0.15, 3.0), S, true)
	prop("moebel_rollwagen", Vector3(-2.5, 0, 3.5), S, true)
	prop("deko_hubwagen", Vector3(3.0, 0, 3.8), N, true)
	prop("deko_foerderband", Vector3(1.0, 0, -4.8), S, true)
	prop("moebel_kartons_stapel", Vector3(5.0, 0, -4.4), S, true)
	prop("moebel_kartons_stapel", Vector3(6.0, 0, -4.4), S, true)
	prop("moebel_lagerregal", Vector3(-1.5, 0, -5.0), S, true)
	prop("schild_warnung_akku", Vector3(-HX + 0.05, 1.7, -3.5), E, false)
	prop("schild_rauchen_verboten", Vector3(HX - 0.05, 1.7, -2.0), W, false)
	prop("schild_fluchtweg_pfeil", Vector3(2.0, 2.4, HZ - 0.12), N, false)
	label3d("RETOURENLAGER", Vector3(0, 2.7, -HZ + 0.1), S, 0.014, 56, UiTheme.C_YELLOW)
	# Prüftisch und Quarantänebox
	var tisch := prop("moebel_werkbank", Vector3(-3.5, 0, -4.4), S, true)
	tisch.prompt_text = "Nächste Retoure prüfen"
	tisch.interacted.connect(func(_p: Node) -> void: _next_item())
	prop("moebel_laptop", Vector3(-4.3, _table_y, -4.4), S, false)
	var qbox := prop("moebel_akku_quarantaenebox", Vector3(-6.2, 0, -4.2), S, true, "Quarantänebox ansehen")
	qbox.interacted.connect(func(_p: Node) -> void:
		say("Löschi", ["Die Quarantänebox ist feuerhemmend und mit Sand gefüllt. Beschädigte Akkus kommen hier hinein und bleiben, bis sie sicher entsorgt werden."]))
	var regal := prop("moebel_lagerregal", Vector3(3.2, 0, -5.0), S, true, "Retourenregal ansehen")
	regal.interacted.connect(func(_p: Node) -> void:
		say("Löschi", ["Das Retourenregal. Hier lagern geprüfte, intakte Rücksendungen."]))
	# Druckknopfmelder, Sirene
	_melder = prop("moebel_druckknopfmelder", Vector3(HX - 0.06, 1.3, 3.5), W, true, "")
	prop("moebel_alarmsirene", Vector3(HX - 0.1, 2.5, 3.5), W, false)
	_melder.interacted.connect(func(_p: Node) -> void: _pull_alarm())
	# Kollegin am Scanner
	_kollegin = prop("figur_kollegin", Vector3(1.5, 0, 0.5), W, true, "")
	_kollegin.interacted.connect(func(_p: Node) -> void: _warn())
	prop("moebel_erste_hilfe_kasten", Vector3(-HX + 0.1, 1.2, 4.0), E, false)
	set_tasks(["Retouren prüfen: 0 von %d" % RETOUREN.size()])


func _show_item(model: String) -> void:
	if _shown:
		_shown.queue_free()
	_shown = load_model(model)
	_shown.scale = Vector3.ONE * 3.0
	_shown.position = Vector3(-3.5, _table_y + 0.02, -4.4)
	add_child(_shown)


func _next_item() -> void:
	if phase != 1 or checked >= RETOUREN.size():
		return
	var it: Dictionary = RETOUREN[checked]
	_show_item(str(it["m"]))
	choose("Retoure %d von %d" % [checked + 1, RETOUREN.size()], str(it["d"]), ["Ins Regal: in Ordnung", "In die Quarantänebox"], func(a: int) -> void:
		var bad: bool = it["bad"]
		var correct := (a == 1) == bad
		checked += 1
		rename_task(0, "Retouren prüfen: %d von %d" % [checked, RETOUREN.size()])
		var after := func() -> void:
			if checked >= RETOUREN.size():
				_start_fire()
		if correct:
			Sfx.play("success", 1.0, -4.0)
			say("Löschi", ["Richtig! %s" % it["e"]], after)
		elif bad:
			strikes += 1
			time_left -= 10.0
			Sfx.play("fail")
			say("Löschi", ["Vorsicht! Das war ein Fehler. %s" % it["e"], "Der Akku liegt jetzt im normalen Regal. Zeitstrafe: 10 Sekunden."], after)
		else:
			strikes += 1
			time_left -= 10.0
			Sfx.play("ui_error")
			say("Löschi", ["Das war unnötig vorsichtig. %s" % it["e"], "Die Quarantänebox ist nur für beschädigte Akkus. Zeitstrafe: 10 Sekunden."], after))


func _start_fire() -> void:
	phase = 2
	if strikes == 0:
		earn("akku_profi")
	task_done(0)
	if _shown:
		_shown.queue_free()
	say("Frau Funke", ["Alle Retouren sind geprüft. Gut gemacht, %s!" % Game.player_name, "Moment ..."], func() -> void:
		Sfx.play("smoke_detector")
		flash(Color(1.0, 0.5, 0.0))
		f_fire = spawn_fire(Vector3(5.0, 0.8, -4.4), "L", "Akkubrand", 1.0)
		_red = omni(Vector3(0, 2.8, 0), 0.0, 14.0, Color("ff2020"))
		for k in 3:
			var cloud := load_model("bau_rauch_wolke")
			cloud.position = Vector3(5.0 + k * 0.3, 1.6 + k * 0.5, -4.2)
			cloud.scale = Vector3.ONE * (1.6 + k * 0.5)
			add_child(cloud)
		set_tasks(["Alarm auslösen (roter Knopf)", "Kollegin warnen", "Halle verlassen und 112 rufen"])
		_melder.prompt_text = "Alarm auslösen"
		_kollegin.prompt_text = "Kollegin warnen"
		_exit_hook = _exit_attempt
		exit_leaf.prompt_text = "Halle verlassen"
		say("Löschi", ["Ein Akku im Regal raucht und brennt! Das war ein übersehener Akku.", "Versuch nicht, den Brand allein zu löschen. Löse Alarm aus, warne deine Kollegin und verlasse die Halle."]))


func _on_fire_interact(_fire: Dictionary) -> void:
	say("Löschi", ["Ein Akkubrand ist gefährlich: Stichflammen, giftiger Rauch und er kann immer wieder aufflammen.",
		"Löschversuche allein sind riskant. Erst Alarm auslösen, andere warnen und in Sicherheit bringen!"])


func _tick(delta: float) -> void:
	if phase != 2 or f_fire.is_empty():
		return
	_fire_t += delta
	var k := 1.0 + minf(_fire_t / 40.0, 1.5)
	(f_fire["root"] as Node3D).scale = Vector3.ONE * k
	if _alarm_on:
		_red.light_energy = 1.2 + sin(_t * 8.0)
	if _fire_t > 60.0 and not (_alarm_on and _warned):
		finish(false, "Das Feuer breitet sich aus", ["Du hast zu lange gewartet. Bei einem Brand zählt jede Minute.", "Merke: Zuerst Alarm auslösen und Menschen warnen, dann in Sicherheit bringen."])


func _pull_alarm() -> void:
	if phase != 2 or _alarm_on:
		return
	_alarm_on = true
	_melder.prompt_text = ""
	_alarm_snd = Sfx.loop("alarm_loop", -8.0)
	task_done(0)
	toast("Alarm ausgelöst!", 3.0)


func _warn() -> void:
	if phase != 2 or _warned:
		return
	_warned = true
	_kollegin.prompt_text = ""
	task_done(1)
	say("Kollegin", ["Was? Ein Brand?! Ich bin schon weg. Komm mit nach draußen!"], func() -> void:
		var tw := create_tween()
		tw.tween_property(_kollegin, "global_position", Vector3(0, 0, HZ - 1.0), 2.0)
		tw.tween_property(_kollegin, "global_position", Vector3(0, 0, HZ + 3.0), 1.5))


func _exit_attempt() -> void:
	if not _alarm_on or not _warned:
		say("Löschi", ["Halt, noch nicht! Löse zuerst den Alarm aus und warne deine Kollegin. Erst dann bringst du dich in Sicherheit."])
		return
	_exit_hook = Callable()
	if _alarm_snd:
		_alarm_snd.stop()
	var qs := [
		{"q": "Notruf 112. Die Leitstelle fragt: WO brennt es?", "a": ["Irgendwo in der Stadt", "BrandNeu Versand GmbH, Retourenlager, Halle 2", "Beim Kunden"], "c": 1, "e": "Genauer Ort zuerst: Firma, Straße, Gebäude."},
		{"q": "WAS ist passiert?", "a": ["Ein Akku brennt im Regal, es raucht stark", "Es ist warm hier", "Ich glaube, da ist etwas"], "c": 0, "e": "Kurz und klar sagen, was brennt."},
		{"q": "Wie verhältst du dich nach der Meldung?", "a": ["Sofort auflegen", "Zurück in die Halle gehen und nachsehen", "Warten auf Rückfragen der Leitstelle"], "c": 2, "e": "Immer auf Rückfragen warten, die Leitstelle beendet das Gespräch."},
	]
	say("Löschi", ["Ihr seid draußen. Jetzt der Notruf an die 112!"], func() -> void:
		run_quiz(qs, func(right: int, total: int) -> void:
			task_done(2)
			strikes += total - right
			finish(true, "Mission 3 bestanden", ["Du hast beschädigte Akkus aussortiert und im Ernstfall richtig reagiert: Alarm, warnen, raus, Notruf.",
				"Notruf-Fragen richtig: %d von %d." % [right, total],
				"Merke: Akkus mit Beulen, Wärme oder Geruch kommen in die Quarantänebox, nie ins normale Regal."])))


func _debug_auto() -> void:
	for i in RETOUREN.size():
		_next_item()
		while _busy > 0 or hud.is_dialog_open():
			await get_tree().create_timer(0.1).timeout
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(1.0).timeout
	while hud.is_dialog_open() or _busy > 0:
		await get_tree().create_timer(0.1).timeout
	_pull_alarm()
	_warn()
	await get_tree().create_timer(0.5).timeout
	_exit_attempt()
