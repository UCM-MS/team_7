extends Node
class_name AudioManager

# Short synthesized UI tones + looping background music.
# Background music: audio/background_music.ogg, .mp3 or .wav (first one found).

const MUSIC_CANDIDATES := [
	"res://audio/background_music.ogg",
	"res://audio/background_music.mp3",
	"res://audio/background_music.wav",
]
const MUSIC_VOLUME_DB := -8.0
const TONE_CLICK := 660.0
const TONE_CORRECT := 880.0
const TONE_WRONG := 180.0

var sound_enabled := true
var music_enabled := true

var _sfx: AudioStreamPlayer
var _music: AudioStreamPlayer
var _session_started := false
var _screen := "menu"
var _tone_cache: Dictionary = {}

func _ready() -> void:
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_VOLUME_DB
	add_child(_music)
	_music.finished.connect(_on_music_finished)
	_load_background_music()

func play_click() -> void: _play_tone(TONE_CLICK)
func play_correct() -> void: _play_tone(TONE_CORRECT)
func play_wrong() -> void: _play_tone(TONE_WRONG)

func has_music() -> bool:
	return _music != null and _music.stream != null

func is_music_paused() -> bool:
	return has_music() and _music.stream_paused

func is_music_playing() -> bool:
	return has_music() and _music.playing and not _music.stream_paused

# Music starts only after the player starts a mission (Start Game / planet).
func begin_session() -> void:
	_session_started = true
	_update_music()

func set_music_enabled(value: bool) -> void:
	music_enabled = value
	_update_music()

func update_for_screen(screen: String) -> void:
	_screen = screen
	_update_music()

# Single place that decides what the music player does:
# - music disabled → stopped,
# - main menu → paused (resumes from the same spot when the player leaves it),
# - any other screen after the session started → playing.
func _update_music() -> void:
	if not has_music():
		return
	if not music_enabled:
		_music.stream_paused = false
		if _music.playing:
			_music.stop()
		return
	if not _session_started:
		return
	if _screen == "menu":
		if _music.playing:
			_music.stream_paused = true
	elif _music.stream_paused:
		_music.stream_paused = false
	elif not _music.playing:
		_music.play()

func _load_background_music() -> void:
	for music_path in MUSIC_CANDIDATES:
		if not ResourceLoader.exists(music_path):
			continue
		var stream := load(music_path) as AudioStream
		if stream == null:
			push_warning("Music file exists but Godot could not load it as audio: " + music_path)
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		_music.stream = stream
		print("Background music loaded: ", music_path)
		return
	push_warning("No background music found. Add background_music.ogg, background_music.mp3 or background_music.wav to res://audio/.")

func _on_music_finished() -> void:
	# Fallback looping for formats that do not expose a native loop setting.
	if music_enabled and _session_started and _screen != "menu":
		_music.play()

func _play_tone(frequency: float) -> void:
	if not sound_enabled or _sfx == null:
		return
	_sfx.stream = _get_tone(frequency)
	_sfx.play()

# Tones are generated once per frequency and cached.
func _get_tone(frequency: float) -> AudioStreamWAV:
	if _tone_cache.has(frequency):
		return _tone_cache[frequency]
	var sample_rate := 22050
	var duration := 0.055
	var count := int(sample_rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var envelope := 1.0 - float(i) / float(count)
		var sample := int(sin(TAU * frequency * float(i) / float(sample_rate)) * 5000.0 * envelope)
		bytes.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = bytes
	_tone_cache[frequency] = wav
	return wav
