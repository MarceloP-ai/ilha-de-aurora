# Vilarejo medieval — zona inicial (2026-12-21)

Decisão do Marcelo: abandonar praia/premissa do naufrágio e
investir na temática medieval. O vilarejo da prévia isolada
(`vilarejo-medieval-previa`) entrou no jogo base como zona
inicial jogável.

- Boot: loading LUME → `scenes/vilarejo_medieval.tscn`.
  Nino (oficial de produção, escala 1.3) começa junto ao
  portão sul, de manhã, sem objetivos/missões: o jogador
  treina, compra, pesca e explora se quiser, em qualquer ordem.
- Banner híbrido de locais nomeados (arte do Marcelo,
  2026-12-23, após prévia na parede): Taberna do Lume
  (parede leste), Ferreiro do Rui (parede sul), Mercado
  (poste angulado), Lago e Píer (poste de madeira, com
  colisão), Portão Sul (parede) e Campo de Treino (cerca
  sul junto à entrada, 2026-12-24) têm placa de 5,2 m no
  mundo, texto largo sobre a madeira toda, fade por
  proximidade (<=9 m acende, >=12 m apaga, histerese, sem
  cooldown). Só a Catedral, onde a placa ocluía na
  prévia, mantém banner de topo menor (380 px) só ao
  entrar no interior, fica 2,2 s, rearma ao sair,
  cooldown de 20 s e fila de 1. Não é objetivo/missão,
  não bloqueia toque e o
  rótulo 3D do mesmo local some enquanto placa/banner está
  ativo, para o nome não duplicar.
- Fontes de época (2026-12-23, escolha do Marcelo):
  MedievalSharp nas placas, banner menor, rótulos 3D,
  títulos e logo; Alegreya Medium/Bold em diálogo,
  botões e HUD. Subsets pt-BR em base64
  (materiais/texturas/fonte_*.b64.txt), OFL 1.1 em
  ui/fontes/OFL.txt, fallback para ✕/emoji. Auditoria
  da vila 129/129 VM/Xvfb, acesso 70/70, atlas/export
  25/25, capturas locais 252–265.
- Conteúdo: praça/mercado/fonte, catedral acessível,
  Taberna do Lume acessível, loja/forja do Rui, treino com
  arco, 12 casas, lago escavado, muros/portão, vegetação,
  animações ambientais e ciclo dia/noite com relógio.
- NPCs: exatamente 4, modelados um a um pelo método do
  Nino — Rui, o ferreiro (nº 1), rotina diurna de 28 s,
  fecho 17:30, sono 21:00–05:30, diálogo/reparo só em
  horário de trabalho; o Dono da Taberna (nº 2, sem nome
  definitivo, modelo aprovado da prévia, cabeça do tamanho
  da do Nino), que abre/prepara de manhã, trabalha balcão/
  cozinha/despensa de dia, atende o movimento do fim da
  tarde, fecha às 21:00, dorme no quarto 4 e reabre ao
  amanhecer; o Dono do Mercado (nº 3, abaixo); e o
  Instrutor de Treino (nº 4, abaixo); e o Guarda do
  Portão (nº 5, abaixo). Diálogo/
  economia da taberna: refeição quente 8◉ (+45 vida/+55
  energia), quarto 12◉ (tudo cheio, quarto 1), descanso
  curto na lareira 4◉ (+20/+45); sem cobrança dupla, sem
  moedas insuficientes, sem serviço com a taberna
  fechada/dormindo. Diálogo não avança objetivo.
- Sistemas de produção reaproveitados
  (`scripts/vilarejo_sistemas.gd`): som, modo foto, prova
  de aparelho, Mochila organizável, Configurações/
  acessibilidade e save.
- Save: mesmo `user://ilha_save.cfg`, versão 4. Save
  antigo da ilha (v3 ou anterior) migra automaticamente:
  todas as secções ficam preservadas como `legado_*` e o
  jogador começa no portão sul; settings em
  `user://ilha_settings.cfg` intactos. `config/name`
  interno continua "Ilha de Aurora" para não esconder
  dados. A ilha antiga fica arquivada no código
  (`scenes/main.tscn`), fora do caminho inicial.
- Arco: mira com tremor e nível persistente no save v4
  (save antigo sem os campos começa Nv.1/0 XP; nível alto
  antigo não é rebaixado). Compensação ativa
  (2026-12-24): arrasto de dedo/joystick ajusta e segurar
  Respirar (toque mantido ou tecla R) firma a postura —
  tremor −35% no Nv.1 até −60% no Nv.10, dreno extra de
  energia 7,0→3,5/s, fôlego 2,2→4,0 s e recarga
  3,0→1,8 s conforme o nível; sem regenerar energia
  mirando. Treino dá pouco XP (centro 4, anéis 3/2/1,
  boneco 2) e só sobe até ao Nv.3 (aula do instrutor não
  fura o teto); subir pede 30 XP no Nv.1 e +25 por nível
  até ao Nv.10. Caça/combate futuros (hooks registados,
  sem inimigo/caça agora) pagam 18/30/25/45 XP por
  acerto/abate e são o caminho do Nv.4 ao Nv.10. Tremor
  cai com o nível e sobe com distância, energia baixa,
  desgaste e fadiga de segurar; botão cancela a mira.
- Auditoria: `--rapido` na cena do vilarejo (118 checks, relatorio.json),
  `--acesso-mapa` (travessia completa do Nino: BFS 0,25 m
  do portão sul, 70 áreas, fechados intencionais, bolsos
  e 10 rotas andadas com joystick ida e volta),
  `--integracao` no boot completo (sistemas/save/painéis/
  captura) e `tools/auditar_loading.gd -- --rapido` (CI).
