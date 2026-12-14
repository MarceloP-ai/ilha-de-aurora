# Tenda improvisada — método por partes (laboratório, 2026-12-14)

Teste pedido pelo Marcelo: "vamos tentar outro método de criação de
estruturas". A folha dele (`386716_1_svgt.png`) já vem fatiada —
modelo completo + visão explodida em 5 partes — e cada parte foi
construída **separadamente**, como grupo próprio, e só depois
montada. Produção intacta; aplicação pendente de aprovação.

## As 5 partes (`laboratorio_visual/ilha/tenda_improvisada.gd`)

1. **EstruturaMadeira** — dois A com pernas cruzadas acima da
   cumeeira, cumeeira ao comprido a sobrar nas pontas, travessas,
   poste central da frente, varas laterais baixas e amarrações de
   corda (nó + duas voltas) nos cruzamentos.
2. **LonaVerde** — superfície drapeada em grelha sobre a cumeeira:
   barriga entre os dois A, dobras suaves, costuras e bainha por
   cor de vértice, aba traseira fechada a ceder para dentro,
   frente aberta. Material dos dois lados (interior visível).
3. **CordasAmarras** — 10 espias (laterais, cantos da frente e de
   trás) com estacas inclinadas contra a tração e nós.
4. **PedrasAncoragem** — pedras cinzentas low-poly a prender a
   bainha da lona dos dois lados e nos cantos.
5. **PisoTerra** — laje de terra batida arredondada com manchas;
   interior vazio.

Cada parte é **uma malha fundida com cor por vértice** (5 draw
calls), sem texturas extraídas: paleta amostrada visualmente da
referência. A vista explodida é só afastar os grupos
(`definir_explodido`), o que também abre caminho a montar a tenda
peça a peça em animação numa futura produção.

## Dimensões propostas

- Corpo: 3,4 m de comprimento × 2,9 m de largura da lona no chão.
- Cumeeira a 2,88 m, com barriga até ~2,71 m no meio; topo dos
  postes cruzados a ~3,22 m.
- Pegada total com espias/estacas: ~4,7 × 5,2 m (AABB medida).
- Cama de folhas (2,7 × 1,0 m) cabe ao comprido dentro, com
  ~0,7 m de folga nas pontas e corredor lateral à altura da cama.
- Nino (~2,59 m com cabelo) fica de pé no centro sob a cumeeira.
- Frente aberta em triângulo com poste central, como na
  referência (a entrada faz-se pelos lados do poste).

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_tenda_improvisada.gd`
(Xvfb 1280×720, opengl3): **ERROS=0** — 5 partes fundidas numa
superfície cada, AABB montada 4,67 × 3,37 × 5,21 m assentada no
chão, folgas da cama/Nino, explodido afasta e volta a montar
exacto, 7 capturas (iso/frente/lateral/interior/explodido/
escala/noite). Headless da cena principal: 0 SCRIPT ERROR.
Capturas inspecionadas; corrigidos no caminho: pedras ocas
(enrolamento invertido da esfera), lona escura com costuras em
grade, Nino deitado na vista de escala.

## Veredito: método por partes vs método das folhas

- **Por partes ganha** em estruturas montáveis: cada peça nasce,
  anima, troca ou parte-se sem tocar nas outras; a vista explodida
  e uma futura animação de construção saem de borla; sem atlas nem
  binários para subir; o drapeado da lona (barriga/dobras) só é
  possível porque a lona é geometria própria.
- **Folhas modelo+texturas ganha** em riqueza de superfície:
  tábuas, pedra, palha e hera da cabana têm detalhe pixel que a
  cor por vértice não alcança; para edifícios fechados e
  texturizados continua a ser o método certo.
- **Recomendação**: híbrido por tipo de objeto — estruturas
  improvisadas/montáveis (tenda, cerca, fogueira, andaimes) por
  partes com cor de vértice; edifícios e objetos de superfície
  rica (cabana, templo, rocha) pelas folhas. Se a tenda for
  aprovada, produção precisa ainda de: custo/receita, fantasma de
  posicionamento (mesma geometria por parte), colisores, calor de
  abrigo, save e decisão sobre o poste central vs entrada livre.
