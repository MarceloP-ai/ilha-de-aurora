# Integração do setor em produção — Fase 2

O setor (expansão + ruínas + caverna, Etapas 2–4, explorável na
`Exploracao.tscn` desde a Etapa 5) passou a viver DENTRO de
`scenes/main.tscn` (produção). Não é preciso abrir a cena do
laboratório para atravessar a ponte: o Nino sai da praia, cruza
a ponte e entra nas ruínas e na caverna no jogo normal.

## Geometria (medida, não assumida)

Sonda: `laboratorio_visual/ferramentas/medir_fase2.gd`.

- A ilha 60x60 (Fase 1) acaba a terra a **x=29 (z=0, face da
  água a 30)** e a água acaba a **x=36** (última célula de água
  x=35). O offset **+26 da exploração ficou DENTRO da ilha
  nova** — não pode ser reutilizado.
- **Offset novo do setor: +46 em X.** O canal de água do setor
  (local x -10..-8) fica a global **36..38**, contínuo com a
  água da ilha (que acaba a 36), sem vão nem sobreposição; a
  terra do setor (local -7..9) fica a global **39..55**.
- **Ponte nova: tabuleiro x 29,5..39,5 (10 m) a y=2,7, z=0**,
  22 tábuas, 4 postes, 2 guardas, 5 colisores; rampas de 30°
  (ilha 26,56..29,5; setor 39,5..42,44). O tabuleiro passa 0,2
  acima do topo medido do muro da água/espuma (y=2,5).
- **Limite leste: 55,0** (regra da Tarefa 5D: centro da última
  célula de terra do setor, 55,5, menos 0,5). Oeste/sul/norte
  mantêm 30,5.
- **BaseSetor deslocada +1,5 em X**: as bases encontram-se a
  **x=36,5** (base da ilha 73x73 acaba aí), sem sobreposição
  (z-fighting submerso) nem lacuna.
- **GuardaNorte**: x 36..56, z=-8,75, y 0..4,5 (a borda norte
  do setor não tem água; a ilha precisa de z até -30,5, por
  isso um clamp não resolve).
- **Fade do teto da caverna (5E) em produção**: retângulos de
  entrar x 44..54 / z -8..-2 e de sair x 43..55 / z -9..-1
  (os do lab +20 em X), y entrar <1,6 / sair >2,6, alfa
  0,10 dentro / 1,0 fora, 3,0/s. Só a malha `CavernaTeto`
  desvanece.

## Ficheiros

Produção alterados (3):

- `scenes/main.tscn` — instância de `Caverna.tscn` como
  `Setor` a (46,0,0). O GridMap, a base, a luz e a câmara não
  mudaram.
- `scripts/main.gd` — `_integrar_setor()` (limpar Sol/
  WorldEnvironment/câmara/12 rótulos do setor, ajustar a base,
  construir a ponte e a guarda norte, libertar o leste,
  preparar o fade) + `_update_teto_caverna(delta)` no
  `_process`. Reutiliza o material de madeira do lab
  (duplicado localmente) e o `_hash2` de produção. Os scripts
  do setor (`caverna.gd`, `ruinas.gd`, `expansao_ilha.gd`)
  continuam a ser os do laboratório — produção depende deles,
  sem cópia.
- `scripts/nino.gd` — só o comentário da Tarefa 5D/Fase 1
  (o valor 35,0 da exploração já não se usa; o de produção
  é 55,0). Nenhuma linha de código mudou.

Não tocados: `mesh_library.res`, `water.gdshader`,
`project.godot`, HUD/tema, ícones, AnimationTree, câmara,
velocidade do Nino, missões, `save_game.gd` (o save v2 não
tem clamp na carga — um save no setor carrega no setor).

Laboratório alterado (2):

- `laboratorio_visual/ilha/Exploracao.tscn` — já NÃO instancia
  o setor (só `main.tscn`). A cena continua a funcionar e a
  mostrar a exploração, agora sem duplicar o setor.
- `laboratorio_visual/ilha/exploracao.gd` — reescrito como
  compatibilidade: só verifica que o setor integrado está
  presente em `Ilha/Setor` (ponte, guarda, teto,
  `island_limit_east` = 55,0). Já não constrói nada — a
  ligação vive em `main.gd`.

Ferramentas novas (Fase 2, só laboratório):

- `laboratorio_visual/ferramentas/medir_fase2.gd` — mede a
  costa leste da ilha e a geometria do setor.
- `laboratorio_visual/ferramentas/motor_sonda_fase2.gd` +
  `sonda_fase2.gd` — rota de 34 waypoints + demonstração do
  limite leste com o Nino real.
- `laboratorio_visual/ferramentas/sonda_fase2_5e.gd` — fade
  do teto, 19 testes com o Nino real.
