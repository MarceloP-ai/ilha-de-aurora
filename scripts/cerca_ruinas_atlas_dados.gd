extends RefCounted
## Atlas da cerca viva B: folha ZIP v2 do Marcelo
## (folha_texturas_cerca_viva_2_dmw9.zip), destinos
## topo/frente/extremidade/interior/roseta/fibra, atlas
## 2304x1152 margem 32 pitch 576, em JPEG 1152x576 q84 em
## cerca_ruinas_atlas.b64.txt (texto, para push/CI
## sem binario solto; parse de GDScript gigante
## bloqueava o loading). SHA256 do atlas PNG de origem: 9f44a9dc84ad3ffb5fdeef9522c60dcbca33ca4088ece6ca524be591b2988fc1

static var _tex: Texture2D

static func textura() -> Texture2D:
	if _tex != null:
		return _tex
	var img := Image.new()
	var erro := img.load_jpg_from_buffer(Marshalls.base64_to_raw(_b64()))
	if erro != OK:
		push_error("cerca_ruinas: atlas embutido falhou %d" % erro)
		return null
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

static func _b64() -> String:
	var f := FileAccess.open(
		"res://materiais/texturas/cerca_ruinas_atlas.b64.txt",
		FileAccess.READ)
	if f == null:
		push_error("cerca_ruinas: atlas b64 nao encontrado")
		return ""
	return f.get_as_text().replace("\n", "").replace("\r", "")
