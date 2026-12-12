# Novo HUD — protótipo (laboratório)

Data: 2026-12-10 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main

## Status

Protótipo implementado e auditado no laboratório; **aplicado em
produção em 2026-12-11** após aprovação do Marcelo — ver
`HudNovoProducao.md`. Validação no S24 pendente.

## 1. A ferramenta que mais se destaca

**Theme + StyleBoxFlat** — um só tema reutilizável
(`laboratorio_visual/ui/TemaBase.tres`, do item 6) comanda TODOS
os painéis e botões do HUD. Em produção o estilo ainda vive
espalhado por código: `ui/ilha_gohud.gd` (`hud_panel_style()`),
`ui/themed_buttons.gd` (`style_pill()`, `style_button()`,
`_flat()`) e `ui/botao_circular.gd` criam StyleBoxFlat por
elemento. O protótipo prova que dá para ter o mesmo visual com
zero StyleBoxFlat criado em código: a sonda verifica que
`hud_novo.gd` tem 0 ocorrências de `StyleBoxFlat.new` e 13 usos
de `get_theme_stylebox()`.

## 2. O HUD atual (lido do código)

| Elemento | Medida/posição atual | Fonte |
|---|---|---|
| Retrato | 64×64, redondo | resumo do projeto |
| Cápsula de recursos | 450×44, 6 ícones desenhados | resumo do projeto |
| Objetivo | 562×36 | resumo do projeto |
| Relógio | sol/lua + hora | `scripts/day_night.gd` |
| Calor | pílula chama/floco + GoBar, só à noite e < 100 | `scripts/warmth.gd` |
| FPS | pílula, ligada por omissão | resumo do projeto |
| Arco de ações | raio 175 px; Rotacionar 260 px / 67,5° | `ui/ilha_gohud.gd` `arc_centers()` |
| Botões circulares | 96 px primário, 68 px secundário | `ui/botao_circular.gd` |
| Painéis | madeira escura (0.16,0.12,0.08,0.88), rebordo 2 px (0.93,0.86,0.68), cantos 20 px | `ui/ilha_gohud.gd` `hud_panel_style()` |
| Joystick | raio 110, anel duplo, marcas N/E/S/O | `ui/ilha_gohud.gd` |

Pontos fracos observáveis no código/layout (não são queixas
inventadas do utilizador):
1. Cinco pílulas flutuantes (cápsula, objetivo, relógio, calor,
   FPS) com offsets absolutos e estilo aplicado por código em
   sítios diferentes — sem uma única fonte de verdade.
2. Tudo com o mesmo peso visual: objetivo, recursos, relógio e
   calor competem; nada diz o que é urgente.
3. As pílulas são só de leitura — não há filtro nem secção
   recolhível; para ver detalhe é preciso abrir o caderno ou
   a Mochila.
4. O calor só aparece à noite e abaixo de 100 — a informação
   aparece e desaparece.

## 3. O novo HUD (protótipo)

Cena: `laboratorio_visual/ui/HudNovo.tscn` + `hud_novo.gd`
(1280×720, Android landscape). Tudo construído em runtime a
partir do TemaBase.tres.

### O que mudou (antes → depois)

| Elemento | Antes | Depois |
|---|---|---|
| Barra superior | 5 pílulas flutuantes | 1 barra única com retrato 64 + cápsula + objetivo + relógio + calor + FPS, gaps de 12 px |
| Cápsula | 450×44 | 360×44 (ícones 24 px, contagens a 16) — cabe na barra |
| Objetivo | 562×36, texto completo | 360×36, texto curto; texto completo na faixa de detalhe |
| Prioridade | inexistente | Secção POR PRIORIDADE: cartões Alta (3) / Média (3) / Baixa (2) clicáveis + lista com selos |
| Filtros | inexistentes | Pílulas Todas / Recursos / Ações / Sistema clicáveis; combinam com a prioridade |
| Secções | fixas | Cabeçalhos clicáveis (▼/▶) recolhem/expandem cada secção |
| Detalhe | só no caderno/Mochila | Tocar numa pílula da barra abre a faixa de detalhe; tocar numa linha expande o detalhe + toast |
| Calor | pílula que aparece/desaparece | Sempre visível na barra (demonstração), com barra verde 72×12 |
| Joystick | raio 110, sem interatividade de demonstração | Zona 220×220 recolhível, base circular 140 + manete 68, toque mostra toast |
| Arco | raio 175 / Rotacionar 260 px, 67,5° | Igual (geometria aprovada mantida); Rotacionar escondido até «Modo posicionar: ON» |
| Toast | avisos do jogo | Toast inferior (2 s) em cada toque |

### O que ficou igual

A informação (contadores 12/7/3/2/1 + ferramenta 62, objetivo,
08:00, calor 100, 60 FPS), a paleta (madeira escura, rebordo
dourado, creme), os ícones (as 25 texturas reais de
`res://ui/icons/`, só referenciadas), a geometria do arco e a
estrutura Button + TextureRect "Icone" (TextureButton não
desenha styleboxes sem textura — item 6). Nenhum sistema novo
de jogo foi criado: as 8 linhas de prioridade são a mesma
informação do HUD atual, reagrupada.

### Itens de prioridade (demonstração)

- Alta (3): «Calor baixo — volta à fogueira», «Objetivo: chegar
  aos destroços», «Tocha por criar».
- Média (3): «Durabilidade do machado: 62», «Abrigo por
  construir», «Noite às 21:00».
