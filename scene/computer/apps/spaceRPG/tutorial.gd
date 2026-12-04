# tutorial.gd
extends PanelContainer
## In-game hint text for Space RPG (level 1, first time only).
## It sits at the top of the screen while the player keeps playing, and moves
## on to the next hint as the player actually does what the current one says.
## The UI is built in code, so there is no .tscn to keep in sync.

signal finished

enum Step { MOVE, THRUST, BOX, PUZZLE, WRAP_UP }

const HINTS := {
	Step.MOVE: "Use WASD or the Arrow keys to move around.",
	Step.THRUST: "Hold SPACE to fire your thruster and rise.\nFuel is limited - touch solid ground to recharge it.",
	Step.BOX: "Fly into a fuel box to open its word puzzle.",
	Step.WRAP_UP: "Solve every fuel box to win the level!\nSolved boxes turn green. Don't fall out of the world.",
}

const HELD_TIME_NEEDED: float = 0.5   # seconds of pressing before a hint counts as "done"
const STEP_TIMEOUT: float = 15.0      # MOVE/THRUST move on by themselves after this long
const WRAP_UP_TIME: float = 8.0       # how long the final hint stays up

var _step: Step = Step.MOVE
var _step_time: float = 0.0
var _held_time: float = 0.0
var _done: bool = false

var _label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Lock anchors and offsets strictly to top-left (16px padding)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 16
	offset_top = 16
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.65)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.add_theme_font_size_override("font_size", 18)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	_set_step(Step.MOVE)
func _process(delta: float) -> void:
	if _done or _step == Step.PUZZLE:
		return

	_step_time += delta

	match _step:
		Step.MOVE:
			if Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down").length() > 0.0:
				_held_time += delta
		Step.THRUST:
			if Input.is_action_pressed("ui_accept"):
				_held_time += delta
		Step.WRAP_UP:
			if _step_time >= WRAP_UP_TIME:
				_fade_out()
			return

	if _step == Step.MOVE or _step == Step.THRUST:
		if _held_time >= HELD_TIME_NEEDED or _step_time >= STEP_TIMEOUT:
			_set_step((_step + 1) as Step)

# Called by the level manager when a fuel box opens its puzzle.
func on_puzzle_opened() -> void:
	if _done:
		return
	_set_step(Step.PUZZLE)

# Called by the level manager when the puzzle is solved or cancelled.
func on_puzzle_closed(solved: bool) -> void:
	if _done or _step != Step.PUZZLE:
		return
	_set_step(Step.WRAP_UP if solved else Step.BOX)

func _set_step(step: Step) -> void:
	_step = step
	_step_time = 0.0
	_held_time = 0.0
	visible = step != Step.PUZZLE # the puzzle has its own instructions
	if HINTS.has(step):
		_label.text = HINTS[step]

func _fade_out() -> void:
	_done = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func():
		finished.emit()
		queue_free())
