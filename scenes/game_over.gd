extends CanvasLayer
## Game-Over: erst eine kurze Fang-Cinematic (Droiden-Lunge, Kamera-Punch,
## Slow-Mo, Glitch/Scanlines, Letterbox), dann das Menue.
## Die Sequenz laeuft in Echtzeit (Time.get_ticks_msec), damit Slow-Mo nur
## die Welt verlangsamt, nicht die Inszenierung. Look via menu_style.gd.

const MS := preload("res://scenes/menu_style.gd")
const SFX_OVER: AudioStream = preload("res://assets/audio/GameOver.wav")
const SFX_STING: AudioStream = preload("res://assets/audio/EnemyAlertRed.wav")
const CATCH_SHADER: Shader = preload("res://scenes/catch_fx.gdshader")

const CATCH_TIME := 2.15
const IMPACT_T := 0.42
const BAR_H := 88.0

var _sfx: AudioStreamPlayer
var _sting: AudioStreamPlayer

var _dim: ColorRect
var _fx: ColorRect
var _fx_mat: ShaderMaterial
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _cine_title: Label
var _cine_kick: Label

var _cine := false
var _menu_shown := false
var _cine_t := 0.0
var _start_ms := 0
var _droid: Node3D
var _player: Node3D
var _cam: Camera3D
var _cine_cam: Camera3D
var _cine_from := Vector3.ZERO
var _cine_to := Vector3.ZERO
var _cine_look := Vector3.ZERO
var _droid_from := Vector3.ZERO
var _droid_to := Vector3.ZERO
var _droid_yaw := 0.0
var _frozen: Array = []
var _eye: OmniLight3D
var _fill: OmniLight3D

@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/Margin/VBox/Title
@onready var _sub: Label = $Center/Panel/Margin/VBox/Sub
@onready var _retry: Button = $Center/Panel/Margin/VBox/Retry
@onready var _reload: Button = $Center/Panel/Margin/VBox/Reload
@onready var _main_menu: Button = $Center/Panel/Margin/VBox/MainMenu


func _ready() -> void:
	add_to_group("game_over")
	visible = false
	set_process(false)
	_dim = $Dim
	MS.apply_panel(_panel)
	MS.style_title(_title, MS.DANGER, 46)
	MS.style_text(_sub, 18)
	MS.style_button(_retry, true)
	MS.style_button(_reload, false)
	MS.style_button(_main_menu, false)
	_retry.pressed.connect(_on_retry)
	_reload.pressed.connect(_on_reload)
	_main_menu.pressed.connect(_on_main_menu)
	_sfx = AudioStreamPlayer.new()
	_sfx.stream = SFX_OVER
	add_child(_sfx)
	_sting = AudioStreamPlayer.new()
	_sting.stream = SFX_STING
	_sting.volume_db = -2.0
	_sting.pitch_scale = 0.72
	add_child(_sting)
	_build_cinematic()


func _build_cinematic() -> void:
	_fx = ColorRect.new()
	_fx.name = "CatchFX"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = CATCH_SHADER
	_fx.material = _fx_mat
	add_child(_fx)
	move_child(_fx, 0)

	_bar_top = ColorRect.new()
	_bar_top.name = "BarTop"
	_bar_top.color = Color.BLACK
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar_top.offset_bottom = 0.0
	add_child(_bar_top)

	_bar_bot = ColorRect.new()
	_bar_bot.name = "BarBottom"
	_bar_bot.color = Color.BLACK
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar_bot.offset_top = 0.0
	add_child(_bar_bot)

	_cine_title = Label.new()
	_cine_title.name = "CatchTitle"
	_cine_title.text = "ERWISCHT"
	_cine_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cine_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cine_title.set_anchors_preset(Control.PRESET_CENTER)
	_cine_title.offset_left = -300.0
	_cine_title.offset_top = -44.0
	_cine_title.offset_right = 300.0
	_cine_title.offset_bottom = 44.0
	_cine_title.pivot_offset = Vector2(300, 44)
	_cine_title.modulate.a = 0.0
	MS.style_title(_cine_title, MS.DANGER, 54)
	add_child(_cine_title)

	_cine_kick = Label.new()
	_cine_kick.name = "CatchKicker"
	_cine_kick.text = "// KONTAKTVERLUST"
	_cine_kick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cine_kick.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cine_kick.position = Vector2(-240, -150)
	_cine_kick.size = Vector2(480, 20)
	_cine_kick.modulate.a = 0.0
	MS.style_mono(_cine_kick, 11, MS.DANGER)
	add_child(_cine_kick)


