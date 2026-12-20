class_name MissionBase
extends WorldBuilder
## Gemeinsame Grundlage aller Missionen: Raum, Spieler, Kopfzeile mit Aufgaben und Zeit, Dialoge,
## Auswahlfenster, Quiz, Feuer mit Löschregeln, Ergebnis mit Stempel.

const N := Vector3(0, 0, -1)
const S := Vector3(0, 0, 1)
const W := Vector3(-1, 0, 0)
const E := Vector3(1, 0, 0)

const HELD_NAMES := {
	"wasser": "Wasserlöscher", "schaum": "Schaumlöscher", "co2": "CO2-Löscher", "abc": "ABC-Pulverlöscher",
	"fett": "Fettbrandlöscher", "decke": "Löschdecke", "deckel": "Metalldeckel", "eimer": "Eimer Wasser",
}
const HELD_MODELS := {
	"wasser": "item_feuerloescher_wasser", "schaum": "item_feuerloescher_schaum", "co2": "item_feuerloescher_co2",
	"abc": "item_feuerloescher_abc", "fett": "item_feuerloescher_fett", "decke": "item_loeschdecke",
}
## Welche Löschmittel passen zu welcher Brandklasse? "ok" = löscht, sonst die Erklärung, warum nicht.
const RULES := {
	"A": {
		"wasser": "ok", "schaum": "ok", "abc": "ok", "decke": "ok", "deckel": "ok",
		"co2": "CO2 verfliegt schnell. Bei einem Glutbrand wie Papier flammt es gleich wieder auf. Besser: Wasser, Schaum oder ABC-Pulver.",
		"fett": "Ein Fettbrandlöscher ist nur für brennendes Speiseöl und Speisefett gemacht, hier ist er die falsche Wahl.",
	},
	"B": {
		"schaum": "ok", "abc": "ok", "co2": "ok",
		"wasser": "Wasser verteilt die brennende Flüssigkeit nur weiter. Nimm Schaum, ABC-Pulver oder CO2.",
		"decke": "Eine Löschdecke ist für kleine Brände an Menschen und im Haushalt. Bei brennenden Flüssigkeiten nimmst du Schaum, ABC-Pulver oder CO2.",
		"fett": "Der Fettbrandlöscher ist nur für Speisefett und Speiseöl. Hier passt Schaum, ABC-Pulver oder CO2.",
		"deckel": "Der Deckel ist zu klein für so viel brennende Flüssigkeit.",
	},
	"C": {
		"abc": "ok",
		"wasser": "Solange Gas nachströmt, brennt es weiter. Erst die Gaszufuhr schließen!",
		"schaum": "Gasbrände löscht man nur, wenn die Gaszufuhr geschlossen ist.",
		"co2": "Gasbrände löscht man nur, wenn die Gaszufuhr geschlossen ist.",
		"decke": "Gasbrände löscht man nur, wenn die Gaszufuhr geschlossen ist.",
		"fett": "Gasbrände löscht man nur, wenn die Gaszufuhr geschlossen ist.",
		"deckel": "Gasbrände löscht man nur, wenn die Gaszufuhr geschlossen ist.",
	},
	"E": {
		"co2": "ok", "abc": "ok",
		"wasser": "STROMSCHLAG! Wasser leitet Strom. Bei Elektrobränden nimmst du CO2 oder ABC-Pulver, am besten zuerst den Stecker ziehen.",
		"schaum": "Schaum enthält Wasser und leitet Strom. Nimm CO2 oder ABC-Pulver.",
		"decke": "Eine Löschdecke ist für Elektrogeräte unter Spannung keine gute Wahl. Nimm CO2 oder ABC-Pulver.",
		"fett": "Der Fettbrandlöscher ist nur für Speisefett und Speiseöl.",
		"deckel": "Der Deckel passt nicht auf ein Elektrogerät.",
	},
	"F": {
		"fett": "ok", "decke": "ok", "deckel": "ok",
		"wasser": "FETTEXPLOSION! Wasser verdampft sofort und reißt brennendes Fett als Feuerball mit. Niemals Wasser auf Fettbrand.",
		"schaum": "Schaum (mit Wasser) kann das heiße Fett aufspritzen lassen. Nimm Deckel, Löschdecke oder einen Fettbrandlöscher.",
		"abc": "Pulver löscht kurz, aber das heiße Fett entzündet sich wieder und es bleibt eine große Sauerei. Nimm besser Deckel, Löschdecke oder Fettbrandlöscher.",
		"co2": "CO2 kühlt kaum und wirbelt das Fett auf. Nimm Deckel, Löschdecke oder Fettbrandlöscher.",
	},
}

var index: int = 0
var title: String = ""
var time_limit: float = 300.0
var time_left: float = 300.0
var HX: float = 6.0
var HZ: float = 5.0
var H: float = 3.2
var floor_kind: String = "fliese"
var wall_kind: String = "wand"
var running: bool = false
var finished: bool = false
var strikes: int = 0
var player: Player
var hud: Hud
var held: String = ""
var fires: Array = []
var exit_leaf: Interactable

