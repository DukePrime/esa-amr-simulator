extends RefCounted
# Troca POST continua com a ponte numa thread propria (uma conexao por pedido, TCP_NODELAY), independente da taxa de quadros do Godot.
# Motivo: a troca por quadro (HttpRapido) fazia ~250 ms por ciclo e o sys - CIA402 original (watchdog de 1,5 s para a habilitacao) estourava.
# A cena troca o corpo com definir_corpo() a cada quadro e le a ultima resposta com ultima().

var _thread: Thread
var _mutex := Mutex.new()
var _corpo := ""
var _host := ""
var _porta := 0
var _caminho := ""
var _resp: Variant = null
var _parar := false
var ciclos := 0

func iniciar(host: String, porta: int, caminho: String) -> void:
	parar()
	_host = host
	_porta = porta
	_caminho = caminho
	_parar = false
	_resp = null
	_thread = Thread.new()
	_thread.start(_loop)

func parar() -> void:
	if _thread != null:
		_parar = true
		_thread.wait_to_finish()
		_thread = null

func ativo() -> bool:
	return _thread != null

func definir_corpo(s: String) -> void:
	_mutex.lock()
	_corpo = s
	_mutex.unlock()

# Ultima resposta ainda nao lida ({"ok","codigo","corpo"}) ou null.
func ultima() -> Variant:
	_mutex.lock()
	var r: Variant = _resp
	_resp = null
	_mutex.unlock()
	return r

func _loop() -> void:
	while not _parar:
		_mutex.lock()
		var corpo := _corpo
		_mutex.unlock()
		if corpo == "":
			OS.delay_msec(2)
			continue
		var r := _trocar(corpo)
		_mutex.lock()
		_resp = r
		ciclos += 1
		_mutex.unlock()
		OS.delay_msec(2 if r["ok"] else 200)

func _trocar(corpo: String) -> Dictionary:
	var b := corpo.to_utf8_buffer()
	var cab := "POST %s HTTP/1.0\r\nHost: %s:%d\r\nContent-Type: text/plain\r\nContent-Length: %d\r\n\r\n" % [_caminho, _host, _porta, b.size()]
	var req := cab.to_utf8_buffer()
	req.append_array(b)
	var peer := StreamPeerTCP.new()
	if peer.connect_to_host(_host, _porta) != OK:
		return {"ok": false, "codigo": 0, "corpo": PackedByteArray()}
	var t0 := Time.get_ticks_msec()
	while true:
		peer.poll()
		var st := peer.get_status()
		if st == StreamPeerTCP.STATUS_CONNECTED:
			break
		if st == StreamPeerTCP.STATUS_ERROR or Time.get_ticks_msec() - t0 > 1500:
			return {"ok": false, "codigo": 0, "corpo": PackedByteArray()}
		OS.delay_usec(500)
	peer.set_no_delay(true)
	peer.put_data(req)
	var buf := PackedByteArray()
	while true:
		peer.poll()
		var st2 := peer.get_status()
		var n := peer.get_available_bytes() if st2 == StreamPeerTCP.STATUS_CONNECTED else 0
		if n > 0:
			var r := peer.get_data(n)
			if r[0] == OK:
				buf.append_array(r[1])
		var txt := buf.get_string_from_utf8()
		var sep := txt.find("\r\n\r\n")
		if sep >= 0:
			var head := txt.substr(0, sep)
			var cl := -1
			for linha in head.split("\r\n"):
				if linha.to_lower().begins_with("content-length:"):
					cl = linha.substr(15).strip_edges().to_int()
			var ini := txt.substr(0, sep + 4).to_utf8_buffer().size()
			var corpo_r := buf.slice(ini)
			if (cl >= 0 and corpo_r.size() >= cl) or st2 != StreamPeerTCP.STATUS_CONNECTED:
				peer.disconnect_from_host()
				return {"ok": true, "codigo": head.substr(9, 3).to_int(), "corpo": corpo_r}
		elif st2 != StreamPeerTCP.STATUS_CONNECTED:
			return {"ok": false, "codigo": 0, "corpo": PackedByteArray()}
		if Time.get_ticks_msec() - t0 > 3000:
			peer.disconnect_from_host()
			return {"ok": false, "codigo": 0, "corpo": PackedByteArray()}
		OS.delay_usec(500)
	return {"ok": false, "codigo": 0, "corpo": PackedByteArray()}
