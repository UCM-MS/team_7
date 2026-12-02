extends RefCounted
class_name GameState

# Progress, settings and rules of one player. No drawing, no nodes –


const DEFAULT_SAVE_PATH := "user://roboticka_misia_save.cfg"
const MAX_LIVES := 3
const POINTS_CORRECT := 100
const POINTS_PER_LIFE := 10
const POINTS_BOSS_BONUS := 50
const PENALTY_OUT_OF_LIVES := 50

var save_path := DEFAULT_SAVE_PATH

# Progress
var score := 0
var level_score := 0
var unlocked_level := 0
var completed_levels: Array[int] = []
var best_scores: Dictionary = {}   # "level index" -> best run score
var best_stars: Dictionary = {}    # "level index" -> best star rating (1–3)
var current_level := 0
var task_index := 0
var lives := MAX_LIVES
var robot_position := 0.0
var has_active_game := false
var last_stars := 0

# Settings
var sound_enabled := true
var music_enabled := true
var reduced_motion := false
var high_contrast := false

func current_task() -> Dictionary:
	return LevelData.get_task(current_level, task_index)

func current_choices() -> Array[float]:
	return LevelData.get_choices(float(current_task().answer), task_index + current_level)

func can_resume() -> bool:
	return has_active_game and current_level <= unlocked_level and task_index < LevelData.TASKS_PER_LEVEL

func is_level_finished() -> bool:
	return task_index >= LevelData.TASKS_PER_LEVEL

func all_levels_completed() -> bool:
	return completed_levels.size() >= LevelData.count()

func start_level(index: int) -> void:
	has_active_game = true
	current_level = clampi(index, 0, LevelData.count() - 1)
	task_index = 0
	lives = MAX_LIVES
	level_score = 0
	robot_position = float(current_task().start)

# Applies a correct answer. Returns the awarded points. Afterwards the robot
# position is the start of the next task (or the solved answer when the
# planet is finished).
func register_correct() -> int:
	var task := current_task()
	var points := POINTS_CORRECT + lives * POINTS_PER_LIFE
	if LevelData.get_level(current_level).get("boss", false):
		points += POINTS_BOSS_BONUS
	score += points
	level_score += points
	task_index += 1
	robot_position = float(task.answer) if is_level_finished() else float(current_task().start)
	return points

# Applies a wrong answer. Returns true when the energy ran out and the
# planet was restarted.
func register_wrong() -> bool:
	var task := current_task()
	lives -= 1
	if lives <= 0:
		score = maxi(0, score - PENALTY_OUT_OF_LIVES)
		lives = MAX_LIVES
		task_index = 0
		level_score = 0
		robot_position = float(current_task().start)
		return true
	# Push the robot one unit away from the goal.
	var push := -1.0 if float(task.answer) >= float(task.start) else 1.0
	robot_position = clampf(float(task.start) + push, LevelData.MIN_VALUE, LevelData.MAX_VALUE)
	return false

func complete_level() -> void:
	has_active_game = false
	last_stars = clampi(lives, 1, MAX_LIVES)
	if not completed_levels.has(current_level):
		completed_levels.append(current_level)
	unlocked_level = mini(maxi(unlocked_level, current_level + 1), LevelData.count() - 1)
	var key := str(current_level)
	best_scores[key] = maxi(int(best_scores.get(key, 0)), level_score)
	best_stars[key] = maxi(int(best_stars.get(key, 0)), last_stars)

func reset_progress() -> void:
	score = 0
	level_score = 0
	unlocked_level = 0
	completed_levels.clear()
	best_scores.clear()
	best_stars.clear()
	current_level = 0
	task_index = 0
	lives = MAX_LIVES
	robot_position = 0.0
	has_active_game = false
	last_stars = 0

func load_from_disk() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return false
	var last_level := LevelData.count() - 1
	score = int(cfg.get_value("progress", "score", 0))
	level_score = int(cfg.get_value("progress", "level_score", 0))
	unlocked_level = clampi(int(cfg.get_value("progress", "unlocked_level", 0)), 0, last_level)
	completed_levels.clear()
	for entry in cfg.get_value("progress", "completed_levels", []):
		completed_levels.append(int(entry))
	best_scores = cfg.get_value("progress", "best_scores", {})
	best_stars = cfg.get_value("progress", "best_stars", {})
	current_level = clampi(int(cfg.get_value("progress", "current_level", 0)), 0, last_level)
	task_index = clampi(int(cfg.get_value("progress", "task_index", 0)), 0, LevelData.TASKS_PER_LEVEL - 1)
	lives = clampi(int(cfg.get_value("progress", "lives", MAX_LIVES)), 1, MAX_LIVES)
	robot_position = float(cfg.get_value("progress", "robot_position", current_task().start))
	has_active_game = bool(cfg.get_value("progress", "has_active_game", false))
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	music_enabled = bool(cfg.get_value("settings", "music_enabled", true))
	reduced_motion = bool(cfg.get_value("settings", "reduced_motion", false))
	high_contrast = bool(cfg.get_value("settings", "high_contrast", false))
	return true

func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "score", score)
	cfg.set_value("progress", "level_score", level_score)
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.set_value("progress", "completed_levels", completed_levels)
	cfg.set_value("progress", "best_scores", best_scores)
	cfg.set_value("progress", "best_stars", best_stars)
	cfg.set_value("progress", "current_level", current_level)
	cfg.set_value("progress", "task_index", task_index)
	cfg.set_value("progress", "lives", lives)
	cfg.set_value("progress", "robot_position", robot_position)
	cfg.set_value("progress", "has_active_game", has_active_game)
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "music_enabled", music_enabled)
	cfg.set_value("settings", "reduced_motion", reduced_motion)
	cfg.set_value("settings", "high_contrast", high_contrast)
	var err := cfg.save(save_path)
	if err != OK:
		push_warning("Could not save progress to %s (error %d)" % [save_path, err])
