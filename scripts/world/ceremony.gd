class_name Ceremony
extends Node
## Abschlussfeier in der Lobby, wenn alle acht Einsätze geschafft sind:
## Frau Funke hält eine Rede, alle aus den Einsätzen kommen vorbei, es gibt die Urkunde,
## und am Ende meldet sich der Entwickler per Videoanruf.

const N := Vector3(0, 0, -1)
const S := Vector3(0, 0, 1)
const WEBSITE_URL := "https://vensin.dev"
const GITHUB_URL := "https://github.com/vxnsin"

var lobby: WorldBuilder
var player: Player
var hud: Hud
var _host: Interactable
var _guests: Array = []
var _confetti: CPUParticles3D
var _call_screen: Node3D
var _layer: CanvasLayer
var done: Callable


func start(l: WorldBuilder, p: Player, h: Hud, original_funke: Node3D, finished: Callable) -> void:
	lobby = l
	player = p
	hud = h
	done = finished
	player.set_controls(false)
	_layer = CanvasLayer.new()
	_layer.layer = 40
	add_child(_layer)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(black)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.6)
	tw.tween_callback(func() -> void:
		original_funke.visible = false
		original_funke.collision_layer = 0
		_build_party()
		player.global_position = Vector3(0, 0.05, 0.9)
		player.look_at_point(Vector3(0, 1.45, -2.3)))
	tw.tween_interval(0.3)
	tw.tween_property(black, "color:a", 0.0, 0.8)
	tw.tween_callback(func() -> void:
		black.queue_free()
		Sfx.play("fanfare", 1.0, -2.0)
		_speech())


# ---------------------------------------------------------------- Aufbau
func _build_party() -> void:
	# Gastgeberin vor dem Empfang
	_host = lobby.place("figur_frau_funke", Vector3(0, 0, -2.35), S, "floor", "")
	var head := lobby.load_model("figur_frau_funke_kopf")
	head.position = Vector3(0, 1.5, 0)
	(_host.get_child(0) as Node3D).add_child(head)
	# Gäste aus den Einsätzen im Halbkreis
	var g := [
		["figur_azubi", Vector3(-1.5, 0, -1.9)], ["figur_kollegin", Vector3(-2.3, 0, -1.1)], ["figur_ersthelfer", Vector3(-2.6, 0, -0.2)],
		["figur_feuerwehr", Vector3(1.5, 0, -1.9)], ["figur_feuerwehr_trupp", Vector3(2.3, 0, -1.1)],
	]
	for e: Array in g:
		var pos: Vector3 = e[1]
		var face := (Vector3(0, 0, 0.2) - pos)
		face.y = 0.0
		var n := lobby.place(str(e[0]), pos, face.normalized(), "floor", "")
		_guests.append(n)
	# Banner, das von der Decke hängt
	var bl := lobby.sign_plate("HERZLICHEN GLÜCKWUNSCH, %s!" % Game.player_name.to_upper(), Vector3(0, 2.62, -2.95), S, 0.15, "header")
	var half := (bl.get_parent() as Node3D)
	var bw := combined_w(half)
	for sx in [-1.0, 1.0]:
		var x: float = sx * (bw * 0.5 - 0.15)
		lobby.cable([Vector3(x, 2.7, -2.93), Vector3(x, 3.2, -2.93)], Color("2a2c31"), 0.012)
	bl.set_meta("audit_skip", true)
	# Luftballons an den Gästen
	var cols := [Color("d62828"), Color("fcbf49"), Color("2b6cb0"), Color("2a9d4f"), Color("f77f00")]
	for i in 6:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.38
		sm.radial_segments = 8
		sm.rings = 4
		b.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[i % cols.size()]
		b.material_override = m
		var spots := [Vector3(-3.0, 0, -2.4), Vector3(-2.4, 0, -2.7), Vector3(-1.9, 0, -2.9), Vector3(1.9, 0, -2.9), Vector3(2.4, 0, -2.7), Vector3(3.0, 0, -2.4)]
		var bx: float = spots[i].x
		var bz: float = spots[i].z
		b.position = Vector3(bx, 2.05 + (i % 2) * 0.25, bz)
		lobby.add_child(b)
		lobby.cable([b.position - Vector3(0, 0.19, 0), Vector3(bx + 0.05, 1.0, bz)], Color("f1f1ec"), 0.006)
		var bob := create_tween().set_loops()
		bob.tween_property(b, "position:y", b.position.y + 0.06, 1.2 + i * 0.1).set_trans(Tween.TRANS_SINE)
		bob.tween_property(b, "position:y", b.position.y, 1.2 + i * 0.1).set_trans(Tween.TRANS_SINE)
	# Konfetti
	_confetti = CPUParticles3D.new()
	_confetti.position = Vector3(0, 3.05, -1.0)
	_confetti.amount = 260
	_confetti.lifetime = 4.0
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = Vector3(3.2, 0.05, 2.2)
	_confetti.direction = Vector3(0, -1, 0)
	_confetti.initial_velocity_min = 0.2
	_confetti.initial_velocity_max = 0.6
	_confetti.gravity = Vector3(0, -0.9, 0)
	_confetti.angular_velocity_min = -200.0
	_confetti.angular_velocity_max = 200.0
	var pm := BoxMesh.new()
	pm.size = Vector3(0.05, 0.005, 0.03)
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material = pmat
	_confetti.mesh = pm
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	grad.colors = PackedColorArray([Color("d62828"), Color("fcbf49"), Color("2b6cb0"), Color("2a9d4f"), Color("f77f00"), Color("e07aa0")])
	_confetti.color_initial_ramp = grad
	lobby.add_child(_confetti)


