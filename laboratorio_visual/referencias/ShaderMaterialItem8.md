# Item 8 — ShaderMaterial: água auditada + vento leve para vegetação

Data: 2026-12-09 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main
Estado: **implementado e auditado no laboratório; validação no S24 pendente**
(Itens 2, 3, 4, 5, 6, 7 e 8 aguardam a mesma sessão futura no S24.)

## 1. Auditoria do shader de água de produção

Ficheiro lido: `res://shaders/water.gdshader` (MD5 `cca0f387…`, intacto).
Uso: `tools/build_mesh_library.gd:123` carrega-o e cria um `ShaderMaterial`
para o item 2 "Agua" da MeshLibrary (embebido em `mesh_library.res`);
`scripts/main.gd:1403-1405` define `night_factor` / `sunset_factor` a cada
quadro. A espuma NÃO faz parte deste shader: é um `StandardMaterial3D`
separado (`mat_foam`, alfa 0.42, emissão 0.05, cor 0.45, 0.68, 0.82).

### Tabela de parâmetros (valores atuais = produção)

| Uniform | Valor | Fonte / nota |
|---|---|---|
| `albedo_texture` | `tex_agua.png` | builder, `set_shader_parameter` |
| `normal_texture` | `nrm_agua.png` | builder, `set_shader_parameter` |
| `sky_tint` | (0.75, 0.90, 1.0, 1.0) | só o default do shader; o builder nunca define — inofensivo, padronizado no lab |
| `wave_speed` | 0.35 | só o default do shader; o builder nunca define — inofensivo, padronizado no lab |
| `wave_amount` | 0.015 | builder; 0.03 -> 0.015 no fix de 2026-12-08 (xadrez na água) |
| `alpha` | 0.78 | builder; igual ao alfa de `material_agua_simples.tres` |
| `night_factor` | 0.0 (runtime: `main.gd`) | 0 = dia, 1 = noite; `deep_night` (0.05, 0.18, 0.35) |
| `sunset_factor` | 0.0 (runtime: `main.gd`) | 1 = pôr do sol; reflexo laranja (1.0, 0.55, 0.25) |
| `fresnel` (literal) | 0.22 | literal no `fragment()`; 0.28 -> 0.22 no fix de 2026-12-08 |
| `ALPHA` lateral (literal) | 0.92 | literal no ramo das faces laterais ("falésia" quase opaca) |

Render modes: `blend_mix, depth_draw_opaque, cull_back, diffuse_lambert,
specular_schlick_ggx`. Vértice: ondulação vertical ±0.02 (não quebra a
colisão). Fragmento: UV ondulado lento, faces laterais turquesa saturado
sem fresnel, topo com fresnel falso `pow(1-dot(N,VIEW), 2)`.

### Defeito real encontrado (1)

**O mapa de normais (espaço tangente) era misturado diretamente em
`NORMAL` (espaço de vista):** `NORMAL = normalize(mix(NORMAL, map_n, 0.6))`,
com `map_n = texture(normal_texture, uv).rgb * 2 - 1`. Misturar vetores de
dois espaços diferentes é errado: a direção do relevo fica errada e
dependente da vista. Efeito medido no laboratório (VM, interiores das
piscinas, captura lado a lado): a água atual lê-se ciano rebentado,
média RGB **(0.39, 1.00, 0.99)** — G e B cortados a 1.0 — porque a mistura
errada inflaciona o fresnel/reflexo do céu. A variante refinada, com
`NORMAL_MAP`, lê-se turquesa médio **(0.29, 0.63, 0.70)**, coerente com a
paleta (`agua_turquesa` 0.14, 0.74, 0.80; o R é levantado pelo fresnel do
céu). Tudo o resto do shader está correto; nenhum outro defeito.

**A produção NÃO foi alterada.** A correção vive só na variante de
laboratório `laboratorio_visual/shaders/agua_refinada.gdshader`, que além
da correção torna `fresnel_strength = 0.22` e `side_alpha = 0.92`
uniforms com os mesmos valores, e passa a receber `wave_speed` e
`sky_tint` explicitamente. A adoção na produção é decisão futura, depois
do S24: a água refinada é menos brilhante que a atual, e é uma decisão
de aspeto, não só técnica.

## 2. Shader de vento — `laboratorio_visual/shaders/vento_vegetacao.gdshader`

