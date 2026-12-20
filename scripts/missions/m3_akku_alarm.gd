extends MissionBase
## M3 Akku-Alarm (Retourenlager): Retouren prüfen, beschädigte Akkus in die Quarantänebox. Dann brennt ein übersehener Akku.

## g = Gehäuse, t = Temperatur in °C, r = Geruch, k = Kontakte (ok = unauffällig)
const RETOUREN := [
	{"g": "unbeschädigt", "t": 21, "r": "nichts", "k": "sauber", "m": "item_akku", "d": "Ein Akku-Pack aus einer Retoure. Das Gehäuse ist unbeschädigt, er ist nicht warm und riecht nach nichts.", "bad": false,
		"e": "Unauffällig. Er darf ins normale Regal."},
	{"g": "AUFGEBLÄHT", "t": 29, "r": "nichts", "k": "sauber", "m": "item_akku_geblaeht", "d": "Ein Akku-Pack. Das Gehäuse ist deutlich aufgebläht, wie ein kleines Kissen.", "bad": true,
		"e": "Ein aufgeblähter Akku hat im Inneren Gas gebildet. Er kann jederzeit in Brand geraten und gehört sofort in die Quarantänebox."},
	{"g": "unbeschädigt", "t": 20, "r": "nichts", "k": "sauber", "m": "item_powerbank", "d": "Eine Powerbank. Alles sieht normal aus, sie ist kühl und das Gehäuse ist unbeschädigt.", "bad": false,
		"e": "Unauffällig. Sie darf ins Regal."},
	{"g": "EINGEDRÜCKT", "t": 34, "r": "SÜSSLICH", "k": "SCHMAUCHSPUREN", "m": "item_akku_beschaedigt", "d": "Ein Akku. Das Gehäuse ist eingedrückt, an den Kontakten sind schwarze Spuren und es riecht süßlich.", "bad": true,
		"e": "Mechanisch beschädigte Akkus können Kurzschlüsse bekommen. Quarantänebox!"},
	{"g": "GEWÖLBT", "t": 31, "r": "nichts", "k": "sauber", "m": "item_powerbank_geblaeht", "d": "Eine Powerbank. Sie wackelt auf dem Tisch, weil sie sich nach außen wölbt.", "bad": true,
		"e": "Wölbt sich das Gehäuse, ist der Akku defekt. Quarantänebox!"},
	{"g": "unbeschädigt", "t": 20, "r": "nichts", "k": "Prüfzeichen da", "m": "item_steckernetzteil", "d": "Ein Ladegerät mit Prüfzeichen. Kabel und Stecker sind heil.", "bad": false,
		"e": "Unauffällig. Es darf ins Regal."},
]

var phase: int = 1
var checked: int = 0
var _shown: Interactable
var _scanned := false
var _carry: Node3D
var _carry_i := -1
var _shelf_n := 0
var _regal: Interactable
var _qbox: Interactable
var _disp: Interactable
var _disp_root: VBoxContainer
var _tisch: Interactable
var _brand_stapel: Interactable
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
	H = 4.2
	floor_kind = "beton"


func _intro() -> Array:
	return ["Frau Funke", ["Willkommen im Retourenlager, %s!" % Game.player_name,
		"Hier kommen jeden Tag Pakete zurück, oft mit Akkus und Powerbanks drin. Du prüfst sie am Prüftisch.",
		"So geht's: Retoure auf dem Prüftisch auspacken, am Prüfdisplay scannen, dann nimmst du sie in die Hand und räumst sie selbst ein.",
		"Kaputte Akkus kommen in die Quarantänebox, gute ins Retourenregal. Achte auf dicke Bäuche, Dellen, Wärme und komischen Geruch.",
		"Und bleib aufmerksam. Wenn hier etwas passiert, zählt jede Sekunde."]]


