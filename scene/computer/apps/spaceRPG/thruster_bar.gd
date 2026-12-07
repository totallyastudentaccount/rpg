# thruster_bar.gd
extends ProgressBar
## Vertical fuel gauge for the astronaut's thruster.
## The level manager adds this to every level and calls bind_player().

const COLOR_FULL := Color(0.25, 0.8, 0.35)
const COLOR_LOW := Color(0.95, 0.65, 0.15)
const COLOR_EMPTY := Color(0.85, 0.2, 0.2)   # shown while the thruster is locked out
const LOW_FRACTION: float = 0.25

var _player = null
var _fill_style := StyleBoxFlat.new()
var _exhausted: bool = false

func _ready() -> void:
	# The default step of 1 would make a 5-second tank jump in big chunks.
	step = 0.01
	show_percentage = false

	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6)
	back.set_corner_radius_all(4)
	add_theme_stylebox_override("background", back)

	_fill_style.set_corner_radius_all(4)
	add_theme_stylebox_override("fill", _fill_style)
	_update_color()

# Connects the bar to a player. Safe to call more than once.
func bind_player(player) -> void:
	if player == null:
		return
	if is_instance_valid(_player) and _player != player:
		_disconnect_player()
	_player = player

	if player.has_signal("fuel_changed") and not player.fuel_changed.is_connected(_on_fuel_changed):
		player.fuel_changed.connect(_on_fuel_changed)
	if player.has_signal("exhausted_changed") and not player.exhausted_changed.is_connected(_on_exhausted_changed):
		player.exhausted_changed.connect(_on_exhausted_changed)

	if "max_fuel" in player and "current_fuel" in player:
		_on_fuel_changed(player.current_fuel, player.max_fuel)
	if "thruster_exhausted" in player:
		_on_exhausted_changed(player.thruster_exhausted)

func _disconnect_player() -> void:
	if _player.has_signal("fuel_changed") and _player.fuel_changed.is_connected(_on_fuel_changed):
		_player.fuel_changed.disconnect(_on_fuel_changed)
	if _player.has_signal("exhausted_changed") and _player.exhausted_changed.is_connected(_on_exhausted_changed):
		_player.exhausted_changed.disconnect(_on_exhausted_changed)

func _on_fuel_changed(current: float, maximum: float) -> void:
	max_value = maximum
	value = current
	_update_color()

func _on_exhausted_changed(is_exhausted: bool) -> void:
	_exhausted = is_exhausted
	_update_color()

func _update_color() -> void:
	if _exhausted:
		_fill_style.bg_color = COLOR_EMPTY
	elif max_value > 0.0 and value / max_value <= LOW_FRACTION:
		_fill_style.bg_color = COLOR_LOW
	else:
		_fill_style.bg_color = COLOR_FULL
