# Tenda improvisada — método por partes (laboratório, 2026-12-14)

Teste pedido pelo Marcelo: "vamos tentar outro método de criação de
estruturas". A folha dele (`386716_1_svgt.png`) mostra o modelo
completo e as **partes da tenda individualmente** (correção de
terminologia dele: não é "explodido", são só as partes mostradas
individualmente, para facilitar a montagem do modelo). Cada parte
foi construída **separadamente**, como grupo próprio, e só depois
montada. Produção intacta; aplicação pendente de aprovação.

## Ajuste 2026-12-14 à folha de medidas/escala/texturas

O Marcelo aplicou o método recomendado (partes individuais +
medidas + figura de escala + amostras de textura separadas) e
mandou a folha `389463_2_mbg8.png`. O modelo do laboratório foi
ajustado a ela, mantendo a entrada sem haste central:

- **Medidas exatas**: largura 3,20 m (bainha da lona no chão),
  comprimento 3,60 m (lona e cumeeira), altura total 2,85 m
  (topo das pernas cruzadas; 2,84 medidos no AABB da estrutura),
  interior livre 2,74 m — entre as faces internas das pernas do
  A no chão e sob a cumeeira com barriga no meio (2,80 − 0,06).
  Lona medida na malha: AABB 3,20 × 3,60 m.
- **Texturas das amostras**: madeira/lona/corda/pedra são
  recortes diretos das amostras seamless da folha (centro da
  madeira sem as amarras, faixa de uma corda, lona e pedra
  inteiras), tornados tileáveis (mistura de bordas na
  madeira/lona/corda, espelho 2×2 na pedra; emenda média
  8,3/5,2/9,8/0,0 em 255) e normalizados em brilho — substituem
  as procedurais anteriores. A folha não traz amostra de terra:
  o piso mantém a procedural; a ponta é anéis sobre a madeira
  extraída. Extrator: `tools/extrair_texturas_tenda.py <folha>`.
- **Figura de escala**: a vista de escala põe o Nino de pé em
  frente à entrada, na escala 1,3 de produção (2,50 m medidos
  no AABB; a folha indica ~2,59 m) e a cama dentro. Corrigida
  no caminho a pose congelada deitado (sem física, a intro
  ficava congelada: repor rotações e posições dos pivôs).
- Vistas frente/lateral ganharam **cotas** com as medidas da
  folha (3,20/2,74/2,85 e 3,60/2,85).

## Revisão 2026-12-14 (observações do Marcelo)

1. **Texturas**: a primeira versão era só cor por vértice. Agora
   as 5 partes têm UV para o atlas `materiais/texturas/
   tenda_atlas.png` (3x2: madeira/lona/corda/pedra/terra/ponta),
   extraído/gerado da folha por `tools/extrair_texturas_tenda.py`
   (paleta amostrada dos píxeis de cada material nos recortes da
   folha + detalhe procedural: veio e nós da madeira, trama e
   costuras com pesponto da lona, torção da corda, fissuras da
   pedra, grãos da terra, anéis nas pontas cortadas). A região do
   atlas de cada vértice vem da família da sua cor; a cor de
   vértice continua a dar o tom final.
2. **Sem haste central**: removida a vara de madeira bem no meio
   da entrada (e a travessa baixa da frente). A frente reforça-se
   com duas escoras diagonais das pernas do A ao vértice, uma
   travessa alta curta a 2,38 m e amarrações novas — o triângulo
   da entrada fica livre e o Nino (2,59 m) entra pelo centro.

## As 5 partes (`laboratorio_visual/ilha/tenda_improvisada.gd`)

1. **EstruturaMadeira** — dois A com pernas cruzadas acima da
   cumeeira, cumeeira ao comprido a sobrar nas pontas, travessa
   de trás, escoras diagonais e travessa alta na frente (sem
   haste central), varas laterais baixas e amarrações de corda
   (nó + duas voltas) nos cruzamentos.
2. **LonaVerde** — superfície drapeada em grelha sobre a
   cumeeira: barriga entre os dois A, dobras suaves, costuras e
   bainha, aba traseira fechada a ceder para dentro, frente
   aberta. Material dos dois lados (interior visível).
3. **CordasAmarras** — 10 espias (laterais, cantos da frente e de
   trás) com estacas inclinadas contra a tração e nós.
4. **PedrasAncoragem** — pedras cinzentas low-poly a prender a
   bainha da lona ao chão.
5. **PisoTerra** — laje de terra batida arredondada com manchas;
   interior vazio.

Cada parte é **uma malha fundida com cor por vértice e UV**
(5 draw calls). Como as partes são grupos independentes, a vista
das partes individuais é só afastar os grupos
(`definir_partes_individuais`), o que também abre caminho a montar
a tenda peça a peça em animação numa futura produção.

## Dimensões (folha de medidas)

