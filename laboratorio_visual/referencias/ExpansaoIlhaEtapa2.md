# Etapa 2 — Expansão da ilha no laboratório

**Cena:** `laboratorio_visual/ilha/ExpansaoIlha.tscn` + `expansao_ilha.gd`
**Base:** auditoria da Etapa 1 (aprovada). GridMap 20×16 com a MESMA
MeshLibrary de produção — nenhuma MeshLibrary nova, nenhum shader
novo, nenhuma alteração de produção. Água de produção
(`water.gdshader`); água refinada do item 8 NÃO adotada.

## Layout (células 20×16, x -10..9, z -8..7)

- **Canal de água a oeste**, x -10..-8 (3 células), água y=-1, espuma
  onde toca na terra (regra dos 4 vizinhos, como `_build_island`).
- **Costa a sul**, z 5..6 areia/areia clara, z 7 água + espuma.
- **Planalto rochoso a norte**, z -8..-2 (17×7 células): base y=0
  (grama escura) + topo y=1 (gradiente terra→rocha), afloramentos
  de pedra em MultiMesh.
- **Centro reservado para as ruínas** (x 0..6, z -1..4): chão com
  variação de tiles, SEM vegetação, pedras ou árvores (Etapa 3).
- **Base de maquete** 21×1,5×17 em (-0,5, -1,75, -0,5), cor
  (0,10; 0,30; 0,40), como a BaseIlha (sai 0,5 m de cada lado).

## Contagem de células GridMap (medida em runtime)

| Item | y | Células |
|---|---:|---:|
| Água (2) | -1 | 33 |
| Espuma (3) | -1 | 32 |
| Areia (0) | 0 | 24 |
| Areia clara (4) | 0 | 14 |
| Grama (1) | 0 | 74 |
| Grama escura (5) | 0 | 143 |
| Grama (1) | 1 | 14 |
| Grama escura (5) | 1 | 105 |
| **Total** | | **439** |

Terra: 374 células (255 em y=0 + 119 em y=1, topo do planalto).
Água+espuma: 65 células. Verificação interna de regras: 0 erros
(espuma só junto a terra; nenhuma terra órfã; água junto a terra
sempre com espuma).

## Tiles: como os gradientes e as vertex colors foram aplicados

- **Gradientes (item 4) decidem o tile por célula**, por amostragem
  do recurso GradientTexture2D:
  - centro: `rampa_umidade` amostrada por ruído (seed 61) → cor
    mais próxima da paleta entre areia clara / grama / grama escura;
  - topo do planalto: `gradiente_terra_rocha` amostrado por ruído →
    luminância ≥ 0,42 grama, < 0,42 grama escura (88% escuro:
    105/119 — o ruído Perlin concentra-se perto de 0, por isso o
    limiar 0,42 dá mais escuro do que os ~69% estimados).
  - costa sul: areia / areia clara pelo hash determinístico
    (como `main.gd`: areia clara se h < 0,25).
- **Vertex colors (item 3): limitação honesta do Godot** — as
  células do GridMap partilham a malha da MeshLibrary e NÃO aceitam
  tinta por célula. As vertex colors vivem nas malhas fundidas
  (arbustos, flores, copas, ARRAY_COLOR) e nas cores por instância
  do MultiMesh (`use_colors = true`), como nos itens 3 e 5.

## Vegetação e pedras (MultiMesh, item 5)

94 instâncias em 13 MultiMeshInstance3D (2 chunks por tipo) + 1
faixa de demonstração:

| Tipo | Instâncias | Material | Vento |
|---|---:|---|---|
| Tufos de grama | ~36 | vento_vegetacao (0,7) | sim |
| Arbustos | 10 | vento_vegetacao (0,7) | sim |
| Flores | 12 | vento_vegetacao (0,7) | sim |
| Pedras | 18 | StandardMaterial rocha | **não** |
| Árvores (tronco) | 4 | StandardMaterial tronco | **não** |
| Árvores (copa) | 4 | vento_vegetacao (0,7) | sim |
| DemoFlores | 8 (4 visíveis) | vento_vegetacao (0,7) | sim |