var _ui: CanvasLayer
var _ui_root: Control
var _lbl_title: Label
var _lbl_tasks: Label
var _lbl_time: Label
var _lbl_held: Label
var _tasks_box: VBoxContainer
var _held_panel: PanelContainer
var _held_icon: TextureRect
var _held_bar: ProgressBar
var _held_hint: Label
var _lbl_strikes: Label
var _tool: HeldTool
var _spray_probe: bool = false   # HeldTool fragt: Darf hier mit diesem Mittel gelöscht werden?
var _spray_ok: bool = false
var _flash_rect: ColorRect
var _tasks: Array = []   # [{"t": Text, "d": bool}]
var _busy: int = 0
var _fire_snd: AudioStreamPlayer
var _choose_n: int = 0
var _choose_pick: Callable
var _t: float = 0.0
var _leaving: bool = false
var _exit_hook: Callable
var _earned: Array = []   # Erfolge, die bei Bestehen freigeschaltet werden


# ---------------------------------------------------------------- zum Überschreiben
func _setup() -> void:
	pass


func _build() -> void:
	pass


func _intro() -> Array:
	return ["Frau Funke", ["Los geht's!"]]


func _on_start() -> void:
	pass


func _on_time_out() -> void:
	finish(false, "Die Zeit ist abgelaufen", ["Leider hast du es nicht rechtzeitig geschafft. Versuch es noch einmal, du kennst jetzt die Aufgabe."])


func _on_fire_interact(fire: Dictionary) -> void:
	try_extinguish(fire)


func _on_fire_out(_fire: Dictionary) -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _debug_auto() -> void:
	pass


# ---------------------------------------------------------------- Aufbau
func _ready() -> void:
	_setup()
	time_left = time_limit
	set_indoor_environment(Color("fff0dc"), ambient)
	_build_room()
	_build()
	_place_lamps()
	_place_windows()
	_spawn_player()
	_build_ui()
	Sfx.play_music("theme_lobby", 1.0)
	if OS.get_environment("LNA_AUDIT") not in ["", "late"]:
		audit_if_requested()
		return
	var dbg := OS.get_environment("LNA_DEBUG")
	if dbg.begins_with("cam:"):
		var p := dbg.substr(4).split(",")
		await get_tree().create_timer(0.5).timeout
		_dbg_cam(Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(p[3]), float(p[4]), float(p[5])))
		return
	if dbg.begins_with("view:"):
		# Testansicht aus Spielersicht: LNA_DEBUG=view:x,y,z,tx,ty,tz  (+ LNA_HELD=co2, LNA_SPRAY=1)
		var q := dbg.substr(5).split(",")
		await get_tree().create_timer(0.3).timeout
		running = true
		_on_start()
		player.global_position = Vector3(float(q[0]), float(q[1]), float(q[2]))
		var tgt := Vector3(float(q[3]), float(q[4]), float(q[5]))
		player.look_at_point(tgt)
		var eye := player.global_position + Vector3(0, Player.EYE, 0)
		player.head.rotation.x = atan2(tgt.y - eye.y, Vector2(tgt.x - eye.x, tgt.z - eye.z).length())
		if OS.get_environment("LNA_HELD") != "":
			set_held(OS.get_environment("LNA_HELD"))
		return
	if dbg == "reach":
		await get_tree().create_timer(0.5).timeout
		_debug_reach()
		return
	if dbg == "auto" or dbg.begins_with("loop:"):
		await get_tree().create_timer(0.5).timeout
		running = true
		_on_start()
		_debug_auto()
		_dbg_drive()
		return
	var intro := _intro()
	_say(str(intro[0]), intro[1] as Array)
	hud.dialog_finished.connect(func() -> void:
		running = true
		_on_start(), CONNECT_ONE_SHOT)


func _debug_reach() -> void:
	## Testhilfe: Kann man jedes Objekt mit Hinweistext aus Spielersicht anvisieren?
	var bad: Array = []
	var n := 0
	for node in find_children("*", "Interactable", true, false):
		var it := node as Interactable
		if not it.is_interactive() or it.get_meta("fire", false):
			continue
		n += 1
		var a := combined_aabb(it, self)
		var c := a.get_center()
		var ok := false
		for ang in 16:
			for dist: float in [0.9, 1.4, 1.9]:
				var foot := c + Vector3(cos(ang * TAU / 16), 0, sin(ang * TAU / 16)) * dist
				foot.y = 0.05
				player.global_position = foot
				if player.test_move(player.global_transform, Vector3(0, 0.01, 0)):
					continue
				var eye := foot + Vector3(0, Player.EYE, 0)
				if eye.distance_to(c) > 2.5:
					continue
				player.look_at_point(c)
				player.head.rotation.x = atan2(c.y - eye.y, Vector2(c.x - eye.x, c.z - eye.z).length())
				await get_tree().physics_frame
				player._update_target()
				if player.target == it:
					ok = true
					break
			if ok:
				break
		if not ok:
			bad.append("%s '%s' at %s" % [it.get_meta("model", it.name), it.prompt_text, c])
	print("REACH checked=%d unreachable=%d" % [n, bad.size()])
	for b in bad:
		print("  UNREACHABLE ", b)
	get_tree().quit()


