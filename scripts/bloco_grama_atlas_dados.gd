extends RefCounted
## Atlas do bloco de grama florido: 2304x1152, celula 512,
## margem extrapolada 32, pitch 576, em PNG base64 em
## bloco_grama_atlas.b64.txt (texto, para push/CI sem
## binario solto; parse de GDScript gigante bloquearia o
## loading). SHA256 do atlas PNG: d687643637f4e2bf08976cf2fd1c9d274614ab522d7ca4a255d080e8298368d9

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("bloco_grama: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/bloco_grama_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("bloco_grama: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
