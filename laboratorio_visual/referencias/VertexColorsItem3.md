# Item 3 — Vertex Colors (laboratório)

Data: 2026-12-09 · Godot 4.7.2 · Estado: implementado e auditado no laboratório;
validação no S24 pendente (item 2 relevo + item 3 cor/desempenho, mesma sessão).

## O que foi feito

Nova cena `laboratorio_visual/terreno/VertexColors.tscn` + script
`laboratorio_visual/terreno/vertex_colors.gd` (constrói tudo em runtime):

- Comparação lado a lado, mesma câmera, luz e texturas: esquerda SEM vertex
  colors (cores de vértice brancas 1,1,1,1), direita COM vertex colors (tons
  subtis). O MESMO material de teste é usado nos dois lados — duplicado em
  runtime a partir do original, com `vertex_color_use_as_albedo = true` — por
  isso a diferença observada vem só das cores por vértice, sem alterar o albedo.
- Grelhas 8×2 de grama (z = -2.5, -1.5) e de areia (z = 0.5, 1.5).
- Faixa de transição grama → areia (z = -0.5): colunas 0–3 com material de
  grama tingido progressivamente de amarelo, colunas 4–7 com material de areia
  tingido progressivamente de verde.
- Rochas (z = 3.0, 3 por lado) com tons discretos por face: topo +8%,
  faces laterais 0.88–1.00 (face +X quente, −X fria).
- Vegetação (z = -3.5, 2 arbustos por lado, tronco + copa): incluída porque a
  variação leve de verde melhora a leitura; tronco ±5%, copa ±6%.

## Tons usados (e porquê)

- Variação determinista a partir de FastNoiseLite Perlin seed 61 (família do
  item 2), 2 oitavas, frequência 0.6: `tom = 1 + ruído(x, z) * amp`.
- Grama: amp ±6%, topo ×1.03–1.04, lados ×0.97–0.98 (variação por bloco +
  leve diferença topo/lado). Areia: amp ±5%, tom ligeiramente mais quente.
- Rochas: topo (1.08, 1.08, 1.08); lados +X (1.00, 0.98, 0.96), −X (0.92,
  0.94, 0.98), +Z (0.96, 0.97, 0.97), −Z (0.88, 0.90, 0.94); fundo 0.80.
- Vegetação: copa verde ±6% com leve desvio amarelo; tronco ±5%.
- Tudo subtil de propósito: a variação deve quebrar a repetição sem criar
  contraste irreal nem esconder a ausência de relevo (o relevo é problema do
  item 2, validado em separado no S24). Nenhum `tex_rocha.png` /
  `tex_tronco.png` foi criado como compensação.

## O que NÃO foi tocado

- Nenhum ficheiro sob `res://materiais/` foi alterado (verificado por MD5
  antes/depois: 94 ficheiros de produção idênticos). Os materiais originais
  continuam com `vertex_color_use_as_albedo = false` — só as cópias em
  runtime o têm a `true`.
- `scenes/main.tscn`, `scripts/main.gd`, `mesh_library.res` e
  `shaders/water.gdshader` byte-idênticos (MD5s no relatório de auditoria).
- `Main.tscn` do laboratório não foi alterado; a captura `lab-dia.png` não
  precisou de ser refeita.

## Auditoria

- Sonda em runtime: 94/94 MeshInstance3D com ARRAY_COLOR; 94/94 com
  `vertex_color_use_as_albedo = true`; lado de controlo com cor (1,1,1,1)
  confirmada; originais com o flag a `false`.
- Cenas do laboratório (TerrenoBase, MisturaBiomas, Pedras, Grama, Arvores,
  Main + VertexColors): 0 ERROR / 0 SCRIPT ERROR (só ALSA, VM sem som).
- Cena principal 120 quadros: 0 ERROR / 0 SCRIPT ERROR.
- Medição de píxeis na captura (topos de grama): controlo desvio 15.9,
  variante desvio 17.2, gama mais larga (153–247 vs 165–248) — a variação
  existe e é mensurável, mas é subtil: o ruído do albedo domina a leitura.
  No close-up a variação por bloco lê-se como manchas de verde ligeiramente
  diferentes.

## Limitações

- A variação por bloco (±5–6%) é subtil e fica parcialmente mascarada pelo
  ruído do albedo da grama/areia; no telefone (ecrã pequeno, Mobile) pode
  ler-se ainda menos — o teste no S24 deve confirmar se vale a pena subir
  a amplitude para ±8% no item 4 ou manter.
- As malhas com ARRAY_COLOR são construídas em runtime pelo script do
  laboratório (ArrayMesh a partir de BoxMesh); não são recursos guardados —
  isto é intencional (laboratório isolado), mas significa que aplicar o mesmo
  à MeshLibrary de produção (item 12) exigirá gerar as variações e guardá-las.
- Os arbustos são caixas (tronco fino + copa); o tronco fica quase todo
  oculto pela copa visto de cima — lê-se como arbusto, não como árvore.
- `Main.tscn` não mostra vertex colors: a integração à ilha principal é um
  passo separado, a decidir depois da validação no S24.

## Próximo passo

Item 4 — GradientTexture2D: transições de cor, rampas de altura, humidade e
variações entre biomas, reutilizando os campos de ruído do item 2 e as
variações de cor do item 3. Antes: teste no S24 (item 2 relevo + item 3
cor/desempenho).