- Peixes e pesca (2026-12-21): 16 peixes animados no lago
  em 5 espécies (lambari prateado em cardume, tilápia
  verde-oliva, carpa dourada, bagre escuro de fundo, truta
  arco-íris rara), rotas curvas dentro do lago evitando
  píer/barco/roda do moinho, cauda balançando, sombra/
  ondulação e salto ocasional com respingo. Vara grátis no
  suporte do píer (placa PESCA, repõe iscas até 3; Dono
  vende 5 iscas por 3◉). Botão Pescar só no píer/margem:
  lançar boia, espera, fisgada com ❗/som/vibração e janela
  de toque, minijogo de tensão (marcador na zona verde,
  2-4 puxões conforme a espécie, 2 erros escapam),
  cancelar claro (recolher antes da fisgada devolve a
  isca). Captura com espécie/peso variados vai à Mochila
  (comer dá vida/energia) e vende ao Dono da Taberna só
  com a taberna aberta, preço por espécie+peso, sem
  pagamento duplo. Pesca Nv.1-10 persistente no save v4
  (25 XP p/ Nv.2, +20/nível; janela de fisgada e zona
  verde crescem, peixe raro fica mais provável); save
  antigo sem pesca começa Nv.1/0 XP e a ordem antiga da
  Mochila ganha os itens novos no fim. Capturas 147-153
  em `capturas/` (`--pesca`).
