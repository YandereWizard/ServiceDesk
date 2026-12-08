extends Node
class_name DeskAudio
## Looping ring and hold beds. Buses are Ring and Music (UserSettings creates them).


var _ring: AudioStreamPlayer
var _hold: AudioStreamPlayer


func _ready() -> void:
	_ring = AudioStreamPlayer.new()
	_ring.bus = "Ring"
	add_child(_ring)
	_hold = AudioStreamPlayer.new()
	_hold.bus = "Music"
	add_child(_hold)


func play_ring() -> void:
	if _ring == null:
		return
	UserSettings.ensure_buses()
	_ring.bus = "Ring"
	_ring.volume_db = 0.0
	_start(_ring, "res://audio/sfx/ring.wav")


func ring_player() -> AudioStreamPlayer:
	return _ring


func stop_ring() -> void:
	if _ring != null and _ring.playing:
		_ring.stop()


func play_hold() -> void:
	_start(_hold, "res://audio/sfx/hold_music.wav")


func stop_hold() -> void:
	if _hold != null and _hold.playing:
		_hold.stop()


func stop_all() -> void:
	stop_ring()
	stop_hold()


func _start(player: AudioStreamPlayer, path: String) -> void:
	if player == null:
		return
	if player.playing:
		return
	var stream := _looping(path)
	if stream == null:
		push_warning("Missing bed %s" % path)
		return
	player.stream = stream
	player.play()


func _looping(path: String) -> AudioStream:
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		return null
	var res: Resource = load(path)
	if res == null:
		return null
	var copy: Resource = res.duplicate()
	if copy is AudioStreamWAV:
		var wav := copy as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		return wav
	if copy is AudioStreamOggVorbis:
		var ogg := copy as AudioStreamOggVorbis
		ogg.loop = true
		return ogg
	if res is AudioStream:
		return res as AudioStream
	return null