func _dbg_drive() -> void:
	## Testhilfe: klickt sich durch Dialoge und Auswahlfenster, bis die Mission zu Ende ist.
	for i in 600:
		await get_tree().create_timer(0.1).timeout
		if finished:
			break
		if _choose_n > 0:
			_choose_pick.call(_dbg_answer)
		elif hud.is_dialog_open():
			hud._active = false
			hud.dialog_finished.emit()
	print("AUTO finished=%s strikes=%d time_left=%d" % [finished, strikes, int(time_left)])
	await get_tree().create_timer(0.8).timeout
	if OS.get_environment("LNA_DEBUG").begins_with("loop:"):
		_go_lobby()
	else:
		get_tree().quit()


var _dbg_answer: int = 0


func _dbg_cam(from: Vector3, to: Vector3) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = from
	cam.look_at(to)
	cam.make_current()
	player.set_controls(false)
	_ui_root.visible = false
	hud.visible = false


var _lamp_spots: Array = []
## In _setup() abschaltbar (z. B. Nachtschicht): Lampen hängen dann dunkel an der Decke.
var lamps_on: bool = true
## Halle (Lager, Werkstatt): Hallendecke mit Stahlträgern, Mauerwerk, gelbe Fahrwege. Sonst Büro-Raster.
var hall: bool = false
## true: die Ostwand bekommt in der Mitte eine Türöffnung nach draußen.
var east_exit: bool = false
var ambient: float = 0.5


## LNA_AUDIT=late: prüft Dinge, die erst während der Mission auftauchen (Phase 2, Brand ...).
func audit_late(tag: String) -> void:
	if OS.get_environment("LNA_AUDIT") != "late":
		return
	for i in 3:
		await get_tree().physics_frame
	print("AUDIT LATE %s fails=%d" % [tag, SceneAudit.run(self)])


## Deckenlampen erst nach _build() setzen und dabei Stellen auslassen, an denen eine Zwischenwand oder ein hohes Möbel steht.
func _place_lamps() -> void:
	var blockers: Array = []
	for c in get_children():
		if c is Node3D and (c.has_meta("solid") or c.has_meta("model")):
			var bb := combined_aabb(c, self)
			if bb.end.y > H - 0.3 and bb.size.y > 0.5:
				blockers.append(bb)
	for p: Vector3 in _lamp_spots:
		var lamp_box := AABB(p + Vector3(-0.45, -0.25, -0.2), Vector3(0.9, 0.25, 0.4))
		var free := true
		for bb: AABB in blockers:
			if bb.grow(0.05).intersects(lamp_box):
				free = false
				break
		if not free:
			p.z += 0.7 if p.z < 0 else -0.7
		place("moebel_deckenlampe", p, S, "ceiling", "", 1.0, null, false)
		if lamps_on:
			omni(Vector3(p.x, H - 0.5, p.z), 0.65, 7.0)


## Oberlichter (Fensterband) oben in der Nordwand. Stellen mit Wand-Deko werden ausgelassen.
func _place_windows() -> void:
	var blockers: Array = []
	for c in get_children():
		if c is Label3D:
			var lp := (c as Label3D).position
			if lp.z < -HZ + 0.8:
				blockers.append(AABB(lp - Vector3(1.6, 0.3, 0.1), Vector3(3.2, 0.6, 0.2)))
		elif c is Node3D and (c.has_meta("model") or c.has_meta("solid")):
			var bb := combined_aabb(c, self)
			if bb.size.x > HX or bb.size.y > H - 0.2 or bb.size.z > HZ:
				continue   # Wände, Boden, Decke selbst
			if bb.position.z < -HZ + 0.8:
				blockers.append(bb)
	var y0 := H - 1.05
	var hgt := 0.6
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("9fd3e6") if lamps_on else Color("1b2a4a")
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var frame := pixel_material("dunkel")
	var w := 1.6
	var n := int((HX * 2.0 - 1.0) / (w + 0.6))
	var x0 := -float(n - 1) * (w + 0.6) / 2.0
	for i in n:
		var x := x0 + i * (w + 0.6)
		var box := AABB(Vector3(x - w / 2.0 - 0.1, y0 - 0.1, -HZ - 0.1), Vector3(w + 0.2, hgt + 0.2, 0.9))
		var free := true
		for bb: AABB in blockers:
			if bb.intersects(box):
				free = false
				break
		if not free:
			continue
		var f := solid_box(Vector3(w + 0.12, hgt + 0.12, 0.04), Vector3(x, y0 + hgt / 2.0, -HZ + 0.02), frame, false)
		f.set_meta("audit_skip", true)
		var g := solid_box(Vector3(w, hgt, 0.02), Vector3(x, y0 + hgt / 2.0, -HZ + 0.045), glass, false)
		g.set_meta("audit_skip", true)
		var bar := solid_box(Vector3(0.05, hgt, 0.03), Vector3(x, y0 + hgt / 2.0, -HZ + 0.06), frame, false)
		bar.set_meta("audit_skip", true)


