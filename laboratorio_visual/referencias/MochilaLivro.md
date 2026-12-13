# Mochila com Livro de Sobrevivência — protótipo (laboratório)

Pedido do Marcelo (2026-12-12): ao abrir a Mochila, uma aba como
um **livro de sobrevivência** com os crafts básicos que **não
precisam de mesa de crafting** (a mesa vem depois, para crafts
avançados/evolução de construções); abrir o livro, tocar num
craft, ver os itens necessários e criar se tiver tudo no
inventário. Interface separada em **Inventário** e **Livro**,
com **ícones interativos** em vez de cartões com nomes.

## Pesquisa (ferramenta)

- **Vencedora: Control nativo** — `GridContainer` + `Button` com
  `TextureRect` filho (ícone), estilos do `TemaBase.tres`. MIT,
  zero dependências, já é o padrão da Mochila/caderno de produção
  (arrastar-equipar, estados, toque grande no Mobile).
- **2.º lugar: `ItemList`** (nativo, `add_icon_item`, colunas) —
  rápido, mas cada item é texto+ícone de uma linha: sem badge de
  quantidade, barra de durabilidade nem estados por item sem
  lutar com o controlo; o detalhe teria de viver fora dele.
- **Rejeitado: GLoot** (MIT, Godot 4.4+, v3.0.2 carrega no
  4.7.2) — sistema completo de inventário (protótipos JSON,
  stacks, capacidade, UI pronta), mas substitui o modelo de
  dados que já funciona (12 itens, save, missões, calor) e a UI
  dele não é a linguagem visual do jogo. Peso sem ganho.
- **Livro**: páginas desenhadas com painéis do TemaBase
  (`CapaCaderno`/`PapelCaderno`, os mesmos do caderno de
  criação) em vez de textura nova — coesão e zero binários.

## Desenho

- **Inventário**: grelha 6×2 de ícones (112 px) com badge ×N e
  barra de durabilidade nas ferramentas; sem nomes nos cartões.
  Tocar mostra o detalhe (nome, quantidade, descrição) e o
  botão Equipar continua no painel do personagem.
- **Livro**: capa fechada tocável → livro aberto em duas
  páginas: esquerda com a grelha de crafts (ícones 96 px),
  direita com o detalhe (ícone grande, nome, descrição,
  ingredientes com ícone + "tens X de Y" verde/vermelho, nota e
  botão **Criar** ativo só com tudo).
- **Crafts básicos (livro, qualquer lugar)**: Machado, Picareta,
  Facão, Pá, Tocha, Reparar (só ferramentas tidas e gastas) e
  construções de posicionar Fogueira, Abrigo e Cama de folhas
  (botão "Posicionar": fecha a Mochila e entra no fantasma;
  recursos só saem ao Confirmar, como hoje).
- **Mesa futura (travado, visível)**: Fogueira forte, com selo
  MESA e nota "Precisa de uma mesa de crafting (em breve)" —
  é evolução de construção, exatamente o que o Marcelo pôs na
  mesa. A estrutura de gating é um `kind: "mesa"` na lista de
  entradas; quando a mesa existir, passa a verificar proximidade
  à mesa em vez de travar.
- Personagem 3D + lugares de equipamento intactos (mesma receita
  da Mochila de produção, pose com pivô no quadril).

## Coexistência com a regra 6C (decisão pendente)

