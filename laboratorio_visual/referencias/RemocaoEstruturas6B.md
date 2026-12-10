# Tarefa 6B — Remoção do avião, abrigo e fogueira da praia

Data: 2026-12-10. Só `scripts/main.gd` mudou; `scenes/main.tscn`
NÃO mudou (ver "Achado principal").

## O que foi removido

As 3 instâncias deixaram de ser construídas no arranque da cena
principal. A praia inicial fica limpa: só areia/relva, pedras,
arbustos, tábuas e nós de recurso.

| Estrutura | Posição | Nó (antes) |
|---|---|---|
| Abrigo | (3, 0, -2) | `Abrigo` (StaticBody3D) |
| Fogueira | (6, 0, 2) | `Fogueira` (StaticBody3D) + `LuzFogueira` + `Brasas` + `Fumaca` |
| Destroços do avião | (-9, 0, 2) | `DestrocosAviao` (StaticBody3D) |

## Achado principal — NÃO estavam na main.tscn

`scenes/main.tscn` NÃO continha nenhum nó `Abrigo`, `Fogueira` ou
`DestrocosAviao` — as 3 estruturas eram construídas EM RUNTIME
por `scripts/main.gd` (`_build_constructions()` → `_build_shelter()`,
`_build_campfire()`, `_build_wreckage()`). Por isso a `main.tscn`
não precisou de nenhuma alteração e o seu MD5 ficou igual.
A remoção foi só em `main.gd`: apagou-se a chamada no `_ready`
e a função `_build_constructions()`.

## Recursos preservados (nada apagado)

NÃO existe ficheiro `.tscn`/`.res` separado para nenhuma das 3
estruturas — os recursos-fonte SÃO os construtores em código.
Ficam preservados, intactos e sem serem chamados, em:

- `scripts/main.gd` — `_build_shelter()` (abrigo, ~linhas 1054–1080)
- `scripts/main.gd` — `_build_campfire()` (fogueira, ~linhas 1188–1255)
- `scripts/main.gd` — `_build_wreckage()` (destroços, ~linhas 1273–1310)
- `scripts/main.gd` — `_flame_material()` e `_make_fire_particles()`
  (ajudantes só usados pela fogueira)
- `scripts/placement.gd` — `_build_shelter_parts()` e
  `_build_campfire_parts()` (versões dos colocáveis, já existiam
  e continuam ativas — é por elas que o jogador volta a construir
  abrigo/fogueira)

Para repor as 3 estruturas na praia basta voltar a chamar
`_build_shelter()`, `_build_campfire()` e `_build_wreckage()` no
`_ready` de `main.gd` (o bloco removido está documentado no
código com a nota "Tarefa 6B").

## O que ficou na praia (não removido)

- Tábuas `Destrocos1` (-4, 1.09, 3), `Destrocos2` (-6.5, 1.09, 4.5),
  `Destrocos3` (-8, 1.09, -2): NÃO são filhas de `DestrocosAviao` —
  são adereços independentes em `_build_props()` (main.gd) e ficam.
  São as mesmas tábuas genéricas usadas na ponte da exploração.
- 7 pedras, 6 arbustos, 38 nós de recurso, GridMap (1024 células),
  BaseIlha, poeira, nuvens, Nino (spawn (0, 1, 0)) e câmara — intactos.

## Limpeza de órfãos em main.gd

- `_update_roof_fade()`: AJUSTADO, não apagado — agora desvanece
  SÓ os telhados de abrigos COLOCADOS (placement.gd); o
  `_shelter_roofs` do abrigo original já não entra no cache.
  Apagar a função quebraria o fade dos abrigos que o jogador
  construir.
- Tremeluzir das chamas da fogueira original removido do `_process`
  (o `_fire_flames` fica vazio); as chamas das fogueiras colocadas
  tremeluzem em `placement.gd` (linha ~1103).
- `set_fire_level()`: sem a escala das chamas (`_fire_flame_scale`
  removido); só atualiza o nível no ciclo dia/noite.
- `_fire_light` fica `null` — o `day_night.gd` já trata luz null
  (todos os acessos têm `if _fire_light != null`).
- `_fire_flames` e `_shelter_roofs` mantidos como variáveis porque
  os construtores preservados escrevem neles.

## MD5 dos 6 ficheiros de produção

Antes → depois (só `main.gd` mudou):