- Baixa (2): «FPS 60», «Mochila: 12 itens».

## 4. Auditoria

Sonda `laboratorio_visual/ferramentas/sonda_hud.gd` (Xvfb,
viewport real 1280×720):

- 120 quadros + interações: **0 ERROR / 0 SCRIPT ERROR**
  (só o ALSA da VM, sem placa de som).
- Tema único: raiz com `TemaBase.tres`; 0 `StyleBoxFlat.new`.
- Filtros: Alta→3, Média→3, Baixa→2, Recursos→3, Ações→2,
  Sistema→3, Todas→8, Alta+Recursos→1; tocar outra vez no
  cartão limpa o filtro.
- Linha expande detalhe + toast; pílulas da barra abrem a
  faixa de detalhe; cabeçalhos recolhem/expandem.
- Rotacionar oculto → visível em modo posicionar → oculto.
- Sem sobreposição entre secções nem entre botões do arco;
  tudo dentro do viewport 1280×720.
- Arco medido: Criar/Pular/Agachar a 175,0 px do Coletar;
  Rotacionar a 260,0 px.

### Defeitos encontrados pela captura e corrigidos

1. **Sobreposição real a 720 px** (painel de prioridades
   144..492 × zona do joystick 484..720): a sonda em headless
   usa viewport 1280×1280 e não a apanhou — a captura Xvfb
   sim. Corrigido: painel até 476, rolagem 190→150 px. A
   sonda passou a correr sob Xvfb (viewport real 1280×720);
   `DisplayServer.window_set_size()` não muda o viewport
   headless — fica registado.
2. **Selo ALTA cortado na borda do painel**: o título da linha
   (Label) tinha largura mínima igual ao texto e empurrava o
   selo para fora. Corrigido: título a 16 px com elipse
   (`OVERRUN_TRIM_ELLIPSIS`) + título mais curto + selo com
   largura mínima 44 px.
3. **Barra de calor a transbordar da pílula**: o ColorRect
   esticava-se à altura total do HBox. Corrigido:
   `size_flags_vertical = SHRINK_CENTER`.
4. **Toast por cima do botão «Modo posicionar»**: toast
   subido para -120..-72 px.
5. **Rótulo de fundo escondido atrás do painel**: movido para
   (470, 300).
6. **Base do joystick cinzenta** (estilo `disabled` do tema):
   passou a botão normal com `mouse_filter = IGNORE`; a
   manete ficou sem ícone (círculo de madeira limpo).
7. **Erros de inferência de tipo** (`var cc := cat`,
   `var nn := nome` — Variant de iteração): anotados
   explicitamente (`: String`). Sem esta correção o script
   nem carregava e a sonda ficava pendurada sem `quit()`.

### Desempenho (VM, Xvfb/opengl3 — NÃO é telefone)

`sonda_hud_perf.gd`: **117 draw calls, 841 objetos, 13.038
primitivas** (cena do protótipo: HUD completo + fundo de
demonstração). Em headless o contador devolve 0 — mediu-se
sob Xvfb, como na tarefa de animação. Nenhum FPS de telefone
foi medido ou inventado.

## 5. Limitações

- O fundo é de demonstração (céu/areia lisos), não é o jogo —
  o HUD lê-se sobre o jogo real de forma diferente.
- O calor está sempre visível aqui; no jogo só aparece à
  noite e abaixo de 100.
- A lista de prioridades é estática (8 itens fixos) — na
  produção teria de ser gerada a partir de `missions.gd`,
  `warmth.gd` e `resources.gd`.
- O joystick não arrasta de verdade (a manete só mostra o
  toast); o arrastar real vive em `ui/joystick.gd`.
- O retrato é um rosto desenhado simples, não o
  `retrato_nino.gd` do jogo.

## 6. Integração na produção (NÃO feita — pendente de aprovação)

Exigiria, no mínimo:
1. Adotar o `TemaBase.tres` no jogo (hoje o tema vive por
   código em `ilha_gohud.gd` + `themed_buttons.gd`) ou
   replicar as mudanças de layout nesses ficheiros.
2. Mudar `scripts/main.gd` (barra superior única, faixa de
   detalhe, secção de prioridades, toast) e `ui/*.gd`
   conforme o caso.
3. Gerar a lista de prioridades a partir dos sistemas reais
   (missões, calor, recursos) em vez de itens fixos.
4. Manter a geometria do arco e o `BotaoCircular` — já
   provados; só o invólucro muda.
5. Validar no S24: toque, leitura a 1280×720 real, área
   segura (notch) e os 8 itens de prioridade.

## 7. Ficheiros

- `laboratorio_visual/ui/HudNovo.tscn`
- `laboratorio_visual/ui/hud_novo.gd`
- `laboratorio_visual/ferramentas/sonda_hud.gd`
- `laboratorio_visual/ferramentas/sonda_hud_perf.gd`
- `laboratorio_visual/ferramentas/capturar_hud_novo.gd`
- `laboratorio_visual/referencias/HudNovo.md` (esta nota)

Capturas (fora do repositório):
- `ilha-de-aurora-lab-hud-novo.png` (MD5
  `664a6fb3fda4a5a77d0bfa29e92f261d`, 1280×720)
- `ilha-de-aurora-lab-hud-novo-closeup.png` (MD5
  `d5a48b4c581bc56e6cca94c604c937e5`, recorte 0,0–470,500
  ampliado 2×)
