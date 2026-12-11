# Ilha Grande 60×60 — protótipo de laboratório (referência: Minecraft Dungeons, dimensão)

## 1. O desenho

**Objetivo:** a ilha atual (terra 441 m², 25×25 m) cruza-se em ~5 s a 5 m/s — uma
praia, não uma missão. O Minecraft Dungeons não publica medidas oficiais em metros;
a referência usada é a **estrutura**: missões montadas por trechos ligados, caminho
principal com desvios, marcos fixos, travessia em minutos. A ilha 60×60 é o passo
escolhido pelo Marcelo: terra ~61×61 m, travessia reta ~12 s, com espaço para
zonas, desvios e marcos. Nota honesta: 60×60 continua longe de "1–2 minutos" de
travessia — isso exigiria ~300–600 m de caminho ou rotas sinuosas; é um passo,
não o destino final.

**Escala:** fator 2,5 sobre a ilha atual (raio 12 → 30). Tudo o resto escala junto,
para a ilha continuar a "ler-se" como a mesma ilha, maior.

| Parâmetro | Ilha atual (produção) | Ilha Grande (lab) |
|---|---|---|
| GridMap | 32×32, x/z −16..15 (1.024 células) | 72×72, x/z −36..35 (5.184 células) |
| Raio da terra (`_land_r`) | 12 | 30 |
| Terra (medida) | 441 m², bbox 25×25 m | ver §3 (medido pela sonda) |
| Areia | 265 m² | ver §3 |
| Base da maquete | 33,0×1,5×33,0 (0,5 de saliência) | 73,0×1,5×73,0 (0,5 de saliência) |
| Margem de água | ~2 células | ~5–6 células em todos os lados |
| Morro leste (MOUND) | (8,−3) (9,−3) (8,−2) (9,−2), y=1 | (20,−8) (21,−8) (20,−7) (21,−7), y=1 |
| Praia sul | z ≥ 5 | z ≥ 12 |
| Costa de destroços (oeste) | x ≤ −6 | x ≤ −15 |
| Floresta norte | z ≤ −5 | z ≤ −12 |
| Clareira central (spawn) | r ≤ 0,3 (~7 m) | r ≤ 0,3 (~18 m) |
| Caminhos de areia | \|x\| ≤ 1 ou \|z\| ≤ 1 | \|x\| ≤ 2 ou \|z\| ≤ 2 (mais largos, à escala) |
| Anel de praia | r > 0,85 | r > 0,85 (igual) |
| `island_limit` (Nino) | 12,5 | **30,5** (terra até à face x/z ≈ 31) |
| Câmara | orto 12,5, segue o Nino | **igual** (12,5; largura visível 22,2 m) |

**Regras herdadas sem alteração:** espuma só em água vizinha de terra (4 vizinhos),
anti-órfão (terra sem vizinho de terra vira água), jitter ±0,12 no raio, mesma
MeshLibrary de produção, mesmos materiais, nenhum shader novo.

## 2. Âncoras (sistemas por POSIÇÃO — o que muda se for para produção)

Todos os sistemas que dependem de posição escalam ×2,5 (arredondado):

| Âncora | Hoje | Ilha Grande | Sistema que a usa |
|---|---|---|---|
| Spawn do Nino | (0, 1, 0) | (0, 1, 0) — igual | `main.tscn` |
| Ponto dos destroços (missão passo 0) | (−9, 1, 2) | **(−22, 1, 5)** | `missions.gd` (raio 2,5) |
| Âncora de crafting `_fire_pos` | (6, 1, 2) | **(15, 1, 5)** | `resources.gd` (`FIRE_POS`) |
| Ponto do abrigo (calor + save) | (3, −2) | **(8, −5)** | `placement.gd`, `warmth.gd`, `save_game.gd` |
| Rocha dura (4 nós) | (7,−4) (10,−3) (7,−1) (10,−2) | **(18,−10) (25,−8) (18,−3) (25,−5)** | `resources.gd` (junto ao morro) |
| Nós de recurso (38) | espalhados ±11 | **×2,5 + ~42 novos nas zonas externas ≈ 80** | `resources.gd` |
| Adereços (7 pedras, 6 arbustos, 3 tábuas) | espalhados ±9 | **×2,5, mesma contagem** | `main.gd` `_build_props()` |

