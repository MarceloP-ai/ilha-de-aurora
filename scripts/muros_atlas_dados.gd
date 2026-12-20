extends RefCounted
## Atlas dos muros (8 variantes x 5 pecas): 2304x2304,
## celula 512, margem extrapolada 32, pitch 576, PNG b64 em
## muros_atlas.b64.txt (texto, para push/CI sem binario
## solto; parse de GDScript gigante bloquearia o loading).
## SHA256 do atlas PNG:
## 96f3c2077518cdf6dea216eae89fa592e5684de6f3fd9d2f06db6dd3747863c3

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_png_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("muros: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/muros_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("muros: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
