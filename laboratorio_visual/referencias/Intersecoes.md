# Auditoria de interseções — Ilha de Aurora

**Data:** 2026-12-11 · **Head remoto antes da auditoria:** `0e9df49d3b96afbcc3d7f5c23b6b171af40adc42`
**Âmbito:** cena de produção `res://scenes/main.tscn` + conteúdo construído em runtime (ilha 60×60, setor ruínas/caverna/ponte).
**Sonda:** `laboratorio_visual/ferramentas/auditar_intersecoes.gd` (runtime) +
`laboratorio_visual/ferramentas/auditar_intersecoes_capturas.gd` (capturas) +
verificação analítica independente das caixas fundidas (`/tmp/analise_caixas_fundidas.py`, não enviada).

## 1. Método

- A sonda carrega `main.tscn`, percorre a árvore e recolhe os AABBs globais de **481 entradas**:
  MeshInstance3D visuais, instâncias MultiMesh (uma entrada por instância), colisores BoxShape3D,
  células do GridMap e bases da maquete.
- **Tolerância de par visual: 0,03 m.** Visual fora do seu próprio colisor: **0,05 m.**
- Filtros aplicados (documentados no script): nós invisíveis saltados (a lua fica em (0,0,0) durante o dia);
  nuvens acima de y=5; caixas empilhadas do mesmo nó de recurso; vegetação miúda (tufo/flor)
  totalmente contida noutro AABB; instâncias escondidas a y=-100.
- Verificação analítica independente das **67 caixas fundidas** do setor (ruínas + caverna):
  AABBs com rotação Euler YXZ, tolerância 0,01 m.
- Nino: cápsula real (raio 0,25 × escala 1,3 = **0,325 m**; altura 1,7 × 1,3 = **2,21 m**; centro y=0,85)
  testada em 10 pontos da rota spawn → ponte → ruínas → caverna.
- **Corridas sob Xvfb sem `--headless`**: `MultiMesh.get_instance_transform()` devolve identidade
  em modo headless (mesmo sob Xvfb com `--headless`); sem `--headless` funciona.
  **0 SCRIPT ERROR** em todas as corridas. As únicas linhas `ERROR` são artefactos do ambiente
  (extensão Vulkan `VK_KHR_surface` ausente no Xvfb; ALSA sem dispositivo de áudio) — não são defeitos do jogo.
- Draw calls (dia, vista do spawn, Xvfb/llvmpipe — não é FPS de telemóvel): **347**.
- Capturas 1280×720 sob Xvfb (ver §5).

## 2. Interseções reais

### R1 — As 3 chamas das tochas da caverna entram 0,04 m nas paredes

| Tocha | Chama (global) | Parede | Sobreposição |
|---|---|---|---|
| Oeste | (44,15; 2,3; -4,0) — x -1,99..-1,71 | oeste x -2,45..-1,95 | **0,04 m em x** |
| Este | (53,85; 2,3; -5,5) — x 7,71..7,99 | este x 7,95..8,45 | **0,04 m em x** |
| Norte | (47,2; 2,3; -7,85) — z -7,99..-7,71 | norte z -8,45..-7,95 | **0,04 m em z** |

Causa: cada vara está a 0,04 m da parede e a chama tem 0,28 m de largura (meia-largura 0,14 m).
**Visível?** Na captura `ilha-de-aurora-intersecoes-tocha-caverna.png` a chama lê-se encostada à parede;
os 0,04 m (14% da largura da chama) não se distinguem ao zoom de jogo. Não há artefacto visível —
a chama apenas parece tocar na parede.
**Correção proposta:** afastar cada vara **0,05 m** da parede (coordenadas locais em
`laboratorio_visual/ilha/caverna.gd`: oeste x -1,85 → -1,80; este x 7,85 → 7,80; norte z -7,85 → -7,80),
ficando 0,01 m de margem. Alternativa: encolher a chama de 0,28 m para 0,20 m de largura.

### R2 — 21 pares de vegetação do setor (todos menores)

