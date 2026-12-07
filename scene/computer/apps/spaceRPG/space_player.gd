# Player.gd (astronaut)
extends CharacterBody2D

signal fell_off_world
signal fuel_changed(current: float, maximum: float)
signal exhausted_changed(is_exhausted: bool)

# --- Top-Down Movement Parameters ---
@export var base_max_speed: float = 200.0
@export var acceleration: float = 1200.0
@export var friction: float = 800.0

# --- Rocket Thruster & Gravity Parameters ---
@export var base_max_fuel: float = 5.0
@export var boost_accel: float = -1600.0
@export var fall_recovery_mult: float = 1.8     # Helps you pull up out of a fall
@export var max_rise_speed: float = -260.0      # Caps upward speed so you don't go too fast
@export var rising_gravity: float = 600.0
@export var base_falling_gravity: float = 1500.0
@export var max_fall_speed: float = 600.0
@export var fall_limit_y: float = 1000.0
@export var recharge_rate: float = 3.0              # Fuel per second regained while standing on the ground
@export var exhaust_recover_fraction: float = 0.3   # After running dry, thruster stays locked until this much fuel is back

# Effective stats modified by upgrades
var max_speed: float
var max_fuel: float
var falling_gravity: float

var current_fuel: float
var is_boosting: bool = false
var thruster_exhausted: bool = false # true after the tank runs dry, until it has recharged a bit

# Set to false while a puzzle is open so typing doesn't move the astronaut.
var controls_enabled: bool = true
var _has_fallen: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("Player")
	apply_upgrades()

func apply_upgrades() -> void:
	max_fuel = base_max_fuel + GameData.fuel_bonus()
	current_fuel = max_fuel
	_set_exhausted(false)
	max_speed = base_max_speed + GameData.speed_bonus()
	falling_gravity = base_falling_gravity
	fuel_changed.emit(current_fuel, max_fuel)

func _physics_process(delta: float) -> void:
	handle_smooth_movement(delta)
	handle_rocket_thrust(delta)
	update_animations()
	move_and_slide()

	if not _has_fallen and global_position.y > fall_limit_y:
		_has_fallen = true
		fell_off_world.emit()

func handle_smooth_movement(delta: float) -> void:
	var input_x := 0.0
	if controls_enabled:
		input_x = Input.get_axis("ui_left", "ui_right")

	if input_x != 0.0:
		velocity.x = move_toward(velocity.x, input_x * max_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

func handle_rocket_thrust(delta: float) -> void:
	var wants_boost := controls_enabled and (Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_up"))

	if wants_boost and current_fuel > 0.0 and not thruster_exhausted:
		is_boosting = true
		current_fuel = max(0.0, current_fuel - delta)
		fuel_changed.emit(current_fuel, max_fuel)

		var thrust := boost_accel * fall_recovery_mult if velocity.y > 0.0 else boost_accel
		velocity.y += thrust * delta
		velocity.y = max(velocity.y, max_rise_speed)

		# Ran dry: lock the thruster until it has recovered a bit.
		if current_fuel <= 0.0:
			_set_exhausted(true)
	else:
		is_boosting = false

	if not is_on_floor():
		if velocity.y > 0.0:
			velocity.y += falling_gravity * delta
		else:
			velocity.y += rising_gravity * delta
		velocity.y = min(velocity.y, max_fall_speed)
	elif not is_boosting and current_fuel < max_fuel:
		# Only recharges while standing on the ground and NOT firing the thruster.
		current_fuel = move_toward(current_fuel, max_fuel, delta * recharge_rate)
		fuel_changed.emit(current_fuel, max_fuel)
		if thruster_exhausted and current_fuel >= max_fuel * exhaust_recover_fraction:
			_set_exhausted(false)

func _set_exhausted(value: bool) -> void:
	if thruster_exhausted == value:
		return
	thruster_exhausted = value
	exhausted_changed.emit(value)

# Called by the level while a puzzle is open so the astronaut doesn't keep
# falling (and possibly fall out of the world) while the player is typing.
func set_frozen(frozen: bool) -> void:
	set_physics_process(not frozen)
	if frozen:
		is_boosting = false

func update_animations() -> void:
	if sprite == null:
		return

	if velocity.length() > 10.0 or is_boosting:
		if sprite.sprite_frames.has_animation("floating"):
			sprite.play("floating")
		if velocity.x != 0:
			sprite.flip_h = velocity.x < 0
	else:
		if sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")
