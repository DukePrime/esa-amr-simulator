class_name HttpRapido
extends RefCounted
# POST HTTP minimo sobre TCP com TCP_NODELAY, numa conexao por pedido. O HTTPRequest do Godot manda
# cabecalho e corpo em pacotes separados e, no Windows, Nagle + ACK atrasado somam ~90 ms por troca;
# a ponte responde em ~5 ms. Usado so na troca de I/O (/io4), que precisa de ~50 ms.

var _peer: StreamPeerTCP
var _estado := 0            # 0 livre, 1 conectando, 2 aguardando resposta
var _req := PackedByteArray()
var _buf := PackedByteArray()
var _t0 := 0

func ocupado() -> bool:
	return _estado != 0

func enviar(host: String, porta: int, caminho: String, corpo: String) -> bool:
	if _estado != 0:
		return false
	var b := corpo.to_utf8_buffer()
	var cab := "POST %s HTTP/1.0\r\nHost: %s:%d\r\nContent-Type: text/plain\r\nContent-Length: %d\r\n\r\n" % [caminho, host, porta, b.size()]
	_req = cab.to_utf8_buffer()
	_req.append_array(b)
	_buf = PackedByteArray()
	_peer = StreamPeerTCP.new()
	if _peer.connect_to_host(host, porta) != OK:
		_peer = null
		return false
	_estado = 1
	_t0 = Time.get_ticks_msec()
	return true

# Devolve null enquanto espera; {"ok": bool, "codigo": int, "corpo": PackedByteArray} ao terminar.
func poll(timeout_ms := 3000) -> Variant:
	if _estado == 0:
		return null
	_peer.poll()
	var st := _peer.get_status()
	if st == StreamPeerTCP.STATUS_ERROR or Time.get_ticks_msec() - _t0 > timeout_ms:
		return _fim(false, 0, PackedByteArray())
	if _estado == 1:
		if st == StreamPeerTCP.STATUS_CONNECTED:
			_peer.set_no_delay(true)
			_peer.put_data(_req)
			_estado = 2
		else:
			return null
	var n := _peer.get_available_bytes() if st == StreamPeerTCP.STATUS_CONNECTED else 0
	if n > 0:
		var r := _peer.get_data(n)
		if r[0] == OK:
			_buf.append_array(r[1])
	var txt := _buf.get_string_from_utf8()
	var sep := txt.find("\r\n\r\n")
	if sep >= 0:
		var cab := txt.substr(0, sep)
		var cl := -1
		for linha in cab.split("\r\n"):
			if linha.to_lower().begins_with("content-length:"):
				cl = linha.substr(15).strip_edges().to_int()
		var ini := txt.substr(0, sep + 4).to_utf8_buffer().size()
		var corpo := _buf.slice(ini)
		var codigo := cab.substr(9, 3).to_int()
		if (cl >= 0 and corpo.size() >= cl) or st != StreamPeerTCP.STATUS_CONNECTED:
			return _fim(true, codigo, corpo)
	elif st != StreamPeerTCP.STATUS_CONNECTED:
		return _fim(false, 0, PackedByteArray())
	return null

func _fim(ok: bool, codigo: int, corpo: PackedByteArray) -> Dictionary:
	if _peer != null:
		_peer.disconnect_from_host()
	_peer = null
	_estado = 0
	return {"ok": ok, "codigo": codigo, "corpo": corpo}
