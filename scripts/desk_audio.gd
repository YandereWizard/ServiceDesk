extends Node
class_name DeskAudio
## Looping ring and hold beds.
## The ring is synthesized (Ringtone) and routed like the minigame players:
## a child AudioStreamPlayer, stream assigned, then play(). The Ring bus
## sends to Master. A WAV loop with loop_end 0 is silence in Godot 4, so the
## stream's loop region is the whole buffer.


const _Ringtone = preload("res://scripts/ringtone.gd")

var _ring: AudioStreamPlayer
var _hold: AudioStreamPlayer
var _ring_id: String = ""
var _streams: Dictionary = {}


func _ready() -> void:
	_ring = AudioStreamPlayer.new()
	_ring.bus = "Ring"
	add_child(_ring)
	_hold = AudioStreamPlayer.new()
	_hold.bus = "Music"
	add_child(_hold)


func play_ring() -> void:
	if _ring == null or not is_inside_tree():
		print("Ring start skipped: player is not in the tree")
		return
	var id := str(UserSettings.ringtone_id)
	var stream := _cached(id)
	_route_like_minigames()
	if _ring.playing and _ring_id == id and _ring.stream != null:
		_log_ring("start-already")
		return
	if _ring.playing:
		_ring.stop()
	_ring.stream = stream
	_ring_id = id
	_ring.play()
	_log_ring("start")


func ring_player() -> AudioStreamPlayer:
	return _ring


func stop_ring() -> void:
	var was := _ring != null and _ring.playing
	if was:
		_ring.stop()
		_log_ring("stop")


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
		# loop_end 0 with LOOP_FORWARD repeats an empty region and stays silent.
		if wav.loop_end <= wav.loop_begin:
			wav.loop_end = _frames(wav)
		wav.loop_begin = 0
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		return wav
	if copy is AudioStreamOggVorbis:
		var ogg := copy as AudioStreamOggVorbis
		ogg.loop = true
		return ogg
	if res is AudioStream:
		return res as AudioStream
	return null


func _cached(id: String) -> AudioStreamWAV:
	if not _streams.has(id):
		_streams[id] = _Ringtone.make(id)
	return _streams[id] as AudioStreamWAV


func _route_like_minigames() -> void:
	UserSettings.ensure_buses()
	var bus_name := "Ring"
	if AudioServer.get_bus_index(bus_name) < 0:
		print("Ring bus missing, using Minigames like the game sound effects")
		bus_name = "Minigames"
	if AudioServer.get_bus_index(bus_name) < 0:
		bus_name = "Master"
	_ring.bus = bus_name
	_ring.volume_db = 0.0


func _log_ring(action: String) -> void:
	var bus_name := "Ring" if _ring == null else str(_ring.bus)
	var idx := AudioServer.get_bus_index(bus_name)
	var vol := -80.0
	var muted := true
	var send := ""
	if idx >= 0:
		vol = AudioServer.get_bus_volume_db(idx)
		muted = AudioServer.is_bus_mute(idx)
		send = str(AudioServer.get_bus_send(idx))
	var frames := 0
	var loop_end := 0
	if _ring != null and _ring.stream is AudioStreamWAV:
		var wav := _ring.stream as AudioStreamWAV
		frames = _frames(wav)
		loop_end = wav.loop_end
	var playing := _ring != null and _ring.playing
	print("Ring %s ringtone=%s bus=%s send=%s vol=%.1f dB mute=%s loop_end=%d frames=%d playing=%s in_tree=%s" % [
		action, _ring_id, bus_name, send, vol, muted, loop_end, frames, playing, is_inside_tree()
	])


func _frames(wav: AudioStreamWAV) -> int:
	if wav == null or wav.data.is_empty():
		return 0
	var width := 2
	if wav.format == AudioStreamWAV.FORMAT_8_BITS:
		width = 1
	var frames := int(wav.data.size() / width)
	if wav.stereo:
		frames = int(frames / 2)
	return frames
