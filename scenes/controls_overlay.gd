extends Control
## Reusable controls sheet (main menu + pause). Slides in from the right,
## dims the world behind it and returns focus when closed.

signal closed

const MS := preload("res://scenes/menu_style.gd")

const ROWS := [
	["W A S D", "BEWEGEN", "Kamerarelativ, ohne Trägheit"],
	["SHIFT", "SPRINT", "1,5x Tempo, nur mit Eingabe"],
	["LEERTASTE", "SPRINGEN", ""],
	["E", "SONAR-PING", "Deckt Droiden durch Wände auf"],
	["MAUS", "UMSEHEN", "ESC gibt den Zeiger frei"],
	["ESC", "PAUSE", "System anhalten"],
]

var _dim: ColorRect
var _sheet: PanelContainer
var _back: Button
var _open := false
var _tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()
	resized.connect(_layout)


func _build() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MS.apply_dim(_dim, 0.0)
	add_child(_dim)

	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	MS.apply_panel(_sheet)
	add_child(_sheet)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 44)
	_sheet.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var kicker := Label.new()
	kicker.text = "// EINGABE-SCHEMA"
	MS.style_mono(kicker, 12, MS.VIOLET_HI)
	vb.add_child(kicker)

	var title := Label.new()
	title.text = "STEUERUNG"
	MS.style_title(title, MS.TEXT_MAIN, 40)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Der Ping ist deine einzige Karte."
	MS.style_text(sub, 15, MS.TEXT_DIM)
	vb.add_child(sub)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(96, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	MS.accent_rule(rule)
	vb.add_child(rule)

	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	vb.add_child(gap)

	for row in ROWS:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 18)
		vb.add_child(hb)

		var cap := PanelContainer.new()
		cap.custom_minimum_size.x = 138
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MS.style_keycap(cap)
		hb.add_child(cap)
		var key := Label.new()
		key.text = row[0]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MS.style_mono(key, 13, MS.LILAC)
		cap.add_child(key)

		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 1)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(text)
		var action := Label.new()
		action.text = row[1]
		MS.style_text(action, 15, MS.TEXT_MAIN)
		text.add_child(action)
		if row[2] != "":
			var hint := Label.new()
			hint.text = row[2]
			MS.style_text(hint, 12, MS.TEXT_DIM)
			text.add_child(hint)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var note := Label.new()
	note.text = "PING DECKT DROIDEN DURCH WÄNDE AUF —\nUND LOCKT SIE AN."
	MS.style_mono(note, 11, MS.TEXT_DIM)
	vb.add_child(note)

	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 10
	vb.add_child(gap2)

	_back = Button.new()
	_back.text = "ZURÜCK"
	MS.style_button(_back, false)
	vb.add_child(_back)
	_back.pressed.connect(close)


func _layout() -> void:
	if _sheet == null:
		return
	var w := clampf(size.x * 0.46, 480.0, 640.0)
	_sheet.size = Vector2(w, size.y)
	_sheet.position = Vector2(size.x - w if _open else size.x, 0.0)


func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	_layout()
	_sheet.position.x = size.x
	_sheet.modulate.a = 0.0
	MS.apply_dim(_dim, 0.0)
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(_sheet, "position:x", size.x - _sheet.size.x, 0.34) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_sheet, "modulate:a", 1.0, 0.20)
	_tw.tween_property(_dim, "color:a", 0.76, 0.24)
	_back.grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(_sheet, "position:x", size.x, 0.24) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tw.tween_property(_sheet, "modulate:a", 0.0, 0.18)
	_tw.tween_property(_dim, "color:a", 0.0, 0.20)
	_tw.chain().tween_callback(func() -> void:
		visible = false
		closed.emit())


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
