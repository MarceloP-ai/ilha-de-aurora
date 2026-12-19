# Prova no aparelho — fase 1 (2026-12-19)

Objetivo: provar o LUME em aparelho real antes de demo pública.
Meta: **60 FPS sustentados** (p99 do quadro ≤ 16,7 ms), sem
travadas repetidas, sem aquecimento severo e com leitura/toque
bons — no Galaxy S24 e em pelo menos dois Android fracos/
intermediários. Número de VM/headless não vale como FPS.

## Instrumentação no jogo

Configurações → **Prova aparelho: Ligada** inicia uma sessão;
**Exportar log** grava e copia o resumo.

- Regista 1 linha/segundo em `user://prova_aparelho/`:
  CSV da sessão + JSON e TXT do resumo.
- Cada linha: FPS, quadro médio/p95/p99/pior, travadas
  >25/33/50/100 ms, setor do Nino, posição, hora/clima do
  jogo, draw calls, primitivas, objetos/nós, memória e VRAM,
  bateria %, carregando, temperatura da bateria e estado
  térmico do Android.
- O resumo ordena os setores por custo e diz se a meta
  (p99 ≤ 16,7 ms) passou. Exportar copia o resumo em texto:
  é só colar na conversa para análise.
- Desligada, a instrumentação não processa nada (custo zero).
  O primeiro segundo da sessão é aquecimento e fica fora das
  médias. Bateria/temperatura só existem no Android; noutra
  plataforma o log marca indisponível em vez de inventar.

## Preparação (igual nos três aparelhos)

1. Instalar o APK do CI mais recente e anotar o commit.
2. Brilho fixo em ~70%, sem carregador, bateria entre 40–80%,
   capa retirada se o aparelho aquecer com ela.
3. Fechar apps pesados; anotar modelo, Android, RAM e tela.
4. Abrir o LUME, Configurações → FPS ligado e
   **Prova aparelho: Ligada**. Cronometrar o arranque.

## Roteiro de 20–30 minutos (sessão longa)

Jogar sem pausar a sessão; o log separa os setores sozinho.

| Min | Trecho | O que observar |
|---|---|---|
| 0–3 | Praia sul e destroços: coletar à mão e com ferramenta | toque, coleta segurada, leitura |
| 3–6 | Centro e ponte em arco, ida e volta | travessia, câmera, travadas |
| 6–10 | Obelisco e bosque leste | vegetação densa, LOD a surgir |
| 10–14 | Ruínas/templo, cerca viva, espelhos | colisão, feixe, leitura |
| 14–18 | Construir: Cabana, fogueira, blocos de grama/areia, árvore | fantasma verde/vermelho, custo |
| 18–22 | Entardecer/noite: lobo, fogueira, dormir | rim, som, uivo, calor |
| 22–26 | Chuva/tempestade se houver; senão repetir bosque+ruínas | gotas na tela, FPS em chuva |
| 26–30 | Mochila/Livro, editor de HUD, guardar e carregar | toque, painéis, save |

No fim: Configurações → **Exportar log**, colar o resumo na
conversa e anotar à mão: bateria inicial/final da barra do
sistema, se o aparelho estava quente ao toque, e qualquer
travada percebida (com o minuto aproximado).

## Critérios

- **Passa:** p99 ≤ 16,7 ms no S24; nos fracos, FPS médio ≥ 55
  e p99 ≤ 25 ms sem travadas >50 ms repetidas no mesmo setor.
- **Investigar:** setor com FPS médio 10+ abaixo dos outros,
  travadas >50 ms agrupadas, memória a crescer sem estabilizar,
  estado térmico moderado/severo, bateria a cair >15% em 30 min.
- **Reprova:** queda sustentada abaixo de 30 FPS, aquecimento
  severo, toque a falhar, painel fora da tela ou save a falhar.

## Aparelhos

- [ ] Galaxy S24 (referência): commit ____ · resumo colado: ___
- [ ] Android fraco 1 (modelo/RAM): ____ · resumo colado: ___
- [ ] Android fraco 2 (modelo/RAM): ____ · resumo colado: ___

Sem os três resumos, a fase não fecha: o próximo passo
(primeiros 10 minutos com testadores) depende desta prova.

## Resultado S24 — 2026-12-19 (sessão prova_20261219_134123)

