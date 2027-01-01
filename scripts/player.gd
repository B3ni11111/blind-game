extends CharacterBody3D
## First-person blind walker. WASD + mouse look, Shift to run.
## A body moving through the dark, not a gliding camera: you walk slowly and carefully (run
## with Shift: fast but loud), the head dips and sways with every step, leans a little when
## you turn, and each footfall is reported (`stepped`) so it can be heard and seen.

signal stepped(world_pos: Vector3, running: bool)
signal bumped(world_pos: Vector3, into: Node)   # you walked into a wall or a piece of furniture
signal pushed(into: Node3D, at: Vector3, way: Vector3, fast: float) # ...or into something that can give way

const WALK_SPEED := 1.45
const RUN_SPEED := 3.3
const STEP_WALK := 0.62         # metres per step
const STEP_RUN := 0.95
const REST := Vector3(0.165, -0.18, -0.32) # where you carry what you have in your hand, from your eyes
const EYE_HEIGHT := 1.2          # you are a child: your eyes are level with Danny's, and grown men tower over you
const Settings := preload("res://scripts/settings.gd")
const MOUSE_SENS := 0.0022
const GRAVITY := 9.8

var camera: Camera3D
var hold_point: Node3D
var autopilot := Vector3.ZERO # test runs only: walk in this local direction
var running := false
var frozen := false      # caught, or the level is over: no more input
var careful := 1.0       # you walk slower than you could (something full in your hands)
var hidden := false      # in a closet or under a bed: you can look, not move
var seated := false      # held where you are (at a table, listening to someone): look, not move
var led := PackedVector3Array() # someone leads you, or your legs do it: along these points. You can still look
var led_speed := 1.0
var eye_height := EYE_HEIGHT

var _step_phase := 0.0   # steps taken (fraction): a footfall each time it passes a whole number
var _bob := 0.0          # 0 standing .. 1 walking (blends the head movement in and out)
var _turn := 0.0         # recent turning speed (for the lean)
var _lean := 0.0
var _bump_wait := 0.0


func _ready() -> void:
	# World (1) and the invisible stair ramps (3); floor snapping keeps you on the stairs.
	collision_mask = 0b101
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46.0)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.36
	shape.shape = cap
	shape.position.y = 0.68
	add_child(shape)

	camera = Camera3D.new()
	camera.position.y = EYE_HEIGHT
	camera.fov = 75.0
	camera.near = 0.05
	camera.cull_mask = 0 # sees nothing; F1 debug turns this on
	add_child(camera)
	camera.make_current()

	# Where you carry what you have in your hand: low on the right (you.gd).
	hold_point = Node3D.new()
	hold_point.position = REST
	camera.add_child(hold_point)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen:
		var turn: Vector2 = -event.relative * MOUSE_SENS * float(Settings.now.mouse)
		rotate_y(turn.x)
		_turn += turn.x
		camera.rotate_x(-turn.y if Settings.now.invert else turn.y)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))


# --- Your body goes with your hand ----------------------------------------------
# You only want the thing. The knees that give for what lies low, the back that leans over to it, the step
# that is still missing, and the way up again: all that happens by itself.
var reach_to: Variant = null    # where a hand of yours is on its way to (world), or null
var reach_side := 1.0           # which one (1: the right one)
var reach_walk := true          # it may take a step
var bent := Vector3.ZERO        # where your head is, from where it is when you just stand (world)
var _bent_v := Vector3.ZERO
var _followed := 0.0            # how far your eyes have gone down with it (rad)
const ARM := 0.39               # as far as a hand gets easily, from the shoulder
const LOWEST := 0.56            # your eyes, when you squat


func _bend(delta: float) -> void:
	var want := Vector3.ZERO
	if reach_to != null:
		var eyes := global_position + Vector3(0, eye_height, 0)
		var to: Vector3 = reach_to - eyes - global_basis * Vector3(0.115 * reach_side, -0.15, 0.03)
		var low := clampf(-to.y - 0.22, 0.0, maxf(eye_height - LOWEST, 0.0))
		var out := Vector3(to.x, 0, to.z)
		var rest := sqrt(maxf(ARM * ARM - pow(to.y + low, 2.0), 0.004))
		var lean := clampf(out.length() - rest, 0.0, 0.4)
		want = out.normalized() * lean + Vector3(0, -low - lean * 0.22, 0)
		var q := PhysicsRayQueryParameters3D.create(eyes, eyes + want + want.normalized() * 0.16, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q) # (not into the wall)
		if not hit.is_empty() and want.length() > 0.01:
			want = want.normalized() * maxf(eyes.distance_to(hit.position) - 0.16, 0.0)
	var was := _to_it()
	_bent_v += (( want - bent) * 78.0 - _bent_v * 17.0) * delta
	bent += _bent_v * delta
	if want == Vector3.ZERO and bent.length() < 0.001 and _bent_v.length() < 0.01:
		bent = Vector3.ZERO
		_bent_v = Vector3.ZERO
	if seated or frozen: # (where you look is somebody else's business)
		return
	# your eyes stay on it while your head goes down, and come up again with you
	var by := 0.0
	if reach_to != null:
		camera.position = Vector3(0, eye_height, 0) + global_basis.inverse() * bent
		by = clampf(_to_it() - was, -0.06, 0.06)
	elif _followed != 0.0:
		by = -_followed * (1.0 - exp(-delta * 4.5))
		if absf(_followed) < 0.002:
			by = -_followed
	_followed += by
	camera.rotation.x = clampf(camera.rotation.x + by, deg_to_rad(-85), deg_to_rad(85))


