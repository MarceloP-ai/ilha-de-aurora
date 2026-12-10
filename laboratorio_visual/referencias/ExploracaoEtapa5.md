# Exploração — Etapa 5 (laboratório)

Liga a ilha principal ao setor (expansão + ruínas + caverna) numa só cena
explorável, com o Nino a andar. Só ficheiros em `laboratorio_visual/`.
Nada de produção foi alterado (5 MD5s verificados no início e no fim).

## Cena

- `laboratorio_visual/ilha/Exploracao.tscn` (505 bytes) + `exploracao.gd`
  (10 523 bytes). Raiz `Exploracao` (Node3D).
- `Ilha` = instância de `res://scenes/main.tscn`, sem a modificar.
  `main.gd` só usa referências internas (`$Nino`, `$GridMap`,
  `$Camera3D`, `$CanvasLayer/Joystick`) — instanciar como filho funciona;
  `run/main_scene` continua `res://scenes/main.tscn`.
- `Setor` = instância de `laboratorio_visual/ilha/Caverna.tscn`
  (que inclui Ruínas + Expansão), com offset **+26 em X** e a base
  deslocada **+1,5 em X** (aresta a 16,5, à face da base da ilha).
- Do setor foram removidos: `Sol`, `WorldEnvironment`, `Camera3D` e
  **12 rótulos de laboratório**. O setor usa a luz e o ambiente do
  jogo, incluindo o ciclo dia/noite. As 2 OmniLights da caverna ficam.
- Água da ilha e do setor contínuas (canal x 16..18 global, sem vão);
  bases sem sobreposição nem vão visível.

## Ponte (v3, final)

- Tabuleiro **8×2 m a y=2,7** (x 11,5..19,5, z=0,0), 18 tábuas
  (0,44×0,18×1,8), 4 postes (0,18×3,7×0,18), corrimãos no topo,
  5 colisores (tabuleiro + 2 rampas + 2 corrimãos).
- Rampas de **30°** nas duas pontas (subida de 1,7 m em 2,94 m):
  ilha (8,56; 1,0)→(11,5; 2,7); setor (19,5; 2,7)→(22,44; 1,0).
- Material `material_objeto_madeira` reutilizado (duplicado localmente
  com `vertex_color_use_as_albedo = true`; o original não foi tocado).
- A ponte é a **z=0,0** (não a z=-2 da proposta da Etapa 3): a z=-2 o
  monte (8..9, -3..-2) bloqueia o caminho na ilha e o planalto faz
  uma falésia de 1 m no setor; a z=0 os dois lados são chão a y=1,0.

## Descobertas medidas (não assumidas)

1. **A parede de colisão da água/espuma tem o topo a y=2,5**
   (não 2,0 como diz o comentário de `tools/build_mesh_library.gd`)
   e a face oeste a x=12,0. Prova: raycasts (`diag_ponte2.gd`) e
   despejo do `mesh_library.res` (`diag_meshlib.gd`: Água
   mesh (0,0,5,0), shape 1×4×1 a (0,1,0,0); Espuma igual). Um
   tabuleiro ao nível da areia é impossível; o tabuleiro tem de
   passar acima de 2,5 m. As pontes v1 (y=1,0) e v2 (y=2,2) foram
   provadas bloqueadas antes da v3.
2. **O Nino real tem 2,21 m** (cápsula r=0,25 h=1,7 × escala 1,3 do
   nó em `main.tscn`; cabeça a ~3,2 com o chão a y=1,0). A porta da
   caverna (2,0 m) e o teto (2,0 m livres) foram desenhados para o
   Nino sem escala e **não cabiam**. Corrigido no lab: porta
   1,0×2,5 m (ombreiras 2,5 m, lintel a 3,5..4,0); teto da caverna
   a y=3,5..4,0 (2,5 m livres); estalactites a 3,2; caixa de
   oclusão até 4,0. O arco (1,5×2,4 m, lintel a 3,4) já cabia.
3. **Clamp `ISLAND_LIMIT` ±12,5 em `scripts/nino.gd` impede o Nino
   de sair da ilha.** Demonstrado: o Nino sobe a rampa da ilha,
   entra no tabuleiro e para exatamente a x=12,50 (amostras no
   log da sonda). A correção mínima é uma linha de produção
   (`ISLAND_LIMIT` 12,5 → 40,0) — **NÃO foi feita; precisa da
   aprovação do Marcelo**.
