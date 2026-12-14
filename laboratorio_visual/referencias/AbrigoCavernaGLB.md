# Abrigo em caverna GLB — teste Blender → Godot (2026-12-14)

Teste do método recomendado para estruturas orgânicas,
aprovado pelo Marcelo ("Sim"): modelar fora do Godot e
importar em GLB, em vez de montar a casca vértice a
vértice em GDScript. Laboratório apenas; produção
intacta e adoção do método pendente de aprovação.

## Pipeline

1. `tools/modelar_caverna_blender.py` (bpy 5.3.1
   headless): cubo com creases na base/cantos,
   subdivisão suavizada, deslocamento com ruído
   (contorno orgânico), cavidade interior e boca em
   arco cortadas com Boolean, decimação facetada
   low-poly. Arco de madeira, piso e pedras de borda
   separados por função. Medidas da folha
   `389627_9_1ya5.png` normalizadas na malha:
   4,60 × 4,80 × 3,80 m, entrada 2,90 m, interior
   4,20 m. Destinos de textura na UV2
   (x = região do atlas, y = modo, mesmos códigos do
   shader contínuo). Colisão simplificada proposta:
   5 caixas `-colonly` (paredes, fundo, teto, fachada
   sobre a entrada), corredor livre.
2. Exportação GLB glTF 2.0 sem Draco, texturas das
   amostras embutidas (o Godot extrai-as ao lado do
   GLB na importação), `.blend` editável ao lado com
   importador `keep` (não exige Blender na máquina).
3. `tools/renderizar_caverna_blender.py`: renders
   iso/frente/lateral em Cycles CPU para conferência.
4. No Godot, `AbrigoCavernaGLB.tscn` põe a peça única
   atual (código) ao lado da versão GLB e aplica a
   textura das amostras por cima em projeção
   triplanar contínua (`caverna_glb_continua.gdshader`,
   variante `_fade` para o Nino dentro), com o destino
   lido da UV2. A vista `glb_puro` mostra os materiais
   embutidos sem o shader do laboratório.

## Comparação medida (sonda `auditar_caverna_glb.gd`)

| | Atual (código) | GLB (Blender) |
|---|---|---|
| Triângulos (total) | 16.376 | 3.512 |
| Superfícies/draw calls | 4 | 5 |
| Casca | 11.234 tri, lisa | 1.600 tri, facetada |
| Arquivo | código GDScript | GLB 745.420 bytes |

Auditoria: **24 verificações OK, ERROS=0** (Xvfb
1280×720 opengl3) — importação, medidas, UV2 com
destinos exterior/interior, métricas, 5 proxies com
corredor livre, capturas comparativo/glb_iso/frente/
lateral/interior/parede/glb_puro/colisao. Cena
principal headless 120 frames: 0 SCRIPT ERROR.
Capturas em `~/workspace/godot/ilha-de-aurora-caverna-glb-*.png`,
inspecionadas.

## Veredito honesto

- O pipeline funciona de ponta a ponta e a forma lê
  mais rochosa/orgânica, com ~4,7× menos triângulos.
  Para estruturas orgânicas/escultóricas, modelar no
  Blender e importar GLB é o caminho; código continua
  melhor para estruturas retas/montáveis.
- Limites deste teste: o modelo foi gerado por script
  (não esculpido à mão), o tom lê mais claro/azulado
  que a peça em código, a entrada lê pior em sombra e
  o GLB pesa 745 KB quase só de texturas embutidas
  duplicadas das amostras. Ajustes de tom/escala e
  validação no S24 ficam para a adoção do método.
- Defeitos apanhados e corrigidos no caminho: casca
  deslocada por localização não aplicada (boolean
  cortava a região errada), slot de material vazio do
  Boolean (casca branca), UV2 ativa roubando a textura
  e destino em cor de vértice tingindo as pedras de
  vermelho no material embutido (passou para UV2).

## Auditoria de texturas (2026-12-14)

O Marcelo viu a madeira do arco sem textura. Causa: o
exportador glTF inverte o V de todas as UVs, por isso o
modo gravado na UV2 chegava ao shader como `1 - modo` e
**todos** os destinos caíam no ramo errado — madeira com
textura de musgo, casca com textura do piso, piso com
rocha do teto, pedras de borda com textura do piso e
interior sem rocha escura. Os materiais embutidos no GLB
(vista `glb_puro`) estavam certos; o defeito era só da
leitura da UV2 no shader do laboratório. Correção:
`modo = 1.0 - UV2.y` nos dois shaders GLB, com os pares
(região, 1-modo) de cada malha guardados na sonda contra
regressão. Segundo defeito: a deteção de interior falhava
o anel interno da fachada (~21% da área interior sem a
região 4); deteção corrigida no script de modelagem e GLB
reparado por `tools/corrigir_destinos_caverna_glb.py`
(casca desindexada, 44 triângulos marcados; GLB passa a
938.012 bytes, o `.blend` mantém a UV2 antiga até à
próxima exportação). Musgo da borda do teto reforçado e
tom do piso/pedras clareado. Vistas novas na sonda:
arco/piso/teto de perto.

