# Ruídos do Item 2 — NoiseTexture2D + FastNoiseLite

Data: 2026-12-09 · Godot 4.7.2 · Gerador: `laboratorio_visual/ferramentas/gerar_ruidos_item2.gd`
(a correr: `godot --headless --path . -s res://laboratorio_visual/ferramentas/gerar_ruidos_item2.gd`)

## 1. O que o código já fazia (parâmetros REAIS, lidos de `tools/paint_textures.gd`)

Não é ruído por pixel: o ruído é amostrado **uma vez** num campo 64×64
e depois interpolado bilinearmente para 256×256 (`_field` + `_sample`).
O grão fino usa hash inteiro (`_hash01`), não FastNoiseLite.

- `_field(seed, freq, octaves = 2)`: `FastNoiseLite`, `TYPE_PERLIN` (= 3 em
  Godot 4.7.2), `frequency = freq`, `fractal_octaves = octaves`;
  valores remapeados para [0, 1].
- `_base_image`: campo de manchas `freq 0.55, 2 oitavas` + grão por hash.
- `normal_map(seed, strength)`: campo `freq 0.9, 2 oitavas`; gradiente
  central ±2 px; força por material.
- `roughness_map(seed, base, variation)`: campo `freq 0.7, 2 oitavas`;
  valor fixado em [0.05, 1.0].
- Detalhes pintados com `RandomNumberGenerator`, semente `seed * 7 + N`.

## 2. Parâmetros por textura existente (`tools/build_mesh_library.gd`)

| Textura | Albedo (seed) | Normal (seed, força) | Rugosidade (seed, base, var.) |
|---|---|---|---|
| grama | 11 | 11, 0.8 | 51, 0.82, 0.16 |
| grama escura | 12 (nrm/rgh da grama) | — | — |
| areia | 23 | 23, 0.6 | 52, 0.92, 0.10 |
| areia clara | 24 (nrm/rgh da areia) | — | — |
| água | 37 | 37, 0.35 | 53, 0.14, 0.06 |
| espuma | 41 | 41, 0.5 | 54, 0.50, 0.20 |

Família de sementes: albedo 11, 12, 23, 24, 37, 41; rugosidade 51–54.
Os 6 materiais completos do Item 1 **não foram tocados** (cores e texturas iguais).

## 3. Parâmetros novos do Item 2 (mesmo pipeline: campo 64 + bilinear)

Sementes novas na mesma família: normais 61–63, rugosidade 71–73
(sem colisão com 11–54). Tipo Perlin, 2 oitavas, em todos.

| Textura | Seed | Freq. campo | Transformação no bake | Força / base, var. |
|---|---|---|---|---|
| nrm_rocha.png | 61 | 0.35 | nenhuma (campo grosseiro) | força 1.2 |
| rgh_rocha.png | 71 | 0.35 | nenhuma | base 0.90, var. 0.25 |
| nrm_tronco.png | 62 | 0.9 | crista `1 - \|2t-1\|` + estiramento vertical ×0.25 | força 1.0 |
| rgh_tronco.png | 72 | 0.7 | nenhuma | base 0.90, var. 0.20 |
| nrm_madeira.png | 63 | 0.5 | veios sinusoidais verticais, 12 linhas, balanço ±3 rad | força 0.7 |
| rgh_madeira.png | 73 | 0.7 | nenhuma | base 0.90, var. 0.12 |

## 4. Decisões

- **tex_rocha.png — NÃO criado.** O relevo grosseiro (normal, força 1.2)
  e a variação de rugosidade (0.90 ± 0.25) já dão à rocha a variação de
  luz que ela precisa; um albedo com ruído escureceria/acinzentaria o
  cinzento liso (0.45, 0.47, 0.52) e leria como sujidade, quebrando o
  vinil liso do diorama. Albedo continua liso.
