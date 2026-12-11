# Fase 4 — Vento do item 8 na vegetação de PRODUÇÃO

Data: 2026-12-11 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main
Estado: **implementado e auditado em produção; validação no S24 pendente**

## 1. O que já tinha vento (descoberto na auditoria prévia)

O setor (ruínas + caverna) **já usava o shader de vento com força 0.7
desde a Fase 2**: `laboratorio_visual/ilha/expansao_ilha.gd:376-379`
(`mat_tufo`, `mat_arbusto`, `mat_flor`, `mat_copa`), aplicado aos
MultiMesh `Grama_MM_*`, `Arbusto_MM_*`, `Flor_MM_*`, `ArvoreCopa_MM_*`
e `DemoFlores`. A auditoria da Fase 4 confirmou-o em produção: 9
MultiMesh com vento 0.7, 4 sem vento (pedras e troncos). A caverna só
esconde as instâncias dentro do seu retângulo (`caverna.gd:175`), não
tira o vento às restantes. Por isso a Fase 4 só tinha de cobrir a
**ilha principal**, onde a única vegetação são as copas dos 6 arbustos
de `_build_props` — não há tufos, flores nem árvores na ilha principal
(a "floresta ao norte" são só tiles de grama escura do GridMap).

## 2. O que foi aplicado

Ficheiro alterado: `scripts/main.gd` (único ficheiro de produção
alterado; MD5 `6cd53f03…` → `d9833530…`).

- Novo ajudante `_vento_vegetacao(albedo)` (junto a `_prop_material`):
  cria um `ShaderMaterial` com o shader do item 8 e os parâmetros
  do lab — força **0.7**, velocidade 1.2, amplitude **0.06 m**,
  direção (1.0, 0.35), `usar_cor_vertice=false`, texturas
  `nrm_grama.png` / `rgh_grama.png`, roughness 0.9, specular 0.5.
  Para a copa BoxMesh 0,75×0,6×0,75 (VERTEX.y local −0,3..0,3):
  **altura 0.6, base_y −0.3** — a base fica presa ao chão (h=0) e
  o topo desloca no máximo 0,06 × 0,7 × (0,65+0,35) = **≈0,042 m**.
- `_build_props`: `bush_mat` e `bush_light` (StandardMaterial) passam
  a ser dois `_vento_vegetacao(...)` com as mesmas cores
  (0.22, 0.52, 0.24) e (0.38, 0.68, 0.30). Troncos, pedras e tábuas
  continuam StandardMaterial, sem vento.
- **Balanço por código removido**: o `_process` rodava as copas
  (`rotation.z ±0.03`, `rotation.x ±0.02`) — rodar a malha inteira
  movia também a base e somava-se ao deslocamento do shader.
  Removidos `_sway_nodes` / `_sway_phases`, os `append` em
  `_build_props` e o bloco no `_process`. A auditoria confirma
  rotação zero e posição (0, 1.8, 0) nas 6 copas.

### Decisão registada — localização do shader

O shader **não foi duplicado nem movido**: `main.gd` referencia
`res://laboratorio_visual/shaders/vento_vegetacao.gdshader` tal
como está. Mover para `shaders/` quebraria as referências do lab
(`expansao_ilha.gd:36`, `shader_material.gd`), e a produção já
depende do laboratório — o Setor é a cena `Caverna.tscn` do lab.
Se um dia o lab for removido do repositório, o shader tem de mudar
para `shaders/` junto com a atualização das duas referências.

## 3. Auditoria (antes da entrega)

Ferramenta: `laboratorio_visual/ferramentas/auditoria_fase4.gd`
(120 quadros headless + 30 de física) — **erros=0, 0 ERROR /
0 SCRIPT ERROR** no log completo.

- Vento ilha: 6/6 copas `ShaderMaterial` vento 0.7, altura 0.6,
  base_y −0.3, rotação zero, posição (0, 1.8, 0); 6/6 troncos
  StandardMaterial; 7 pedras + 3 tábuas StandardMaterial.
- Vento setor: 9 MultiMesh com vento 0.7 (grama 38, arbustos 10,
  flores 12, copas 4, DemoFlores 8 instâncias), 4 sem vento.
- MeshLibrary intacta (6 itens; ARRAY_COLOR nos 4 do chão, nunca
  na água/espuma); ilha 5184 células / 2793 m²; setor a (46,0,0),
  ponte com tábuas e 5 colisores; `island_limit_east` 55.0.
- Missões passo 0 ("Chegar aos destroços do avião"); calor 100 de
  dia; calor noturno 98.89 → 88.89 em ~6 s; save/load repõe o Nino
  no spawn (0,1,0); 25/25 ícones em `ui/icons/`.

## 4. Capturas e draw calls (Xvfb, opengl3, 1280x720)

Ferramenta: `laboratorio_visual/ferramentas/capturar_fase4.gd`.

| Plano | Draw calls | Antes | Depois |
|---|---|---|---|
| Dia (iso size 20, praia) | **576** | 575–578 (Fase 3) | sem crescimento |
| Close-up Arbusto1 (iso size 6) | **150** | 223 (Fase 3, outro enquadramento — chão junto ao spawn) | não comparável diretamente; o vento não cria nós nem malhas, só troca o material |

- Movimento medido no close-up (duas capturas com 40 quadros de
  intervalo, região central): diferença média absoluta **4.63/255**,
  máxima **112.67/255** — as margens da copa movem-se; o tronco e
  a base ficam no lugar. Nota honesta: o relógio do jogo avançou
  08:59 → 09:31 entre as duas capturas (a VM corre a ~7 FPS), por
  isso uma pequena parte da diferença pode vir da luz da manhã;
  a diferença máxima nas margens da copa é deslocamento do vento.
- Capturas: `ilha-de-aurora-producao-vento-dia.png`
  (MD5 `2b40d9b2cdbd3cec4d1581892e843f26`),
  `ilha-de-aurora-producao-vento-closeup.png`
  (MD5 `68e856e330f79e0019498046f936846f`).

## 5. Ficheiros

Alterado: `scripts/main.gd`.
Criados: `laboratorio_visual/ferramentas/auditoria_fase4.gd`,
`laboratorio_visual/ferramentas/capturar_fase4.gd`,
`laboratorio_visual/referencias/IntegracaoVentoFase4.md` (esta nota).
Intocados: `mesh_library.res`, `shaders/water.gdshader`,
`project.godot`, `scenes/main.tscn`, `scripts/nino.gd`,
`laboratorio_visual/shaders/vento_vegetacao.gdshader`.

## 6. Limitações e S24 pendente

- O vento é subtil (máx. ~0,04 m no topo a 0.7): lê-se no close-up
  e em vídeo, menos numa foto parada ao longe.
- A VM corre a ~7 FPS em llvmpipe; o `TIME` do shader avança com o
  tempo real, não com os quadros — no S24, confirmar que o balanço
  não distrai e que a copa não parece "a flutuar" sobre o tronco.
- O único ERROR no log das capturas é o ALSA pré-existente (VM sem
  placa de som), igual às fases anteriores.
