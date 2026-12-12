# Pernas do Nino na pose deitado — correção

Screenshot do S24 (2026-12-12, intro a 111 FPS): Nino deitado na
relva, tronco/braços/cabeça visíveis, pernas invisíveis.
Pergunta do Marcelo: "Onde estão as pernas do personagem?"

## Causa (medida, sonda `auditar_pernas_deitado.gd`)

Sinal trocado na rotação das pernas. O tronco deita com
`rotation.x = -LIE_ROT` (cabeça para -Z local), mas as pernas
rodavam `+LIE_ROT`: o vetor "para baixo" da perna (0,-1,0)
rodado +83° aponta para -Z — o mesmo lado da cabeça. As pernas
ficavam dobradas por baixo do tronco, escondidas e a atravessar
o chão.

Antes (intro, unidades locais do Nino):
- pés em z = -0,464; cabeça em z = -0,893 (mesmo lado)
- fundo das pernas a y = 0,881 (12 cm abaixo do topo do chão)
- na cama: pés em x = -0,083 (lado do travesseiro), fundo a
  y = 1,131 (abaixo do topo da cama, 1,22)
- excesso tronco/pernas = 0,000 — a métrica antiga mede o
  pivô do quadril, não a direção das pernas; por isso a
  auditoria do levantar não apanhou isto.

## Correção (`scripts/nino.gd`)

- Pernas com o mesmo sinal do tronco: `-LIE_LEG_ROT` (1,52 rad,
  ~87°, quase planas); pés para +Z local, oposto à cabeça.
- `LIE_HIP_Y` 0,17 → 0,19: fundo das pernas a +0,004 local e
  do tronco a -0,006 — ambos a descansar sem atravessar.
- Quadril segue o arco das pernas ao deitar/levantar
  (`_quadril_para_pernas`): pés plantados, sem atravessar o
  chão a meio do levantar (antes fundo mínimo y = 0,772).
- `SLEEP_Y` 1,25 → 1,23: tronco a descansar sobre a cama
  (topo 1,22), cabeça no travesseiro, pés para a ponta.

## Depois (medido)

- Intro: pés em z local +0,470, cabeça -0,893, fundo das
  pernas y = 1,005, tronco y = 1,010, excesso 0,000.
- Levantar: excesso máximo 0,000; fundo mínimo das pernas
  y = 0,981 (canto do sapato, ~2 cm — sem atravessar visível).
- Dormir: cabeça em x = -0,641 (travesseiro), pés em
  x = +1,132 (ponta da cama), fundo das pernas y = 1,235.
- Agachar/pegar/colocar: excesso < 0,02 (pivô intacto).

Capturas antes/depois: `ilha-de-aurora-pernas-{antes,depois}-*.png`
em `~/workspace/godot/` (câmara do jogo, lado, topo, meio do
levantar, dormir). Validação no S24 pendente.