- Corpo: 3,60 m de comprimento × 3,20 m de largura da lona no
  chão; altura total 2,85 m; interior livre 2,74 m.
- Pegada total com espias/estacas/pedras: 4,87 × 5,31 m
  (AABB medida) — passam do corpo, como na folha.
- Cama de folhas (2,7 × 1,0 m) cabe ao comprido dentro, com
  0,45 m de folga em cada ponta e corredor lateral.
- Nino (2,50 m medidos na escala de produção; folha ~2,59 m)
  fica de pé sob o interior livre de 2,74 m e entra pelo centro
  da frente, sem haste a bloquear.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_tenda_improvisada.gd`
(Xvfb 1280×720, opengl3): **38 verificações OK, ERROS=0** — 5
partes fundidas numa superfície cada, atlas das amostras ligado
e UV por vértice em todas as partes, medidas da folha medidas
na malha (lona 3,20 × 3,60; altura 2,84 no AABB da estrutura;
interior livre 2,74 entre pernas e sob a cumeeira), corredor
central da entrada livre de vértices da estrutura abaixo de
2,30 m (sem haste central), Nino de pé a 2,50 m na vista de
escala, partes individuais afastam e voltam a montar exato, 7
capturas (iso/frente com cotas/lateral com cotas/interior/
partes/escala/noite). Headless da cena principal (120 quadros):
0 SCRIPT ERROR. Capturas inspecionadas: cotas legíveis, Nino de
pé em frente à entrada, cama dentro, texturas das amostras a
lerem nas partes (veio da madeira nas varas, dobras da lona,
torção da corda, pedras de ancoragem).

## Veredito: método por partes vs método das folhas

- **Por partes ganha** em estruturas montáveis: cada peça nasce,
  anima, troca ou parte-se sem tocar nas outras; a vista das
  partes individuais e uma futura animação de construção saem de
  borla; o drapeado da lona (barriga/dobras) só é possível
  porque a lona é geometria própria. Com o atlas extraído da
  folha, a riqueza de superfície aproxima-se da das folhas.
- **Folhas modelo+texturas ganha** em edifícios fechados de
  superfície rica (cabana, templo, rocha).
- **Recomendação**: híbrido por tipo de objeto — estruturas
  improvisadas/montáveis (tenda, cerca, andaimes) por partes com
  atlas da folha; edifícios pelas folhas. Se a tenda for
  aprovada, produção precisa ainda de: custo/receita, fantasma de
  posicionamento (mesma geometria por parte), colisores, calor de
  abrigo e save.

## Revisão textura/conexão (2026-12-14, observação do Marcelo)

Ele perguntou porque a prévia parecia sem textura e com as peças
desconexas. Causas reais, confirmadas nas capturas: (1) o extrator
normalizava o brilho médio das amostras para 0,88 (estourava os
claros) e o material multiplicava essa textura lavada pela cor
saturada do vértice — lia como superfície lisa; (2) amarrações e
cordas flutuavam: nó do topo entre as pernas cruzadas (cruzamento
real a y≈2,34, nó a 2,72), ilhós das espias ~0,15 m fora da lona,
corda a terminar no chão ao lado da estaca, pedras ao lado da
bainha em vez de sobre ela, lona facetada por quad.

Correções: textura com cor/contraste originais das amostras
(contraste suave sem estourar, detalhe de veio/trama/torção/
fissuras), vértice só com tinta suave por material (`_tinta`),
normais suaves na lona e mais drapeado; pernas cruzam a y≈2,52
com amarração alongada a envolver cruzamento e cumeeira, ilhós
encostados à superfície da lona, cordas atadas ao topo das
estacas, cordas de cumeeira/bainha/bordas a coser as partes,
pedras sobre a bainha e sobre a corda de bainha, piso recolhido.
Medidas da folha e entrada sem haste central inalteradas.
Auditoria: 42 verificações OK (inclui tinta média, pedras sobre
as bainhas, ilhó encostado), 8 capturas com vista de perto nova,
headless 0 SCRIPT ERROR. Produção intacta.

## Novas texturas das amostras (2026-12-14, folha 389470_6_d67f.png)

Depois da análise das amostras geradas (madeira e pedra da folha
anterior liam como parede de tábuas/tijolos), o Marcelo gerou e
aprovou a folha `389470_6_d67f.png` (2048x2048, quatro amostras
grandes) e mandou aplicar. Recortes diretos, sem detalhe
procedural por cima, cor/contraste originais:

- **Madeira**: faixa de uma só vara entre as juntas (veio e nós
  ao comprido, eixo V do cilindro), espelho horizontal para a
  emenda na volta + mistura vertical.
- **Lona**: miolo liso abaixo das dobras desenhadas no topo da
  amostra (a dobra real vem da geometria drapeada), sem a grade
  de costuras que lia como azulejo.
- **Corda**: uma só corda da amostra, torção grande e legível,
  bordas nas linhas escuras entre cordas.
- **Pedra**: pedras redondas soltas com musgo (quarto da
  amostra, espelho 2x2), pedra de ancoragem e não muro.
- Terra procedural e ponta em anéis inalteradas (terra com o
  mesmo MD5). Emendas medidas: madeira 2,4, lona 0,8, corda 5,9,
  pedra 0,0 (em 255). Medidas 3,20 × 3,60 × 2,85, interior livre
  2,74, entrada sem haste central e peças conectadas inalterados.
  Auditoria: 42 verificações OK, ERROS=0, 8 capturas
  (iso/frente/lateral/interior/partes/escala/noite/perto)
  inspecionadas, headless da cena principal 0 SCRIPT ERROR.
  Produção intacta; aplicação no jogo base pendente de aprovação.

## Nós do topo fora da lona (2026-12-14, observação do Marcelo)

Ele não gostou dos dois nós no topo da barraca, um na frente e
outro atrás, porque atravessavam a lona. Causa: os A estavam em
z=±1,58, dentro do comprimento da lona (±1,80), e a esfera do nó
(centro y=2,64, raios 0,15×0,21×0,15) furava as duas águas perto
da cumeeira. Correção de construção, como numa tenda real: os A
passaram para fora das pontas da lona (z=±1,94), os nós amarram
pernas cruzadas + cumeeira fora do pano (esfera achatada em z,
0,14×0,20×0,13), a cumeeira sobra até ±2,02, a corda de
cumeeira ata de nó a nó sobre a lona, as varas laterais baixas
passam por fora da bainha (antes corriam sob o pano, x=±1,46
sobre as pedras) e as estacas junto às pernas vão para fora dos
dois lados (a de trás furava a água perto da bainha). Medidas
3,20 × 3,60 × 2,85, interior livre 2,74, entrada sem haste
central, texturas e peças conectadas inalterados. Auditoria: 47
verificações OK, ERROS=0 — inclui A fora das pontas da lona e
nenhum vértice dos nós acima da superfície drapeada (pior excesso
medido −0,030 m, ou seja folga), 11 capturas
(iso/frente/lateral/interior/partes/escala/noite/perto/trás/
topo/topo_tras) inspecionadas, headless da cena principal 0
SCRIPT ERROR. Produção intacta; aplicação no jogo base pendente
de aprovação.

## Aplicada no jogo base (2026-12-14, "Coloque no jogo base")

Construção posicionável do Livro de Sobrevivência, custo
**4 Madeira + 6 Folhas + 2 Pedra** (mais barata em madeira que
a Cabana 6+4; folhas para a lona, pedra para as âncoras — a
praia sul continua a cobrir machado/fogueira/cama). Construtor
de produção `scripts/tenda_improvisada.gd` (mesmas 5 partes
fundidas e texturas do laboratório, malhas em cache partilhadas
fantasma/sólida), integração em `scripts/placement.gd` pela
tabela de abrigos (Cabana/Tenda partilham encaixe da cama,
entrada livre, fade, calor e acordar):

- Fantasma verde/vermelho com a mesma geometria, validação com
  a pegada completa das espias/estacas (~4,90 × 5,40 m),
  rotação 0/90/180/270°, custo cobrado só ao Confirmar.
- Colisores nas águas, aba traseira em degraus, fiadas baixas e
  pés das pernas; entrada triangular sem haste central livre.
  Dois ajustes medidos com a cápsula real do Nino (escala 1,3,
  r=0,325, cabeça a 1,89 m): os colisores das pernas da frente
  são só os pés (o cruzamento visual fica sem colisor, senão a
  cabeça batia e ele não entrava) e os colisores das águas vão
  0,18 m para fora da lona (senão não havia corredor ao lado da
  cama). A lona desvanece com o Nino dentro.
- Cama ao comprido encostada à água oeste nas duas ordens: a
  tenda recolhe a cama já posta; o fantasma da cama roda
  sozinho para o encaixe ao entrar na pegada. Dormir dentro e
  acordar no corredor central; calor de abrigo à noite.
- Mover (com a cama dentro) e Remover com reembolso de metade
  do custo (2 Madeira + 3 Folhas + 1 Pedra; a cama fica) —
  pílulas contextuais para construções colocadas, que também
  passam a poder ser movidas/removidas (Cabana/Fogueira
  incluídas). Ícone no mesmo sistema desenhado em código.
- Save/load pelo formato placed existente; saves antigos sem
  tenda carregam intactos; missões inalteradas.

Auditoria `auditar_tenda_producao.gd`: 62 verificações OK,
ERROS=0 — Livro/custo/ícone, fantasma, rotação, cama nas duas
ordens, rota real de entrada, fade, calor, dormir/acordar,
save/load, mover com a cama, remover com reembolso, save
antigo; capturas fantasma/exterior/interior/noite/Mochila
inspecionadas. Validação no S24 pendente.
