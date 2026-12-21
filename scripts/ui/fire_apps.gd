class_name FireApps
extends RefCounted
## Inhalte der FireOS-Programme. Jede Funktion liefert ein Control für ein Fenster.

const APPS: Array = [
	{"id": "missions", "icon": "flame", "name": "Einsätze", "glyph": "M", "color": "d62828", "size": Vector2(640, 440)},
	{"id": "pass", "icon": "pass", "name": "Brandschutz-Pass", "glyph": "P", "color": "2a9d4f", "size": Vector2(660, 450)},
	{"id": "mail", "icon": "mail", "name": "Postfach", "glyph": "@", "color": "2b6cb0", "size": Vector2(660, 400)},
	{"id": "quiz", "icon": "question", "name": "Quiz-Training", "glyph": "?", "color": "7b5ea7", "size": Vector2(600, 400)},
	{"id": "bso", "icon": "book", "name": "Brandschutz-ordnung", "glyph": "B", "color": "f77f00", "size": Vector2(600, 430)},
	{"id": "settings", "icon": "gear", "name": "Einstellungen", "glyph": "E", "color": "8d9199", "size": Vector2(380, 300)},
	{"id": "credits", "icon": "info", "name": "Über FireOS", "glyph": "i", "color": "4a4f57", "size": Vector2(540, 440)},
]

## Wird vom Desktop gesetzt: startet eine Mission (Index).
static var start_mission: Callable
## Wird vom Desktop gesetzt: öffnet ein Programm (id).
static var open_app: Callable


static func title_of(id: String) -> String:
	for a: Dictionary in APPS:
		if a["id"] == id:
			return str(a["name"]).replace("-\n", "-")
	return id


static func build(id: String) -> Control:
	match id:
		"missions": return _missions()
		"pass": return _pass()
		"bso": return _bso()
		"mail": return _mail()
		"quiz": return _quiz()
		"settings": return SettingsPanel.new()
		"credits": return _credits()
	return Control.new()


static func _scroll(inner: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inner)
	return s


static func _wrap(text: String, size: int, color: Color, width: float) -> Label:
	var l := UiTheme.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------------------- Einsätze
static func _missions() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(UiTheme.label("Einsätze · %d von %d Stempeln · %d Sterne" % [Game.stamp_count(), Game.mission_count(), Game.star_total()], 18, UiTheme.C_YELLOW))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	var suggested := -1
	for i in Game.MISSIONS.size():
		if not Game.stamps[i]:
			suggested = i
			break
	for i in Game.MISSIONS.size():
		var m: Dictionary = Game.MISSIONS[i]
		var done: bool = Game.stamps[i]
		var res: Dictionary = Game.results.get(m["id"], {})
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_BG, UiTheme.C_GREEN if done else (UiTheme.C_ORANGE if i == suggested else UiTheme.C_GREY), 2, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		row.add_child(_preview(i, done))
		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cv)
		cv.add_child(UiTheme.label("%s  %s" % [m["id"], m["titel"]], 18, UiTheme.C_ORANGE))
		cv.add_child(UiTheme.label("Ort: %s" % m["ort"], 14, UiTheme.C_CREAM))
		cv.add_child(_wrap(str(m["text"]), 13, UiTheme.C_WHITE, 250))
		if done:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			h.add_child(PixelStars.make(int(res.get("stars", 1)), 2.0))
			h.add_child(UiTheme.label("Bestzeit %s · Fehler %d" % [_fmt_time(float(res.get("time", 0.0))), int(res.get("strikes", 0))], 14, UiTheme.C_GREEN))
			cv.add_child(h)
		elif i == suggested:
			cv.add_child(UiTheme.label("Empfohlen als Nächstes", 14, UiTheme.C_YELLOW))
		var go := UiTheme.big_button("Nochmal" if done else "Los!", Vector2(110, 52), Color("2f7fc1") if done else Color("2a9d4f"), 18)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go.pressed.connect(func() -> void:
			if start_mission.is_valid():
				start_mission.call(i))
		row.add_child(go)
		list.add_child(card)
	v.add_child(_scroll(list))
	return v


