# Setor da ilha — folhas 1 e 2 (laboratório, 2026-12-14)

Folhas do Marcelo: `390781_19_nfqc.png` (terreno 24×24 m, rio/cachoeira/
caminhos/sockets, 5 amostras) e `390782_20_vnd6.png` (falésia/caverna/
escadarias/árvores/rochas/cogumelos/lanterna, 6 amostras). Análise prévia
feita com ele: viável como setor novo, dividido nas duas folhas.

## Adaptacões das incoerências (registradas antes de gerar)

- Patamares de 1,3 m (folha 1) sobem por escadaria de degraus de ~0,33 m
  (folha 2: 0,35 m) na face oeste, 4 lances, com rampa de colisão invisível
  sobre os focinhos dos degraus — o Nino sobe andando, sem pulo nem face
  vertical a travar a cápsula. Degraus visuais sem colisão própria.
- Vista superior da folha 2 (14,5×12 m) é recorte da falésia: os props
  encaixam nos sockets dos 24×24 m da folha 1 (árvores grande ~5,2 m e
  média ~3,2 m reutilizam o GLB da árvore já modelada, base afundada rente).
- Entrada da caverna com 2,8 m de altura livre (arco escalonado 2,2 m de
  largura), câmara interior escavada sob os patamares (piso de pedra de
  escadaria, paredes escuras, luz quente), ombro de relva sobre o teto.
- Altura máxima ~9,5 m: base de maquete de terra estratificada (4,15 m)
  + falésia 5,35 m acima da relva (medido 9,83 m com musgo do topo).
- Amostras só nos destinos usados: grama/terra/água/espuma/caminho da
  folha 1; pedra da falésia/pedra de escadaria/tronco/folhagem da folha 2
  em atlas 4×3 triplanar contínuo (`tools/extrair_texturas_setor.py`,
  espelho 2×2 com fusão de bordas). Cogumelos e lanterna são amostras de
  objeto: viram cor/detalhe dos props (chapéu vermelho com pintas, vidro
  âmbar emissivo), não textura repetida.

## Construção

Terreno modular voxel por código (`setor_ilha_lab.gd`, cena
`SetorIlha.tscn`): base de maquete, margens, praia, canais de rio oeste/
este, lago sul, riacho da cachoeira com ponte de tábuas, caminhos de
terra, falésia em 4 patamares com relevo voxel e musgo, cachoeira em
4 quedas com riachos nos patamares e piscina superior (água animada por
shader com as amostras água+espuma), caverna, escadaria oeste, 6 árvores
nos sockets (vento), aglomerados de rochas, cogumelos, lanterna pendurada
que oscila e acende à noite, limites invisíveis do setor. Caixas fundidas
em 7 MultiMesh por destino de textura.

## Auditoria

Sonda `auditar_setor_ilha.gd` (Xvfb 1280×720): medidas 24×24 m e altura
~9,5 m, destinos das amostras, contagens, planos de água animados e
**rota física real** com a cápsula do Nino (r=0,325, velocidade 5,
gravidade 20, sem pulo): praia → caminho → interior da caverna → saída →
escadaria oeste → topo junto à piscina. Capturas iso/frente/lateral/
trás/topo/caverna/cachoeira/rota/noite/escala + comparativo folha×modelo.

Limites honestos: terreno por código voxel (degraus e margens mais
regulares que nas folhas), água em planos animados (sem simulação),
árvores reutilizadas do GLB existente em vez de voxel novo da folha 2,
FPS da VM é llvmpipe, não do S24. Produção intacta; aplicação no jogo
base pendente de aprovação.

## Remodelagem aplicando a regra (2026-12-14, opção B estendida)

Classificação: 1 reto/modular (base, terreno, patamares, fachada,
degraus, ponte) por código em GridMap + MeshLibrary
(`setor_mesh_library.res`, 74 células, 62 itens); 2 repetido
(relevo, musgo, rochas, tufos, flores, cogumelos, estalactites)
em MultiMeshInstance3D; 3 orgânico (falésia, caverna, árvores,
rochas, cogumelos) por script a partir das folhas — Kenney,
Quaternius e KayKit (CC0) e Poly Pizza (CC0/CC-BY por modelo)
pesquisados e ficam só como referência, por não entregarem o
estilo voxel pixel das folhas com sockets; 4 animação por código
(cachoeira/água por shader, vento nas árvores, lanterna oscilante).
Nino 2,59 m de régua.

Contagens: 6 árvores (2 grandes ~5,2 m, 4 médias ~3,6/3,2 m),
6 aglomerados de rochas (+34 pedras de margem), 5 cogumelos,
1 lanterna de poste + lanternas nas árvores, 9 estalactites,
23 planos de água. O GLB da árvore (15.680 tri × 6 = 94.080)
estourava o orçamento; a árvore do setor é voxel por script
(tronco com raízes, galhos, copa escalonada, flores, lanternas),
504 tri cada.

Orçamento de triângulos medido (tetos entre parênteses):
terreno 768 (8.000), falésia/caverna 792 (12.000),
árvores 3.024 (6.000 grande / 4.000 média, 504 cada),
rochas 696 (800/aglomerado), props 1.776 (300/prop;
cogumelo ~156), água 46 (2.000). **Total 7.102 de 60.000.**
FPS: piso de 60 medido pelo Marcelo no S24 a cada etapa
(mínimo e queda após alguns minutos); VM llvmpipe não mede S24.
