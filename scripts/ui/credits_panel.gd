class_name CreditsPanel
extends VBoxContainer
## Credits: Autor mit 8-Bit-Profilbild, Links, Danksagung, Werkzeuge, Lizenzen, KI-Hinweis.
## Wird im Hauptmenü und in FireOS benutzt. Namen und Links stehen oben als Konstanten.

const AUTHOR_NAME := "Luis Kanzewitsch"
const AUTHOR_HANDLE := "Vensin"
const AUTHOR_ROLE := "Idee, Konzept, Code, Design und Auszubildender im E-Commerce"
const WEBSITE := "vensin.dev"
const WEBSITE_URL := "https://vensin.dev"
const GITHUB := "github.com/vxnsin"
const GITHUB_URL := "https://github.com/vxnsin"
const REPO_URL := "https://github.com/vxnsin/lass-nichts-anbrennen-v2"
const AVATAR := "res://assets/ui/avatar_8bit.png"


func _init() -> void:
	add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_BG, UiTheme.C_YELLOW, 3, 3))
	head.add_child(frame)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(96, 96)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(AVATAR):
		tr.texture = load(AVATAR)
	frame.add_child(tr)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 2)
	head.add_child(who)
	who.add_child(UiTheme.label("%s (%s)" % [AUTHOR_NAME, AUTHOR_HANDLE], 22, UiTheme.C_YELLOW))
	var role := UiTheme.label(AUTHOR_ROLE, 14, UiTheme.C_CREAM)
	role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role.custom_minimum_size = Vector2(300, 0)
	who.add_child(role)
	who.add_child(_link("Website  ", WEBSITE, WEBSITE_URL))
	who.add_child(_link("GitHub   ", GITHUB, GITHUB_URL))

	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(430, 0)
	r.meta_clicked.connect(func(meta: Variant) -> void: OS.shell_open(str(meta)))
	r.text = "[color=#fcbf49]Das Projekt[/color]\nBeitrag der Klasse WEC10A zum Kreativwettbewerb „Jugend will sich-er-leben“ 2026/27 mit dem Jahresthema Brandschutz in Ausbildung und Beruf. Quelltext offen auf [url=%s]GitHub[/url].\n\n[color=#fcbf49]Danke an[/color]\n- die Klasse WEC10A\n- das Programm Jugend will sich-er-leben der DGUV, dessen Unterrichtskonzept die fachliche Grundlage aller Texte ist\n- Frau Funke, Löschi und die BrandNeu Versand GmbH (alle erfunden)\n\n[color=#fcbf49]Gebaut mit[/color]\nGodot Engine 4, Blender, Python. Alle Modelle, Texturen, Sounds und die Musik sind selbst erzeugt, im 8-Bit-Stil.\n\n[color=#fcbf49]KI-Nutzung[/color]\nBei Planung und Code hat Claude (Anthropic) geholfen. Idee, Konzept, Entscheidungen und Prüfung liegen beim Projektteam.\n\n[color=#fcbf49]Lizenz[/color]\nCode: MIT. Eigene Assets und Texte: CC BY 4.0.\n\n[color=#8d9199]Dieses Projekt steht in keiner Verbindung zur DGUV, zur BGHW oder zu Mojang und Microsoft.[/color]" % REPO_URL
	add_child(r)


func _link(prefix: String, shown: String, url: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_child(UiTheme.label(prefix, 14, UiTheme.C_GREY))
	var b := LinkButton.new()
	b.text = shown
	b.uri = url
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("font_color", UiTheme.C_ORANGE)
	b.add_theme_color_override("font_hover_color", UiTheme.C_YELLOW)
	b.add_theme_font_size_override("font_size", 14)
	b.mouse_entered.connect(func() -> void: Sfx.play("ui_hover"))
	b.pressed.connect(func() -> void: Sfx.play("ui_click"))
	h.add_child(b)
	return h
