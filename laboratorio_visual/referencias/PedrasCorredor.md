# Pedras do corredor spawn → ponte (recomendação 4)

## O problema

Dois nós de recurso "pedra" estavam na reta z=0, o caminho direto
do spawn (0,1,0) à ponte (tabuleiro x 29,5..39,5): **(4,1,0)** e
**(25,1,0)**. A sonda de rota (corpo de prova r=0,325) fazia 3
desvios laterais para os contornar (Fase 9); um jogador com
joystick contorna-os à vista, mas a reta devia estar livre.

## O que mudou

Só `scripts/resources.gd`, `NODE_DEFS` (mesmos índices, mesmos
tipos — os saves antigos continuam a mapear os mesmos nós):

- `["pedra", Vector3(4, 1, 0)]` → **`Vector3(4, 1, 2)`**
- `["pedra", Vector3(25, 1, 0)]` → **`Vector3(25, 1, 2)`**

z=+2 nos dois (não z=-2): a (4,-2) ficava a 1,5 m do nó de pedra
(4,-3,5); a (25,-2) ficava a 3 m da rocha (25,-5). A z=+2 os
vizinhos mais próximos ficam a 2,5 m (pedra (6,5,2)) e 7,0 m
(rocha (25,-5)); nenhum nó "pedra" resta em z=0. Os dois estão
em terra (elipse raio 30: 0,022 e 0,699) e fora da rampa da ponte
(começa a x=26,56, |z|≤1; o nó (25,2) está 1,56 m antes dela e
1 m fora da sua faixa lateral).

## Auditoria

- Sonda de rota canónica (`sonda_fase2.gd`, headless):
  **ROTA COMPLETA — 34 waypoints**, exit 0, 2.301 frames (antes:
  2.497). **1 único DESVIO**, no spawn (0,1,0) — artefacto do
  motor, pré-existente: a sonda nasce com velocidade zero e o
  ramo `_parado` nunca lhe dá velocidade até aos 60 frames, pelo
  que o desvio dispara sempre no arranque, com ou sem pedras.
  Depois dele, a sonda converge para z≈0 e passa x=4 e x=25 sem
  mais nenhum desvio. Limite leste do Nino real: **55,00** exato.
- Auditoria 6C: **0 erros** (120 frames).
- `main.tscn`, `main.gd`, `nino.gd`, `water.gdshader`,
  `project.godot` byte a byte iguais; `mesh_library.res` igual à
  da alteração 3 (MD5 `d305673d…`); só `resources.gd` mudou
  (MD5 `8e525daa…`, antes `62a928db…`).
