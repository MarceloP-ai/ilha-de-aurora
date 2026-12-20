extends RefCounted
## Atlas das casas com telhado (8 variantes): 2048x2048,
## celula 512, margem 32, PNG b64 em
## casas_telhado_atlas.b64.txt (texto, para push/CI sem
## binario solto; o preset Android inclui *.b64.txt).

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("casas_telhado: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/casas_telhado_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("casas_telhado: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