548 s no SM-S921B: FPS médio 105,3, 1% pior ~59,9, quadro
médio 9,50 ms, p95 14,0, p99 16,7 (meta OK no limite), pior
146,0 ms; travadas >25/33/50/100 ms: 55/44/22/13. Draw
calls médio 428 (max 590), primitivas max 280.750, memória
134 MB, VRAM 354 MB. Bateria 26%→18% em 9 min (~52%/h),
temp max 41,3 °C, térmico severo. Setor mais caro:
ruinas_templo 84,4 FPS; restantes 95–117 FPS.

Diagnóstico e correções aplicadas a seguir:

1. **Sem limite de FPS** o jogo corria a ~105 FPS num ecrã de
   120 Hz: fluidez acima da meta de 60 a pagar em bateria e
   calor. Novo padrão **60 FPS** (Configurações → Limite,
   120 opcional, guardado em `hud/limite_fps`).
2. **LOD perto/longe sobreposto com fade**: perto até 30 m
   (margem 3) e longe desde 27 m (margem 3) desenhavam os
   dois na faixa 24–33 m — exatamente a distância da câmara
   ortográfica (20 m) aos objetos do fundo do ecrã. Agora
   encontram-se em 28,5 m, sem margem e sem fade, em cerca
   das ruínas, arbustos, bosque, rochas, amontoados, recursos
   e terreno.
3. **Log sem marcador de travada**: o resumo passa a trazer
   setor/tempo/posição do pior quadro, limite de FPS ativo e
   bateria em %/h, para a próxima sessão atribuir as
   travadas >100 ms em vez de as contar.

Repetir a sessão no S24 com o limite de 60: espera-se p99
folgado, bateria/h muito menor e térmico abaixo de severo;
ruínas devem subir com o fim do LOD duplo.

## Resultado S24 — segundo log (sessão prova_20261219_141047)

283 s no SM-S921B, limite 60 FPS: FPS médio 59,3, 1% pior
~50,0 (estimativa antiga = 1000/p99), quadro médio 16,86 ms,
p95 16,7, p99 20,0 (teto do balde: entre 16,7 e 20), pior
143,0 ms no centro aos 99 s; travadas >25/33/50/100 ms:
74/42/21/13. Draw calls médio 425 (max 600), primitivas max
251.394, memória 134 MB, VRAM 357 MB. Bateria 12%→9%
(38,2%/h), temp max 36,4 °C, térmico leve. Meta p99: NÃO.

Comparação com o primeiro log (548 s, sem limite): térmico
severo→leve e temp 41,3→36,4 °C; bateria ~52→38,2%/h;
primitivas max −10%. Mas draw calls não desceram (428→425),
travadas >100 ms foram as mesmas 13 em metade do tempo e
todos os setores tiveram pior quadro ~130–143 ms (só a
ponte limpa). Sessão fora do protocolo: bateria inicial
12% (pedido 40–80%), mais curta e sem bosque leste — a
comparação de bateria/térmico é indicativa, não prova.

Diagnóstico: o limite de 60 resolveu calor, não custo. O
custo sustentado era sombra PSSM2 até 120 m com mapa 4096
numa câmara ortográfica de ~22 m de largura (duas cascatas
a redesenhar casters), mais trabalho por quadro que não
precisa de 60 Hz (visual dia/noite, fatores do clima, HUD,
destaque) e picos síncronos (autosave a validar/parsear/
copiar no quadro; a própria prova a recriar objetos Java
a cada 10 s).

Correções aplicadas a seguir:

1. **Sombra ortogonal 48 m + mapa 2048** (uma cascata).
2. **Autosave em thread** (serializa em memória; grava,
   valida, backup e promove fora do quadro). Guardar
   manual continua síncrono; formato/versão iguais.
3. **Prova sem auto-travada**: objetos Java em cache,
   bateria a cada 30 s, CSV a cada 30 linhas, lista de
   travadas >50 ms com tempo/setor no resumo, histograma
   fino junto à meta e 1% pior como média do pior 1%.
4. **Trabalho por quadro espaçado**: dia/noite visual
   15 Hz (30 Hz a dormir, clarão na hora), clima 10 Hz,
   HUD do objetivo só escreve quando muda, bússola sem
   recomputar o alvo, destaque fixo a cada 0,25 s.

Repetir no S24 dentro do protocolo (bateria 40–80%, sem
carregador, aparelho frio, roteiro completo com bosque):
espera-se draw calls e primitivas abaixo, p99 ≤ 16,7 ms
e travadas >100 ms perto de zero; a lista de travadas diz
onde as restantes acontecem.
