# Nova cama de folhas (2026-12-13)

Folha de referência do Marcelo ("Essa será a nova cama de folhas
vamos substituir"): estrutura de varas de madeira, amarrações de
corda em X nos cantos, travessas diagonais por baixo, esteira
creme tecida, cobertor de folha de palmeira grande e travesseiro
de folha enrolada, com paleta de verdes/castanhos/creme.

## Aplicado em produção

- `scripts/cama_folhas.gd` (novo): construtor partilhado pela
  cama sólida (`resources.gd` `add_bed_at`) e pelo fantasma de
  posicionamento (`placement.gd` `_build_bed_parts`) — mesma
  geometria, o fantasma só troca o material pelo verde/vermelho
  translúcido. Tudo fundido numa só malha com cor por vértice
  (1 draw call; antes eram 3 caixas = 3).
- Detalhes: 4 postes quadrados (cabeceira -X mais alta, 0,46;
  pés 0,38), varas laterais e de topo/fundo em cilindro,
  amarrações de corda (faixa + X na face exterior de cada
  poste), travessas diagonais por baixo, esteira creme com
  faixas tecidas, folha-cobertor com talo central e 9 pares de
  folíolos inclinados com pontas a cair nas laterais,
  travesseiro de folha enrolada com tampas em espiral e faixa.
- Inalterado: pegada 1,9 x 0,72 m, topo da esteira a 0,22
  (SLEEP_Y do Nino continua a descansar sobre ela), cabeceira
  no -X, colisão (1,9 x 0,30 x 0,72), custo 4 Madeira +
  4 Folhas, uma só cama, encaixe aos fundos da Cabana nas duas
  ordens, Dormir/acordar e save (posição + rotação).

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_cama_nova.gd`
(Xvfb/opengl3 1280x720, cena real): fantasma vermelho sobre a
água e verde em terra com a geometria nova, AABB dentro da
pegada sem mergulhar no chão, malha de 1 superfície, cama e
Cabana nas duas ordens, entrar no corredor, can_sleep, dormir
à altura de descanso, acordar no corredor, save/load repõe a
cama com o visual novo. Missões 0→5 revalidadas pela sonda de
coleta. Headless 0 SCRIPT ERROR. Validação no S24 pendente.