func _build() -> void:
	# --- Nordwand: Prüfplatz mit Quarantänebox, Förderband, Retourenregal
	sign_plate("RETOURENLAGER", Vector3(0, 3.0, -HZ), S, 0.26, "header")
	_tisch = place("moebel_werkbank", Vector3(-3.4, 0, -HZ), S, "wall_floor", "Nächste Retoure auspacken")
	_tisch.interacted.connect(func(_p: Node) -> void: _unpack())
	# Retourenkiste neben dem Tisch, aus der die Pakete kommen
	var kiste := place("moebel_kartons_stapel", Vector3(-1.95, 0, -HZ + 0.45), S, "floor", "", 0.8, null, true)
	kiste.set_meta("audit_skip", true)
	sign_plate("PRÜFPLATZ", Vector3(-3.4, 2.5, -HZ), S, 0.16, "room")
	_build_display(Vector3(-3.4, 1.75, -HZ))
	_qbox = place("moebel_akku_quarantaenebox", Vector3(-5.7, 0, -HZ), S, "wall_floor", "")
	_qbox.interacted.connect(func(_p: Node) -> void:
		if _carry:
			_store(true)
		else:
			say("Löschi", ["Die Quarantänebox ist feuerhemmend und mit Sand gefüllt. Beschädigte Akkus kommen hier hinein und bleiben, bis sie sicher entsorgt werden."]))
	_qbox.prompt_text = "Quarantänebox ansehen"
	place("schild_warnung_akku", Vector3(-5.7, 1.7, -HZ), S, "wall", "", 1.3, null, false)
	sign_plate("QUARANTÄNE", Vector3(-5.7, 1.22, -HZ), S, 0.12, "warn")
	place("deko_foerderband", Vector3(0.6, 0, -4.9), S)
	_regal = place("moebel_lagerregal", Vector3(3.6, 0, -HZ), S, "wall_floor", "Retourenregal ansehen")
	_regal.interacted.connect(func(_p: Node) -> void:
		if _carry:
			_store(false)
		else:
			say("Löschi", ["Das Retourenregal. Hier lagern geprüfte, intakte Rücksendungen. Das mittlere Fach ist für deine geprüften Retouren."]))
	_fill_regal()
	sign_plate("GEPRÜFT · OK", Vector3(3.6, 2.78, -HZ), S, 0.13, "ok")
	_brand_stapel = place("moebel_kartons_stapel", Vector3(6.3, 0, -5.3), S)
	place("moebel_kartons_stapel", Vector3(6.3, 0, -5.3), S, "top", "", 1.0, _brand_stapel, false)
	# --- Westwand: Lagerregale, Erste Hilfe
	fill_shelf(place("moebel_lagerregal", Vector3(-HX, 0, -1.4), E, "wall_floor"), 11)
	fill_shelf(place("moebel_lagerregal", Vector3(-HX, 0, 1.0), E, "wall_floor"), 12)
	place("moebel_erste_hilfe_kasten", Vector3(-HX, 1.5, 3.4), E, "wall", "", 1.0, null, false)
	# --- Ostwand: Regal, Rauchverbot, Druckknopfmelder mit Sirene
	fill_shelf(place("moebel_lagerregal", Vector3(HX, 0, -0.6), W, "wall_floor"), 13)
	place("schild_rauchen_verboten", Vector3(HX, 1.7, -2.6), W, "wall", "", 1.2, null, false)
	_melder = place("moebel_druckknopfmelder", Vector3(HX, 1.4, 3.4), W, "wall", "", 1.3)
	_melder.interacted.connect(func(_p: Node) -> void: _pull_alarm())
	place("moebel_alarmsirene", Vector3(HX, 2.6, 3.4), W, "wall", "", 1.0, null, false)
	sign_plate("BRANDMELDER", Vector3(HX, 1.95, 3.4), W, 0.11, "fire")
	# --- Südteil: Palette, Rollwagen, Hubwagen
	var pal := place("moebel_palette", Vector3(-5.0, 0, 3.8), S)
	place("moebel_kartons_stapel", Vector3(-5.0, 0, 3.8), S, "top", "", 1.0, pal)
	place("moebel_rollwagen", Vector3(-2.4, 0, 4.2), S)
	place("deko_hubwagen", Vector3(4.2, 0, 4.2), N)
	place("schild_fluchtweg_pfeil", Vector3(1.9, 2.5, HZ), N, "wall", "", 1.2, null, false)
	# --- Kollegin am Scanner
	_kollegin = place("figur_kollegin", Vector3(1.0, 0, -3.75), N, "floor", "")
	_kollegin.interacted.connect(func(_p: Node) -> void: _warn())
	set_tasks(["Retouren prüfen: 0 von %d" % RETOUREN.size()])


