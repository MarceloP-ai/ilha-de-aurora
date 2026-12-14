# Animação de empurrar o bloco do puzzle

Pedido do Marcelo (2026-12-14): no puzzle é preciso empurrar um
objeto e não havia animação de empurrar ao interagir com ele.

## Abordagem

Pose em código nos pivôs existentes do Nino (a mesma técnica do
livro, do pegar e do colocar — sem assets novos nem AnimationTree
nova; a árvore cede durante o empurrão e o `_animate` volta a ser
dono de pernas e tronco):

- `scripts/nino.gd`: estado de empurrar com API pública
  `begin_push(yaw)` / `is_pushing()` / `get_push_amount()` /
  `cancel_push()`. Linha do tempo de ~0,95 s: aproximação
  (0,18 s, a pose sobe), deslize (0,55 s, pose cheia) e soltar
  (0,22 s, a pose desce), com smoothstep nas pontas.
- Pose: braços a -0,78 rad ligeiramente para dentro (mãos na face
  do bloco), tronco inclinado 0,40 rad sobre o pivô no quadril,
  quadril baixo (-0,07), pernas firmes desencontradas (uma à
  frente, outra atrás) a dar passos curtos durante o deslize e
  tremor leve de esforço no tronco/braços. Cabeça baixa a olhar
  para o bloco.
- Geometria medida: com o centro do Nino a 1,24 m do centro do
  bloco, as mãos ficam a ~0,78 m à frente do centro e a ~0,79 m
  do chão — encostadas à face do bloco de 0,92 m, sem o corpo
  (cápsula r=0,325 no mundo) atravessar o bloco.
- `scripts/livro_templo.gd` (`empurrar_bloco`): calcula o cardinal
  dominante como antes (passos de 1 m nas 4 direções, sem
  RigidBody3D), entra no lado de contato atrás do bloco, vira o
  Nino para o bloco e desliza Nino + bloco o mesmo 1 m com o
  mesmo easing (mãos coladas à face do princípio ao fim). Som
  novo `empurrar` (tom grave gerado em código, `scripts/sound.gd`)
  e vibração leve (35 ms) no arranque do deslize.
- Cancelamentos sem mover nada: destino fora da área do puzzle
  (toast existente), Nino ocupado (deitado/livro/colocar/outro
  empurrão — `begin_push` devolve false) e toque repetido durante
  o empurrão. O prompt esconde-se enquanto empurra e o Nino conta
  como ocupado (`is_busy`), por isso coletar/criar/missões esperam.
- Fluxo intacto: bloco sobre a placa abre o portão e ele fica
  aberto; save, espelhos, feixe e templo sem alterações.

## Auditoria

- Sonda nova `auditar_empurrar_bloco.gd` (Xvfb/opengl3 1280x720,
  cena real, câmara lenta 0,45 para as capturas apanharem a pose
  a meio do deslize na VM): pose cheia no deslize, mãos medidas
  encostadas à face (x das mãos ≈ face do bloco) e à altura da
  face, distância entre centros 1,24 m (sem atravessar), tronco
  a 0,39 rad, braços estendidos, pernas desencontradas, segundo
  toque ignorado, soltar e pose de volta ao normal, bloco +1 m,
  Nino alinhado no contato, segundo empurrão sobre a placa com
  portão aberto, 4 direções a partir de posição desalinhada
  (entra no contato certo), destino bloqueado e Nino ocupado
  cancelam sem mover o bloco. Resultado: 0 erros.
- Sonda das ruínas em produção atualizada para esperar pelo
  estado de empurrar (a VM atrasa quadros): fluxo completo
  ponte → praça → espelhos → bloco/placa/portão → templo →
  livro → noite → save → monolito.
- Capturas: `ilha-de-aurora-empurrar-{inicio,meio,placa}.png`
  em `~/workspace/godot/` (inspecionadas: Nino inclinado com as
  mãos no bloco a meio do deslize; placa premida e portão aberto
  no fim). O FPS nas capturas é a VM llvmpipe, não o S24.

Validação no S24 pendente (leitura da pose e do ritmo no ecrã).
