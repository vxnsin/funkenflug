class_name CreditsPanel
extends VBoxContainer
## Credits: Autor mit 8-Bit-Profilbild, Links, Danksagung, Werkzeuge, Lizenzen, KI-Hinweis.
## Wird im Hauptmenü und in FireOS benutzt. Namen und Links stehen oben als Konstanten.

const AUTHOR_NAME := "Luis Kanzewitsch"
const AUTHOR_HANDLE := "Vensin"
const AUTHOR_ROLE := "Ein Spiel, komplett allein gemacht"
const WEBSITE := "vensin.dev"
const WEBSITE_URL := "https://vensin.dev"
const GITHUB := "github.com/vxnsin"
const GITHUB_URL := "https://github.com/vxnsin"
const REPO_URL := "https://github.com/vxnsin/lass-nichts-anbrennen-v2"
const AVATAR := "res://assets/ui/avatar.png"


func _init() -> void:
	add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.C_BG, UiTheme.C_YELLOW, 4, 3))
	head.add_child(frame)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(128, 128)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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

	_card("Über mich", UiTheme.C_ORANGE,
		"Hi, ich bin Vensin! Dieses Spiel habe ich ganz allein gebaut: die Idee, die Geschichte, den Code, die 3D-Modelle, die Pixel-Grafik und sogar die Musik. Ein Team gibt es nicht, nur mich und ziemlich viele lange Abende.")
	_card("Das Projekt", UiTheme.C_RED,
		"Mein Beitrag zum Kreativwettbewerb „Jugend will sich-er-leben“ 2026/27. Das Thema: Brandschutz in Ausbildung und Beruf. Den kompletten Quelltext findest du offen auf [url=%s]GitHub[/url]." % REPO_URL)
	_card("Danke an", Color("2a9d4f"),
		"• das Programm „Jugend will sich-er-leben“ der DGUV. Dessen Unterrichtsmaterial ist die fachliche Grundlage für alle Texte im Spiel.\n• Frau Funke, Löschi und die BrandNeu Versand GmbH. Die gibt es zwar nicht wirklich, aber sie haben super mitgespielt.")
	_card("Gebaut mit", Color("2f7fc1"),
		"Godot Engine, Blender und Python. Alle Modelle, Texturen, Sounds und die Musik habe ich selbst erstellt.")
	_card("KI-Nutzung", Color("8e5bd0"),
		"Bei Planung und Code hat mir Claude (Anthropic) geholfen. Idee, Entscheidungen und die Prüfung von allem lagen bei mir.")
	_card("Lizenz", UiTheme.C_GREY,
		"Code: MIT. Eigene Grafiken, Sounds und Texte: CC BY 4.0.\n[color=#8d9199]Dieses Projekt hat keine Verbindung zur DGUV oder zur BGHW.[/color]")


func _card(heading: String, col: Color, body: String) -> void:
	var p := PanelContainer.new()
	var sb := UiTheme.box(Color(0.16, 0.15, 0.2, 0.95), col.darkened(0.3), 2, 10)
	sb.border_width_left = 8
	sb.border_color = col
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(UiTheme.label(heading, 17, col.lightened(0.25)))
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(480, 0)
	r.add_theme_font_size_override("normal_font_size", 14)
	r.meta_clicked.connect(func(meta: Variant) -> void: OS.shell_open(str(meta)))
	r.text = body
	v.add_child(r)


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
