# Verificação — Fase 8: Materiais do Item 1 em produção vs laboratório

Data: 2026-12-11 · Godot 4.7.2 · Projeto: `~/workspace/godot/ilha-de-aurora/`
Âmbito: verificação apenas leitura (nenhum ficheiro de produção alterado, nenhum push).

## 1. O que foi verificado

- Os 15 `StandardMaterial3D` de `materiais/*.tres`: conteúdo real de
  cada ficheiro (albedo, `normal_texture`, `roughness_texture`).
- Quais são referenciados por código/cenas de produção (`scripts/`,
  `ui/`, `scenes/`, `tools/`, `shaders/`) vs só pelo laboratório.
- `PaletaCores.tres` (17 cores) e o seu uso.
- As decisões registadas na auditoria do Item 1 (6 texturizados, 9 de
  cor lisa) contra o conteúdo atual dos ficheiros.

## 2. Resultado global — 1/15 materiais usado diretamente em produção

| Material | Texturas | Uso em produção | Uso no laboratório |
|---|---|---|---|
| `material_terreno_areia` | tex + nrm + rgh areia | — | `Main`, `TerrenoBase`, `MisturaBiomas`, `TexturasRuido`, `Pedras`, `AguaTeste`, `vertex_colors.gd`, `multimesh_vegetacao.gd`, `expansao_ilha.gd`, `ilha_grande.gd`, `AnimacaoNino.tscn` |
| `material_terreno_areia_clara` | tex + nrm + rgh areia | — | `Main`, `TerrenoBase`, `MisturaBiomas`, `TexturasRuido` |
| `material_terreno_grama` | tex + nrm + rgh grama | — (só o PNG `nrm_grama.png`, via shader — ver §3) | `Main`, `TerrenoBase`, `MisturaBiomas`, `TexturasRuido`, `Grama`, `Arvores`, `shader_material.gd`, `expansao_ilha.gd`, `ilha_grande.gd`, `gradient_texture2d.gd`, `vertex_colors.gd`, `multimesh_vegetacao.gd`, `VentoVegetacao`, `EfeitosAmbiente` |
| `material_terreno_grama_escura` | tex + nrm + rgh grama | — | `Main`, `TerrenoBase`, `MisturaBiomas`, `TexturasRuido` |
| `material_agua_simples` | tex + nrm + rgh água | — | `Main`, `TexturasRuido`, `AguaTeste` |
| `material_espuma` | tex + nrm + rgh espuma | — | `Main`, `TexturasRuido`, `AguaTeste`, `shader_material.gd` |
| `material_rocha` | nrm + rgh rocha (albedo liso) | — | `Main`, `TexturasRuido`, `Pedras`, `vertex_colors.gd`, `multimesh_vegetacao.gd`, `shader_material.gd`, `expansao_ilha.gd`, `ruinas.gd`, `caverna.gd`, `ilha_grande.gd` |
| `material_vegetacao_tronco` | nrm + rgh tronco (albedo liso) | — | `Main`, `TexturasRuido`, `Arvores`, `vertex_colors.gd`, `multimesh_vegetacao.gd`, `shader_material.gd`, `expansao_ilha.gd`, `ruinas.gd`, `ilha_grande.gd` |
| `material_vegetacao_folha` | nrm + rgh grama (albedo liso) | — | `Main`, `TexturasRuido`, `Grama`, `Arvores`, `vertex_colors.gd`, `multimesh_vegetacao.gd`, `shader_material.gd`, `expansao_ilha.gd`, `ruinas.gd`, `ilha_grande.gd`, `VentoVegetacao`, `EfeitosAmbiente` |
| `material_objeto_madeira` | nrm + rgh madeira (albedo liso) | **SIM — `scripts/main.gd:165` (`SETOR_MAT_MADEIRA`) e `:1240` (`load(...)`)** | `Main`, `TexturasRuido`, `ruinas.gd`, `caverna.gd` |
| `material_objeto_telha` | nrm + rgh grama (albedo liso) | — | `Main` |
| `material_objeto_metal` | sem texturas (liso) | — | `Main` |
| `material_personagem_cabelo` | sem texturas (liso) | — | `Main` |
| `material_personagem_pele` | sem texturas (liso) | — | `Main` |
| `material_personagem_roupa` | sem texturas (liso) | — | `Main` |

Pesquisa exaustiva por `materiais/material_*.tres` fora de
`laboratorio_visual/`: **1 única referência** — `material_objeto_madeira`
em `scripts/main.gd`. Todos os outros 14 materiais só aparecem em
ficheiros de `laboratorio_visual/`.

## 3. O que a produção usa de facto (em vez dos `.tres`)

