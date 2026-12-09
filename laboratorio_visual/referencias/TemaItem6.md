# Item 6 — Theme + StyleBoxFlat (consolidação)

Data: 2026-12-09 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main

## Status: implementado e auditado no laboratório; validação no S24 pendente

## 1. O que foi consolidado

O ficheiro único reutilizável continua a ser
`laboratorio_visual/ui/TemaBase.tres` (não foi criado nenhum tema
duplicado). Ele já existia do item 1; o item 6 completou-o com os
estilos que faltavam e alinhou o painel ao estilo real do jogo.

### Valores e fontes (nada inventado)

| Item do tema | Valor | Fonte |
|---|---|---|
| Painel: fundo | (0.16, 0.12, 0.08, 0.88) | `ui/ilha_gohud.gd` `hud_panel_style()` |
| Painel: rebordo | 2 px, (0.93, 0.86, 0.68) | `ui/ilha_gohud.gd` `hud_panel_style()` |
| Painel: cantos | 20 px | `ui/ilha_gohud.gd` `hud_panel_style()` |
| Botão normal: fundo | (0.35, 0.24, 0.16, 0.92) | `TemaBase.tres` do item 1 |
| Botão normal: rebordo | 3 px, (0.78, 0.63, 0.40) | `TemaBase.tres` do item 1 |
| Botão hover: fundo | (0.42, 0.29, 0.19, 0.95) | `TemaBase.tres` do item 1 |
| Botão premido: fundo | (0.24, 0.16, 0.10, 0.98) | `TemaBase.tres` do item 1 |
| Botão desativado: fundo | (0.45, 0.42, 0.38) | `ui/themed_buttons.gd` (disabled) |
| Botão desativado: rebordo | 2 px, (0.7, 0.65, 0.55) | `ui/themed_buttons.gd` (disabled) |
| Botões: cantos | 12 px, margens 14/8 | `TemaBase.tres` do item 1 |
| Texto: creme | (1, 0.97, 0.88) | `ui/ilha_gohud.gd` COL_CREAM |
| Texto hover: branco | (1, 1, 1) | `ui/themed_buttons.gd` |
| Texto desativado | (0.85, 0.82, 0.75) | `ui/themed_buttons.gd` |
| Sombra de texto | (0, 0, 0, 0.5), offset (1, 1) | `ui/themed_buttons.gd` |
| Botão: fonte 18; Rótulo: fonte 20 | — | `TemaBase.tres` do item 1 |
| Circular normal: fundo | (0.353, 0.243, 0.157, 0.922) | `ui/themed_buttons.gd` `style_pill()` / `ui/botao_circular.gd` (#5A3E28) |
| Circular: rebordo | 3 px, (0.784, 0.631, 0.396) | idem (#C8A165) |
| Circular: cantos | 999, sombra 0.431/4 px/(0,3) | `ui/botao_circular.gd` (raio 999) |
| Circular hover: fundo | (0.39, 0.27, 0.18, 0.922) | `ui/themed_buttons.gd` `style_pill()` |
| Circular premido: fundo | (0.243, 0.161, 0.102, 0.98) | `ui/themed_buttons.gd` `style_pill()` |
| Circular premido: rebordo | (0.941, 0.788, 0.529) | `ui/themed_buttons.gd` `style_pill()` |
| TextureButton: estilos | StyleBoxEmpty (a textura mostra-se) | decisão do item 6 (ver §4) |

Mudança face ao item 1: o painel passou de cantos 8 px / alfa 0.95
para cantos 20 px / alfa 0.88, para ficar igual ao `hud_panel_style()`
real do jogo. Todo o resto do painel já era igual.

### Tipos de tema no ficheiro

`Button` (normal/hover/pressed/disabled/focus + cores de fonte),
`Label` (cor, sombra, fonte 20), `PanelContainer` (painel),
`TextureButton` (estilos vazios — a imagem é o visual) e
`BotaoCircular` (normal/hover/pressed/disabled/focus + cores de
fonte) — o tipo `BotaoCircular` guarda no tema o estilo circular
do jogo (madeira + rebordo dourado, raio 999), que vive em
`ui/botao_circular.gd` + `BotaoCircular.tscn` (não duplicados aqui).

## 2. Cena de teste

`laboratorio_visual/ui/ThemeTeste.tscn` + `theme_teste.gd`
(constrói tudo em runtime a partir do tema da raiz):

- Painéis de madeira escura (inclui painel dentro de painel).
- Botões com os 4 estados: normal, hover (estilo), premido (estilo)
  e desativado — os dois do meio são demonstrações de estilo
  (o stylebox do tema aplicado como normal), rotulados como tal;
  os botões Testar / Fechar / Guardar são botões reais.
- Botões circulares 96 px e 68 px (os tamanhos do jogo), um
  desativado, com ícones 256 px (`icone_coletar`, `icone_criar`,
  `icone_config`, `icone_cancelar`).
- Ícones em TextureRect (12 texturas 256 px: recursos, ferramentas,
  sol, lua, calor, frio).
- Moldura com ícone + TextureButton com `texture_normal`
  (`icone_mochila.png`).
- HUD completo de teste: cápsula de recursos (12/7/3/2/1),
  objetivo, relógio 08:00, calor 100, noite 21:00.

`HUDTeste.tscn` (item 1) continua a usar o mesmo `TemaBase.tres`
e não foi alterado.

## 3. O que NÃO foi tocado

`res://scenes/main.tscn`, `mesh_library.res`, GridMap, `ui/*.gd`
e `ui/*.tscn` fora do laboratório, ícones, shaders e materiais
originais. O `BotaoCircular` do jogo não foi substituído nem
duplicado: a demonstração usa a mesma estrutura (Button +
TextureRect filho "Icone" com 14 px de margem).

## 4. Descoberta: TextureButton não desenha styleboxes sem textura

Provado por sonda (Godot 4.7.2): um `TextureButton` com um
`StyleBoxFlat` circular como override de tema **não desenha nada**
(pixel do centro = cor de fundo da viewport), enquanto um `Button`
com o mesmo override desenha o círculo (centro ≈ madeira
0.353, 0.243, 0.157). Por isso os botões circulares da demonstração
são `Button` + `TextureRect` — exatamente como o `BotaoCircular`
do jogo — e o `TextureButton` fica só para o botão com imagem
(`texture_normal`), onde a textura existe. Os estilos
`TextureButton` do tema são `StyleBoxEmpty` por essa razão.

## 5. Correções durante a auditoria

1. `Color(0, 0, 0, 0.5, 1)` com 5 argumentos no `.tres` (sombra de
   texto) — `Color` só aceita 4; corrigido para 4 argumentos.
2. `TextureButton.stretch_mode` com enum de `TextureRect` e
   `expand_mode` inexistente — corrigido para
   `ignore_texture_size = true` + `TextureButton.STRETCH_KEEP_ASPECT_CENTERED`.
3. Botões circulares de 68 px ovais (o `HBoxContainer` esticava-os
   à altura da fila de 96 px) — corrigido com
   `size_flags_vertical = SHRINK_CENTER`.

## 6. Auditoria

- `TemaBase.tres` carrega e é usado por `HUDTeste.tscn` e por
  `ThemeTeste.tscn` (sonda: 12/12 entradas de estilo presentes).
- `ThemeTeste.tscn` + `HUDTeste.tscn`: 0 ERROR / 0 SCRIPT ERROR.
- Cena principal: 120 quadros, 0 ERROR / 0 SCRIPT ERROR.
- Ilha principal intacta (MD5s verificados).
- Nenhum ficheiro alterado fora de `laboratorio_visual/ui/`.

## 7. Limitações

- O tema do jogo em produção continua a ser aplicado por código
  (`ilha_gohud.gd` + `themed_buttons.gd`); o `TemaBase.tres` é a
  consolidação de laboratório — a adoção no jogo é um passo
  separado, a decidir depois da validação no S24.
- Os estados hover/premido da demonstração são styleboxes
  aplicados, não estados ao vivo (só os botões reais reagem).
- O `Main.tscn` do laboratório não mostra o tema (é uma cena 3D).

## 8. Próximo passo

Item 7 — TextureRect + TextureButton: manter e organizar ícones,
molduras, retratos e botões da interface.