func _build_room() -> void:
	if floor_kind == "beton":
		hall = true
		if wall_kind == "wand":
			wall_kind = "halle_wand"
	var fm := pixel_material(floor_kind)
	var wm := pixel_material(wall_kind)
	var cm := pixel_material("hallendecke" if hall else "decke")
	var bm := pixel_material("sockel")
	var ac := pixel_material("wand_rot")
	var w2 := HX * 2.0 + 0.6
	solid_box(Vector3(w2, 0.2, HZ * 2.0 + 0.6), Vector3(0, -0.1, 0), fm)
	solid_box(Vector3(w2, 0.1, HZ * 2.0 + 0.6), Vector3(0, H + 0.05, 0), cm)
	solid_box(Vector3(w2, H, 0.3), Vector3(0, H / 2.0, -HZ - 0.15), wm)
	solid_box(Vector3(0.3, H, HZ * 2.0), Vector3(-HX - 0.15, H / 2.0, 0), wm)
	if east_exit:
		# Ostwand mit Türöffnung (z = 0) für einen zweiten Ausgang ins Freie
		var eg := 1.1
		var es := HZ - eg / 2.0
		solid_box(Vector3(0.3, H, es), Vector3(HX + 0.15, H / 2.0, -(eg / 2.0 + es / 2.0)), wm)
		solid_box(Vector3(0.3, H, es), Vector3(HX + 0.15, H / 2.0, eg / 2.0 + es / 2.0), wm)
		solid_box(Vector3(0.3, H - 2.2, eg), Vector3(HX + 0.15, 2.2 + (H - 2.2) / 2.0, 0), wm)
	else:
		solid_box(Vector3(0.3, H, HZ * 2.0), Vector3(HX + 0.15, H / 2.0, 0), wm)
	# Südwand mit Tür in der Mitte
	var gap := 1.1
	var seg := HX - gap / 2.0
	solid_box(Vector3(seg + 0.3, H, 0.3), Vector3(-(gap / 2.0 + seg / 2.0) - 0.15, H / 2.0, HZ + 0.15), wm)
	solid_box(Vector3(seg + 0.3, H, 0.3), Vector3((gap / 2.0 + seg / 2.0) + 0.15, H / 2.0, HZ + 0.15), wm)
	solid_box(Vector3(gap, H - 2.2, 0.3), Vector3(0, 2.2 + (H - 2.2) / 2.0, HZ + 0.15), wm)
	for z in [-HZ + 0.05]:
		solid_box(Vector3(HX * 2.0, 0.14, 0.08), Vector3(0, 0.07, z), bm, false)
		if not hall:
			solid_box(Vector3(HX * 2.0, 0.12, 0.04), Vector3(0, 1.05, z), ac, false)
	exit_leaf = make_door("flucht", Vector3(0, 0, HZ - 0.08), N, 1.0, "Mission verlassen (zurück zur Lobby)")
	exit_leaf.interacted.connect(func(_p: Node) -> void: _ask_leave())
	place("schild_notausgang", Vector3(0, 2.5, HZ), N, "wall", "", 1.2, null, false)
	var nx := maxi(1, int(HX / 4.0))
	var nz := maxi(1, int(HZ / 3.5))
	if hall:
		# Stahlträger unter der Decke, genau zwischen den Lampenreihen
		var sp := HX * 2.0 / (nx * 2)
		var st := pixel_material("stahl")
		for k in range(1, nx * 2):
			var b := solid_box(Vector3(0.22, 0.4, HZ * 2.0), Vector3(-HX + k * sp, H - 0.2, 0), st, false)
			b.set_meta("audit_skip", true)
		# Gelbe Fahrweg-Markierung am Boden, 0.9 m von den Wänden
		var ym := StandardMaterial3D.new()
		ym.albedo_color = Color("e8b931")
		var ins := 0.9
		for zz: float in [-HZ + ins, HZ - ins]:
			solid_box(Vector3(HX * 2.0 - ins * 2.0, 0.012, 0.1), Vector3(0, 0.006, zz), ym, false)
		for xx: float in [-HX + ins, HX - ins]:
			solid_box(Vector3(0.1, 0.012, HZ * 2.0 - ins * 2.0), Vector3(xx, 0.006, 0), ym, false)
	for ix in nx * 2:
		for iz in nz * 2:
			var x := -HX + (ix + 0.5) * (HX * 2.0 / (nx * 2))
			var z := -HZ + (iz + 0.5) * (HZ * 2.0 / (nz * 2))
			_lamp_spots.append(Vector3(x, H, z))


func _spawn_player() -> void:
	player = Player.new()
	add_child(player)
	player.position = Vector3(0, 0.05, HZ - 1.6)
	hud = Hud.new()
	add_child(hud)
	player.target_changed.connect(func(t: Interactable) -> void:
		hud.set_prompt(t.prompt_text if t != null else ""))
	hud.dialog_finished.connect(_refresh_controls)
	hud.pause_changed.connect(func(paused: bool) -> void:
		if not paused:
			_refresh_controls())


