# Verificação — Fase 7: TemaBase, botões circulares e ícones (Itens 6/7)

Data: 2026-12-11 · Godot 4.7.2 · Projeto: `~/workspace/godot/ilha-de-aurora/`
Âmbito: verificação apenas leitura (nenhum ficheiro de produção alterado, nenhum push).

## 1. O que foi verificado

- `laboratorio_visual/ui/TemaBase.tres`: tipos definidos e quais estão
  ligados ao código de produção.
- Contagem de `StyleBoxFlat.new()` no código de produção.
- Botões circulares: `Button` + `TextureRect` vs `TextureButton`.
- Os 25 ícones de `ui/icons/`: referenciados ou órfãos.
- Carga do tema no arranque (via teste headless de 120 fotogramas).

## 2. TemaBase.tres — 29 tipos definidos, 24 ligados em produção

Ficheiro: 898 linhas, 29 854 B, **55 sub-recursos** (54 `StyleBoxFlat` +
1 `StyleBoxEmpty`, o `focus` partilhado). Tipos distintos: 29.

### 2.1 Tipos ligados ao código de produção — 24

Via `IlhaGohud.estilo_box("Tipo", "estado")` direto em `scripts/`/`ui/`
(20 tipos): `Aba`, `AbaSelecionada`, `BarraDurabilidade`,
`BotaoMadeiraSimples`, `BotaoNavegacao`, `CapaCaderno`, `CartaoCaderno`,
`MolduraMochila`, `PainelEscuro`, `PainelHUD`, `PanoItens`,
`PanoPersonagem`, `PapelCaderno`, `Pilula`, `SlotEquipamento`,
`SlotEquipamentoMau`, `SlotEquipamentoOk`, `SlotMochila`,
`SlotMochilaDim`, `SlotMochilaSel`.

Via o mapa `kind → tipo` de `ui/themed_buttons.gd:99-110`
(`_tipo_botao`, usado por `style_button` e `_aplicar_cores_fonte`)
(4 tipos): `BotaoPrimario` (`"primary"`), `BotaoEscuro` (`"dark"`),
`BotaoFolha` (`"leaf"`), `BotaoMadeira` (predefinido). Chamadas reais
confirmadas, ex.: `scripts/main.gd:644` (`"dark"`), `:671` (`"leaf"`),
`:836` (`"primary"`); `scripts/resources.gd:926`; `ui/inventory.gd:1002`.

### 2.2 Tipos definidos mas NÃO ligados em produção — 5

| Tipo | Estado |
|---|---|
| `BotaoCircular` | Definido no tema, mas **nenhum código de produção o referencia**. Só o laboratório o usa (`laboratorio_visual/ui/hud_novo.gd:131-135`, via `get_theme_stylebox`). Os botões circulares de produção usam estilos embutidos em `scenes/botao_circular.tscn` (ver §4 — com uma divergência). |
| `Button` | Tipo embutido do Godot. O `TemaBase` nunca é atribuído como `.theme` de nenhuma cena de produção — só é carregado por `IlhaGohud.tema_base()` (`ui/ilha_gohud.gd:44`) para `get_stylebox`/`get_color`. A entrada está dormente em produção. |
| `Label` | Idem — dormente em produção (as cores de fonte são postas por `add_theme_color_override` explícitos). |
| `PanelContainer` | Idem — 0 referências em `scripts/`/`ui/`/`scenes/`. |
| `TextureButton` | Idem — 0 ocorrências em produção; os 5 estados são `StyleBoxEmpty` no tema, de acordo com a regra do Item 6 (ver §5). |

Nota sobre a contagem: a migração (Onda 2) falou em "25 tipos de
produção". A contagem rigorosa é **24 ligados + `BotaoCircular`
definido-mas-não-ligado = 25**; os 4 tipos embutidos (`Button`, `Label`,
`PanelContainer`, `TextureButton`) existem no `.tres` mas não atuam em
produção porque o tema nunca é atribuído como tema da cena.

### 2.3 Carga do tema

`ui/ilha_gohud.gd:40` — `TEMA_BASE_PATH :=
"res://laboratorio_visual/ui/TemaBase.tres"`, carregado com `load()` em
`tema_base()` e reutilizado (`static var _tema_base`). No teste headless
de 120 fotogramas de `main.tscn`: **0 ERROR**, nenhum `push_error` de
"estilo em falta no TemaBase" — o tema carrega e todos os estilos
pedidos existem.

## 3. `StyleBoxFlat.new()` no código de produção — 2, ambos fallbacks de erro

Pesquisa em `scripts/` + `ui/` + `scenes/` + `tools/`: **2 ocorrências**,
ambas em `ui/ilha_gohud.gd`, ambas em ramos de erro nunca atingidos em
funcionamento normal:

| Linha | Contexto |
|---|---|
| `ilha_gohud.gd:59` | `estilo_box()`: se `get_stylebox()` devolve `null`, `push_error("IlhaGohud: estilo em falta no TemaBase: …")` e devolve `StyleBoxFlat.new()`. |
| `ilha_gohud.gd:104` | `hud_panel_style()`: se o `estilo_box("PainelHUD", "panel")` devolve `null`, devolve `StyleBoxFlat.new()`. |

(A linha 100 é só um comentário a comparar margens com o antigo
`StyleBoxFlat.new()`.) No resto do repo há 80 ocorrências, todas no
addon Gohud (`addons/gohud/`) — fora do âmbito, intocado. **Objetivo da
Onda 2 confirmado: 0 construções de estilo no caminho normal do HUD.**

