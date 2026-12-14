# Cabana nova — folha única do Marcelo (2026-12-14)

Pedido: "A seguir vou disponibilizar a cabana inicial do game,
lembre deve caber a cama dentro dela e o personagem, uma
observação, a imagem de referencia mostra objetos no interior
você pode ignorá-los e deixar o interior da cabana vazio" +
folha `386701_35_v1o3.png` (JPEG 1536x2048: vistas isométrica,
frontal, lateral/posterior, posterior e interior sem teto).

## O que foi aplicado em produção

- Construtor partilhado `scripts/cabana.gd`: cabana sólida e
  fantasma de posicionamento com exatamente a mesma geometria
  (fantasma só troca o material, sem colisores). O construtor
  dormente `_build_shelter` do `main.gd` usa o mesmo visual.
- Visual da folha: paredes de troncos horizontais com postes
  de canto e pontas salientes, fundação de pedra com musgo,
  telhado de palha de duas águas (cumeeira norte-sul) com
  hera sobre a palha, empenas em degraus com asnas, pontas
  cruzadas na cumeeira, chaminé de pedra a oeste com lareira
  exterior (boca escura e troncos, sem luz nem calor —
  mecânica intacta), porta de tábuas com ferragens aberta
  para dentro encostada à parede, pano pendurado a leste da
  porta, janelas com moldura nas quatro paredes e postes de
  alpendre a sustentar o beiral da frente.
- **Interior vazio**, como pedido: baú, banco, fogueira e cama
  embutida da vista interior foram ignorados; só o piso de
  pedra/terra ficou (topo a y=1,02, a cama nasce a y=1,0 sem
  afundar).
- Texturas extraídas por `tools/extrair_texturas_cabana.py`
  para `materiais/texturas/cabana_*.png` + atlas 3x3
  `cabana_atlas.png`: tábuas (paredes), pedra (fundação e
  chaminé, recorte deslocado), palha (telhado) e folhas
  (hera/musgo) da folha de texturas do Marcelo
  `386713_0_nf86.png` (2048x2048, 2x2, recebida depois do
  modelo); porta, piso, tecido e viga da folha do modelo. Quatro malhas fundidas
  (estática, frente, lateral leste, telhado) = 4 draw calls.

## Dimensões e consumidores ajustados

- Pegada de validação **4,76 x 3,90 m** (antes 3,70 x 2,60);
  fantasma a 2,8 células do Nino; zona de entrada livre à
  frente da porta/alpendre.
- Interior livre **3,48 x 2,88 m**; paredes até y=4,03;
  porta **1,15 x 2,74 m** (Nino ~2,59 com cabelo);
  cumeeira a y=5,52, chaminé acima dela.
- Cama de folhas (2,7 x 1,0) encaixa encostada aos fundos
  (centro local z=-0,90, antes -0,59) com **corredor de
  1,84 m** à frente, nas duas ordens (cama primeiro recolhida
  pela Cabana; Cabana primeiro recebe a cama dentro).
  Acordar continua no corredor.
- Frente, lateral leste e telhado desvanecem (alfa 0,10)
  quando o Nino está dentro (`main.gd _update_roof_fade`,
  pegada nova), para a cama e o sono se verem.
- Calor: retângulo interior do `warmth.gd` alargado para
  metade 1,9 x 1,65. Custo (6 Madeira + 4 Folhas), mover,
  rotação, save (kind/célula/rotação) e missões inalterados;
  saves antigos reconstruem a cabana nova na mesma célula.

## Auditoria

`laboratorio_visual/ferramentas/auditar_cabana_nova.gd`
(Xvfb/opengl3 1280x720): fantasma verde sobre a cama com a
mesma geometria e sem colisores, custo exato, dimensões/AABB,
interior vazio, cama recolhida aos fundos, rota real a andar
pela porta até ao corredor, fade dentro, calor à noite,
dormir na cama e acordar no corredor, ordem B (Cabana
primeiro, cama dentro), save/load. Capturas exterior,
fantasma, interior e noite em `~/workspace/godot/`
(`ilha-de-aurora-cabana-texturas-*.png` com as texturas
finais), inspecionadas.
Sondas antigas `auditar_cama_cabana.gd`/`auditar_cama_nova.gd`
atualizadas para as novas dimensões; `auditar_blocos_novos.gd`
passou a verificar o atlas da cabana em vez das tábuas.
Headless da cena principal sem SCRIPT ERROR. FPS das
capturas é da VM (llvmpipe), não do S24.

Validação no S24 pendente.