## Remodelagem a partir da folha corrigida (2026-12-14)

Folha `389671_11_vlhd.png` (1536×2048), no formato de
máxima fidelidade: modelo montado em 4 vistas, partes
individuais com destino de textura, medidas e escala
(4,60 × 4,80 × 3,80 m, entrada 2,90 m, interior
4,20 m, Nino ~2,59 m), amostras seamless grandes
(teto/cobertura rocha azul-cinza, teto/detalhes pedra
com musgo, chão/piso pedra rústica clara,
estrutura/postes madeira rústica) e interior vazio com
área disponível para a cama de 2,70 m.

- `tools/extrair_texturas_caverna.py` atualizado para os
  recortes da folha corrigida (222×300 px por amostra);
  atlas e amostras regenerados com cor/contraste
  originais.
- `tools/modelar_caverna_blender.py` reexecutado
  (bpy 5.3.1 headless): casca orgânica oca em peça de
  contorno, arco/piso/pedras separados por função,
  5 proxies `-colonly` com corredor livre e proposta de
  desvanecimento da casca com o Nino dentro. GLB
  reexportado sem Draco: 717.264 bytes; o `.blend`
  passa a levar a UV2 já corrigida (sem o reparo
  posterior da auditoria anterior).
- Destinos auditados um a um na sonda (pares
  região/1−modo na UV2, guarda do flip de V do glTF):
  arco madeira (3,−1) + pedras base musgo (2,1), casca
  rocha azul-cinza (0,1) + interior rocha escura (4,1),
  pedras de borda musgo (2,1), piso pedra clara (1,0).
  Capturas iso/frente/lateral/interior/arco/piso/teto
  inspecionadas contra a folha.
- Auditoria: **34 verificações OK, ERROS=0** (inclui
  cama 2,70 m no interior 4,20 m, Nino 2,59 m sob a
  entrada 2,90 m e altura do arco 2,90 m); cena
  principal headless 120 frames: 0 SCRIPT ERROR.
  Produção intacta; aplicação no jogo base pendente de
  aprovação.

## Aplicacao no jogo base (2026-12-14)

A pedido do Marcelo ("Adicione ao jogo base"), a
caverna GLB da folha corrigida entrou em producao
com os padroes aprovados:

- Custo 8 Pedra + 4 Madeira + 2 Folhas, cobrado so
  ao Confirmar; entrada no Livro de Sobrevivencia
  depois da Tenda, icone no mesmo sistema desenhado
  em codigo (`icone_caverna.png`).
- Modelo de producao em `modelos/abrigo_caverna.glb`
  (copia do GLB do laboratorio), construtor
  `scripts/abrigo_caverna.gd`, shaders triplanares
  em `shaders/caverna_glb_continua*.gdshader`, atlas
  partilhado `materiais/texturas/caverna_atlas.png`.
- Fantasma com a mesma geometria do GLB (4 malhas),
  sem colisores; validacao com a pegada completa das
  pedras de borda (~5,35 x 5,35 m), sem base de
  relva de maquete; rotacao 0/90/180/270.
- Solida assenta com o topo do piso de pedra rente
  ao terreno (corpo y=0,94); 5 proxies `-colonly`
  com corredor da entrada livre; casca rochosa
  desvanece com o Nino dentro (uniform `alfa`).
- Cama ao comprido encostada a parede oeste nas
  duas ordens (a caverna recolhe a cama ja posta;
  o fantasma da cama roda sozinho para o encaixe),
  dormir/acordar no corredor leste e calor de
  abrigo a noite.
- Mover leva a cama dentro (proxies aninhados do
  GLB desligados recursivamente durante o mover);
  remover devolve metade (4 Pedra + 2 Madeira +
  1 Folhas) e a cama fica.
- Save/load pelo formato existente; saves antigos
  sem caverna carregam intactos; missoes
  inalteradas. Sonda
  `auditar_caverna_producao.gd` (Xvfb 1280x720).
  Validacao no S24 pendente.
