extends SceneTree
## Cozer as texturas v2 (tools/pintar_texturas_novas.gd) em PNGs para
## res://materiais/texturas/ — a aplicação em produção da prévia.
## Uso headless: godot --path . --headless -s res://tools/cozer_texturas_novas.gd
## Faz backup dos PNGs antigos em /tmp/texturas-v1-backup/ antes de
## substituir. Gera 11 PNGs (5 albedos + 3 normais + 3 roughness):
## grama_escura e areia_clara partilham nrm/rgh com grama e areia
## (decisão do Item 2, registada nos .tres); tex_rocha.png é NOVO —
## a v1 não tinha albedo de rocha (material_rocha.tres só tinha
## normal + roughness) e o .tres ganha agora o albedo_texture.
## Depois de correr: importar no editor (gera o .import do
## tex_rocha.png) e verificar os MD5s.

const Pintor := preload("res://tools/pintar_texturas_novas.gd")
const SAIDA := "res://materiais/texturas/"
const BACKUP := "/tmp/texturas-v2-backup/"

# [nome do material, albedo, normal, roughness] — "" = partilhado/não gerar.
# v3 (2026-12-13): blocos das folhas de referência do Marcelo.
# Terreno em atlas 512x256 (topo|lado) nos mesmos nomes de
# ficheiro; novos só tex_madeira e tex_madeira_danificada.
const PLANOS := [
	["pedra_bloco", "tex_rocha.png", "nrm_rocha.png", "rgh_rocha.png"],
	["grama_bloco", "tex_grama.png", "nrm_grama.png", "rgh_grama.png"],
	["grama_escura_bloco", "tex_grama_escura.png", "", ""],
	["areia_bloco", "tex_areia.png", "nrm_areia.png", "rgh_areia.png"],
	["areia_clara_bloco", "tex_areia_clara.png", "", ""],
	["madeira_tabuas", "tex_madeira.png", "nrm_madeira.png", "rgh_madeira.png"],
	["madeira_danificada", "tex_madeira_danificada.png", "", ""],
]

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(BACKUP)
	var t0 := Time.get_ticks_msec()
	for plano in PLANOS:
		var nome: String = plano[0]
		var conjunto: Array = Pintor.material_set_v3(nome)
		if conjunto.is_empty():
			push_error("cozer_texturas_novas: material desconhecido " + nome)
			quit(1)
			return
		var ficheiros: Array = [plano[1], plano[2], plano[3]]
		for i in range(3):
			var ficheiro: String = ficheiros[i]
			if ficheiro == "":
				continue
			var destino: String = SAIDA + ficheiro
			if FileAccess.file_exists(destino):
				var err_b := DirAccess.copy_absolute(destino, BACKUP + ficheiro)
				if err_b != OK:
					push_error("cozer_texturas_novas: backup falhou " + ficheiro)
			var img: Image = conjunto[i]
			var err := img.save_png(destino)
			print("cozer_texturas_novas: ", ficheiro, " ", img.get_width(), "x", img.get_height(), " err=", err)
	print("cozer_texturas_novas: PNGs v3 em ", Time.get_ticks_msec() - t0, " ms")
	quit()
