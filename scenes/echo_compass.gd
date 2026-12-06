extends Control
## Echo-Kompass: erscheint nach jedem Sonar-Ping und zeigt die Peilung und
## Entfernung zum Ausgang. Das Band deckt +/-90 Grad um die Blickrichtung ab;
## liegt das Ziel hinter dem Spieler, klemmt der Marker am Rand und wird zum
## Richtungspfeil. Motion: kurzer Sweep beim Ping, weich nachlaufender Marker,
## sanftes Ausblenden (Apple-Prinzip: unterbrechbar, nie hart schaltend).

const MS := preload("res://scenes/menu_style.gd")

const SHOW_TIME := 7.0
const FADE_IN := 0.22
const FADE_OUT := 0.55
const HALF_ANGLE := 90.0
const EDGE_PAD := 30.0

var _t := 0.0
var _active := false
var _alpha := 0.0
var _pulse := 0.0
var _sweep := 1.0
var _mx := 0.0
var _mx_init := false
var _exit: Node3D
var _player: Node3D
var _dist := 0.0
var _rel := 0.0
var _az := 0.0
var _off := 0

var _kicker: Label
var _dist_lab: Label
var _az_lab: Label
var _state_lab: Label
var _panel_sb: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_panel_sb = StyleBoxFlat.new()
	_panel_sb.bg_color = Color(0.035, 0.030, 0.075, 0.88)
	_panel_sb.border_color = Color(0.40, 0.31, 0.78, 0.55)
	_panel_sb.set_border_width_all(1)
	_panel_sb.set_corner_radius_all(10)
	_panel_sb.shadow_color = Color(0.0, 0.0, 0.02, 0.5)
	_panel_sb.shadow_size = 12
	_panel_sb.shadow_offset = Vector2(0, 5)
	_build_labels()
	set_process(true)


func _build_labels() -> void:
	_kicker = Label.new()
	_kicker.text = "ECHO-KOMPASS // AUSGANG"
	MS.style_mono(_kicker, 10, MS.VIOLET_HI)
	_kicker.position = Vector2(18, 9)
	add_child(_kicker)

	_dist_lab = Label.new()
	_dist_lab.text = "000 m"
	_dist_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	MS.style_mono(_dist_lab, 21, MS.TEXT_MAIN)
	_dist_lab.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dist_lab.position = Vector2(-190, 4)
	_dist_lab.size = Vector2(172, 28)
	add_child(_dist_lab)

	_az_lab = Label.new()
	_az_lab.text = "AZ 000°"
	_az_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	MS.style_mono(_az_lab, 10, MS.TEXT_DIM)
	_az_lab.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_az_lab.position = Vector2(-190, 33)
	_az_lab.size = Vector2(172, 14)
	add_child(_az_lab)

	_state_lab = Label.new()
	_state_lab.text = "SIGNAL"
	MS.style_mono(_state_lab, 10, MS.TEXT_DIM)
	_state_lab.position = Vector2(18, 33)
	add_child(_state_lab)


## Vom Ping aufgerufen: Band einblenden und Timer neu setzen.
func ping() -> void:
	_active = true
	_t = SHOW_TIME
	_pulse = 1.0
	_sweep = 0.0
	_mx_init = false
	visible = true


func _process(delta: float) -> void:
	_t = maxf(0.0, _t - delta)
	if _active and _t <= 0.0:
		_active = false
		_pulse = 0.0

	var target_a := 1.0 if _active else 0.0
	var rate := 1.0 / FADE_IN if target_a > _alpha else 1.0 / FADE_OUT
	_alpha = move_toward(_alpha, target_a, rate * delta)
	_pulse = maxf(0.0, _pulse - delta * 1.8)
	_sweep = minf(1.0, _sweep + delta * 2.6)
	modulate.a = _alpha
	visible = _alpha > 0.005
	if not visible:
		return

	_resolve_nodes()
	if _exit == null or _player == null:
		_dist_lab.text = "--- m"
		_az_lab.text = "AZ ---°"
		_state_lab.text = "KEIN ZIEL"
		queue_redraw()
		return

	var d: Vector3 = _exit.global_position - _player.global_position
	_dist = Vector2(d.x, d.z).length()
	var abs_b := rad_to_deg(atan2(d.x, -d.z))
	if abs_b < 0.0:
		abs_b += 360.0
	_az = abs_b
	var heading := rad_to_deg(-_player.rotation.y)
	var rel_b := wrapf(abs_b - heading, -180.0, 180.0)
	_rel = rel_b
	_off = 1 if rel_b > HALF_ANGLE else (-1 if rel_b < -HALF_ANGLE else 0)

	var half := _half_width()
	var tx := 0.0
	if _off != 0:
		tx = half * float(_off)
	else:
		tx = rel_b / HALF_ANGLE * half
	if not _mx_init:
		_mx = tx
		_mx_init = true
	else:
		_mx = lerpf(_mx, tx, 1.0 - exp(-14.0 * delta))

	_dist_lab.text = "%03d m" % int(round(_dist))
	_az_lab.text = "AZ %03d°" % int(round(_az))
	_state_lab.text = "SIGNAL GESPERRT" if _off == 0 else "ZIEL HINTER DIR"
	queue_redraw()


