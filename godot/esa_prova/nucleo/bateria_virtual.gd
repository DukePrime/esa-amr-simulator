class_name BateriaVirtual
extends RefCounted
# Bateria virtual (BMS CAN transparente, -KF001.72), SIMULADA: monta os bytes que o PLC leria e interpreta os que o PLC escreveria.
# Escala e unidade: docs/08-dados-energia-plc.md (comentarios do bloco de conversao da copia, so leitura).
# HIPOTESE: os 80 bytes da struct utdBattery - CanInput ocupam %IB4000..%IB4079 na ordem da struct; %IB3999 e %QB3999 sao o byte
# de status/controle do modulo (conteudo nao identificado). Saidas %QB4000..4007 (udtBattery - CanOutput): 8 bytes sem funcao nomeada.
# NAO VALIDADO: tensao por celula, 16 celulas e resistencia interna sao decisao do ESA; nao descrevem a bateria real.

const N_ENTRADA := 80
const N_SAIDA := 8
const CELULAS := 16                      # decisao do ESA (hipotese): 48 V LiFePO4
# deslocamento na struct de entrada (endereco = 4000 + deslocamento)
const O_TENSAO := 0
const O_CORRENTE := 2
const O_SOC := 4
const O_LIFE := 6
const O_POTENCIA := 8
const O_ENERGIA := 10
const O_TEMP_MOS := 12
const O_TEMP_PLACA := 13
const O_TEMP_AQUEC := 14
const O_CELULA_MAX := 16
const O_CELULA_MIN := 19
const O_CELULA_DIF := 22
const O_TEMP_MAX := 24
const O_TEMP_MIN := 26
const O_TEMP_DIF := 28
const O_MOS := 32                         # 5 bytes: carga, descarga, pre-carga, aquecimento, ventilador
const O_ESTADO := 40
const O_CARREGADOR := 41
const O_CARGA := 42
const O_NCELULAS := 48
const O_NNTC := 49
const O_CAP_RESTANTE := 50
const O_CICLOS := 54
const O_FALHAS := 56                      # 8 bytes de falha (bits: nivel 1 / nivel 2 por tipo; bit exato nao identificado)
const CATEGORIAS := ["tensao", "temperatura", "corrente_soc", "diferencial", "mos", "sistema", "protecao", "balanceamento"]

var soc := 80.0                  # %
var corrente := 0.0              # A, positivo = descarga
var temp_c := 25.0
var carregador := false
var carga := false
var ciclos := 120
var vida := 100
var cap_total_ah := 105.0        # lista de pecas: 105 Ah (docs/08)
var falhas := {}                 # categoria -> valor do byte (0 = ok)
var status_modulo := 0           # %IB3999: nao identificado, fica 0
var saida_bruta := PackedByteArray()   # %QB4000..4007 como o PLC escreveu

func _init() -> void:
	saida_bruta.resize(N_SAIDA)
	for c in CATEGORIAS:
		falhas[c] = 0

func tensao_celula_mv() -> float:
	# curva simplificada (nao validada): 3.00 V a 0 %, 3.20 V no plato, 3.45 V a 100 %
	return lerpf(3000.0, 3450.0, clampf(soc / 100.0, 0.0, 1.0)) if soc < 20.0 or soc > 90.0 else lerpf(3150.0, 3350.0, (soc - 20.0) / 70.0)

func tensao() -> float:
	return tensao_celula_mv() * CELULAS / 1000.0

func estado_bat() -> int:
	return 1 if corrente < -0.5 else (2 if corrente > 0.5 else 0)

func definir_falha(categoria: String, valor: int) -> void:
	falhas[categoria] = valor & 0xFF

func _w16(b: PackedByteArray, o: int, v: int) -> void:
	v = clampi(v, 0, 65535)
	b[o] = v >> 8
	b[o + 1] = v & 0xFF

func _w32(b: PackedByteArray, o: int, v: int) -> void:
	v = maxi(v, 0)
	b[o] = (v >> 24) & 0xFF
	b[o + 1] = (v >> 16) & 0xFF
	b[o + 2] = (v >> 8) & 0xFF
	b[o + 3] = v & 0xFF

