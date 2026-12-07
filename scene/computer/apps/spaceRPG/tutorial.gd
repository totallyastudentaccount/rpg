# tutorial.gd
extends PanelContainer

signal finished

enum Step { MOVE, THRUST, BOX, PUZZLE, WRAP_UP }

const HINTS := {
	Step.MOVE: "Use A / D or the Left / Right arrow keys to move sideways.",
	Step.THRUST: "Hold W or the UP arrow key to thrust up.\nWatch the fuel bar in the bottom-right corner.\nIf it runs dry, land and wait for it to recharge.",
	Step.BOX: "Fly into a fuel box to open its word puzzle.",
	Step.WRAP_UP: "Solve every fuel box to win the level!\nSolved boxes turn green. Don't fall out of the world or Mr.Cain will beat you.",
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
			if Input.get_axis("ui_left", "ui_right") != 0.0:
				_held_time += delta
		Step.THRUST:
			if Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_accept"):
				_held_time += delta
		Step.BOX:
			if _step_time >= 25.0:
				_set_step(Step.WRAP_UP)
			return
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
	if _done:
		return
	if solved:
		_set_step(Step.WRAP_UP)
	elif _step == Step.PUZZLE:
		_set_step(Step.BOX)

func _set_step(step: Step) -> void:
	_step = step
	_step_time = 0.0
	_held_time = 0.0
	visible = step != Step.PUZZLE
	if HINTS.has(step) and is_instance_valid(_label):
		_label.text = HINTS[step]
		reset_size()

func _fade_out() -> void:
	_done = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func():
		finished.emit()
		queue_free())
