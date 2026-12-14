# Urso máximo — teste de capacidade de modelagem (2026-12-14)

Pedido do Marcelo: "qual é o máximo que você consegue fazer em
modelagem, use a melhor abordagem e métodos". Mesmo urso da folha
`390343_12_igvk.png`, laboratório apenas; produção intacta e o
baseline de peças com pivô (`urso_glb/urso.glb`) continua como
estava para comparação.

## Abordagem (o máximo executável por script)

1. **Forma tipo escultura**: metaballs fundidas numa casca orgânica
   única (torso/corcova/pescoço/cabeça/bochechas/orelhas/pernas/
   cauda), focinho e mandíbula separados para abrir a boca.
2. **Retopologia aproximada**: remesh voxel 0,021 m + decimação
   collapse para 8.200 triângulos no corpo, topologia fechada e
   manifold (0 degenerados/bordas/não-manifold na sonda).
3. **UV e pintura**: UV inteligente, destino de textura da folha
   na UV2 (flip de V do glTF decodificado no shader), cor de
   vértice (dorso escuro, parte inferior clara), textura das
   amostras em triplanar contínuo, **normal map** gerado da
   amostra de pelagem e **shell de pelagem** (cópia da casca
   deslocada pela normal com alfa de fios gerado, 1 draw call).
4. **Rig**: esqueleto de 22 ossos (Quadril/Coluna/Peito/Pescoço/
   Cabeça/Mandíbula/Orelhas/Cauda1-2 e pernas com
   ombro/coxa, antebraço/canela e pata), pesos por distância aos
   segmentos (máx. 4 influências), skinning no GLB.
5. **Animações no GLB**: Idle (respiração, orelha, cauda), Andar
   (passo diagonal com dobra de joelho/cotovelo), Bípede
   (transição quadrúpede→bípede), Rugido (cabeça levanta,
   mandíbula abre, orelhas para trás) e Dormir (deita, cabeça
   baixa, respiração lenta).
6. **LOD**: Corpo_LOD0 8.200 / LOD1 3.444 / LOD2 1.312
   triângulos, selecionados por `visibility_range` no
   laboratório (0–14 m / 14–28 m / 28 m+).
7. **Colisão**: proxies `ColisaoCorpo-colonly` e
   `ColisaoCabeca-colonly` (a importação do editor cria o
   StaticBody pelo sufixo; no carregamento runtime do
   laboratório via GLTFDocument são criados a partir do AABB).

## Medidas e métricas

- Quadrúpede 1,70 m de altura × 2,44 m de comprimento
  (folha 1,75 × 2,40 m), patas no chão; cabeça bípede sobe
  ~0,97 m sobre o repouso (2,67 m medidos no Blender contra
  2,85 m da folha — a postura ainda não estica tudo).
- Total visível LOD0: 13.076 triângulos + shell 8.200;
  GLB 1.699.436 bytes (texturas embutidas + animações + LODs).
- Sonda `auditar_urso_max.gd`: 89 verificações OK, ERROS=0
  (ossos, animações a mexer nos ossos, skinning, UV/UV2/cor,
  topologia, LOD, colisão, medidas, 22 capturas). Cena
  principal headless 120 frames: 0 SCRIPT ERROR.

## Limites honestos

- Não é escultura à mão: a forma vem de metaballs posicionadas
  por script; leitura mais orgânica que o baseline voxel, mas
  ainda "insuflada" e com pernas em amendoim de perto.
- Pesos por distância, não pintados à mão: deformações nas
  juntas são suaves mas sem volume preservado (sem corrective
  shape keys).
- Sem retopologia manual com loops de deformação, sem bake de
  normal/AO de alta para baixa, sem fios de pelo reais
  (shell de 1 camada), sem IK.
- Bípede abaixo da altura da folha; dormir/rugido são poses
  chaveadas por script, sem referência de animação.
- Validação visual/FPS no S24 pendente. Aplicação no jogo base
  pendente de aprovação (comportamento idem).

Arquivos: `tools/modelar_urso_max_blender.py`,
`tools/gerar_pelagem_urso_max.py`,
`laboratorio_visual/ilha/urso_max_glb/urso_max.glb` (+ .blend),
`laboratorio_visual/ilha/UrsoMax.tscn` + `urso_max_lab.gd`,
shaders `urso_max_continua`/`urso_max_pelagem_shell`,
texturas `urso_pelagem_fios.png`/`urso_pelagem_normal.png`.