# Retorna 81 bytes: [0] = %IB3999, [1..80] = %IB4000..%IB4079.
func montar_entradas() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(N_ENTRADA)
	var cel := tensao_celula_mv()
	_w16(b, O_TENSAO, roundi(tensao() * 10.0))
	_w16(b, O_CORRENTE, roundi(corrente * 10.0 + 30000.0))
	_w16(b, O_SOC, roundi(soc * 10.0))
	b[O_LIFE] = vida
	_w16(b, O_POTENCIA, roundi(tensao() * corrente))
	_w16(b, O_ENERGIA, 0)
	var t := clampi(roundi(temp_c + 40.0), 0, 255)
	b[O_TEMP_MOS] = t
	b[O_TEMP_PLACA] = t
	b[O_TEMP_AQUEC] = t
	_w16(b, O_CELULA_MAX, roundi(cel + 5.0))
	b[O_CELULA_MAX + 2] = 1
	_w16(b, O_CELULA_MIN, roundi(cel - 5.0))
	b[O_CELULA_MIN + 2] = CELULAS
	_w16(b, O_CELULA_DIF, 10)
	b[O_TEMP_MAX] = t
	b[O_TEMP_MAX + 1] = 1
	b[O_TEMP_MIN] = t
	b[O_TEMP_MIN + 1] = 2
	b[O_TEMP_DIF] = 0
	b[O_ESTADO] = estado_bat()
	b[O_CARREGADOR] = 1 if carregador else 0
	b[O_CARGA] = 1 if carga else 0
	b[O_NCELULAS] = CELULAS
	b[O_NNTC] = 4
	_w32(b, O_CAP_RESTANTE, roundi(cap_total_ah * 1000.0 * soc / 100.0))
	_w16(b, O_CICLOS, ciclos)
	for i in CATEGORIAS.size():
		b[O_FALHAS + i] = int(falhas[CATEGORIAS[i]])
	var saida := PackedByteArray()
	saida.resize(N_ENTRADA + 1)
	saida[0] = status_modulo
	for i in N_ENTRADA:
		saida[i + 1] = b[i]
	return saida

# Interpretacao inversa (o que o PLC faria com os bytes), com a mesma escala.
static func decodificar(entradas: PackedByteArray) -> Dictionary:
	var b := entradas.slice(1)
	var r16 := func(o: int) -> int: return (b[o] << 8) | b[o + 1]
	var falha := false
	for i in 8:
		if b[O_FALHAS + i] != 0:
			falha = true
	return {
		"tensao_v": r16.call(O_TENSAO) / 10.0,
		"corrente_a": (r16.call(O_CORRENTE) - 30000) / 10.0,
		"soc_pct": r16.call(O_SOC) / 10.0,
		"temp_c": b[O_TEMP_MAX] - 40,
		"estado": b[O_ESTADO],
		"carregador": b[O_CARREGADOR] == 1,
		"carga": b[O_CARGA] == 1,
		"celula_max_mv": r16.call(O_CELULA_MAX),
		"celula_min_mv": r16.call(O_CELULA_MIN),
		"cap_restante_mah": (b[O_CAP_RESTANTE] << 24) | (b[O_CAP_RESTANTE + 1] << 16) | (b[O_CAP_RESTANTE + 2] << 8) | b[O_CAP_RESTANTE + 3],
		"ha_falha": falha,
	}

# O PLC escreve 8 bytes em %QB4000..4007; a funcao deles nao esta nomeada (NONE..NONE7): so guardamos.
func interpretar_saidas(qb: PackedByteArray) -> void:
	saida_bruta = qb.slice(0, N_SAIDA)

func estado_texto() -> String:
	return ["repouso", "carregando", "descarregando"][estado_bat()]

func falha_ativa() -> bool:
	for c in CATEGORIAS:
		if int(falhas[c]) != 0:
			return true
	return false
