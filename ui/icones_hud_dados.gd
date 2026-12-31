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
##
## Folha nova do Marcelo (438208, 2026-12-30): 48 icones
## pintados grade 6x8 fundo preto recortados com alpha limpo
## sem halo (tools/gerar_atlas_icones_folha.py), atlas
## 768x1024 celula 128 em
## materiais/texturas/icones_folha_atlas.png.b64.txt. Tem
## prioridade sobre a folha antiga nos nomes que cobre
## (vida/energia/moedas/relogio, armas, ferramentas,
## recursos, comida, botoes redondos de acao, lobo/corvo);
## nomes so da antiga (noite, fechar, cancelar, respirar,
## alvo, nivel, foto, loja, direcional) continuam nela.
## Tesoura do item usa o botao redondo (preferencia do
## Marcelo); a tesoura solta fica como "tesoura_solta".
## O relogio da folha (bussola) marca dia/hora.

const COLUNAS := 8
const CELULA := 128
const ORDEM := ["vida", "energia", "moedas", "dia", "noite",
	"espada", "arco", "atirar", "atacar", "escudo", "esquiva",
	"pescar", "respirar", "fechar", "cancelar", "falar", "alvo",
	"nivel", "mochila", "config", "foto", "coletar", "loja",
	"direcional", "direcional_miolo", "agachar", "construir"]

const FOLHA_COLUNAS := 6
const FOLHA_CELULA := 128
const FOLHA_ORDEM := ["espada", "escudo", "arco", "aljava",
	"clava", "machado", "picareta", "picareta_lendaria",
	"machadinha", "pa", "tesoura_solta", "pescar",
	"madeira", "pedra", "carvao", "cobre", "ferro", "ouro",
	"ambar", "la", "couro", "carne", "pao", "maca",
	"fruta", "trigo", "cenoura", "abobora", "balde", "tocha",
	"atacar", "escudo_botao", "esquiva", "interagir",
	"agachar", "construir",
	"mochila", "config", "furtivo", "tosquiar", "cortar",
	"minerar",
	"vida", "energia", "moedas", "relogio", "lobo", "corvo"]
const ALIASES := {"dia": "relogio", "coletar": "interagir",
	"falar": "interagir", "tesoura": "tosquiar",
	"flecha": "aljava"}

static var _atlas: Texture2D
static var _atlas_folha: Texture2D
static var _cache: Dictionary = {}


static func textura() -> Texture2D:
	# Atlas inteiro (auditoria de export). ORDEM[0]
	# tambem vive na folha nova, por isso carrega direto.
	if _atlas == null:
		_atlas = _carregar(
			"res://materiais/texturas/icones_hud_atlas.b64.txt")
	return _atlas


static func textura_folha() -> Texture2D:
	icone(FOLHA_ORDEM[0])
	return _atlas_folha


static func icone(nome: String) -> Texture2D:
	nome = String(ALIASES.get(nome, nome))
	if _cache.has(nome):
		return _cache[nome]
	var indice_folha := FOLHA_ORDEM.find(nome)
	if indice_folha >= 0:
		if _atlas_folha == null:
			_atlas_folha = _carregar(
				"res://materiais/texturas/"
				+ "icones_folha_atlas.png.b64.txt")
			if _atlas_folha == null:
				return null
		var tex_folha := AtlasTexture.new()
		tex_folha.atlas = _atlas_folha
		tex_folha.region = Rect2(
			(indice_folha % FOLHA_COLUNAS) * FOLHA_CELULA,
			(indice_folha / FOLHA_COLUNAS) * FOLHA_CELULA,
			FOLHA_CELULA, FOLHA_CELULA)
		_cache[nome] = tex_folha
		return tex_folha
	var indice := ORDEM.find(nome)
	if indice < 0:
		push_error("icones_hud: nome desconhecido " + nome)
		return null
	if _atlas == null:
		_atlas = _carregar(
			"res://materiais/texturas/icones_hud_atlas.b64.txt")
		if _atlas == null:
			return null
	var tex := AtlasTexture.new()
	tex.atlas = _atlas
	tex.region = Rect2((indice % COLUNAS) * CELULA,
		(indice / COLUNAS) * CELULA, CELULA, CELULA)
	_cache[nome] = tex
	return tex


static func _carregar(caminho: String) -> Texture2D:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		push_error("icones_hud: b64 nao encontrado " + caminho)
		return null
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(
		f.get_as_text().replace("\n", "").replace("\r", "")))
	if erro != OK:
		push_error("icones_hud: atlas falhou %d" % erro)
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
