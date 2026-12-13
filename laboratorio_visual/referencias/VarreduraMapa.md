# Varredura do mapa — Ilha de Aurora

**Data:** 2026-12-12 · **Head remoto antes da varredura:** `4dbbe9ccd68b260cfd81f09a03b69730720e80e8`
**Âmbito:** produção (`res://scenes/main.tscn` + runtime): ilha 72×72, setor
ruínas/caverna/ponte (+46 X), 94 nós de recurso (incl. 14 palmeiras/rochas da
praia), vegetação MultiMesh, livro/braseiros/barreira, HUD. Protótipos do
laboratório (casa modular, mobília, desmontagem) **fora** — não estão em produção.
**Sondas:** `auditar_intersecoes.gd` (pares visuais, reexecutada),
`auditar_varredura_mapa.gd` (nova: flutuantes/afundados, água, colisores,
alcance dos nós, âncoras, coplanares, materiais, luzes, limite leste),
`auditar_varredura_capturas.gd` (capturas) e
`auditar_varredura_saveload.gd` (alfa do teto + save/load headless).
**Só auditoria — nenhum ficheiro de produção foi tocado.**

## 1. Resumo por classe

| Classe | Resultado |
|---|---|
| Pares visuais (tol. 0,03 m) | **25** (eram 20 em 2026-12-11); **ilha principal 0**; 5 novos no setor (braseiros + halo) |
| Visuais fora do próprio colisor (>0,05 m) | **0** |
| Flutuantes (base >1,25 m) / afundados (base <0,45 m) | **0 / 0** (236 grupos) |
| Grupos sobre água/espuma | 3 instâncias de vegetação na costa do setor + 1 artefacto (casca da caverna) |
| Colisores sem visual (paredes invisíveis) | **0** (155 colisores) |
| Visuais grandes sem colisor | 5 arbustos atravessáveis + 2 artefactos (malhas fundidas) |
| Nós de recurso sobre água / inalcançáveis | **0 / 0** (94 nós, anel de 12 pontos a 1,2 m) |
| Nós perto de spawn/destroços/porta/corredor da ponte | **0** |
| Superfícies coplanares (z-fighting) | **0** pares |
| Materiais em falta / magenta | **0 / 0** |
| Luzes | 6 (1 direcional com sombra; 2.ª direcional é da vista da Mochila, mundo próprio) |
| Rota spawn→caverna | **34/34 waypoints**, limite leste x máx. **55,00** |
| Teto da caverna | alfa **0,10 dentro / 1,0 fora** |
| Save/load | roundtrip da posição exato (5,1,8); save de teste removido |
| Headless 120 frames | **0 SCRIPT ERROR** |
| Draw calls (dia, spawn, Xvfb/llvmpipe) | 370 — não é FPS do S24 |

## 2. Achados reais (severidade baixa; nenhum bloqueante)

### V1 — Vegetação/escombro dentro do AABB dos braseiros (4 pares novos)
`CorpoTocha` (47,7; 0,7) e (50,3; 0,7) sobrepõe `Escombro_MM_0#4`
(0,386×0,491×0,720), `Escombro_MM_1#1` (0,518×0,476×0,449),
`FlorInvasora_MM_0#0` (0,187×0,554×0,187) e `FlorInvasora_MM_0#2`
(0,399×0,562×0,599). Na captura `varredura-braseiros-vegetacao.png` lê-se
como flores/escombro na base dos braseiros — crescimento natural, sem objeto
a atravessar outro de forma visível. **Correção proposta (opcional):**
distância mínima de 0,6 m à volta dos braseiros na geração da vegetação do
setor, ou deixar como está. Esforço: pequeno (só geração do setor).

### V2 — 3 instâncias de vegetação sobre a espuma da costa do setor
`Grama_MM_0#3` (38,98; 0,07), `Grama_MM_0#4` (38,96; 1,89) e
`Flor_MM_0#5` (39,00; 3,74) têm o centro sobre célula de espuma (item 3),
base a y≈1,0 — tufos/flor na linha de água da costa oeste do setor.
Na captura `varredura-vegetacao-espuma.png` mal se distinguem da margem.
**Correção proposta (opcional):** exigir célula de terra na geração da
vegetação do setor (como já se faz na ilha) ou deslocar +0,5 m em x.
Esforço: pequeno.

### V3 — 5 arbustos grandes atravessáveis (sem colisor)
`Arbusto_MM_0#1/#2/#4`, `ArbustoInvasor_MM_0#0/#1` (1,2–1,6 m de pegada,
2,2 m de altura) não têm colisão — o Nino atravessa-os. É o comportamento
geral da vegetação decorativa (só nós de recurso e estruturas colidem);
registado para decisão: se o Marcelo quiser arbustos sólidos, é adicionar
colisores às instâncias MultiMesh de arbusto. Esforço: médio.

## 3. Falsos positivos / natural / intencional

- **20 pares antigos do setor** (2026-12-11, R2): crescimento natural,
  mesmas posições — decisão registada de deixar como está mantém-se.