Só deslocamento de vértice (sem custo por pixel). A base fica presa ao
chão (`h = clamp((VERTEX.y - base_y) / altura, 0, 1)`), o topo balança
mais; a fase vem da posição no mundo, por isso cada planta tem um ritmo
diferente; a inclinação tem sempre uma parte constante (0.65) para o
vento se ler nas capturas paradas.

### Tabela de parâmetros

| Uniform | Valor | Nota |
|---|---|---|
| `albedo_color` | (0.32, 0.58, 0.18) | igual a `material_vegetacao_folha`; branco (1,1,1) nas flores (cores nos vértices) |
| `normal_texture` / `roughness_texture` | `nrm_grama.png` / `rgh_grama.png` | iguais ao material folha; `NORMAL_MAP` + `ROUGHNESS = tex.r * 0.9` |
| `roughness` / `specular` | 0.9 / 0.5 | iguais ao material folha |
| `usar_cor_vertice` | false (tufos) / true (arbustos, flores, copas) | `ALBEDO *= COLOR.rgb` quando a malha tem `ARRAY_COLOR` |
| `wind_strength` | 0.0 / 0.5 / 1.0 | 3 filas da cena; 0.0 = controlo |
| `wind_speed` | 1.2 | rad/s |
| `wind_amplitude` | 0.06 m | no topo, com força 1.0 (0.03 m com 0.5) |
| `wind_direction` | (1.0, 0.35) | normalizada no shader |
| `altura` / `base_y` | tufo 0.5/-0.25; arbusto 1.2/0; flor 0.63/0; copa 1.74/1.68 | por tipo de malha (malhas fundidas medem-se a partir do chão) |

Aplicado SÓ a (36 nós, sonda): 3 filas × (5 tufos + 2 arbustos + 4 flores
+ 1 copa). NUNCA a: troncos (3, `StandardMaterial` tronco), pedras (8,
`StandardMaterial` rocha), terreno/chão (4), água (2), espuma (2).

## 3. Cena de teste — `laboratorio_visual/shaders/ShaderMaterial.tscn`

Construída em runtime por `shader_material.gd` (padrão dos itens 3–7):
duas piscinas lado a lado atrás (atual vs refinada, mesmos parâmetros,
mesmas texturas, espuma igual) e 3 filas de vento (0.0 / 0.5 / 1.0) com
grama, arbustos, flores, árvores (só a copa) e pedras de controlo.
O controlo usa O MESMO shader de vento com força 0.0: a única variável
entre filas é o vento. (Usar o `StandardMaterial` no controlo falsearia
a comparação na VM: o `StandardMaterial` ignora normal maps no caminho
Compatibility/llvmpipe, mas o `ShaderMaterial` honra `NORMAL_MAP` —
item 2. No S24, Mobile/Vulkan, os dois lados usam normal maps.)
`VentoVegetacao.tscn` e `EfeitosAmbiente.tscn` (placeholders do item 1)
só tiveram o rótulo atualizado para apontar para esta cena.

## 4. Medições (VM, llvmpipe — NÃO são números de telefone)

- Água: interiores medidos — atual (0.39, 1.00, 0.99), refinada
  (0.29, 0.63, 0.70); paleta (0.14, 0.74, 0.80). Áreas equilibradas na
  captura final: 12.399 px ciano vs 12.333 px teal.
- Vento anima: capturas do close-up a 20 vs 90 quadros — diferença média
  absoluta 0.68 na região das filas (máx. 193.7: margens da vegetação a
  mover-se). A água também anima (UV + vértice), mas a região medida
  exclui as piscinas.
- Flores: pétala amostrada (0.64, 0.59, 0.45) numa face sombreada =
  ouro (0.93, 0.86, 0.68) × ~0.69 de luz — o dourado está lá; ao longe
  lê-se bege pálido por o sol as lavar e o tamanho ser pequeno.
- Desempenho (sonda `Performance`, 60 quadros): COM-VENTO 208 draw calls,
  208 objetos, 14.936 primitivas; SEM-VENTO (36 materiais de vento
  trocados por `StandardMaterial` folha) **208 / 208 / 14.936 — idêntico**.
  O vento custa 0 draw calls, 0 objetos, 0 primitivas — só ~2 `sin` por
  vértice em 36 nós de vegetação.
