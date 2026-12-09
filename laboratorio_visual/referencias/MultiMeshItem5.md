# Item 5 — MultiMeshInstance3D (laboratório)

Data: 2026-12-09 · Godot 4.7.2 · Cena: `laboratorio_visual/vegetacao/MultiMeshVegetacao.tscn`
+ script `multimesh_vegetacao.gd` (constrói tudo em runtime, padrão dos itens 3/4).

## O que foi feito

Comparação lado a lado, mesma câmera, luz e materiais:

- **Esquerda — nós individuais: 68 MeshInstance3D** (24 tufos de grama,
  8 arbustos, 12 flores, 12 pedras pequenas, 6 árvores = 12 nós tronco+copa).
- **Direita — MultiMesh: 13 MultiMeshInstance3D** (12 = 2 chunks por tipo +
  1 faixa de demonstração), 66 instâncias no total (24+8+12+12+6, mais 4
  visíveis da demonstração).

Um MultiMesh por tipo de objeto; árvores usam 2 (tronco + copa) porque cada
um tem o seu material original. Vegetação dividida em 2 chunks por tipo —
não um MultiMesh gigante para a ilha toda.

## Tipos e instâncias (por lado)

| Tipo | Malha | Material (cópia de teste) | Instâncias | Chunks |
|---|---|---|---|---|
| Grama (tufos) | BoxMesh 0.15×0.5×0.15 | material_vegetacao_folha | 24 | 2×12 |
| Arbusto | ArrayMesh fundida (base+topo, ARRAY_COLOR) | material_vegetacao_folha | 8 | 2×4 |
| Flor (nova) | ArrayMesh fundida (caule+pétalas+centro, ARRAY_COLOR) | material branco local | 12 | 2×6 |
| Pedra pequena | BoxMesh 0.5×0.4×0.5 | material_rocha | 12 | 2×6 |
| Árvore — tronco | CylinderMesh r 0.11/0.14 h 1.68 | material_vegetacao_tronco | 6 | 2×3 |
| Árvore — copa | ArrayMesh fundida (base+topo, ARRAY_COLOR) | material_vegetacao_folha | 6 | 2×3 |

Flor é nova e mínima: só primitivas com cores da paleta (caule folha_verde,
pétalas dourado, centro creme); as cores vivem nos vértices e o material é
branco (`vertex_color_use_as_albedo = true`). Não existe material de flor
no jogo — por isso o material local de teste é justificado.

## Cores por instância

`use_colors = true` em todos os MultiMesh; materiais com
`vertex_color_use_as_albedo = true` (cópias de teste em runtime — os
originais em `res://materiais/` nunca são alterados). A cor da instância
multiplica o albedo e as vertex colors da malha: variação subtil de
verde/amarelo (grama, arbusto, copa), castanho (tronco), cinzento
(pedra) e branco quente (flor), com FastNoiseLite Perlin seed 61 (item 2).

## visible_instance_count

Faixa de demonstração à frente da cena: 8 flores, só 4 visíveis
(`MultiMesh.visible_instance_count = 4` — a propriedade vive no recurso
MultiMesh, não no nó; corrigido durante a auditoria, ver abaixo).
A sonda confirma: 4/8 → 8/8 → 0/8 funciona e muda as draw calls.

## Desempenho medido (VM, llvmpipe — NÃO é FPS de telefone)

Sonda em runtime (`/tmp/sonda_multimesh.gd`, RenderingServer, 640×360,
números estáveis em 2 corridas idênticas):

| Estado | Draw calls | Objetos | Primitivas |
|---|---|---|---|
| Tudo visível | 279 | 279 | 47 732 |
| Só individuais (68 nós) | 226 | 226 | 21 548 |
| Só MultiMesh (13 nós) | 66 | 66 | 26 588 |
| Demo 8/8 (vs 4/8) | 279 | 279 | 48 884 |
| Demo 0/8 | 275 | 279 | 46 868 |

- Nós: 68 → 13 (−81%) para o mesmo conteúdo.
- Draw calls: 226 → 66 (−71%) para conteúdo equivalente.
- Primitivas: 21 548 vs 26 588 — **não** mostram poupança sob llvmpipe
  (a contagem inclui passes de sombra/duplicação de vértices e é ruidosa
  neste caminho; o benefício do MultiMesh é draw calls e CPU, não
  triângulos — o MultiMesh nunca prometeu menos triângulos). Registado
  como medido, sem inventar explicação.
