# HUD enxuto profissional (2026-12-30)

Ordem do Marcelo: aplicar o HUD enxuto da prévia aprovada
(`hud-profissional-preview`) no jogo base, em todas as zonas —
vilarejo, floresta, mina e fazenda — substituindo os dois HUDs
antigos (placa compacta da vila; painel de texto com dicas de
teclado nas outras zonas). Validação VM/Xvfb **não é prova no
S24**; CI/APK e toque real no aparelho ficam pendentes.

## Componente partilhado

`ui/hud_enxuto.gd` (Control na CanvasLayer de cada zona) com a
linguagem da prévia: placa de madeira/pergaminho sóbria, ícones
limpos do atlas existente, MedievalSharp nos títulos e Alegreya
no corpo. Os botões de ação continuam a ser os das zonas
(ligados aos sistemas reais), reposicionados em slots:

- **Primária** 116×116 px no canto inferior direito;
  **até duas secundárias** 84×84 px (esquerda e acima).
  Toque mínimo 58 px em todos os botões.
- Prompt contextual (interagir, pescar, tosquiar, coletar,
  construir, sentar/dormir/baú/bancada/forja…) **substitui** a
  primária em vez de somar botão; o nome completo surge breve
  acima do botão, sem pílula duplicada.
- Bloquear/Esquiva só com inimigo próximo ou arma equipada;
  Agachar é secundária fixa na floresta; badge
  `FURTIVO · ruído N m` só enquanto agachado.
- Em diálogo/loja as ações somem e a folha inferior em
  pergaminho manda (Fechar/Sair nunca cobra, como antes).

## Sempre visível / transitório

- Vida e energia em placa compacta: ícone + **10 segmentos**,
  sem número permanente. O número surge ~2,5 s ao mudar (ou
  fica com a opção de acessibilidade «Mostrar números»).
- Joystick menor (148 px nas zonas; vila mantém âncoras
  auditadas) semitransparente em repouso (α 0,55) e opaco ao
  tocar (α 0,95).
- Moedas surgem por segundos ao ganhar/gastar, ao entrar na
  zona e ao abrir menu/mochila, sempre sobre placa escura
  (contraste). Dia/hora surgem ao mudar de período/dia, ao
  entrar na zona e ao abrir menu/mochila.
- **Um botão Menu** (76×76) no canto superior direito abre
  Mochila / Configurações / Fechar. A mochila é grade de
  cartões (ícone + nome + quantidade + selo `EQUIPADO`),
  43 itens, toque come/equipa/troca pelos sistemas reais.
- Rótulos dos botões aparecem no início/mudança e somem após
  ~6 s (fica o ícone); opção «Manter rótulos» na
  acessibilidade.
- Acessibilidade: texto 100/115/130%, alto contraste (placas
  pretas, bordas brancas, texto branco), manter rótulos,
  mostrar números. Preferências em `user://ilha_settings.cfg`
  secção `[hud]` com chaves opcionais novas
  (`alto_contraste`, `manter_rotulos`, `mostrar_numeros`);
  **save v4 intacto**, saves antigos carregam sem migração.
- Sem objetivos/missões/marcadores permanentes (decisão do
  Marcelo). Painéis de texto e dicas de teclado removidos das
  zonas; faixa de treino e painel de pesca da vila ficam por
  serem contextuais auditados.

## Por zona

- **Vilarejo:** primária Interagir (verbo curto) perto de
  NPC/objeto; em treino/lobo Atacar/Mirar manda e Interagir
  vira secundária; mirando ficam Atirar + Cancelar + Respirar;
  Pescar substitui perto do lago; Tosquiar surge com ovelha
  tosquiável perto; troca Espada↔Arco num só botão quando não
  há contexto melhor. Diálogo e mochila-grade reais.
- **Floresta:** primária Voltar/Entrar nos portais, Tosquiar,
  Coletar (rocha intacta perto) ou Atacar; secundárias
  Agachar + Bloquear/Esquiva/Arco conforme inimigo/escudo.
- **Mina:** primária Interagir (totem/alavanca/sair), Coletar
  (nó mineral perto) ou Atacar; barra+nome do Boss Minerador
  no componente partilhado.
- **Fazenda:** primária é o prompt de interação (nunca sobrepõe
  Cortar — slots fixos) ou Construir; secundárias Construir/
  Cortar (+ Vilarejo perto da placa sul); no modo construção
  placa/menu/joystick somem e a barra de peças manda, sem
  teclas nos rótulos.

## Auditoria (VM/Xvfb 1280×720, HOME isolado)

```bash
# Estados do HUD + toque real (InputEventScreenTouch/Drag)
godot --path . --resolution 1280x720 \
  --script res://tools/auditar_hud_enxuto.gd
# Zonas
godot --path . --resolution 1280x720 \
  res://scenes/vilarejo_medieval.tscn -- --rapido
godot --path . --resolution 1280x720 \
  res://scenes/floresta.tscn -- --floresta
godot --path . --resolution 1280x720 \
  res://scenes/mina.tscn -- --mina
godot --path . --resolution 1280x720 \
  res://scenes/fazenda.tscn -- --fazenda
# Capturas
godot --path . --resolution 1280x720 \
  --script res://tools/capturar_hud_enxuto.gd
```

Resultados desta entrega (VM, não S24): HUD enxuto 26/26,
vilarejo 147/147, mina 20/20, fazenda 21/21; regressões e
capturas no relatório da entrega. Capturas em
`capturas/hud-enxuto-*.png`.

## Margem conhecida

- Sem ícone dedicado de agachar/construir/cortar no atlas
  limpo: reutilizados esquiva/coletar/espada da mesma família.
- Joystick da vila mantém o tamanho auditado (âncoras
  provadas); só ganhou a semitransparência.
- Estados pressionado/cooldown, vida baixa e leitura noturna
  precisam de julgamento no S24 (toque real, 60 FPS/thermal).
