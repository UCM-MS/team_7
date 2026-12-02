extends Control
class_name Game

# Root controller of the game (scenes/Main.tscn).
# - owns the active screen and routes mouse/touch/keyboard input to actions,
# - applies game rules through GameState (scripts/core/GameState.gd),
# - coordinates the RX-7 Robot node and the AudioManager node.
# Drawing of each screen lives in scripts/ui/screens/*.gd.

const SCREENS := ["menu", "levels", "game", "settings", "help", "complete"]
const FEEDBACK_KINDS := {"good": "green", "bad": "red", "info": "cyan"}

# Path of the save file; tests override it before the node enters the tree.
var save_path := GameState.DEFAULT_SAVE_PATH

var state := GameState.new()
var painter := UiPainter.new()
var screen := "menu"
# True while RX-7 animates after an answer; answers are ignored meanwhile.
var busy := false
# Task shown while the robot walks to a solved answer ({} = show current task).
var shown_task: Dictionary = {}
var feedback := ""
var feedback_kind := "info"
var feedback_timer := 0.0
var flash_timer := 0.0

@onready var robot: Robot = $Robot
@onready var audio: AudioManager = $Audio

func _ready() -> void:
	custom_minimum_size = Vector2(960, 540)
	state.save_path = save_path
	state.load_from_disk()
	painter.canvas = self
	audio.sound_enabled = state.sound_enabled
	audio.music_enabled = state.music_enabled
	robot.reduced_motion = state.reduced_motion
	_set_screen("menu")

func _process(delta: float) -> void:
	if feedback_timer > 0.0:
		feedback_timer = maxf(0.0, feedback_timer - delta)
		if feedback_timer == 0.0:
			feedback = ""
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
	if not busy:
		_place_robot()
	queue_redraw()

# ------------------------------------------------------------------ drawing

func _draw() -> void:
	painter.begin(get_viewport_rect().size, state.high_contrast)
	match screen:
		"menu": MenuScreen.draw(painter, self)
		"levels": LevelSelectScreen.draw(painter, self)
		"game": GameScreen.draw(painter, self)
		"settings": SettingsScreen.draw(painter, self)
		"help": HelpScreen.draw(painter, self)
		"complete": CompleteScreen.draw(painter, self)
	painter.text("ROBOTICKÁ ČÍSELNÁ MISIA  •  MATEMATIKA  •  2D", Vector2(252, painter.size.y - 10), 11, UiTheme.MUTED, false, 3)
	if flash_timer > 0.0:
		draw_rect(Rect2(Vector2.ZERO, painter.size), Color(UiTheme.RED, flash_timer * 0.8))
	if feedback != "":
		# In game the banner sits between the task row and the number line.
		var top := 222.0 if screen == "game" else 100.0
		var rect := Rect2(painter.size.x / 2.0 - 300, top, 600, 56)
		draw_style_box(UiTheme.button_box(FEEDBACK_KINDS.get(feedback_kind, "cyan"), "normal"), rect)
		painter.text_in(feedback, Rect2(rect.position, rect.size - Vector2(0, 5)), 18, UiTheme.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER, 4)

func _place_robot() -> void:
	match screen:
		"menu":
			robot.visible = true
			MenuScreen.place_robot(robot, self)
		"game":
			robot.visible = true
			GameScreen.place_robot(robot, self)
		"complete":
			robot.visible = true
			CompleteScreen.place_robot(robot, self)
		_:
			robot.visible = false

# -------------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		painter.hover_pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Godot emulates a mouse click from every touch by default
		# (input_devices/pointing/emulate_mouse_from_touch). The real touch is
		# handled below, so skip the emulated copy to avoid a double action.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_handle_click(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_handle_click(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if _handle_key(event.physical_keycode):
			get_viewport().set_input_as_handled()

func _handle_click(pos: Vector2) -> void:
	var b := painter.hit(pos)
	if b.is_empty():
		return
	audio.play_click()
	handle_action(str(b.action), b.get("value"))

# Keyboard shortcuts: 1–4 choose an answer, Enter confirms the main action
# of the screen, Esc returns to the main menu. Returns true when handled.
func _handle_key(keycode: Key) -> bool:
	var slot := [KEY_1, KEY_2, KEY_3, KEY_4].find(keycode)
	if slot == -1:
		slot = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4].find(keycode)
	if slot != -1:
		if screen != "game" or busy:
			return false
		audio.play_click()
		handle_action("answer", state.current_choices()[slot])
		return true
	match keycode:
		KEY_ESCAPE:
			if screen == "menu":
				return false
			audio.play_click()
			handle_action("menu")
			return true
		KEY_ENTER, KEY_KP_ENTER:
			if screen == "menu":
				audio.play_click()
				handle_action("start")
				return true
			if screen == "complete" and state.current_level < LevelData.count() - 1:
				audio.play_click()
				handle_action("next_level")
				return true
	return false