## Vorschaubild des Missionsraums (assets/ui/previews/mN.png) mit Rahmen; erledigte Einsätze bekommen einen Haken.
static func _preview(i: int, done: bool) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(Color("101114"), UiTheme.C_GREEN if done else Color("4a5262"), 2, 6))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	var path := "res://assets/ui/previews/m%d.png" % (i + 1)
	if ResourceLoader.exists(path):
		pic.texture = load(path)
	pic.custom_minimum_size = Vector2(176, 99)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(pic)
	if done:
		var tick := UiTheme.label("✔ geschafft", 13, Color.WHITE)
		tick.add_theme_stylebox_override("normal", UiTheme.box(Color(0.12, 0.48, 0.26, 0.92), Color(0, 0, 0, 0), 0, 4))
		tick.size_flags_horizontal = Control.SIZE_SHRINK_END
		tick.size_flags_vertical = Control.SIZE_SHRINK_END
		frame.add_child(tick)
	return frame


# ---------------------------------------------------------------- Brandschutz-Pass
static func _pass() -> Control:
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 15)
	var p1 := _pass_profile()
	p1.name = "Profil"
	tabs.add_child(p1)
	var p2 := _pass_results()
	p2.name = "Ergebnisse"
	tabs.add_child(p2)
	var p3 := _pass_achievements()
	p3.name = "Erfolge"
	tabs.add_child(p3)
	var p4 := _pass_knowledge()
	p4.name = "Wissen"
	tabs.add_child(p4)
	var p5 := _pass_certificate()
	p5.name = "Urkunde"
	tabs.add_child(p5)
	if OS.get_environment("LNA_OS_TAB") != "":
		tabs.set_deferred("current_tab", int(OS.get_environment("LNA_OS_TAB")))
	return tabs


static func _pass_profile() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/loeschi.png")
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.custom_minimum_size = Vector2(60, 80)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(pic)
	var who := VBoxContainer.new()
	top.add_child(who)
	who.add_child(UiTheme.label(Game.player_name, 24, UiTheme.C_YELLOW))
	who.add_child(UiTheme.label("Rang: %s" % Game.rank_name(), 17, UiTheme.C_ORANGE))
	who.add_child(UiTheme.label("Ausbildungsbetrieb: BrandNeu Versand GmbH", 14, UiTheme.C_CREAM))
	var nr := Game.next_rank()
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(560, 20)
	bar.max_value = Game.mission_count()
	bar.value = Game.stamp_count()
	bar.show_percentage = false
	v.add_child(bar)
	v.add_child(UiTheme.label(("Noch %d Stempel bis zum Rang %s." % [int(nr[0]) - Game.stamp_count(), nr[1]]) if not nr.is_empty() else "Höchster Rang erreicht!", 14, UiTheme.C_GREY))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for i in Game.mission_count():
		var done: bool = Game.stamps[i]
		var m: Dictionary = Game.MISSIONS[i]
		var res: Dictionary = Game.results.get(m["id"], {})
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(140, 74)
		p.add_theme_stylebox_override("panel", UiTheme.box(Color("3a1414") if done else UiTheme.C_BG, UiTheme.C_RED if done else UiTheme.C_GREY, 3, 4))
		var c := VBoxContainer.new()
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(c)
		var l1 := UiTheme.label("%s  %s" % [m["id"], "ERLEDIGT" if done else "offen"], 15, UiTheme.C_WHITE if done else UiTheme.C_GREY)
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l1)
		var st := PixelStars.make(int(res.get("stars", 0)), 2.0)
		st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(st)
		g.add_child(p)
	v.add_child(g)
	v.add_child(UiTheme.label("Sterne: %d von %d · Erfolge: %d von %d · Wissen: %d von %d Seiten" % [Game.star_total(), Game.mission_count() * 3,
		Game.achievements.size(), Game.ACHIEVEMENTS.size(), Knowledge.unlocked_count(), Knowledge.PAGES.size()], 14, UiTheme.C_CREAM))
	return _scroll(v)