# ---------------------------------------------------------------- Ablauf
func _say(who: String, lines: Array, then: Callable, blip: String = "dialog_blip") -> void:
	player.set_controls(false)
	hud.show_dialog(who, lines, blip)
	hud.dialog_finished.connect(func() -> void:
		player.set_controls(false)
		then.call(), CONNECT_ONE_SHOT)


func _speech() -> void:
	var nm := Game.player_name
	_say("Frau Funke", ["Alle mal herhören! Heute feiern wir jemand ganz Besonderen: %s!" % nm,
		"Acht Einsätze. Gefahren entdeckt, Akkus aussortiert, Fettbrand gelöscht, Kollegen gerettet und die Feuerwehr eingewiesen.",
		"Ich habe in all den Jahren selten jemanden gesehen, der so schnell gelernt hat. Ich bin wirklich stolz auf dich.",
		"Darum überreiche ich dir jetzt ganz offiziell deine Urkunde!"], func() -> void:
			Sfx.play("stamp")
			_certificate(_guest_talks), "dialog_blip_high")


func _guest_talks() -> void:
	var talks := [
		["Tim, Azubi", "Danke, dass du mir alles gezeigt hast! Ich weiß jetzt sogar, warum man CO2 bei Elektrobränden nimmt."],
		["Kollegin aus dem Lager", "Ohne deine Warnung beim Akkubrand wäre ich nicht so schnell draußen gewesen. Danke!"],
		["Sanitäter Paul", "Und bei der Ersten Hilfe hast du einen kühlen Kopf behalten. Das schaffen nicht viele!"],
		["Einsatzleiter Feuerwehr", "So eine klare Einweisung wie bei dir in der Nachtschicht wünschen wir uns bei jedem Einsatz. Respekt!"],
		["Löschi", "Und ich? Ich bin sooo stolz auf dich! Ich hab doch gesagt, zusammen kriegen wir das hin!"],
	]
	var i := [0]
	var step := [Callable()]
	step[0] = func() -> void:
		if i[0] >= talks.size():
			_say("Frau Funke", ["Moment, da klingelt mein Tablet ... Ein Videoanruf. Ich glaube, der ist für dich, %s!" % Game.player_name], _video_call, "dialog_blip_high")
			return
		var t: Array = talks[i[0]]
		if i[0] < _guests.size() - 1:
			_hop(_guests[i[0]])
		i[0] += 1
		_say(str(t[0]), [str(t[1])], step[0], "dialog_blip_low" if str(t[0]) == "Löschi" else "dialog_blip")
	step[0].call()