4. **A rampa do planalto da Etapa 3 não era transitável.** A sonda
   ficou presa na face sul do planalto (a rampa só chegava a y=2,0
   depois da face). Corrigido no lab (`ruinas.gd`): rampa mais
   comprida (superfície de (z=2,325; y=1,0) a (z=-0,675; y=2,0),
   18,4°) + patamar plano (topo y=2,02, z -1,575..-0,675). Os
   lados da rampa são paredes — entra-se nela só pela ponta sul.
5. **O teto da caverna paira sobre o planalto.** As lajes e o
   colisor do teto (y 3,5..4,0, x local -2..8, z -8..-2) estão
   acima do topo do planalto (y=2,0); o Nino (cabeça a 4,21) não
   cabe debaixo dele. O topo só é transitável **fora** da pegada
   do teto (a oeste de x local -2,75). A rota sobe ao topo pelo
   oeste, até (21,0; -3,0).
6. **Vão de 0,5 m no chão da caverna.** Entre a soleira da porta
   (células GridMap a z=-2, topo 1,0) e a laje do chão (z -8,5..-2,5)
   havia um vão sem chão (z -2,5..-2,0); a sonda caiu nele (pés a
   y=0,88) e encravou. Corrigido no lab (`caverna.gd`): laje
   11×0,5×6,5 a (3,0; 0,75; -5,25), até z=-2,0, à face da soleira
   (visual + colisor `ColisorChao`). A nota da Etapa 4 dizia que a
   passagem estava coberta — estava errada por 0,5 m.
7. **A fogueira apagada bloqueava a brecha da parede oeste.**
   A janela entre West_B (z=2,0) e a fogueira (z=2,55) tinha
   0,55 m — a sonda tem 0,65 m. Corrigido no lab (`ruinas.gd`):
   fogueira de (1,5; 3,0) para (1,5; 3,5) local (0,5 m para sul);
   a brecha (z 2,0..3,0, a entrada desenhada na Etapa 3) ficou
   livre. A volta pelo sul (z=5,3) foi abandonada: a subida a
   x=31,3 encrava entre o BlocoCaido_B e a ColunaQuebrada
   (vão de 0,29 m).
8. **Cantos encravam a sonda (velocidade a zero).** Medido com
   `diag_deslize.gd`: a sonda a apontar para um canto convexo
   (ParedeOeste_C (26,25; 4,0), canto noroeste do altar
   (28,3; 1,5)) fica com velocidade (0,0,0) — o contacto no
   canto tem normal diagonal e anula o deslize. Faces paralelas
   só deslizam. A rota usa tolerância de chegada por waypoint
   (0,1 m) no corredor (x=27,85) para passar a 0,025 m de cada
   lado sem tocar no canto. Um jogador com joystick contorna o
   canto à vista; a sonda, com direção fixa, não.

## Percurso testado (sonda, 34 waypoints — TODOS OK)

Corpo de prova com a cápsula EXATA do Nino (r=0,325 h=2,21),
SPEED 5,0, GRAVITY 20,0, floor_snap 0,1 / 45° (valores de
`nino.gd`), `move_and_slide`, sem saltos. Ida e volta, 28 s.

| # | Waypoint | Resultado |
|---|----------|-----------|
| 1 | Ilha leste (9,0; 0,0) | OK 1,7 s |
| 2 | Rampa ilha (10,03; 0,0) | OK 0,3 s |
| 3 | Ponte meio (15,5; 2,7; 0,0) | OK 1,3 s |
| 4 | Rampa setor (20,97; 0,0) | OK 1,1 s |
| 5 | Costa setor (22,5; 0,0) | OK 0,3 s |
| 6 | Sudeste da rampa (26,6; 2,6) | OK 1,2 s |
| 7 | Sul da rampa (25,3; 2,8) | OK 0,1 s |
| 8 | Rampa planalto (25,3; 0,825) | OK 0,3 s |
| 9 | Patamar (25,3; -1,125) | OK 0,5 s |
| 10 | Oeste do planalto (22,5; -1,5) | OK 0,5 s |
| 11 | Topo planalto (21,0; -3,0) | OK 0,4 s |
| 12 | Oeste do planalto (volta) | OK 0,2 s |
| 13 | Patamar (descida) | OK 0,6 s |
| 14 | Rampa (descida) | OK 0,3 s |
| 15 | Sul da rampa (descida) | OK 0,4 s |
| 16 | Brecha oeste (28,0; 2,5) | OK 0,4 s |
| 17 | Corredor ruínas (28,0; 0,5) | OK 0,4 s |
| 18 | Sul do arco (29,0; 0,5) | OK 0,1 s |
| 19 | Arco (29,0; -0,5) | OK 0,2 s |
| 20 | Corredor da porta (29,0; -1,2) | OK 0,1 s |
| 21 | Porta da caverna (29,0; -2,0) | OK 0,2 s |
| 22 | Interior (baú) (29,0; -7,0) | OK 1,0 s |
| 23–34 | Volta (porta, corredor, arco, sul do arco, corredor, brecha, sul da rampa, costa, rampa setor, ponte, rampa ilha, spawn) | TODOS OK (0,1–2,0 s) |

