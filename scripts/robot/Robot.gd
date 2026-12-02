extends Node2D
class_name Robot

# RX-7 – animated sprite built from assets/sprites/robot/frames/*.png
# (SpriteFrames: assets/sprites/robot/robot_frames_individual.tres).
# The node origin is the point between the robot's feet, so `position`
# can be set directly to a point on the number line.
#
# Animations: idle (loop), walk (loop), jump (once), success (loop), hurt (once).

const WALK_SPEED := 300.0      # pixels per second (before scale)
const MIN_WALK_TIME := 0.25
const MAX_WALK_TIME := 1.1
const HOP_HEIGHT := 34.0
const HURT_TIME := 0.45

var reduced_motion := false

@onready var sprite: AnimatedSprite2D = $Sprite
var _tween: Tween

func _ready() -> void:
	sprite.play("idle")

# Places the robot without any transition (used by screens every frame
# while nothing is animating).
func place(pos: Vector2, scale_factor: float, animation := "idle") -> void:
	position = pos
	scale = Vector2.ONE * scale_factor
	_play(animation)

func is_animating() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()

# Stops the current movement. Callbacks of the stopped movement are not called.
func cancel() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func face_towards(target_x: float) -> void:
	if absf(target_x - position.x) > 1.0:
		sprite.flip_h = target_x < position.x

func walk_to(target_x: float, done: Callable = Callable()) -> void:
	cancel()
	var distance := absf(target_x - position.x)
	if reduced_motion or distance < 1.0:
		position.x = target_x
		_play("idle")
		_call(done)
		return
	face_towards(target_x)
	_play("walk")
	var duration := clampf(distance / WALK_SPEED, MIN_WALK_TIME, MAX_WALK_TIME)
	_tween = create_tween()
	_tween.tween_property(self, "position:x", target_x, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish.bind("idle", done))

# Short jump followed by the looping success pose.
func celebrate(done: Callable = Callable()) -> void:
	cancel()
	if reduced_motion:
		_play("success")
		_call(done)
		return
	_play("jump")
	var base_y := position.y
	var hop := HOP_HEIGHT * scale.y
	_tween = create_tween()
	_tween.tween_property(self, "position:y", base_y - hop, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position:y", base_y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_play.bind("success"))
	_tween.tween_interval(0.35)
	_tween.tween_callback(_call.bind(done))

# Hurt animation; the robot is knocked back to `target_x`.
func hurt(target_x: float, done: Callable = Callable()) -> void:
	cancel()
	_play("hurt")
	if reduced_motion:
		position.x = target_x
		_tween = create_tween()
		_tween.tween_interval(0.2)
		_tween.tween_callback(_finish.bind("idle", done))
		return
	_tween = create_tween()
	_tween.tween_property(self, "position:x", target_x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(HURT_TIME - 0.22)
	_tween.tween_callback(_finish.bind("idle", done))

func _finish(animation: String, done: Callable) -> void:
	_play(animation)
	_call(done)

func _call(done: Callable) -> void:
	if done.is_valid():
		done.call()

func _play(animation: String) -> void:
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)