# ---------------------------------------------------------------- Prüfplatz
func _fill_regal() -> void:
	## Unten und oben stehen Kisten, das mittlere Fach bleibt für geprüfte Retouren frei.
	var a := combined_aabb(_regal, self)
	var mats := [pixel_material("karton", 3.0), pixel_material("holz_hell", 3.0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for sy in [0.15, 1.75]:
		var x := a.position.x + 0.12
		while x < a.end.x - 0.4:
			var w := rng.randf_range(0.3, 0.5)
			var h := rng.randf_range(0.25, 0.5)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, 0.6)
			mi.mesh = bm
			mi.material_override = mats[rng.randi() % 2]
			mi.position = Vector3(x + w / 2.0, a.position.y + sy + h / 2.0, a.get_center().z)
			add_child(mi)
			x += w + 0.06
	# graue Fachkästen im mittleren Fach
	for k in 3:
		var bx := solid_box(Vector3(0.5, 0.12, 0.42), Vector3(a.position.x + 0.42 + k * 0.6, a.position.y + 0.95 + 0.06, a.get_center().z + 0.08), pixel_material("dunkel"), false)
		bx.set_meta("audit_skip", true)


func _build_display(pos: Vector3) -> void:
	## Prüfdisplay an der Wand: zeigt den Scan der aktuellen Retoure an.
	var bez := solid_box(Vector3(1.36, 0.86, 0.06), pos + Vector3(0, 0, 0.03), pixel_material("dunkel"), true) as Interactable
	bez.remove_meta("solid")
	bez.set_meta("audit_skip", true)
	bez.prompt_text = ""
	bez.interacted.connect(func(_p: Node) -> void: _scan())
	_disp = bez
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 312)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color("10192a")
	bg.size = Vector2(512, 312)
	vp.add_child(bg)
	var m := MarginContainer.new()
	m.size = Vector2(512, 312)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	vp.add_child(m)
	_disp_root = VBoxContainer.new()
	_disp_root.add_theme_constant_override("separation", 6)
	m.add_child(_disp_root)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.26, 0.77)
	q.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	q.material_override = mat
	q.position = Vector3(0, 0, 0.032)
	bez.add_child(q)
	# Halterung und Kabel zur Wandsteckdose
	var sock := place("moebel_wandsteckdose", Vector3(pos.x + 0.9, 1.15, pos.z), S, "wall", "", 1.0, null, false)
	sock.set_meta("audit_skip", true)
	cable([Vector3(pos.x + 0.5, pos.y - 0.43, pos.z + 0.03), Vector3(pos.x + 0.9, pos.y - 0.43, pos.z + 0.02), Vector3(pos.x + 0.9, 1.2, pos.z + 0.03)])
	_disp_show("idle")


func _disp_line(text: String, size: int, col: Color) -> Label:
	var l := UiTheme.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(480, 0)
	_disp_root.add_child(l)
	return l