Demonstração do clamp (Nino real, `move_right` a partir de
(8,1,0)): sobe a rampa (t=2,0: (9,9; 1,83)), entra no tabuleiro
(t=2,5: (11,78; 2,70)) e para a **x=12,50** (t=3,0–6,0). Sem a
mudança do `ISLAND_LIMIT`, o Nino não atravessa a ponte.

## Câmara / luz

- **A câmara do jogo esconde o Nino dentro da caverna**: a câmara
  isométrica (Nino + (10; 14,14; 10)) fica por cima do teto da
  caverna (lajes até y≈4,9 com afloramentos) e o teto tapa o Nino.
  Só registado, como pedido — não foi alterado. Proposta: desvanecer
  o teto quando o Nino está dentro (como o `_update_roof_fade` do
  abrigo em `main.gd`), ou baixar a câmara. Decisão do Marcelo.
- Luz/ambiente: o setor usa o Sol e o WorldEnvironment do jogo
  (dia/noite). As 2 OmniLights da caverna (sem sombra) continuam.
  Interior escuro com poças de luz quente, como na Etapa 4.
- HUD: sem alterações.

## Desempenho (VM — não é o telemóvel)

Medido com `sonda_etapa4.gd` sob Xvfb, opengl3, câmara de vista
geral (31,30,17) size 30, 60 + 30 frames:

- **Cena combinada: draw calls 823–827 (último 827), objetos
  939–943, primitivas 627 764–628 316.**
- Para referência (VM, câmaras diferentes — não é comparação
  direta): ilha sozinha 569 / 677 984; Expansão 149 / 40 708;
  Ruínas após fusão 203; Caverna (vista geral, PSSM 4) 222.
- A pílula de FPS nas capturas mostra 7–8 FPS — é o llvmpipe
  (renderização por software) da VM, não o S24.

## Capturas (Xvfb, opengl3, 1280×720)

- `~/workspace/godot/ilha-de-aurora-lab-exploracao.png`
  (854 653 bytes, MD5 `ad4e677c9f95ce1e17dd20542108a213`) — vista geral,
  câmara (31,30,17) size 30. Ilha + setor ligados pela ponte, água
  contínua, sem rosa/magenta. O teto cinzento da caverna lê-se como
  uma grande laje cinzenta sobre o planalto.
- `~/workspace/godot/ilha-de-aurora-lab-exploracao-ponte.png`
  (915 322 bytes, MD5 `a1cee4007f80cee36b23ea59d75762ed`) — ponte,
  câmara (25,9,9) size 8. Tabuleiro nivelado, tábuas e rampa do
  setor visíveis. Uma mancha branca em cunha na água junto à costa
  leste da ilha — provavelmente a espuma a ler muito branca no
  llvmpipe da VM; a confirmar no S24 (a espuma já foi corrigida
  uma vez por ler como neve/gelo).
- `~/workspace/godot/ilha-de-aurora-lab-exploracao-caverna.png`
  (821 527 bytes, MD5 `708eab4d7dcbf003fca4e6e4caf4fd51`) — entrada
  da caverna, câmara (36,8,5) size 9 (equivalente à da Etapa 4).
  Arco das ruínas em primeiro plano, porta da caverna (vão escuro
  1,0×2,5 m) na face sul do planalto, sob o teto cinzento.

## Ficheiros

Criados (lab, texto):

- `laboratorio_visual/ilha/Exploracao.tscn` (505 bytes)
- `laboratorio_visual/ilha/exploracao.gd` (10 523 bytes)
- `laboratorio_visual/ferramentas/sonda_terreno_etapa5.gd` (1 977)
- `laboratorio_visual/ferramentas/motor_sonda_etapa5.gd` (10 420)
- `laboratorio_visual/ferramentas/sonda_etapa5.gd` (2 114)
- `laboratorio_visual/ferramentas/diag_ponte.gd` (1 467)
- `laboratorio_visual/ferramentas/diag_ponte2.gd` (1 988)
- `laboratorio_visual/ferramentas/diag_meshlib.gd` (974)
- `laboratorio_visual/ferramentas/dump_rotulos.gd` (800)
- `laboratorio_visual/ferramentas/diag_sul.gd` (2 198)
- `laboratorio_visual/ferramentas/diag_deslize.gd` (2 286)
- `laboratorio_visual/referencias/ExploracaoEtapa5.md` (esta nota)