- Cenas `ShaderMaterial`, `AguaTeste`, `VentoVegetacao`,
  `EfeitosAmbiente`, `ThemeTeste`, `IconesTeste`: **0 ERROR / 0 SCRIPT
  ERROR** (só ALSA sem placa de som e o aviso de V-Sync do llvmpipe).
- Cena principal: **120 quadros, 0 ERROR / 0 SCRIPT ERROR** (só os 3
  WARNINGs `specular` pré-existentes de `scenes/nino.tscn:8`).
- Ilha principal intacta: `scenes/main.tscn` `bdfcac88…`,
  `scripts/main.gd` `5e7cd409…`, `mesh_library.res` `deadbc65…`,
  `shaders/water.gdshader` `cca0f387…`; `project.godot` só com o timestamp
  tocado pelo import (`run/main_scene` e `rendering_method="mobile"`
  confirmados). Nada fora de `laboratorio_visual/` foi alterado — os
  ficheiros de `materiais/` com data de hoje são do trabalho dos itens
  2/4 desta manhã (10:45–11:48), não do item 8.

## 5. O que foi corrigido (durante o item 8)

1. **`specular_phong` não existe como render mode de shader** (só como
   `specular_mode` de `StandardMaterial`); `specular_blinn` também não.
   Os únicos modos válidos no Godot 4.7 são `specular_schlick_ggx`,
   `specular_toon` e `specular_disabled`. O shader de vento usa agora
   `specular_schlick_ggx`, como a água.
2. **Z-fighting água/chão:** a primeira versão da piscina punha uma base
   de areia 7×1×5 debaixo da água — os dois topos a y=0 lutavam em
   profundidade e a água sumia em manchas conforme a ondulação do
   vértice (dependia do `TIME` da captura). A areia passou a ser só uma
   faixa atrás (7×1×1.5) e o chão tem buracos retangulares onde ficam
   as piscinas, como na `AguaTeste`.
3. **Enquadramento:** a câmara (10,15,10) tamanho 15 cortava os rótulos;
   (12,12,12) descentrava a vista. A posição correta para centrar na
   origem com rotação -45°/45° é `x = z = 0.707 × y`: (10.6, 15, 10.6),
   tamanho 19.

## 6. Riscos e limitações

- A água refinada é menos brilhante que a atual — decisão de aspeto
  pendente do S24 e do Marcelo antes de qualquer adoção na produção.
  A produção continua com o shader atual, sem alterações.
- O vento é subtil (máx. 0.06 m no topo): lê-se no close-up e em vídeo,
  menos numa foto parada ao longe. No S24, confirmar que não distrai.
- A comparação atual/refinada na VM exagera a diferença de brilho: no
  S24 o `StandardMaterial` também usa normal maps, por isso a água atual
  pode ler-se diferente no telefone do que na VM. A validação no S24
  continua pendente para os itens 2–8.
- `NORMAL_MAP` no shader de vento exige tangentes nas malhas — `BoxMesh`
  e as malhas fundidas (item 5) têm; malhas sem tangentes cairiam no
  fallback do Godot.

## 7. Próximo passo — Item 9: Godot Shader Language

Refinar água, vento, mistura de terreno e efeitos que o
`StandardMaterial3D` não cobre, a partir do que o item 8 provou aqui
(`NORMAL_MAP` correto, vento só de vértice, custo zero em draw calls).

## Ficheiros

Criados: `laboratorio_visual/shaders/agua_refinada.gdshader` (4.387 B),
`laboratorio_visual/shaders/vento_vegetacao.gdshader` (2.259 B),
`laboratorio_visual/shaders/ShaderMaterial.tscn` (867 B),
`laboratorio_visual/shaders/shader_material.gd` (13.475 B),
`laboratorio_visual/referencias/ShaderMaterialItem8.md` (esta nota);
gerados pelo import: `agua_refinada.gdshader.uid`,
`vento_vegetacao.gdshader.uid`, `shader_material.gd.uid` (20 B cada).
Modificados (só lab): `VentoVegetacao.tscn`, `EfeitosAmbiente.tscn`
(rótulos placeholder -> apontam para `ShaderMaterial.tscn`).

Capturas: `~/workspace/godot/ilha-de-aurora-lab-shader.png`,
`~/workspace/godot/ilha-de-aurora-lab-shader-closeup.png`.