static func _pass_results() -> Control:
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 6)
	for h in ["Einsatz", "Sterne", "Bestzeit", "Fehler", "Versuche"]:
		g.add_child(UiTheme.label(h, 15, UiTheme.C_YELLOW))
	for m: Dictionary in Game.MISSIONS:
		var r: Dictionary = Game.results.get(m["id"], {})
		g.add_child(UiTheme.label("%s %s" % [m["id"], m["titel"]], 14, UiTheme.C_WHITE))
		if r.is_empty():
			for x in ["–", "–", "–", "–"]:
				g.add_child(UiTheme.label(x, 14, UiTheme.C_GREY))
		else:
			g.add_child(PixelStars.make(int(r.get("stars", 0)), 2.0))
			g.add_child(UiTheme.label(_fmt_time(float(r.get("time", 0.0))), 14, UiTheme.C_CREAM))
			g.add_child(UiTheme.label(str(int(r.get("strikes", 0))), 14, UiTheme.C_CREAM))
			g.add_child(UiTheme.label(str(int(r.get("runs", 0))), 14, UiTheme.C_CREAM))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(g)
	v.add_child(_wrap("3 Sterne: ohne Fehler und in höchstens 60 % der Zeit. 2 Sterne: höchstens zwei Fehler. Es zählt immer dein bestes Ergebnis.", 13, UiTheme.C_GREY, 560))
	return _scroll(v)


static func _pass_achievements() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	for a: Dictionary in Game.ACHIEVEMENTS:
		var got := Game.achievements.has(a["id"])
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_BG, UiTheme.C_YELLOW if got else UiTheme.C_PANEL_LIGHT, 2, 6))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		p.add_child(h)
		h.add_child(PixelStars.make(1 if got else 0, 2.0, 1))
		var t := VBoxContainer.new()
		h.add_child(t)
		t.add_child(UiTheme.label(str(a["name"]), 16, UiTheme.C_YELLOW if got else UiTheme.C_GREY))
		t.add_child(UiTheme.label(str(a["text"]), 13, UiTheme.C_WHITE if got else UiTheme.C_GREY))
		v.add_child(p)
	return _scroll(v)


static func _pass_knowledge() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(200, 0)
	h.add_child(_scroll(left))
	left.get_parent().custom_minimum_size = Vector2(210, 0)
	(left.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 15)
	h.add_child(body)
	var show := func(p: Dictionary) -> void:
		body.text = "[color=#fcbf49][b]%s[/b][/color]\n\n%s" % [p["titel"], p["text"]]
	var first := true
	for p: Dictionary in Knowledge.PAGES:
		var ok := Knowledge.unlocked(p)
		var b := UiTheme.button(str(p["titel"]) if ok else "Gesperrt (%s)" % Game.MISSIONS[int(p["mission"])]["id"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not ok
		b.pressed.connect(show.bind(p))
		left.add_child(b)
		if ok and first:
			show.call(p)
			first = false
	return h


static func _pass_certificate() -> Control:
	var c := CenterContainer.new()
	var p := PanelContainer.new()
	var done := Game.stamp_count() >= Game.mission_count()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("f2e3b8") if done else UiTheme.C_BG, UiTheme.C_RED if done else UiTheme.C_GREY, 4, 16))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(520, 0)
	p.add_child(v)
	if not done:
		v.add_child(UiTheme.label("Urkunde noch gesperrt", 20, UiTheme.C_GREY))
		v.add_child(_wrap("Sammle alle %d Stempel, dann stellt Frau Funke dir hier deine Urkunde aus. Noch %d fehlen." % [Game.mission_count(), Game.mission_count() - Game.stamp_count()], 15, UiTheme.C_WHITE, 500))
		return c
	var dark := Color("1d1f23")
	for line: Array in [["URKUNDE", 30, UiTheme.C_DARK_RED], ["Hiermit wird bestätigt, dass", 15, dark], [Game.player_name, 28, dark],
			["alle Einsätze der Brandschutz-Ausbildung erfolgreich abgeschlossen hat.", 15, dark],
			["Rang: %s · %d Sterne · %d Erfolge" % [Game.rank_name(), Game.star_total(), Game.achievements.size()], 15, dark],
			["BrandNeu Versand GmbH · Frau Funke, Brandschutzbeauftragte", 13, Color("4a4f57")]]:
		var l := _wrap(str(line[0]), int(line[1]), line[2], 500)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return c