Alterados (lab):

- `laboratorio_visual/ilha/ruinas.gd` (27 494 bytes): porta da
  caverna 2,0→2,5 m; rampa do planalto substituída + patamar;
  fogueira (1,5; 3,0)→(1,5; 3,5) e rótulo movido.
- `laboratorio_visual/ilha/caverna.gd` (19 660 bytes): paredes e
  teto 3,0→3,5 m (2,5 m livres); estalactites a 3,2; afloramentos
  +0,5; colisores e oclusor atualizados; laje do chão
  6,0→6,5 m (z -8,5..-2,0).

Nada fora de `laboratorio_visual/` foi alterado. `project.godot`
intocado (`run/main_scene` continua `res://scenes/main.tscn`).
Sem ZIP. Sem push (o pai verifica, empurra e entrega).

## Auditoria

- `Exploracao.tscn`, `Ruinas.tscn`, `Caverna.tscn` e `scenes/main.tscn`:
  120 frames cada, headless, **0 SCRIPT ERROR, 0 ERROR** (só o ruído
  ALSA da VM e os 3 avisos `specular` pré-existentes de
  `scenes/nino.tscn:8`, fora do âmbito).
- Sonda de rota: 34/34 waypoints OK, 0 erros no log.
- MD5s de produção no início e no fim (iguais):
  `main.tscn bdfcac88…`, `main.gd 5e7cd409…`,
  `mesh_library.res deadbc65…`, `water.gdshader cca0f387…`,
  `nino.gd 813f460d…`.
- `ruinas.gd`/`caverna.gd` re-verificados após as correções
  (fusão: rocha 34 + madeira 3 = 37 blocos fundidos; colisores 27).

## Como correr no S24

1. No Godot 4.7.2 (editor): `git pull` da `main` (ou atualizar a
   cópia) e esperar pela reimportação completa; confirmar o
   renderer Mobile.
2. Abrir `laboratorio_visual/ilha/Exploracao.tscn`.
3. **Run Current Scene** (F6) — não mudar `run/main_scene`.
4. Controlos: os do jogo — joystick virtual (canto inferior
   esquerdo) para andar; botões de ação no arco. O Nino acorda
   na praia (spawn (0,1,0)); andar para leste (direita) até à
   ponte, atravessar, subir a rampa do planalto, descer, entrar
   pelas ruínas (brecha oeste), passar o arco e entrar na caverna.
5. **Atenção: sem a mudança do `ISLAND_LIMIT`, o Nino para a
   x=12,5 no tabuleiro e não chega ao setor.** A cena carrega e
   corre, mas a exploração a pé só funciona depois dessa linha.
6. Registar: FPS após 30 s, estabilidade, artefactos, se a
   espuma lê branca demais, se o teto da caverna tapa o Nino,
   e fotos/vídeo curto.

## Riscos / limitações

- O clamp é o único bloqueio que falta para jogar: sem ele, o
  setor só se vê (câmara fixa / editor), não se explora a pé.
- A câmara do jogo tapa o Nino dentro da caverna (ver acima).
- O teto cinzento da caverna é uma laje grande e lisa sobre o
  planalto — lê-se bem de cima, mas é o elemento mais "pesado"
  do setor; uma futura passagem de detalhe (afloramentos,
  vegetação no teto) fica para depois da validação.
- O topo do planalto só é transitável fora da pegada do teto
  da caverna; a parte sobre a caverna não se pode pisar a pé
  (a cabeça do Nino bate no teto).
- A água/espuma no llvmpipe lê muito branca/ciano (VM); o aspeto
  real decide-se no S24 (a água de produção não foi alterada).
- A sonda usa direção fixa (`seek`); um jogador contorna cantos
  à vista. Os encravamentos medidos são da sonda, não do jogo —
  exceto o vão do chão da caverna e a fogueira na brecha, que
  eram defeitos reais e foram corrigidos.
- As cenas autónomas `Ruinas.tscn`/`Caverna.tscn` mudaram com as
  correções da Etapa 5 (porta, teto, rampa, fogueira, chão) —
  re-verificadas, mas a validação no S24 das Etapas 3–4 deve
  usar a versão nova.

