extends RefCounted
## Atlas das arvores novas (8 variantes): 2304x2304,
## celula 512, margem extrapolada 32, pitch 576, PNG b64 em
## arvores_novas_atlas.b64.txt (texto, para push/CI sem
## binario solto; parse de GDScript gigante bloquearia o
## loading). SHA256 do atlas PNG:
## af3cd67ddbd94f17ffabd6a03d8a9b2bc82dd66476c11e47e259d0c212531043

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("arvores_novas: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/arvores_novas_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("arvores_novas: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
