# Fazenda / Construção Livre — zona separada (Fase 3, 2026-12-30)

Integração ao jogo base por ordem expressa do Marcelo
("integrar tudo"; esta fase é só fazenda/construção), a
partir da prévia `kit-fazenda-construção` (≈9,5/10 visual,
mecânica ≈9,1, interações ≈9,2). Sem objetivos, missões
ou marcadores. Validação VM/Xvfb — **não é prova no S24**;
CI/APK não confirmados nesta fase; sem ZIP/APK manual.

## Decisão de local

**Zona separada via loading, não área anexa ao vilarejo.**
O vilarejo 72×72 tem muros, rotas de NPC e auditorias
fechadas; anexar um lote 28×20 quebraria muros/rotas/draw
calls. Entrada pela **bifurcação oeste do bolsão sul**
(fora do portão, placa "FAZENDA" em (-3,2, 32,8); andar
até x ≤ -5,4 na faixa z 30,8..34,4) — terra do Nino junto
ao vilarejo, sem atravessar a floresta dos bandidos/lobos
para construir a casa. A trilha sul continua para a
floresta (placa FLORESTA, Fase 1) e a mina continua no
norte da floresta (Fase 2): fases anteriores intactas.
Volta pela placa da entrada do lote (E/botão "Vilarejo" ou
interagir junto ao caminho sul) → loading → bolsão sul
virado para leste, gatilho rearma em x > -4,6.

Estado atravessa pelo autoload `EstadoZona` e grava por
merge no mesmo save v4: chave opcional `"fazenda"` dentro
de `vilarejo/estado` (`pecas`, `baus`, `plantacoes`,
`arvores_cortadas`, `recursos_coletados`). Save antigo sem
a chave carrega com o lote vazio; versão continua 4.
Autosave após construir/demolir/plantar/regar/colher/baú/
fabricar/dormir e a cada 60 s.

## O lote 28×20 m (grade 2 m)

Lote diorama da prévia + 140 células de grama em 1
MultiMesh, entorno caminhável com 8 árvores de lenha,
caminho/placa de entrada ao sul e recursos iniciais do
lote abandonado (3× lenha +8 madeira, 3× pedra +6, uma
vez — sem deadlock para quem chega sem ferramenta: dá
para fundação + bancada + machadinha).

Dois modos, Nino/HUD reais (vida/energia/moedas/relógio/
joystick, MedievalSharp/Alegreya):

- **Andar**: joystick/WASD com colisão real (paredes
  bloqueiam, porta/porteira são passagem, fundação sobe
  0,3 m), E interagir, U cortar lenha, B/botão Construir.
- **Construir**: catálogo por categoria (Casa/Props/Cerca/
  Horta) com custo, fantasma **verde válido / vermelho
  inválido com motivo**, 1 dedo arrasta o fantasma e
  soltar **não** coloca (colocar só no botão grande),
  2 dedos pan/pinça da câmera, girar 90°, demolir,
  desfazer. Regras de apoio da prévia: parede/pilar exigem
  fundação, telhado exige parede, canto de telhado exige
  paredes, cumeeira exige telhado, prop interno exige
  fundação, cultura exige solo arado, lanterna exige
  parede; demolir com dependentes é recusado com motivo;
  demolir devolve o material integral.

## Economia real (madeira/pedra do inventário)

- **Pedra** = `pedra_comum`, já coletável na floresta/mina.
- **Madeira** nova na Mochila: árvores do entorno com
  machadinha/machado do kit (U, 3 golpes, +2/golpe, caem e
  renascem no dia seguinte).