**Decisão de desenho:** as âncoras escalam com a ilha em vez de ficarem junto ao
spawn, para o laço da primeira noite ganhar a mesma sensação de distância que o
resto do mapa (destroços a ~22 m do spawn, ~4,5 s de caminhada, em vez de ~9 m).
O spawn fica no centro da clareira, que cresce de ~7 m para ~18 m de diâmetro.

## 3. Medições (sonda `medir_ilha_grande.gd`, VM Xvfb/opengl3)

Corrida reproduzida 2× (headless + Xvfb), números idênticos — a geração é
determinística (mesmas seeds). 0 ERROR / 0 SCRIPT ERROR (só o ruído ALSA da
VM e os 3 WARNINGs `specular` pré-existentes do `mesh_library.res`).

| Medida | Ilha atual (6A) | Ilha Grande (sonda) |
|---|---|---|
| Células GridMap | 1.024 | **5.184** |
| Terra | 441 m², bbox 25×25 m | **2.793 m², bbox x[−33..31] z[−32..32] (65×65 m)** |
| Areia (0+4) | 265 m² | **1.628 m²** |
| Praia sul | 113 m² (z≥5, 20×8 m) | **735 m² (z≥12, 60×21 m)** |
| Clareira spawn (r≤0,3) | 45 células, 9×9 m | **259 células, bbox x[−11..10] z[−12..12]** |
| Água + espuma | 583 | **2.391 (água 2.006, espuma 385)** |
| Água a partir do spawn | E 13,0 / O 11,0 / S 13,0 / N 11,0 m | **E 29,3 / O 26,7 / S 27,0 / N 29,0 m** |
| Base | 33,0×1,5×33,0 | **73,0×1,5×73,0, x/z [−36,5..36,5], topo y=−1,0** |
| Regras espuma/órfãos | 0 erros | **0 erros** |
| Travessia O→L (56 m, z=3) | ~5 s (ilha toda) | **10,97 s (658 frames), chegou** |
| Travessia N→S (56 m, x=3) | ~5 s (ilha toda) | **11,07 s (664 frames), chegou** |
| Draw calls (Xvfb) | 421 dc / 231.272 prim (cena prod., dia) | **385 dc / 83.504 prim (câmara do lab)** |
| Vegetação | — | tufo 62, arbusto 9, flor 11, pedra 26, árvore 6 |

**Leitura honesta dos números:**
- A terra é **2.793 m², não 3.600 m²**: a ilha é uma elipse, e a área é
  π·30² ≈ 2.827 (medido 2.793, com o jitter). "60×60" é o diâmetro nominal
  (bbox 65×65 m com o jitter), não a área de um quadrado. A ilha atual é
  π·12² ≈ 452 ≈ 441 — a escala de área é ×6,3, exatamente 2,5².
- A travessia reta é **~11 s** (56 m a 5 m/s); a ilha toda, de costa a costa,
  ~12 s. Continua longe de "1–2 minutos" — isso exigiria caminho sinuoso ou
  uma ilha maior. O ganho real é o espaço para zonas, desvios e marcos.
- Os draw calls **não escalam com as células**: o GridMap agrupa por item
  (6 itens), por isso a cena do lab tem 385 dc contra 421 da produção (a do
  lab não tem HUD, nuvens, adereços nem ciclo dia/noite). As primitivas
  visíveis dependem da câmara, não do total de células.
- Assimetria E/O da água (29,3 vs 26,7 m) é a mesma da ilha atual (13 vs 11):
  a ilha está centrada a +0,5 no mundo (células −12..12 → mundo −12..13).
