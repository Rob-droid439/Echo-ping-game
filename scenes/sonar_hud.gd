extends CanvasLayer
## Mini-HUD: Sonar-Cooldown, aufgedeckte Kontakte, Ping-Powerup-Stapel und
## Echo-Kompass. Look comes from menu_style.gd so HUD and menus share one
## design language.

const RS := preload("res://scenes/run_state.gd")
const MS := preload("res://scenes/menu_style.gd")
const COMPASS := preload("res://scenes/echo_compass.gd")

var contacts: int = 0
var _rs = null
var _compass: Control

@onready var _top: VBoxContainer = $Top
@onready var _title: Label = $Top/Title
@onready var _bar: ProgressBar = $Top/Cooldown
@onready var _lab: Label = $Top/Contacts
@onready var _pow: Label = $Top/Power


func _ready() -> void:
	add_to_group("sonar_hud")
	_style()
	_build_compass()


func _style() -> void:
	MS.style_mono(_title, 10, MS.TEXT_DIM)
	MS.style_mono(_lab, 10, MS.LILAC)
	MS.style_mono(_pow, 10, MS.TEXT_DIM)
	_title.text = "SONAR  [E]"

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.05, 0.04, 0.10, 0.75)
	track.border_color = Color(0.36, 0.28, 0.62, 0.55)
	track.set_border_width_all(1)
	track.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override("background", track)

	var fill := StyleBoxFlat.new()
	fill.bg_color = MS.VIOLET
	fill.set_corner_radius_all(3)
	fill.shadow_color = Color(MS.VIOLET.r, MS.VIOLET.g, MS.VIOLET.b, 0.55)
	fill.shadow_size = 6
	_bar.add_theme_stylebox_override("fill", fill)


func _build_compass() -> void:
	_compass = Control.new()
	_compass.name = "EchoCompass"
	_compass.set_script(COMPASS)
	_compass.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_compass.position = Vector2(-280, 92)
	_compass.size = Vector2(560, 92)
	add_child(_compass)


## Vom Sonar-Ping aufgerufen: Kompass einblenden.
func on_ping(_ping: Node = null) -> void:
	if _compass != null:
		_compass.ping()


func _process(_delta: float) -> void:
	if _rs == null or not is_instance_valid(_rs):
		_rs = RS.inst(get_tree())
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null and p.has_method("get_ping_cooldown_frac"):
		_bar.value = float(p.get_ping_cooldown_frac()) * 100.0
	if _rs != null:
		_pow.text = "PING +%d/7" % int(_rs.get("ping_powerups"))


func add_contact() -> void:
	contacts += 1
	_lab.text = "KONTAKTE: %d" % contacts


func reset_contacts() -> void:
	contacts = 0
	_lab.text = "KONTAKTE: 0"
