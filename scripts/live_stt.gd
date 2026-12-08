extends RefCounted
## One local Vosk process for the whole shift. Push-to-talk feeds it PCM.
## Partial lines update the "You:" caption. No model: unavailable, and typing still works.

const _Speech = preload("res://scripts/speech_to_text.gd")

var active: bool = false
var unavailable: bool = false

var _peer: StreamPeerTCP
var _pid: int = -1
var _port_path: String = "user://stt_port.txt"
var _buf: String = ""
var _latest: String = ""
var _published: String = ""
var _final: String = ""
var _sent_hello: bool = false
var _gave_up: bool = false
var _waited: float = 0.0


func begin() -> bool:
	_latest = ""
	_published = ""
	_final = ""
	_buf = ""
	if _gave_up or DisplayServer.get_name() == "headless":
		unavailable = true
		active = false
		_gave_up = true
		return false
	if _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		active = true
		return true
	if _pid > 0:
		active = true
		return true
	var found: Dictionary = _Speech._resolve()
	if not bool(found.get("ok", false)):
		_mark_unavailable()
		return false
	var helper := _Speech._helper_path()
	if not FileAccess.file_exists(helper):
		_mark_unavailable()
		return false
	var abs_port := ProjectSettings.globalize_path(_port_path)
	if FileAccess.file_exists(_port_path):
		DirAccess.remove_absolute(abs_port)
	var args := _Speech._lead_args(found)
	args.append(helper)
	args.append("--serve")
	args.append(abs_port)
	var spec: Dictionary = _Speech.launch_spec(OS.get_name(), str(found.get("program", "")), args)
	var launch_args: PackedStringArray = _Speech._as_packed(spec.get("args", PackedStringArray()))
	_pid = OS.create_process(str(spec.get("program", "")), launch_args)
	if _pid <= 0:
		_mark_unavailable()
		return false
	_waited = 0.0
	_sent_hello = false
	active = true
	return true


func pump(delta: float) -> void:
	if not active:
		return
	_waited += delta
	if _peer == null or _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_try_connect()
		if not active:
			return
		if (_peer == null or _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED) and _waited > 3.0:
			_mark_unavailable()
			return
	_read()


func send_pcm(chunk: PackedByteArray, rate: int) -> bool:
	if not active or _peer == null or _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	if not _sent_hello:
		var hello := PackedByteArray()
		hello.append_array("RATE".to_utf8_buffer())
		var hz := maxi(rate, 8000)
		hello.append((hz >> 24) & 255)
		hello.append((hz >> 16) & 255)
		hello.append((hz >> 8) & 255)
		hello.append(hz & 255)
		if not _write_packet(hello):
			return false
		_sent_hello = true
	if chunk.is_empty():
		return true
	return _write_packet(chunk)


func take_partial() -> String:
	if _latest == "" or _latest == _published:
		return ""
	_published = _latest
	return _latest


func finish() -> String:
	if _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		_write_packet(PackedByteArray())
		var spins := 0
		while spins < 8 and _final == "":
			OS.delay_msec(40)
			_read()
			spins += 1
	var text := _final if _final != "" else _latest
	_latest = ""
	_published = ""
	_final = ""
	_sent_hello = false
	active = _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED
	return text.strip_edges()


func shutdown() -> void:
	active = false
	if _peer != null:
		_peer.disconnect_from_host()
		_peer = null
	if _pid > 0:
		OS.kill(_pid)
		_pid = -1


func _mark_unavailable() -> void:
	unavailable = true
	active = false
	_gave_up = true


func _try_connect() -> void:
	if _peer != null:
		_peer.poll()
		var status := _peer.get_status()
		if status == StreamPeerTCP.STATUS_CONNECTED or status == StreamPeerTCP.STATUS_CONNECTING:
			return
		_peer = null
	if not FileAccess.file_exists(_port_path):
		return
	var text := FileAccess.get_file_as_string(_port_path).strip_edges()
	if text.begins_with("UNAVAILABLE"):
		_mark_unavailable()
		return
	if not text.begins_with("PORT "):
		return
	var port := int(text.substr(5).strip_edges())
	if port <= 0:
		return
	_peer = StreamPeerTCP.new()
	if _peer.connect_to_host("127.0.0.1", port) != OK:
		_peer = null


func _read() -> void:
	if _peer == null:
		return
	_peer.poll()
	var available := _peer.get_available_bytes()
	if available <= 0:
		return
	_buf += _peer.get_utf8_string(available)
	while true:
		var nl := _buf.find("\n")
		if nl < 0:
			break
		var line := _buf.substr(0, nl).strip_edges()
		_buf = _buf.substr(nl + 1)
		if line.begins_with("PARTIAL\t"):
			var partial := line.substr(8).strip_edges()
			if partial != "":
				_latest = partial
		elif line.begins_with("FINAL\t"):
			_final = line.substr(6).strip_edges()
			if _final != "":
				_latest = _final


func _write_packet(payload: PackedByteArray) -> bool:
	if _peer == null:
		return false
	var n := payload.size()
	var hdr := PackedByteArray()
	hdr.resize(4)
	hdr[0] = (n >> 24) & 255
	hdr[1] = (n >> 16) & 255
	hdr[2] = (n >> 8) & 255
	hdr[3] = n & 255
	if _peer.put_data(hdr) != OK:
		return false
	if n == 0:
		return true
	return _peer.put_data(payload) == OK