- Âncoras verificadas: destroços em areia (item 0), fogueira e abrigo em
  grama (item 1), morro com célula y=1 e chão y=2,0.

## 4. Plano de aplicação em produção (NÃO aplicado — só plano)

Ordem, ficheiro a ficheiro:

1. **`scripts/main.gd`** — `ISLAND_HALF` 16 → 36; `_land_r` raio 12 → 30;
   `MOUND_CELLS` para os 4 novos; limiares das zonas (praia sul 5 → 12, oeste
   −6 → −15, norte −5 → −12, caminhos 1 → 2); `_build_base` 33,0 → 73,0;
   `_build_props` com as posições ×2,5. **Risco:** é o ficheiro mais quente do
   projeto (1.448 linhas); rever com a sonda 6B antes e depois.
2. **`scenes/main.tscn`** — nada no GridMap (é gerado em runtime), mas a cena
   salva pode conter a base: se contiver, atualizar o tamanho 33,0 → 73,0
   (como o `_ready` já faz por código, verificar se é preciso).
3. **`scripts/nino.gd`** — `island_limit` 12,5 → **30,5** (só o default; a
   exploração continua a usar `island_limit_east = 35,0` — **atenção:** 35,0
   passa a ficar DENTRO da ilha nova; o limite leste da exploração tem de
   subir para ~65,0 ou o Nino deixa de chegar ao setor).
4. **`scripts/missions.gd`** — ponto dos destroços (−9,1,2) → (−22,1,5).
5. **`scripts/resources.gd`** — `FIRE_POS` (6,1,2) → (15,1,5); 38 nós ×2,5
   + ~42 novos; rocha dura para as 4 posições novas.
6. **`scripts/placement.gd`** — registo do abrigo original (3,−2) → (8,−5).
7. **`scripts/warmth.gd`** — nada a mudar (lê as posições de `resources.gd` /
   `placement.gd`), mas **re-testar** o calor noturno no spawn (a 6B deixou o
   calor invisível em (6,2)/(3,−2); com as âncoras movidas, confirmar que o
   spawn arrefece de noite e que a fogueira nova aquece).
8. **`scripts/save_game.gd`** — nada a mudar no formato, mas **saves antigos
   ficam com a posição do Nino e as construções colocadas nas coordenadas
   antigas**: o Nino pode acordar dentro de água ou fora da terra nova; as
   construções colocadas ficam onde estavam (dentro da ilha nova, que é maior
   — continuam em terra, exceto se estavam na borda antiga que agora é
   interior). Decisão: migrar a posição guardada (clampar ao novo limite) ou
   invalidar saves antigos — **decidir com o Marcelo antes de aplicar**.
9. **LightmapGI** — ilha maior = bake mais valioso e mais trabalhoso; continua
   pendente da decisão Sol Dynamic vs. Static e de uma máquina com GPU.
   Não assar nesta VM.

**O que NÃO muda:** MeshLibrary, água/espuma, materiais, HUD, ícones, câmara
(tamanho 12,5), velocidade do Nino, missões (só o ponto), renderer Mobile.

**Riscos:** grelha 5× maior → primitivas do terreno ~5× (medir: a sonda regista
o número); `main.gd` é o ficheiro mais quente; saves antigos; exploração
(`Exploracao.tscn`) com o offset +26 e o limite leste 35,0 tem de ser
re-medida (o setor fica dentro da ilha nova — a ponte pode deixar de fazer
sentido).

## 5. Ficheiros do protótipo

- `laboratorio_visual/ilha/IlhaGrande.tscn` + `ilha_grande.gd` (+ `.uid`)
- `laboratorio_visual/ferramentas/medir_ilha_grande.gd`
- `laboratorio_visual/ferramentas/capturar_ilha_grande.gd`
- Esta nota: `laboratorio_visual/referencias/IlhaGrande60x60.md`