# ---------------------------------------------------------------- Postfach
static func mail_list() -> Array:
	## Mails erscheinen nach und nach, je nach Fortschritt.
	var n := Game.player_name
	var out: Array = [
		{"id": "welcome", "von": "Frau Funke", "betreff": "Willkommen im Team!", "text": "Hallo %s,\n\nschön, dass du da bist! Ich zeige dir, wie wir bei der BrandNeu Versand GmbH für Brandschutz sorgen. Fehler sind erlaubt, ich erkläre dir danach immer, warum.\n\nDeine Einsätze startest du hier in FireOS im Programm Einsätze. Fang am besten mit M1 an.\n\nBeste Grüße\nFrau Funke\nBrandschutzbeauftragte" % n},
		{"id": "it", "von": "IT-Support", "betreff": "Dein FireOS-Zugang", "text": "Dein Tablet ist eingerichtet. Mit Tab nimmst du es in die Hand, mit Tab, Esc oder über das Startmenü legst du es wieder weg.\n\nKleiner Hinweis von uns: Mehrfachsteckdosen nicht hintereinander stecken und Ladegeräte nie auf Papier legen!"},
	]
	var follow := {
		0: ["Frau Funke", "Branddreieck geschafft", "Super, %s! Jetzt weißt du, warum ein Feuer ausgeht, wenn eine Seite des Branddreiecks fehlt. Als Nächstes schauen wir uns im Büro um: Dort verstecken sich mehr Gefahren, als man denkt (M2)."],
		1: ["Hausmeister Kowalski", "Danke für die Meldungen", "Moin %s, die Steckdosenleisten im Büro habe ich getauscht und den Keil an der Brandschutztür entsorgt. Gut aufgepasst!\n\nIm Retourenlager stapeln sich gerade die Akkus, Frau Funke braucht dich da (M3)."],
		2: ["Frau Funke", "Akkus und Quarantänebox", "Das war knapp im Lager, %s. Du hast richtig reagiert: Alarm, warnen, raus, Notruf. Als Nächstes geht es in die Pausenküche (M4). Dort lernst du die Löscher kennen."],
		3: ["Kantine", "Neue Löschdecke", "Hallo %s, wir haben jetzt neben dem Herd eine Löschdecke hängen. Und das Schild \"Fett nie mit Wasser löschen\" hängt auch. Danke!"],
		4: ["Frau Funke", "Großes Lob", "%s, der Ernstfall im Logistikzentrum war vorbildlich. Ich möchte dich jetzt als Brandschutzhelfer ausbilden. Vorher machen wir noch einen Kontrollgang durch die Fluchtwege (M6)."],
		5: ["Frau Funke", "Dein erster Azubi", "Ab morgen ist Tim bei uns, er ist ganz neu. Zeig ihm bitte in der Werkstatt, wie man richtig mit Löschern umgeht (M7). Du schaffst das, %s!"],
		6: ["Tim", "Danke!", "Hey %s, danke, dass du so geduldig mit mir warst. Ich hänge benutzte Löscher nie wieder zurück, versprochen. :)"],
		7: ["Frau Sommer, Berufsschule", "Probealarm am Mittwoch", "Hallo %s,\n\nFrau Funke hat erzählt, wie gut du in der Nachtschicht warst. Am Mittwoch haben wir in der Berufsschule einen Probealarm, und du bist bei uns Ordnungsdienst (M9). Ich zähle auf dich!\n\nViele Grüße\nFrau Sommer"],
		8: ["Frau Funke", "Erste Hilfe in der Kantine", "%s, eine wichtige Sache fehlt noch: Erste Hilfe bei Verbrennungen. In der Kantine wird es nämlich gleich ernst (M10). Denk dran: kühlen mit handwarmem Wasser, kein Eis!"],
		9: ["Frau Funke", "Deine Urkunde", "%s, du hast alle Einsätze geschafft! Deine Urkunde findest du im Brandschutz-Pass. Ich bin sehr stolz auf dich."],
	}
	for i: int in follow:
		if Game.stamps[i]:
			var f: Array = follow[i]
			out.push_front({"id": "m%d" % i, "von": f[0], "betreff": f[1], "text": (f[2] as String) % n if "%s" in f[2] else f[2]})
	return out


