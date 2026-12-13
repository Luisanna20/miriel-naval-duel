extends Node

const SETTINGS_PATH := "user://audio_settings.cfg"
const MUSIC_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Three_Hundred_Fathoms.mp3"),
	preload("res://assets/audio/music/Hull_Under_Pressure.mp3")
]
const SHOT := preload("res://assets/audio/sfx/GunShotGverb.ogg")
const SPLASH := preload("res://assets/audio/sfx/Splash.ogg")
const METAL_EXPLOSION := preload("res://assets/audio/sfx/ExplosionMetalGverb.ogg")
const WATER_EXPLOSIONS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/WaterSurfaceExplosion01.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion02.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion03.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion04.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion05.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion06.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion07.ogg"),
	preload("res://assets/audio/sfx/WaterSurfaceExplosion08.ogg")
]

var music_volume := 0.24
var sound_volume := 0.72
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var current_track := 0
var pool_cursor := 0
var initialized := false


func setup() -> void:
	if initialized:
		return
	initialized = true
	ensure_bus("Music")
	ensure_bus("SFX")
	load_settings()
	apply_bus_volumes()

	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlaylist"
	music_player.bus = "Music"
	music_player.finished.connect(play_next_track)
	add_child(music_player)
	for track in MUSIC_TRACKS:
		if track is AudioStreamMP3:
			track.loop = false

	for index in 10:
		var player := AudioStreamPlayer.new()
		player.name = "SFX_%02d" % index
		player.bus = "SFX"
		add_child(player)
		sfx_players.append(player)
	play_current_track()


func ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 1.0)
		sound_volume = clampf(float(config.get_value("audio", "sound", sound_volume)), 0.0, 1.0)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sound", sound_volume)
	config.save(SETTINGS_PATH)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	set_bus_linear("Music", music_volume)


func set_sound_volume(value: float) -> void:
	sound_volume = clampf(value, 0.0, 1.0)
	set_bus_linear("SFX", sound_volume)


func apply_bus_volumes() -> void:
	set_bus_linear("Music", music_volume)
	set_bus_linear("SFX", sound_volume)


func set_bus_linear(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	AudioServer.set_bus_mute(bus_index, value <= 0.001)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(value, 0.001)))


func play_current_track() -> void:
	if MUSIC_TRACKS.is_empty():
		return
	music_player.stream = MUSIC_TRACKS[current_track]
	music_player.play()


func play_next_track() -> void:
	current_track = (current_track + 1) % MUSIC_TRACKS.size()
	play_current_track()


func play_shot() -> void:
	play_sfx(SHOT, 0.98, 1.025)


func play_miss() -> void:
	play_sfx(SPLASH, 0.96, 1.04)


func play_hit() -> void:
	play_sfx(WATER_EXPLOSIONS.pick_random(), 0.94, 1.055)


func play_sink() -> void:
	play_sfx(WATER_EXPLOSIONS.pick_random(), 0.91, 0.99)
	play_sfx(METAL_EXPLOSION, 0.94, 1.0)


func play_sfx(stream: AudioStream, pitch_min: float, pitch_max: float) -> void:
	if sfx_players.is_empty():
		return
	var chosen: AudioStreamPlayer
	for offset in sfx_players.size():
		var candidate := sfx_players[(pool_cursor + offset) % sfx_players.size()]
		if not candidate.playing:
			chosen = candidate
			pool_cursor = (pool_cursor + offset + 1) % sfx_players.size()
			break
	if not is_instance_valid(chosen):
		chosen = sfx_players[pool_cursor]
		pool_cursor = (pool_cursor + 1) % sfx_players.size()
	chosen.stream = stream
	chosen.pitch_scale = randf_range(pitch_min, pitch_max)
	chosen.play()
