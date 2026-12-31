extends SceneTree
## Auditoria dos atlas embutidos em base64 (cerca das
## ruinas, blocos de grama/areia/pedra/agua, arvores novas, muros,
## icones das Configuracoes, casas com telhado).
## Defeito S24 2026-12-19: os ficheiros .b64.txt nao sao
## recursos importados, por isso o export Android com
## include_filter vazio deixava-os fora do PCK e os
## objetos apareciam sem textura no aparelho, embora no
## editor estivessem certos. Esta auditoria falha se o
## filtro sair do preset ou se algum atlas nao decodificar.
## Uso: godot --headless --path . \
##   --script res://tools/auditar_atlas_export.gd

const Cerca := preload("res://scripts/cerca_ruinas_atlas_dados.gd")
const Grama := preload("res://scripts/bloco_grama_atlas_dados.gd")
const Areia := preload("res://scripts/bloco_areia_atlas_dados.gd")
const Pedra := preload("res://scripts/bloco_pedra_atlas_dados.gd")
const Agua := preload("res://scripts/bloco_agua_atlas_dados.gd")
const Arvores := preload("res://scripts/arvores_novas_atlas_dados.gd")
const Muros := preload("res://scripts/muros_atlas_dados.gd")
const IconesConfig := preload("res://ui/icones_configuracoes_dados.gd")
const Casas := preload("res://scripts/casas_telhado_atlas_dados.gd")
const BannerLocal := preload("res://ui/banner_local_dados.gd")
const IconesHud := preload("res://ui/icones_hud_dados.gd")

var _checks := 0
var _erros := 0


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _init() -> void:
	var preset := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	_ok(preset.contains("include_filter=\"*.b64.txt\""),
		"preset Android inclui *.b64.txt no export")
	var casos := [
		["cerca_ruinas", Cerca, 1152, 576],
		["bloco_grama", Grama, 2304, 2304],
		["bloco_areia", Areia, 2304, 2304],
		["bloco_pedra", Pedra, 2304, 2304],
		["bloco_agua", Agua, 2304, 2304],
		["arvores_novas", Arvores, 2304, 2304],
		["muros", Muros, 2304, 2304],
		["icones_configuracoes", IconesConfig, 768, 384],
		["casas_telhado", Casas, 2048, 2048],
		["banner_local", BannerLocal, 760, 225,
			"res://materiais/texturas/banner_local.b64.txt"],
		["icones_hud", IconesHud, 1024, 512],
	]
	for caso in casos:
		var nome := String(caso[0])
		var caminho := String(caso[4]) if caso.size() > 4 \
			else "res://materiais/texturas/%s_atlas.b64.txt" % nome
		_ok(FileAccess.file_exists(caminho),
			"%s: ficheiro b64 existe" % nome)
		var tex: Texture2D = caso[1].textura()
		_ok(tex != null
			and tex.get_width() == int(caso[2])
			and tex.get_height() == int(caso[3]),
			"%s: atlas decodifica %dx%d" % [nome,
				tex.get_width() if tex != null else -1,
				tex.get_height() if tex != null else -1])
	# Vestuario (2026-12-31): atlas da folha 438659.
	const Vestuario := preload("res://scripts/vestuario.gd")
	_ok(FileAccess.file_exists(
		"res://materiais/texturas/icones_vestuario_atlas.png.b64.txt"),
		"icones_vestuario: ficheiro b64 existe")
	var icone_vest := Vestuario.icone("aco_ombros")
	_ok(icone_vest != null
		and icone_vest.get_width() == 128,
		"icones_vestuario: icone decodifica 128")
	# Fontes de época: recursos importados entram no export
	# (all_resources); licença OFL acompanha no repositório.
	const FontesLume := preload("res://ui/fontes_lume.gd")
	for fonte in [FontesLume.titulo(), FontesLume.texto(),
			FontesLume.texto_negrito()]:
		_ok(fonte != null and fonte.has_char(0xE7)
			and fonte.has_char(0xE3),
			"fonte embutida b64 decodifica com ç/ã")
	_ok(FileAccess.file_exists("res://ui/fontes/OFL.txt"),
		"licença OFL das fontes presente")
	print("AUDITORIA ATLAS EXPORT: %d verificacoes, %d erros"
		% [_checks, _erros])
	quit(1 if _erros > 0 else 0)