## Einstieg aus droid_ai._caught: Cinematic starten, Menue folgt am Ende.
func play_catch_animation(droid: Node = null, player: Node = null) -> void:
	if _cine or _menu_shown or visible:
		return
	_droid = droid as Node3D
	_player = player as Node3D
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _droid == null or _player == null:
		show_game_over()
		return
	_cine = true
	_menu_shown = false
	_cine_t = 0.0
	_start_ms = Time.get_ticks_msec()
	_setup_capture()
	visible = true
	_dim.color.a = 0.0
	_panel.visible = false
	_fx.visible = true
	_bar_top.visible = true
	_bar_bot.visible = true
	_cine_title.modulate.a = 0.0
	_cine_kick.modulate.a = 0.0
	_fx_mat.set_shader_parameter("intensity", 0.0)
	_fx_mat.set_shader_parameter("flash", 0.0)
	_fx_mat.set_shader_parameter("blackout", 0.0)
	_fx_mat.set_shader_parameter("time_s", 0.0)
	_sting.play()
	set_process(true)


func _setup_capture() -> void:
	if _player.has_method("set_control_locked"):
		_player.set_control_locked(true)
	# Die eigene Kamera blendet das Rig aus, wenn sie nah an einer Wand ist.
	# Fuer die Cinematic muss der Spieler aber sichtbar bleiben.
	var rig := _player.get_node_or_null("Rig")
	if rig is Node3D:
		(rig as Node3D).visible = true
	_cam = _player.call("get_camera") as Camera3D

	# Alle Droiden anhalten, damit keine Zweite ins Bild laeuft.
	_frozen.clear()
	for d in get_tree().get_nodes_in_group("echo_receiver"):
		if d is Node3D:
			(d as Node3D).set_physics_process(false)
			_frozen.append(d)
	_droid.set_physics_process(false)

	# Lunge-Ziel: direkt auf die Brust des Spielers.
	var to_droid := _droid.global_position - _player.global_position
	to_droid.y = 0.0
	var dir := to_droid.normalized()
	if to_droid.length() < 0.01:
		dir = -_player.global_transform.basis.z
	_droid_from = _droid.global_position
	_droid_to = _player.global_position + dir * 0.72
	_droid_to.y = _player.global_position.y + 0.42
	_droid.look_at(Vector3(_player.global_position.x,
		_droid.global_position.y, _player.global_position.z), Vector3.UP)
	_droid_yaw = _droid.rotation.y
	var ap := _droid.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and ap.has_animation("E_Anim_Alert"):
		ap.play("E_Anim_Alert", 0.05, 2.2)
	# Roter Augenblitz als eigenes Licht (unabhaengig vom Droiden-Material).
	_eye = OmniLight3D.new()
	_eye.light_color = Color(1.0, 0.08, 0.22)
	_eye.omni_range = 5.5
	_eye.light_energy = 0.0
	_eye.position = Vector3(0.0, 1.5, -0.28)
	_droid.add_child(_eye)
	# Front-Fill vor dem Gesicht: hebt die Silhouette vom dunklen Hintergrund.
	_fill = OmniLight3D.new()
	_fill.light_color = Color(1.0, 0.16, 0.30)
	_fill.omni_range = 3.4
	_fill.light_energy = 0.0
	_fill.position = Vector3(0.0, 1.35, -0.85)
	_droid.add_child(_fill)

	# Eigene Cinematic-Kamera: schraeg hinter der rechten Schulter, Blick
	# auf Droid und Spieler. So bleibt der Fang lesbar, statt hinter dem
	# Spielermodell zu verschwinden.
	var p := _player.global_position
	var d := _droid.global_position
	var back := _player.global_transform.basis.z
	var right := _player.global_transform.basis.x
	_cine_from = p + back * 2.75 + right * 1.85 + Vector3.UP * 1.95
	_cine_to = p + back * 2.15 + right * 1.35 + Vector3.UP * 1.70
	_cine_look = (p + d) * 0.5 + Vector3.UP * 1.18
	_cine_cam = Camera3D.new()
	_cine_cam.name = "CatchCamera"
	_cine_cam.fov = 62.0
	_cine_cam.near = 0.05
	var host: Node = get_tree().current_scene
	if host == null:
		host = _player.get_parent()
	host.add_child(_cine_cam)
	_cine_cam.global_position = _safe_cam_pos(p + Vector3.UP * 1.2, _cine_from)
	_cine_cam.look_at(_cine_look, Vector3.UP)
	_cine_cam.current = true


