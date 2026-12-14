# Abrigo em caverna — laboratório (2026-12-14)

Folha do Marcelo (`389490_8_swsp.png`) no método recomendado
(partes individuais + medidas + figura de escala + amostras de
textura separadas), analisada e aprovada por ele. Montada no
laboratório parte a parte; **produção intacta**, aplicação no
jogo base pendente de aprovação.

## Partes individuais

1. **ArcoEntrada** — estrutura de madeira (postes, viga, escoras
   diagonais, cavilhas) recuada para dentro da boca em arco
   (plano z=1,98, atrás da face interna da fachada z=2,10), sem
   atravessar a rocha, mais pedras nas bases dos postes.
2. **ParedesLateraisFundo** — uma só casca lisa: laterais,
   fundo e fachada em superfícies contínuas com ondulação
   orgânica suave e normais suaves, afunilando para cima, sem
   blocos, fiadas nem juntas de geometria.
3. **CoberturaRochosa** — cúpula lisa de pegada elíptica (uma
   só superfície, teto interior liso e beirais), musgo por
   ruído contínuo no topo.
4. **PisoPedra** — uma só superfície lisa de pedra (interior +
   soleira); interior vazio.
5. **PedrasMusgoBorda** — base de maquete com relva, pedras e
   musgo de borda (passa do corpo, como na folha).

Cada parte é uma malha fundida (5 draw calls) com UV para o
atlas `materiais/texturas/caverna_atlas.png` (3x2:
rocha/piso/musgo/madeira/rocha_escura/ponta), extraído das
amostras seamless da folha por
`tools/extrair_texturas_caverna.py` — recortes diretos, cor e
contraste originais, tileáveis por mistura de bordas (o espelho
2x2 criava caleidoscópio nas superfícies grandes).

**Revisão 2026-12-14 (observação do Marcelo):** a primeira
versão punha a amostra inteira em cada face de bloco e cada
pedra parecia texturizada individualmente. A textura passou a
contínua, mas o Marcelo identificou o resto: a geometria em
blocos continuava a ler desconexa. **Paredes lisas, uma peça
só, textura por cima** — a casca foi reconstruída em
superfícies lisas contínuas (uma malha por parte, normais
suaves, ondulação orgânica suave) e a textura das amostras
aplica-se por cima em **projeção triplanar contínua**
(shader `laboratorio_visual/shaders/caverna_continua.gdshader`,
variante `_fade`), com musgo e tom por ruído contínuo. O
shader normal é opaco de propósito para não abrir buracos de
ordenação na fila transparente.

## Medidas (folha, medidas na malha)

- Largura **4,60 m**, profundidade total **4,80 m**, altura
  total **3,80 m** — AABB do corpo (paredes + cobertura)
  4,60 × 3,80 × 4,80 m.
- Altura da entrada **2,90 m** (topo da viga de madeira; vão
  livre de 2,72 m sob a viga, o Nino de ~2,59 m entra de pé).
- Profundidade interior **4,20 m** (face interna da fachada ao
  fundo), largura interior ~3,40 m, teto interior a 3,00 m.
- Cama de folhas (2,7 × 1,0 m) cabe ao comprido encostada à
  parede oeste com corredor ao lado; interior vazio sem ela.

## Proposta para produção (não aplicada)

- Cobertura e fachada/paredes desvanecem com o Nino dentro,
  como a Cabana e o templo (a vista interior do laboratório
  mostra o desvanecimento a alfa 0,16).
- Ainda por decidir se for para o jogo base: custo/receita,
  fantasma de posicionamento, colisores, calor de abrigo,
  dormir dentro e save.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_abrigo_caverna.gd`
(Xvfb 1280x720 opengl3): **50 verificações OK, ERROS=0** — 5
partes fundidas com shader triplanar contínuo, atlas e
UV/UV2, paredes e cobertura lisas medidas pelas normais
(paredes 5.152 vértices/497 normais distintas, cobertura
2.126/810), medidas na malha, madeira do
arco atrás da fachada e dentro do perfil da boca, corredor da
entrada livre, cama/Nino, Nino de pé na escala de produção
(2,50 m medidos no AABB), desvanecimento proposto, partes
individuais afastam e voltam a montar exacto. Capturas
iso/frente/lateral/interior/partes/escala/noite/arco/parede em
`~/workspace/godot/ilha-de-aurora-caverna-*.png` (antes em
`...-caverna-antes-lisas-*.png`), inspecionadas. Cena
principal headless 120 frames: 0 SCRIPT ERROR.
