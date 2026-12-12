# Recursos iniciais da praia — palmeiras, coqueiros e rochas

Pedido do Marcelo (2026-12-11): na praia deve haver recursos
iniciais para criar ao menos um Machado, uma Fogueira e a Cama
de folhas, com palmeiras/coqueiros para coletar recursos e
rochas também.

## Auditoria inicial (antes)

Praia sul (z >= 12), coletável à mão: 2 Madeira, 0 Folhas,
3 Pedra (mais 3 Sucata e 10 montes de areia que exigem pá).
Necessário: Machado (2 Madeira + 2 Pedra) + Fogueira
(3 Madeira + 2 Pedra) + Cama de folhas (4 Madeira + 4 Folhas)
= 9 Madeira, 4 Pedra, 4 Folhas. **Insuficiente** — faltavam
madeira e sobretudo folhas na praia.

## Ferramenta escolhida (pesquisa)

Palmeiras/coqueiros/rochas **construídos em código** low-poly,
como os ícones e as texturas do jogo: paleta garantida, estilo
diorama de brinquedo, zero licenças e zero peso de download.
Asset externo (ex.: Kenney) foi rejeitado antes por incoesão de
estilo. Peças fundidas em ArrayMesh com cor por vértice (padrão
`_fundir_caixas_setor`): tronco = 1 draw call, copa = 1 (com o
shader de vento do item 8, força 0,7, como os arbustos), rocha
= 1. Sem fundir seriam ~15 draw calls por árvore.

## O que foi adicionado (produção, `scripts/resources.gd`)

14 nós novos no **fim** de `NODE_DEFS` (índices 80-93; os
índices 0-79 dos saves antigos não mudam). Total: 94 nós.

- **4 palmeiras** (-24,13), (-9,13,5), (3,18), (17,13) e
  **4 coqueiros** (-15,20), (-1,17), (10,15), (20,5,12,5):
  tronco inclinado 7-13° com anéis, copa de folhas compridas em
  duas camadas com vento; coqueiro mais baixo/grosso, com 3
  cocos. Rendimento: **+2 Madeira +2 Folhas**; 2 golpes à mão,
  1 com machado. Colisor só no tronco.
- **6 rochas da praia** (-19,20), (-6,23), (0,22), (8,17,5),
  (14,22,5), (21,20): 3 blocos fundidos. Rendimento:
  **+2 Pedra**; 3 golpes à mão, 2 com picareta.

Praia passa a render à mão **18 Madeira, 16 Folhas, 15 Pedra**
— mais do dobro do necessário (9/4/4). Posições em terra
(verificado no GridMap), fora da clareira do spawn e do
corredor destroços/ponte, distância mínima a outro nó 2,5 m.
O posicionamento já bloqueava nós ativos (0,55 m), sem mudança.

## Verificação

Sonda `laboratorio_visual/ferramentas/auditar_praia_recursos.gd`
(Xvfb/opengl3, 1280x720): **todas as verificações OK, 0 erros,
0 SCRIPT ERROR**.

- Contagem/rendimentos da praia, índices 80-93, terra,
  distância mínima 2,5 m.
- Craft real só com recursos coletados na praia: Machado
  (1 palmeira + 1 rocha), Fogueira colocada, Cama de folhas
  colocada (`bed_built`), Tocha para as missões.
- Missões 0 -> 5 completas (sono 22:00 -> ~06:00).
- Draw calls no enquadramento da praia de dia: 359
  (objetos 475, primitivas 256.436). Custo dos 14 nós:
  8x2 + 6x1 = 22 draw calls no total da cena.
- Headless `main.tscn` 120 quadros: 0 SCRIPT ERROR.
- Interseções (`auditar_intersecoes.gd`, Xvfb): 517 entradas,
  20 pares — todos vegetação natural do setor (x >= 38,8),
  **ilha principal 0 pares**, como antes.
- Rota do setor (`sonda_fase2.gd`, headless): **34/34
  waypoints**, rota completa.

Capturas (1280x720, Xvfb/llvmpipe — FPS da VM, não do S24):
`ilha-de-aurora-praia-palmeiras-dia.png`,
`ilha-de-aurora-praia-palmeira-perto.png`,
`ilha-de-aurora-praia-noite-fogueira.png` (em `~/workspace/godot/`).

## Não feito

ZIP não reconstruído. LightmapGI, Itens 9-11, Puff, chama da
fogueira, tamanho/limites da ilha, protótipo do livro/puzzle e
ciclo dia/noite não foram tocados. Validação no S24 pendente:
leitura das palmeiras/rochas, toque de coleta e FPS.
