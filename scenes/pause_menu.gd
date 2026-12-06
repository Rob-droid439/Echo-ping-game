extends CanvasLayer
## In-game pause. ESC opens/closes, the tree is paused while the panel is
## up, and the mouse is handed back on resume. Reuses the controls sheet.

const MS := preload("res://scenes/menu_style.gd")
const RS := preload("res://scenes/run_state.gd")

@onready var _dim: ColorRect = $Dim
@onready var _panel: PanelContainer = $Center/Panel
@onready var _kicker: Label = $Center/Panel/Margin/VBox/Kicker
@onready var _title: Label = $Center/Panel/Margin/VBox/Title
@onready var _sub: Label = $Center/Panel/Margin/VBox/Sub
@onready var _rule: ColorRect = $Center/Panel/Margin/VBox/Rule
@onready var _stats: Label = $Center/Panel/Margin/VBox/Stats
@onready var _resume: Button = $Center/Panel/Margin/VBox/Resume
@onready var _reload: Button = $Center/Panel/Margin/VBox/Reload
@onready var _controls: Button = $Center/Panel/Margin/VBox/Controls
@onready var _main_menu: Button = $Center/Panel/Margin/VBox/MainMenu
@onready var _quit: Button = $Center/Panel/Margin/VBox/Quit
@onready var _footer: Label = $Center/Panel/Margin/VBox/Footer
@onready var _overlay: Control = $ControlsOverlay

var _open := false
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_style()
	_resume.pressed.connect(close)
	_reload.pressed.connect(_on_reload)
	_controls.pressed.connect(_overlay.open)
	_main_menu.pressed.connect(_on_main_menu)
	_quit.pressed.connect(_on_quit)
	_overlay.closed.connect(func() -> void: _controls.grab_focus())
	_panel.resized.connect(func() -> void: _panel.pivot_offset = _panel.size * 0.5)


func _style() -> void:
	MS.apply_panel(_panel)
	MS.apply_dim(_dim, 0.0)
	MS.style_mono(_kicker, 12, MS.VIOLET_HI)
	MS.style_title(_title, MS.TEXT_MAIN, 56)
	MS.style_text(_sub, 15, MS.TEXT_DIM)
	MS.accent_rule(_rule)
	MS.style_mono(_stats, 12, MS.LILAC)
	MS.style_button(_resume, true)
	MS.style_button(_reload, false)
	MS.style_button(_controls, false)
	MS.style_button(_main_menu, false)
	MS.style_button(_quit, false)
	MS.style_mono(_footer, 11, MS.TEXT_DIM)
	_resume.text = "FORTSETZEN      ›"
	_reload.text = "LEVEL NEU LADEN"
	_controls.text = "STEUERUNG"
	_main_menu.text = "HAUPTMENÜ"
	_quit.text = "BEENDEN"


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _overlay.is_open():
		return  # the sheet owns ESC while it is up
	if _blocked_by_end_menu():
		return
	if _open:
		close()
	else:
		open()
	get_viewport().set_input_as_handled()


func _blocked_by_end_menu() -> bool:
	for g in ["game_over", "victory"]:
		var n: Node = get_tree().get_first_node_in_group(g)
		if n != null and n.visible:
			return true
	return false


func open() -> void:
	if _open or _busy:
		return
	_open = true
	_busy = true
	_update_stats()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_panel.pivot_offset = _panel.size * 0.5
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.96, 0.96)
	_dim.color.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(_dim, "color:a", 0.78, 0.18)
	tw.chain().tween_callback(func() -> void: _busy = false)
	_resume.grab_focus()
	_warp_to_resume()


func _warp_to_resume() -> void:
	# Put the pointer on the primary action so the modal opens in a clean
	# state instead of accidentally hovering a destructive option.
	await get_tree().process_frame
	if _open:
		Input.warp_mouse(_resume.get_global_rect().get_center())


func close() -> void:
	if not _open or _busy:
		return
	_open = false
	_busy = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "modulate:a", 0.0, 0.14)
	tw.tween_property(_panel, "scale", Vector2(0.97, 0.97), 0.16)
	tw.tween_property(_dim, "color:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void:
		visible = false
		_busy = false
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)


func _update_stats() -> void:
	var rs = RS.inst(get_tree())
	var secs: int = rs.run_seconds()
	var powers: int = int(rs.get("ping_powerups"))
	var contacts := 0
	var hud: Node = get_tree().get_first_node_in_group("sonar_hud")
	if hud != null:
		contacts = int(hud.get("contacts"))
	_stats.text = "ZEIT %d:%02d   ·   KONTAKTE %d   ·   PING +%d/7" % [
		secs / 60, secs % 60, contacts, powers]


func _on_reload() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


func _on_main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_quit() -> void:
	get_tree().paused = false
	get_tree().quit()
