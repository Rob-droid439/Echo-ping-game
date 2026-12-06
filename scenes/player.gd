extends CharacterBody3D
## Third-Person-Protagonist fuer Echo Cartographer 3D.
## D-Rig (Idle/Walk/Sprint) + SpringArm-Kamera. WASD kamerarelativ,
## Shift = Sprint (1,5x), Gehen = 0,7x Basis. Leertaste springen,
## E = Sonar-Ping (nur Arm-Blowback an der Gun, Beine laufen weiter).
## Gruppe "player" (Exit-Trigger, HUD, Pickups).

@export var speed: float = 5.0
@export var walk_mult: float = 0.7
@export var sprint_mult: float = 1.5
@export var sprint_fov_kick: float = 8.0
@export var sprint_lean: float = 0.14
@export var sprint_anim_blend_time: float = 0.18
@export var sprint_start_speed: float = 0.5
@export var sprint_stop_speed: float = 0.35
@export var sprint_body_sway: float = 0.018
@export var bob_amp_walk: float = 0.028
@export var bob_amp_sprint: float = 0.05
@export var bob_stride_len: float = 2.2
@export var foot_db_walk: float = -12.0
@export var foot_db_sprint: float = -8.0
@export var foot_pitch_bonus: float = 0.3
@export var accel: float = 20.0
@export var jump_velocity: float = 4.5
@export var mouse_sens: float = 0.0025
@export var turn_speed: float = 10.0
@export var rig_yaw_offset: float = 0.0
@export var cam_arm_length: float = 3.0
@export var cam_head_fade_dist: float = 0.7
@export var ping_cooldown: float = 4.0 / 3.0
@export var cam_pitch_min: float = -1.2
@export var cam_pitch_max: float = 0.25

const PING_SCENE: PackedScene = preload("res://scenes/sonar_ping.tscn")
const RS: GDScript = preload("res://scenes/run_state.gd")
const BASE_PING_RMAX: float = 25.0
const BASE_PING_SPEED: float = 15.625
const BLOWBACK_DUR: float = 0.28
const BLOWBACK_HAND: float = 0.08
const BLOWBACK_ARM: float = 0.04
const SFX_PING: AudioStream = preload("res://assets/audio/Ping.wav")
const SFX_DENIED: AudioStream = preload("res://assets/audio/PingNotReady.wav")
const SFX_WALK: AudioStream = preload("res://assets/audio/Walking_Idle.wav")

@onready var _rig: Node3D = $Rig
@onready var _arm: SpringArm3D = $CamArm
@onready var _cam: Camera3D = $CamArm/Camera3D
var _ap: AnimationPlayer
var _sfx_ping: AudioStreamPlayer
var _sfx_denied: AudioStreamPlayer
var _sfx_walk: AudioStreamPlayer
var _cam_base_h: float = 0.0
var _bob_phase: float = 0.0
var _pitch: float = -0.18
var _ping_left: float = 0.0
var _sprinting: bool = false
var _base_fov: float = 70.0
var _sprint_anim_blend: float = 0.0
var _anim_rate: float = 1.0
var _run_sway_phase: float = 0.0
var _blowback_t: float = 0.0
var _skel: Skeleton3D
var _bone_hand: int = -1
var _bone_forearm: int = -1
var _spawn_pos := Vector3.ZERO
var _spawn_yaw := 0.0
var _excluded: Array = []
var _control_locked := false


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_spawn_pos = global_position
	_spawn_yaw = rotation.y
	rotation.x = 0.0
	rotation.z = 0.0
	# Stabile Third-Person-Kamera: eigene Kapsel + Droiden ignorieren (sonst snappt
	# der Arm auf ~0 und poppt raus), nur Welt (Mask 1), Shape=Sphere aus tscn.
	_arm.collision_mask = 1
	_arm.add_excluded_object(get_rid())
	_excluded.append(get_rid())
	_exclude_actors()
	call_deferred("_exclude_actors")
	_arm.rotation = Vector3(_pitch, 0.0, 0.0)
	_ap = _rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for a in ["D_Anim_Idle", "D_Anim_Walk", "D_Anim_Sprint"]:
		if _ap.has_animation(a):
			_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_ap.play("D_Anim_Idle")
	_base_fov = _cam.fov
	var skels := _rig.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skel = skels[0] as Skeleton3D
	if _skel != null:
		_bone_hand = _skel.find_bone("Hand_R")
		_bone_forearm = _skel.find_bone("Forearm_R")
	_arm.spring_length = cam_arm_length
	_arm.rotation.x = _pitch
	_cam_base_h = _cam.h_offset
	# Schritt-Sound: Duplikat des Streams bekommt eigene Loop-Settings,
	# der geteilte Import bleibt unberuehrt. Lautstaerke bewusst low.
	var walk_stream := (SFX_WALK as AudioStreamWAV).duplicate() as AudioStreamWAV
	walk_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	walk_stream.loop_begin = 0
	walk_stream.loop_end = int(walk_stream.get_length() * walk_stream.mix_rate)
	_sfx_walk = AudioStreamPlayer.new()
	_sfx_walk.stream = walk_stream
	_sfx_walk.volume_db = foot_db_walk
	add_child(_sfx_walk)
	_sfx_ping = AudioStreamPlayer.new()
	_sfx_ping.stream = SFX_PING
	add_child(_sfx_ping)
	_sfx_denied = AudioStreamPlayer.new()
	_sfx_denied.stream = SFX_DENIED
	add_child(_sfx_denied)