func straighten() -> void: # (a cut)
	reach_to = null
	bent = Vector3.ZERO
	_bent_v = Vector3.ZERO
	_followed = 0.0


func settled() -> bool: # as near to it as you get
	return _bent_v.length() < 0.06 and Vector2(velocity.x, velocity.z).length() < 0.12


func _to_it() -> float: # how far down it is, from your eyes
	if reach_to == null:
		return 0.0
	var d: Vector3 = reach_to - camera.global_position
	return atan2(d.y, maxf(Vector2(d.x, d.z).length(), 0.12))


func _physics_process(delta: float) -> void:
	_bend(delta)
	if not led.is_empty():
		_be_led(delta)
		return
	if hidden or seated:
		velocity = Vector3.ZERO
		running = false
		_move_head(delta)
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): input.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input.y += 1
	if Input.is_physical_key_pressed(KEY_A): input.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input.x += 1
	input = input.normalized()
	if frozen:
		input = Vector2.ZERO
	if autopilot != Vector3.ZERO:
		input = Vector2(autopilot.x, autopilot.z)

	running = Input.is_physical_key_pressed(KEY_SHIFT) and input != Vector2.ZERO
	var speed := (RUN_SPEED if running else WALK_SPEED) * careful
	var dir := (transform.basis * Vector3(input.x, 0, input.y))
	if reach_to != null and reach_walk: # the step that is missing
		var to: Vector3 = (reach_to - global_position) * Vector3(1, 0, 1)
		var still := to.length() - 0.5
		dir = to.normalized() if still > 0.02 else Vector3.ZERO
		speed = 1.5 * clampf(still / 0.2, 0.25, 1.0)
		running = false
	# a body has weight: it takes a moment to get going and to stop
	var k := 1.0 - exp(-delta * (9.0 if input != Vector2.ZERO else 12.0))
	velocity.x = lerpf(velocity.x, dir.x * speed, k)
	velocity.z = lerpf(velocity.z, dir.z * speed, k)
	move_and_slide()
	if reach_to == null: # (you know what you are leaning on)
		_walk_into(dir * speed)
		_feel_bumps(delta, dir * speed)
	_move_head(delta)


## Walking where you are taken: your own steps, your own head, not your own will.
func _be_led(delta: float) -> void:
	var to := led[0] - global_position
	to.y = 0.0
	var move := to.normalized() * led_speed * delta
	velocity = to.normalized() * led_speed
	running = false
	if move.length() >= to.length():
		move = to
		led.remove_at(0)
		if led.is_empty():
			velocity = Vector3.ZERO
	global_position += move
	_move_head(delta)


## What is not fixed to the floor gives way: a chair scrapes along, a mug gets a kick (main.gd, loose.gd).
func _walk_into(want: Vector3) -> void:
	if want.length() < 0.2:
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var into := c.get_collider() as Node3D
		if into == null or not (into.is_in_group("chairs") or into.is_in_group("grabbable")):
			continue
		var way := -c.get_normal() * Vector3(1, 0, 1)
		if way.length() < 0.2: # (under your sole)
			way = want
		way = way.normalized()
		if want.dot(way) > 0.15:
			pushed.emit(into, c.get_position(), way, want.dot(way))


## Walking into something: you feel it where your body met it.
func _feel_bumps(delta: float, want: Vector3) -> void:
	_bump_wait -= delta
	if _bump_wait > 0.0 or want.length() < 0.5:
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		if absf(n.y) < 0.4 and want.normalized().dot(-n) > 0.45: # a wall-like surface, walked into
			_bump_wait = 0.45
			bumped.emit(c.get_position(), c.get_collider() as Node)
			return


## Head bob, sway and lean, and the footfalls.
func _move_head(delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	var moving := v > 0.25 and (is_on_floor() or not led.is_empty())
	_bob = move_toward(_bob, 1.0 if moving else 0.0, delta * (4.0 if moving else 3.0))
	if moving:
		var before := floori(_step_phase)
		_step_phase += v * delta / (STEP_RUN if running else STEP_WALK)
		if floori(_step_phase) != before:
			stepped.emit(global_position, running)
	else:
		_step_phase = roundf(_step_phase) # the next step starts from a planted foot
	var s := sin(PI * _step_phase)          # one swing left, the next right
	var dip := absf(s)                       # the head dips between footfalls
	var amp := (1.7 if running else 1.0) * float(Settings.now.shake)
	camera.position = Vector3(s * 0.022 * amp * _bob, eye_height - dip * 0.035 * amp * _bob, 0.0) + global_basis.inverse() * bent
	# lean into turns, and roll a little with each step
	_lean = lerpf(_lean, clampf(_turn / maxf(delta, 0.001) * 0.012, -0.045, 0.045), 1.0 - exp(-delta * 6.0))
	_turn = 0.0
	camera.rotation.z = _lean + s * 0.008 * amp * _bob
