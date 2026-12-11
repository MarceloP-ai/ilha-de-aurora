# Ícones novos desenhados em código — substituição em `ui/icons/`

**Data:** 2026-12-10 (noite). **Estado:** substituídos em `ui/icons/` e prontos
para o GitHub. **Validação no S24 pendente.**

## O que mudou

Os 25 PNGs de `ui/icons/` (256×256, fundo transparente) foram substituídos
pelos ícones desenhados **em código** (Python + PIL), todos a partir de um
único sistema de desenho compartilhado — mesma grade de 36 unidades (a do
`_draw_icon` de `ui/themed_buttons.gd`), mesma paleta (as 17 cores de
`PaletaCores.tres`, nenhuma cor fora dela), mesmo contorno arredondado
(~2,2 px), mesma sombra colorida e mesmo brilho de vinil. Isto substitui o
conjunto anterior (também desenhado proceduralmente, mas com leitura fraca
em vários ícones) e descarta as duas prévias alternativas, que ficaram só
como prévia fora do projeto:

- `~/workspace/godot/ilha-de-aurora-icones-novos/` (IA, fundo creme sólido)
- `~/workspace/godot/ilha-de-aurora-icones-kenney/` (Kenney CC0, 4 estilos
  misturados: voxel 3D, glifo plano, pixel e renders lisos)

Motivo da escolha: o utilizador rejeitou ícones genéricos e pediu o método
mais coeso — desenhar em código, com uma só regra para os 25.

## Correção do `icone_coletar.png` (antes da substituição)

O coletar era o mais fraco do conjunto: a mão lia-se como um bloco bege
sobre o tronco, sobretudo a 48 px (os dedos fundiam-se). Foi redesenhado
em `tools/desenhar_icones_novos.py` com a opção escolhida: **mão pequena a
segurar o tronco por cima** — palma pequena em cima, 3 dedos separados a
descer na face da frente do tronco (cada um com contorno próprio e vãos de
fundo entre eles) e polegar separado à direita, com vão de 2,1 unidades
até ao 3.º dedo. O tronco passou a ser o elemento dominante (com anéis na
ponta). Verificado a 48 px: lê-se como mão a agarrar um tronco.

Regeneração: só o `icone_coletar.png` mudou
(`6716cfba…` → `cec493b0…`); os outros 24 PNGs ficaram **byte-idênticos**
à prévia aprovada (MD5s conferidos um a um).

## Ficheiros

- Gerador: `tools/desenhar_icones_novos.py` (18.930 bytes) — uma só
  biblioteca de formas + 25 funções, uma por ícone.
- Montagem das prévias: `tools/montar_previa_icones.py`.
- Pré-via (fora do projeto, não enviada ao GitHub):
  `~/workspace/godot/ilha-de-aurora-icones-codigo/` — 25 PNGs,
  **397.371 bytes** no total.
- Prévias em grelha (fora do projeto):
  `ilha-de-aurora-icones-codigo-previa.png` (madeira escura),
  `ilha-de-aurora-icones-codigo-previa-clara.png` (fundo claro),
  `ilha-de-aurora-icones-codigo-previa-48px.png` (legibilidade a 48 px).
- Captura de verificação: `laboratorio_visual/ferramentas/capturar_hud_icones_novos.gd`
  (instancia `main.tscn`, confirma 25/25 texturas e fotografa com a HUD visível).

## O que NÃO mudou (código da HUD intacto)

Nenhuma alteração em `ui/themed_buttons.gd` nem em `ui/botao_circular.gd`:
o carregamento é por nome de ficheiro (`res://ui/icons/icone_<nome>.png`,
textura primeiro, desenho só como fallback), por isso trocar os PNGs
basta. Os 6 ficheiros de produção mantêm os MD5s de antes:

- `scenes/main.tscn` `bdfcac8871f6d30143e528eddaaea025`
- `scripts/main.gd` `9e5b28577f5490e98982c9a5b6e4ef57`
- `scripts/nino.gd` `e760008061924fb81a08d531110dccfb`
- `mesh_library.res` `deadbc659c939e04faeb6bab0b366ec0`
- `shaders/water.gdshader` `cca0f387439389e6d45bfde7118dec6d`
- `project.godot` `1eb0ff4f519ac70a91f958629592a74d`

## Auditoria (2026-12-10)

- 25/25 PNGs em `ui/icons/`: 256×256, RGBA, fundo transparente
  (alfa 0 no fundo, alfa real no símbolo); total **397.371 bytes**
  (antes: 274.034 bytes — o conjunto novo é maior porque os desenhos têm
  mais detalhe; +123.337 bytes).
- Uso (auditoria estilo Item 7): **25/25 referenciados, 0 sem uso** —
  todos os nomes passam pelo loader de `themed_buttons.gd`.
- Godot headless, `main.tscn`, 120 frames: **0 ERROR / 0 SCRIPT ERROR**
  (só os 3 avisos `specular` pré-existentes de `scenes/nino.tscn:8` e
  ruído ALSA da VM).
- Captura Xvfb (opengl3), 1280×720: 25/25 texturas carregadas
  (`falhadas=[]`), Nino acordado em (0, 1, 0); a HUD mostra os ícones
  novos — cápsula de recursos (madeira, folhas, pedra, sucata, minério),
  engrenagem de config, mochila, pular (Nino) e agachar (Nino) no arco.
  FPS 7 na captura = renderização por software da VM (llvmpipe), não FPS
  de telemóvel.
- Captura: `~/workspace/godot/ilha-de-aurora-hud-icones-novos.png`,
  MD5 `766016c6279f5fa429e516cc88ee1eb5`.

## Limitações honestas

- `icone_config` lê-se um pouco como flor a 48 px (8 dentes
  arredondados); aceitável, mas endurecer os dentes é uma mudança de uma
  regra só, se o utilizador quiser.
- `icone_criar` / `icone_machado` têm cabeças em laje plana — linguagem
  blocada do jogo, coerente com o resto, não um defeito.
- `icone_recurso_sucata` é abstrata sozinha; lê-se como sucata no
  contexto da cápsula de recursos.
- O retrato redondo do Nino na HUD não mudou (decisão de estilo pendente).
- Leitura real no S24 (tamanho, contraste sobre madeira escura, toque)
  ainda não validada — é o próximo passo.

## Push GitHub

- Snapshot (texto): ver registo de sincronização
  `ilha-de-aurora.muse-github-snapshot-sync.json`.
- PNGs (`ui/icons/*.png`, binários): upload via web-UI do GitHub, como os
  PNGs anteriores (o snapshot só aceita UTF-8).
- ZIP de entrega: **não** gerado (adiado por regra do utilizador).
