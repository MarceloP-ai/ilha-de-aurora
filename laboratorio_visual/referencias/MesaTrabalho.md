# Mesa de trabalho da folha corrigida (laboratório, 2026-12-14)

Folha do Marcelo `390766_17_dnli.png`: FRONT / SIDE / BACK /
TOP + 3/4 isométrico, partes e pivôs nomeados, escala com o
Nino (~2,59 m) e 5 amostras de textura. A primeira folha
(`390764_15_ggob.png`) trazia Nino de 1,0 m e mesa de
1,2 × 0,7 × 1,4 m; analisada antes de modelar, foi corrigida
por ele para as medidas abaixo. Produção intacta; aplicação
no jogo base pendente de aprovação.

## Medidas e partes

- **Medidas da folha exatas:** tampo 2,40 × 1,30 m, altura
  total 2,20 m, tampo a 1,30 m (cintura do Nino). AABB total
  2,62 × 2,20 × 1,49 m porque a bolsa lateral e a manivela da
  morsa saem do corpo, como na folha.
- **Método:** estrutura reta/montável, construída peça por
  peça no Blender por script (`tools/modelar_mesa_blender.py`,
  bpy) → GLB com texturas embutidas → Godot. Partes: tampo
  com sulcos de tábuas e caixa de ferramentas, morsa com
  mandíbulas e manivela, painel perfurado com martelos,
  chave inglesa, chave de fenda vermelha e serrote
  simplificados, gaveta com caixa completa, nicho aberto ao
  lado, estrutura grossa com X laterais e prateleira
  inferior, bolsa lateral de tecido, rolo de corda no
  montante e amarrações nas pernas.
- **Pivôs:** `Gaveta` desliza para a frente, `MorsaManivela`
  gira no eixo do fuso, `Bolsa` oscila no gancho; animação
  conjunta no laboratório (`MesaTrabalho.tscn`, vistas
  frente/lateral/trás/topo/iso/detalhe/gaveta/morsa/escala).
- **Texturas/destinos:** recortes diretos das 5 amostras
  (`tools/extrair_texturas_mesa.py`, espelho 2×2 para repetir
  sem costura, cor/contraste originais; atlas
  `materiais/texturas/mesa_atlas.png`): madeira clara no
  tampo/painel/gaveta/prateleira, madeira escura na
  estrutura/montantes/caixa, corda nas amarrações e no rolo,
  tecido azul na aba da bolsa, metal de brinquedo na morsa,
  puxador, parafusos e cabeças das ferramentas. UV por
  projeção mundial com tile por material.
- **Colisão:** 2 proxies `-colonly` (corpo e painel).

## Auditoria

Sonda `auditar_mesa_trabalho.gd` (45 verificações OK, ERROS=0): partes/pivôs, destinos das
5 amostras, medidas da folha, topologia (0 degenerados,
0 bordas abertas; arestas não-manifold só de volumes
fechados sobrepostos por desenho), animação
gaveta/manivela/bolsa, colisão e capturas. 10.552
triângulos, 29 superfícies, GLB de 932.768 bytes. Cena
principal headless sem erros de script. Validação no S24
pendente.

## Limites honestos

- Ferramentas do painel simplificadas (legíveis na câmara
  do jogo, sem detalhe fino da folha).
- Furos do painel são discos escuros que atravessam a
  placa, não furos reais.
- A bolsa lê um pouco mais rígida/caixa que o tecido mole
  da folha; a mandíbula móvel da morsa não desliza com a
  manivela nesta etapa.

## Produção (2026-12-14)

Aplicada ao jogo base a pedido do Marcelo, junto com a
árvore (a caverna já era produção, sem duplicar):
`modelos/mesa_trabalho.glb` + construtor
`scripts/mesa_trabalho.gd`; posicionável pelo Livro de
Sobrevivência por 6 Madeira + 2 Pedra + 1 Sucata
(cobrado só ao Confirmar), fantasma com a mesma
geometria, validação/rotação/mover/remover (metade de
reembolso: 3 Madeira + 1 Pedra)/save. Gaveta abre e
manivela gira com o Nino perto (raio 3,5 m do centro);
perto dela destrava o craft avançado Fogueira forte
(selo Mesa enquanto travada; requer também uma
fogueira colocada). Sonda
`auditar_mesa_arvore_producao.gd`. Validação no S24
pendente.