- Custo de runtime novo: zero — malhas construídas uma vez no `_ready()`;
  nenhum nó, luz, sombra, partícula ou textura nova; nenhum ruído por quadro.

## Auditoria

- Sonda: 69 MeshInstance3D (68 individuais + chão), 13 MultiMeshInstance3D,
  91 nós no total; 13/13 MultiMesh com `use_colors = true`,
  `vertex_color_use_as_albedo = true`, `instance_count` correto e
  `visible_instance_count = -1` (todos) exceto a demonstração (4/8).
  Malhas fundidas com ARRAY_COLOR: arbusto, flor, copa (sim); primitivas
  BoxMesh/CylinderMesh (não têm ARRAY_COLOR — não é preciso, a cor por
  instância não depende dela).
- Import headless do editor: 0 ERROR (só os 3 WARNINGs `specular`
  pré-existentes de `scenes/nino.tscn:8`).
- Cenas do laboratório (MultiMeshVegetacao, Grama, Arvores, Pedras,
  MisturaBiomas, GradientTexture2D, VertexColors), 40 quadros cada:
  0 ERROR / 0 SCRIPT ERROR.
- Cena principal: 120 quadros, 0 ERROR / 0 SCRIPT ERROR (só os 3 WARNINGs
  `specular` pré-existentes).
- Estrelas intactas em runtime (sonda em `scenes/main.tscn`): 1 nó
  "Estrelas", `instance_count = 90`, mesh presente, `visible = false`
  (dia, 08:00 — esperado, aparecem à noite). Código em
  `scripts/day_night.gd:114,181-214`, não tocado.
- Ilha principal intacta: `scenes/main.tscn` bdfcac8871f6d30143e528eddaaea025,
  `scripts/main.gd` 5e7cd409d310985baa9c8ac8eb802f6a,
  `mesh_library.res` deadbc659c939e04faeb6bab0b366ec0,
  `shaders/water.gdshader` cca0f387439389e6d45bfde7118dec6d.
- Diff de produção: nenhum ficheiro fora de `laboratorio_visual/` com
  mtime ≥ 12:05 (início do item 5). Os `.tres` em `materiais/` com mtime
  de hoje são do item 2 (10:45–10:46); os `.import` tocados pelo import
  do editor mantêm o conteúdo (os 7 `nrm_*.png.import` continuam com
  `compress/normal_map=1`). `project.godot` só com timestamp tocado pelo
  import; conteúdo confirmado (`run/main_scene`, `rendering_method="mobile"`).

## Correções durante a auditoria

1. **Parse error (5×):** `var metade := dados["grama"].size() / 2` — o acesso
   a Dictionary devolve Variant e o tipo não pode ser inferido. Corrigido
   com tipo explícito (`var metade: int = (dados["grama"] as Array).size() / 2`).
2. **`visible_instance_count` não existe no nó:** a propriedade vive no
   recurso MultiMesh (`multi.visible_instance_count`), não no
   MultiMeshInstance3D. Corrigido no builder e na sonda.
3. **Rótulos laterais tapados pelas copas das árvores:** passados para a
   frente da cena (±7.5, 3.2, 6.2); rótulo da demonstração para (0, 2.0, 7.4).

## Capturas

- `ilha-de-aurora-lab-multimesh.png` — MD5 43cfb0af1f9106dabc49e96a8cecc4b1
- `ilha-de-aurora-lab-multimesh-closeup.png` — MD5 b1816b539307ad51ca1c0d8226fc04d8

## Limitações

- A variação por instância é subtil e fica parcialmente mascarada pelo
  ruído do albedo; no telefone (ecrã pequeno) pode ler-se ainda menos.
- As flores lêem-se brancas/amareladas pálidas (dourado 0.93, 0.86, 0.68);
  é a cor da paleta, sem saturação forçada.
- O tronco do arbusto fica quase todo oculto pela copa visto de cima —
  lê-se como arbusto, não como árvore (igual ao item 3).
- As malhas fundidas (arbusto, flor, copa) são construídas em runtime
  pelo script do laboratório; aplicar o mesmo à MeshLibrary de produção
  (item 12) exigirá gerar e guardar as variações.
- `Main.tscn` não mostra MultiMesh: a integração à ilha principal é um
  passo separado, a decidir depois da validação no S24.

## Próximo passo

Item 6 — Theme + StyleBoxFlat: padronizar o tema visual existente num
único recurso reutilizável. Antes: teste no S24 (itens 2, 3, 4 e 5).
