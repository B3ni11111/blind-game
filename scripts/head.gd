extends RefCounted
## What your eyes ride on: a neck, and under it a body that has weight.
##  - walking: you are low when a heel comes down and high when you go over that leg, and a little over
##    the foot you stand on. No step is quite like the last. Your eyes stay on what is ahead (`FOCUS`),
##    as eyes do: the picture sways around it instead of jumping.
##  - running: lowest in the middle of a step, highest in the air, and every heel goes right through you.
##  - it takes a moment until all of you is on its way, and you swing on when you stop.
##  - standing, you breathe, and nobody stands quite still. After running you breathe hard.
##  - on the stairs every step lifts you, or lets you down.
## It is worked out in the same small steps of time as your body (player.gd), and shown somewhere between
## the last two of them: the same walk on every screen. All of it goes with "Shaking" in the settings.
## Where you look is yours alone: nothing here ever holds it back.

const NECK := Vector3(0, 0.07, -0.065)  # your eyes, from what your head turns on
const FOCUS := 2.4                      # m
const MOST := 0.05                      # how far you swing (m): your eyes never leave your body

var at := Vector3.ZERO                  # where your eyes are, from where a statue has them (your space)
var tilt := Vector3.ZERO                # how your head is turned by it (pitch, yaw, roll)
var puff := 0.0                         # how much out of breath you are (0..1)
var afraid := 0.0                       # (main.gd)
var _at_was := Vector3.ZERO
var _tilt_was := Vector3.ZERO
var _sag := Vector3.ZERO                # your weight: it stays behind when you set off, and goes on when you stop
var _sag_v := Vector3.ZERO
var _jolt := 0.0                        # what goes up through your legs
var _jolt_v := 0.0
var _lean := 0.0
var _climb := 0.0
var _air := 0.0
var _t := 0.0
var _uneven := 1.0                      # this step
var _aside := 1.0
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	_dice.seed = 7


## Somewhere else from one moment to the next: you stand there.
func rests() -> void:
	_sag = Vector3.ZERO
	_sag_v = Vector3.ZERO
	_jolt = 0.0
	_jolt_v = 0.0
	_lean = 0.0


## A heel comes down.
func heel(running: bool, how := 1.0) -> void:
	_jolt_v -= (0.27 if running else 0.085) * how * _uneven
	_uneven = _dice.randf_range(0.8, 1.15)
	_aside = _dice.randf_range(0.75, 1.2)


## Something goes through the floor, or through you (1: as bad as it gets).
func jolt(how: float) -> void:
	_jolt_v = minf(_jolt_v, -0.55 * how)


## `v`: how you go, `was`: how you went a moment ago (your space). `phase`: the steps you have taken.
## `w`: 0 you stand .. 1 you walk. `turn`: how fast you turn. `climb`: how steep it is where you go.
## `calm`: how still you hold yourself (hiding).
func step(dt: float, v: Vector3, was: Vector3, phase: float, w: float, turn: float, climb: float, stride: float, calm: float) -> void:
	_at_was = at
	_tilt_was = tilt
	_t += dt
	w = smoothstep(0.0, 1.0, w)
	var fast := Vector2(v.x, v.z).length()
	var run := smoothstep(1.75, 2.9, fast)

	# the legs
	var p := phase - 0.07 # (the knee gives a little before it carries)
	var over := (sqrt(pow(sin(PI * p), 2.0) + 0.04) - 0.2) / 0.82
	var up := lerpf(-0.034 + 0.034 * _uneven * over, -0.036 + 0.031 * cos(TAU * (phase - 0.78)), run)
	var side := sin(PI * p) * lerpf(0.019, 0.012, run) * _aside
	var gait := Vector3(side, up, 0.006 * cos(TAU * (phase - 0.3))) * w
	# the stairs: up with the leg that is there already, down onto the next one
	_climb = lerpf(_climb, climb * w, 1.0 - exp(-dt * 8.0))
	var part := fposmod(phase, 1.0)
	gait.y += 0.42 * _climb * stride * ((smoothstep(0.08, 0.8, part) if _climb > 0.0 else smoothstep(0.3, 1.0, part)) - part)

	# your weight
	var push := (v - was) / dt
	push.y = 0.0
	for i in 2:
		var h := dt * 0.5
		_sag_v += (-push * 0.3 - _sag * 100.0 - _sag_v * 10.0) * h
		_sag = (_sag + _sag_v * h).limit_length(MOST)
		_jolt_v += (-_jolt * 980.0 - _jolt_v * 21.0) * h
		_jolt += _jolt_v * h
	_lean = lerpf(_lean, clampf(turn * (0.004 + 0.0055 * fast), -0.04, 0.04), 1.0 - exp(-dt * 6.0))

	# your breath, and that nobody stands quite still
	puff = clampf(puff + (dt / 7.0 if fast > 2.2 else -dt / 11.0), 0.0, 1.0)
	_air += dt * TAU * lerpf(0.23, 0.72, maxf(puff, afraid * 0.7))
	var breath := sin(_air + 0.45 * sin(_air)) * calm
	var deep := lerpf(0.0018, 0.0085, puff)
	var idle := (1.0 - w) * calm
	var stands := Vector3(0.0028 * sin(_t * 0.71) + 0.0015 * sin(_t * 1.93 + 1.0), 0.0, 0.0022 * sin(_t * 0.53 + 2.0) + 0.0013 * sin(_t * 1.61)) * idle

	at = gait + _sag + stands + Vector3(0.0, _jolt + breath * deep, breath * deep * 0.35)
	tilt = Vector3(
		-(gait.y + 0.017 * w) / FOCUS + _sag.z * 0.2 + _jolt * 1.3 + breath * lerpf(0.0007, 0.0045, puff),
		gait.x / FOCUS,
		_lean - gait.x * 0.25 - _sag.x * 0.3 + 0.0013 * sin(_t * 0.62 + 0.5) * idle)


## The same, `f` of the way from the last but one of those steps to the last.
func place(f: float) -> Vector3:
	return _at_was.lerp(at, f)


func turned(f: float) -> Vector3:
	return _tilt_was.lerp(tilt, f)
