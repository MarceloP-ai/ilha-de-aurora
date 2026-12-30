extends RefCounted
## Icones limpos do HUD (folha enviada pelo Marcelo,
## lume_hud_png_3_ttri.zip, aplicados 2026-12-24): recortados
## com fundo removido, atlas 1024x512 grade 8x4 celula 128 px,
## guardado como PNG base64 em
## materiais/texturas/icones_hud_atlas.b64.txt (entra no export
## Android pelo include_filter="*.b64.txt"). Atacar (espada +
## arcos de golpe) e Cancelar (seta de voltar) sao derivados
## para nao confundir com Espada (troca de arma) e Fechar (X).
## Direcional do joystick separado em base + miolo movel.
## Agachar (figura agachada + divisas p/ baixo) e Construir
## (casa em obra + martelo) dedicados desde 2026-12-30
## (itens HUD 1-3), desenho proprio em codigo na mesma
## familia, celulas livres da grade 8x4; antes reutilizavam
## esquiva/coletar.
## Gerador: tools/gerar_atlas_icones_hud.py.

const COLUNAS := 8
const CELULA := 128
const ORDEM := ["vida", "energia", "moedas", "dia", "noite",
	"espada", "arco", "atirar", "atacar", "escudo", "esquiva",
	"pescar", "respirar", "fechar", "cancelar", "falar", "alvo",
	"nivel", "mochila", "config", "foto", "coletar", "loja",
	"direcional", "direcional_miolo", "agachar", "construir"]

static var _atlas: Texture2D
static var _cache: Dictionary = {}


static func textura() -> Texture2D:
	# Atlas inteiro (auditoria de export).
	icone(ORDEM[0])
	return _atlas


static func icone(nome: String) -> Texture2D:
	if _cache.has(nome):
		return _cache[nome]
	var indice := ORDEM.find(nome)
	if indice < 0:
		push_error("icones_hud: nome desconhecido " + nome)
		return null
	if _atlas == null:
		var img := Image.new()
		var erro := img.load_png_from_buffer(
			Marshalls.base64_to_raw(_b64()))
		if erro != OK:
			push_error("icones_hud: atlas falhou %d" % erro)
			return null
		img.generate_mipmaps()
		_atlas = ImageTexture.create_from_image(img)
	var tex := AtlasTexture.new()
	tex.atlas = _atlas
	tex.region = Rect2((indice % COLUNAS) * CELULA,
		(indice / COLUNAS) * CELULA, CELULA, CELULA)
	_cache[nome] = tex
	return tex


static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/icones_hud_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("icones_hud: b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
