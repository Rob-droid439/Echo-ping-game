extends RefCounted
## Echo Cartograph UI design system.
##
## One source of truth for every menu surface: main menu, pause, controls,
## game over and victory. Palette is near-black with electric blue and
## blue-violet accents (cyberpunk, slightly dystopian). Typography uses the
## platform UI face with display tracking; motion is short, critically
## damped and starts on press (Apple fluid-interface rules).

const INK := Color("#05040c")
const INK_2 := Color("#0b0818")
const PANEL_BG := Color(0.035, 0.030, 0.075, 0.93)
const PANEL_EDGE := Color(0.40, 0.31, 0.78, 0.60)
const VIOLET := Color("#8b5cff")
const VIOLET_HI := Color("#b79bff")
const BLUE := Color("#4d8dff")
const LILAC := Color("#cdbcff")
const TEXT_MAIN := Color("#ece9ff")
const TEXT_DIM := Color("#918ab6")
const DANGER := Color("#ff4d78")
const CYAN := VIOLET  # legacy alias used by victory.gd

static var _display: Font
static var _body: Font
static var _mono: Font


static func display_font() -> Font:
	if _display == null:
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray([
			"Bahnschrift", "Segoe UI Variable Display", "Segoe UI"])
		sys.font_weight = 600
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.spacing_glyph = 5
		_display = fv
	return _display


static func body_font() -> Font:
	if _body == null:
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray([
			"Segoe UI Variable Text", "Segoe UI"])
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.spacing_glyph = 1
		_body = fv
	return _body


static func mono_font() -> Font:
	if _mono == null:
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray(["Cascadia Mono", "Consolas"])
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.spacing_glyph = 1
		_mono = fv
	return _mono


static func _btn_style(bg: Color, border: Color, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(8)
	s.content_margin_left = 24.0
	s.content_margin_right = 20.0
	s.content_margin_top = 14.0
	s.content_margin_bottom = 14.0
	return s


static func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_BG
	s.border_color = PANEL_EDGE
	s.set_border_width_all(1)
	s.set_corner_radius_all(16)
	s.shadow_color = Color(0.0, 0.0, 0.02, 0.65)
	s.shadow_size = 28
	s.shadow_offset = Vector2(0, 12)
	return s


static func apply_panel(p: PanelContainer) -> void:
	p.add_theme_stylebox_override("panel", _panel_style())


static func style_title(l: Label, color: Color, size: int) -> void:
	l.add_theme_font_override("font", display_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(color.r, color.g, color.b, 0.30))
	l.add_theme_constant_override("outline_size", maxi(2, int(size * 0.075)))
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.03, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_constant_override("shadow_outline_size", 10)


static func style_text(l: Label, size: int, color: Color = TEXT_DIM) -> void:
	l.add_theme_font_override("font", body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)


static func style_mono(l: Label, size: int, color: Color = LILAC) -> void:
	l.add_theme_font_override("font", mono_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)


static func style_button(b: Button, primary: bool) -> void:
	b.add_theme_font_override("font", body_font())
	b.add_theme_font_size_override("font_size", 17)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 54.0
	b.focus_mode = Control.FOCUS_ALL
	if primary:
		b.add_theme_stylebox_override("normal", _btn_style(
			Color(0.34, 0.20, 0.82), Color(0.62, 0.46, 1.0, 0.9)))
		b.add_theme_stylebox_override("hover", _btn_style(
			Color(0.45, 0.29, 1.0), VIOLET_HI))
		b.add_theme_stylebox_override("pressed", _btn_style(
			Color(0.24, 0.13, 0.62), VIOLET_HI))
		b.add_theme_stylebox_override("focus", _btn_style(
			Color(0.45, 0.29, 1.0), Color(1.0, 1.0, 1.0, 0.85), 2))
		b.add_theme_stylebox_override("disabled", _btn_style(
			Color(0.12, 0.10, 0.20, 0.8), Color(0.25, 0.22, 0.38, 0.6)))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", TEXT_MAIN)
		b.add_theme_color_override("font_focus_color", Color.WHITE)
		b.add_theme_color_override("font_disabled_color", TEXT_DIM)
	else:
		b.add_theme_stylebox_override("normal", _btn_style(
			Color(0.03, 0.025, 0.08, 0.35), Color(0.36, 0.31, 0.60, 0.60)))
		b.add_theme_stylebox_override("hover", _btn_style(
			Color(0.19, 0.13, 0.42, 0.62), VIOLET))
		b.add_theme_stylebox_override("pressed", _btn_style(
			Color(0.11, 0.07, 0.26, 0.80), VIOLET_HI))
		b.add_theme_stylebox_override("focus", _btn_style(
			Color(0.19, 0.13, 0.42, 0.62), LILAC, 2))
		b.add_theme_stylebox_override("disabled", _btn_style(
			Color(0.03, 0.025, 0.08, 0.3), Color(0.22, 0.20, 0.34, 0.5)))
		b.add_theme_color_override("font_color", LILAC)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		b.add_theme_color_override("font_focus_color", Color.WHITE)
		b.add_theme_color_override("font_disabled_color", TEXT_DIM)
	wire_button(b)


## Short, interruptible hover/press feedback. Feedback starts on press,
## never on release, and the accent bar grows from the left edge.
static func wire_button(b: Button) -> void:
	b.pivot_offset = b.size * 0.5
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	var bar := ColorRect.new()
	bar.name = "AccentBar"
	bar.color = VIOLET_HI
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	bar.offset_right = 3.0
	bar.modulate.a = 0.0
	b.add_child(bar)
	b.mouse_entered.connect(func() -> void: _btn_state(b, true, false))
	b.mouse_exited.connect(func() -> void: _btn_state(b, false, false))
	b.focus_entered.connect(func() -> void: _btn_state(b, true, false))
	b.focus_exited.connect(func() -> void: _btn_state(b, false, false))
	b.button_down.connect(func() -> void: _btn_state(b, true, true))
	b.button_up.connect(func() -> void: _btn_state(b, true, false))


static func _btn_state(b: Button, hover: bool, down: bool) -> void:
	var bar := b.get_node_or_null("AccentBar") as ColorRect
	var scale_to := 0.985 if down else (1.012 if hover else 1.0)
	var bar_to := 1.0 if (hover or down) else 0.0
	var tw: Tween = null
	if b.has_meta("ui_tw"):
		tw = b.get_meta("ui_tw") as Tween
	if tw != null and tw.is_valid():
		tw.kill()
	tw = b.create_tween().set_parallel(true)
	b.set_meta("ui_tw", tw)
	tw.tween_property(b, "scale", Vector2(scale_to, scale_to), 0.12) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	if bar != null:
		tw.tween_property(bar, "modulate:a", bar_to, 0.12)


static func style_keycap(p: PanelContainer) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.075, 0.18, 0.95)
	s.border_color = Color(0.38, 0.32, 0.66, 0.75)
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 7.0
	s.content_margin_bottom = 7.0
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	p.add_theme_stylebox_override("panel", s)


static func apply_dim(rect: ColorRect, alpha: float = 0.76) -> void:
	rect.color = Color(0.005, 0.004, 0.015, alpha)


static func accent_rule(rect: ColorRect) -> void:
	rect.color = VIOLET
