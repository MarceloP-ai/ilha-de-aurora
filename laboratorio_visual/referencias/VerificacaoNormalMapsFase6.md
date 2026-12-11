# Verificação — Fase 6: Normal Maps do Item 2

Data: 2026-12-11 · Godot 4.7.2 · Projeto: `~/workspace/godot/ilha-de-aurora/`
Âmbito: verificação apenas leitura (nenhum ficheiro de produção alterado, nenhum push).

## 1. O que foi verificado

- Os 7 ficheiros `materiais/texturas/nrm_*.png.import` (compressão/normal map).
- Quais os materiais `materiais/*.tres` que referenciam cada normal map.
- Qual o uso real dos normal maps em produção (`scripts/main.gd`,
  `tools/build_mesh_library.gd`, `mesh_library.res`).
- Se a sonda A/B do Item 2 ainda existe para repetir o teste.
- Veredicto S24 do relevo.

## 2. Imports — 7/7 corretos

| Ficheiro | Tamanho | `compress/mode` | `compress/normal_map` | `normal_map_invert_y` |
|---|---|---|---|---|
| `nrm_agua.png` | 256×256, 57 349 B | 0 | **1** | false |
| `nrm_areia.png` | 256×256, 72 314 B | 0 | **1** | false |
| `nrm_espuma.png` | 256×256, 67 238 B | 0 | **1** | false |
| `nrm_grama.png` | 256×256, 81 788 B | 0 | **1** | false |
| `nrm_madeira.png` | 256×256, 98 003 B | 0 | **1** | false |
| `nrm_rocha.png` | 256×256, 78 208 B | 0 | **1** | false |
| `nrm_tronco.png` | 256×256, 65 283 B | 0 | **1** | false |

Resultado: **7/7 com `compress/normal_map=1`** — a correção do commit
`bbda81e2` continua em vigor. `invert_y=false` em todos, conforme a
auditoria do Item 2.

## 3. Quais os materiais referenciam cada normal map — 7/7 usados

Todos os 7 ficheiros são referenciados como `normal_texture` por pelo
menos um `materiais/*.tres` (11 dos 15 materiais têm `normal_texture`):

| Normal map | Referenciado por (`.tres`) |
|---|---|
| `nrm_areia.png` | `material_terreno_areia`, `material_terreno_areia_clara` |
| `nrm_grama.png` | `material_terreno_grama`, `material_terreno_grama_escura`, `material_vegetacao_folha`, `material_objeto_telha` |
| `nrm_agua.png` | `material_agua_simples` |
| `nrm_espuma.png` | `material_espuma` |
| `nrm_madeira.png` | `material_objeto_madeira` |
| `nrm_rocha.png` | `material_rocha` |
| `nrm_tronco.png` | `material_vegetacao_tronco` |

Os 4 materiais sem `normal_texture` são os intencionalmente lisos
(`material_objeto_metal`, `material_personagem_cabelo`,
`material_personagem_pele`, `material_personagem_roupa`) — ver Fase 8.

## 4. Uso em produção — os PNGs quase não chegam ao runtime do terreno

- `tools/build_mesh_library.gd` **não carrega nenhum `nrm_*.png`**: gera
  as normais em memória com `Paint.normal_map(seed, força)` —
  grama (11, 0.8), areia (23, 0.6), água (37, 0.35), espuma (41, 0.5) —
  e assa-as em `mesh_library.res`. Confirmado: `mesh_library.res`
  contém **0 ocorrências da string `materiais`**.
- Ou seja: o terreno de produção usa normais procedurais gémeas das dos
  PNGs, não os ficheiros `nrm_*.png` em si. Os PNGs só entram no
  runtime por duas vias:
  1. `scripts/main.gd:985` — `nrm_grama.png` como `normal_texture` do
     `ShaderMaterial` de vento das copas (Fase 4), com `rgh_grama.png`
     como `roughness_texture` (linha 986).
  2. `scripts/main.gd:165/1240` — `material_objeto_madeira.tres` (que
     por sua vez referencia `nrm_madeira.png`) carregado para o setor.
- Uso no laboratório: `laboratorio_visual/shaders/shader_material.gd`
  (`nrm_agua`, `nrm_grama`), `ilha/expansao_ilha.gd`, `ilha/ruinas.gd`,
  `ilha/ilha_grande.gd` (só `nrm_grama`, via `ShaderMaterial`).

Consequência prática: corrigir um `.import` ou um PNG muda o aspeto do
laboratório e das copas de vento, mas **não muda o relevo do terreno de
produção**, que vive em `build_mesh_library.gd` + `mesh_library.res`.

## 5. Sonda A/B do Item 2 — não repetida (sonda ausente do repo)

Não foi encontrado nenhum script de sonda A/B de normal maps no projeto
(pesquisa por `teste_normal`, `sonda_normal`, `stddev`/`desvio-padrão`:
0 ficheiros). Os números da auditoria do Item 2 (2026-12-09) são por
isso registados a partir do relatório da auditoria, **não re-medidos**:

- `StandardMaterial3D` no caminho Compatibility/llvmpipe da VM:
  desvio-padrão **0.000** — ignora os normal maps.
- `ShaderMaterial` no mesmo caminho: desvio-padrão **0.154** — usa-os.
- Limitação da VM mantém-se: o teste headless desta fase
  (120 fotogramas de `main.tscn`, 0 ERROR — ver §6) corre no mesmo
  caminho Compatibility/llvmpipe e por isso **não prova nem refuta**
  relevo no telemóvel.

## 6. Teste headless (não-destrutivo)

`Godot_v4.7.2 --headless --path . res://scenes/main.tscn --quit-after 120`
— saída 0, **0 ERROR / 0 SCRIPT ERROR** em 120 fotogramas. A verificação
não perturbou nada.

## 7. Pendente

- **Veredicto S24 do relevo: PENDENTE.** Nada nesta fase o resolve: os
  imports estão corretos (7/7), mas só o teste no S24 (Mobile/Vulkan)
  diz se o relevo dos normal maps se vê no jogo. Item 2 continua
  **não aprovado no telemóvel**.
- Se um dia se quiser repetir a sonda A/B, o script da sonda tem de ser
  recriado — não existe no repo.
- Nota de âmbito: a eventual migração do terreno de produção para os
  `.tres` do Item 1 (em vez dos gémeos procedurais) é uma decisão
  pendente, não desta fase.
