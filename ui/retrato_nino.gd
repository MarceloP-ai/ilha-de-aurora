extends Control
class_name RetratoNino
## Retrato circular do Nino, desenhado com CÍRCULOS (não com
## retângulos): o retrato anterior era feito com os ColorRects do
## ThemedButtons._draw_icon("retrato") — cabeça quadrada, cabelo
## em retângulos, olhos em quadradinhos — e no telemóvel lia-se
## como uma cara quadrada de robô/Minecraft dentro do círculo,
## pequena e perdida no meio do painel escuro. Aqui a cabeça é
## um círculo de pele, o cabelo é um círculo escuro por trás com
## a pele por cima (fica só a franja redonda em cima e as
## madeixas laterais), os olhos são círculos, o sorriso é um
## arco e as bochechas são círculos suaves — o mesmo traço
## redondo do diorama de brinquedo do jogo. Preenche quase todo
## o painel (60 px num painel de 64 px).

const COL_SKIN := Color(0.93, 0.78, 0.62)
const COL_HAIR := Color(0.20, 0.14, 0.10)
const COL_DARK := Color(0.12, 0.10, 0.08)
const COL_SMILE := Color(0.55, 0.25, 0.20)
const COL_CHEEK := Color(0.95, 0.62, 0.52, 0.55)
const COL_SHIRT := Color(0.16, 0.55, 0.62)


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	# Sombra de contraste por trás de todo o retrato (círculo
	# escuro ligeiramente deslocado para baixo): separa a cabeça
	# do painel escuro e dá profundidade ao círculo — o mesmo
	# tratamento de sombra dos ícones dos botões.
	draw_circle(c + Vector2(0, r * 0.05), r * 0.98, Color(0.08, 0.05, 0.03, 0.55))
	# Camisa (turquesa) só a aparecer em baixo, como gola.
	draw_circle(Vector2(c.x, size.y + r * 0.55), r * 0.62, COL_SHIRT)
	# Cabelo: círculo escuro por trás, mais acima que o rosto.
	draw_circle(c + Vector2(0, -r * 0.28), r * 0.96, COL_HAIR)
	# Rosto: círculo de pele por cima — só fica a franja redonda
	# do cabelo em cima e as madeixas laterais.
	draw_circle(c + Vector2(0, r * 0.08), r * 0.88, COL_SKIN)
	draw_circle(c + Vector2(-r * 0.72, -r * 0.05), r * 0.28, COL_HAIR)
	draw_circle(c + Vector2(r * 0.72, -r * 0.05), r * 0.28, COL_HAIR)
	# Sobrancelhas (traços curtos, a acompanhar a franja).
	draw_line(c + Vector2(-r * 0.48, -r * 0.18), c + Vector2(-r * 0.20, -r * 0.22), COL_HAIR, r * 0.07)
	draw_line(c + Vector2(r * 0.20, -r * 0.22), c + Vector2(r * 0.48, -r * 0.18), COL_HAIR, r * 0.07)
	# Olhos (círculos, não quadrados).
	draw_circle(c + Vector2(-r * 0.34, r * 0.02), r * 0.09, COL_DARK)
	draw_circle(c + Vector2(r * 0.34, r * 0.02), r * 0.09, COL_DARK)
	# Nariz (pontinho) e bochechas suaves.
	draw_circle(c + Vector2(0, r * 0.22), r * 0.06, Color(0.82, 0.65, 0.48))
	draw_circle(c + Vector2(-r * 0.58, r * 0.32), r * 0.13, COL_CHEEK)
	draw_circle(c + Vector2(r * 0.58, r * 0.32), r * 0.13, COL_CHEEK)
	# Sorriso: arco, não retângulo.
	draw_arc(c + Vector2(0, r * 0.28), r * 0.34, PI * 0.15, PI * 0.85, 16, COL_SMILE, r * 0.08)
	# Realce luminoso no topo/esquerda do rosto (luz de cima):
	# um arco claro e fino sobre a franja, como nos ícones.
	draw_arc(c + Vector2(0, r * 0.08), r * 0.80, PI * 1.05, PI * 1.45, 12, Color(1.0, 0.96, 0.85, 0.30), r * 0.07)
