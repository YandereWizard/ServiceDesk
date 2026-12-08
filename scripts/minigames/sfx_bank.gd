extends Node
## Short pool of players. Streams are loaded once. Pitch jitter is applied on the player, not by reallocating audio.


var _streams: Dictionary = {}
var _players: Array = []
var _next: int = 0
var _bed: AudioStreamPlayer
var _loop: AudioStreamPlayer
var _loop_name: String = ""


func load_ogg_dir(dir_path: String) -> int:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return 0
	var loaded := 0
	var files := dir.get_files()
	for entry in files:
		var file_name := str(entry)
		if not file_name.ends_with(".ogg"):
			continue
		var res: Resource = load("%s/%s" % [dir_path, file_name])
		if res is AudioStream:
			_streams[file_name.get_basename()] = res
			loaded += 1
	return loaded


func ensure_players(count: int) -> void:
	while _players.size() < count:
		var player := AudioStreamPlayer.new()
		player.bus = "Minigames"
		add_child(player)
		_players.append(player)


func has(stream_name: String) -> bool:
	return _streams.has(stream_name)


func play(base_name: String, jitter: bool = true, volume_db: float = 0.0) -> void:
	if _players.is_empty():
		return
	var stream := _pick(base_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = _players[_next] as AudioStreamPlayer
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	if jitter:
		player.pitch_scale = randf_range(0.95, 1.08)
	else:
		player.pitch_scale = 1.0
	player.play()


func play_indexed(prefix: String, count: int, volume_db: float = 0.0) -> void:
	if count <= 0:
		return
	play("%s_%d" % [prefix, 1 + randi() % count], true, volume_db)


func start_bed(stream_name: String) -> void:
	if not _streams.has(stream_name):
		return
	if _bed == null:
		_bed = AudioStreamPlayer.new()
		_bed.bus = "Minigames"
		add_child(_bed)
	if _bed.playing:
		return
	_bed.stream = _looped(_streams[stream_name] as AudioStream)
	_bed.volume_db = -8.0
	_bed.pitch_scale = 1.0
	_bed.play()


func stop_bed() -> void:
	if _bed != null and _bed.playing:
		_bed.stop()


func set_loop(stream_name: String, enabled: bool, volume_db: float = -10.0) -> void:
	if _loop == null:
		_loop = AudioStreamPlayer.new()
		_loop.bus = "Minigames"
		add_child(_loop)
	if not enabled or stream_name == "":
		if _loop.playing:
			_loop.stop()
		_loop_name = ""
		return
	if _loop.playing and _loop_name == stream_name:
		return
	if not _streams.has(stream_name):
		return
	_loop_name = stream_name
	_loop.stream = _looped(_streams[stream_name] as AudioStream)
	_loop.volume_db = volume_db
	_loop.pitch_scale = 1.0
	_loop.play()


func _pick(base_name: String) -> AudioStream:
	var roll := randi() % 3
	if roll == 1 and _streams.has(base_name + "_lo"):
		return _streams[base_name + "_lo"] as AudioStream
	if roll == 2 and _streams.has(base_name + "_hi"):
		return _streams[base_name + "_hi"] as AudioStream
	if _streams.has(base_name):
		return _streams[base_name] as AudioStream
	if _streams.has(base_name + "_lo"):
		return _streams[base_name + "_lo"] as AudioStream
	return null


func _looped(source: AudioStream) -> AudioStream:
	if source == null:
		return null
	var copy := source.duplicate() as AudioStream
	if copy != null and "loop" in copy:
		copy.set("loop", true)
	return copy
