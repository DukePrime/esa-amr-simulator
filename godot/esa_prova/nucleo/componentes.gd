class_name Componentes
extends RefCounted
# Fichas dos componentes (dados/componentes.json), copiadas SO da matriz de rastreabilidade (docs/07-matriz-rastreabilidade.md).
# Cada campo traz valor, status (confirmado, informado, hipotese, decisao, nao_validado, nao_identificado) e origem.

const CAMINHO := "res://dados/componentes.json"
const STATUS := ["confirmado", "informado", "hipotese", "decisao", "nao_validado", "nao_identificado"]
# classe da peca no 3D -> id por modulo (0 = dianteiro, 1 = traseiro)
const IDS := {
	"tracao": ["TL1_MOTOR_TRACAO", "TL3_MOTOR_TRACAO"],
	"direcao": ["TL2_MOTOR_DIRECAO", "TL4_MOTOR_DIRECAO"],
	"encoder": ["BS1_ENCODER_DIRECAO_FRENTE", "BS4_ENCODER_DIRECAO_TRAS"],
	"fc": ["BG1_BG2_FIM_CURSO_FRENTE", "BG3_BG4_FIM_CURSO_TRAS"],
	"roda": ["RODA_FRENTE", "RODA_TRAS"],
}

static func carregar() -> Dictionary:
	if not FileAccess.file_exists(CAMINHO):
		return {}
	var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	return r if r is Dictionary else {}

static func por_id(db: Dictionary, id: String) -> Dictionary:
	for c in db.get("componentes", []):
		if (c as Dictionary).get("id", "") == id:
			return c
	return {}

static func id_de(classe: String, modulo: int) -> String:
	if not IDS.has(classe) or modulo < 0 or modulo > 1:
		return ""
	return IDS[classe][modulo]
