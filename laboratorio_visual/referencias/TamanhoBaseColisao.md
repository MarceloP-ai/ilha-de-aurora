# Tamanho de base e colisão — medição (laboratório)

Pergunta do Marcelo (2026-12-12): "até qual tamanho de base
podemos fazer e vamos ver a colisão". Medição só de leitura
no protótipo `ConstrucaoModular.tscn` (sonda
`ferramentas/medir_base_colisao.gd`, Xvfb/opengl3 1280×720):
bases quadradas com chão, paredes do perímetro, 1 porta a
sul e telhado completo, centradas em ~(0,6), custo ignorado
na construção (medição). Produção e desenho do protótipo
intocados.

## Tamanhos medidos

Vista fixa (Nino a sul, z=22): sem base, 323 draw calls.
Tempo de frame é da VM llvmpipe (software, ~700 ms) — **não
é FPS do S24**; serve só como comparação relativa.

| Base | Peças | Meshes da base | Draw calls na vista | Frame VM | Save (JSON) | Custo |
|---|---|---|---|---|---|---|
| 3×3 | 30 | 116 | 337 (+14) | 693 ms | 520 B | 42 madeira + 19 folhas |
| 5×5 | 70 | 252 | 392 (+69) | 717 ms | 1.074 B | 90 + 51 |
| 8×8 | 160 | 546 | 495–501 (+~175) | 717–751 ms | 2.259 B | 192 + 129 |
| 12×12 | 336 | 1.106 | 778 (+455) | 771 ms | 4.539 B | 384 + 289 |
| 20×20 | 880 | 2.802 | 1.662 (+1.339) | 876 ms | 11.637 B | 960 + 801 |

- Peças = 2n²+4n (chão n², paredes 4n−1, porta 1, telhado
  n²); meshes = 6n²+20n+2 (chão 4, parede 5, porta 7,
  telhado 2). Cada peça é um `StaticBody3D` próprio
  (20×20 = 880 corpos + folha da porta).
- Construir programaticamente é instantâneo (≤73 ms na
  20×20) e o save é trivial mesmo na maior (11,6 KB).
- Draw calls na vista crescem menos que as meshes (culling
  da câmera ortográfica), mas a 12×12 já mais que duplica a
  vista e a 20×20 quintuplica. Referência de produção: dia
  ~368 draw calls no spawn, S24 a 111–119 FPS. Uma 8×8
  (+~175 na vista) é plausível no S24 mas **precisa de
  validação no aparelho**; 12×12+ sem otimização é risco.
- Fusão de geometria muda o jogo: fundir por peça corta as
  meshes para o nº de peças (880 na 20×20); `MultiMesh` por
  tipo de peça ou fusão por material (5 materiais) leva a
  base inteira a ~5–10 draw calls, com a porta separada.
  Recomendado em produção antes de incentivar bases grandes
  (a remoção de peça pede MultiMesh ou reconstruir a malha
  fundida — decisão de implementação).

## O limite real hoje é a economia, não a técnica

- Madeira total da ilha: **34** (18 troncos + 8
  palmeiras/coqueiros ×2), folhas **34** (18 montes + 16 das
  árvores; bónus do facão à parte). Praia sul: 18/16.
  Recursos **não respawnam**.
- A casa 3×3 completa (42 madeira) já custa **mais madeira
  do que existe na ilha inteira**. Sem telhado: 33 madeira
  + 1 folha — quase tudo. 5×5 completa: 90/51, impossível.
- Ou seja: com os custos propostos e a economia atual, nem a
  base mais pequena fecha. Antes de produção é preciso
  decidir: custos muito menores, respawn/plantio de árvores,
  rendimento maior por palmeira, ou combinação. Isto é a
  decisão de limite que importa — não um cap técnico.

## Espaço na ilha

- Células que a validação atual aceita para chão (terra
  firme, |x|,|z| ≤ 27): **2.605 m²** (ilha: 2.793 m² de
  terra). Maior quadrado só de terra firme: **40×40** com
  canto em (−21,−20) — mas ignora adereços, nós de recurso,
  destroços, ponte e ruínas; em produção a validação somaria
  isso tudo (como o `_validate` do placement atual).
- Uma 20×20 ocupa 400 m², ~14% da terra da ilha. Espaço não
  é o problema; custo e draw calls são.

## Colisão (base 8×8, Nino real) — tudo OK, 0 erros

- **Borda do chão**: sobe e desce sem saltar (topo y=1,06,
  6 cm). **Costuras**: diagonal sobre os tiles com y estável
  em 1,061–1,062, sem solavancos nem prender.
- **Paredes**: bloqueiam por fora (este: x para em 3,90) e
  por dentro (norte: z para em 1,90). **Porta fechada**
  bloqueia (z=9,87); aberta, entra e sai normalmente.
- **Salto contra a parede**: topo do salto y=2,44 (salto de
  1,44 m) contra parede de 2,6 m — não passa por cima.
- **Telhado não tem colisão** (só esmaece por dentro):
  saltar dentro de casa põe a cabeça a 4,74, acima da base
  do telhado (3,66) e do ápice (~4,31) — a cabeça atravessa
  visualmente; cair sobre o telhado por fora atravessa até
  ao chão (y=1,06). Na prática não dá para subir ao telhado
  (parede 2,6 m > salto 1,44 m), mas o salto interior
  atravessar o telhado lê-se mal. Opções em produção:
  colisão fina no telhado, telhado mais alto, ou aceitar
  (esmaecido, mal se nota). Decisão do Marcelo.
- **Validação**: chão na água e além de |27| recusados com
  "O chão precisa de terra firme". Mas a validação do
  laboratório **não verifica nós/adereços**: chão sobre a
  palmeira (3,18) e no spawn (0,0) é aceite, e a base 8×8
  de teste nasceu sobre um monte de folhas em (0,7.5) que
  ficou a bloquear a faixa da porta por dentro (z=8,20).
  Em produção, somar nós/adereços/construções à validação,
  como já previsto no plano.

## Recomendação

1. **Sem cap duro de tamanho** — a técnica aguenta; quem
   limita é custo + draw calls. Se um dia for preciso um
   limite suave, que seja por nº de peças com aviso, não
   por tamanho da base.
2. **Rebalancear a economia antes de produção** (custos
   and/or respawn), senão nem 3×3 fecha.
3. **MultiMesh/fusão por tipo de peça em produção** para
   8×8+ não pesar no S24; validar uma 8×8 no aparelho.
4. Decidir a colisão do telhado (salto interior) e somar
   nós/adereços à validação do chão.
