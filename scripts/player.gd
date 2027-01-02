extends CharacterBody3D
## First-person blind walker. WASD + mouse look, Shift to run.
## A body moving through the dark, not a gliding camera: you walk slowly and carefully (run
## with Shift: fast but loud), your head goes with your steps and your weight (head.gd), and each
## footfall is reported (`stepped`) so it can be heard and seen.

signal stepped(world_pos: Vector3, running: bool, soft: bool) # (`soft`: you stop, and the other foot comes too)
signal bumped(world_pos: Vector3, into: Node)   # you walked into a wall or a piece of furniture
signal pushed(into: Node3D, at: Vector3, way: Vector3, fast: float) # ...or into something that can give way

const WALK_SPEED := 1.45
const RUN_SPEED := 3.3
const STEP_WALK := 0.62         # metres per step
const STEP_RUN := 0.95
const STEP_STAIRS := 0.44       # ...on the stairs: two at a time (running: three)
const REST := Vector3(0.165, -0.18, -0.32) # where you carry what you have in your hand, from your eyes
const EYE_HEIGHT := 1.2          # you are a child: your eyes are level with Danny's, and grown men tower over you
const Settings := preload("res://scripts/settings.gd")
const Head := preload("res://scripts/head.gd")
const MOUSE_SENS := 0.0022
const GRAVITY := 9.8

var camera: Camera3D            # (it only knows where you look: up and down. The rest is your neck)
var neck: Node3D                # what your head turns on, and what goes with your steps
var head := Head.new()
var hold_point: Node3D
var autopilot := Vector3.ZERO # test runs only: walk in this local direction
var running := false
var wants := Vector3.ZERO # where you would go now if nobody stood there (m/s)
var frozen := false      # caught, or the level is over: no more input
var careful := 1.0       # you walk slower than you could (something full in your hands)
var hidden := false      # in a closet or under a bed: you can look, not move
var seated := false      # held where you are (at a table, listening to someone): look, not move
var led := PackedVector3Array() # someone leads you, or your legs do it: along these points. You can still look
var led_speed := 1.0
var eye_height := EYE_HEIGHT

var _even := 1.0         # how long this step is: no two are alike
var _own_steps := {}     # the few steps your legs take by themselves (`steps_to`)
var _led_v := 0.0
var cuts := 0            # how many times you were suddenly somewhere else
var _step_phase := 0.0   # steps taken (fraction): a footfall each time it passes a whole number
var _bob := 0.0          # 0 standing .. 1 walking (blends the head movement in and out)
var _yaw_was := 0.0
var _v_was := Vector3.ZERO
var _climb := 0.0        # how steep it is where you go (+ up)
var _bump_wait := 0.0
var _from := Vector3.ZERO # your body, in the last two of its small steps of time...
var _here := Vector3.ZERO
var _bent_was := Vector3.ZERO
var _eyes := Vector3.ZERO # ...and your eyes, in the last picture (but for what your steps do to them)


func _ready() -> void:
	process_priority = -100 # (your eyes are where they are before anybody looks through them)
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

	neck = Node3D.new()
	neck.position.y = EYE_HEIGHT - Head.NECK.y
	add_child(neck)
	camera = Camera3D.new()
	camera.position = Head.NECK
	camera.fov = 75.0
	camera.near = 0.05
	camera.cull_mask = 0 # sees nothing; F1 debug turns this on
	neck.add_child(camera)
	camera.make_current()

	# Where you carry what you have in your hand: low on the right (you.gd).
	hold_point = Node3D.new()
	hold_point.position = REST
	camera.add_child(hold_point)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen:
		var turn: Vector2 = -event.relative * MOUSE_SENS * float(Settings.now.mouse)
		rotate_y(turn.x)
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
		var to: Vector3 = reach_to - eyes - global_basis * Vector3(0.115 * reach_side, -0.15, 0.0)
		var low := clampf(-to.y - 0.22, 0.0, maxf(eye_height - LOWEST, 0.0))
		var out := Vector3(to.x, 0, to.z)
		var rest := sqrt(maxf(ARM * ARM - pow(to.y + low, 2.0), 0.004))
		var lean := clampf(out.length() - rest, 0.0, 0.4)
		want = out.normalized() * lean + Vector3(0, -low - lean * 0.22, 0)
		var q := PhysicsRayQueryParameters3D.create(eyes, eyes + want + want.normalized() * 0.16, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q) # (not into the wall)
		if not hit.is_empty() and want.length() > 0.01:
			want = want.normalized() * maxf(eyes.distance_to(hit.position) - 0.16, 0.0)
	_bent_was = bent
	_bent_v += ((want - bent) * 78.0 - _bent_v * 17.0) * delta
	bent += _bent_v * delta
	if want == Vector3.ZERO and bent.length() < 0.001 and _bent_v.length() < 0.01:
		bent = Vector3.ZERO
		_bent_v = Vector3.ZERO