- Peixes remodelados (2026-12-21, ordem "Melhore a
  modelagem dos peixes, textura e modelo"): corpo
  fusiforme em volumes escalonados (focinho/cabeça/
  guelra/ombro/meio/trás/pedúnculo, crista do dorso,
  barriga clara), olho íris+pupila, boca+lábio, dorsal/
  anal/pélvicas/peitorais (pivôs que batem) e cauda
  bifurcada ou em leque (tilápia/bagre) em pivô; textura
  procedural por espécie gerada em código (sem arquivo
  novo no APK): gradiente dorso/barriga, escamas em arco
  (grandes na carpa, finas no lambari), 5 listras da
  tilápia, faixa prateada do lambari, faixa rosa+manchas
  da truta, marmoreado do bagre (bigodes longos+curtos;
  barbilhões na carpa). Emissão com a própria textura
  levanta a leitura sob a água dia/noite; captura
  pendurada bate cauda/peitorais. Rotas/pesca/economia/
  XP/save intactos. Auditoria 109/109 VM/Xvfb, pior setor
  55.529 tris (inalterado), estado mais caro 59.741/60
  mil. Capturas 154-158 antes/depois (`--peixes`).
- Peixe x barquinho corrigido (2026-12-21, reportado pelo
  Marcelo): a exclusão do barco era um círculo de 2,0 m no
  centro e a proa chega a 2,45 m, por isso o peixe passava
  pela proa. Agora a colisão é a caixa orientada do casco
  inteiro (popa/proa/bordas) expandida pelo meio comprimento
  de cada peixe + 6 cm, com desvio por tentativas de curva,
  salto só longe do casco, separação entre peixes e boia
  fora do barco. Auditoria 110/110 VM/Xvfb: 180 s de rotas
  amostradas, folga mínima corpo-casco 0,060 m, distância
  mínima entre peixes 0,387 m, pior setor 55.529 tris.
  Capturas 159 antes/depois (`--barco-peixes`).
- Água do moinho corrigida (2026-12-24, pedido "De uma
  olhada na água do moinho"): queda antiga era caixa opaca
  de tecido à frente da roda terminando no ar e espuma
  orgânica flutuando ~0,85 m acima do lago (alfa do tinte
  não ligava transparência). Fluxo novo contínuo/animado
  com o shader da fonte: boca na parede, superfície da
  calha, queda curva no balde superior do lado que desce,
  pás largas 0,78 m entre dois aros, lâmina molhada nas
  pás, respingo de 34 gotas, filete de saída e espuma/
  ondulação quebradas a 0,035 m sobre a superfície do
  lago; cavalete em A fora do plano de giro (folga
  0,20 m) e peixes seguem desviando da roda. Auditoria
  139/139 VM/Xvfb (check `moinho_agua_fluxo`), capturas
  283-288 antes/depois (`--moinho-agua`).
- Dono do Mercado, NPC nº 3 (2026-12-22, ordem "Pode
  colocar ele no jogo base"): modelo aprovado da prévia
  (`dono-mercado-previa`, nota cega 8,1) integrado sem
  regredir cabeça/cabelo/perfil/gesto — 2,70 m, cabeça
  1,120×1,074×0,916 m (= Nino), 294 caixas/2.178 tris/
  88 nós (ArrayMesh fundido por pivô+destino+cor com
  faces internas/inferiores removidas; mesmo método
  aplicado ao Rui, 1.352 tris), 10 destinos de cor
  chapada, camisa mostarda, avental listrado creme/
  vermelho, bolsas no cinto, balança de latão no balcão
  da barraca de pães. Rotina: acorda 05:30, destranca a
  caixa do dinheiro e descobre a barraca (abre 06:30);
  de dia vende/pesa na balança/arruma barracas e caixas
  em ciclo de 56 s; 17:30 recolhe, cobre a barraca com
  lona listrada, tranca a caixa, atravessa a praça,
  entra na casa do mercador (10,3,-7,4), janta e dorme
  ~20:00–05:30; ao amanhecer reabre. Limite honesto: as
  12 casas não têm interior acessível — ele entra pela
  porta oeste e dorme dentro sem interior detalhado,
  com Zzz legível à porta; o prompt de dormir só aparece
  em frente à porta (bater à porta), nunca através da
  parede. Economia sem duplicar a taberna: vende pão
  rústico 5◉, fruta da estação 4◉ e 6 flechas de treino
  6◉; compra produtos (pão/maçã/fruta/flor 2◉, bolo/
  cerâmica 5◉, tecido 6◉); peixe e iscas continuam só
  na taberna, reparo só no Rui. Sem cobrança dupla, sem
  compra sem moedas, sem serviço fechado/dormindo.
  Diálogo não avança objetivo. sem regredir saves avançados. Save v4 guarda
  `merc_conhecido`/`merc_compras`/`merc_vendas`; save v4
  antigo sem os campos abre com padrão seguro
  (false/0/0). Orçamento: vegetação aparada (lâminas/
  folhas), tampas inferiores de cilindros verticais
  omitidas e faces internas dos NPCs removidas mantêm o
  pior setor dentro de ~60 mil tris. Auditoria então 114/114
  VM/Xvfb (modelo/rotas/diálogo/economia/noite/
  amanhecer/toque real novos), integração e loading
  50/50. Capturas 160-167 em `capturas/`
  (`--dono-mercado`).
- Instrutor de Treino, NPC nº 4 (2026-12-23, ordem
  "Adicione o instrutor como NPC nº 4"): modelo aprovado
  da prévia após correções de cabeça achatada, cabeça no
  tronco, sem pescoço e proporções — 2,72 m, cabeça
  1,126×1,072×0,916 m (= Nino), cabelo grisalho 0,267 m
  acima da pele sem franja, tapa-olho, barba no maxilar,
  gibão verde acolchoado, couraça, ombreira, apito e
  espada de treino de madeira sem duplicar. Dia no campo
  em ciclo de 64 s (observa/instrui/guarda/apita entre
  posto, bonecos e canto do arco, entrada livre) e reage
  a acertos de espada/arco/esquiva do Nino. Diálogo livre
  sem objetivo: dicas de espada/arco/esquiva grátis e
  aula guiada opcional 6◉ + 10 energia que firma a
  postura por 3 min (tremor da mira −20%), sem vender
  nível/XP, sem cobrança dupla/dívida. 17:30 apita o fim,
  confere o suporte, vai para casa (10,5,-14,5), come e
  dorme; prompt só à porta, insistir reage sem cobrar;
  05:30 acorda e reabre o campo às 06:30. Save v4 guarda
  `inst_conhecido`/`inst_aulas`; save antigo abre com
  padrão seguro (false/0). Capturas 267–269 (`--treino`).
- Guardas do Portão em turnos (2026-12-24, ordens
  "Adicione o guarda como NPC nº 5" e "Adicione os 2
  guardas com troca de turno"): azul manhã 06:30–14:30
  (alabarda), verde tarde 14:30–22:00 (elmo fechado,
  lança+escudo), bordô noite 22:00–06:30 (barbudo,
  besta+aljava); folhas do ZIP de variantes traduzidas
  pelo método do Nino, prévia auditada modelo/texturas
  49/49, cabeça tamanho Nino, sem pescoço, armas sempre
  nas costas e mãos livres. Ciclo de 64 s de serviço
  (vigia postos oeste/leste, patrulha, inspeção, rua,
  saudação ao Nino; spawn e faixa central livres,
  prompt só a ≤2,15 m). Troca às 06:30/14:30/22:00:
  quem entra acorda 1 h antes, vem de casa, espera no
  posto leste, saudação/chaves frente a frente com quem
  sai no posto oeste e só depois quem sai recolhe —
  posto nunca vazio. Casas sem interior detalhado: azul
  camponesa a leste da rua do portão (porta 4,55,24),
  verde artesão a leste dela (porta 10,85,24,4), bordô
  burguesa a oeste (porta -13,95,27,5); fora de turno
  come/dorme em casa (malhas ocultas, Zzz/prompt só à
  porta, insistir reage sem cobrar). Tocha do verde
  desde as 17:30 e do bordô toda a noite. Diálogo de
  cada turno livre, sem objetivo/pedágio: orientações,
  aviso fora dos muros/espada dentro dos muros,
  cumprimentar/despedir, ✕ Fechar, tudo grátis. Save
  v4 guarda os três `*_conhecido` com migração segura.
  Auditoria da vila 146/146 VM/Xvfb, texturas 45/45,
  capturas 290–295 (`--guarda`).
- Acesso ao mapa auditado (2026-12-22, ordem do Marcelo
  "Ande pelo mapa com o Nino"): antes 56/70 áreas — galeria
  da catedral, adega da taberna e andar superior do Rui
  inalcançáveis a pé (escadas encravavam no limiar/patamar),
  margens do lago/cantos/frentes fechados pela grade de
  navegação de 1 m no passo fino, cantos das casas/moinho/
  torre e cercas de quintal atravessáveis, Nino andava
  sobre a água ao lado do píer. Correções: escadas livres
  até ao patamar, passo fino sem grade (NPCs mantêm AStar),
  pegada retangular das casas/anexo/escada externa, portões
  nos quintais, moinho/torre sólidos, faixa do píer igual
  ao deque, portal da catedral e obstáculos do treino
  legíveis, grade espacial de obstáculos. Depois: 70/70
  áreas, 20 fechados intencionais fora de alcance (casas
  sem interior, lago, fonte, torre, moinho, muros), sem
  bolso livre grande (margem SE fechada por lago/anexo/
  muros é intencional), 10 rotas joystick ida e volta sem
  prender nem entrar na água, salto máx 0,83 m (deque do
  píer). Auditoria 118/118 VM/Xvfb, pior setor 56.234,
  capturas locais 215-222 (mapa de rotas antes/depois).
- Balança C do Dono do Mercado integrada (2026-12-22,
  ordem "Pode colocar a balança C no jogo base"): leitura
  da prévia refinada traduzida para caixas leves/ArrayMesh
  do método Nino (53 caixas/570 tris/6 malhas, destino
  metal/madeira de produção, escala 0,72 no balcão real,
  pratos compensam o travessão, colisão sobre o balcão),
  sem mudar rotina/diálogo/economia. Faces internas das
  malhas fundidas da praça removidas compensam o custo:
  pior setor 55.874, pior estado 59.624 tris. Auditoria
  119 checks VM/Xvfb (gesto pesar 25 fases sem interseção
  mão/saco/peso × pratos/pesos), capturas locais 223-226
  (`--balanca-c`).
- Prova no S24 pendente: FPS/toque/legibilidade não estão
  provados por VM/Xvfb.
- Performance da zona inicial otimizada (2026-12-22, ordem
  "otimizar agora falo em melhorar a performance do game"),
  sem mudar visual/mecânica: cache de materiais idênticos
  (emissivos/transparentes mutados fora do cache), sombra
  direcional 130→58 m, far da câmara 320→110, luzes da
  noite/interiores invisíveis quando apagadas, ciclo visual
  a 12 Hz, animações visuais a 30 Hz, peixes longe do lago
  a 10 Hz com delta acumulado, culling por distância 52 m
  só em modo jogo (malhas grandes fora), prompt sem
  reescrever texto igual. Perfil VM/Xvfb antes→depois
  (`tools/perfil_performance_zona.gd`, render software, não
  é FPS do S24): materiais únicos 926→436, objetos
  8.147→7.658, memória 143,0→139,8 MB; draw calls portão
  788→714, praça dia 1.528→1.334, lago 1.544→1.264, praça
  noite 1.595→1.419; primitivas/frame portão
  166.548→149.533, praça dia 273.761→267.838, lago
  249.328→208.694, praça noite 284.862→267.662. Tempo de
  frame VM sem ganho mensurável (llvmpipe); ganho esperado
  no S24 é CPU/draw calls/luzes, a provar no aparelho.
  Auditoria 120 checks VM/Xvfb (novo check
  `performance_zona`), pior setor 55.874 tris.

## Respiro visual (2026-12-22, ordem do Marcelo)
Aplicado o respiro parcial aprovado em prévia: rótulos de ofício/lugar por
proximidade (10 m, histerese 1,5 m), sem objetivo ativo; festões 13→7
bandeirinhas; lampiões da praça 7→5; bancos 6→5; floreiras 5→3; flores da
praça pela metade; lírios do lago 5→3; luz noturna secundária −22%
(1,3→1,014); copas −12% só nos acentos junto a rotas/câmara; 6 barracas
recuadas 0,35 m da fonte (posto/balança/caixa/placas do Dono do Mercado
acompanham). Edifícios, treino, lago, catedral e NPCs intactos.
Auditoria da vila 122/122 VM/Xvfb, acesso 70/70, capturas 228–230.


## Sem objetivos — liberdade e preparo futuro (2026-12-23)

Decisão do Marcelo: não há objetivos/missões no jogo. HUD,
marcador, seta, cadeia taberna → mercado → catedral → Rui →
treino → portão, gating e recompensa por objetivo foram
removidos. O jogador treina, compra, pesca e explora se
quiser. NPCs, economia, treino, arco, pesca e níveis
persistentes continuam. Save antigo com campo `objetivo`
carrega ignorando/limpando esse campo, sem perder moedas,
inventário ou níveis; saves novos não gravam objetivo.

Design futuro registrado, sem implementar agora: mais à
frente o jogador enfrentará inimigo e ter treinado ou não
— junto de equipamento/preparo — impactará a dificuldade
da batalha. Nenhum inimigo/combate novo foi adicionado
nesta mudança.

## Ajustes de HUD (2026-12-24, ordem do Marcelo)

Aplicada a prévia aprovada: topo esquerdo único com
vida/energia/moedas e barras (sem "Livre"; desgaste só
aparece a partir de 50%), faixa de treino fina e recolhível
só perto do campo (expande ao mirar, sem virar rastreador de
missão), molduras com chanfro mínimo (raio 5), troca de arma
Espada/Arco segmentada acima e separada do Atacar maior e
isolado, botões de 68 px com gap, contextuais na mira
(Atacar/Esquiva/troca somem; ficam Atirar, Respirar laranja e
Cancelar), relógio com selo DIA/ENTARDECER/NOITE/AMANHECER e
estado da loja sincronizado com hora e rotina do Rui (nunca
"Loja aberta" às 22:00), rótulos do mundo com outline 22 e
sem números 3/6/9 m soltos no chão (ficam as linhas), escala
de texto 115/130% também no HUD da vila. Auditoria da vila
137/137 VM/Xvfb (novo check `hud_ajustes`, toque real com
troca de arma), acesso 70/70, capturas locais 273–276.
VM/Xvfb não é prova no S24.

## Novo diálogo (2026-12-24, ordem do Marcelo)

Layout da imagem de referência aplicado aos 7 NPCs: faixa
inferior translúcida em gradiente com recorte/feather à
esquerda, nome MedievalSharp centrado, subtítulo de
função/turno, corpo Alegreya paginado (toque no corpo
avança, indicador Continuar), respostas à direita com
máximo de 4 opções e alvos de 52 px (60/68 px em texto
115/130%), preço alinhado à direita (vermelho/esmaecido
sem moedas ou indisponível, sem cobrar), Fechar/Sair no
canto substituindo Despedir-se e nunca cobrando. Joystick
mantém posição/raio/deadzone, fica acima da faixa
esmaecido (~55% de brilho, dessaturado) durante a conversa
com o vetor cancelado ao abrir, e volta ao normal ao
fechar. Em 640 px as opções viram grade deslocada para
x>=112, fora da área do joystick, com Fechar/Sair na grade.
Textos, preços e rotinas intactos. Auditoria da vila
147/147 VM/Xvfb (novo check `dialogo_novo_layout`, toque
real compras/fechar sem dupla cobrança), acesso 70/70,
capturas locais 296-298 (`--hud`). VM/Xvfb não é prova
no S24.

## Nino camponês da época (2026-12-27, ordem do Marcelo)

Visual do Nino substituído pelo camponês medieval aprovado
em prévia (`nino-campones-previa`, melhorias aplicadas):
identidade preservada (cabeça/cabelo em mechas/rosto/lenço
laranja em V, sem pescoço, altura visual 2,49 m a escala
1,3), túnica verde-musgo em camadas com lateral em três
valores, camisa/avental de linho gasto, amarração, cinto de
couro com fivela, calça russet escura, faixas nas pernas,
botas de dobra, alça fina, alforje, bolsa, odre, rolo de
cobertor, bainha de faca, colher e machadinha de trabalho
na mão direita. Método campeão: atlas procedural 512 em
grandes zonas gerado em código (sem arquivo novo no APK),
6 materiais, fusão por pivô + material em ArrayMesh —
154 caixas → 25 superfícies (23 fundidas + olhos/
sobrancelhas nos nós de produção), 1.848 triângulos.
Cotovelo novo com dobra leve constante e machadinha
inclinada para não tocar o chão em repouso/passada; ela
some quando espada, arco em mira ou vara estão na mão
(sem duplicar arma). Gameplay, HUD, rotinas, animações,
colisão, escala e save intactos — só o visual muda, sobre
os mesmos pivôs. Auditoria da vila 147/147 VM/Xvfb,
acesso ao mapa 70 alvos/0 falhas, auditoria própria
`tools/auditar_nino_campones.gd` 16/16, capturas locais
299-301 (`tools/capturar_nino_campones.gd`). VM/Xvfb não
é prova no S24.

## Corvo companion (2026-12-27, ordem do Marcelo)

Corvo da prévia isolada aprovado (nota interna ~8,1/10)
integrado como companion leve, sem combate: asset como
está em `modelos/corvo_companion.glb.b64.txt` (texto para
push/CI sem binário, sha256 GLB `92854521`, include_filter
`*.b64.txt` já no preset; GLB/atlas/emissivo locais em
`modelos/` como fonte idêntica), 7 superfícies, 1 material,
828 tris, clips idle/caminhada/ataque (dano/morte sem uso),
Nearest, alpha cutout binário, emissivo âmbar de
olhos/ritual isolado. Acompanha o Nino pousando em 28
pontos reais próximos (postes de lampião/placa, galhos,
cumeeiras), voa entre pontos em arco com o clip ataque
(asas abertas, só visual), às vezes desce ao chão e
caminha perto dele, e reage ao ataque do Nino abrindo as
asas sem causar dano. Sem colisão (nunca bloqueia
rota/NPC/porta), sem prompt/diálogo/objetivo, sem chave
nova de save; em interiores (catedral/taberna/forja)
espera pousado lá fora. Noite: fill frio baixo (0,38, sem
sombra) preso ao corvo separa a silhueta do fundo.
Orçamento do pior setor 61,5 mil → 62,4 mil tris pelos
828 tris do companion. Auditoria vila+corvo 156/156
VM/Xvfb (checks `corvo_*`: asset, pontos, sem colisão,
voo, caminhada no chão, reação sem dano, espera em
interior, fill de noite, draw calls delta 16), acesso
70/70, capturas locais 308-313 (`--corvo`). VM/Xvfb não
é prova no S24.

## Cidadãos comuns com variantes (2026-12-28, ordem do Marcelo)

Protagonista Camponês da prévia isolada integrado como
**cidadãos comuns do vilarejo com variantes** — Nino
continua protagonista; os 7 NPCs + Mercador + Corvo
intactos. Asset como está em
`modelos/cidadao_campones.glb.b64.txt` (sha256 GLB
`f7c674ed…`, include_filter `*.b64.txt`; GLB/atlas/emissivo
locais em `modelos/` como fonte), 7 superfícies, 1 material
por variante, 1.080 tris cada, clips idle/caminhada em uso
(ataque/dano/morte sem uso), Nearest com mipmaps, alpha
cutout binário, amuleto âmbar emissivo partilhado. Sistema
separável em `scripts/cidadaos_vilarejo.gd` (gancho mínimo
em `vilarejo_medieval.gd`); atlas por variante gerado por
`tools/gerar_atlas_cidadaos.py` (recolor por tile
preservando luminância) e carregado como
`modelos/cidadao_campones_atlas_<nome>.png.b64.txt`.

Quatro moradores, pessoas distintas: **Raimundo** (casa
camponesa norte, escala 0,96, com alforje, cores originais
linho/ardósia), **Anselmo** (casa de artesão norte, 0,93,
sem alforje, túnica verde-musgo/terracota, cabelo preto),
**Baltazar** (casa burguesa sudoeste, 0,91, com alforje,
túnica azul/couro, lenço vermelho escuro, cabelo grisalho)
e **Lourenço** (casa camponesa sul, 0,98, sem alforje,
túnica mostarda/verde escuro, cabelo ruivo). Foice e lenço
estão fundidos no GLB (braço/tronco) e não saem sem
reconstrução; alforje é nó próprio e varia. Rotinas
distintas derivadas do relógio (função pura de
`ciclo_hora`, sem chave nova de save v4): saem de casa de
manhã, cumprem postos em mercado/praça/forja/lago/taberna
com rotas amostradas livres, recolhem à noite em casa
(invisíveis, sem prompt). Diálogo curto por morador no
painel partilhado (MedievalSharp/Alegreya, Fechar/Sair sem
custo), sem comércio, preços ou objetivos. Orçamento do
pior setor: taberna/catedral 60→61,8 mil, Rui/ferreiro
61,5/62,4→63,6 mil tris (máx. 2 cidadãos × 1.080 tris no
setor da forja, amostrado). Auditoria vila+cidadãos
157/157 VM/Xvfb (`--cidadaos`: variantes, rotinas
manhã/meio-dia/tarde/entardecer/noite, rotas/colisão
amostradas, diálogo dos 4 sem cobrar, save derivado, noite
recolhidos, draw calls), `--rapido` 147/147, acesso mapa
70/70, Mercador 155/155, Corvo 156/156, capturas locais
320-327. VM/Xvfb não é prova no S24; sem APK/ZIP nesta
etapa.

## Lobo da entrada — removido (2026-12-31)

Por ordem do Marcelo ("Vamos retirar o lobo da entrada do vilarejo"), o encontro do portao sul foi retirado: bolsao sul limpo, sem spawn/comportamento de lobo na entrada, arvores do bolsao mantidas. A alcateia da floresta (covil) e a caca as ovelhas selvagens nao mudam; save v4 intacto (o lobo do portao nunca teve chave propria). Auditoria `--lobo` agora confirma a ausencia. Historico do encontro abaixo.

### Historico (2026-12-28)

Inimigo inicial integrado por ordem expressa do Marcelo
("Vamos adicionar o lobo e o comportamento dele"), Nino
protagonista e cidadaos/Mercador/Corvo/NPCs intactos, sem
objetivo/missao/marcador e sem loot. Asset como esta em
`modelos/lobo_floresta.glb.b64.txt` (sha256 GLB
`42cb86d1…`, include_filter `*.b64.txt`; GLB/atlas/emissivo
locais em `modelos/` como fonte), 7 superficies, 1 material,
648 tris, escala 0,82 (1,39 m de altura), clips
idle/caminhada/ataque/dano/morte em uso, Nearest com
mipmaps, alpha cutout binario, emissivo isolado nos olhos
ambar (reforcado a noite). Sistema separavel em
`scripts/lobo_floresta.gd` (ganchos marcados "Lobo" em
`vilarejo_medieval.gd`).

Territorio: bolsao de floresta fora do portao sul
(x -6,2..6,2, z 30,45..34,6, com 4 arvores novas nas
bordas); o muro em z=30 so abre no vao do portao. Um lobo
so: patrulha 5 pontos a 1,6 m/s farejando 3,5 s em cada
um, alerta a <=9 m (11 m a noite) parando e encarando com
aviso, persegue a 4,6 m/s se o Nino insistir a <=6,5 m
(7,5 m a noite) por 0,8 s ou chegar a <=4 m, investe com
preparo legivel de 0,55 s a 7,5 m/s causando 12 de dano
(vida existente, recuo, invulnerabilidade de 0,9 s) e
recua 1,1 s entre investidas. Recuar para >11 m (13 m a
noite) por 1,5 s ou voltar para dentro dos muros acalma:
volta a patrulha, nunca entra no vilarejo. Derrota do
Nino: acorda junto ao portao sul com 55 de vida, sem
perder itens nem save, sem gore. Dano ao lobo (vida 100):
espada 34, flecha 40 com XP de combate 25 (arco mira o
lobo fora do campo de treino; guarda nao repreende fora
dos muros), clip dano com recuo; morte com clip morte,
some sem gore e renasce no dia seguinte (ciclo_dia) ou
apos 300 s reais. Sem chave nova de save v4 (carregar
encontra o lobo vivo no territorio). Auditoria VM/Xvfb
`--lobo` 162/162 (territorio/rotas, patrulha, alerta,
acalmar ao recuar, perseguicao, ataque/dano Nino, espada,
flecha, morte/renascimento, derrota, noite territorial,
save derivado, NPCs intactos, draw calls), capturas
locais 334-337; regressao `--rapido`, `--cidadaos`,
`--acesso-mapa`, `--mercador-viajante` e `--corvo` na
mesma passada. VM/Xvfb nao e prova no S24; sem APK/ZIP
nesta etapa.

## Kit de armas e ferramentas (2026-12-28)

Integrado por ordem expressa do Marcelo ("Pode colocar no
jogo base" + compra no Mercador e forja no ferreiro), kit
aprovado ~8,7/10, sem floresta/cervo/furtivo/combate da
previa. 9 itens tier basico/floresta em
`modelos/kit_*.glb.b64.txt` + `kit_atlas_armas.png.b64.txt`
(include_filter `*.b64.txt` ja no preset; GLB/PNG locais
como fonte): espada curta de ferro 276 tris, machado 276,
clava 324, arco curto 288, aljava 264, flecha 144,
picareta 252, machadinha 240, pa 312; 2-3 superficies,
1 material/atlas 1024, Nearest, alpha binario, emissivo
zero, pivo no centro do grip (+Y trabalho, +Z fio/barriga;
aljava face das costas; flecha +Z ponta). Sistema
separavel `scripts/kit_armas.gd`.

Obtencao sem objetivo/missao/marcador, so itens do kit:
compra pronta no Mercador viajante (dias 1/4/7..., opcao
"Ver armas e ferramentas", paginas de 4) ou forja no Rui
(loja aberta de dia, opcao "Forjar armas e ferramentas")
por ~58% do preco do Mercador -- ferro/madeira da oficina,
sem material do jogador nem mineracao inventada; paga-se
com a rotina/horario do ferreiro. Referencia: refeicao 8,
quarto 12, aula 6, reparo 5, moedas iniciais 30.
Precos Mercador/forja: espada 120/70, machado 105/62,
clava 55/32, arco 95/55, aljava 45/26, flechas x12 30/18,
picareta 85/50, machadinha 60/35, pa 70/40. Sem saldo nao
debita; item ja possuido nao cobra de novo (flecha repete
o maco de 12); compra/forja equipa logo mao/arco.

Uso: equipar pela Mochila (toque no item, marca de
equipado) ou botoes Espada/Arco; espada/arco/aljava do kit
substituem os de treino quando possuidos, flecha do kit
visivel na mira e no voo, aljava nas costas com arco.
Dano/energia/duracao: espada 34/8/0,48 s, machado
44/12/0,64 s (lento), clava 26/7/0,44 s com recuo maior no
lobo, machadinha 22/7, picareta 18/9, pa 16/9, flecha 40.
Ferramentas ainda sem coleta (sem mineracao/corte/dig):
equipaveis com ataque generico coerente. Botoes de combate
tambem aparecem perto do lobo fora do portao sul (toque).
Posse em `zona_inventario` (kit_*) e equipado em
`item_equipado`: campos opcionais do save v4, save antigo
carrega sem itens; mochila 14->23 itens com migracao da
ordem guardada. Auditoria VM/Xvfb `--kit-armas` (assets,
compra sem/com saldo, repetido, forja sem/com custo,
equipar os 9, troca, mira, ataque, dano no lobo
espada/clava/flecha, dialogos loja/forja, save round-trip
e antigo), capturas locais 338-348; regressao `--rapido`,
`--cidadaos`, `--mercador-viajante`, `--corvo`, `--lobo`,
`--acesso-mapa` na mesma passada (numeros no commit).
VM/Xvfb nao e prova no S24; sem ZIP/APK nesta etapa.

Roteiro S24 curto: comprar 1 item no Mercador num dia de
aparicao (sem saldo recusa, repetido nao cobra), forjar 1
no Rui de dia e tentar a noite (fechado), equipar cada
ferramenta pela Mochila, trocar Espada/Arco, mirar com
flecha visivel e atirar no alvo e no lobo, bater no lobo
com espada/machado/clava vendo dano/recuo e botoes de
combate perto dele, fechar/reabrir e conferir posse,
equipado e moedas; FPS/termal na praca e no treino.

## Escudo de carvalho + bloqueio (2026-12-29)

Ordem expressa do Marcelo ("Adicionar escudo ao kit e ao
jogo"): 10o item do kit, mesmo padrao (tabuas verticais de
carvalho com veio e curva real, aro de ferro segmentado,
umbo volumetrico com cravo de bronze, 6 rebites, borda
inferior reforcada, alca interna de couro; 4 superficies,
1 material/atlas 1024 inalterado, 360 tris, 0,837x1,084x
0,297 m, pivo no centro da empunhadura interna, emissivo
zero). Asset em `modelos/kit_escudo_carvalho.glb.b64.txt`
(GLB local como fonte); kit isolado em
`kit-armas-ferramentas/` (cartao atualizado, validacao
local/uv 0 erros nos 10 itens, MCP bbmodel_validate nao
executado).

Obtencao igual ao kit: Mercador viajante 80 moedas ou
forja no Rui de dia 46 (~58%); sem saldo nao debita, ja
possuido nao cobra, comprar/forjar equipa. Mao esquerda
com espada/machado/clava/machadinha; nas costas com arco
ou ferramenta de duas maos (picareta/pa) e ao mirar;
Mochila mostra (marca de escudo) e toque equipa; escudo
do kit substitui o de treino. Save v4 opcional
(`kit_escudo` no inventario + `escudo_equipado`), save
antigo sem escudo carrega; mochila 23->24 itens.

Bloqueio funcional sem objetivo/missao: segurar o botao
Bloquear (HUD, icone escudo da familia limpa, celula do
Respirar que so aparece mirando) ou tecla Q levanta o
escudo a frente. Dano frontal (cone de ~+-69 graus)
reduz 70% (investida do lobo 12 -> 3,6), impacto custa
10 de energia, manter custa 3/s sem regenerar, recuo
5,0 -> 1,5, desgaste +2 por impacto; costas/lado nao
protege (dano inteiro, energia -6 como antes); bloquear
impede atacar/mirar e correr rapido (velocidade <=2,0),
esquiva cancela, energia a zero solta, soltar volta ao
normal. Lobo usa `_zona_receber_dano` (investida frontal
bloqueavel, aviso proprio). Capturas locais 349-353
(escudo na mao, bloqueio frente ao lobo, costas com
arco, loja Mercador, forja Rui). Auditoria VM/Xvfb
1280x720 `--kit-armas` 159/159 (assets 10 itens, compra/
forja escudo 80/46, equipar, bloqueio frente/costas/lado,
energia, lobo bloqueado, costas arco/picareta, dialogos,
save v4 e antigo) e regressoes `--rapido` 147/147,
`--lobo` 162/162, `--mercador-viajante` 155/155,
`--cidadaos` 157/157, `--corvo` 156/156, `--acesso-mapa`
4/4 na mesma passada; VM nao
e prova no S24, sem ZIP/APK nesta etapa.

Empunhadura corrigida (2026-12-29, pedido do Marcelo:
"veja se nao atravessa o personagem"): a pose fixa antiga
atravessava corpo/cabeca/braco/perna na mao e
corpo/cabeca/aljava/arco nas costas (medido triangulo a
triangulo, `--escudo-empunhadura --antes`, 69 defeitos).
Agora o braco do lado do escudo segura-o erguido sem
balancar com a passada (kit processa depois do _animate
do Nino), o plano fica a frente do tronco/cabeca com
folga minima de 0,30 m no corpo e 0,31 m na cabeca
(idle/andar/correr/ataques), grip a 0,32 m da mao
(0,45 m bloqueando, 0,41 m esquivando), contato so da
mao/antebraco junto a alca; nas costas fica atras do
alforje/rolo com folga de 0,08 m no corpo, 0,21 m na
aljava e 0,26 m no arco. Auditoria permanente
`--escudo-empunhadura` (idle, andar, correr, ataques
espada/machado/clava/machadinha, bloqueio parado/a
andar, esquiva, costas arco/picareta/pa parados/a andar;
158 linhas pose/grupo, 0 defeitos), capturas locais
354-escudo-antes/depois-*. VM/Xvfb, nao e prova no S24.

Roteiro S24 curto: comprar/forjar o escudo (sem saldo
recusa, repetido nao cobra), conferir mao esquerda com
cada arma de uma mao e costas com arco/picareta/pa,
segurar Bloquear perto do lobo e receber a investida de
frente (pouca vida perdida, recuo curto) e de costas
(mordida inteira), tentar atacar/correr bloqueando,
soltar e atacar, fechar/reabrir e conferir posse/
equipado; FPS/termal na praca e fora do portao.

## Animacoes dedicadas por item (2026-12-29, ordem do Marcelo)

Sai o balanco generico unico (item fixo a direita, longe da
mao): cada item tem gesto proprio com preparacao/impacto/
recuperacao legiveis e corpo participando (braco da arma e
braco livre, torcao/inclinacao do tronco, passo/peso das
pernas, cabeca compensando o tronco, tornozelo mantendo a
bota plana), em pos-processamento do kit depois do
`_animate` do Nino (process_priority 10), sem quebrar
locomocao/idle/mira/pesca/interior. O grip do item fica
ancorado na mao real (distancia grip-mao medida <=0,22 m);
em repouso o braco segura o item erguido, picareta/pa com
duas maos (escudo nas costas, como antes). Dano e energia
iguais; duracoes de ataque ajustadas de leve para o gesto
respirar e instante de dano alinhado ao impacto visual de
cada item (`IMPACTO_FRACAO`): espada 0,48 s/impacto 42%
(combo alternando lado, refinado), machado 0,64->0,72 s/
50% (giro de ombro pesado, preparacao longa com torcao,
varredura ampla, recuperacao lenta com peso), clava
0,44->0,52 s/46% (de cima para baixo, impacto embaixo a
frente), machadinha 0,42->0,40 s/38% (pulso rapido, arco
curto), picareta 0,56->0,62 s/48% (duas maos sobre a
cabeca), pa 0,58->0,66 s/52% (varredura larga e baixa com
torcao). Arco/mira sem mudanca. Espada de treino usa o
gesto da espada do kit.

Uso de ferramenta acionavel SEM coleta: com picareta/
machadinha/pa/machado equipados aparece o botao Usar no HUD
(familia limpa, icone coletar, abaixo do Bloquear) e a
tecla U; segurar repete. Gestos repetiveis sem dano, sem
energia e sem recurso coletado: picareta 0,85 s arco sobre
a cabeca batendo a frente/baixo (contato 52%, fica presa e
puxa), machadinha 0,55 s corte lateral (48%), pa 1,05 s
cavando (finca 25% com corpo inclinado, alavanca, levanta
e despeja), machado 1,00 s corte de lenha vertical
controlado (55%, dois bracos sem escudo na mao; com escudo
na mao o gesto fica de uma mao), distinto do ataque. Usar
so aparece com ferramenta equipada e fora de dialogo/mira/
pesca/interior/bloqueio; esquiva e troca de contexto
cancelam; nao quebra interagir/Falar. A coleta entra
quando os recursos (mineracao/corte/cavar) entrarem; ate
la o gesto e so animacao, sem objetivo/tutorial forcado.

Escudo: levantar/baixar suave (quantidade interpolada
0..1, sem salto de pose) e reacao de impacto ao bloquear
dano frontal (escudo+braco recuam e voltam, tronco
inclina para tras e quadril absorve, perna de tras firma),
mantendo -70%, energia de impacto 10, manutencao 3/s,
recuo e empunhadura auditada.

Clipping medido triangulo a triangulo na varredura nova
`--animacoes-kit` (25 amostras por gesto: ataques dos 6
itens com espada nos 2 lados do combo, usos das 4
ferramentas, escudo levantar/impacto/baixar; item x
corpo/cabeca/bracos/pernas/escudo/mochila-alforje/aljava/
arco/arma na mao): 140 linhas pose/grupo, 0 defeitos fora
o contato intencional nomeado da haste/empunhadura
(cabo/guarda/punho/corpo) apoiada no antebraco volumoso
durante o gesto -- cabeca/lamina atravessando o braco
continua defeito e nao ocorre. Pes plantados: vertice
mais baixo das pernas entre -0,039 m e +0,011 m vs repouso
+0,001 m (sem afundar nem flutuar). Capturas locais
355-anim-*-preparacao/impacto/recuperacao-frente/perfil e
356-escudo-anim-levantar/impacto/baixar-frente/perfil,
357-kit-usar-hud. Regressoes na mesma passada VM/Xvfb
1280x720: `--animacoes-kit` 0 defeitos (140 linhas),
`--kit-armas` 162/162 (inclui tempos/impacto, uso de
ferramenta sem dano/coleta e transicao/impacto do
escudo), `--escudo-empunhadura` 208 linhas/0 defeitos,
`--rapido` 147/147, `--lobo` 162/162,
`--mercador-viajante` 155/155, `--cidadaos` 157/157,
`--corvo` 156/156, `--acesso-mapa` 4/4. VM/Xvfb nao e
prova no S24; sem ZIP/APK nesta etapa.

Roteiro S24 curto: equipar cada arma e atacar no ar e no
lobo conferindo preparacao/impacto/recuperacao e pes no
chao; segurar Usar/U com cada ferramenta (repete, sem
coletar nada) e conferir que some em dialogo/mira/pesca/
interior; segurar Bloquear e receber a investida do lobo
de frente (escudo recua e volta, pouca vida perdida);
andar/correr com item na mao e mirar o arco; FPS/termal
na praca e fora do portao.

## SkyBox do vilarejo (2026-12-29)

Integrado por ordem expressa do Marcelo apos previa aprovada
v3 (~9,2/10): `shaders/skybox_vilarejo.gdshader`, shader
diorama sem textura (gradiente de maquete, nuvens toy em
2 camadas com deriva lenta a 2 Hz, colinas distantes nas
bordas, sol toy com halo/raios curtos coerente com a luz,
lua crescente e estrelas so com noite fechada, horizonte
fundido na cor da nevoa). `ceu_mat` (ProceduralSkyMaterial)
fica so como detentor da paleta que o ciclo interpola;
uniformes derivados dos mesmos fatores em
`_ceu_aplicar_uniformes(f, quente)`, chamado no fim de
`_ciclo_aplicar_visual()` e de `_definir_noite()`;
`inv_resolucao`/`aspeto` no arranque e no resize. Sky com
radiance 64 + incremental; ambiente continua
AMBIENT_SOURCE_COLOR; fog/luz/horarios intactos; uniforme
`nublado` fixo em 0 (vilarejo sem sistema de clima, nada
inventado); sem chave nova de save. Capturas locais
358-skybox-panoramica-dia/entardecer/noite e
359-skybox-jogo-dia/entardecer/noite: panoramica draw calls
365/365/367 identicos a previa aprovada (+0). Regressao
VM/Xvfb 1280x720: `--rapido` 147/147. VM/Xvfb nao e prova
no S24: confirmar FRAGCOORD e custo no Mobile do aparelho;
sem ZIP/APK nesta etapa.

## Floresta 72×72 — zona separada (Fase 1, 2026-12-30)

Ordem expressa do Marcelo (integrar tudo; esta fase é só a
floresta). Zona separada via tela de loading: sair pelo
portão sul, atravessar o bolsão do lobo (placa "Floresta")
até ao gatilho z≥34/|x|<2,2 → loading → floresta; voltar
pelo portal sul da floresta (botão/tecla E) → loading →
vilarejo, renascendo no bolsão sul virado para o portão
(gatilho rearma em z<33). Sem objetivos/missões/marcadores.

Conteúdo (prévia mapa-floresta-dungeons integrada):
covil da alcateia de 5 (NW), acampamento de 3 bandidos
(NE, tomada HOSTIL→CONQUISTADO, baú +60 moedas), 2 grupos
de cervos com variantes caçáveis (carne/couro), furtivo
agachar com botão HUD real (ruído 4 m, visão frontal ainda
alerta), combate completo com Nino/HUD reais (dano pelo
item do kit equipado, flecha 40, escudo bloqueia −70%
frontal), 17 nós de rochas/veios coletáveis com a picareta
de ferro real (pedra/carvão/cobre/ferro para a Mochila,
renascem no dia seguinte), encosta + portal da mina
presente e fechado (entrada é fase 2), skybox/luz do
vilarejo com relógio contínuo. XP placeholder da prévia
removido (sem sistema de XP de combate no base).

Decisão lobo do portão × alcateia: o lobo do bolsão sul
permanece como encontro inicial fora dos muros; a alcateia
de 5 vive no covil da floresta (mesmo GLB, comportamentos
distintos, sem duplicação incoerente).

Save v4 compatível: campos novos opcionais dentro de
`vilarejo/estado` (`zona_atual`, `floresta`, itens de
recurso no inventário); save antigo carrega com padrões.
Estado que atravessa a zona em `scripts/estado_zona.gd`
(autoload EstadoZona); cena em `scenes/floresta.tscn` +
`scripts/floresta_zona.gd`; assets em
`modelos/floresta/*.b64.txt` (include_filter já cobre).

Performance: fusão/MultiMesh por setor 3×3 da prévia
(42 desenhos estáticos medidos) + culling por distância
dos setores (58 m). Auditoria VM/Xvfb (não S24):
`godot --path . res://scenes/floresta.tscn -- --floresta`
15/15, capturas `capturas/floresta-01..09`; vilarejo
`--rapido` 147/147. Prova no S24 pendente.
