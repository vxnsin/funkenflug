class_name Player
extends CharacterBody3D
## Ego-Spieler: Laufen, Rennen, Ducken, Umschauen, Interagieren.

signal target_changed(target: Interactable)

const WALK := 3.0
const SPRINT := 4.9
const CROUCH := 1.5
const GRAVITY := 18.0
const EYE := 1.62
const EYE_CROUCH := 1.15

var controls_enabled: bool = true
var head: Node3D
var camera: Camera3D
var ray: RayCast3D
var target: Interactable = null
var _pitch: float = 0.0
var _bob: float = 0.0
var _step_t: float = 0.0
var _eye: float = EYE
var _safe_pos: Vector3 = Vector3.INF   # letzte sichere Stelle auf festem Boden


func _ready() -> void:
	add_to_group("player")
	var caps := CapsuleShape3D.new()
	caps.radius = 0.3
	caps.height = 1.7
	var cs := CollisionShape3D.new()
	cs.shape = caps
	cs.position.y = 0.85
	add_child(cs)
	head = Node3D.new()
	head.position.y = EYE
	add_child(head)
	camera = Camera3D.new()
	camera.fov = Game.fov
	camera.near = 0.05
	camera.far = 400.0
	head.add_child(camera)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.6)
	ray.collide_with_areas = false
	head.add_child(ray)
	camera.make_current()
	Game.set_look(true)


func set_controls(on: bool) -> void:
	controls_enabled = on
	Game.set_look(on)
	if not on:
		velocity = Vector3(0, velocity.y, 0)
		_set_target(null)


## Umschauen per Finger (Touch-Steuerung), rel schon mit Empfindlichkeit verrechnet.
func touch_look(rel: Vector2) -> void:
	if not controls_enabled:
		return
	rotate_y(-rel.x)
	_pitch = clampf(_pitch - rel.y, -1.45, 1.45)
	head.rotation.x = _pitch


func look_at_point(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(-d.x, -d.z)
	_pitch = 0.0
	head.rotation.x = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		rotate_y(-m.relative.x * Game.mouse_sensitivity)
		_pitch = clampf(_pitch - m.relative.y * Game.mouse_sensitivity, -1.45, 1.45)
		head.rotation.x = _pitch
	elif event.is_action_pressed("interact") and target != null:
		Sfx.play("interact")
		target.interact(self)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and not Game.touch_mode \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Game.set_look(true)


func _physics_process(delta: float) -> void:
	# Sicherheitsnetz: Wer über eine Kante ins Leere fällt, steht wieder an der letzten sicheren Stelle.
	if is_on_floor():
		_safe_pos = global_position
	elif global_position.y < -4.0 and _safe_pos != Vector3.INF:
		global_position = _safe_pos
		velocity = Vector3.ZERO
	if not controls_enabled:
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	var dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
	var crouching := Input.is_action_pressed("crouch")
	var speed := CROUCH if crouching else (SPRINT if Input.is_action_pressed("sprint") else WALK)
	var wish := (transform.basis * Vector3(dir.x, 0, dir.y)).normalized() * speed
	velocity.x = move_toward(velocity.x, wish.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, wish.z, 30.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	# Kopfhöhe und Wippen beim Gehen
	var moving := Vector2(velocity.x, velocity.z).length() > 0.5 and is_on_floor()
	_eye = lerpf(_eye, EYE_CROUCH if crouching else EYE, minf(delta * 10.0, 1.0))
	if moving:
		_bob += delta * speed * 2.6
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.9 / speed * 1.6
			Sfx.play("step_%d" % (randi() % 3 + 1), randf_range(0.9, 1.1), -6.0)
	head.position.y = _eye + (sin(_bob) * 0.025 if (moving and Game.head_bob) else 0.0)
	_update_target()


func _update_target() -> void:
	ray.force_raycast_update()
	var hit: Interactable = null
	if ray.is_colliding():
		var c := ray.get_collider()
		if c is Interactable and (c as Interactable).is_interactive():
			hit = c
	_set_target(hit)


func _set_target(t: Interactable) -> void:
	if t != target:
		target = t
		target_changed.emit(t)
