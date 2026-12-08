extends RefCounted
## Push-to-talk speech.
## On Windows this talks to tools/win_speech.ps1 (System.Speech, no install)
## with LISTEN / END lines and PARTIAL / FINAL replies.
## Everywhere else, and if Windows speech is unavailable, it falls back to
## the optional Vosk helper (tools/stt_helper.py) and length-prefixed PCM.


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
var _text_mode: bool = false
var _listen_sent: bool = false
var _want_listen: bool = false
var _windows_failed: bool = false


func wants_pcm() -> bool:
	return active and not _text_mode


func use_port(res_path: String) -> void:
	if res_path.strip_edges() != "":
		_port_path = res_path.strip_edges()


func begin() -> bool:
	_latest = ""
	_published = ""
	_final = ""
	_buf = ""
	_listen_sent = false
	_want_listen = true
	if _gave_up or DisplayServer.get_name() == "headless":
		unavailable = true
		active = false
		return false
	if _pid > 0 and not OS.is_process_running(_pid):
		_pid = -1
		if _peer != null:
			_peer.disconnect_from_host()
			_peer = null
	if _pid > 0 and not unavailable:
		active = true
		return true
	if OS.get_name() == "Windows" and not _windows_failed and _launch_windows():
		active = true
		unavailable = false
		return true
	if _launch_vosk():
		active = true
		unavailable = false
		return true
	unavailable = true
	active = false
	_gave_up = true
	return false


func pump(delta: float) -> void:
	if not active:
		return
	_try_connect()
	if _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		_read()
		if _text_mode and _want_listen and not _listen_sent:
			if _write_line("LISTEN"):
				_listen_sent = true
		return
	_waited += delta
	var limit := 12.0 if _text_mode else 3.0
	if _waited > limit:
		if _text_mode:
			print("Speech: Windows recognizer did not answer, trying the optional Python fallback")
			_windows_failed = true
			_stop_process()
			_text_mode = false
			_waited = 0.0
			if _launch_vosk():
				return
		unavailable = true
		active = false
		_gave_up = true


func note_recording(on: bool) -> void:
	_want_listen = on
	if not on:
		_listen_sent = false
		return
	_latest = ""
	_published = ""
	_final = ""
	_listen_sent = false
	if _text_mode and _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		if _write_line("LISTEN"):
			_listen_sent = true


func send_pcm(chunk: PackedByteArray, rate: int) -> bool:
	if _text_mode or not active or _peer == null or _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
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
	if _text_mode and _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		_want_listen = false
		_listen_sent = false
		_write_line("END")
		var spins := 0
		while spins < 12 and _final == "":
			OS.delay_msec(40)
			_read()
			spins += 1
	elif _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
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
	if _text_mode and _peer != null and _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		_write_line("QUIT")
	if _peer != null:
		_peer.disconnect_from_host()
		_peer = null
	_stop_process()


func _launch_windows() -> bool:
	var script := ProjectSettings.globalize_path("res://tools/win_speech.ps1")
	if not FileAccess.file_exists(script):
		print("Speech: win_speech.ps1 is missing")
		return false
	var shell := "C:/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"
	if not FileAccess.file_exists(shell):
		shell = "powershell.exe"
	var port_file := ProjectSettings.globalize_path(_port_path)
	if FileAccess.file_exists(_port_path):
		DirAccess.remove_absolute(port_file)
	var args := PackedStringArray([
		"-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File", script, "-PortFile", port_file
	])
	_pid = OS.create_process(shell, args, false)
	if _pid <= 0:
		print("Speech: could not start Windows PowerShell")
		return false
	_text_mode = true
	_waited = 0.0
	print("Speech: starting the built-in Windows recognizer")
	return true


func _launch_vosk() -> bool:
	var stt = load("res://scripts/speech_to_text.gd")
	if stt == null:
		return false
	var found: Dictionary = stt._resolve()
	if not bool(found.get("ok", false)):
		return false
	var helper := str(stt._helper_path())
	if not FileAccess.file_exists(helper):
		return false
	var port_file := ProjectSettings.globalize_path(_port_path)
	if FileAccess.file_exists(_port_path):
		DirAccess.remove_absolute(port_file)
	var args: PackedStringArray = stt._lead_args(found)
	args.append(helper)
	args.append("--serve")
	args.append(port_file)
	var spec: Dictionary = stt.launch_spec(OS.get_name(), str(found.get("program", "")), args)
	var launch_args: PackedStringArray = stt._as_packed(spec.get("args", PackedStringArray()))
	_pid = OS.create_process(str(spec.get("program", "")), launch_args)
	if _pid <= 0:
		return false
	_text_mode = false
	_waited = 0.0
	return true


func _stop_process() -> void:
	if _pid > 0:
		OS.kill(_pid)
		_pid = -1


func _try_connect() -> void:
	if _peer != null:
		_peer.poll()
		var status := _peer.get_status()
		if status == StreamPeerTCP.STATUS_CONNECTED or status == StreamPeerTCP.STATUS_CONNECTING:
			return
		_peer = null
	if _port_path == "" or not FileAccess.file_exists(_port_path):
		return
	var text := FileAccess.get_file_as_string(_port_path).strip_edges()
	if text.begins_with("UNAVAILABLE"):
		if _text_mode and not _windows_failed:
			print("Speech: Windows recognizer unavailable, trying the optional Python fallback")
			_windows_failed = true
			_stop_process()
			_text_mode = false
			_waited = 0.0
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_port_path))
			_launch_vosk()
			return
		unavailable = true
		active = false
		_gave_up = true
		return
	if not text.begins_with("PORT "):
		return
	var port := int(text.substr(5).strip_edges())
	if port <= 0:
		return
	_peer = StreamPeerTCP.new()
	if _peer.connect_to_host("127.0.0.1", port) != OK:
		_peer = null
		return
	if _text_mode:
		print("Speech: built-in recognizer ready on port %d" % port)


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


func _write_line(text: String) -> bool:
	if _peer == null:
		return false
	return _peer.put_data((text + "\n").to_utf8_buffer()) == OK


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
