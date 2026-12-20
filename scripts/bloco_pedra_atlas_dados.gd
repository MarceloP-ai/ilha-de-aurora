extends RefCounted
## Atlas dos blocos de pedra (8 variantes): 2304x2304,
## celula 512, margem extrapolada 32, pitch 576, PNG b64 em
## bloco_pedra_atlas.b64.txt (texto, para push/CI sem
## binario solto; parse de GDScript gigante bloquearia o
## loading). SHA256 do atlas PNG: 5239eeedf3a9f163a339e8c573a7a0421e11632f6c83aa263b97cd8d35bf6d8c

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("bloco_pedra: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/bloco_pedra_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("bloco_pedra: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
