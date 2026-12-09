# Item 4 — GradientTexture2D

Data: 2026-12-09 · Godot 4.7.2 · Laboratório visual apenas.

## O que foi feito

Nova cena `laboratorio_visual/terreno/GradientTexture2D.tscn` com o script
`laboratorio_visual/terreno/gradient_texture2d.gd`, que constrói tudo em
runtime (padrão do item 3). A cena mostra:

- 5 painéis com cada `GradientTexture2D` como textura de albedo, sobre
  lajes escuras (cor `madeira_painel` da paleta).
- 3 faixas de transição lado a lado (SEM gradiente à esquerda, COM gradiente
  à direita): grama → areia, grama → terra, terra → rocha (esta com ruído).
- 1 rampa de humidade com 16 blocos (metade pura, metade com ruído).
- 1 mancha radial em duas grelhas 5×5 (pura vs com ruído).
- Combinações: Gradiente + Vertex Colors em todas as faixas (a cor do
  vértice É a amostra do gradiente); Gradiente + NoiseTexture2D na faixa
  terra → rocha, na metade direita da rampa e na mancha da direita
  (ruído FastNoiseLite Perlin seed 61, família do item 2).

## Gradientes criados (res://materiais/gradientes/)

Todas as cores são da `PaletaCores` — nenhuma inventada.

| Recurso | Tipo | Pontos (offset → cor) |
|---|---|---|
| `gradiente_grama_areia.tres` | linear 256×16, (0,0.5)→(1,0.5) | 0 grama (0.34,0.70,0.34) → 1 areia (0.88,0.76,0.55) |
| `gradiente_grama_terra.tres` | linear 256×16, (0,0.5)→(1,0.5) | 0 grama → 1 terra (0.42,0.28,0.14) |
| `gradiente_terra_rocha.tres` | linear 256×16, (0,0.5)→(1,0.5) | 0 terra → 1 rocha (0.45,0.47,0.52) |
| `rampa_umidade.tres` | linear 16×256, (0.5,0)→(0.5,1) | 0 areia_clara (0.91,0.80,0.60) → 0.45 grama → 0.75 grama_escura (0.28,0.61,0.30) → 1 folha (0.32,0.58,0.18) |
| `mancha_umidade.tres` | radial 256×256, centro (0.5,0.5) | 0 folha → 0.5 grama_escura → 1 grama |

"Terra" usa `madeira_escura` (0.42, 0.28, 0.14) — não existe material
"terra" separado no jogo; decisão registada aqui.

## Decisões técnicas

- **Materiais isolados:** as faixas usam um material branco de laboratório
  (duplicado em runtime a partir de `material_terreno_grama`, sem textura de
  albedo, `vertex_color_use_as_albedo = true`), igual nos dois lados da
  comparação — a diferença observada vem só do gradiente. Os materiais
  originais do item 1 nunca foram editados.
- **Painéis em PlaneMesh, não BoxMesh:** sonda provou que o topo do BoxMesh
  só amostra u 1/3..2/3 e v 1/2..1 da textura — com BoxMesh o painel só
  mostrava o terço central do gradiente, e invertido em x. O PlaneMesh cobre
  UV 0..1 em toda a face (sonda: u=0 em x=-1.6, u=1 em x=+1.6), por isso os
  painéis usam PlaneMesh (3.2×1.4) sobre uma laje escura. Os `.tres` ficaram
  com `fill_from (0,0.5) → fill_to (1,0.5)` (direção que corresponde ao
  `Gradient.sample(t)` usado nas faixas).
- **Sem compensação de relevo:** nenhum contraste aumentado, nenhum
  `tex_rocha.png`/`tex_tronco.png` criado. O item 4 trata só de cor e
  transição; a validação do relevo do item 2 continua separada.
- **Radial só onde faz sentido:** mancha de humidade/vegetação densa.
  O resto é preenchimento linear.

## Correções durante a auditoria

1. Rótulos laterais (x=-8) caíam sobre outras filas em projeção isométrica
   — passados para o centro, acima de cada fila.
2. Painéis em BoxMesh mostravam só o terço central do gradiente e invertido
   — passados para PlaneMesh + laje (ver acima).
3. Título sobreposto ao rótulo "SEM gradiente" e depois cortado na borda
   superior — reposicionado para (0, 6.2, -10.0).

## Auditoria

- 5/5 `GradientTexture2D` carregam com os pontos, cores, fill e dimensões
  exatos (sonda em runtime).
- 124 MeshInstance3D na cena (119 com ARRAY_COLOR — 48 blocos de faixas +
  16 da rampa + 50 da mancha + 5 lajes — e 5 painéis PlaneMesh com
  GradientTexture2D como albedo).
- Cenas do laboratório (GradientTexture2D, TerrenoBase, MisturaBiomas,
  VertexColors, Pedras) e cena principal (120 quadros): 0 ERROR /
  0 SCRIPT ERROR (só ALSA e os 3 WARNINGs `specular` pré-existentes).
- Ilha principal intacta (MD5s verificados): main.tscn `bdfcac88…`,
  main.gd `5e7cd409…`, mesh_library.res `deadbc65…`, water.gdshader
  `cca0f387…`. Nenhum ficheiro fora de `laboratorio_visual/` e
  `materiais/gradientes/` alterado.

## Limitações

- A variação radial pura vs com ruído é subtil à distância; no telefone
  (ecrã pequeno) pode ler-se ainda menos — o teste no S24 deve confirmar.
- Os painéis mostram o gradiente como textura; as faixas mostram o gradiente
  como máscara de vertex colors. A aplicação do gradiente aos tiles reais do
  GridMap (MeshLibrary) é trabalho do item 12, não deste item.
- O `Main.tscn` não mostra gradientes: a integração à ilha principal é um
  passo separado, a decidir depois da validação no S24.

## Próximo passo

Item 5 — MultiMeshInstance3D: converter vegetação e objetos repetidos
(grama, arbustos, árvores, pedras), por áreas/chunks, mantendo as 90
estrelas já existentes em MultiMeshInstance3D.