func _panel(border: Color = UiTheme.C_ORANGE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.1, 0.14, 0.86), border, 3, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _outlined(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", UiTheme.C_BG)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 4
	add_child(_ui)
	_ui_root = Control.new()
	_ui_root.theme = UiTheme.get_theme()
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_ui_root)
	# --- oben links: Einsatz und Aufgaben
	var p := _panel()
	p.position = Vector2(10, 10)
	_ui_root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size = Vector2(300, 0)
	p.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	head.add_child(PixelIcons.rect("flame", 20))
	_lbl_title = UiTheme.label("M%d · %s" % [index + 1, title], 16, UiTheme.C_YELLOW)
	head.add_child(_lbl_title)
	var sep := ColorRect.new()
	sep.color = Color(UiTheme.C_ORANGE, 0.5)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	_tasks_box = VBoxContainer.new()
	_tasks_box.add_theme_constant_override("separation", 3)
	v.add_child(_tasks_box)
	_lbl_tasks = UiTheme.label("", 13, UiTheme.C_WHITE)   # alt, unsichtbar (für Kompatibilität)
	_lbl_tasks.visible = false
	v.add_child(_lbl_tasks)
	# --- oben rechts: Zeit und Fehler
	var tp := _panel()
	tp.anchor_left = 1.0
	tp.anchor_right = 1.0
	tp.offset_left = -190
	tp.offset_right = -10
	tp.offset_top = 10
	_ui_root.add_child(tp)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	th.alignment = BoxContainer.ALIGNMENT_END
	tp.add_child(th)
	th.add_child(PixelIcons.rect("clock", 22))
	_lbl_time = UiTheme.label("", 22, UiTheme.C_YELLOW)
	_lbl_time.custom_minimum_size = Vector2(62, 0)
	th.add_child(_lbl_time)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	th.add_child(gap)
	th.add_child(PixelIcons.rect("cross", 18))
	_lbl_strikes = UiTheme.label("0", 22, UiTheme.C_WHITE)
	th.add_child(_lbl_strikes)
	# --- unten links: was man in der Hand hält
	_held_panel = _panel(UiTheme.C_RED)
	_held_panel.anchor_top = 1.0
	_held_panel.anchor_bottom = 1.0
	_held_panel.offset_left = 10
	_held_panel.offset_top = -92
	_held_panel.offset_bottom = -10
	_held_panel.visible = false
	_ui_root.add_child(_held_panel)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 10)
	_held_panel.add_child(hh)
	_held_icon = PixelIcons.rect("loescher", 48)
	hh.add_child(_held_icon)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	hv.custom_minimum_size = Vector2(230, 0)
	hh.add_child(hv)
	_lbl_held = UiTheme.label("", 15, UiTheme.C_CREAM)
	hv.add_child(_lbl_held)
	_held_bar = ProgressBar.new()
	_held_bar.show_percentage = false
	_held_bar.custom_minimum_size = Vector2(230, 14)
	_held_bar.max_value = 1.0
	_held_bar.step = 0.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = UiTheme.C_BG
	bg.border_color = UiTheme.C_GREY
	bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = UiTheme.C_GREEN
	_held_bar.add_theme_stylebox_override("background", bg)
	_held_bar.add_theme_stylebox_override("fill", fg)
	_held_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.add_child(_held_bar)
	_held_hint = UiTheme.label("", 12, UiTheme.C_GREY)
	hv.add_child(_held_hint)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1, 0, 0, 0)
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_flash_rect)
	_refresh_tasks()


func _process(delta: float) -> void:
	_t += delta
	if running and not finished and _busy == 0 and not hud.is_dialog_open():
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			_on_time_out()
		_tick(delta)
	if _lbl_time:
		var s := int(ceilf(maxf(time_left, 0.0)))
		_lbl_time.text = "%d:%02d" % [s / 60, s % 60]
		_lbl_time.add_theme_color_override("font_color", UiTheme.C_RED if time_left < 30.0 else UiTheme.C_YELLOW)
		_lbl_strikes.text = str(strikes)
		_lbl_strikes.add_theme_color_override("font_color", UiTheme.C_RED if strikes > 0 else UiTheme.C_WHITE)
	if _tool and is_instance_valid(_tool) and HeldTool.is_spray(held):
		var r := _tool.content / maxf(_tool.capacity, 0.01)
		_held_bar.value = r
		var fill := _held_bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = UiTheme.C_GREEN if r > 0.5 else (UiTheme.C_YELLOW if r > 0.2 else UiTheme.C_RED)
		_held_hint.text = "Leer!" if r <= 0.0 else ("Sprüht ..." if _tool.spraying else "Linke Maustaste halten: sprühen")
	for f: Dictionary in fires:
		if f["out"]:
			continue
		var fl: Array = f["flames"]
		for i in fl.size():
			var n: Node3D = fl[i]
			n.scale = Vector3(1.0 + 0.06 * sin(_t * 5.0 + i * 2.0 + float(f["phase"])), 1.0 + 0.1 * sin(_t * 6.3 + i * 1.3 + float(f["phase"])), 1.0)
		(f["light"] as OmniLight3D).light_energy = 1.4 + 0.5 * sin(_t * 13.0 + float(f["phase"]))


# ---------------------------------------------------------------- Aufgaben und Anzeige
func set_tasks(list: Array) -> void:
	_tasks.clear()
	for t in list:
		_tasks.append({"t": str(t), "d": false})
	_refresh_tasks()


func task_done(i: int) -> void:
	if i >= 0 and i < _tasks.size() and not _tasks[i]["d"]:
		_tasks[i]["d"] = true
		Sfx.play("ui_confirm")
		_refresh_tasks()


func all_tasks_done() -> bool:
	for t: Dictionary in _tasks:
		if not t["d"]:
			return false
	return true


