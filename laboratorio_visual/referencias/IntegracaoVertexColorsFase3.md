# Fase 3 — Vertex Colors / Gradientes (Itens 3-4) na MeshLibrary de produção

Data: 2026-12-11 · Godot 4.7.2 · Estado: aplicado em produção e auditado;
validação no S24 pendente.

## O que foi aplicado

`tools/build_mesh_library.gd` estendido (nada reescrito do zero) e
`mesh_library.res` regenerado a partir dele:

- Os 4 tiles do chão (0 Areia, 1 Grama, 4 AreiaClara, 5 GramaEscura)
  passaram de BoxMesh a ArrayMesh de 1 superfície com ARRAY_COLOR por
  face, pelo método do laboratório (`vertex_colors.gd`): a face é
  decidida pela normal do vértice; vértices, normais, tangentes, UVs e
  índices copiados tal como estavam; material da superfície preservado.
- Tons do Item 3 (FastNoiseLite Perlin seed 61, frequência 0.6,
  2 oitavas): grama topo (1.03, 1.04, 1.02) / lados (0.97, 0.98, 0.96),
  amp ±6%; areia topo (1.02, 1.01, 0.99) / lados (0.97, 0.96, 0.94),
  tom ligeiramente mais quente, amp ±5%; fundo 0.85. O Item 4 entra
  como o tom quente da areia e o verde da grama.
- Os 8 materiais do chão (base + topo) têm agora
  `vertex_color_use_as_albedo = true` — sem o flag as cores de vértice
  não têm efeito. Texturas, mapas de normal/rugosidade, tintas
  (incluindo o top_tint 1.14) e alfa intactos.
- Água (2, ShaderMaterial) e espuma (3) ficam como estavam: BoxMesh,
  sem ARRAY_COLOR, sem o flag.

## Decisão de desenho: tons por face, não por célula

Os tiles do GridMap partilham UMA malha por item: a variação por célula
do laboratório (±6% por bloco, grelhas 8×2) NÃO cabe num tile
partilhado — exigiria variantes de item + reatribuir as 5184 células
em `main.tscn`, que esta fase não toca. A cor é por isso uniforme por
face. A variação dentro da face foi deliberadamente evitada: cantos
diferentes criariam um degrau de cor em cada aresta de tile, porque a
malha se repete a cada 1 m. A transição grama→areia por célula do
Item 4 fica para uma fase futura com variantes de item, se for decidida.

## Correção durante a regeneração

1. Primeira regeneração: as amostras de ruído em offsets inteiros
   (0, 40, 80, 120) deram exatamente 0 — o Perlin é 0 nos pontos da
   grelha. Offsets passados a fracionários (0.37/0.53, 40.61/0.83,
   80.23/0.47, 120.71/0.19): tons reais e distintos por material.
2. Segunda regeneração: a sonda leu o topo de volta como 1.000 e o
   fundo 0.85 como 0.847 — o `.res` guarda as cores de vértice em
   8 bits: valores > 1.0 são cortados para 1.0 e tudo é quantizado a
   1/255. O gerador passou a normalizar cada par topo/lados para o
   topo ficar no máximo a 1.0, preservando a razão topo/lados do
   Item 3 (~1.06). Tons finais lidos de volta (ex.: grama topo
   0.988/1.000/0.980, lados 0.929/0.941/0.922) conferem com o
   pretendido a menos de 1/255.

## Verificação

- Cópia de lab (`/tmp/ilha-fase3-lab`) primeiro: regeneração sem
  erros; auditoria `auditoria_fase3.gd` 120 quadros, 0 erros;
  6 itens, AABBs idênticas às antigas, colisões idênticas.
- Capturas Xvfb 1280×720 (dia + close-up) antes/depois: look intacto,
  0 píxeis rosa/magenta, 0 píxeis pretos, sem grelha nas arestas nem
  triângulos diagonais; diferença média absoluta ~0.95 por canal por
  píxel (subtil, como desenhado); médias por canal mudam < 1.2.
- Draw calls (mesmo enquadramento, câmara iso): dia 575 → 576 (+1,
  ruído entre corridas), close-up 223 → 223.
- Produção após a substituição: auditoria `auditoria_fase3.gd`
  120 quadros, 0 ERROR / 0 SCRIPT ERROR; GridMap 5184 células, terra
  2793 m²; missões passo 0; calor 100 de dia, 98.88 → 88.88 em ~6 s
  de noite no spawn; save/load v2 no spawn repõe (0,1,0); 25/25 ícones.

## Ficheiros

- Alterados: `tools/build_mesh_library.gd` (texto),
  `mesh_library.res` (binário regenerado).
- Novos (texto): `laboratorio_visual/ferramentas/auditoria_fase3.gd`,
  `laboratorio_visual/ferramentas/capturar_fase3.gd`, este documento.
- Intactos: `scenes/main.tscn`, `scripts/main.gd`, `scripts/nino.gd`,
  `shaders/water.gdshader`, `project.godot`.

## MD5s

- `mesh_library.res` antigo: `deadbc659c939e04faeb6bab0b366ec0`
  (2 567 479 bytes).
- `mesh_library.res` novo: `2ebe8ca6554a3b2a18676f7fe332f4a2`
  (2 572 291 bytes, +4 812: os dados ARRAY_COLOR).
- `tools/build_mesh_library.gd` novo: `76693f9adfcd2d398ce9d7513b58257f`.

## Limitações

- O efeito é subtil de propósito e fica parcialmente mascarado pelo
  ruído do albedo (a mesma limitação medida no laboratório, Item 3);
  no telefone pode ler-se ainda menos — o teste no S24 deve confirmar
  se vale a pena subir a amplitude numa fase futura.
- Não há variação por célula: todos os tiles de grama são iguais
  entre si (idem areia). A variação por célula exigiria variantes de
  item + `main.tscn`.
- A VM pode mascarar as vertex colors tal como mascarou os normal
  maps do Item 2 (Compatibility/llvmpipe) — a confirmação no S24 é
  indispensável antes de se dar a Fase 3 como visível no dispositivo.
- `mesh_library.res` é binário: o push por snapshot só leva os
  ficheiros de texto; o binário segue por upload via web UI (pendente
  para o agente principal).