Hoje o caderno "Criar" só abre ≤3,0 m de fogueira real ou dos
destroços. O livro na Mochila torna os crafts básicos possíveis
em qualquer lugar — é a ideia do Marcelo ("crafts básicos que
não precisam de mesa"). Proposta: básicos em qualquer lugar via
livro; o botão Criar/caderno atual pode aposentar-se ou ficar
como atalho perto da fogueira. **Decisão do Marcelo** antes de
aplicar em produção. Nota: `try_craft`/`craft_tool` em si não
verificam proximidade — quem verifica é `open_crafting()`.

## Protótipo e auditoria

- `laboratorio_visual/ui/MochilaLivro.tscn` +
  `mochila_livro.gd`: instancia a `main.tscn` real e liga-se a
  Recursos/Ferramentas/Posicionamento reais (criar desconta e
  acrescenta de verdade). Semente de lab: madeira 6, folhas 3,
  pedra 2, sucata 1, minério 1.
- Sonda `ferramentas/auditar_mochila_livro.gd` (Xvfb 1280×720):
  **24 verificações OK, 0 erros** — abas, livro fechado/aberto,
  Criar desativado sem itens (cama: folhas 3 de 4) e recusa sem
  desconto, Fogueira forte travada, machado criado com desconto
  certo (madeira 6→4, pedra 2→0), equipar, tocha criada
  (madeira 4→2, folhas 3→2). Draw calls 516 no enquadramento
  (ilha + HUD + Mochila aberta; VM llvmpipe, não é FPS do S24).
- Headless da cena do lab: 120 quadros, 0 SCRIPT ERROR.
- Produção intocada: MD5s de main.tscn/main.gd/nino.gd/
  mesh_library.res/water.gdshader/project.godot/inventory.gd
  iguais aos do head f932bf6e. Sem PNGs novos (ícones reusados;
  abrigo/cama com fallback desenhado na paleta).

## Plano de produção (após aprovação)

1. `ui/inventory.gd`: abas Inventário/Livro no painel direito,
   grelha de ícones + detalhe (manter arrastar-equipar: o toque
   curto seleciona, o arrastar continua a equipar — fundir com
   o `_input` atual), página do livro com capa/páginas.
2. Entradas de craft partilhadas com `resources.gd` (extrair a
   lista/custos para um sítio só; hoje tocha/fogueira_forte
   estão em `RECIPES` sem getter).
3. Decidir a regra 6C (acima) e o destino do botão Criar.
4. Ícones `abrigo`/`cama` no sistema desenhado em código
   (27.º/28.º) para substituir o fallback.
5. Auditoria completa: missões 0→5, posicionar a partir do
   livro, save/load, calor, rota do setor, ícones, interseções.

## Ajuste pelo guia do Marcelo (2026-12-12, tarde)

Ele mandou uma imagem como GUIA de layout e pediu: "Primeiro
ajusta o protótipo pelo guia e me mostra". Recriado com os
nossos ícones/família marrom-dourada, nada recortado da imagem:

- Moldura de madeira com cantos dourados + rebite, placa
  "MOCHILA DO NINO" a transbordar o topo, Fechar vermelho.
- Esquerda: "NINO - 19 ANOS", Nino 3D no pedestal de pedra
  (duas lajes + musgo), lugares quadrados Cabeça (chapéu),
  Peito (camisa), Mão Esquerda (escudo/"Vazio"), Mão Direita
  (ferramenta equipada + nome embaixo), dica de rodapé.
- Abas Inventário marrom / Livro de Sobrevivência verde, com
  ícone; abre no Livro com Machado selecionado, como o guia.
- Grade "Crafts Básicos" 4×3 COM NOMES embaixo dos ícones
  (o guia manda sobre o "só ícones" anterior), rodapé "Requer
  mesa de trabalho para itens avançados."
- Detalhe FIXO à direita (sem páginas de livro): ícone grande,
  nome, descrição, ingredientes "Madeira: 6 / 2 · Disponível ✓",
  "Tens todos os materiais!", CRIAR verde só com tudo.
- Inventário: mesma estrutura, nomes + selo ×N + durabilidade,
  detalhe à direita com EQUIPAR/DESEQUIPAR.
- Abrigo mostrado como "Cabana" (guia); renomear em produção
  é decisão do Marcelo. Cerca/Mesa de Trabalho/Corda entram
  como placeholders "Em breve" (Mesa com selo Mesa, como o
  guia) — sistemas NÃO implementados. Fogueira forte travada
  com selo Mesa.
- 8 ícones novos pelo mesmo sistema desenhado em código
  (ferramentas/desenhar_icones_guia.py): chapeu, camisa,
  escudo, cabana, cama, cerca, corda, mesa em
  laboratorio_visual/ui/icones_guia/ (PNG pendentes de upload
  pelo pai; na produção iriam para ui/icons/).
- Sonda atualizada: 27 verificações OK, 0 erros (placeholders
  recusados, desconto real, equipar, tocha). Headless 120
  quadros 0 erros. Draw calls 562 no enquadramento.
  Produção intocada (MD5s iguais ao head b870768a).

## Aplicado em produção (2026-12-12, "Pode aplicar")

- `ui/inventory.gd` reescrito no layout do guia (moldura de
  madeira, cantos dourados, placa, Fechar vermelho, Nino 3D no
  pedestal de pedra com pose do pivô no quadril, lugares
  Cabeça/Peito/Mão Esquerda/Mão Direita, abas Inventário marrom /
  Livro de Sobrevivência verde, grade 4×3 com nomes, detalhe fixo
  à direita). Toque curto seleciona; arrastar grade↔Mão Direita
  continua a equipar/desequipar (só na aba Inventário).
- Catálogo/custos num sítio só: `scripts/resources.gd`
  (`get_survival_book_entries/state`, `get_craft_cost`); custos de
  ferramentas/reparo vêm de `tools.gd`, de construções de
  `placement.gd`, Tocha/Fogueira forte de `RECIPES`. A UI não
  duplica custos.
- Crafts básicos em qualquer lugar pelo Livro: Machado, Picareta,
  Pá, Facão, Tocha, Reparar (só ferramentas gastas) e
  Fogueira/Cabana/Cama por Posicionar (fecha a Mochila, fantasma,
  recursos só ao Confirmar). Fogueira forte travada com selo MESA
  (`try_craft` também recusa). Cerca/Corda/Mesa de Trabalho são
  placeholders "Em breve", nunca criáveis — sem sistema de mesa.
- **Cabana**: nome de exibição do guia; id interno continua
  `abrigo` (saves/missões intactos). Placement, missões e HUD de
  prioridade dizem Cabana.
- **Criar aposentado**: botão e caderno removidos de
  `resources.gd` (2.119→1.466 linhas); `open_crafting()` é no-op
  e `is_crafting_open()` é false para os chamadores antigos. A
  ranhura `criar` do arco fica (Dormir/Cancelar), geometria do
  HUD intacta; Coletar continua no centro do arco. Tecla C abre a
  Mochila direto no Livro. A regra de proximidade 6C para crafts
  básicos deixou de existir (decisão do guia/livro); calor continua
  a exigir fogueira/cabana/tocha reais.
- 8 ícones do guia copiados para `ui/icons/` (cabana, cama,
  camisa, cerca, chapeu, corda, escudo, mesa; 34 ícones no total).
  PNGs pendentes de upload pela interface web do GitHub; os
  `.import` vão no snapshot de texto.
- Ajustes visuais da auditoria: painel da Mochila acima do HUD
  (`z_index=40`, a engrenagem já não sobrepõe), grade 4×3 inteira
  visível (sem título repetido à direita, células 118×124).
- Sonda `ferramentas/auditar_mochila_producao.gd` (Xvfb 1280×720,
  cena real): **90 verificações OK, 0 erros** — BotaoCriar/
  PainelCrafting ausentes, missões 0→5 com tocha pelo Livro,
  desconto certo, falta/placeholders/MESA recusam sem descontar,
  equipar/desequipar por detalhe e arrastar, reparar, posicionar
  Fogueira/Cabana/Cama pelo Livro, calor congela na Mochila e sobe
  fechada, save/load v2 e save antigo v1 preservam inventário e
  equipamento. Draw calls: fechado 398, Livro aberto 495,
  Inventário aberto 507 (VM llvmpipe, não é FPS do S24).
- Regressões: rota do setor 34/34 waypoints (headless),
  interseções ilha principal 0 pares (25 pares são vegetação
  natural do setor, x≥38,5), headless 120 quadros 0 erros.
- Capturas: ilha-de-aurora-mochila-producao-{inventario,
  livro-pronto,livro-falta,mesa,noite}.png.
- Validação no S24 pendente.

## Slots vazios + desequipar devolve ao inventário (2026-12-13)

Regra do Marcelo aplicada em produção (`ui/inventory.gd`):
- Slots do Inventário começam **vazios** (célula em branco, sem
  ícone, nome nem contagem) e só ficam ocupados depois de o item
  ser obtido/criado; ao voltar a zero (gasto/consumido), o slot
  esvazia outra vez. Grelha **estável**: cada item tem sempre o
  mesmo lugar (12 células). Detalhe de slot vazio: "VAZIO", sem
  ação de equipar.
- Ferramenta **equipada sai do slot** (está na Mão Direita; o
  detalhe continua a mostrar a ferramenta com DESEQUIPAR).
  **Desequipar devolve ao inventário** por três vias: botão
  DESEQUIPAR do detalhe, arrastar da mão de volta à grade e
  **tocar no lugar Mão Direita** (novo). Reequipar funciona;
  tocha mantém a regra das mãos (esquerda com ferramenta,
  direita sem). Save/load preserva obtido/equipado.
- Sonda `ferramentas/auditar_slots_inventario.gd` (Xvfb
  1280×720, cena real): **42 verificações OK, 0 erros** — início
  tudo vazio, coletar madeira ocupa só esse slot, criar Machado
  ocupa e Pedra gasta a zero esvazia, equipar esvazia o slot,
  desequipar pelas três vias devolve, tocha troca de mão,
  recursos a zero esvaziam, save/load. Draw calls: fechado 324,
  Inventário vazio aberto 422 (VM llvmpipe, não é FPS do S24).
  Headless 120 quadros: 0 SCRIPT ERROR.
- Capturas: ilha-de-aurora-slots-{vazio,parcial,equipado,
  desequipado}.png. Validação no S24 pendente.