- **Terreno/água/espuma:** `tools/build_mesh_library.gd` gera materiais
  procedurais gémeos (`_std_material` + `Paint.normal_map` / texturas
  pintadas, mesmos seeds e forças dos `.tres`) e assa-os em
  `mesh_library.res`. Confirmado: `mesh_library.res` contém **0
  ocorrências da string `materiais`**; `scenes/main.tscn` não referencia
  nenhum `materiais/*.tres` (só 2 `StandardMaterial3D` embutidos
  triviais — poeira — e o céu). Os `.tres` do Item 1 são por isso, hoje,
  **a referência de valores do laboratório, não os materiais de runtime
  do terreno**.
- **Vegetação com vento (Fase 4):** `scripts/main.gd:985-986` carrega
  diretamente os PNGs `materiais/texturas/nrm_grama.png` e
  `rgh_grama.png` como parâmetros do `ShaderMaterial` de vento das
  copas (shader em `laboratorio_visual/shaders/vento_vegetacao.gdshader`).
  É o único uso de produção de um normal map em ficheiro.
- **Setor (caverna/ruínas):** `scripts/main.gd:1240` carrega
  `material_objeto_madeira.tres` para a madeira do setor.

## 4. Decisões do Item 1 — todas confirmadas nos ficheiros

| Decisão registada | Estado verificado no `.tres` |
|---|---|
| 6 materiais completos (areia, areia clara, grama, grama escura, água simples, espuma) | ✓ Todos com `albedo_texture` + `normal_texture` + `roughness_texture`, `texture_filter = 0` (NEAREST). Água: `transparency = 1`, alfa 0.78, roughness 0.14. Espuma: alfa 0.42, emissão 0.05. |
| Rocha/tronco/madeira com texturas próprias (Item 2) | ✓ `material_rocha` ← nrm/rgh rocha; `material_vegetacao_tronco` ← nrm/rgh tronco; `material_objeto_madeira` ← nrm/rgh madeira; albedo liso (sem `tex_*.png`), como decidido. |
| Folha/telha reutilizam a grama | ✓ Ambos com `nrm_grama.png` + `rgh_grama.png`, `specular_mode = 2`, albedo (0.32, 0.58, 0.18). |
| Pele/cabelo/roupa/metal intencionalmente lisos para sempre | ✓ Nenhum dos 4 tem qualquer textura — só `albedo_color` (+ `metallic = 0.35` no metal). Valores: pele (0.93, 0.78, 0.62), cabelo (0.25, 0.16, 0.10), roupa (0.16, 0.55, 0.62), metal (0.85, 0.87, 0.9). |

Nenhum `.tres` tem dados de píxeis embutidos (defeito do Item 1 já
corrigido): todos usam `ext_resource` para as texturas.

## 5. PaletaCores — 17 cores, só laboratório

`laboratorio_visual/referencias/PaletaCores.tres` é um `Resource` com
script `paleta_cores.gd`, com **17 cores `@export`** confirmadas:
`areia`, `areia_clara`, `grama`, `grama_escura`, `agua_turquesa`,
`espuma_azul`, `madeira_escura`, `madeira_clara`, `dourado`,
`folha_verde`, `rocha_cinza`, `cristal_roxo`, `pele`, `cabelo`,
`camisa_turquesa`, `madeira_painel`, `creme` — valores iguais aos lidos
do jogo (ex. grama (0.34, 0.70, 0.34), cristal roxo (0.72, 0.45, 0.85)).
**0 referências** em `scripts/`/`ui/`/`scenes/`/`tools/`: nenhuma
produção a usa — é uma referência do laboratório.

## 6. Teste headless (não-destrutivo)

`Godot_v4.7.2 --headless --path . res://scenes/main.tscn --quit-after 120`
— saída 0, **0 ERROR / 0 SCRIPT ERROR** em 120 fotogramas. A verificação
não perturbou nada.

## 7. Pendente / decisões por tomar

- **Migração do terreno de produção para os `.tres` do Item 1 — por
  decidir.** Hoje o terreno usa gémeos procedurais em
  `build_mesh_library.gd`; mudar um `.tres` não muda o jogo. Se a
  intenção da integração lab→produção é que os `.tres` passem a ser a
  fonte única, isso exige trocar o gerador (ou o `mesh_library.res`) —
  trabalho de implementação, não desta fase.
- **Validação S24**: o aspeto dos materiais (relevo, vinil, cores) no
  telemóvel continua pendente; o teste headless não o prova (caminho
  Compatibility/llvmpipe).
- Materiais só de laboratório (`telha`, `metal`, `cabelo`, `pele`,
  `roupa`, `areia_clara`, `grama_escura`, `espuma`, `agua_simples`):
  sem uso em produção — mantêm-se como referência do laboratório até
  decisão em contrário; nenhum é órfão inútil, todos estão ligados a
  pelo menos uma cena de laboratório.