func _hop(n: Node3D) -> void:
	var y := n.position.y
	var tw := create_tween()
	tw.tween_property(n, "position:y", y + 0.25, 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:y", y, 0.2).set_ease(Tween.EASE_IN)


func _video_call() -> void:
	# Großer Bildschirm auf einem Rollständer fährt herein
	_call_screen = Node3D.new()
	lobby.add_child(_call_screen)
	_call_screen.position = Vector3(1.45, 0, -0.35)
	_call_screen.rotation.y = WorldBuilder.yaw_for(Vector3(-0.9, 0, 0.75).normalized())
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("1d1f23")
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("8d9199")
	for b: Array in [[Vector3(0.9, 0.04, 0.5), Vector3(0, 0.06, 0), metal], [Vector3(0.06, 1.2, 0.06), Vector3(0, 0.66, 0), metal],
			[Vector3(1.5, 1.0, 0.06), Vector3(0, 1.62, 0), dark]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.material_override = b[2]
		mi.position = b[1]
		_call_screen.add_child(mi)
	for wx in [-0.4, 0.4]:
		for wz in [-0.2, 0.2]:
			var wh := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.06, 0.06, 0.06)
			wh.mesh = wm
			wh.material_override = dark
			wh.position = Vector3(wx, 0.03, wz)
			_call_screen.add_child(wh)
	var scr := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.4, 0.9)
	scr.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("142033")
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr.material_override = sm
	scr.position = Vector3(0, 1.62, -0.032)
	scr.rotation.y = PI
	_call_screen.add_child(scr)
	var av := Sprite3D.new()
	av.texture = load("res://assets/ui/avatar.png")
	av.pixel_size = 0.64 / maxf(float(av.texture.get_height()), 1.0)
	av.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	av.shaded = false
	av.position = Vector3(0, 1.7, -0.036)
	av.rotation.y = PI
	_call_screen.add_child(av)
	var cap := Label3D.new()
	cap.text = "● LIVE · Videoanruf · Vensin"
	cap.font_size = 64
	cap.pixel_size = 0.07 / 64.0
	cap.modulate = Color("f1f1ec")
	cap.position = Vector3(0, 1.24, -0.037)
	cap.rotation.y = PI
	cap.shaded = false
	_call_screen.add_child(cap)
	var start := _call_screen.position
	_call_screen.position = start + Vector3(2.0, 0, 0.6)
	Sfx.play("phone_dial")
	var tw := create_tween()
	tw.tween_property(_call_screen, "position", start, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		player.look_at_point(Vector3(start.x, 1.55, start.z))
		Sfx.play("dialog_blip_high")
		_developer())


func _developer() -> void:
	var nm := Game.player_name
	_say("Luis (Vensin) · Entwickler", ["Hi %s! Ich bin Luis, alias Vensin. Ich habe dieses Spiel ganz allein gebaut: die Welt, die Missionen, die Musik, einfach alles." % nm,
		"Danke, dass du Lass nichts anbrennen bis zum Ende gespielt hast! Das bedeutet mir echt viel.",
		"Ich hoffe, du nimmst etwas mit ins echte Leben: Rauchmelder testen, Fluchtwege freihalten und im Notfall sofort die 112.",
		"Wenn du Lust hast, schau dir auch meine anderen Projekte an: auf vensin.dev und auf GitHub unter vxnsin.",
		"Bis bald, und denk dran: Lass nichts anbrennen!"], _links)


func _links() -> void:
	if OS.get_environment("LNA_DEBUG") == "ceremony_auto":
		_finale()
		return
	hud.choose_box("Meine anderen Projekte", ["vensin.dev öffnen", "GitHub öffnen", "Weiterfeiern!"], func(i: int) -> void:
		if i == 0:
			OS.shell_open(WEBSITE_URL)
			_links()
		elif i == 1:
			OS.shell_open(GITHUB_URL)
			_links()
		else:
			_finale())


func _finale() -> void:
	if _call_screen:
		var tw := create_tween()
		tw.tween_property(_call_screen, "position", _call_screen.position + Vector3(2.0, 0, 0.6), 1.2)
		tw.tween_callback(_call_screen.queue_free)
	Sfx.play("fanfare", 1.0, -4.0)
	if _confetti:
		_confetti.restart()
	_say("Frau Funke", ["So, und jetzt wird gefeiert! Es gibt Kuchen in der Kaffeeecke.",
		"Und %s: Du kannst jederzeit zurückkommen und alle Einsätze noch einmal spielen. Vielleicht holst du ja noch mehr Sterne!" % Game.player_name], func() -> void:
			Game.ceremony_done = true
			var fresh := Game.unlock("gefeiert")
			Game.save_game()
			if fresh:
				hud.notify("star", "Erfolg: Ausgezeichnet!", "Bei der Abschlussfeier die Urkunde bekommen.")
			for gn: Node3D in _guests:
				var talk := ["Herzlichen Glückwunsch!", "Super gemacht!", "Auf dich!", "Glückwunsch, Profi!", "Respekt!"]
				(gn as Interactable).prompt_text = "Gratulieren lassen"
				(gn as Interactable).interacted.connect(func(_p: Node) -> void:
					_hop(gn)
					hud.toast(talk[randi() % talk.size()], 2.5))
			player.set_controls(true)
			if done.is_valid():
				done.call(), "dialog_blip_high")