func rename_task(i: int, text: String) -> void:
	_tasks[i]["t"] = text
	_refresh_tasks()


func _refresh_tasks() -> void:
	if _tasks_box == null:
		return
	for c in _tasks_box.get_children():
		c.queue_free()
	for t: Dictionary in _tasks:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(PixelIcons.rect("check" if t["d"] else "box", 14))
		var l := UiTheme.label(str(t["t"]), 13, UiTheme.C_GREY if t["d"] else UiTheme.C_WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(276, 0)
		row.add_child(l)
		_tasks_box.add_child(row)


const HELD_ICONS := {"decke": "decke", "deckel": "deckel", "eimer": "eimer"}


func set_held(key: String) -> void:
	held = key
	if _tool and is_instance_valid(_tool):
		_tool.queue_free()
		_tool = null
	if key != "" and player and player.camera:
		_tool = HeldTool.new()
		player.camera.add_child(_tool)
		_tool.setup(self, key)
	if _held_panel:
		_held_panel.visible = key != ""
		_lbl_held.text = HELD_NAMES.get(key, key)
		_held_icon.texture = PixelIcons.tex(HELD_ICONS.get(key, "loescher"))
		_held_bar.visible = HeldTool.is_spray(key)
		_held_hint.text = "Linke Maustaste halten: sprühen" if HeldTool.is_spray(key) else "E am Brand: benutzen"
	Sfx.play("pickup")


func flash(color: Color) -> void:
	_flash_rect.color = Color(color.r, color.g, color.b, 0.45)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, 0.5)


func toast(text: String, secs: float = 3.0) -> void:
	hud.toast(text, secs)


# ---------------------------------------------------------------- Dialoge
func _refresh_controls() -> void:
	if _busy == 0 and not hud.is_dialog_open() and not finished and not _leaving:
		player.set_controls(true)


func _say(who: String, lines: Array, blip: String = "dialog_blip") -> void:
	player.set_controls(false)
	hud.show_dialog(who, lines, blip)


func say(who: String, lines: Array, then: Callable = Callable()) -> void:
	_say(who, lines, "dialog_blip_low" if who == "Löschi" else "dialog_blip")
	if then.is_valid():
		hud.dialog_finished.connect(then, CONNECT_ONE_SHOT)


func choose(heading: String, body: String, options: Array, cb: Callable) -> void:
	## Auswahlfenster mit Antwortknöpfen (auch mit Zifferntasten 1 bis 9). cb bekommt die Nummer der Antwort.
	_busy += 1
	player.set_controls(false)
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.08, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_ORANGE, 4, 16))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(560, 0)
	p.add_child(v)
	v.add_child(UiTheme.label(heading, 22, UiTheme.C_YELLOW))
	if body != "":
		var b := UiTheme.label(body, 16, UiTheme.C_WHITE)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(540, 0)
		v.add_child(b)
	_choose_n = options.size()
	var picked := [false]
	var pick := func(i: int) -> void:
		if picked[0]:
			return
		picked[0] = true
		_choose_n = 0
		_choose_pick = Callable()
		layer.queue_free()
		_busy -= 1
		cb.call(i)
		_refresh_controls()
	_choose_pick = pick
	for i in options.size():
		var btn := UiTheme.button("%d  %s" % [i + 1, options[i]], Vector2(0, 36))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void: pick.call(i))
		v.add_child(btn)
	Sfx.play("window_open")


func _unhandled_key_input(event: InputEvent) -> void:
	if _choose_n > 0 and event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k < KEY_1 + _choose_n:
			_choose_pick.call(int(k) - int(KEY_1))
			get_viewport().set_input_as_handled()


func run_quiz(questions: Array, done: Callable) -> void:
	## questions: [{q, a: [Antworten], c: Nummer der richtigen (0-basiert), e: Erklärung}]
	var state := {"i": 0, "right": 0}
	var step := [Callable()]
	step[0] = func() -> void:
		var i: int = state["i"]
		if i >= questions.size():
			done.call(state["right"], questions.size())
			return
		var q: Dictionary = questions[i]
		choose("Quiz %d von %d" % [i + 1, questions.size()], str(q["q"]), q["a"] as Array, func(a: int) -> void:
			var ok := a == int(q["c"])
			if ok:
				state["right"] += 1
				Sfx.play("success", 1.0, -6.0)
			else:
				Sfx.play("ui_error")
			state["i"] += 1
			say("Löschi", [("Richtig! " if ok else "Nicht ganz. ") + str(q["e"])], func() -> void: step[0].call()))
	step[0].call()


# ---------------------------------------------------------------- Aufnehmbare Dinge
## Legt etwas Aufnehmbares hin. on/support wie bei place(): "floor", "top" (auf support) oder "wall" (pos auf der Wandfläche).
func make_pickup(key: String, pos: Vector3, facing: Vector3 = S, scale_f: float = 1.0, on: String = "floor", support: Node3D = null) -> Interactable:
	var body: Interactable
	if HELD_MODELS.has(key):
		body = place(HELD_MODELS[key], pos, facing, on, "%s nehmen" % HELD_NAMES[key], scale_f, support)
	else:
		# einfacher Metalldeckel
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("9aa0a8")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		var y := top_of(support) if support else pos.y
		body = solid_box(Vector3(0.4, 0.04, 0.4), Vector3(pos.x, y + 0.02, pos.z), m, true) as Interactable
		body.remove_meta("solid")
		body.prompt_text = "%s nehmen" % HELD_NAMES[key]
		var knob := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 0.06, 0.1)
		knob.mesh = bm
		knob.material_override = m
		knob.position = Vector3(0, 0.05, 0)
		body.add_child(knob)
	body.interacted.connect(func(_p: Node) -> void:
		set_held(key)
		toast("%s genommen." % HELD_NAMES[key]))
	return body


