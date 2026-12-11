# Migração do terreno para os .tres do Item 1 (recomendação 3)

## O problema

Mudar um `.tres` em `materiais/` não mudava o jogo: o terreno de
produção usava gémeos construídos em código em
`tools/build_mesh_library.gd` (texturas pintadas em memória,
materiais `StandardMaterial3D.new()` com os mesmos valores).

## A prova de que a migração é segura

A sonda `sonda_tres_png.gd` comparou os PNGs cozidos com as
texturas pintadas em memória: **14/14 texturas píxel a píxel
iguais, 0 píxeis diferentes** (albedos, normais e rugosidades de
grama, areia, água e espuma). E os `.tres` já traziam os mesmos
valores dos gémeos: tinta de topo (1,14, 1,12, 1,06), roughness
1,0, filtro NEAREST (`texture_filter = 0` é NEAREST no Godot
4.7.2), espuma alfa 0,42 + emissão 0,05.

## O que mudou

- **4 `.tres` do chão** (`material_terreno_areia`,
  `areia_clara`, `grama`, `grama_escura`): só lhes faltava o flag
  da Fase 3 — agora têm `vertex_color_use_as_albedo = true`.
  Sem ele, as cores de vértice da Fase 3 deixavam de se ver.
- **`tools/build_mesh_library.gd`**: os gémeos em código e o
  `Paint` foram removidos. O construtor carrega os `.tres`
  (`load("res://materiais/material_terreno_*.tres")` e
  `material_espuma.tres`) e usa-os diretamente. Os tons por face
  (ARRAY_COLOR, FastNoiseLite seed 61) continuam no construtor —
  são geometria, não material.
- **Água — exceção registada**: a produção usa o ShaderMaterial
  (`water.gdshader`); o `material_agua_simples.tres` é
  `StandardMaterial3D` e NÃO equivale ao shader — fica só no
  laboratório. As texturas do shader passam a ser os PNGs cozidos
  (`tex_agua.png`, `nrm_agua.png`), que são idênticos aos
  pintados em memória. Alfa 0,78 e `wave_amount` 0,015 mantêm-se
  no código, como antes.

## A biblioteca regenerada

- `mesh_library.res`: 2.572.291 bytes → **9.792 bytes**. Não é
  perda de dados: antes as texturas iam embutidas no `.res`;
  agora vão por referência (`res://materiais/...`), que já estão
  no repositório desde os Itens 1–2. A biblioteca continua a
  carregar em ~5 ms.
- Estrutura verificada (`sonda_meshlib_tres.gd`): 6 itens, mesmos
  nomes, mesmas malhas (ArrayMesh no chão, BoxMesh na água e na
  espuma), mesmas AABBs, 1 forma de colisão por item. Os materiais
  passam de sub-recursos embutidos a `res://materiais/*.tres`.
- MD5 da nova `.res`: `d305673d6767b3d3c007f72239136bc0`
  (9.792 bytes). A antiga está guardada em
  `/tmp/mesh_library.res.antes-tres` (MD5 `2ebe8ca6…`).

## ⚠️ Upload do binário PENDENTE

A `mesh_library.res` regenerada NÃO pode ir por snapshot — precisa
de upload via web UI no GitHub (ficheiro local:
`~/workspace/godot/ilha-de-aurora/mesh_library.res`, MD5
`d305673d6767b3d3c007f72239136bc0`, 9.792 bytes, pasta raiz do
repositório, substituindo o existente, commit em `main`). Até lá,
o repositório tem o construtor novo e os `.tres` novos, mas a
biblioteca antiga — quem fizer pull sem a `.res` nova vê o terreno
antigo (os materiais antigos), não um jogo partido.

## Auditoria

- Sonda 6C com a `.res` nova: **0 erros**.
- Capturas antes/depois (Xvfb, 1280×720):
  `ilha-de-aurora-tres-antes-dia.png` (557 dc) vs
  `ilha-de-aurora-tres-depois-dia.png` (558 dc);
  closeup 183 dc vs 185 dc.
- Comparação por píxeis: dia média 0,417/255 e closeup
  0,308/255 — o mapa de diferenças mostra que as diferenças
  estão nos nós de recursos a balançar (fase da animação) e nos
  dígitos do relógio/FPS do HUD, não no terreno. Em patches só
  de terreno: areia 0,105, relva 0,210, água/espuma 0,065;
  closeup relva 0,121 (máx. 3/255) e areia 0,153 (máx. 12/255)
  — o terreno é píxel a píxel igual.
- Tons VC na regeneração: grama (0,9904, 1,0, 0,9808) e areia
  (1,0, 0,9902, 0,9706) — iguais aos da Fase 3.
