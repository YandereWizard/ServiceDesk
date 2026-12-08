extends Node
class_name DeskSfx
## Short UI beds on the SFX bus: click, stamp, chime.


var _click: AudioStreamPlayer
var _stamp: AudioStreamPlayer
var _chime: AudioStreamPlayer


func _ready() -> void:
	UserSettings.ensure_buses()
	_click = _make("res://audio/sfx/click.wav")
	_stamp = _make("res://audio/sfx/stamp.wav")
	_chime = _make("res://audio/sfx/chime.wav")


func play_click() -> void:
	_play(_click)


func play_stamp() -> void:
	_play(_stamp)


func play_chime() -> void:
	_play(_chime)


func _make(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	if ResourceLoader.exists(path) or FileAccess.file_exists(path):
		var res: Resource = load(path)
		if res is AudioStream:
			player.stream = res as AudioStream
	add_child(player)
	return player


func _play(player: AudioStreamPlayer) -> void:
	if player == null or player.stream == null:
		return
	if player.playing:
		player.stop()
	player.play()
