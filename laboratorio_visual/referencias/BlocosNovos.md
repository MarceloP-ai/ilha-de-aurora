# Blocos novos (folhas de referência do Marcelo, 2026-12-13)

Quatro folhas enviadas em lote ("Aqui estão"): tábuas de madeira
com pregos (+ danificada + laje), pedra cinzenta em estratos,
grama (topo verde / lado de terra) e areia (ondulações/conchas).

## Mapeamento (decisões registadas)

- **Grama → Grama + GramaEscura**: topo com tufos, trevo,
  pedrinhas e flor amarela esparsa (2/tile — o tile repete a
  cada 1 m); lado de terra castanha em estratos com pedras,
  raízes e grama a escorrer do topo.
- **Areia → Areia + AreiaClara**: topo com ondulações diagonais
  subtis, conchas rosa (3/tile), pedrinhas e 1 rebento; lado em
  estratos suaves com pedrinhas, sem conchas. Água/espuma intactas.
- **Pedra → `material_rocha.tres`**: estratos ondulados com junta
  escura, fendas, pedrinhas em relevo e musgo esparso. Serve
  ruínas, caverna e platô (UV 0..1 por caixa, como antes).
- **Tábuas → `material_objeto_madeira.tres`**: 4 tábuas com veio,
  juntas escuras e pregos junto às pontas. Paredes da Cabana
  (`placement.gd`) e ponte do setor usam o material. A variante
  **danificada** (`tex_madeira_danificada.png` +
  `material_objeto_madeira_danificada.tres`) fica guardada para
  madeira destrutível futura — nenhum sistema novo agora.

## Técnica

- Pintor v3 em `tools/pintar_texturas_novas.gd` (células de 4 px,
  grelha 64x64, paleta das folhas, tileable: bandas com ciclos
  inteiros, manchas com wrap); normal a partir da luminância do
  albedo; roughness por ruído como na v2. Cozer:
  `tools/cozer_texturas_novas.gd` (backup da v2 em
  `/tmp/texturas-v2-backup/`).
- Tiles: cubo manual em `tools/build_mesh_library.gd`
  (`_caixa_bloco`) com **atlas 512x256 topo|lado** e 1 superfície.
  A primeira versão com 2 superfícies (topo/lados) custava
  **+125 draw calls no spawn (329 -> 454, medido)**; o atlas volta
  a ~328-330. UV com margem anti-sangria entre metades; v=0 no
  topo da face lateral (escorrer da grama em cima). Vertex colors
  por face e colisões como na Fase 3. `mesh_library.res`
  regenerado: 9.792 bytes (mesmo tamanho), MD5 novo.
- Winding: a primeira versão tinha os índices invertidos (topo
  culled, via-se o interior dos lados) — corrigido e provado nas
  capturas.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_blocos_novos.gd`:
29 verificações OK, 0 erros (itens/atlas/materiais/cabana +
6 capturas: panorama isométrico e de topo, praia, grama,
ruínas, cabana). Draw calls spawn 328 (VM llvmpipe, não é FPS
do S24). Headless 120 quadros: 0 SCRIPT ERROR. Interseções:
3 pares visuais intencionais conhecidos. Coleta/missões e
ruínas revalidadas pelas sondas existentes.

Nota: a borda reta grama→areia (vista no panorama) continua —
é a distribuição de células, não a textura; suavizar é passo
separado se o Marcelo quiser.

Binários (PNGs + mesh_library.res) sobem pela web UI do GitHub;
o snapshot de texto não os leva.
