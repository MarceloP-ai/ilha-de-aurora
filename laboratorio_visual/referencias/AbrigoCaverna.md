# Abrigo em caverna — laboratório (2026-12-14)

Folha nova do Marcelo (`389627_9_1ya5.png`), com o
mapeamento de texturas escrito no modelo e destino de cada
amostra. Teste pedido por ele: **não montar bloco a bloco**;
a estrutura rochosa é **uma peça única no contorno da
referência**, com a textura aplicada por cima. Produção
intacta, aplicação no jogo base pendente de aprovação.

## Peça única e partes funcionais

1. **EstruturaRochosa** — paredes, cobertura e fachada numa
   só malha conectada: contorno exterior loftado ao longo da
   profundidade (fachada larga, pico atrás dela, fundo mais
   baixo e estreito), contorno interior oco e boca em arco
   ligando os dois, com vértices partilhados nas costuras.
   Provado na sonda: 1 superfície = **1 draw call**, 5.718
   vértices, 11.234 triângulos, **1 componente ligado**.
2. **ArcoEntrada** — madeira rústica recuada para dentro da
   boca curva (postes, viga, escoras, cavilhas), sem
   atravessar a rocha, com pedras nas bases.
3. **PisoPedra** — superfície lisa de pedra rústica clara
   (interior + soleira); interior vazio.
4. **PedrasMusgoBorda** — base de maquete, pedras de borda
   com musgo e tufos junto às paredes.

## Destinos de textura (folha nova)

Quatro amostras seamless extraídas por
`tools/extrair_texturas_caverna.py` para o atlas
`materiais/texturas/caverna_atlas.png` (3x2), aplicadas em
projeção triplanar contínua
(`laboratorio_visual/shaders/caverna_continua.gdshader`,
variante `_fade`):

- **Teto/cobertura e paredes/fundo:** rocha azul-cinza
  (`caverna_teto_rocha.png`, região 0).
- **Borda do teto e pedras de borda:** rocha com musgo
  (`caverna_teto_borda_musgo.png`, região 2; na casca entra
  por ruído contínuo só na borda inclinada do teto e junto
  ao chão).
- **Chão/piso:** pedra rústica clara (`caverna_piso.png`,
  região/modo 1).
- **Arco/postes:** madeira rústica (`caverna_madeira.png`,
  região 3; ponta em anéis região 5).
- **Parede interna:** rocha escura derivada da amostra do
  teto (região 4), sem musgo.

## Medidas (folha, medidas na malha)

- Largura **4,60 m**, profundidade total **4,80 m**, altura
  total **3,80 m** — AABB da peça única 4,60 × 3,80 × 4,80 m.
- Altura da entrada **2,90 m** (topo da viga; vão livre de
  2,72 m, o Nino de ~2,59 m entra de pé).
- Profundidade interior **4,20 m**, largura interior
  ~3,40 m, teto interior a 3,00 m.
- Cama de folhas (2,7 × 1,0 m) cabe ao comprido com corredor
  ao lado; interior vazio sem ela.
- Proposta: a peça rochosa desvanece (alfa 0,16) com o Nino
  dentro, como a Cabana e o templo.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_abrigo_caverna.gd`
(Xvfb 1280x720 opengl3): **62 verificações OK, ERROS=0** —
peça única (1 superfície/draw call, 1 componente ligado,
11.234 triângulos, sem degenerados), contorno medido
(pico atrás da fachada, fundo baixo/estreito, interior oco),
medidas da folha, arco atrás da fachada e dentro da boca,
corredor livre, cama/Nino, destinos de textura no UV2,
triplanar contínuo, desvanecimento proposto, silhueta de
contorno, partes afastam e remontam exacto. Capturas
iso/frente/lateral/interior/partes/escala/noite/arco/parede/
contorno/contorno_lateral em
`~/workspace/godot/ilha-de-aurora-caverna-*.png`, inspecionadas.
Cena principal headless 120 frames: 0 SCRIPT ERROR.