Sonda de auditoria: 9 nós com vento (só vegetação: grama,
arbusto, flor, copa, demo), 4 nós StandardMaterial (pedra ×2,
tronco ×2). `visible_instance_count` da DemoFlores: 4/8.

## Correções durante a construção

1. **Rótulo "Canal" cortado na borda** (1.ª captura) e depois
   tapado por uma árvore (2.ª captura) — movido para o meio do
   canal (-9,0; 2,4; 0,5), sobre a água e longe das árvores.
2. **Rótulo "Costa sul" tapado pelas flores** da faixa de
   demonstração — subido de y=2,2 para y=3,4.
3. **Planalto lia-se pouco rochoso** (topo 47% claro na 1.ª
   versão) — limiar do gradiente terra→rocha 0,39 → 0,42 e +4
   afloramentos de pedra no planalto (8 → 12). Topo agora 88%
   grama escura + 12 pedras.

## Desempenho (VM, llvmpipe — NÃO é telefone)

Sonda RenderingServer, 90 quadros, 1280×720:

| Cena | Draw calls | Objetos | Primitivas | Nós |
|---|---:|---:|---:|---:|
| ExpansaoIlha | 149 | 149 | 40.708 | 25 |
| Cena principal (120 quadros) | 569 | 685 | 677.984 | 1.083 |

Leitura honesta: a comparação é entre cenas diferentes (o setor
sozinho vs o jogo completo com Nino, HUD, adereços e construções).
O número útil é o do setor: 149 draw calls para 439 células de
GridMap + 94 instâncias MultiMesh — o GridMap achata as células
em poucas chamadas, e o MultiMesh achata a vegetação. Nenhum
resultado de FPS foi medido (a VM é renderização por software).

## Auditoria

- ExpansaoIlha.tscn: 0 ERROR / 0 SCRIPT ERROR (60 e 90 quadros).
- Cena principal: 120 quadros, 0 ERROR / 0 SCRIPT ERROR.
- Regras de espuma e anti-órfão: 0 erros (verificação em runtime).
- Vento só na vegetação: confirmado por sonda (9 nós vento,
  4 nós StandardMaterial).
- Produção intacta (MD5 re-verificados): main.tscn `bdfcac88…`,
  main.gd `5e7cd409…`, mesh_library.res `deadbc65…`,
  water.gdshader `cca0f387…`. Nenhum ficheiro fora de
  `laboratorio_visual/` foi alterado.

## Limitações e riscos

- O planalto continua verde-escuro (não há tile de rocha na
  MeshLibrary); lê-se como "colina rochosa" pelos afloramentos
  e pelo tom escuro, não como rocha cinzenta. Se na Etapa 3 as
  paredes empilhadas lerem mal, reavaliar a MeshLibrary só de
  laboratório (decisão em aberto da Etapa 1).
- A água de produção lê-se ciano muito brilhante na VM (defeito
  conhecido do item 8: NORMAL no espaço errado inflaciona o
  fresnel); no S24 pode ler-se diferente. A água refinada
  continua fora da produção.
- As flores douradas leem-se bege pálido ao sol (mesmo efeito
  do item 8); é o material, não um defeito novo.
- Tudo o que foi medido é VM (llvmpipe); validação no S24
  pendente para os itens 2–8 e para esta expansão.

## Próximo passo

**Etapa 3 — Ruínas:** `laboratorio_visual/ilha/Ruinas.tscn` com
peças modulares (paredes quebradas, colunas, degraus, arco,
escombros) no centro reservado (x 0..6, z -1..4), só com células
empilhadas + adereços BoxMesh, vegetação invasora em MultiMesh,
altar, fogueira apagada e entrada da caverna no sopé sul do
planalto (~0, -2).
