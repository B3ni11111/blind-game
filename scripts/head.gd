extends RefCounted
## What your eyes ride on: a neck, and under it a body that has weight.
##  - walking: you are low when a heel comes down and high when you go over that leg, and a little over
##    the foot you stand on. No step is quite like the last. Your eyes stay on what is ahead (`FOCUS`),
##    as eyes do: the picture sways around it instead of jumping.
##  - running: lowest in the middle of a step, highest in the air, and every heel goes right through you.
##  - it takes a moment until all of you is on its way, and you swing on when you stop.
##  - standing, you breathe, and nobody holds a head quite still: it drifts, never twice the same way
##    (less than 0.6 degrees). After running you breathe hard.
##  - a loud noise: a small start towards it (`starts`), and back.
##  - on the stairs every step lifts you, or lets you down.
## It is worked out in the same small steps of time as your body (player.gd), and shown somewhere between
## the last two of them: the same walk on every screen. All of it goes with "Shaking" in the settings.
## Where you look is yours alone: nothing here ever holds it back.

const NECK := Vector3(0, 0.07, -0.065)  # your eyes, from what your head turns on
const FOCUS := 2.4                      # m
const Rhythm := preload("res://scripts/rhythm.gd")
const HELD := 0.0065                    # rad: how far it drifts while you hold it still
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
var _start := Vector2.ZERO              # (pitch, yaw) a noise, and your head is half way there
var _start_v := Vector2.ZERO
var _uneven := 1.0                      # this step
var _aside := 1.0
var rhythm := Rhythm.new("you")
var _drift := []                        # pitch, yaw, roll; and where you stand: aside, ahead


func _init() -> void:
	for slow in [1.25, 1.5, 1.9, 1.6, 1.8]:
		_drift.append(Rhythm.Drift.new(rhythm, slow))


## Somewhere else from one moment to the next: you stand there.
func rests() -> void:
	_sag = Vector3.ZERO
	_sag_v = Vector3.ZERO
	_jolt = 0.0
	_jolt_v = 0.0
	_lean = 0.0
	_start = Vector2.ZERO
	_start_v = Vector2.ZERO


## A heel comes down.
func heel(running: bool, how := 1.0) -> void:
	_jolt_v -= (0.27 if running else 0.085) * how * _uneven
	_uneven = 0.97 + 0.11 * rhythm.next("heel")
	_aside = 0.98 + 0.16 * rhythm.next("aside", 0.6)


## Something goes through the floor, or through you (1: as bad as it gets).
func jolt(how: float) -> void:
	_jolt_v = minf(_jolt_v, -0.55 * how)


## Something loud, over there (your space): `how` 0..1.
func starts(way: Vector3, how: float) -> void:
	if _start.length() + _start_v.length() * 0.05 > 0.012: # (one at a time)
		return
	var yaw := clampf(atan2(-way.x, -way.z), -1.0, 1.0)
	var pitch := clampf(atan2(way.y, Vector2(way.x, way.z).length()), -0.6, 0.6)
	_start_v = Vector2(pitch * 0.6 + 0.12, yaw) * 1.1 * how


## `v`: how you go, `was`: how you went a moment ago (your space). `phase`: the steps you have taken.
## `w`: 0 you stand .. 1 you walk. `turn`: how fast you turn. `climb`: how steep it is where you go.
## `calm`: how still you hold yourself (hiding).
func step(dt: float, v: Vector3, was: Vector3, phase: float, w: float, turn: float, climb: float, stride: float, calm: float) -> void:
	_at_was = at
	_tilt_was = tilt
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
		_start_v += (-_start * 90.0 - _start_v * 15.0) * h
		_start += _start_v * h
	_lean = lerpf(_lean, clampf(turn * (0.004 + 0.0055 * fast), -0.04, 0.04), 1.0 - exp(-dt * 6.0))

	# your breath, and that nobody stands quite still
	puff = clampf(puff + (dt / 7.0 if fast > 2.2 else -dt / 11.0), 0.0, 1.0)
	_air += dt * TAU * lerpf(0.23, 0.72, maxf(puff, afraid * 0.7))
	var breath := sin(_air + 0.45 * sin(_air)) * calm
	var deep := lerpf(0.0018, 0.0085, puff)
	var idle := (1.0 - w) * calm
	var held := _drift.map(func(d): return d.step(dt))
	var stands := Vector3(0.0042 * held[3], 0.0, 0.0035 * held[4]) * idle

	at = gait + _sag + stands + Vector3(0.0, _jolt + breath * deep, breath * deep * 0.35)
	tilt = Vector3(
		-(gait.y + 0.017 * w) / FOCUS + _sag.z * 0.2 + _jolt * 1.3 + breath * lerpf(0.0007, 0.0045, puff) + HELD * held[0] * idle + _start.x,
		gait.x / FOCUS + HELD * held[1] * idle + _start.y,
		_lean - gait.x * 0.25 - _sag.x * 0.3 + HELD * 0.6 * held[2] * idle - _start.y * 0.3)


## The same, `f` of the way from the last but one of those steps to the last.
func place(f: float) -> Vector3:
	return _at_was.lerp(at, f)


func turned(f: float) -> Vector3:
	return _tilt_was.lerp(tilt, f)
