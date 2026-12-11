# Fase 5 — MultiMesh do item 5 nos adereços de PRODUÇÃO

Data: 2026-12-11 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main
Estado: **implementado e auditado em produção; validação no S24 pendente**

## 1. Inventário (antes da conversão)

Leitura de `scripts/main.gd` (`_build_props`) e dos scripts do setor,
confirmada em runtime pela auditoria:

- **Ilha principal — 22 MeshInstance3D** em `_build_props`: 7 pedras,
  6 troncos, 6 copas de arbusto, 3 tábuas de destroço. É toda a
  vegetação da ilha principal — não há tufos, flores nem árvores
  nela (a "floresta ao norte" são só tiles de grama escura do
  GridMap, como já registado na Fase 4).
- **Setor — já era MultiMesh desde a Fase 2** (`expansao_ilha.gd`,
  `ruinas.gd`): 22 MultiMeshInstance3D no total (13 na Expansão —
  9 com vento, 72 instâncias — + 8 nas Ruínas + 1 das estrelas
  à parte). Não se tocou em nenhum ficheiro do setor.
- **Ruínas/caverna**: os MeshInstance3D individuais que restam são
  estruturas (paredes, altar, baú, chão, teto da caverna) — não
  vegetação, fora do âmbito desta fase.

## 2. O que foi aplicado

Ficheiro de produção alterado: **`scripts/main.gd`** (único).

- `_build_props`: os 22 MeshInstance3D passam a **6
  MultiMeshInstance3D** — `Pedra_MM_0` (4, rocha clara),
  `Pedra_MM_1` (3, rocha escura), `Tronco_MM` (6), `Copa_MM_0`
  (5, verde escuro), `Copa_MM_1` (1, verde claro — Arbusto2),
  `Madeira_MM` (3). Total: **22 instâncias**, as mesmas posições,
  rotações, tamanhos, materiais e cores.
- `_add_prop` (visual + colisão) substituído por
  `_add_colisor_caixa` (**só colisão**): os **16 StaticBody3D**
  mantêm nomes, posições, rotações e formas de colisão originais
  (a forma do arbusto continua 0,75×1,4×0,75 a (0, 1,7, 0)).
- Novo ajudante `_multimesh_mm` (igual ao item 5 / setor):
  um MultiMesh por tipo+material, `use_colors = true`,
  `visible_instance_count = -1` (todos visíveis),
  `TRANSFORM_3D`. Novo `_cor_instancia_mm`: variação subtil por
  instância, **FastNoiseLite Perlin seed 61** (igual ao setor),
  tons da paleta — aplica-se nas pedras, troncos e tábuas
  (StandardMaterial multiplica o albedo); nas copas o shader de
  vento tem `usar_cor_vertice=false` (Fase 4) e ignora-a —
  registado no código para quando o shader a passar a usar.
- **Copas em 2 MultiMesh em vez de 1**: a copa clara (Arbusto2)
  mantém o seu próprio material de vento, para os parâmetros da
  Fase 4 (albedo por material, `usar_cor_vertice=false`) ficarem
  exatamente iguais — a poupança de 1 draw call não valia mudar
  o material auditado.
- **Malhas**: a copa usa a malha com o tamanho exato 0,75×0,6×0,75
  e escala 1, para o shader de vento (altura 0,6, base_y −0,3)
  ler o `VERTEX.y` exatamente como antes; pedras, troncos e
  tábuas usam caixa unitária 1×1×1 + escala não-uniforme por
  instância.
- **`props_ok` no `_ready` endurecido**: os corpos de colisão têm
  sempre 1 filho (a forma), por isso o teste antigo
  (`child_count > 0`) já não chegava — exige-se também os 6
  MultiMesh dos visuais, senão uma cena re-embutida com os corpos
  mas sem os visuais deixava os adereços invisíveis sem
  reconstruir. O ciclo de reconstrução liberta também os
  MultiMesh antigos (`PROP_MM_NAMES`).
- **Não tocado**: materiais, HUD, missões, layout da ilha,
  setor, `mesh_library.res`, `water.gdshader`, `project.godot`,
  `scenes/main.tscn`, `scripts/nino.gd`, estrelas (90).

### Achado — `Basis.scaled()` com escala não-uniforme (Godot 4.7.2)

A primeira versão usava `Basis(Vector3.UP, rot).scaled(esc)`, como
o setor (que só usa escala **uniforme**). A verificação dos
transforms sob Xvfb mostrou a distorção: `Basis(UP, 0.4).scaled(
(1.0, 0.7, 0.9))` dá `x=(0.921, 0, −0.350)` e `z=(0.389, 0, 0.829)`
— os fatores fora da diagonal ficam **trocados** (`x.z` usa 0.9,
`z.x` usa 1.0). Na prática: pedras rodadas até +2° e tábuas
rodadas até +36° e alargadas de 0,45 m para 0,95 m. A base
constrói-se agora à mão, coluna a coluna
(`Basis(rot.x*esc.x, rot.y*esc.y, rot.z*esc.z)` = rotação × escala,
sem misturar os eixos) — a sonda prova o round-trip exato. Com
escala uniforme o erro não existe, por isso o setor nunca o
apanhou. **Regra: nunca usar `Basis.scaled()` com escala
não-uniforme.**