func _resolve_nodes() -> void:
	if _exit == null or not is_instance_valid(_exit):
		_exit = get_tree().get_first_node_in_group("exit") as Node3D
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D


func _half_width() -> float:
	return maxf(60.0, size.x * 0.5 - EDGE_PAD)


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_style_box(_panel_sb, Rect2(Vector2.ZERO, Vector2(w, h)))

	var half := _half_width()
	var cx := w * 0.5
	var base_y := h - 18.0
	var a := _alpha

	# Tick band: minor every 10 deg, major every 30 deg.
	for i in range(-9, 10):
		var deg := float(i) * 10.0
		var x := cx + deg / HALF_ANGLE * half
		var major := i % 3 == 0
		var col := Color(MS.LILAC.r, MS.LILAC.g, MS.LILAC.b,
			(0.55 if major else 0.28) * a)
		var tick := 10.0 if major else 5.0
		draw_line(Vector2(x, base_y), Vector2(x, base_y - tick), col, 1.0, true)

	# Baseline + center notch.
	draw_line(Vector2(cx - half, base_y), Vector2(cx + half, base_y),
		Color(0.40, 0.31, 0.78, 0.50 * a), 1.0, true)
	var notch := PackedVector2Array([
		Vector2(cx - 4.0, base_y), Vector2(cx + 4.0, base_y),
		Vector2(cx, base_y - 7.0)])
	draw_colored_polygon(notch, Color(MS.VIOLET_HI.r, MS.VIOLET_HI.g,
		MS.VIOLET_HI.b, 0.85 * a))

	# Sweep line right after a ping.
	if _sweep < 1.0:
		var sx := cx - half + (2.0 * half) * _sweep
		draw_line(Vector2(sx, base_y + 2.0), Vector2(sx, 34.0),
			Color(MS.VIOLET_HI.r, MS.VIOLET_HI.g, MS.VIOLET_HI.b,
				(1.0 - _sweep) * 0.55 * a), 1.5, true)

	# Bearing marker: diamond when on-tape, chevron when the exit is behind.
	var my := base_y - 18.0
	var mx := cx + _mx
	var glow := 0.20 + 0.35 * _pulse
	draw_circle(Vector2(mx, my), 13.0 + 8.0 * _pulse,
		Color(MS.VIOLET.r, MS.VIOLET.g, MS.VIOLET.b, glow * a))
	if _off == 0:
		var s := 5.5
		var dia := PackedVector2Array([
			Vector2(mx, my - s), Vector2(mx + s, my),
			Vector2(mx, my + s), Vector2(mx - s, my)])
		draw_colored_polygon(dia, Color(MS.VIOLET_HI.r, MS.VIOLET_HI.g,
			MS.VIOLET_HI.b, 1.0 * a))
	else:
		var ex := cx + half * float(_off)
		var dir := float(_off)
		var chev := PackedVector2Array([
			Vector2(ex - 5.0 * dir, my - 6.0),
			Vector2(ex + 5.0 * dir, my),
			Vector2(ex - 5.0 * dir, my + 6.0)])
		draw_polyline(chev, Color(MS.VIOLET_HI.r, MS.VIOLET_HI.g,
			MS.VIOLET_HI.b, 0.95 * a), 2.0, true)
