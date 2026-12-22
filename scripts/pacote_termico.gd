extends RefCounted
## Pacote térmico parcial (2026-12-22, ordem de Marcelo):
## escala 3D adaptativa conservadora, MSAA/sombra por perfil
## e Economia 30 FPS. HUD é CanvasLayer: scaling_3d só
## reduz o render 3D, o texto continua nítido. Nenhum
## sensor é inventado: a adaptação lê tempo de quadro
## sustentado; temperatura real vive na Prova aparelho.

const ESCALAS: Array[float] = [1.0, 0.90, 0.85]
const MSAA_PADRAO := 2  # Viewport.MSAA_4X (project.godot)
const MSAA_REDUZIDO := 1  # Viewport.MSAA_2X
const SOMBRA_PADRAO := 2048
const SOMBRA_REDUZIDA := 1024
const SOMBRA_DIST_PADRAO := 58.0
const SOMBRA_DIST_REDUZIDA := 45.0


static func perfil_para(modelo: String, nucleos: int,
		memoria_mb: float, economia: bool,
		eh_android: bool) -> String:
	if economia:
		return "economia"
	if not eh_android:
		return "padrao"
	var m := modelo.to_lower()
	# S24 mantém o visual aprovado (MSAA 4X, sombra 2048/58).
	if "sm-s921" in m or "sm-s926" in m or "sm-s928" in m \
			or "galaxy s24" in m:
		return "padrao"
	# Fraco: pouca RAM física ou poucos núcleos. Sem dado
	# de memória (0), não rebaixa ninguém por chute.
	if (memoria_mb > 0.0 and memoria_mb < 6144.0) \
			or (nucleos > 0 and nucleos <= 6):
		return "fraco"
	return "padrao"


static func msaa_para(perfil: String) -> int:
	return MSAA_PADRAO if perfil == "padrao" else MSAA_REDUZIDO


static func sombra_para(perfil: String) -> int:
	return SOMBRA_PADRAO if perfil == "padrao" else SOMBRA_REDUZIDA


static func sombra_dist_para(perfil: String) -> float:
	return SOMBRA_DIST_PADRAO if perfil == "padrao" \
		else SOMBRA_DIST_REDUZIDA


static func indice_escala(escala: float) -> int:
	var melhor := 0
	var dist := 9.0
	for i in ESCALAS.size():
		var d := absf(ESCALAS[i] - escala)
		if d < dist:
			dist = d
			melhor = i
	return melhor


static func escala_abaixo(escala: float) -> float:
	return ESCALAS[mini(indice_escala(escala) + 1, ESCALAS.size() - 1)]


static func escala_acima(escala: float) -> float:
	return ESCALAS[maxi(indice_escala(escala) - 1, 0)]


static func quadro_ruim(frame_ms: float, limite_fps: int) -> bool:
	# Sustentado abaixo de ~90% da meta: 60->18,5 ms,
	# 30->37 ms, 120->9,3 ms.
	return frame_ms > (1000.0 / float(maxi(limite_fps, 1))) * 1.11


static func quadro_bom(frame_ms: float, limite_fps: int) -> bool:
	return frame_ms <= (1000.0 / float(maxi(limite_fps, 1))) * 1.02


static func aplicar(viewport: Viewport, sol: DirectionalLight3D,
		perfil: String, escala: float) -> Dictionary:
	if viewport != null:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = escala
		viewport.msaa_3d = msaa_para(perfil) as Viewport.MSAA
	RenderingServer.directional_shadow_atlas_set_size(
		sombra_para(perfil), false)
	if sol != null:
		sol.directional_shadow_max_distance = sombra_dist_para(perfil)
	return estado(viewport, sol, perfil)


static func estado(viewport: Viewport, sol: DirectionalLight3D,
		perfil: String) -> Dictionary:
	return {
		"perfil_termico": perfil,
		"escala_3d": viewport.scaling_3d_scale if viewport != null else 1.0,
		"msaa_3d": int(viewport.msaa_3d) if viewport != null else MSAA_PADRAO,
		"sombra_tamanho": sombra_para(perfil),
		"sombra_distancia_m": sol.directional_shadow_max_distance \
			if sol != null else sombra_dist_para(perfil),
	}