- `laboratorio_visual/ferramentas/auditoria_fase2.gd` —
  auditoria completa (ilha, setor, sistemas, save, calor,
  Exploracao.tscn).
- `laboratorio_visual/ferramentas/capturar_fase2.gd` — 3
  capturas (ponte, ruínas, caverna).
- `laboratorio_visual/ferramentas/fumo_fase2.gd` — teste
  rápido de 120 frames.

Nota: as sondas históricas da Etapa 5/5D/5E
(`sonda_etapa5.gd`, `sonda_5d.gd`, `sonda_5e.gd`,
`capturar_exploracao_caverna_nino.gd`,
`motor_sonda_etapa5.gd`) referenciam a geometria antiga
(offset +26, caminhos `Setor/...`) e ficam como artefacto
histórico; as da Fase 2 substituem-nas.

## Auditoria (VM — não é o telemóvel)

- Headless, `main.tscn`, 120 frames: **0 ERROR / 0 SCRIPT
  ERROR** (só o ruído ALSA da VM e os 3 avisos `specular`
  pré-existentes de `scenes/nino.tscn:8`).
- **Rota 34/34 waypoints OK**, ida e volta (spawn → ponte →
  rampa → planalto → ruínas → caverna → spawn), 0 bloqueios.
  O desvio lateral da sonda (novo: os nós de pedra a (4,1,0)
  e (25,1,0) estão na reta z=0) disparou 3 vezes e resolveu.
- **Nino real: x máx 55,00 exatos** (limite leste), sempre no
  chão, sem queda. Amostras a cada 0,5 s: anda de (44,1,5,5)
  até 55,0 e fica lá.
- **Fade do teto 19/19 OK**: fora 1,0; dentro 0,10;
  histerese nos dois sentidos (z=-1,5); salto sem restaurar
  (pés máx. y=1,29, alfa máx. 0,100); borda sem cintilação
  (0 inversões); casca/chão/tochas/cristais intactos.
- Missões passo 0 (`Chegar aos destroços do avião`); calor
  100,0 de dia; calor noturno no spawn 98,9 → 88,9 em ~6 s.
- **Save/load v2**: no spawn volta a (0,1,0); **dentro da
  caverna (49,1,-5,5) volta a (49,1,-5,5)**.
- `Exploracao.tscn`: exatamente **1 nó `Setor`** (em
  `Ilha/Setor`), ponte e guarda presentes, limite 55,0.
- Ilha intacta: GridMap 5184 células, terra 2793 m²; água
  contínua (ilha x=35 item 2, setor canal item 2).
- Draw calls (Xvfb/opengl3, câmara do jogo, dia):
  **349–354 (último 349)** — Fase 1: 346. Vista geral sobre
  o setor (câmara 40,30,17, size 40): **947–948 dc**.
- Capturas (Xvfb, 1280x720): `ilha-de-aurora-producao-ponte.png`
  (MD5 `e7fd6d9dd8c888dc4487b06a1eaeafb4`), `ilha-de-aurora-producao-ruinas.png`
  (MD5 `afc64b88350ea24492fba11336ce91af`), `ilha-de-aurora-producao-caverna.png`
  (MD5 `2b1dde6f2a50bd16d7617e55680c3d47`) — Nino visível
  dentro da caverna com o teto desvanecido, baú e cristais
  visíveis. A pílula de FPS mostra 7–8 FPS — é o llvmpipe
  da VM, não o S24.

## O que NÃO foi feito

- Sem missões/objetivos/marcadores para as ruínas ou a
  caverna; sem interação com o baú; sem coleta no setor;
  sem gameplay na caverna (só lá se anda e se vê).
- Sem Puff. Sem rewire 6C (crafting/calor/missões intactos).
- LightmapGI continua por assar. Sem ZIP.
- A validação no S24 (FPS com o setor em vista, ponte e
  caverna no telefone, espuma junto à ponte) está pendente.

## MD5s (depois da Fase 2)

- `scenes/main.tscn`: `e800c0f66ce9a95c26b58742cc04a466`
- `scripts/main.gd`: `6cd53f0394eb150cbc2544bb84c495fe`
- `scripts/nino.gd`: `6d6eff667eb9762dcade4532809bcedb`
- `mesh_library.res`: `deadbc659c939e04faeb6bab0b366ec0` (intacto)
- `shaders/water.gdshader`: `b0c0937ea73cee72aa5504d35f66fc9e` (intacto)
- `project.godot`: `1eb0ff4f519ac70a91f958629592a74d` (intacto)
- `scripts/missions.gd`: `806e7c2bddc93586599d6acde6c69183` (intacto)
- `scripts/resources.gd`: `5aab05cd82160d0bb018c01929249c91` (intacto)
- `scripts/placement.gd`: `532d058883eb291b289874fbf9aca74a` (intacto)
- `scripts/save_game.gd`: `a3bf0df2501ae7024e2cdc022fec776d` (intacto)
