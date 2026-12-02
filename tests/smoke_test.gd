extends SceneTree

# Automated smoke test of the main game flow.
#
#   Godot_console.exe --path . -s res://tests/smoke_test.gd
#   Godot_console.exe --path . -s res://tests/smoke_test.gd -- --screenshots=C:/tmp/shots
#
# Uses its own save file (user://smoke_test_save.cfg), so the player's
# progress is never touched. Screenshots need a window (do not pass --headless).
# Exit code 0 = all checks passed, 1 = at least one failure.

const TEST_SAVE := "user://smoke_test_save.cfg"
const TIMEOUT := 8.0

var game: Game
var failures: Array[String] = []
var checks := 0
var shot_dir := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			shot_dir = arg.trim_prefix("--screenshots=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = TEST_SAVE
	root.add_child(game)
	await _frames(3)

	check(game.screen == "menu", "starts in main menu")
	check(game.robot.visible, "robot visible in menu")
	check(game.robot.sprite.sprite_frames.get_frame_count("walk") == 6, "walk animation has 6 frames from frames/")
	check(game.robot.sprite.sprite_frames.get_frame_count("hurt") == 3, "hurt animation has 3 frames")
	await _shot("01_menu")

	# --- Planet 1 with full animations
	game.handle_action("start")
	await _frames(2)
	check(game.screen == "game" and game.state.current_level == 0, "Start Game opens planet 1")
	await _shot("02_game")
	for i in range(LevelData.TASKS_PER_LEVEL):
		var t := game.state.current_task()
		game.handle_action("answer", float(t.answer))
		check(game.busy, "robot animates after correct answer %d" % (i + 1))
		if i == 0:
			await _seconds(0.3)
			check(game.robot.sprite.animation == "walk", "robot plays walk animation")
			await _shot("03_walking")
		await _wait_idle()
	check(game.screen == "complete", "planet completion screen after 5 tasks")
	check(game.state.completed_levels.has(0) and game.state.unlocked_level == 1, "planet 2 unlocked")
	check(game.state.last_stars == 3, "3 stars without mistakes")
	check(game.robot.sprite.animation == "success", "robot celebrates on completion screen")
	await _shot("04_complete")

	# --- Wrong answers, life loss and restart (reduced motion for speed)
	game.handle_action("toggle_motion")
	game.handle_action("next_level")
	check(game.state.current_level == 1, "next planet starts")
	var task := game.state.current_task()
	game.handle_action("answer", float(task.answer) + 100.0)
	check(game.state.lives == 2, "wrong answer removes a life")
	check(game.robot.sprite.animation == "hurt", "robot plays hurt animation")
	await _shot("05_hurt")
	await _wait_idle()
	game.handle_action("answer", float(task.answer) + 100.0)
	await _wait_idle()
	game.handle_action("answer", float(task.answer) + 100.0)
	await _wait_idle()
	check(game.state.lives == 3 and game.state.task_index == 0, "planet restarts after three mistakes")

	# --- Keyboard: key 1..4 answers the slot shown on screen
	var choices := game.state.current_choices()
	var correct_slot := choices.find(float(game.state.current_task().answer))
	game._handle_key([KEY_1, KEY_2, KEY_3, KEY_4][correct_slot])
	await _wait_idle()
	check(game.state.task_index == 1, "keyboard answer in correct slot is accepted")
	# --- Leaving during an animation keeps progress
	game.handle_action("toggle_motion")   # full animations again
	var index_before := game.state.task_index
	game.handle_action("answer", float(game.state.current_task().answer))
	check(game.busy, "animation running before leaving")
	game._handle_key(KEY_ESCAPE)
	check(game.screen == "menu" and not game.busy, "Esc during animation returns to menu")
	game.handle_action("start")
	check(game.screen == "game" and game.state.task_index == index_before + 1, "resume continues at the next task")
	game._handle_key(KEY_ESCAPE)
	check(game.screen == "menu", "Esc returns to menu")
	await _frames(2)   # buttons are registered while drawing

	# --- Emulated mouse click from touch must be ignored
	var before := game.screen
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.device = InputEvent.DEVICE_ID_EMULATION
	ev.position = game.painter.find_button("levels").rect.get_center()
	game._input(ev)
	check(game.screen == before, "emulated touch click ignored")
	ev.device = 0
	game._input(ev)
	check(game.screen == "levels", "real click on button works")
	await _frames(2)
	await _shot("06_levels")

	# --- Music pauses in menu (only when a music file is present)
	if game.audio.has_music() and game.state.music_enabled:
		game.handle_action("choose_level", 0)
		await _frames(2)
		game.handle_action("menu")
		check(game.audio.is_music_paused(), "music paused in menu")
		game.handle_action("start")
		check(not game.audio.is_music_paused(), "music resumes after leaving menu")

	game.handle_action("settings")
	await _frames(2)
	await _shot("07_settings")
	game.handle_action("help")
	await _frames(2)
	await _shot("08_help")
	game.handle_action("toggle_contrast")
	game.handle_action("choose_level", LevelData.count() - 1)   # longest story text
	await _frames(2)
	await _shot("09_high_contrast")

	# --- Persistence
	var reloaded := GameState.new()
	reloaded.save_path = TEST_SAVE
	check(reloaded.load_from_disk(), "save file can be read")
	check(reloaded.completed_levels.has(0) and int(reloaded.best_stars.get("0", 0)) == 3, "completion and stars saved")
	check(not reloaded.reduced_motion and reloaded.high_contrast, "settings saved")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	game.free()
	print("\nSMOKE TEST: %d checks, %d failed" % [checks, failures.size()])
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("  ok   ", message)
	else:
		print("  FAIL ", message)
		failures.append(message)

func _frames(count: int) -> void:
	for i in range(count):
		await process_frame

func _seconds(t: float) -> void:
	await create_timer(t).timeout

func _wait_idle() -> void:
	var waited := 0.0
	while game.busy and waited < TIMEOUT:
		await process_frame
		waited += get_root().get_process_delta_time()
	if game.busy:
		failures.append("robot animation did not finish in time")

func _shot(name: String) -> void:
	if shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(2)
	DirAccess.make_dir_recursive_absolute(shot_dir)
	var image := root.get_texture().get_image()
	image.save_png(shot_dir.path_join(name + ".png"))