func _disp_show(state: String) -> void:
	for c in _disp_root.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_child(UiTheme.label("PRÜFSTATION AKKU", 24, UiTheme.C_YELLOW))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UiTheme.label("%d/%d geprüft" % [checked, RETOUREN.size()], 18, Color("8fa3c4")))
	_disp_root.add_child(head)
	var bar := ColorRect.new()
	bar.color = UiTheme.C_ORANGE
	bar.custom_minimum_size = Vector2(0, 4)
	_disp_root.add_child(bar)
	match state:
		"idle":
			_disp_line("Bereit.", 30, UiTheme.C_WHITE)
			_disp_line("Pack die nächste Retoure auf dem Prüftisch aus und scanne sie hier.", 24, Color("c9d2e3"))
		"waiting":
			_disp_line("Retoure liegt auf dem Tisch.", 30, UiTheme.C_WHITE)
			_disp_line(">> Drück E am Display, um zu scannen.", 26, UiTheme.C_YELLOW)
		"scan":
			_disp_line("Scanne ...", 34, UiTheme.C_WHITE)
			var pb := ProgressBar.new()
			pb.custom_minimum_size = Vector2(480, 30)
			pb.show_percentage = false
			pb.max_value = 1.0
			pb.step = 0.0
			_disp_root.add_child(pb)
			create_tween().tween_property(pb, "value", 1.0, 1.1)
		"result":
			var it: Dictionary = RETOUREN[checked]
			_disp_line("Retoure %d von %d" % [checked + 1, RETOUREN.size()], 22, UiTheme.C_WHITE)
			var rows := [["Gehäuse", str(it["g"])], ["Temperatur", "%d °C" % int(it["t"])], ["Geruch", str(it["r"])], ["Kontakte", str(it["k"])]]
			for r: Array in rows:
				var bad: bool = str(r[1]).to_upper() == str(r[1]) and str(r[1]).length() > 3 and not str(r[1]).ends_with("°C")
				if str(r[1]).ends_with("°C"):
					bad = int(it["t"]) >= 30
				var hb := HBoxContainer.new()
				hb.add_theme_constant_override("separation", 14)
				hb.add_child(PixelIcons.rect("cross" if bad else "check", 22))
				var k := UiTheme.label(str(r[0]), 22, Color("8fa3c4"))
				k.custom_minimum_size = Vector2(150, 0)
				hb.add_child(k)
				hb.add_child(UiTheme.label(str(r[1]), 22, UiTheme.C_RED if bad else UiTheme.C_WHITE))
				_disp_root.add_child(hb)
			_disp_line(">> Nimm sie und räum sie ein: Regal oder Quarantänebox?", 18, UiTheme.C_YELLOW)
		"fire":
			_disp_line("!! BRANDALARM !!", 44, UiTheme.C_RED)
			_disp_line("Halle sofort verlassen. Alarm auslösen. Notruf 112.", 26, UiTheme.C_WHITE)


func _unpack() -> void:
	if phase != 1 or checked >= RETOUREN.size():
		return
	if _shown or _carry:
		toast("Erst die aktuelle Retoure fertig prüfen und einräumen.", 3.0)
		return
	var it: Dictionary = RETOUREN[checked]
	_scanned = false
	_shown = place(str(it["m"]), Vector3(-3.0, 0, -HZ + 0.4), S, "top", "Retoure ansehen", 2.2, _tisch)
	_shown.set_meta("audit_skip", true)
	_shown.interacted.connect(func(_p: Node) -> void:
		if not _scanned:
			say("Löschi", [str(it["d"]), "Scanne sie am Prüfdisplay, dann siehst du die Messwerte."])
		else:
			_take_item())
	Sfx.play("pickup", 0.9, -4.0)
	_disp.prompt_text = "Retoure scannen"
	_disp_show("waiting")


func _scan() -> void:
	if not _shown or _scanned or phase != 1:
		return
	_scanned = true
	_disp.prompt_text = ""
	_disp_show("scan")
	Sfx.play("ui_confirm", 1.2, -4.0)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if phase != 1:
			return
		_disp_show("result")
		Sfx.play("dialog_blip", 1.4, -4.0)
		if _shown:
			_shown.prompt_text = "Retoure nehmen")


func _take_item() -> void:
	if not _shown or _carry:
		return
	var it: Dictionary = RETOUREN[checked]
	_carry_i = checked
	_shown.queue_free()
	_shown = null
	_carry = load_model(str(it["m"]))
	_carry.scale = Vector3.ONE * 1.6
	_carry.position = Vector3(0.26, -0.3, -0.55)
	_carry.rotation = Vector3(0.3, -0.5, 0)
	player.camera.add_child(_carry)
	Sfx.play("pickup")
	_regal.prompt_text = "Ins Retourenregal einräumen"
	_qbox.prompt_text = "In die Quarantänebox legen"
	toast("Wohin damit? Regal oder Quarantänebox.", 3.0)


