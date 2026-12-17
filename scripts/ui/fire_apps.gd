class_name FireApps
extends RefCounted
## Inhalte der FireOS-Programme. Jede Funktion liefert ein Control für ein Fenster.

const APPS: Array = [
	{"id": "missions", "name": "Missionen", "glyph": "M", "color": "d62828", "size": Vector2(560, 400)},
	{"id": "pass", "name": "Brandschutz-Pass", "glyph": "P", "color": "2a9d4f", "size": Vector2(520, 340)},
	{"id": "bso", "name": "Brandschutz-ordnung", "glyph": "B", "color": "f77f00", "size": Vector2(580, 420)},
	{"id": "mail", "name": "Postfach", "glyph": "@", "color": "2b6cb0", "size": Vector2(620, 380)},
	{"id": "settings", "name": "Einstellungen", "glyph": "E", "color": "8d9199", "size": Vector2(340, 280)},
	{"id": "credits", "name": "Über FireOS", "glyph": "i", "color": "7b5ea7", "size": Vector2(520, 440)},
]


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


static func _missions() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var head := UiTheme.label("Deine Missionen · %d von 5 Stempeln" % Game.stamp_count(), 16, UiTheme.C_YELLOW)
	v.add_child(head)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	for i in Game.MISSIONS.size():
		var m: Dictionary = Game.MISSIONS[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_BG, UiTheme.C_GREY, 2, 6))
		var cv := VBoxContainer.new()
		card.add_child(cv)
		var done: bool = Game.stamps[i]
		var state := "BESTANDEN" if done else "Bald verfügbar"
		var tl := UiTheme.label("%s  %s  ·  %s" % [m["id"], m["titel"], m["ort"]], 15, UiTheme.C_ORANGE)
		cv.add_child(tl)
		var tx := UiTheme.label(str(m["text"]), 13, UiTheme.C_WHITE)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size = Vector2(480, 0)
		cv.add_child(tx)
		cv.add_child(UiTheme.label("Lernziel: %s" % m["modul"], 12, UiTheme.C_GREY))
		cv.add_child(UiTheme.label("Status: %s" % state, 13, UiTheme.C_GREEN if done else UiTheme.C_YELLOW))
		list.add_child(card)
	v.add_child(_scroll(list))
	return v


static func _pass() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UiTheme.label("BRANDSCHUTZ-PASS", 22, UiTheme.C_YELLOW))
	v.add_child(UiTheme.label("Name: %s" % Game.player_name, 16, UiTheme.C_WHITE))
	v.add_child(UiTheme.label("Ausbildungsbetrieb: BrandNeu Versand GmbH", 14, UiTheme.C_CREAM))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 8)
	for i in 5:
		var done: bool = Game.stamps[i]
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(86, 96)
		p.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_BG, UiTheme.C_GREEN if done else UiTheme.C_GREY, 3, 4))
		var c := VBoxContainer.new()
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(c)
		var l1 := UiTheme.label("M%d" % (i + 1), 20, UiTheme.C_WHITE)
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l1)
		var l2 := UiTheme.label("OK!" if done else "leer", 16, UiTheme.C_GREEN if done else UiTheme.C_GREY)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l2)
		g.add_child(p)
	v.add_child(g)
	var n := Game.stamp_count()
	v.add_child(UiTheme.label("%d von 5 Stempeln" % n, 16, UiTheme.C_YELLOW))
	var hint := UiTheme.label("Mit allen fünf Stempeln startet das Abschlusszertifikat.", 13, UiTheme.C_GREY)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(460, 0)
	v.add_child(hint)
	return v


static func _bso() -> Control:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(520, 0)
	r.text = "[color=#fcbf49][b]Brandschutzordnung Teil A[/b][/color]\n\n[color=#f77f00]1. Ruhe bewahren[/color]\n[color=#f77f00]2. Brand melden[/color] (Notruf 112, Druckknopfmelder)\n[color=#f77f00]3. In Sicherheit bringen[/color] (Fluchtwegen folgen, kein Aufzug)\n[color=#f77f00]4. Löschversuch unternehmen[/color] (nur ohne Eigengefährdung)\n\n[color=#fcbf49][b]Die W-Fragen beim Notruf[/b][/color]\nWo brennt es? Was ist passiert? Wie viele Verletzte? Wer meldet? Auf Rückfragen warten.\n\n[color=#fcbf49][b]Brandklassen[/b][/color]\n[color=#f77f00]A[/color] feste Stoffe (Holz, Papier)\n[color=#f77f00]B[/color] flüssige Stoffe (Lösungsmittel)\n[color=#f77f00]C[/color] Gase\n[color=#f77f00]D[/color] Metalle\n[color=#f77f00]F[/color] Speisefette und Speiseöle\nElektrogeräte haben keine eigene Klasse: erst Strom aus, dann passenden Löscher mit Spannungsangabe wählen (zum Beispiel CO2).\n\n[color=#fcbf49][b]Das Branddreieck[/b][/color]\nEin Feuer braucht Brennstoff, Sauerstoff und Zündquelle. Nimmst du eines davon weg, erlischt es.\n\n[color=#fcbf49][b]Im Alltag[/b][/color]\n- Fluchtwege und Feuerlöscher frei halten\n- Brandschutztüren nie mit einem Keil offen halten\n- Beschädigte Akkus in die Quarantänebox\n- Benutzte Löscher nicht zurückhängen, sondern melden"
	return _scroll(r)


static func _mail() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var mails: Array = [
		{"von": "Frau Funke", "betreff": "Willkommen im Team!", "text": "Hallo %s,\n\nschön, dass du da bist! In den nächsten Wochen zeige ich dir, wie wir bei der BrandNeu Versand GmbH für Brandschutz sorgen. Fehler sind erlaubt, ich erkläre dir danach immer, warum.\n\nDeine erste Aufgabe: Schau dir die Missionen an und sprich mit Löschi.\n\nBeste Grüße\nFrau Funke\nBrandschutzbeauftragte" % Game.player_name},
		{"von": "IT-Support", "betreff": "Dein FireOS-Zugang", "text": "Dein Zugang ist freigeschaltet. Die Programme findest du auf dem Desktop. Mit Esc oder über das Startmenü fährst du den Rechner wieder herunter.\n\nWichtig: Mehrfachsteckdosen nicht hintereinander stecken und Ladegeräte nie auf Papier legen!"},
		{"von": "Löschi", "betreff": "Tipp des Tages", "text": "Hi! Der wichtigste Satz heute:\n\nRuhe bewahren, Brand melden, in Sicherheit bringen, Löschversuch unternehmen.\n\nUnd: Beim Löschen immer mit dem Rücken zum Fluchtweg!"},
	]
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(190, 0)
	h.add_child(left)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(body)
	var show := func(i: int) -> void:
		var m: Dictionary = mails[i]
		body.text = "[color=#fcbf49][b]%s[/b][/color]\n[color=#8d9199]Von: %s[/color]\n\n%s" % [m["betreff"], m["von"], m["text"]]
	for i in mails.size():
		var b := UiTheme.button("%s\n%s" % [mails[i]["von"], mails[i]["betreff"]])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(show.bind(i))
		left.add_child(b)
	show.call(0)
	return h


static func _credits() -> Control:
	return _scroll(CreditsPanel.new())
