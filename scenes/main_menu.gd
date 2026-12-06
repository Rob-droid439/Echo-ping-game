extends Control
## Echo Cartograph main menu.
## Black/violet cyberpunk backdrop, original 2D menu music, one clear action.
## Motion follows the fluid-interface rules: press feedback first, short
## critically-damped tweens, and a single spatial direction for the sheet.

const MS := preload("res://scenes/menu_style.gd")
const RS := preload("res://scenes/run_state.gd")
const MUSIC: AudioStream = preload("res://assets/audio/MenuAmbiente.wav")

@onready var _bg: ColorRect = $BG
@onready var _brand: Label = $Margin/HBox/Left/Brand
@onready var _title_a: Label = $Margin/HBox/Left/TitleEcho
@onready var _title_b: Label = $Margin/HBox/Left/TitleCartograph
@onready var _rule: ColorRect = $Margin/HBox/Left/Rule
@onready var _tagline: Label = $Margin/HBox/Left/Tagline
@onready var _sub: Label = $Margin/HBox/Left/Sub
@onready var _menu_label: Label = $Margin/HBox/Right/MenuLabel
@onready var _start: Button = $Margin/HBox/Right/Start
@onready var _controls: Button = $Margin/HBox/Right/Controls
@onready var _quit: Button = $Margin/HBox/Right/Quit
@onready var _status: Label = $Margin/HBox/Right/Status
@onready var _build: Label = $Bottom/Bar/Build
@onready var _hint: Label = $Bottom/Bar/Hint
@onready var _overlay: Control = $ControlsOverlay

var _music: AudioStreamPlayer
var _leaving := false
var _parallax := Vector2.ZERO


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_style()
	_start_music()
	_start.pressed.connect(_on_start)
	_controls.pressed.connect(_overlay.open)
	_quit.pressed.connect(_on_quit)
	_overlay.closed.connect(func() -> void: _controls.grab_focus())
	_start.grab_focus()
	var pulse := create_tween().set_loops()
	pulse.tween_property(_status, "modulate:a", 0.45, 1.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_status, "modulate:a", 1.0, 1.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _style() -> void:
	MS.style_mono(_brand, 12, MS.VIOLET_HI)
	MS.style_title(_title_a, MS.TEXT_MAIN, 104)
	MS.style_title(_title_b, MS.VIOLET_HI, 104)
	MS.accent_rule(_rule)
	MS.style_title(_tagline, MS.LILAC, 23)
	MS.style_text(_sub, 15, MS.TEXT_DIM)
	MS.style_mono(_menu_label, 12, MS.TEXT_DIM)
	MS.style_button(_start, true)
	MS.style_button(_controls, false)
	MS.style_button(_quit, false)
	MS.style_mono(_status, 12, MS.VIOLET_HI)
	MS.style_mono(_build, 11, MS.TEXT_DIM)
	MS.style_mono(_hint, 11, MS.TEXT_DIM)
	# Primary action gets a visible affordance, not just a colour.
	_start.text = "NEUER RUN      ›"
	_controls.text = "STEUERUNG"
	_quit.text = "BEENDEN"


func _start_music() -> void:
	var stream := (MUSIC as AudioStreamWAV).duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.volume_db = -22.0
	add_child(_music)
	_music.play()
	create_tween().tween_property(_music, "volume_db", -11.0, 2.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	# Very small pointer parallax: the city has depth without stealing focus.
	var target := (get_viewport().get_mouse_position() / size - Vector2(0.5, 0.5)) * Vector2(0.012, 0.006)
	_parallax = _parallax.lerp(target, 1.0 - exp(-4.0 * delta))
	var mat := _bg.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("parallax", _parallax)


func _fade_music(to_db: float, dur: float) -> void:
	if _music == null:
		return
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", to_db, dur) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished


func _on_start() -> void:
	if _leaving:
		return
	_leaving = true
	_start.disabled = true
	_controls.disabled = true
	_quit.disabled = true
	await _fade_music(-40.0, 0.45)
	var rs = RS.inst(get_tree())
	rs.reset_run()
	get_tree().change_scene_to_file("res://scenes/level_1.tscn")


func _on_quit() -> void:
	if _leaving:
		return
	_leaving = true
	_start.disabled = true
	_controls.disabled = true
	_quit.disabled = true
	await _fade_music(-40.0, 0.30)
	get_tree().quit()