# ---------------------------------------------------------------- Feuer
## Eine Rauchwolke (Pixel-Billboard), die langsam auf und ab treibt.
func smoke_cloud(pos: Vector3, size_m: float) -> Node3D:
	var sp := PixelFire.smoke(size_m)
	sp.position = pos
	add_child(sp)
	var tw := create_tween().set_loops()
	tw.tween_property(sp, "position", pos + Vector3(randf_range(-0.3, 0.3), 0.25, randf_range(-0.2, 0.2)), randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "position", pos, randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)
	return sp


func top_of(n: Node3D) -> float:
	return combined_aabb(n, self).end.y


## Feuer genau auf der Oberseite eines Gegenstands (Mitte der Grundfläche), sink = wie tief es in einem Behälter sitzt.
func fire_on(n: Node3D, cls: String, fire_title: String, size: float = 1.5, sink: float = 0.0) -> Dictionary:
	var a := combined_aabb(n, self)
	return spawn_fire(Vector3(a.get_center().x, a.end.y - sink, a.get_center().z), cls, fire_title, size)


func spawn_fire(pos: Vector3, cls: String, fire_title: String, size: float = 1.5) -> Dictionary:
	var body := Interactable.new()
	body.position = pos
	body.prompt_text = "Brand (%s)" % fire_title
	body.set_meta("fire", true)
	add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.7, 0.9, 0.7) * size / 1.5
	cs.shape = bs
	cs.position.y = 0.4 * size / 1.5
	body.add_child(cs)
	var root := Node3D.new()
	body.add_child(root)
	var flames: Array = []
	var gl := PixelFire.glow(size * 1.1)
	gl.position.y = 0.32 * size
	root.add_child(gl)
	var em := PixelFire.embers(size)
	em.position.y = 0.3 * size
	root.add_child(em)
	var offs := [Vector3(0, 0, 0), Vector3(0.17, 0, 0.05), Vector3(-0.17, 0, -0.05)]
	var hs := [0.72, 0.42, 0.46]
	for k in 3:
		var f := PixelFire.flame(hs[k] * size)
		f.position = offs[k] * size
		root.add_child(f)
		flames.append(f)
	var l := OmniLight3D.new()
	l.position.y = 0.7
	l.light_color = Color("ff8a2a")
	l.omni_range = 5.0
	body.add_child(l)
	var fire := {"body": body, "root": root, "cls": cls, "title": fire_title, "light": l, "size": size, "phase": randf() * 6.0, "out": false, "flames": flames, "cs": cs}
	body.interacted.connect(func(_p: Node) -> void:
		if not fire["out"]:
			_on_fire_interact(fire))
	fires.append(fire)
	_update_fire_sound()
	return fire


func _update_fire_sound() -> void:
	var any := false
	for f: Dictionary in fires:
		if not f["out"]:
			any = true
	if any and _fire_snd == null:
		_fire_snd = Sfx.loop("fire_loop", -6.0)
	elif not any and _fire_snd != null:
		_fire_snd.queue_free()
		_fire_snd = null


func extinguish(fire: Dictionary) -> void:
	if fire["out"]:
		return
	fire["out"] = true
	(fire["cs"] as CollisionShape3D).disabled = true
	(fire["body"] as Interactable).prompt_text = ""
	Sfx.play("extinguish_hiss")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fire["root"], "scale", Vector3(0.05, 0.05, 0.05), 0.6)
	tw.tween_property(fire["light"], "light_energy", 0.0, 0.6)
	tw.chain().tween_callback(func() -> void:
		(fire["root"] as Node3D).visible = false
		(fire["light"] as OmniLight3D).visible = false)
	_update_fire_sound()
	_on_fire_out(fire)


func spray_effect(target: Vector3) -> void:
	var from := player.global_position + Vector3(0, 1.2, 0) + (-player.global_transform.basis.z) * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f1f1ec")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 14:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * 0.07
		mi.mesh = bm
		mi.material_override = m
		add_child(mi)
		mi.global_position = from
		var tw := create_tween()
		tw.tween_interval(i * 0.03)
		tw.tween_property(mi, "global_position", target + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.4), randf_range(-0.2, 0.2)), 0.28)
		tw.tween_callback(mi.queue_free)