static func unread_count() -> int:
	var c := 0
	for m: Dictionary in mail_list():
		if not Game.mails_read.has(m["id"]):
			c += 1
	return c


static func _mail() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var mails := mail_list()
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(220, 0)
	h.add_child(_scroll(left))
	(left.get_parent() as Control).custom_minimum_size = Vector2(230, 0)
	(left.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 15)
	h.add_child(body)
	var buttons: Array = []
	var show := func(i: int) -> void:
		var m: Dictionary = mails[i]
		Game.mails_read[m["id"]] = true
		Game.save_game()
		(buttons[i] as Button).add_theme_color_override("font_color", UiTheme.C_WHITE)
		body.text = "[color=#fcbf49][b]%s[/b][/color]\n[color=#8d9199]Von: %s[/color]\n\n%s" % [m["betreff"], m["von"], m["text"]]
	for i in mails.size():
		var unread := not Game.mails_read.has(mails[i]["id"])
		var b := UiTheme.button("%s%s\n%s" % ["NEU · " if unread else "", mails[i]["von"], mails[i]["betreff"]])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if unread:
			b.add_theme_color_override("font_color", UiTheme.C_YELLOW)
		b.pressed.connect(show.bind(i))
		left.add_child(b)
		buttons.append(b)
	show.call(0)
	return h


