extends RefCounted
## Fontes de época do LUME (escolha do Marcelo, 2026-12-23):
## MedievalSharp nas placas de locais, banner, títulos e logo;
## Alegreya Medium/Bold em diálogo, botões e HUD (leitura no
## celular). Subsets pt-BR (acentos incluídos) embutidos em
## base64 em materiais/texturas/fonte_*.b64.txt (mesmo padrão
## dos atlas: entram no APK pelo include_filter="*.b64.txt" e
## no snapshot UTF-8 do GitHub); licença SIL OFL 1.1 em
## ui/fontes/OFL.txt. Símbolos fora do subset (✕, ⚔, 🎣, ◉,
## ☀…) caem no fallback da fonte padrão do Godot.

static var _titulo: FontFile
static var _texto: FontFile
static var _texto_negrito: FontFile


static func _carregar(caminho_b64: String) -> FontFile:
	var texto_b64 := FileAccess.get_file_as_string(caminho_b64)
	if texto_b64.is_empty():
		push_error("fonte embutida ausente: " + caminho_b64)
		return null
	var fonte := FontFile.new()
	fonte.data = Marshalls.base64_to_raw(
		texto_b64.replace("\n", "").replace("\r", ""))
	var padrao := ThemeDB.fallback_font
	if padrao != null:
		fonte.fallbacks = [padrao]
	return fonte


static func titulo() -> FontFile:
	if _titulo == null:
		_titulo = _carregar(
			"res://materiais/texturas/fonte_medievalsharp.b64.txt")
	return _titulo


static func texto() -> FontFile:
	if _texto == null:
		_texto = _carregar(
			"res://materiais/texturas/fonte_alegreya_medium.b64.txt")
	return _texto


static func texto_negrito() -> FontFile:
	if _texto_negrito == null:
		_texto_negrito = _carregar(
			"res://materiais/texturas/fonte_alegreya_bold.b64.txt")
	return _texto_negrito
