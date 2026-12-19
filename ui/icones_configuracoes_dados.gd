extends RefCounted
## Icones das Configuracoes V2 fornecidos pelo Marcelo
## (2026-12-19): atlas 768x384, 6x3 celulas de 128, PNG b64 em
## materiais/texturas/icones_configuracoes_atlas.b64.txt
## (texto, para push/CI sem binario solto e para entrar no
## export Android pelo include_filter="*.b64.txt").
## Gerador: tools/gerar_atlas_icones_configuracoes.py.
## Os dois extras vinham com o nome trocado em relacao ao
## desenho; o destino segue o desenho (etiqueta+linhas =
## icones_texto, arco = movimento).

const ORDEM := [
	"som", "fps", "limite", "gotas", "hud", "progresso",
	"prova", "reiniciar", "continuar", "guardar", "exportar",
	"texto", "contraste", "chuva", "vibracao", "coleta",
	"icones_texto", "movimento",
]
const CELULA := 128
const COLUNAS := 6

static var _tex: Texture2D
static var _regioes: Dictionary = {}


static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("icones_configuracoes: atlas falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex


static func icone(nome: String) -> Texture2D:
	# Regiao do atlas para o destino; null se desconhecido ou
	# se o atlas nao carregou (o painel nunca fica sem rotulo:
	# o texto da linha continua sempre visivel).
	if _regioes.has(nome):
		return _regioes[nome] as Texture2D
	var indice := ORDEM.find(nome)
	var base := textura()
	if indice < 0 or base == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = base
	at.region = Rect2(
		float(indice % COLUNAS * CELULA),
		float(indice / COLUNAS * CELULA),
		float(CELULA), float(CELULA))
	_regioes[nome] = at
	return at


static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/icones_configuracoes_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("icones_configuracoes: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