Todos na vegetação do setor (`expansao_ilha.gd` + `ruinas.gd`, seed 61, determinístico).
**Nenhum na ilha principal, nenhum na ponte, na caverna, nos blocos das ruínas ou nos nós de recurso.**
Coordenadas globais (x; y; z), sobreposição em metros:

| # | Par | Posição aprox. | Sobreposição (dx × dy × dz) |
|---|---|---|---|
| 1 | Grama_MM_0#4 / Arbusto_MM_1#0 | (39,0; 1,3; 1,9) | 0,255 × 0,552 × 0,255 |
| 2 | Grama_MM_0#13 / Arbusto_MM_0#1 | (42,5; 1,3; 0,0) | 0,205 × 0,561 × 0,077 |
| 3 | Grama_MM_0#14 / Flor_MM_1#2 | (42,6; 1,3; 1,9) | 0,090 × 0,460 × 0,182 |
| 4 | Arbusto_MM_0#1 / Pedra_MM_1#8 | (43,5; 1,6; -0,5) | 0,221 × 0,440 × 0,440 |
| 5 | Arbusto_MM_0#3 / Flor_MM_1#0 | (41,0; 1,5; 0,5) | 0,646 × 0,704 × 0,272 |
| 6 | Arbusto_MM_0#4 / Grama_MM_1#17 | (55,1; 1,6; 0,0) | 0,209 × 0,549 × 0,209 |
| 7 | Flor_MM_0#1 / Arbusto_MM_1#1 | (42,3; 1,5; 3,9) | 0,759 × 0,751 × 0,808 |
| 8 | Flor_MM_0#4 / Pedra_MM_1#7 | (54,8; 1,3; 2,8) | 0,656 × 0,645 × 0,300 |
| 9 | Arbusto_MM_1#2 / Flor_MM_1#5 | (53,5; 1,5; 4,2) | 0,081 × 0,629 × 0,185 |
| 10 | Flor_MM_1#4 / Pedra_MM_1#6 | (40,3; 1,3; 4,9) | 0,686 × 0,679 × 0,567 |
| 11 | Pedra_MM_1#3 / DemoFlores#0 | (40,0; 1,3; 6,2) | 0,540 × 0,625 × 0,540 |
| 12 | Escombro_MM_0#1 / TufoInvasor_MM_0#1 | (47,5; 1,2; 3,9) | 0,105 × 0,402 × 0,182 |
| 13 | Escombro_MM_0#1 / ArbustoInvasor_MM_1#1 | (47,9; 1,6; 3,9) | 0,315 × 0,413 × 0,739 |
| 14 | Escombro_MM_0#1 / FlorInvasora_MM_1#1 | (47,0; 1,4; 3,4) | 0,248 × 0,413 × 0,339 |
| 15 | Escombro_MM_0#4 / FlorInvasora_MM_0#2 | (50,8; 1,2; 0,8) | 0,665 × 0,491 × 0,679 |
| 16 | Escombro_MM_0#5 / FlorInvasora_MM_1#0 | (51,8; 1,3; 2,2) | 0,431 × 0,392 × 0,611 |
| 17 | ArbustoInvasor_MM_0#0 / Escombro_MM_1#0 | (46,4; 1,6; 2,8) | 0,498 × 0,332 × 0,412 |
| 18 | ArbustoInvasor_MM_0#0 / FlorInvasora_MM_1#1 | (46,7; 1,6; 3,1) | 0,420 × 0,755 × 0,420 |
| 19 | FlorInvasora_MM_0#1 / ArbustoInvasor_MM_1#1 | (48,5; 1,4; 3,2) | 0,475 × 0,717 × 0,375 |
| 20 | Escombro_MM_1#3 / ArbustoInvasor_MM_1#0 | (51,9; 1,5; 0,0) | 0,667 × 0,386 × 0,667 |
| 21 | TufoInvasor_MM_1#3 / FlorInvasora_MM_1#0 | (51,3; 1,3; 2,6) | 0,051 × 0,520 × 0,051 |

