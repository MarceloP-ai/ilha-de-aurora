# Auditoria de jogabilidade — LUME (2026-12-19)

## Âmbito auditado

Controles de toque e teclado, joystick, movimento e salto do Nino,
câmara isométrica, botão único de Interação, coleta repetida,
construção por fantasma, feedback visual/sonoro/háptico, latência de
entrada e acessibilidade. O jogo continua sem combate por decisão de
escopo; o lobo segue como pressão noturna suave, sem sistema de luta.
Formato e versão do save não mudam. A única persistência nova é a
preferência `hud/vibracao` no ficheiro de definições já existente.

## Achados e melhorias aplicadas

1. **Joystick sem zona morta nem curva de resposta.** Toque leve já
   movia o Nino e o meio curso era sensível demais. Agora há zona
   morta de 12% reescalada e curva com expoente 1,25: controlo fino
   no meio, velocidade máxima preservada na borda.
2. **Arrasto podia ficar preso ao esconder o joystick.** Abrir a
   Mochila, criar ou desmaiar a meio do arrasto podia engolir o
   evento de largar e o Nino voltava a andar sozinho. Esconder ou
   sair da árvore liberta a manopla.
3. **Movimento instantâneo.** A velocidade horizontal saltava de 0
   para o máximo e parava de repente. Aceleração, desaceleração e
   controlo no ar passam a ser exponenciais e independentes da taxa
   de quadros, sem baixar a velocidade máxima nem criar deslize.
4. **Salto sem tolerância de entrada.** Tocar um instante antes de
   aterrar ou logo depois de sair de uma beira perdia o salto.
   Buffer de 0,15 s e coyote de 0,12 s, sem salto duplo.
5. **Coleta repetida exigia toques repetidos.** Segurar Interagir
   repete apenas sobre recursos, ao ritmo do golpe; um toque durante
   o golpe anterior fica em buffer curto. Diálogos, construções e
   ruínas continuam a exigir toque deliberado. Sem a ferramenta
   certa, segurar não repete o aviso a cada quadro.
6. **Câmara só seguia atrás do Nino.** O foco antecipa até 1,4 m na
   direção do movimento, com suavização exponencial; o ângulo
   isométrico aprovado não muda.
7. **Vibração não tinha interruptor próprio.** Configurações ganham
   “Vibração: Ligada/Desligada”, separada do som e persistida. O
   painel foi reajustado para caber em 1280×720.

## O que já estava forte e não foi mexido

- Botão único de Interação com arbitragem pelo alvo válido mais
  perto, rótulo de contexto, pulso e estado premido.
- Botões circulares libertam a ação ao esconder/sair, sem ação presa.
- Fantasma de construção verde/vermelho sincronizado com a validação,
  Confirmar desativado em local inválido e custo só ao confirmar.
- Editor de HUD com escala/posição e selo “2 nesta vaga”.
- Feedback de coleta com abanão crescente, estágios, som, vibração,
  toast e progresso no rótulo.
- Sem combate, piratas ou dungeon, conforme o escopo aprovado.

## Verificação

- Nova auditoria `tools/auditar_jogabilidade.gd`, com toque real
  (`InputEventScreenTouch`/`InputEventScreenDrag`): **23 verificações,
  0 erros** em Xvfb 1280×720.
- Regressões: botão de interação **41/41**, mecânicas **30/30**,
  loading **66/66** e playtest determinístico da primeira noite
  **29 checks, 0 falhas**.
- Capturas conferidas visualmente: painel de Configurações completo
  dentro do ecrã e cena de jogo sem HUD partido.
- Limites honestos: Xvfb/llvmpipe não é FPS nem latência do S24;
  sensação do joystick, antecipação da câmara e vibração precisam de
  validação do Marcelo no aparelho.