## 3. Auditoria (antes da entrega)

Ferramentas: `laboratorio_visual/ferramentas/auditoria_fase5.gd`
(120 quadros headless + 30 de física) e
`laboratorio_visual/ferramentas/capturar_fase5.gd` (Xvfb) —
**erros=0, 0 ERROR / 0 SCRIPT ERROR** no log completo (stdout e
stderr), saída 0.

- Adereços: 16/16 corpos com 1 CollisionShape3D cada e 0
  MeshInstance3D filhos; 6/6 MultiMesh com `use_colors=true`,
  `visible_instance_count=-1`, `TRANSFORM_3D` e as contagens
  4/3/6/5/1/3 (total 22 instâncias).
- Transforms: **22/22 verificados sob Xvfb** (posição, rotação e
  escala exatas) e **22/22 cores por instância** dentro do
  intervalo esperado (0,9..1,05 — nunca pretas nem brancas).
- Vento ilha: 2/2 copas MultiMesh com shader de vento 0.7,
  altura 0.6, base_y −0.3, `usar_cor_vertice=false`, albedos
  (0.22, 0.52, 0.24) e (0.38, 0.68, 0.30) — iguais à Fase 4;
  pedras, troncos e tábuas StandardMaterial, sem vento.
- Colisão (sonda, corpo de prova r=0.25 h=1.7 como o Nino):
  Pedra1 — empurrado contra a pedra rodada, desliza e contorna
  sem nunca penetrar a caixa (z 2.0 → 6.07, x −7.5 → −8.39);
  Arbusto1 — para seco antes da face (z −10.5 → −8.13, face a
  −7.875 menos o raio 0.25). Nota: a primeira versão do teste
  media só o z final e marcava falso atravessamento na pedra
  rodada (o deslizamento é legítimo); a versão final mede a
  distância ao retângulo da caixa, com 0,05 de folga à pele da
  física — atravessar daria distância ~0.
- Vento setor: 9 MultiMesh com vento 0.7 (72 instâncias), 4 sem
  vento — igual à Fase 4, intocado.
- Estrelas intactas: `CicloDiaNoite/Estrelas`, 90 instâncias,
  invisível de dia.
- MeshLibrary intacta (6 itens; ARRAY_COLOR nos 4 do chão, nunca
  na água/espuma); ilha 5184 células / 2793 m²; setor a (46,0,0),
  ponte com tábuas e 5 colisores; `island_limit_east` 55.0.
- Missões passo 0 ("Chegar aos destroços do avião"); calor 100 de
  dia; calor noturno 98.88 → 88.88 em ~6 s; save/load repõe o Nino
  no spawn (0,1,0); 25/25 ícones em `ui/icons/`.
- Contagem de nós (árvore toda): MeshInstance3D 288 (eram 310:
  −22), MultiMeshInstance3D 28 (eram 22: +6), StaticBody3D 136
  (igual — os corpos ficaram).

### Limitação do headless (sonda)

Em `--headless` o RenderingServer fictício **descarta** os
`set_instance_transform`/`set_instance_color` e o
`get_instance_transform` devolve identidade e cor preta — provado
com o mesmo código isolado (headless: identidade; Xvfb/opengl3:
valores exatos). Por isso os transforms verificam-se em
`capturar_fase5.gd` (Xvfb) e **não** na auditoria headless. Isto
afeta só a leitura de volta em headless; a renderização real
(Xvfb e S24) usa o buffer correto.

### Rota do setor (sonda_etapa5) — NÃO 34/34, por causa pré-existente

A vegetação do setor não se moveu nesta fase (nenhum ficheiro do
setor alterado) e a sonda corre sobre a cena do laboratório
`Exploracao.tscn` (que instancia `main.tscn` como "Ilha").
Correu-se a sonda duas vezes, headless, com o comando do
cabeçalho dela: **0 OK, 26 BLOQUEADO, TEMPO ESGOTADO aos 16200
frames (270 s)**, saída 1 — em ambas as corridas a sonda congela
no mesmo ponto, `(3.399, 1.0, 0.0)`, a caminho do 1.º waypoint
("Ilha leste", (9, 1, 0)).

Causa identificada (não é da Fase 5): o nó de recurso **pedra
em (4, 1, 0)** (`scripts/resources.gd`, ficheiro intocado nesta
fase) tem uma caixa de colisão 0,55×0,60×0,55 — face oeste a
x = 4,0 − 0,275 = 3,725. A sonda (raio 0,325) para a
3,725 − 0,325 = **3,400** — exatamente o 3,399 medido. A sonda
anda em direção fixa, sem contornar, por isso os 34 waypoints de rota
(mais a demonstração do clamp — 35 verificações no total; o
"34/34" da tarefa são os 34 waypoints) ficam todos bloqueados
atrás dessa pedra. A pedra está no corredor z=0 desde a
escala ×2,5 da Fase 1 (ilha 60×60); a rota foi desenhada na
Etapa 5 para o layout anterior. **Nada disto depende da Fase 5**:
só `scripts/main.gd` mudou entre os ficheiros de produção, os
16 corpos dos adereços mantêm as posições antigas (o mais
próximo do ponto de bloqueio é a Pedra3, a (5, 10), e o Arbusto2,
a (10, 2.5)), e os MultiMesh não têm colisão. Não se mexeu na
pedra nem na rota — isso é decisão fora desta fase (mover o nó
de recurso ou desviar a rota é trabalho à parte, a propor ao
coordenador).