**Visível?** Nas capturas `ilha-de-aurora-intersecoes-setor-vegetacao.png` e
`ilha-de-aurora-intersecoes-flor-pedra.png` estes pares lêem-se como crescimento natural —
relva e flores na base de arbustos e pedras, flores a nascer entre escombros. Nenhum objeto
atravessa outro de forma a quebrar a leitura da cena. Única exceção parcial: **#11** — uma flor
da faixa de demonstração fica (quase) toda dentro da pedra `Pedra_MM_1#3`; na captura vêem-se
as 4 flores na areia e a pedra ao lado, e a flor escondida não se distingue porque a pedra é
uma caixa rodada (o seu AABB é maior que a malha real).
**Correção proposta:** corrigir só a #11 — mover a `DemoFlores#0` ~0,5 m para sul
(ou aceitar a regra de distância mínima abaixo, que a desloca na mesma).
Para os restantes 20 pares, **recomendação: deixar como está** — são crescimento natural e
uma regra de distância mínima aplicada retroativamente mudaria a distribuição de toda a
vegetação do setor. Se mesmo assim se quiser zerar a lista, aplicar na geração do setor
(`expansao_ilha.gd` e `ruinas.gd`) uma distância mínima de **0,4 m** entre uma nova planta/pedra
e as já colocadas (só vegetação/pedra, não estruturas).

## 3. Casos inofensivos descartados (e porquê)

- **28 pares analíticos das caixas fundidas** (ruínas + caverna): todos juntas do mesmo material —
  cantos de parede, colunas do arco embutidas 0,25 m na parede norte, degrau 0,10 m, ombreiras
  0,375 m, lintel na orla do teto, baú 0,05–0,15 m na parede norte, rampa 0,094 m no patamar,
  troncos da fogueira cruzados no centro. Invisíveis porque os blocos fundem-se numa só malha
  com o mesmo material. Exceção: as 3 chamas (R1).
- **BocaEscura** (2 pares analíticos): removida em runtime por `caverna.gd` (Etapa 4); não existe em jogo.
- **Troncos da fogueira vs chamas** (0,12 × 0,05 × 0,12): intencional — a chama assenta no tronco.
- **3 pares contidos** descartados pela sonda (tufo/flor totalmente dentro de pedra/arbusto).
- **0 visuais fora do seu colisor** (> 0,05 m): nenhum tronco afundado a mais, nenhuma pedra com
  colisor desajustado, nenhum adereço a flutuar fora da sua colisão.
- **Rampas da ponte — os 2 "choques" da cápsula do Nino são artefacto de AABB, não um defeito:**
  a sonda aproxima a cápsula por uma caixa de fundo plano (0,65 m de largura) e o colisor da rampa
  por uma caixa rodada a 30° cujo AABB sobe até y=2,674, quando a superfície real da rampa no
  x da cápsula está a y=1,85–2,04. A cápsula real é arredondada e o `move_and_slide` mantém-na
  tangente ao declive. Prova: a sonda de rota com o Nino real fez **34/34 waypoints** e a captura
  do S24 mostra-o na ponte sem afundar.
- **Pedras movidas (4,1,2) e (25,1,2):** 0 pares com o corredor ou outros nós — verificado;
  nenhuma pedra a z=0.
- **GridMap:** 2.793 células de terra / 2.391 de água+espuma / **0 órfãs / 0 espuma solitária**.
- **Bases da maquete:** BaseIlha -36,5..36,5 e BaseSetor 36,5..57,5 — encostam exatamente em x=36,5,
  sem sobreposição nem falha.
- **Ilha principal:** 0 pares visuais em todos os adereços (árvores, arbustos, pedras, tábuas,
  80 nós de recurso, 7 pedras, 6 arbustos, 3 tábuas da praia limpa). Spawn do Nino (0; 1,000052; 0) livre.
- Nuvens, instâncias escondidas a y=-100 e a lua em (0,0,0) durante o dia: filtrados — não são objetos de jogo.

## 4. O que NÃO foi feito

Nenhum ficheiro de produção foi tocado. MD5s verificados iguais aos registados antes da auditoria:
`scenes/main.tscn` e800c0f6…, `scripts/main.gd` 7adffff3…, `scripts/nino.gd` 6d6eff66…,
`mesh_library.res` d305673d…, `shaders/water.gdshader` b0c0937e…, `project.godot` 1eb0ff4f….
Só foram criados 2 scripts de auditoria e esta nota (pasta do laboratório).
O ZIP de entrega não foi refeito (adiado por instrução do Marcelo).