## Your eyes stay on it while your head goes down, and come up again with you.
func _follow_it(delta: float, was: Vector3, now: Vector3) -> void:
	if seated or frozen: # (where you look is somebody else's business)
		return
	var by := 0.0
	if reach_to != null:
		by = clampf(_to_it(now) - _to_it(was), -3.6 * delta, 3.6 * delta)
	elif _followed != 0.0:
		by = -_followed * (1.0 - exp(-delta * 4.5))
		if absf(_followed) < 0.002:
			by = -_followed
	_followed += by
	camera.rotation.x = clampf(camera.rotation.x + by, deg_to_rad(-85), deg_to_rad(85))


## Which way you have to look to look at this (yaw, pitch): your eyes go round your neck.
func towards(at: Vector3) -> Vector2:
	var joint := Head.NECK * clampf(eye_height / EYE_HEIGHT, 0.2, 1.0)
	var on := global_position + Vector3(0, eye_height - joint.y, 0) + bent
	var way := Vector2(rotation.y, 0.0)
	for i in 4:
		var to := at - on - Basis.from_euler(Vector3(way.y, way.x, 0)) * joint
		way = Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	return way


func straighten() -> void: # (a cut)
	reach_to = null
	bent = Vector3.ZERO
	_bent_was = Vector3.ZERO
	_bent_v = Vector3.ZERO
	_followed = 0.0
	_own_steps = {}
	cuts += 1
	head.rests()


func settled() -> bool: # as near to it as you get
	return _bent_v.length() < 0.06 and Vector2(velocity.x, velocity.z).length() < 0.12


func _to_it(eyes: Vector3) -> float: # how far down it is, from there
	var d: Vector3 = reach_to - eyes
	return atan2(d.y, maxf(Vector2(d.x, d.z).length(), 0.12))


func _physics_process(delta: float) -> void:
	_from = global_position
	_goes(delta)
	_here = global_position
	_steps(delta)


func _goes(delta: float) -> void:
	_bend(delta)
	_climb = 0.0
	wants = Vector3.ZERO
	if not _own_steps.is_empty():
		_take_steps(delta)
		return
	if not led.is_empty():
		_be_led(delta)
		return
	if hidden or seated:
		velocity = Vector3.ZERO
		running = false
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
	speed *= 1.0 - 0.22 * maxf(input.y, 0.0) - 0.08 * absf(input.x) # (nobody is as fast backwards, or sideways)
	var dir := (transform.basis * Vector3(input.x, 0, input.y))
	if is_on_floor() and dir != Vector3.ZERO:
		var n := get_floor_normal()
		_climb = -n.dot(dir.normalized()) / maxf(n.y, 0.3)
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
	wants = dir * speed
	_against_people()
	move_and_slide()
	if reach_to == null: # (you know what you are leaning on)
		_walk_into(dir * speed)
		_feel_bumps(delta, dir * speed)


## A body you walk into gives way (npc.gd `_room_for`), but it does not let you through: you go as fast as it
## goes, or past it.
func _against_people() -> void:
	for o: Node3D in get_tree().get_nodes_in_group("bodies"):
		if not ("chest" in o and "act" in o) or not o.is_visible_in_tree() or o.act in o.FLOOR_ACTS or o.act == "dead" or absf(o.global_position.y - global_position.y) > 1.0:
			continue
		var off: Vector3 = (global_position - (o.chest as Node3D).global_position) * Vector3(1, 0, 1)
		var deep: float = o.WIDE.get(o.look, 0.13) * o.scale.x + 0.13 - off.length()
		if deep <= -o.NEARLY or off.length() < 0.02:
			continue
		var way := off.normalized()
		var into := -(velocity * Vector3(1, 0, 1)).dot(way)
		if into > 0.0:
			velocity += way * into * minf(1.0 + deep / o.NEARLY, 1.0)


## To there in so many seconds, on your own feet: step by step, and not as if on wheels. `quiet`: nobody hears it.
func steps_to(to: Vector3, seconds: float, quiet := false) -> void:
	led = PackedVector3Array()
	var far := ((to - global_position) * Vector3(1, 0, 1)).length()
	_own_steps = {"from": global_position, "to": to, "k": 0.0, "t": maxf(seconds, 0.05), "n": maxi(1, roundi(far / 0.36)), "quiet": quiet}