- Custos do catálogo debitam do inventário real; sem
  material, o fantasma fica vermelho ("material
  insuficiente") e nada é debitado.
- **Bancada**: machadinha (3M+2P), pá (2M+1P), sementes ×3
  (2M). **Forja**: espada (3 ferro+2 carvão), picareta
  (3 ferro+2M+1 carvão), machado (3 ferro+3M+1 carvão) —
  ferro/carvão reais da floresta/mina; item do kit já
  possuído é recusado (sem duplicar Mercador/Rui).
- Mochila 33 → 40 itens (madeira, semente, trigo, cenoura,
  abóbora, girassol, bagas); ordem antiga migra com os
  novos no fim.

## Interações e plantação

- **Sentar** na cadeira (pose nos pivôs reais do Nino,
  levantar restaura), **dormir** na cama (climb/lie/wake
  reais do Nino + cobertor, fade, acorda 06:30 do dia
  seguinte com energia 100), **baú** (12 pilhas, depositar/
  retirar toque ou arrastar entre baú e Mochila real,
  vários baús independentes, demolir baú cheio recusado,
  item equipado não entra), **bancada/forja** acima.
- **Telhado some** no interior fechado (flood-fill entre
  paredes, porta conta como fecho) e volta fora; lanterna
  de parede interna com spot dirigido ao cômodo (sombra só
  na prioritária à noite, teto de 10 luzes), forja com
  fumaça, tampa do baú articulada.
- **Plantação**: solo arado seco (catálogo, 1M) → E
  plantar (painel com as 5 culturas, 1 semente) → E regar
  (solo seco→regado, -2 energia; já regado hoje recusa) →
  estágio 1→2→3 ao virar o dia se regado no dia que passou
  (solo volta a seco) → E colher no estágio 3 (+3 produto
  +1 semente). Demolir cultura/solo apaga a plantação.

## Técnico

- Assets `modelos/fazenda/*.glb.b64.txt` (48 GLB do kit:
  lote, célula de grama, 31 peças do catálogo/solo regado
  e 15 estágios de cultura; celeiro da prévia não entrou —
  o lote é do jogador) + `icones_interacao.png.b64.txt`.
  Padrão b64 do projeto, `include_filter *.b64.txt` já
  existente. Push em lotes de assets antes do código.
- Peças colocadas em **MultiMesh por tipo e quadrante 2×2**
  (baú individual pela tampa), **culling do quadrante**
  longe no modo andar, sombra OFF em chão/cultura/prop
  baixo, Nino sem passe de sombra (blob), luzes ≤10.
- Céu/luz do vilarejo (shader skybox) com relógio contínuo.

## Auditoria (VM/Xvfb, não S24)

- `--fazenda`: **21/21 checks** — Nino real + lote
  28×20/140 células, lenha/pedra iniciais, cortar árvore
  com machadinha do kit (+2 madeira/golpe), parede sem
  fundação e telhado sem parede recusados, casa 3×2 +
  props em 39 ações do sistema, ocupado recusado,
  demolir fundação com dependentes recusado, fantasma
  verde válido/vermelho ocupado com motivo, toque real
  arrasta o fantasma sem colocar, demolir devolve
  material + desfazer recoloca, colisão de parede com o
  Nino real, rota pela porta sobe a fundação, telhado
  some dentro (alpha 0,94) e volta fora, sentar nos
  pivôs do Nino (perna −72°) + levantar, baú
  depositar/retirar no inventário real, bancada
  sementes + forja espada do kit com duplicado e receita
  de outra estação recusados, plantação
  plantar/regar/estágios 1→2→3/colher (+3 trigo +1
  semente), dormir com climb real do Nino (fade 1,00,
  dia seguinte 06:30, energia 100) + acordar sem prender
  o fade, save v4 espelho layout+baú+plantação idêntico
  (40 peças), noite com luzes ≤10 e MultiMesh por
  quadrantes (20) — draw calls 159 com HUD+Nino+casa
  (sombra ON, VM). Capturas locais
  `capturas/fazenda-01-lote.png` …
  `fazenda-06-noite.png` (lote/construção/interior/baú/
  forja/noite), conferidas visualmente.
- Regressões (VM/Xvfb): vilarejo `--rapido` **147/147**,
  kit `--kit-armas` **162/162** (Mochila 40 itens),
  floresta `--floresta` **15/15**, mina `--mina`
  **20/20** (salão 73/arena 106 draw calls) — fases
  anteriores intactas.

Margem honesta: toque/FPS/thermal no S24 pendentes
(draw calls da fazenda acima dos da mina pelo catálogo/
HUD de construção e peças individuais do entorno);
animais do curral, variantes B de parede/telhado e segundo
andar continuam decisão futura; sem som novo além dos
placeholder sintetizados da prévia.