func _store(quarantine: bool) -> void:
	if not _carry or phase != 1:
		return
	var it: Dictionary = RETOUREN[_carry_i]
	var m: String = str(it["m"])
	_carry.queue_free()
	_carry = null
	_regal.prompt_text = "Retourenregal ansehen"
	_qbox.prompt_text = "Quarantänebox ansehen"
	if quarantine:
		# fällt sichtbar in die Box
		var ghost := load_model(m)
		ghost.scale = Vector3.ONE * 1.6
		add_child(ghost)
		var top := top_of(_qbox)
		var c := combined_aabb(_qbox, self).get_center()
		ghost.global_position = Vector3(c.x, top + 0.35, c.z)
		var tw := create_tween()
		tw.tween_property(ghost, "global_position:y", top - 0.15, 0.35).set_ease(Tween.EASE_IN)
		tw.tween_callback(ghost.queue_free)
		Sfx.play("door_close", 1.4, -8.0)
	else:
		var a := combined_aabb(_regal, self)
		var slot := place(m, Vector3(a.position.x + 0.42 + (_shelf_n % 3) * 0.6 + (_shelf_n / 3) * 0.16, 0, a.get_center().z + 0.08), S, "floor", "", 1.6, null, false)
		slot.position.y = a.position.y + 0.95 + 0.12 + 0.005
		slot.set_meta("audit_skip", true)
		_shelf_n += 1
		Sfx.play("pickup", 0.8, -4.0)
	var bad: bool = it["bad"]
	var correct := quarantine == bad
	checked += 1
	rename_task(0, "Retouren prüfen: %d von %d" % [checked, RETOUREN.size()])
	_disp_show("idle")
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
		say("Löschi", ["Das war unnötig vorsichtig. %s" % it["e"], "Die Quarantänebox ist nur für beschädigte Akkus. Zeitstrafe: 10 Sekunden."], after)


func _start_fire() -> void:
	phase = 2
	if strikes == 0:
		earn("akku_profi")
	task_done(0)
	_tisch.prompt_text = ""
	_disp_show("fire")
	say("Frau Funke", ["Alle Retouren sind geprüft. Gut gemacht, %s!" % Game.player_name, "Moment ..."], func() -> void:
		Sfx.play("smoke_detector")
		flash(Color(1.0, 0.5, 0.0))
		f_fire = fire_on(_brand_stapel, "L", "Akkubrand", 1.0)
		_red = omni(Vector3(0, 2.8, 0), 0.0, 14.0, Color("ff2020"))
		audit_late("m3_fire")
		for k in 4:
			smoke_cloud(Vector3(6.0 - k * 0.5, 2.0 + k * 0.25, -5.0 + k * 0.3), 1.4 + k * 0.4)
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
		npc_leave(_kollegin))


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
	say("Löschi", ["Ihr seid draußen. Jetzt der Notruf! Nimm dein Tablet und wähl die Nummer."], func() -> void:
		dial("112", func() -> void:
			run_quiz(qs, func(right: int, total: int) -> void:
				task_done(2)
				strikes += total - right
				finish(true, "Mission 3 bestanden", ["Du hast beschädigte Akkus aussortiert und im Ernstfall richtig reagiert: Alarm, warnen, raus, Notruf.",
					"Notruf-Fragen richtig: %d von %d." % [right, total],
					"Merke: Akkus mit Beulen, Wärme oder Geruch kommen in die Quarantänebox, nie ins normale Regal."]), "tablet", "Notruf 112 · Leitstelle")))


func _debug_auto() -> void:
	for i in RETOUREN.size():
		_unpack()
		_scan()
		await get_tree().create_timer(1.4).timeout
		_take_item()
		_store(bool(RETOUREN[i]["bad"]))
		await get_tree().create_timer(0.2).timeout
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