- **tex_tronco.png — NÃO criado.** Os veios de casca são relevo: a crista
  com estiramento vertical lê-se como casca pela sombra da luz
  direcional. Listras escuras no albedo arriscavam um aspeto de
  "papel de parede" e quebravam a consistência do vinil liso. Albedo
  continua liso (0.45, 0.30, 0.16).
- **Madeira — texturas PRÓPRIAS, não partilha com o tronco.** A casca é
  crista vertical grosseira (força 1.0); a madeira trabalhada é veio
  fino sinusoidal (força 0.7). Partilhar a crista da casca num objeto
  de madeira leria como casca, não como madeira. `material_objeto_madeira`
  usa `nrm_madeira.png` / `rgh_madeira.png`.
- **Folha + telha — REUTILIZAM a grama**, como decidido na auditoria:
  `material_vegetacao_folha` e `material_objeto_telha` usam
  `nrm_grama.png` / `rgh_grama.png` (mesma família de folha, mesma cor
  0.32, 0.58, 0.18).
- **Pele, cabelo, roupa, metal — intencionalmente lisos para sempre.**
  Nenhuma textura gerada nem reutilizada para eles.

## 5. Recursos editáveis (`materiais/ruidos/`, 6 ficheiros)

Um `NoiseTexture2D` 256×256 por PNG assado, com `FastNoiseLite`
(Perlin, mesma seed, mesmas 2 oitavas, `seamless = true`).
A frequência no `.tres` é o **equivalente por pixel** (`freq_campo / 4`),
porque o bake amostra um campo 64×64 ampliado para 256 px e o
`NoiseTexture2D` amostra por pixel (x, y) — ex.: rocha 0.35 → 0.0875,
tronco 0.9 → 0.225. O `.tres` é a fonte editável do ruído-base; as
transformações (crista, estiramento, seno) vivem só no bake e estão
documentadas na secção 3. **Os PNGs assados continuam a ser as texturas
de runtime** (desempenho móvel: sem geração de ruído por quadro).

## 6. Materiais ligados (só se acrescentou textura; resto idêntico)

- `material_rocha` ← nrm_rocha + rgh_rocha (albedo 0.45, 0.47, 0.52; roughness 0.9)
- `material_vegetacao_tronco` ← nrm_tronco + rgh_tronco (albedo 0.45, 0.30, 0.16; roughness 0.9)
- `material_objeto_madeira` ← nrm_madeira + rgh_madeira (albedo 0.58, 0.40, 0.20; roughness 0.9)
- `material_vegetacao_folha` ← nrm_grama + rgh_grama (specular_mode 2; albedo 0.32, 0.58, 0.18)
- `material_objeto_telha` ← nrm_grama + rgh_grama (specular_mode 2; albedo 0.32, 0.58, 0.18; roughness 0.9)
- Todas as texturas ligadas usam `texture_filter = 0` (NEAREST), a mesma
  convenção dos 6 materiais completos.

## 7. Laboratório

- `terreno/TexturasRuido.tscn`: duas filas de 5 painéis (fila A: areia,
  areia clara, grama, grama escura, água; fila B: espuma, **rocha,
  tronco, madeira, folha**). Câmara (7, 9.9, 7), `size` 13 — eixo a passar
  pela origem (x == z, y ≈ 1.414·x), correção da regra da auditoria
  (antes y = 8, descentrada).
- `terreno/MisturaBiomas.tscn`: faixa de mistura 4×2 em z = 2.5 / 3.5,
  com o material de cada célula decidido pelo campo da rocha
  (seed 61, freq 0.35) no centro da célula, limiar = mediana dos 8
  valores (0.54): z=2.5 areia/grama/grama/areia (0.571, 0.446, 0.388,
  0.639); z=3.5 grama/grama/areia/areia (0.509, 0.426, 0.653, 0.608).
  Câmara (6.5, 9.7, 7.5), `size` 12, eixo a passar pelo centro do
  conteúdo (0, 0.5, 1.0).
- `Main.tscn`: título "Item 1" → "Item 2" (o laboratório mostra agora o
  Item 2; resto intocado).
