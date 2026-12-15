# Árvore da folha — teste de fidelidade (laboratório, 2026-12-14)

Imagem do Marcelo `390390_13_h8fq.png`: FRONT / SIDE / BACK /
3/4 ISOMETRIC / TOP + detalhe do tronco, sem medidas nem
amostras seamless separadas. Pedido: modelar a partir da
imagem o mais fiel possível. Produção intacta; aplicação no
jogo base pendente de aprovação.

## Escolhas

- **Escala escolhida:** 6,60 m de altura total (Nino 2,59 m
  fica sob os galhos e as lanternas), copa 5,53 × 5,11 m,
  base octogonal 4,80 m. Proporções medidas na folha:
  copa ≈ 55% da altura, tronco visível ≈ 35%, base ≈ 8%.
- **Método:** Blender por script (`tools/modelar_arvore_blender.py`,
  bpy) → GLB com texturas embutidas → Godot. Copa como 11
  aglomerados de placas octogonais escalonadas (degrau
  0,25 m), que é a leitura voxel da folha; tronco afunilado
  em segmentos octogonais com raízes em degraus em 8
  direções, galhos laterais com as duas lanternas da folha
  (quadrada grande à esquerda, redonda pequena à direita),
  nó escuro na frente, portinha na base do lado leste
  (vista SIDE), cogumelo vermelho frente-direita (na vista
  BACK aparece à esquerda, como na folha), base octogonal
  de maquete com relva sobre terra estratificada, manchas
  de terra, pedras e tufos.
- **Texturas/destinos:** a folha não traz amostras, por isso
  cada textura é gerada da paleta real recortada da vista
  (`tools/extrair_texturas_arvore.py`): folha clara/média/
  escura (por altura da camada do aglomerado), casca com
  veio vertical, relva, terra estratificada; ruído pixelado
  toroidal seamless, UV por projeção mundial (pixel
  constante ~5 cm), destinos por material auditados na
  sonda. Atlas `materiais/texturas/arvore_atlas.png` 3×2.
- **Vento/brilho (laboratório):** copa com pivô no topo do
  tronco balança de leve; lanternas oscilam como pêndulos
  nos pivôs dos galhos; à noite acendem (OmniLight âmbar +
  emissivo), de dia brilho discreto, como na folha.
- **Colisão:** proxies `-colonly` do tronco e da base.

## Métricas e auditoria

- AABB medida: 5,53 × 6,60 × 5,11 m, base em y=0.
- 15.624 triângulos, 23 superfícies, GLB de 1.183.240 bytes.
- Topologia: 0 degenerados, 0 bordas abertas, 0 não-manifold.
- Sonda `auditar_arvore_glb.gd`: **47 verificações OK,
  ERROS=0** (partes/pivôs, destinos, medidas, topologia,
  vento, noite, colisão, capturas frente/lateral/trás/iso/
  topo/detalhe/noite/escala/vento). Cena principal headless
  120 frames: 0 SCRIPT ERROR.

## Limites honestos

- Os degraus da copa leem mais regulares/stripados que na
  folha e os aglomerados têm menos contorno escuro entre
  si; as cores leem um pouco mais claras/amareladas que o
  verde profundo da folha sob a luz do laboratório.
- Tronco mais reto/cilíndrico que o da folha (menos
  alargamento orgânico nas raízes).
- Sem amostras seamless na folha, as texturas são da
  paleta medida, não recortes diretos.
- Validação visual/FPS no S24 pendente.

## Produção (2026-12-14)

Aplicada ao jogo base a pedido do Marcelo, junto com a
mesa (a caverna já era produção, sem duplicar):
`modelos/arvore.glb` + construtor
`scripts/arvore_colocavel.gd`; posicionável pelo Livro
de Sobrevivência por 4 Madeira + 6 Folhas (cobrado só
ao Confirmar), fantasma com a mesma geometria,
validação/rotação/mover/remover (metade de reembolso:
2 Madeira + 3 Folhas)/save. A base octogonal de
maquete da folha fica, assente rente ao terreno
(fundo no topo do chão). Vento na copa e nas
lanternas; luz âmbar das lanternas forte à noite e
ténue de dia. Ícone novo `icone_arvore.png` no mesmo
sistema desenhado em código. Sonda
`auditar_mesa_arvore_producao.gd`. Validação no S24
pendente.