## 5. Capturas

Em `~/workspace/godot/` (1280×720, Xvfb; FPS da VM ~7–8 é llvmpipe, não FPS de telemóvel):

| Ficheiro | MD5 (12) | O que mostra |
|---|---|---|
| `ilha-de-aurora-intersecoes-geral.png` | 5b49747f0ccc… | Vista do jogo no spawn — praia limpa, sem sobreposições; Nino deitado (estado inicial de acordar) |
| `ilha-de-aurora-intersecoes-setor-vegetacao.png` | a8bc817cabc6… | Ruínas e vegetação do setor — arbusto+pedra e flor no arbusto |
| `ilha-de-aurora-intersecoes-flor-pedra.png` | 3d429a9695bb… | Faixa de demonstração na costa sul — flor #11 dentro da pedra |
| `ilha-de-aurora-intersecoes-tocha-caverna.png` | 60763876e275… | Interior da caverna com o teto desvanecido — chama oeste encostada à parede |
| `ilha-de-aurora-intersecoes-setor-topo.png` | a931bb65d8d2… | Vista de cima do setor — ponte, ruínas, teto da caverna, bases a encostar em x=36,5 |

## 6. Próximo passo

Aprovação das correções: **R1** (afastar as 3 varas das tochas 0,05 m) e **R2 #11** (mover a flor
de demonstração ~0,5 m para sul). Os restantes 20 pares de R2 ficam como estão, por decisão
registada acima. Depois da aprovação, aplicar, auditar de novo e enviar.

## 7. Correções aplicadas (2026-12-11, aprovadas pelo Marcelo)

### R1 — varas das tochas afastadas 0,05 m (`laboratorio_visual/ilha/caverna.gd`)
- Oeste x -1,85 → **-1,80**; este x 7,85 → **7,80**; norte z -7,85 → **-7,80**.
- Margem final: chama a 0,01 m da parede (meia-largura 0,14 m).
- Verificação analítica (`/tmp/analise_caixas_fundidas.py`, posições atualizadas):
  **28 → 25 pares**; zero pares `chama <-> parede` — só restam os intencionais
  (vara↔chama, troncos da fogueira cruzados, juntas das caixas fundidas).

### R2 #11 — flor de demonstração movida (`laboratorio_visual/ilha/expansao_ilha.gd`)
- Primeira tentativa (z 6,2 → 6,8) **não bastou**: a pedra rodada estende o seu AABB
  até z=7,04, por isso restavam 0,51 m de sobreposição em z; para sul só sairia
  a z>7,31, já sobre a água (célula z=7).
- Posição final: **local (-6,5; 1,0; 5,0), global (39,5; 1,0; 5,0)** — na areia da
  costa sul (célula z=5), fora do AABB da pedra (z máx. 5,27 < 5,54) e da flor
  Flor_MM_1#4 (x máx. 39,77 < 39,90). As outras 7 flores da faixa não mexeram.
- Verificação runtime (sonda `auditar_intersecoes.gd`, Xvfb): **21 → 20 pares** —
  só os 20 pares de crescimento natural, com as mesmas posições e sobreposições
  de antes; **#11 desapareceu**; ilha principal continua **0 pares**; 0 visuais
  fora do colisor; órfãs 0; cápsula do Nino 2/10 (artefacto conhecido das rampas).
- Capturas refeitas (1280×720, Xvfb; `auditar_intersecoes_capturas.gd` com a
  câmara da flor apontada à nova posição): flor-pedra MD5 `1da4a5e88c18…`,
  tocha-caverna MD5 `676293c3668b…`, geral MD5 `702a82fc80bb…`; draw calls dia 349.
  0 SCRIPT ERROR (só os artefactos ALSA/Vulkan do ambiente).
- MD5s dos 6 ficheiros de produção **idênticos** antes/depois (só os 2 scripts
  do laboratório mudaram, como esperado).