## Próximo passo

Decisão do Marcelo: **aprovar a mudança de uma linha em
`scripts/nino.gd` — `ISLAND_LIMIT` 12,5 → 40,0** — para o Nino
poder sair da ilha e atravessar a ponte. Depois disso, validação
no S24 da Etapa 5 (percurso completo a pé, FPS, câmara dentro da
caverna, espuma) em conjunto com a validação pendente dos Itens
2–8 e das Etapas 1–4. Itens 9, 10 e 11 continuam em pausa; a água
refinada continua por adotar.

## Tarefa 5D — Libertar a travessia só na exploração (2026-12-10)

**Decisão aprovada pelo Marcelo, implementada com um ajuste de segurança:** em vez de `ISLAND_LIMIT` 12,5 → 40,0 em todos os lados (o que deixaria o Nino cair no vazio a leste e a norte do setor), a travessia foi libertada **só no eixo leste e só na cena de exploração**.

### A mudança (produção, 1 ficheiro)

`scripts/nino.gd` (único ficheiro de produção alterado nesta tarefa):

- Linha 44: `const ISLAND_LIMIT := 12.5` → `@export var island_limit := 12.5` + `@export var island_limit_east := -1.0` (-1,0 = usa `island_limit`).
- Linhas 374–375 (agora 378–381): o clamp usa `island_limit` em oeste/sul/norte e `island_limit_east` no leste.
- MD5: `813f460dc2d3e482fdd0455959272783` → `e760008061924fb81a08d531110dccfb`.
- Mais nada no ficheiro mudou; `main.tscn` não define as propriedades (o default 12,5 aplica-se) e `main.gd` não as toca.

### Porquê 35,0 e não 40,0 no leste

- A terra do setor acaba a x=35,5 (célula local x=9, centro global 35); a cápsula do Nino tem r=0,325. A 35,0 ele fica com o pé todo sobre a terra; a 40,0 andava para fora da grelha e caía no vazio — as bases da maquete (`BaseIlha`, `BaseSetor`) são só `MeshInstance3D`, sem colisão.
- O muro da água pára-o antes do clamp em oeste/sul (a ~11,68); o clamp é o travão de segurança.

### Segurança contra quedas (só no laboratório)

- **GuardaNorte invisível** (`exploracao.gd`, `StaticBody3D` sem malha, x 16..36, z=-8,75, y 0..4,5): o setor não tem água a norte — a terra acaba a z=-8,5 e depois é vazio. A ilha precisa de z até -12,5, por isso um clamp não resolve. A guarda fecha a borda norte do setor.
- Oeste/sul/norte da ilha mantêm 12,5; sul do setor é fechado pelo muro da água (z=7); oeste do setor, pelo canal.
- `exploracao.gd` define `island_limit_east = 35.0` **só na instância do Nino da exploração** (`Ilha/Nino`), em `_ready()`.

### Provas (Nino real, sonda `laboratorio_visual/ferramentas/sonda_5d.gd`, VM)

| Teste | Resultado |
|---|---|
| main: `island_limit` / `island_limit_east` | 12,5 / -1,0 (defaults) |
| main: leste, praia sul (z=5) | pára a x=9,67 — muro da água (célula (10,5), face a x=10,0), ≤12,5, no chão |
| exploração: `island_limit` / `island_limit_east` | 12,5 / 35,0 (só nesta instância) |
| exploração: leste, costa sul do setor (z=5,5) | pára a **x=35,00 exatos (clamp)**, no chão |
| exploração: norte, topo do planalto | pára a **z=-8,17 (guarda)**, no chão, y≈2,0 |
| exploração: oeste, faixa z=-5 | pára a x=-7,09 — Pedra5 (-8,-5), adereço pré-existente, ≥-12,5, no chão |
| exploração: sul, faixa x=3 | pára a z=10,67 — muro da água (célula (3,11), face a z=11,0), ≤12,5, no chão |

Nenhuma queda em nenhum teste (o Nino ficou sempre no chão). As três paragens a oeste/sul/leste na ilha são o muro da água e adereços pré-existentes, não o clamp — o comportamento da ilha principal é idêntico ao de antes.

### Rota completa (sonda `sonda_etapa5.gd`, VM)