## 4. Botões circulares — `Button` + `TextureRect`, confirmado

- `scenes/botao_circular.tscn`: nó raiz `Button` (`BotaoCircular`,
  `ui/botao_circular.gd`) + filho `Icone` do tipo `TextureRect`
  (margens 14 px, `expand_mode = 1`, `stretch_mode = 5`). Instanciado
  em produção em `scripts/main.gd` (saltar, agachar, configurações),
  `scripts/resources.gd` (coletar, criar) e `scripts/placement.gd`
  (confirmar, cancelar, rodar).
- `TextureButton`: **0 ocorrências** em `scripts/`/`ui/`/`scenes/`/`tools/`.
  Só existe no laboratório (`laboratorio_visual/ui/theme_teste.gd`,
  `icones_teste.gd`, `hud_novo.gd`), sempre **com `texture_normal`**,
  conforme a regra do Item 6 (o `TextureButton` não desenha styleboxes
  sem textura — provado na sonda do Item 6).
- Os estilos do botão circular em produção são 5 `StyleBoxFlat`
  embutidos no `.tscn` (normal/hover/pressed/disabled/focus), **não**
  os do tipo `BotaoCircular` do tema.

### 4.1 ⚠ Divergência encontrada (NÃO corrigida — tarefa só de leitura)

O estado **desativado** diverge entre o tema e a cena de produção:

| | `TemaBase` (`StyleBoxFlat_circ_d`) | `scenes/botao_circular.tscn` (`StyleBoxFlat_disabled`) |
|---|---|---|
| `bg_color` | (0.45, 0.42, 0.38, 1) | (0.25, 0.22, 0.2, 0.9) |
| `border_width` | 2 px | 3 px |
| `border_color` | (0.7, 0.65, 0.55, 1) | (0.5, 0.45, 0.38, 1) |

Os estados normal/hover/pressed coincidem (diferenças ≤ 0.001, só
arredondamento: ex. normal (0.353, 0.243, 0.157, 0.922) no tema vs
(0.35294, 0.24314, 0.15686, 0.92157) na cena). O `focus` é transparente
nos dois. Como a cena usa os estilos embutidos, **o botão desativado
renderiza o cinzento mais escuro da cena, não o do tema**. Não foi
alterado nada (a tarefa proíbe modificar produção); fica a decisão:
alinhar a cena com o tema, ou alinhar o tema com a cena, ou ligar a
cena ao tipo `BotaoCircular` do tema.

## 5. Ícones — 25/25 referenciados, 0 órfãos

`ui/icons/`: 25 PNGs `icone_*.png` (256×256). Cada um é referenciado em
≥ 2 ficheiros de código/cena (contagem por nome, em `scripts/`/`ui/`/
`scenes/`/`laboratorio_visual/`/`tools/`):

| Ícone | Ficheiros | Ícone | Ficheiros |
|---|---|---|---|
| `icone_agachar` | 3 | `icone_pa` | 2 |
| `icone_calor` | 5 | `icone_picareta` | 3 |
| `icone_cancelar` | 3 | `icone_pular` | 3 |
| `icone_coletar` | 4 | `icone_recurso_folhas` | 5 |
| `icone_config` | 4 | `icone_recurso_madeira` | 5 |
| `icone_confirmar` | 2 | `icone_recurso_minerio` | 5 |
| `icone_criar` | 4 | `icone_recurso_pedra` | 5 |
| `icone_dormir` | 4 | `icone_recurso_sucata` | 5 |
| `icone_facao` | 2 | `icone_rotacionar` | 3 |
| `icone_frio` | 5 | `icone_sol_dia` | 5 |
| `icone_lua` | 5 | `icone_sol_entardecer` | 3 |
| `icone_machado` | 4 | `icone_tocha` | 4 |
| `icone_mochila` | 4 | | |

Mecanismo: `ui/themed_buttons.gd` (`_textura_para`, caminho dinâmico
`"res://ui/icons/icone_%s.png"`, com cache) e `ui/botao_circular.gd`
(`_textura_para`, mesmo padrão); a textura 256 px vence sempre e o
ícone desenhado por código (`themed_buttons.gd:_draw_icon`) fica só
como fallback quando não há textura. Nenhum ícone órfão, nenhum
ficheiro `ui/icons/` sem uso.

## 6. Teste headless (não-destrutivo)

`Godot_v4.7.2 --headless --path . res://scenes/main.tscn --quit-after 120`
— saída 0, **0 ERROR / 0 SCRIPT ERROR** em 120 fotogramas. A verificação
não perturbou nada.

## 7. Pendente

- **Divergência do botão circular desativado (§4.1)**: por decidir e
  corrigir (fora desta fase de verificação).
- **Ligar ou não o `BotaoCircular` de produção ao tipo do tema**:
  hoje o tipo existe no `TemaBase` mas a cena usa estilos embutidos;
  ligar eliminaria a duplicação e a divergência futura.
- **Validação S24 do HUD/tema/ícones**: pendente (o teste headless
  confirma carga e ausência de erros, não o aspeto no telemóvel).
- Os 4 tipos embutidos dormentes (`Button`, `Label`, `PanelContainer`,
  `TextureButton`) podem ficar no tema como documentação/reserva, ou
  ser removidos numa limpeza futura — sem efeito em produção hoje.
