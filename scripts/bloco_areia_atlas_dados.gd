extends RefCounted
## Atlas dos blocos de areia (8 variantes): 2304x2304,
## celula 512, margem extrapolada 32, pitch 576, PNG b64 em
## bloco_areia_atlas.b64.txt (texto, para push/CI sem
## binario solto; parse de GDScript gigante bloquearia o
## loading). SHA256 do atlas PNG: 5f46bed6bfeaff9a5301ee0bd7678537cb0c6ee8629f09a4b344cfa67dab4c87

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("bloco_areia: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/bloco_areia_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("bloco_areia: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