# ---------------------------------------------------------------- Quiz-Training
const QUIZ: Array = [
	{"q": "Welche drei Dinge braucht ein Feuer?", "a": ["Brennstoff, Sauerstoff, Wärme", "Wasser, Luft, Holz", "Strom, Gas, Papier"], "c": 0},
	{"q": "Welche Nummer wählst du bei einem Brand?", "a": ["110", "112", "116 117"], "c": 1},
	{"q": "Ein Topf mit Öl brennt. Was tust du?", "a": ["Mit Wasser löschen", "Herd aus, Deckel drauf", "Topf ins Waschbecken tragen"], "c": 1},
	{"q": "Was gehört in die Quarantänebox?", "a": ["Aufgeblähte oder beschädigte Akkus", "Leere Kartons", "Neue Akkus in Originalverpackung"], "c": 0},
	{"q": "Die Brandschutztür steht mit einem Keil offen. Was tust du?", "a": ["Nichts, ist praktisch", "Keil entfernen und melden", "Einen zweiten Keil dazulegen"], "c": 1},
	{"q": "Welche Brandklasse steht für Speiseöle und -fette?", "a": ["A", "B", "F"], "c": 2},
	{"q": "Welche Brandklasse steht für brennbare Flüssigkeiten?", "a": ["B", "C", "D"], "c": 0},
	{"q": "Darfst du im Brandfall den Aufzug benutzen?", "a": ["Ja, wenn es schnell gehen muss", "Nein, nie", "Nur nach unten"], "c": 1},
	{"q": "In welcher Reihenfolge handelst du im Brandfall?", "a": ["Löschen, melden, flüchten", "Melden, in Sicherheit bringen, löschen", "Flüchten, Feierabend machen"], "c": 1},
	{"q": "Was fragt die Leitstelle beim Notruf?", "a": ["Wo, was, wie viele, wer", "Nur deinen Namen", "Deine Kontonummer"], "c": 0},
	{"q": "Wann legst du beim Notruf auf?", "a": ["Sofort nach dem Ort", "Wenn die Leitstelle das Gespräch beendet", "Nach zehn Sekunden"], "c": 1},
	{"q": "Wie löschst du einen Flächenbrand?", "a": ["Von hinten nach vorn", "Von vorn nach hinten", "Nur in die Mitte"], "c": 1},
	{"q": "Wie setzt du mehrere Feuerlöscher ein?", "a": ["Gleichzeitig", "Nacheinander", "Gar nicht"], "c": 0},
	{"q": "Was machst du mit einem benutzten Feuerlöscher?", "a": ["Zurückhängen", "Melden, damit er neu befüllt wird", "Wegwerfen"], "c": 1},
	{"q": "Welche Farbe haben Rettungszeichen für Fluchtwege?", "a": ["Rot", "Grün", "Blau"], "c": 1},
	{"q": "Wo treffen sich alle nach einer Räumung?", "a": ["Am Sammelplatz", "In der Kantine", "Am eigenen Auto"], "c": 0},
	{"q": "Was tust du, wenn der Fluchtweg verraucht ist?", "a": ["Trotzdem durchlaufen", "Den zweiten Fluchtweg nehmen", "Im Aufzug warten"], "c": 1},
	{"q": "Darfst du einen ausgelösten Rauchmelder abkleben?", "a": ["Ja, wenn er nervt", "Nein, niemals", "Nur nachts"], "c": 1},
	{"q": "Mehrfachsteckdosen ...", "a": ["... darf man beliebig hintereinander stecken", "... nicht hintereinander stecken", "... gehören unter den Teppich"], "c": 1},
	{"q": "Ein Elektrogerät brennt. Was zuerst?", "a": ["Wasser drüber", "Strom abschalten, wenn gefahrlos möglich", "Pusten"], "c": 1},
	{"q": "Welcher Löscher eignet sich gut für Elektrogeräte?", "a": ["CO2-Löscher", "Wasserlöscher ohne Angabe", "Eimer Wasser"], "c": 0},
	{"q": "Brennende Kleidung bei einer Person: Was hilft?", "a": ["Wegrennen lassen", "Mit einer Decke ersticken oder auf dem Boden rollen", "Fächeln"], "c": 1},
	{"q": "Wie kühlst du eine Brandwunde?", "a": ["Mit Eis", "Mit handwarmem Wasser", "Mit Butter"], "c": 1},
	{"q": "Wer ist für die Brandbekämpfung im Entstehungsstadium ausgebildet?", "a": ["Brandschutzhelfer", "Der Kantinenchef", "Niemand"], "c": 0},
	{"q": "Wohin richtest du die Düse beim Löschen?", "a": ["In die Flammenspitzen", "Auf den Brandherd (die Glut)", "In die Luft"], "c": 1},
	{"q": "Wie öffnet sich ein Notausgang?", "a": ["Nur mit Schlüssel", "Jederzeit von innen ohne Schlüssel", "Nur mit Code"], "c": 1},
]