# ------------------------------------------------------------------ actions

func handle_action(action: String, value: Variant = null) -> void:
	match action:
		"start": _continue_or_start()
		"levels", "settings", "help", "menu": _set_screen(action)
		"pause": _set_screen("menu")
		"choose_level": _start_level(int(value))
		"answer": _answer(float(value))
		"next_level": _start_level(mini(state.current_level + 1, LevelData.count() - 1))
		"toggle_sound":
			state.sound_enabled = not state.sound_enabled
			audio.sound_enabled = state.sound_enabled
		"toggle_music":
			state.music_enabled = not state.music_enabled
			audio.set_music_enabled(state.music_enabled)
		"toggle_motion":
			state.reduced_motion = not state.reduced_motion
			robot.reduced_motion = state.reduced_motion
		"toggle_contrast": state.high_contrast = not state.high_contrast
		"reset_save": _reset_progress()
		_: push_warning("Unknown action: " + action)
	state.save_to_disk()
	queue_redraw()

func _set_screen(name: String) -> void:
	assert(name in SCREENS, "Unknown screen " + name)
	if busy and name != "game":
		_stop_robot_animation()
	if name != screen:
		feedback = ""   # messages belong to the screen they were shown on
	screen = name
	audio.update_for_screen(screen)
	_place_robot()

func _continue_or_start() -> void:
	audio.begin_session()
	if state.can_resume():
		_set_screen("game")
	else:
		_start_level(state.unlocked_level)

func _start_level(index: int) -> void:
	audio.begin_session()
	_stop_robot_animation()
	state.start_level(index)
	feedback = ""
	_set_screen("game")

func _answer(chosen: float) -> void:
	if screen != "game" or busy:
		return
	var task := state.current_task()
	if is_equal_approx(chosen, float(task.answer)):
		_answer_correct(task)
	else:
		_answer_wrong(task)
	state.save_to_disk()

func _answer_correct(task: Dictionary) -> void:
	shown_task = task.duplicate()
	shown_task["number"] = state.task_index + 1
	shown_task["rotation"] = state.task_index + state.current_level
	var points := state.register_correct()
	var finished := state.is_level_finished()
	if finished:
		state.complete_level()
	_show_feedback("SPRÁVNE! RX-7 sa posunul o %s.  +%d" % [LevelData.format_number(float(task.delta)), points], "good", 1.0 if state.reduced_motion else 1.4)
	audio.play_correct()
	busy = true
	robot.walk_to(GameScreen.value_to_x(float(task.answer)), _on_robot_reached_answer.bind(finished))

func _on_robot_reached_answer(finished: bool) -> void:
	robot.celebrate(_on_robot_celebrated.bind(finished))

func _on_robot_celebrated(finished: bool) -> void:
	shown_task = {}
	if finished:
		busy = false
		_set_screen("complete")
		return
	var next := state.current_task()
	robot.face_towards(GameScreen.value_to_x(float(next.start)))
	robot.walk_to(GameScreen.value_to_x(state.robot_position), _end_busy)

func _answer_wrong(_task: Dictionary) -> void:
	var restarted := state.register_wrong()
	if restarted:
		_show_feedback("ENERGIA SA MINULA. Planéta začína odznova.", "bad", 1.8)
	else:
		_show_feedback("PREKÁŽKA! Skús to znova. Zostáva %d ♥" % state.lives, "bad", 1.2)
	flash_timer = 0.0 if state.reduced_motion else 0.25
	audio.play_wrong()
	busy = true
	robot.hurt(GameScreen.value_to_x(state.robot_position), _end_busy)

func _end_busy() -> void:
	busy = false

# Stops a running robot animation and jumps to its end state. Game state is
# already final when an animation starts, so only visuals are skipped.
func _stop_robot_animation() -> void:
	robot.cancel()
	busy = false
	shown_task = {}

func _reset_progress() -> void:
	_stop_robot_animation()
	state.reset_progress()
	_show_feedback("POSTUP BOL VYNULOVANÝ.", "info", 1.6)

func _show_feedback(text: String, kind: String, seconds: float) -> void:
	feedback = text
	feedback_kind = kind
	feedback_timer = seconds