## Kamera nicht in Waende setzen: kurzer Ray von der Spielermitte zum
## Wunschpunkt, Droiden und Spieler ausgenommen.
func _safe_cam_pos(origin: Vector3, want: Vector3) -> Vector3:
	var space := _player.get_world_3d().direct_space_state
	if space == null:
		return want
	var q := PhysicsRayQueryParameters3D.create(origin, want, 1)
	q.exclude = [_player.get_rid()]
	for d in _frozen:
		if d is CollisionObject3D:
			q.exclude.append((d as CollisionObject3D).get_rid())
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return want
	return (hit.position as Vector3).lerp(origin, 0.08)


func _process(_delta: float) -> void:
	if not _cine:
		return
	_cine_t = float(Time.get_ticks_msec() - _start_ms) / 1000.0
	_animate_capture(_cine_t)
	if _cine_t >= CATCH_TIME:
		_finish_catch()


func _animate_capture(t: float) -> void:
	# Letterbox.
	var lb := _ease_out(clampf(t / 0.28, 0.0, 1.0)) * BAR_H
	_bar_top.offset_bottom = lb
	_bar_bot.offset_top = -lb

	# Lunge: ease-in, kleiner Bogen, Impact-Zittern.
	var p := clampf(t / IMPACT_T, 0.0, 1.0)
	var e := p * p
	var pos := _droid_from.lerp(_droid_to, e)
	pos.y += sin(p * PI) * 0.16
	if t > IMPACT_T:
		var decay := exp(-4.5 * (t - IMPACT_T))
		pos += Vector3(sin(t * 91.0), cos(t * 77.0), sin(t * 63.0)) \
			* 0.012 * decay
	_droid.global_position = pos
	_droid.rotation.y = _droid_yaw + sin(t * 40.0) * 0.02 * e
	_droid.rotation.x = -0.22 * e
	if _eye != null:
		_eye.light_energy = 3.0 * e + sin(t * 90.0) * 0.5 * e
	if _fill != null:
		_fill.light_energy = 2.2 * e

	# Cinematic-Kamera: langsamer Push-in, Rumble, harter Punch am Impact.
	var amp := 0.0022 * smoothstep(0.10, IMPACT_T, t)
	if t > IMPACT_T:
		amp += 0.030 * exp(-5.5 * (t - IMPACT_T))
	if _cine_cam != null:
		var push := smoothstep(0.0, 1.0, clampf(t / 1.1, 0.0, 1.0))
		var cp := _cine_from.lerp(_cine_to, push)
		if t > IMPACT_T:
			cp += Vector3(sin(t * 93.0), cos(t * 77.0), sin(t * 61.0)) \
				* (amp * 2.4)
		_cine_cam.global_position = cp
		_cine_cam.look_at(_cine_look, Vector3.UP)
		_cine_cam.rotate_object_local(Vector3(0.0, 0.0, 1.0),
			sin(t * 61.0) * amp * 1.6)
		var punch := 0.0
		if t > IMPACT_T:
			punch = 10.0 * exp(-6.5 * (t - IMPACT_T))
		_cine_cam.fov = 62.0 - punch + 1.2 * smoothstep(0.10, IMPACT_T, t)

	# Slow-Mo: tief am Impact, laeuft bis ~1.55 s wieder auf 1.0.
	var slow := smoothstep(0.02, 0.10, t) * (1.0 - smoothstep(0.95, 1.55, t))
	var deep := 0.0
	if t > IMPACT_T:
		deep = exp(-3.5 * (t - IMPACT_T))
	Engine.time_scale = clampf(1.0 - 0.68 * slow - 0.14 * deep * slow,
		0.10, 1.0)

	# Glitch, Rot-Blitz, Blackout.
	var inten := smoothstep(0.04, IMPACT_T, t) * 0.45
	if t > IMPACT_T:
		inten = 0.45 + 0.55 * exp(-2.4 * (t - IMPACT_T))
	inten *= 1.0 - smoothstep(1.55, 1.95, t)
	var fl := 0.0
	if t > IMPACT_T:
		fl = exp(-9.0 * (t - IMPACT_T))
	var black := smoothstep(1.62, 1.98, t)
	_fx_mat.set_shader_parameter("intensity", inten)
	_fx_mat.set_shader_parameter("flash", fl)
	_fx_mat.set_shader_parameter("blackout", black)
	_fx_mat.set_shader_parameter("time_s", t)

	# Typo: Titel knallt beim Impact rein, flackert, geht vor dem Menue.
	var ta := smoothstep(0.46, 0.54, t) * (1.0 - smoothstep(1.52, 1.70, t))
	_cine_title.modulate.a = ta
	var jx := sin(t * 70.0) * 3.0 * ta
	var jy := cos(t * 57.0) * 2.0 * ta
	_cine_title.offset_left = -300.0 + jx
	_cine_title.offset_right = 300.0 + jx
	_cine_title.offset_top = -44.0 + jy
	_cine_title.offset_bottom = 44.0 + jy
	_cine_title.scale = Vector2.ONE * (1.0 + 0.05 * (1.0 - smoothstep(0.46, 0.62, t)))
	_cine_kick.modulate.a = smoothstep(0.18, 0.32, t) \
		* (1.0 - smoothstep(1.58, 1.78, t))


