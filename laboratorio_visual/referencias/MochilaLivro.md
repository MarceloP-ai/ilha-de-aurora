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
