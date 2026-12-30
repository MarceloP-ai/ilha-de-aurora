extends RefCounted
## Câmera ortográfica por contexto (ordem do Marcelo,
## 2026-12-30): zonas abertas mantêm o size de produção
## 15,2 m; interiores (casa construída, catedral, taberna,
## forja) e a arena do Boss Minerador aproximam devagar
## para ~10–12 m, com easing exponencial (ease-out) e sem
## corte. Ao sair, o mesmo passo restaura 15,2 m.
##
## Módulo separável e puro (padrão corvo_pet/ovelhas): só
## guarda a tabela contexto -> size e o passo da transição.
## Quem decide o contexto é cada zona, com a deteção que já
## tinha (cat/tab/fer_dentro no vilarejo, dentro_de_casa na
## fazenda, histerese do portão na mina); HUD, combate,
## joystick e save v4 não são tocados. Custo Mobile: uma
## exp() por frame na zona ativa, sem nós nem alocações.
##
## Modo foto / zoom do jogador: este módulo nunca é chamado
## com o modo foto ativo (vilarejo pausa a árvore e guarda
## explicitamente) nem no modo construção da fazenda (pinça
## 11–30 m manda); ao sair da construção o size volta por
## este passo, sem salto.
##
## Cemitério: é prévia futura separada
## (~/workspace/godot/cemiterio-misterio/), NÃO integrada.
## O contexto fica só registado em CONTEXTOS_FUTUROS com um
## valor provisório a confirmar pelo Marcelo na integração;
## tamanho_alvo() ignora-o até lá (devolve o aberto), para
## nenhuma zona inventada nascer deste registo.

# Size de produção das zonas abertas (vilarejo, floresta,
# lote da fazenda, salão/puzzle da mina).
const TAMANHO_ABERTO := 15.2

# Contextos ativos -> size alvo (m). Interiores menores
# aproximam mais; catedral (nave larga) e arena (combate,
# investida do boss) ficam no topo da faixa aprovada.
const TAMANHOS := {
	"aberto": 15.2,
	"catedral": 11.6,
	"catedral_galeria": 11.2,
	"catedral_cripta": 10.6,
	"taberna": 11.0,
	"taberna_superior": 10.8,
	"taberna_adega": 10.4,
	"forja": 10.8,
	"forja_superior": 10.4,
	"casa_construida": 10.8,
	"arena_mina": 11.4,
}

# Registado/preparado, ainda sem zona: não entra em
# TAMANHOS nem em tamanho_alvo() até o Marcelo aprovar a
# integração do cemitério e confirmar o valor.
const CONTEXTOS_FUTUROS := {"cemiterio": 12.0}

# Taxa do ease-out exponencial (1/s): 90% do caminho em
# ~1,7 s e assentamento <0,01 m em ~4,5 s — aproximação
# suave e lenta, independente do framerate. Com "reduzir
# movimento" (acessibilidade) a transição encurta para não
# prolongar o movimento, mas continua sem corte.
const TAXA := 1.35
const TAXA_REDUZIR_MOVIMENTO := 5.0
# Regresso de um zoom muito afastado do jogador (sair do
# modo construção a 23–30 m) acelera para não arrastar;
# os contextos interiores diferem no máximo 4,8 m do
# aberto e nunca disparam este ramo.
const DISTANCIA_REGRESSO_RAPIDO := 6.0
const FATOR_REGRESSO_RAPIDO := 2.2
# Teto do delta por passo: um hitch de frame não vira salto.
const DELTA_MAX := 0.1
# Abaixo disto assenta no alvo exato (15,2 exato ao sair).
const EPSILON := 0.01


## Size alvo de um contexto ativo; desconhecido/futuro cai
## no aberto (nunca aproxima sem zona real por trás).
static func tamanho_alvo(contexto: String) -> float:
	return float(TAMANHOS.get(contexto, TAMANHO_ABERTO))


## Um passo da transição: ease-out exponencial de `atual`
## para `alvo`. delta <= 0 não mexe (capturas/auditorias e
## modo foto congelam o size). Monótono, sem overshoot e
## retargetável a meio (entrar/sair rápido só inverte o
## sentido a partir do size corrente).
static func passo(atual: float, alvo: float, delta: float,
		reduzir_movimento := false) -> float:
	if delta <= 0.0 or atual == alvo:
		return atual
	var taxa := TAXA_REDUZIR_MOVIMENTO if reduzir_movimento \
		else TAXA
	if absf(atual - alvo) > DISTANCIA_REGRESSO_RAPIDO:
		taxa *= FATOR_REGRESSO_RAPIDO
	var k := 1.0 - exp(-taxa * minf(delta, DELTA_MAX))
	var novo := lerpf(atual, alvo, k)
	if absf(novo - alvo) < EPSILON:
		return alvo
	return novo


## Medição determinística da transição a 60 fps para as
## auditorias --camera-contexto: tempo até 90% do caminho,
## maior salto num frame (prova de "sem corte"), monotonia
## e size final assentado.
static func medir_transicao(de: float, para: float,
		reduzir_movimento := false) -> Dictionary:
	var atual := de
	var t := 0.0
	var t90 := -1.0
	var max_passo := 0.0
	var monotono := true
	var sentido := signf(para - de)
	while atual != para and t < 8.0:
		var antes := atual
		atual = passo(atual, para, 1.0 / 60.0,
			reduzir_movimento)
		t += 1.0 / 60.0
		max_passo = maxf(max_passo, absf(atual - antes))
		if sentido != 0.0 \
				and signf(atual - antes) != sentido:
			monotono = false
		if t90 < 0.0 and absf(atual - de) \
				>= 0.9 * absf(para - de):
			t90 = t
	return {"t90": t90, "t_total": t, "max_passo": max_passo,
		"monotono": monotono, "final": atual}