static func _quiz() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var state := {"i": 0, "right": 0, "qs": []}
	var title := UiTheme.label("", 15, UiTheme.C_GREY)
	var q := _wrap("", 19, UiTheme.C_YELLOW, 560)
	var answers := VBoxContainer.new()
	answers.add_theme_constant_override("separation", 6)
	var feedback := _wrap("", 15, UiTheme.C_WHITE, 560)
	v.add_child(title)
	v.add_child(q)
	v.add_child(answers)
	v.add_child(feedback)
	var render := [Callable()]
	var start := func() -> void:
		var pool := QUIZ.duplicate()
		pool.shuffle()
		state["qs"] = pool.slice(0, 10)
		state["i"] = 0
		state["right"] = 0
		render[0].call()
	render[0] = func() -> void:
		for c in answers.get_children():
			c.queue_free()
		feedback.text = ""
		var i: int = state["i"]
		if i >= 10:
			var r: int = state["right"]
			title.text = "Ergebnis"
			q.text = "%d von 10 richtig!%s" % [r, "  Neuer Rekord!" if r > Game.quiz_best else ""]
			if r > Game.quiz_best:
				Game.quiz_best = r
				Game.save_game()
			if r == 10 and Game.unlock("quizmeister"):
				feedback.text = "Neuer Erfolg: Quizmeister!"
			else:
				feedback.text = "Dein Rekord: %d von 10." % Game.quiz_best
			var again := UiTheme.button("Neue Runde", Vector2(200, 36))
			again.pressed.connect(start)
			answers.add_child(again)
			return
		var item: Dictionary = state["qs"][i]
		title.text = "Frage %d von 10 · richtig: %d · Rekord: %d" % [i + 1, state["right"], Game.quiz_best]
		q.text = str(item["q"])
		for k in (item["a"] as Array).size():
			var b := UiTheme.button("%d) %s" % [k + 1, item["a"][k]], Vector2(560, 34))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				for c in answers.get_children():
					(c as Button).disabled = true
				var ok := k == int(item["c"])
				if ok:
					state["right"] = int(state["right"]) + 1
					Sfx.play("success", 1.2, -8.0)
					feedback.add_theme_color_override("font_color", UiTheme.C_GREEN)
					feedback.text = "Richtig!"
				else:
					Sfx.play("ui_error")
					feedback.add_theme_color_override("font_color", UiTheme.C_RED)
					feedback.text = "Leider falsch. Richtig ist: %s" % item["a"][int(item["c"])]
				var nx := UiTheme.button("Weiter", Vector2(140, 34))
				nx.pressed.connect(func() -> void:
					state["i"] = int(state["i"]) + 1
					render[0].call())
				answers.add_child(nx))
			answers.add_child(b)
	start.call()
	return v


static func _bso() -> Control:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(520, 0)
	r.text = "[color=#fcbf49][b]Brandschutzordnung Teil A[/b][/color]\n\n[color=#f77f00]1. Ruhe bewahren[/color]\n[color=#f77f00]2. Brand melden[/color] (Notruf 112, Druckknopfmelder)\n[color=#f77f00]3. In Sicherheit bringen[/color] (Fluchtwegen folgen, kein Aufzug)\n[color=#f77f00]4. Löschversuch unternehmen[/color] (nur ohne Eigengefährdung)\n\n[color=#fcbf49][b]Die W-Fragen beim Notruf[/b][/color]\nWo brennt es? Was ist passiert? Wie viele Verletzte? Wer meldet? Auf Rückfragen warten.\n\n[color=#fcbf49][b]Brandklassen[/b][/color]\n[color=#f77f00]A[/color] feste Stoffe (Holz, Papier)\n[color=#f77f00]B[/color] flüssige Stoffe (Lösungsmittel)\n[color=#f77f00]C[/color] Gase\n[color=#f77f00]D[/color] Metalle\n[color=#f77f00]F[/color] Speisefette und Speiseöle\nElektrogeräte haben keine eigene Klasse: erst Strom aus, dann passenden Löscher mit Spannungsangabe wählen (zum Beispiel CO2).\n\n[color=#fcbf49][b]Das Branddreieck[/b][/color]\nEin Feuer braucht Brennstoff, Sauerstoff und Zündquelle. Nimmst du eines davon weg, erlischt es.\n\n[color=#fcbf49][b]Im Alltag[/b][/color]\n- Fluchtwege und Feuerlöscher frei halten\n- Brandschutztüren nie mit einem Keil offen halten\n- Beschädigte Akkus in die Quarantänebox\n- Benutzte Löscher nicht zurückhängen, sondern melden"
	return _scroll(r)


static func _credits() -> Control:
	return _scroll(CreditsPanel.new())
