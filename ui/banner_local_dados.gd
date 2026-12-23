extends RefCounted
## Banner de locais nomeados (arte enviada pelo Marcelo,
## 2026-12-23): placa de madeira com fita central, recortada
## com alfa e quantizada para 760x225. Guardada como PNG em
## base64 texto em materiais/texturas/banner_local.b64.txt
## (push/CI sem binário solto; entra no export Android pelo
## include_filter="*.b64.txt", ver auditar_atlas_export.gd).
## O PNG original vinha sem transparência e com margem
## branca grande; não usar direto.

static var _tex: Texture2D


static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("banner_local: arte falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex


static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/banner_local.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("banner_local: b64 não encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
