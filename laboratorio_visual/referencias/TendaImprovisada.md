# Tenda improvisada — método por partes (laboratório, 2026-12-14)

Teste pedido pelo Marcelo: "vamos tentar outro método de criação de
estruturas". A folha dele (`386716_1_svgt.png`) mostra o modelo
completo e as **partes da tenda individualmente** (correção de
terminologia dele: não é "explodido", são só as partes mostradas
individualmente, para facilitar a montagem do modelo). Cada parte
foi construída **separadamente**, como grupo próprio, e só depois
montada. Produção intacta; aplicação pendente de aprovação.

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

## Dimensões propostas

- Corpo: 3,4 m de comprimento × 2,9 m de largura da lona no chão.
- Cumeeira a 2,88 m, com barriga até ~2,71 m no meio; topo dos
  postes cruzados a ~3,22 m.
- Pegada total com espias/estacas: ~4,7 × 5,2 m (AABB medida).
- Cama de folhas (2,7 × 1,0 m) cabe ao comprido dentro, com
  ~0,7 m de folga nas pontas e corredor lateral à altura da cama.
- Nino (~2,59 m com cabelo) fica de pé no centro sob a cumeeira
  e entra pelo centro da frente, sem haste a bloquear.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_tenda_improvisada.gd`
(Xvfb 1280×720, opengl3): **ERROS=0** — 5 partes fundidas numa
superfície cada, atlas de texturas ligado e UV por vértice em
todas as partes, corredor central da entrada livre de vértices da
estrutura abaixo de 2,30 m (sem haste central), AABB montada
4,67 × 3,37 × 5,21 m assentada no chão, folgas da cama/Nino,
partes individuais afastam e voltam a montar exato, 7 capturas
(iso/frente/lateral/interior/partes/escala/noite). Headless da
cena principal: 0 SCRIPT ERROR. Capturas inspecionadas: entrada
triangular livre com as escoras a convergir no vértice, costuras
da lona suavizadas depois da primeira captura (grade forte).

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
