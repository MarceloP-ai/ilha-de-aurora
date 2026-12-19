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