func _finish_catch() -> void:
	if _menu_shown:
		return
	_menu_shown = true
	_cine = false
	set_process(false)
	Engine.time_scale = 1.0
	if _player != null and is_instance_valid(_player):
		_player.call("reset_cinematic_camera")
	if _cine_cam != null and is_instance_valid(_cine_cam):
		_cine_cam.queue_free()
	_cine_cam = null
	if _cam != null and is_instance_valid(_cam):
		_cam.current = true
	if _eye != null and is_instance_valid(_eye):
		_eye.queue_free()
		_eye = null
	if _fill != null and is_instance_valid(_fill):
		_fill.queue_free()
		_fill = null

	# Overlay sauber uebergeben: Glitch aus, Bars/Typo weg, Schwarz bleibt
	# als Buehne hinter dem Panel.
	_fx_mat.set_shader_parameter("intensity", 0.0)
	_fx_mat.set_shader_parameter("flash", 0.0)
	_fx_mat.set_shader_parameter("blackout", 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bar_top, "offset_bottom", 0.0, 0.22) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bar_bot, "offset_top", 0.0, 0.22) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cine_title, "modulate:a", 0.0, 0.18)
	tw.tween_property(_cine_kick, "modulate:a", 0.0, 0.18)
	tw.tween_property(_dim, "color:a", 0.72, 0.25)

	_sfx.play()
	visible = true
	_panel.visible = true
	_panel.pivot_offset = _panel.size * 0.5
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.96, 0.96)
	var ptw := create_tween().set_parallel(true)
	ptw.tween_property(_panel, "modulate:a", 1.0, 0.24)
	ptw.tween_property(_panel, "scale", Vector2.ONE, 0.32) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_retry.grab_focus()


## Fallback ohne Cinematic (z. B. wenn Droid/Spieler fehlen).
func show_game_over() -> void:
	if _menu_shown:
		return
	_cine = false
	_menu_shown = true
	set_process(false)
	Engine.time_scale = 1.0
	_cleanup_overlay()
	visible = true
	_dim.color.a = 0.72
	_panel.visible = true
	_panel.modulate.a = 1.0
	_panel.scale = Vector2.ONE
	_sfx.play()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_retry.grab_focus()


func _cleanup_overlay() -> void:
	if _cine_cam != null and is_instance_valid(_cine_cam):
		_cine_cam.queue_free()
	_cine_cam = null
	if _cam != null and is_instance_valid(_cam):
		_cam.current = true
	if _eye != null and is_instance_valid(_eye):
		_eye.queue_free()
	_eye = null
	if _fill != null and is_instance_valid(_fill):
		_fill.queue_free()
	_fill = null
	if _fx != null:
		_fx.visible = false
		_fx_mat.set_shader_parameter("intensity", 0.0)
		_fx_mat.set_shader_parameter("flash", 0.0)
		_fx_mat.set_shader_parameter("blackout", 0.0)
	if _bar_top != null:
		_bar_top.visible = false
		_bar_top.offset_bottom = 0.0
	if _bar_bot != null:
		_bar_bot.visible = false
		_bar_bot.offset_top = 0.0
	if _cine_title != null:
		_cine_title.modulate.a = 0.0
	if _cine_kick != null:
		_cine_kick.modulate.a = 0.0
	if _dim != null:
		_dim.color.a = 0.72


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _on_retry() -> void:
	_restart_quick()


func _on_reload() -> void:
	_release_world()
	get_tree().reload_current_scene()


func _on_main_menu() -> void:
	_release_world()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _release_world() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("set_control_locked"):
		player.set_control_locked(false)


func _restart_quick() -> void:
	Engine.time_scale = 1.0
	_cine = false
	_menu_shown = false
	set_process(false)
	_cleanup_overlay()
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("respawn"):
		player.respawn()
	if player != null and player.has_method("set_control_locked"):
		player.set_control_locked(false)
	for d in _frozen:
		if is_instance_valid(d):
			(d as Node3D).set_physics_process(true)
	_frozen.clear()
	for d in get_tree().get_nodes_in_group("echo_receiver"):
		if d.has_method("reset_droid"):
			d.reset_droid()
	var hud: Node = get_tree().get_first_node_in_group("sonar_hud")
	if hud != null and hud.has_method("reset_contacts"):
		hud.reset_contacts()
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