func _exclude_actors() -> void:
	# SpringArm soll nur an der Welt (Layer 1 Statics) kuerzen, nicht an
	# Droiden-CharacterBodies (Gruppe echo_receiver) – sonst Zoom-Popping,
	# sobald ein Droid hinter dem Spieler durchlaeuft. Spieler selbst auch.
	if _arm == null or get_tree() == null:
		return
	for n in get_tree().get_nodes_in_group("echo_receiver"):
		if n is CollisionObject3D:
			var rid: RID = (n as CollisionObject3D).get_rid()
			if not _excluded.has(rid):
				_arm.add_excluded_object(rid)
				_excluded.append(rid)


func respawn() -> void:
	set_control_locked(false)
	reset_cinematic_camera()
	global_position = _spawn_pos
	rotation = Vector3(0.0, _spawn_yaw, 0.0)
	velocity = Vector3.ZERO
	_ping_left = 0.0
	_blowback_t = 0.0
	_clear_blowback()
	_pitch = -0.18
	_arm.rotation = Vector3(_pitch, 0.0, 0.0)
	if _sfx_walk != null and _sfx_walk.playing:
		_sfx_walk.stop()
	_bob_phase = 0.0
	_sprint_anim_blend = 0.0
	_anim_rate = 1.0
	_run_sway_phase = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _control_locked:
		return
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# ESC is owned by the pause menu (PauseMenu node in every level).
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sens)
		rotation.x = 0.0
		rotation.z = 0.0
		_pitch = clampf(_pitch - event.relative.y * mouse_sens, cam_pitch_min, cam_pitch_max)
		_arm.rotation = Vector3(_pitch, 0.0, 0.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			cast_ping()


func cast_ping() -> bool:
	if not try_ping():
		_sfx_denied.play()
		return false
	_sfx_ping.play()
	# Nur Arm-Blowback (kein Vollkoerper-Wurf): Beine laufen weiter.
	_blowback_t = BLOWBACK_DUR
	return true


func try_ping() -> bool:
	if _ping_left > 0.0:
		return false
	var ping: Node3D = PING_SCENE.instantiate()
	var rs = RS.inst(get_tree())
	ping.set("rmax", BASE_PING_RMAX * rs.radius_mult())
	ping.set("expand_speed", BASE_PING_SPEED * rs.speed_mult())
	var host: Node = get_tree().current_scene
	if host == null:
		host = get_parent()
	host.add_child(ping)
	ping.global_position = global_position + Vector3(0.0, 1.0, 0.0)
	_ping_left = ping_cooldown
	return true


func get_ping_cooldown_frac() -> float:
	return clampf(1.0 - _ping_left / ping_cooldown, 0.0, 1.0)


## Ziel-Tempo (Test-Hook): Sprint 1,5x / Gehen 0,7x Basis.
func _target_speed(sprint: bool) -> float:
	return speed * (sprint_mult if sprint else walk_mult)


func is_sprinting() -> bool:
	return _sprinting


## Fang-Cinematic: Eingabe und Bewegung einfrieren, ohne den Tree zu pausieren.
func set_control_locked(locked: bool) -> void:
	_control_locked = locked
	if locked:
		velocity = Vector3.ZERO
		_sprinting = false
		_blowback_t = 0.0
		_clear_blowback()
		if _sfx_walk != null and _sfx_walk.playing:
			_sfx_walk.stop()
		if _ap != null:
			_ap.play("D_Anim_Idle")


func is_control_locked() -> bool:
	return _control_locked


func get_camera() -> Camera3D:
	return _cam


func get_camera_arm() -> SpringArm3D:
	return _arm


func get_camera_base_fov() -> float:
	return _base_fov


func get_camera_base_offset() -> Vector2:
	return Vector2(_cam_base_h, 0.0)


## Stellt FOV, Roll und Shake-Offsets nach der Cinematic exakt zurueck.
func reset_cinematic_camera() -> void:
	if _cam == null:
		return
	_cam.fov = _base_fov
	_cam.h_offset = _cam_base_h
	_cam.v_offset = 0.0
	_cam.rotation.z = 0.0
	if _arm != null:
		_arm.spring_length = cam_arm_length


func _physics_process(delta: float) -> void:
	_exclude_actors()
	_ping_left = maxf(0.0, _ping_left - delta)
	if _control_locked:
		velocity = Vector3.ZERO
		return
	var iv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		iv.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		iv.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		iv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		iv.x += 1.0
	if iv.length() > 1.0:
		iv = iv.normalized()
	# Kamerarelativ auf Boden projiziert: nur Yaw zahlt, kein Pitch-Rest.
	var yaw_basis: Basis = Basis(Vector3.UP, rotation.y)
	var dir: Vector3 = yaw_basis * Vector3(iv.x, 0.0, iv.y)
	if dir.length() > 0.001:
		dir = dir.normalized()
	# Sprint: Shift + Bewegungsinput (alle Richtungen, kein Stamina).
	# Gehen = 0,7x, Sprint = 1,5x Basis. Luft-Tempo bleibt (Momentum).
	_sprinting = Input.is_physical_key_pressed(KEY_SHIFT) and iv.length() > 0.1
	var target_speed := _target_speed(_sprinting)
	velocity.x = move_toward(velocity.x, dir.x * target_speed, accel * delta)
	velocity.z = move_toward(velocity.z, dir.z * target_speed, accel * delta)
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = jump_velocity
	else:
		velocity.y = minf(velocity.y, 0.0)
	move_and_slide()
	_update_feel(delta)
	# Kamera: Arm ein-/ausfahren lassen, bei Wandnaehe Kopf ausblenden
	# statt Kamera in den Schaedel zu fahren (First-Person-Fallback).
	if _arm != null and _rig != null:
		_rig.visible = _arm.get_hit_length() > cam_head_fade_dist
	# Upright-Lock: verhindert schleichendes Verkippen -> inkonsistente Cam.
	rotation.x = 0.0
	rotation.z = 0.0
	_update_anim(delta)
	_update_blowback(delta)


## Gun-Blowback: Hand + Unterarm federn beim Schuss zurueck (Translations-
## Override auf der live-animierten Pose = lagert sich auf Walk/Sprint/Idle,
## kein Einfrieren der Beine). Sin-Huellkurve: schnell raus, weich zurueck.
func _update_blowback(delta: float) -> void:
	if _skel == null or _blowback_t <= 0.0:
		return
	_blowback_t = maxf(0.0, _blowback_t - delta)
	if _blowback_t <= 0.0 or _bone_hand < 0 or _bone_forearm < 0:
		_clear_blowback()
		return
	var phase: float = 1.0 - _blowback_t / BLOWBACK_DUR
	var punch: float = sin(phase * PI)
	var back: Vector3 = (_rig.global_transform.basis.z).normalized()
	var down := Vector3(0.0, -1.0, 0.0)
	var hp: Transform3D = _skel.get_bone_global_pose(_bone_hand)
	hp.origin += (back * BLOWBACK_HAND + down * 0.03) * punch
	_skel.set_bone_global_pose_override(_bone_hand, hp, punch, true)
	var fp: Transform3D = _skel.get_bone_global_pose(_bone_forearm)
	fp.origin += (back * BLOWBACK_ARM + down * 0.015) * punch
	_skel.set_bone_global_pose_override(_bone_forearm, fp, punch, true)


func is_blowback_active() -> bool:
	return _blowback_t > 0.0


## Override hart zuruecksetzen: clear() stoppt nur das Anwenden, der Getter
## behielte sonst die letzte Pose (sichtbar in Tests, unsichtbar im Spiel —
## trotzdem explizit sauber).
func _clear_blowback() -> void:
	if _skel == null:
		return
	_skel.clear_bones_global_pose_override()
	if _bone_hand >= 0:
		_skel.set_bone_global_pose_override(_bone_hand, Transform3D.IDENTITY, 0.0, true)
	if _bone_forearm >= 0:
		_skel.set_bone_global_pose_override(_bone_forearm, Transform3D.IDENTITY, 0.0, true)


func _update_anim(delta: float) -> void:
	if not is_on_floor():
		return
	var planar := Vector2(velocity.x, velocity.z).length()
	# Keep a little hysteresis at the movement threshold. This prevents a
	# sprint clip/lean flicker when acceleration briefly dips below 0.5 m/s.
	var sprinting_now: bool = _sprinting and planar > sprint_start_speed
	if _sprint_anim_blend > 0.01 and _sprinting and planar > sprint_stop_speed:
		sprinting_now = true
	var sprint_target := 1.0 if sprinting_now else 0.0
	_sprint_anim_blend = move_toward(
		_sprint_anim_blend, sprint_target,
		delta / maxf(sprint_anim_blend_time, 0.001))
	var want := &"D_Anim_Idle"
	var rate := 1.0
	if planar > 0.5:
		if _sprint_anim_blend > 0.5 and _ap.has_animation("D_Anim_Sprint"):
			want = &"D_Anim_Sprint"
			# The authored sprint cycle is for 7.5 m/s. Ramp its playback rate
			# with real velocity so the first stride does not pop or foot-slide.
			rate = clampf(planar / maxf(_target_speed(true), 0.001), 0.72, 1.08)
		else:
			want = &"D_Anim_Walk"
			rate = walk_mult
	if _ap.current_animation != want:
		_ap.play(want, sprint_anim_blend_time)
	_anim_rate = lerpf(_anim_rate, rate, clampf(delta * 12.0, 0.0, 1.0))
	_ap.speed_scale = _anim_rate
	# Sprint-Feeling follows the same blend as the animation, not the key
	# state. Camera and body therefore settle on the same visual timing.
	_cam.fov = lerpf(_cam.fov, _base_fov + sprint_fov_kick * _sprint_anim_blend, 7.0 * delta)
	_rig.rotation.x = lerpf(_rig.rotation.x, -sprint_lean * _sprint_anim_blend, 8.0 * delta)
	_run_sway_phase = fmod(_run_sway_phase + planar * delta * 1.35, TAU)
	var sway := sin(_run_sway_phase) * sprint_body_sway * _sprint_anim_blend
	_rig.rotation.z = lerpf(_rig.rotation.z, sway, 8.0 * delta)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.5:
		# Rig ist Kind des Bodies: Welt-Yaw in Body-lokal umrechnen.
		# Sonst steht das Mesh bei gedrehter Kamera (Body-Yaw != 0) schief.
		var target_world := atan2(-flat.x, -flat.z) + rig_yaw_offset
		_rig.rotation.y = lerp_angle(_rig.rotation.y, target_world - rotation.y, turn_speed * delta)


## Schritt-Gefuehl (Stufe 10c): Schritt-Loop (Walking_Idle) nur am
## Boden bei Bewegung, Pitch/Lautstaerke am Tempo, plus Kamera-Bob und
## leichtes seitliches Schwanken — pro Bob-Zyklus 2 Schritte (Dips).
## Alles diskret sanft (lerp), damit Sprint-Ein-/Ausstieg nicht ruckt.
func _update_feel(delta: float) -> void:
	if _cam == null or _sfx_walk == null:
		return
	var planar := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and planar > 0.5
	var sprinting_now: bool = _sprinting and planar > 0.5
	var walk_speed := _target_speed(false)
	var sprint_speed := _target_speed(true)
	var t := clampf((planar - walk_speed) / maxf(sprint_speed - walk_speed, 0.001), 0.0, 1.0)
	if moving:
		# Bob-Phase am Planartempo: volle Zyklik alle bob_stride_len Meter,
		# Dips = Schritte (2 pro Zyklus), Amplitude sprinttaeglich tiefer.
		_bob_phase = fmod(_bob_phase + planar / bob_stride_len * delta, 1.0)
		var dip := absf(sin(_bob_phase * PI * 2.0))
		var amp := (bob_amp_sprint if sprinting_now else bob_amp_walk)
		_cam.v_offset = lerpf(_cam.v_offset, -dip * amp, 10.0 * delta)
		_cam.h_offset = lerpf(_cam.h_offset,
			_cam_base_h + cos(_bob_phase * PI * 2.0) * 0.02 * (1.0 if sprinting_now else 0.6),
			10.0 * delta)
		# Schritte: Loop nur im Laufen; Sprint hoert sich schneller an.
		if not _sfx_walk.playing:
			_sfx_walk.play()
		_sfx_walk.pitch_scale = 1.0 + foot_pitch_bonus * t
		_sfx_walk.volume_db = lerpf(foot_db_walk, foot_db_sprint, t)
	else:
		_bob_phase = 0.0
		_cam.v_offset = lerpf(_cam.v_offset, 0.0, 8.0 * delta)
		_cam.h_offset = lerpf(_cam.h_offset, _cam_base_h, 8.0 * delta)
		if _sfx_walk.playing:
			_sfx_walk.stop()
