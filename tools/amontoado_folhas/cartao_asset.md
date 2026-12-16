# Cartão do asset — Amontoado de folhas caídas (produção 2026-12-16)

- **Classificação (regras de modelagem):** orgânico repetido → Blender por
  script (`bpy`/`bmesh`, ambiente dedicado do jogo) gera GLB; jogo instancia
  em `MultiMeshInstance3D`. Folha do Marcelo `399643_24_gmy6.png`.
- **Substitui:** as 2 caixas verdes dos 10 nós `folhas` (índices de save
  18, 19, 22, 23, 26, 27, 30, 31, 34, 35 intactos). Arbustos são outro nó.
- **Reposicionamento (decisão do Marcelo 2026-12-16):** os 10 nós saíram das
  encostas em degraus para terreno plano (tabela da auditoria de prontidão
  §5, com ajuste fino dos idx 27/34 para Δh = 0 na pegada); folga ≥ 0,30 m
  de recursos/vegetação, fora de caminho, trilha do bosque, canal e barco.
  Tabela em `scripts/terreno_migracao.gd` (`posicoes_recursos`).
- **Mecânica (decisão do Marcelo 2026-12-16):** coleta à mão em **2 toques,
  +1 Folhas em cada** (inteiro → meio amontoado → coletado); bónus do facão
  (+1 extra de 2 em 2) só no toque final, como na coleta antiga. Save guarda
  coletados e golpe parcial (1 golpe repõe meio amontoado). Sem respawn.
- **Modelo:** base lobada, camada superior com almofadas e abas de folhas
  ancoradas com pontas no solo, galhos grossos cruzados, frutinhas laranja
  em cachos. Frente −Z, pivô no centro da base, base em y = 0, sem luzes/
  câmaras, sem transparência. 3 variantes × inteiro/meio × perto/longe
  = 12 GLB em `modelos/amontoados/`, **sem texturas embutidas**.
- **Triângulos (orçamento de prop 300):** inteiro perto 297, inteiro longe
  180, meio perto 240, meio longe 172 (por variante; partes do inteiro:
  BaseFolhas 72, CamadaSuperior 125, Galhos 60, Frutinhas 40).
- **Dimensões:** inteiro ~1,80 × 1,46 × 0,57 m (v1), 1,60 × 1,56 × 0,53 m
  (v2), 1,80 × 1,40 × 0,58 m (v3); meio ~0,28–0,34 m de altura. Nino
  2,59 m é a régua. Escala por instância 0,93–1,00 (tabela determinística
  variante/rumo/escala por índice em `scripts/amontoados_gestor.gd`).
- **Texturas:** 4 destinos (FolhasVerdes, FolhasSecas, Galho, Frutinha) num
  atlas partilhado 512×512 (`materiais/texturas/amontoado_folhas_atlas.png`,
  células 2×2 com amostra 192×192 e gutter com wrap), UV contínuo em metros
  que repete dentro da célula, cor de vértice por camada; shader
  `shaders/amontoado_folhas.gdshader` (`cull_disabled` pelas abas finas).
- **MultiMesh:** grupos variante × estágio × LOD × parte/superfície ×
  quadrante (240), perto até 30 m, longe 27–46 m, pré-aquecidos debaixo da
  ilha nos primeiros quadros — o toque só move a instância de grupo, nunca
  reconstrói geometria. Assentamento na normal do terreno, enterrado
  0,04 m; sem flutuar/pulsar.
- **Colisor:** proxy 1,60 × 0,50 × 1,30 m rodado com o monte (face a
  1,13 m e canto a 1,36 m do centro com a cápsula do Nino, dentro do raio
  de coleta de 1,6 m). Placement reserva meia-largura 1,0 m ao nó ativo.
- **Ferramentas:** `tools/amontoado_folhas/` (modelar, extrair atlas,
  portões geométricos 348 verificações) e auditoria de produção
  `tools/auditar_amontoados_folhas.gd` (geometria, destinos, contato,
  distribuição/folgas, coleta 2 toques, save, setores ≤ 60 000 tris).
- **Limites honestos:** abas são placas planas (de muito perto leem como
  papel); frutinhas pequenas à distância de jogo; LOD troca por salto sem
  fade; VM/headless não é FPS do S24 — validação no aparelho pendente.