- **34/34 waypoints OK**, ida e volta (spawn → ponte → rampa → planalto → ruínas → caverna → spawn).
- Demonstração do clamp do Nino real (agora a partir da costa sul do setor): **x máx 35,00 (limite leste 35,0)**. Nota: a via z=0, usada na Etapa 5, já não serve para a demonstração — o Nino bate no LADO da rampa do planalto a x≈24,4 (geometria pré-existente da Etapa 3); a rota contorna-a pela brecha oeste.

### Desempenho (VM, Xvfb/opengl3, câmara 31,30,17 size 30)

- Cena combinada: **draw calls 823–827 (último 827)**, objetos 939–943, primitivas 627764–628316 — **idêntico à Etapa 5**. A guarda norte tem 0 draw calls (só colisão, sem malha).

### Como rodar no S24 (atualizado)

Os passos da Etapa 5 mantêm-se (pull da `main`, Godot 4.7.2, reimportação, abrir `laboratorio_visual/ilha/Exploracao.tscn`, **Run Current Scene (F6)**), mas o ponto 5 está resolvido: **o Nino já atravessa a ponte e explora o setor a pé** — não é preciso mais nenhuma mudança. Registar FPS após 30 s, estabilidade, artefactos, espuma, e se o Nino se vê bem dentro da caverna com o teto desvanecido (Tarefa 5E, ver abaixo).

### Riscos / limitações (5D)

- O limite leste 35,0 é um clamp invisível: a 35,0 o Nino pára sem parede visível (a borda da grelha). É o comportamento pretendido nesta cena de laboratório.
- A demonstração do clamp no motor da sonda mudou de via (costa sul do setor); a rota completa não mudou.

## Tarefa 5E — Desvanecer o teto da caverna (resolvido)

**Problema:** a câmara isométrica do jogo fica por cima do teto da caverna e tapava o Nino lá dentro.

**Solução (só laboratório, produção intacta):**
- `caverna.gd`: o teto (2 lajes + 5 afloramentos + 4 estalactites) saiu da casca fundida para a sua própria malha, `CavernaTeto`, com material próprio transparente (`TRANSPARENCY_ALPHA`). As estalactites desvanecem com o teto (penduram-se dele — senão ficavam a flutuar no ar); as estalagmites ficam na casca (estão no chão). O resto da casca (paredes, estalagmites, baú) continua numa só malha opaca e nunca desvanece.
- `exploracao.gd`: `_update_teto_caverna(delta)`, a cada quadro — mesma ideia do `_update_roof_fade` do telhado do abrigo em `main.gd` (lida, não editada): quando o Nino está dentro da pegada da caverna, o alfa do material do teto anima para 0,10; fora, volta a 1,0. Transição suave a 3,0/s (~0,3 s); o alfa só se escreve quando ainda não chegou ao alvo.
- **Histerese:** retângulo de ENTRAR (x 24..34, z -8..-2) mais pequeno que o de SAIR (x 23..35, z -9..-1); em y, entrar <1,6 e sair >2,6 — o salto dentro da caverna leva os pés a y≈2,41 e não restaura o teto a meio do salto. Andar na borda da porta não cintila (sonda: 0 inversões de direção em 120 quadros).
- O colisor do teto continua sólido e a sombra do teto continua: o interior mantém-se escuro com as poças de luz quente das 2 OmniLights. Observado na captura: com o teto desvanecido o interior fica mais claro (o sol chega ao chão), o que ajuda a ver o Nino — efeito registado, não é um defeito.

**Testes (sonda `sonda_5e.gd`, Nino real, VM): 19/19 OK** — fora: alfa 1,0; dentro: 0,10; histerese nos dois sentidos (z=-1,5 dá 0,10 vindo de dentro e 1,0 vindo de fora); salto dentro da caverna sem restaurar o teto (alfa máx. 0,100); borda sem cintilação; casca/chão/tochas/cristais nunca afetados. Dois achados da sonda, honestos: (1) em headless os process frames correm mais depressa que a física — a espera do acordar tem de ser em physics frames; (2) o salto dentro da caverna é limitado pelo teto (pés máx. y=1,29 — cabeça a 3,50, o fundo do teto; o Nino tem 2,21 m e o teto está a 2,5 m do chão).

**Desempenho (VM, Xvfb/opengl3, mesma câmara da Etapa 5):** cena combinada **829 draw calls**, 945 objetos, 628.328 primitivas — contra 823–827 na Etapa 5 (**+2 a +6 draw calls**, o custo da malha do teto separada).

**Captura:** `ilha-de-aurora-lab-exploracao-caverna-nino.png` — Nino visível dentro da caverna, teto desvanecido, cristais, chamas e baú visíveis, HUD intacto.