| Ficheiro | Antes | Depois |
|---|---|---|
| `scenes/main.tscn` | `bdfcac8871f6d30143e528eddaaea025` | igual |
| `scripts/main.gd` | `5e7cd409d310985baa9c8ac8eb802f6a` | `9e5b28577f5490e98982c9a5b6e4ef57` |
| `scripts/nino.gd` | `e760008061924fb81a08d531110dccfb` | igual |
| `mesh_library.res` | `deadbc659c939e04faeb6bab0b366ec0` | igual |
| `shaders/water.gdshader` | `cca0f387439389e6d45bfde7118dec6d` | igual |
| `project.godot` | `1eb0ff4f519ac70a91f958629592a74d` | igual |

## Testes (VM)

- Sonda `laboratorio_visual/ferramentas/sonda_6b.gd`: todos os
  testes OK (3 ausências, luz/partículas órfãs ausentes, spawn,
  acordar, 3 tábuas, Pedra1, Arbusto1, GridMap 1024, BaseIlha,
  placement com 0 telhados, ciclo dia/noite, missões passo 0).
- `main.tscn` headless, 120 quadros: **0 ERROR / 0 SCRIPT ERROR**
  (só o ruído ALSA da VM e 3 avisos pré-existentes de `specular`
  em `scenes/nino.tscn:8`).
- Captura: `ilha-de-aurora-lab-praia-sem-estruturas.png`
  (1280×720, MD5 `90453849111765d4d3a95e9fda0f8589`) — Nino de pé
  no spawn, clareira livre, rótulos nos 3 sítios limpos.

## Consequências conhecidas (NÃO resolvidas na 6B — fora do âmbito)

Estes sistemas vivem em ficheiros que a 6B NÃO podia alterar
(`resources.gd`, `placement.gd`, `warmth.gd`, `missions.gd`) e
ainda se comportam como se as estruturas existissem — por
POSIÇÃO, não por nó:

1. **Crafting com âncora invisível:** `resources.gd` tem
   `_fire_pos = (6, 1, 2)` por omissão e o botão "Criar" / o
   caderno só abrem a ≤3,0 m dessa posição (`_near_fire()`).
   Depois da 6B, o jogador cria a tocha num ponto vazio da
   praia (onde estava a fogueira). Quando construir uma fogueira
   nova pelo posicionamento, o `placement.gd` atualiza
   `_fire_pos` para a posição dela (linha ~941) e tudo volta
   a fazer sentido.
2. **Calor invisível:** `warmth.gd` aquece perto de
   `_resources.get_fire_pos()` (alcance 9,5–12,5 à noite) e
   dentro de qualquer abrigo em `placement.get_shelter_infos()`.
   O `placement.gd` regista SEMPRE a entrada do abrigo original
   `(3, -2)` com `node = null` (setup, linha ~288) — por isso
   (3, -2) continua a contar como "dentro do abrigo" (quente)
   e (6, 2) como fonte de calor, mesmo sem nada lá estar.
3. **"Fogueira forte" sem efeito visível:** o nível sobe no
   `day_night.gd`, mas sem `_fire_light` não há luz para
   ficar mais forte; só o alcance do calor invisível cresce.
4. **Missões "A primeira noite":** os 5 passos NÃO dependem de
   nós — passo 0 (destroços) é por posição ≤2,5 de (-9, 1, 2)
   e continua completável no ponto vazio; passo 2 (tocha)
   depende do crafting na âncora (6, 2) — ver ponto 1; passos
   3–4 (cama/dormir) usam camas colocadas em qualquer lugar
   (`placement.gd`, tipo "cama") e não precisam do abrigo.
5. **Save/load:** `placement.gd` guarda `shelter`/`fire` com
   omissões (3, -2)/(6, 2) quando os nós são null
   (`get_save_data`, null-safe) e `apply_save_data` ignora-os
   quando os nós não existem — um save antigo NÃO repõe as
   estruturas removidas. As construções colocadas e as camas
   continuam a ser guardadas e repostas normalmente.
6. **Mover:** o botão "Mover" (`placement.gd`, `_nearest_movable`)
   ignora nós null — sem originais, só há o que mover depois
   de o jogador construir alguma coisa.

Recomendação para a próxima tarefa (a decidir pelo Marcelo):
uma 6C que rewire estes 4 ficheiros — por exemplo, o crafting
e o calor só valerem quando existir uma fogueira real
(original ou colocada), e o `placement.gd` deixar de registar
o abrigo original quando ele não existe.

## Ficheiros da 6B (para o GitHub)

- Snapshot (texto): `scripts/main.gd`,
  `laboratorio_visual/ferramentas/sonda_6b.gd`,
  `laboratorio_visual/ferramentas/capturar_praia_sem_estruturas.gd`,
  `laboratorio_visual/referencias/RemocaoEstruturas6B.md`.
- Web-UI (binário): nenhum no projeto — a captura fica fora do
  repositório, em `~/workspace/godot/ilha-de-aurora-lab-praia-sem-estruturas.png`.