## 4. Capturas e draw calls (Xvfb, opengl3, 1280×720)

Mesmo enquadramento da Fase 4 (dia: iso size 20 sobre a praia;
close-up: iso size 6 sobre o Arbusto1). Linha de base medida hoje
com `capturar_fase4.gd` antes da conversão: dia 577 dc,
close-up 150 dc.

| Plano | Draw calls antes | Draw calls depois | Objetos antes → depois |
|---|---|---|---|
| Dia (iso size 20, praia) | **577** | **560** | 693 → 676 |
| Close-up Arbusto1 (iso size 6) | **150** | **154** | 266 → 270 |

- **Dia: −17 draw calls (−2,9%)** — os 22 nós passam a 6; o
  resto da cena não muda. Primitivas 271 940 → 272 180 (+0,1%,
  ruído do llvmpipe, como no item 5 — o MultiMesh poupa draw
  calls e CPU, não triângulos).
- **Close-up: +4 draw calls** — honestamente registado: cada
  MultiMesh cobre a ilha toda (a sua AABB está sempre visível),
  por isso no zoom os 6 MultiMesh desenham-se sempre, enquanto
  antes só os 2–3 adereços em enquadramento desenhavam. É o
  preço da agregação por tipo na ilha toda; no plano de jogo
  (dia) o saldo é positivo. Dividir por região (chunks) trocava
  este +4 por +6 no plano de dia — pior negócio, não feito.
- Movimento do vento no close-up (duas capturas com 40 quadros
  de intervalo, região central): diferença média absoluta
  **4.71/255**, máxima **109.33/255** — igual à Fase 4
  (4.63/112.67) e à linha de base de hoje (4.47/104.33): as
  margens da copa movem-se, a base fica presa. O relógio avançou
  08:59 → 09:31 entre as duas capturas (a VM corre a ~7 FPS),
  por isso uma pequena parte da diferença pode vir da luz da
  manhã, como na Fase 4.
- Diferença de píxeis antes/depois (mesmo enquadramento, sem a
  pílula de FPS): dia **0.31/255** de média, close-up
  **0.20/255** — a imagem é praticamente idêntica; o máximo
  (~114) está nas margens das copas (vento).
- Capturas:
  `ilha-de-aurora-producao-multimesh-dia.png`
  (MD5 `b5ab354b6fb59f1fa00c936a7cce4abe`),
  `ilha-de-aurora-producao-multimesh-closeup.png`
  (MD5 `2cae42b6fef1a706978c4499af49f201`).

## 5. Ficheiros

Alterado: `scripts/main.gd`.
Criados: `laboratorio_visual/ferramentas/auditoria_fase5.gd`,
`laboratorio_visual/ferramentas/capturar_fase5.gd`,
`laboratorio_visual/referencias/IntegracaoMultiMeshFase5.md` (esta nota).
Intocados: `mesh_library.res`, `shaders/water.gdshader`,
`project.godot`, `scenes/main.tscn`, `scripts/nino.gd`,
`laboratorio_visual/ilha/*`, `laboratorio_visual/shaders/vento_vegetacao.gdshader`.

MD5 finais dos 6 ficheiros de produção (só `main.gd` mudou):

| Ficheiro | MD5 | |
|---|---|---|
| `scenes/main.tscn` | `e800c0f66ce9a95c26b58742cc04a466` | igual à linha de base |
| `scripts/main.gd` | `7adffff39d345ce71f1b07083c9030e2` | era `d983353026dc3c2b325a464e4485512b` |
| `scripts/nino.gd` | `6d6eff667eb9762dcade4532809bcedb` | igual |
| `mesh_library.res` | `2ebe8ca6554a3b2a18676f7fe332f4a2` | igual |
| `shaders/water.gdshader` | `b0c0937ea73cee72aa5504d35f66fc9e` | igual |
| `project.godot` | `1eb0ff4f519ac70a91f958629592a74d` | igual |

## 6. Limitações e S24 pendente

- O vento é subtil (máx. ~0,04 m no topo a 0.7): lê-se no close-up
  e em vídeo, menos numa foto parada ao longe.
- A VM corre a ~7–8 FPS em llvmpipe; o `TIME` do shader avança com
  o tempo real, não com os quadros — no S24, confirmar que as
  pedras, tábuas e arbustos lêem iguais aos de antes e que o
  balanço não distrai.
- A variação de cor por instância (seed 61) não se aplica às
  copas (shader com `usar_cor_vertice=false`); aplica-se às
  pedras, troncos e tábuas (±5–8%, como no setor).
- O único ERROR no log das capturas é o ALSA pré-existente (VM sem
  placa de som), igual às fases anteriores.