- **CapaSuperior/HaloLuz** (0,821×0,132×0,971): o halo luminoso envolve o
  livro de propósito.
- **Cápsula do Nino**: 2 "choques" nas rampas da ponte = artefacto de AABB
  conhecido (rota real 34/34); 1 na porta da caverna = **barreira de luz**
  do puzzle, intencional até resolver Sol→Lua→Estrela.
- **Balanço dos nós**: bases a 1,12–1,16 m são a animação de balanço dos
  nós de recurso, não flutuação; copas MultiMesh assentam nos troncos.
- **CavernaCasca/RuinasFusaoRocha** "sem colisor"/"sobre água": teste por
  ponto central de malhas fundidas grandes — os colisores por caixa existem
  (0 paredes invisíveis, rota completa).
- **2.ª DirectionalLight3D**: vista 3D da Mochila (`own_world_3d=true`),
  não ilumina o mundo do jogo.

## 4. Capturas

Em `~/workspace/godot/` (1280×720, Xvfb; ~8 FPS é llvmpipe da VM):

| Ficheiro | MD5 | O que mostra |
|---|---|---|
| `ilha-de-aurora-varredura-geral-spawn.png` | `2b8a44e4…` | Vista do jogo no spawn |
| `ilha-de-aurora-varredura-braseiros-vegetacao.png` | `4a544dac…` | V1: braseiros com flores/escombro na base |
| `ilha-de-aurora-varredura-vegetacao-espuma.png` | `993728bc…` | V2: costa oeste do setor |
| `ilha-de-aurora-varredura-praia-palmeiras.png` | `424266d0…` | Praia sul: palmeiras/rochas novas, sem sobreposições |
| `ilha-de-aurora-varredura-livro-halo.png` | `13a7a297…` | Livro da Luz + halo intencional |
| `ilha-de-aurora-varredura-topo-mapa.png` | `a823ce8a…` | Vista de cima ilha + ponte + setor |

## 5. Produção intocada

MD5s: `scenes/main.tscn` e800c0f6…, `scripts/resources.gd` ea28769b…,
`scripts/livro_templo.gd` 13447eba…, `mesh_library.res` d305673d…,
`project.godot` 1eb0ff4f…. Só foram criadas 3 sondas e esta nota
(pasta do laboratório). ZIP não reconstruído.

## 6. Próximo passo

Aprovação das correções opcionais V1/V2 (e decisão V3). Sem aprovação,
nada muda — nenhum achado é bloqueante nem visível ao zoom de jogo.

## 7. Correções V1/V2 aplicadas (2026-12-12, aprovação do Marcelo)

V3 (arbustos sólidos) **não** foi feito — decisão de desenho pendente.

- **V1** (`laboratorio_visual/ilha/ruinas.gd`, geração da vegetação
  invasora — é código de produção via setor integrado): as 4
  instâncias que sobrepunham os braseiros foram relocalizadas para
  sítios livres, a >0,6 m de qualquer braseiro: escombro
  (4,8; 0,8)→(-1,8; 4,6) e (2,0; 1,0)→(-1,1; 3,3); flor
  (1,2; 1,2)→(5,2; 1,4) (1,14 m do centro da Lua, AABB livre) e
  (4,6; 0,6)→(-1,9; 2,2). Coordenadas locais do setor.
- **V2** (`laboratorio_visual/ilha/expansao_ilha.gd`): novo
  `_x_terra()` limita o centro das instâncias (grama, arbusto,
  flor, pedra) a x>=-6,9 local — a célula de terra mais a oeste
  (x=-7) ocupa [-7, -6) e o jitter punha centros sobre a espuma
  (x=-8). Sem mexer no RNG; só a costa oeste é afetada.
  `Grama_MM_0#3/#4` e `Flor_MM_0#5` ficaram com centro global
  x=39,10, item de terra (5).

**Auditoria depois:** sonda nova
`auditar_correcoes_varredura.gd` (Xvfb) 0 erros — 0 sobreposições
com os 3 CorpoTocha, 0 instâncias do setor sobre água/espuma.
Interseções: **25 → 20 pares** (saíram os 4 pares CorpoTocha e o
par escombro×flor entre os próprios ofensores; nenhum par novo;
ilha principal continua 0; restam crescimento natural do setor +
halo intencional). Rota do setor **34/34 waypoints**, limite leste
55,00. Puzzle do Livro da Luz (`auditar_livro_producao.gd`):
erros=0, Sol→Lua→Estrela dissolve a barreira. Headless 120
frames: 0 SCRIPT ERROR. Capturas depois (mesmo enquadramento da
varredura):
`ilha-de-aurora-correcoes-braseiros.png` (MD5 `bbb5c007…`) e
`ilha-de-aurora-correcoes-costa.png` (MD5 `9688389f…`); draw calls
no spawn de dia 368 (Xvfb/llvmpipe, não é FPS do S24). ZIP não
reconstruído. Validação no S24 pendente.