func try_extinguish(fire: Dictionary) -> void:
	if held == "":
		toast("Du hast nichts in der Hand. Nimm dir einen Löscher oder eine Löschdecke.", 3.5)
		Sfx.play("ui_error")
		return
	var rules: Dictionary = RULES.get(fire["cls"], {})
	var key := "wasser" if held == "eimer" else held
	var res: String = str(rules.get(key, "Das hilft hier nicht."))
	if _spray_probe:
		# Der Spieler sprüht gerade selbst: nur prüfen, ob das Mittel passt
		if res == "ok":
			_spray_ok = true
		else:
			penalty(15, res, fire)
		return
	if HeldTool.is_spray(held) and OS.get_environment("LNA_DEBUG") == "":
		toast("Halte die linke Maustaste gedrückt und ziel auf die Glut unten am Brand.", 3.5)
		return
	var tpos := (fire["body"] as Node3D).global_position
	if res == "ok":
		if held != "decke" and held != "deckel":
			Sfx.play("spray")
			spray_effect(tpos + Vector3(0, 0.3, 0))
		extinguish(fire)
	else:
		penalty(15, res, fire)


func penalty(secs: int, text: String, fire: Dictionary = {}) -> void:
	strikes += 1
	time_left = maxf(time_left - secs, 1.0)
	Sfx.play("fail")
	flash(Color(1.0, 0.2, 0.0))
	if not fire.is_empty():
		var tw := create_tween()
		tw.tween_property(fire["root"], "scale", Vector3(1.7, 1.7, 1.7), 0.15)
		tw.tween_property(fire["root"], "scale", Vector3.ONE, 0.5)
	say("Löschi", [text, "Das kostet %d Sekunden." % secs])


# ---------------------------------------------------------------- Ende
func _ask_leave() -> void:
	if _exit_hook.is_valid() and not finished:
		_exit_hook.call()
		return
	if finished:
		_go_lobby()
		return
	choose("Mission verlassen?", "Dein Fortschritt in dieser Mission geht verloren.", ["Ja, zurück zur Lobby", "Nein, weiterspielen"], func(i: int) -> void:
		if i == 0:
			_go_lobby())


func _go_lobby() -> void:
	if _leaving:
		return
	_leaving = true
	player.set_controls(false)
	door_open(exit_leaf, true)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func() -> void:
		Game.spawn_tag = "from_mission"
		Game.goto_scene_with_loading(Game.LOBBY_SCENE))


## Merkt einen Erfolg vor; er wird freigeschaltet, wenn die Mission bestanden wird.
func earn(id: String) -> void:
	if not _earned.has(id):
		_earned.append(id)


func finish(success: bool, heading: String, lines: Array) -> void:
	if finished:
		return
	finished = true
	running = false
	player.set_controls(false)
	if success:
		var first_time: bool = not Game.stamps[index]
		var rec := Game.record_result(index, time_limit - time_left, time_limit, strikes)
		for id: String in _earned:
			if Game.unlock(id):
				(rec["new"] as Array).append(id)
		Sfx.play("success")
		await get_tree().create_timer(0.5).timeout
		Sfx.play("stamp")
		_result_panel(true, heading, lines, first_time, rec)
	else:
		Sfx.play("fail")
		_result_panel(false, heading, lines, false, {})


func _result_panel(success: bool, heading: String, lines: Array, first_time: bool, rec: Dictionary) -> void:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.08, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color("23252b"), UiTheme.C_GREEN if success else UiTheme.C_RED, 4, 18))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(560, 0)
	p.add_child(v)
	var h := UiTheme.label(("Geschafft, %s!" % Game.player_name) if success else heading, 28, UiTheme.C_YELLOW if success else UiTheme.C_RED)
	v.add_child(h)
	if success:
		v.add_child(UiTheme.label(heading, 18, UiTheme.C_CREAM))
	for l in lines:
		var b := UiTheme.label(str(l), 15, UiTheme.C_WHITE)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(540, 0)
		v.add_child(b)
	var used := int(time_limit - time_left)
	var stats := "Fehler: %d · Zeit gebraucht: %d:%02d" % [strikes, used / 60, used % 60]
	v.add_child(UiTheme.label(stats, 16, UiTheme.C_CREAM))
	if success:
		var stars: int = rec.get("stars", 1)
		v.add_child(PixelStars.make(stars, 5.0))
		var why := "3 Sterne: ohne Fehler und schnell (höchstens 60 % der Zeit). 2 Sterne: höchstens 2 Fehler."
		var wl := UiTheme.label(why, 13, UiTheme.C_GREY)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.custom_minimum_size = Vector2(540, 0)
		v.add_child(wl)
		for id: String in rec.get("new", []):
			var a := Game.achievement_def(id)
			v.add_child(UiTheme.label("Neuer Erfolg: %s – %s" % [a["name"], a["text"]], 15, UiTheme.C_ORANGE))
		var st := UiTheme.label("STEMPEL M%d im Brandschutz-Pass%s" % [index + 1, " (neu!)" if first_time else ""], 18, UiTheme.C_GREEN)
		v.add_child(st)
		st.pivot_offset = Vector2(150, 12)
		st.scale = Vector2(2.5, 2.5)
		var tw := create_tween()
		tw.tween_property(st, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	if not success:
		var again := UiTheme.button("Nochmal versuchen", Vector2(0, 40))
		again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		again.pressed.connect(func() -> void:
			get_tree().paused = false
			get_tree().reload_current_scene())
		row.add_child(again)
	var back := UiTheme.button("Zurück in die Lobby", Vector2(0, 40))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void:
		layer.queue_free()
		_go_lobby())
	row.add_child(back)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
