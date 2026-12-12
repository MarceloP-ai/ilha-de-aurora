# Animação de levantar — pivô no quadril

O Marcelo notou: "na animação de levantar o tronco levanta
desconectado das pernas". A auditoria confirmou e mediu.

## O defeito (antes)

Causa: o `CorpoGrupo` pivotava na origem do Nino (pés, y=0),
enquanto os pivôs das pernas ficam no quadril (y=0,52). Ao
rodar o tronco (levantar -1,45→0, pegar 0,6, colocar 0,5), a
base do tronco varria um arco em torno dos pés e afastava-se
dos quadris; deitado, o corpo ainda esticava 0,52 locais a
mais (o tronco "nascia" nos pés).

Métrica da sonda `auditar_levantar.gd`: distância entre o
centro da base do tronco e o centro do topo das pernas, menos
o nominal de pé (0,05, coberto pelo cinto), em unidades
locais do Nino. Excesso medido antes:

| Pose | Excesso |
|---|---:|
| Deitado (intro) | 0,522 |
| Levantar (máx.) | 0,522 |
| Levantar (meio) | 0,295 |
| Pegar (máx.) | 0,218 |
| Colocar (máx.) | 0,199 |
| Agachar | 0,090 |

## A pesquisa (melhor ferramenta)

| Ferramenta | Licença | Veredicto |
|---|---|---|
| **Pose em código com pivô no quadril** | MIT (nativo) | **Vencedora**: a causa é o lugar do pivô, não a falta de uma ferramenta de animação. Tronco e pernas a rodar em torno do mesmo ponto ligam a junta por construção, em todas as poses (levantar, pegar, colocar, agachar, golpes) e nos dois caminhos (árvore e fallback `_animate`). Zero dependências, zero custo Mobile. |
| AnimationPlayer (clip chaveado) | MIT (nativo) | 2.º lugar: bom para cutscene fixa, mas o clip teria de escrever os mesmos nós que o código já conduz (braços, segurar tocha/ferramenta, cabeça) e lutaria com o ceder da árvore nos estados especiais. E um clip sobre o pivô errado continuava desconectado. |
| AnimationTree OneShot/Blend | MIT (nativo) | Rejeitado para isto: o OneShot mistura um clip uma vez com fade in/out, mas exige reestruturar a árvore (hoje StateMachine pura Parado/Andar/Pular) e continua sem corrigir o pivô. |
| IK (SkeletonIK3D / FABRIK3D) | MIT (nativo) | Rejeitado: IK resolve cadeias de ossos de um `Skeleton3D`; o Nino é peças de bloco com pivôs Node3D, sem esqueleto nem skin. `SkeletonIK3D` está deprecated; a família nova (FABRIK3D etc., desde 4.6) também é de esqueleto. Converter o Nino para esqueleto seria reescrever o personagem para resolver um pivô. |
| Tween chains | MIT (nativo) | Rejeitado: Tweens a escrever rotações/posições lutariam com o lerp do `_animate` a cada quadro (dois donos da mesma pose). |

## A correção

- `scenes/nino.tscn`: `CorpoGrupo` passa a `position=(0,0.52,0)`
  (o quadril, mesmo ponto dos pivôs das pernas) e os 6 filhos
  do tronco descem -0,52 (Corpo 0,34; ombros 0,60; colarinho
  0,61; bolso 0,46; cinto 0,07). De pé, a pose é idêntica.
- `scripts/nino.gd`: `HIP_Y=0,52`, `LIE_HIP_Y=0,17`;
  `body_y` passa a ser desvio a partir do quadril (agachar
  -0,24, colocar -0,26, balanço +0,05, deitado -0,35);
  faixas `CorpoGrupo:position:y` da árvore em torno de
  `HIP_Y`; `_seguir_tronco()` põe ombros a (±0,43,+0,58) e
  cabeça a (0,+0,64) do quadril e os pivôs das pernas
  exatamente na altura do quadril; pose deitado com
  smoothstep (arranca e assenta sem estalo); cama ajustada
  ao corpo sem o esticão (origem a +0,52 do centro,
  `SLEEP_Y=1,25`).
- `laboratorio_visual/animacao/animacao_nino.gd`: faixas do
  protótipo alinhadas (0,52/0,57).

Tempos inalterados: levantar ~1,5 s, pegar ~0,6 s, colocar
~0,8 s. Segurar tocha/ferramenta (-1,0 rad), golpes, árvore
Parado/Andar/Pular e fallback `_animate` intactos — a sonda
prova cada um.

## Verificação

Sonda `laboratorio_visual/ferramentas/auditar_levantar.gd`
(Xvfb/opengl3, 1280×720, cena de produção real): excesso
máximo ao levantar/pegar/colocar/agachar e no fallback,
regressões de árvore/segurar/golpe/andar/pular, capturas
deitado → meio do levantar → de pé → pegar → colocar.
Resultados no relatório da tarefa; headless 120 quadros sem
erros; missões 0→5 provadas pela sonda da praia.