func _take_steps(delta: float) -> void:
	var s := _own_steps
	s.k = minf(s.k + delta / s.t, 1.0)
	var all: float = smoothstep(0.0, 1.0, s.k) * s.n
	var push := (floorf(all) + smoothstep(0.0, 1.0, all - floorf(all)))
	var at: Vector3 = (s.from as Vector3).lerp(s.to, lerpf(all, push, 0.45) / s.n) # (a push, and another)
	velocity = (at - global_position) / delta
	running = false
	global_position = at
	if s.k >= 1.0:
		_own_steps = {}
		velocity = Vector3.ZERO


## Walking where you are taken: your own steps, your own head, not your own will.
func _be_led(delta: float) -> void:
	var to := led[0] - global_position
	to.y = 0.0
	var left := to.length()
	for i in led.size() - 1:
		left += ((led[i + 1] - led[i]) * Vector3(1, 0, 1)).length()
	# (nobody is at full speed at once, or until the last)
	_led_v = move_toward(maxf(_led_v, 0.3 * led_speed), led_speed * clampf(left / 0.3, 0.35, 1.0), 5.0 * delta)
	var move := to.normalized() * _led_v * delta
	velocity = to.normalized() * _led_v
	running = false
	if move.length() >= to.length():
		move = to
		led.remove_at(0)
		if led.is_empty():
			velocity = Vector3.ZERO
			_led_v = 0.0
	global_position += move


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


## The footfalls, and what they and your weight do to your head.
func _steps(delta: float) -> void:
	var now := (_here - _from) * Vector3(1, 0, 1) / delta
	var cut := now.length() > 5.0 # (that was no step)
	if cut:
		now = Vector3.ZERO
	var v := now.length()
	var moving := v > 0.25 and velocity != Vector3.ZERO and (is_on_floor() or not led.is_empty() or not _own_steps.is_empty())
	_bob = move_toward(_bob, 1.0 if moving else 0.0, delta * (4.0 if moving else 3.0))
	var steep := smoothstep(0.15, 0.6, absf(_climb))
	var stride := lerpf(STEP_RUN if running else STEP_WALK, STEP_STAIRS * (1.5 if running else 1.0), steep) * _even
	var heard: bool = not _own_steps.get("quiet", false) and not hidden
	var before := floori(_step_phase)
	if moving:
		_step_phase += v * delta / stride
		if floori(_step_phase) != before:
			head.heel(running)
			_even = 1.0 + (0.035 if steep > 0.5 else 0.06) * head.rhythm.next("step") # (a stair is as deep as it is)
			if heard:
				stepped.emit(global_position, running, false)
	else: # the foot that is in the air goes back, or comes down beside the other one
		var part := _step_phase - before
		if part > 0.3:
			_step_phase = minf(_step_phase + delta * 3.2, before + 1.0)
			if _step_phase >= before + 1.0:
				_step_phase = before + 1.0
				head.heel(false, 0.5)
				if heard:
					stepped.emit(global_position, false, true)
		else:
			_step_phase = maxf(_step_phase - delta * 2.0, before)
	var turn := angle_difference(_yaw_was, rotation.y) / delta
	_yaw_was = rotation.y
	var back := global_basis.inverse()
	if cut or absf(turn) > 14.0:
		turn = 0.0
		_v_was = now
	head.step(delta, back * now, back * _v_was, _step_phase, _bob, turn, _climb, stride, 0.5 if hidden else 1.0)
	_v_was = now


## Every picture: your eyes are somewhere between the last two places your body was at.
func _process(delta: float) -> void:
	if global_position.distance_squared_to(_here) > 1.0e-8: # (somebody has put you there)
		_from = global_position
		_here = global_position
	var f := Engine.get_physics_interpolation_fraction()
	var eyes := _from.lerp(_here, f) + _bent_was.lerp(bent, f) + Vector3(0, eye_height, 0)
	_follow_it(delta, _eyes, eyes)
	_eyes = eyes
	_rides(f)


func _rides(f: float) -> void:
	var much := float(Settings.now.shake)
	var big := clampf(eye_height / EYE_HEIGHT, 0.2, 1.0) # (lying down there is not much of a neck)
	var joint := Head.NECK * big
	neck.position = global_basis.inverse() * (_eyes - global_position) + head.place(f) * much - Vector3(0, joint.y, 0)
	neck.rotation = head.turned(f) * much
	camera.position = Basis(Vector3.RIGHT, camera.rotation.x) * joint