# ---------------------------------------------------------------- Urkunde
func _certificate(then: Callable) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.07, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var paper := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("f6edd3")
	ps.border_color = Color("b8860b")
	ps.set_border_width_all(8)
	ps.content_margin_left = 40
	ps.content_margin_right = 40
	ps.content_margin_top = 22
	ps.content_margin_bottom = 22
	ps.shadow_color = Color(0, 0, 0, 0.5)
	ps.shadow_size = 16
	paper.add_theme_stylebox_override("panel", ps)
	c.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(620, 0)
	paper.add_child(v)
	var ink := Color("2b2118")
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 14)
	top.add_child(PixelIcons.rect("flame", 34))
	top.add_child(_lbl("URKUNDE", 40, Color("8c1c1c")))
	top.add_child(PixelIcons.rect("flame", 34))
	v.add_child(top)
	v.add_child(_lbl("BrandNeu Versand GmbH · Brandschutz-Ausbildung", 14, Color("6b5a3a")))
	v.add_child(_line(Color("b8860b")))
	v.add_child(_lbl("Hiermit wird bestätigt, dass", 16, ink))
	v.add_child(_lbl(Game.player_name, 36, Color("1f2a44")))
	var t := _lbl("alle acht Brandschutz-Einsätze erfolgreich abgeschlossen hat und ab heute offiziell ausgezeichnet ist als", 16, ink)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(600, 0)
	v.add_child(t)
	v.add_child(_lbl("BRANDSCHUTZ-PROFI", 28, Color("c4560a")))
	v.add_child(_lbl("Stempel %d von %d  ·  Erfolge %d von %d" % [Game.stamp_count(), Game.mission_count(), Game.achievements.size() + 1, Game.ACHIEVEMENTS.size()], 15, Color("6b5a3a")))
	v.add_child(_line(Color("b8860b")))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	var left := VBoxContainer.new()
	left.add_child(_lbl(Time.get_date_string_from_system().split("-")[2] + "." + Time.get_date_string_from_system().split("-")[1] + "." + Time.get_date_string_from_system().split("-")[0], 15, ink))
	left.add_child(_lbl("Datum", 11, Color("8a7a5a")))
	foot.add_child(left)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var seal := PanelContainer.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color("c62828")
	ss.set_corner_radius_all(30)
	ss.content_margin_left = 12
	ss.content_margin_right = 12
	ss.content_margin_top = 8
	ss.content_margin_bottom = 8
	seal.add_theme_stylebox_override("panel", ss)
	seal.add_child(PixelIcons.rect("star", 30, Color("fcbf49")))
	foot.add_child(seal)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	var right := VBoxContainer.new()
	right.add_child(_lbl("F. Funke", 18, Color("1f2a44")))
	right.add_child(_lbl("Brandschutzbeauftragte", 11, Color("8a7a5a")))
	foot.add_child(right)
	v.add_child(foot)
	var btn := UiTheme.big_button("Danke!", Vector2(200, 46), UiTheme.C_GREEN, 20)
	var bc := CenterContainer.new()
	bc.add_child(btn)
	v.add_child(bc)
	paper.pivot_offset = Vector2(350, 250)
	paper.scale = Vector2(0.6, 0.6)
	paper.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(paper, "scale", Vector2.ONE, 0.45)
	tw.tween_property(paper, "modulate:a", 1.0, 0.25)
	Sfx.play("success")
	btn.pressed.connect(func() -> void:
		layer.queue_free()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		then.call())
	if OS.get_environment("LNA_DEBUG") == "ceremony_auto":
		get_tree().create_timer(1.0).timeout.connect(func() -> void: btn.pressed.emit())


func _lbl(text: String, size: int, col: Color) -> Label:
	var l := UiTheme.label(text, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _line(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0, 3)
	return r


func combined_w(n: Node3D) -> float:
	return lobby.combined_aabb(n, lobby).size.x
