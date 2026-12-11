# Rewiring 6C — âncoras invisíveis (recomendação 1)

## O problema

A 6B removeu o abrigo, a fogueira e os destroços do avião da praia,
mas os sistemas continuavam a comportar-se como se existissem, POR
POSIÇÃO: `resources.gd` tinha `_fire_pos = (15,1,5)`, `placement.gd`
registava sempre o abrigo original `(8,-5)` com `node = null`, e
`warmth.gd` aquecia junto a esses dois pontos vazios. Efeitos:
- calor 100 à noite junto a (15,5) e (8,-5), sem fogueira nenhuma;
- o botão "Criar" abria só a ≤3,0 m do ponto vazio (15,5);
- a receita "Fogueira mais forte" subia de nível sem fogo nenhum;
- o fantasma de posicionamento era bloqueado pelo abrigo fantasma.

## A decisão

As âncoras só contam quando existe uma construção REAL:
- **Crafting** abre perto de uma fogueira REAL colocada (raio 3,0)
  ou junto aos **destroços do avião (-22,1,5)** — é ali que o
  jogador começa a cadeia de missões e é ali que constrói a
  primeira fogueira. Sem fogueira e longe dos destroços, não abre.
- **Calor** só vem de fogueiras REAIS colocadas (alcance da luz à
  noite, 9,5 no Nv 0 até 12,5 no Nv 3 — o nível da fogueira forte
  aumenta agora o alcance das fogueiras reais, em vez de só da
  original), da tocha na mão ou de dentro de um abrigo REAL.
- **"Fogueira mais forte"** exige uma fogueira real acesa; sem
  ela, a receita fica indisponível e o caderno mostra
  "Precisas de uma fogueira acesa".
- **Abrigo fantasma eliminado**: `placement.gd` só regista o
  abrigo original se o nó existir (não existe desde a 6B) e
  `get_shelter_infos()` filtra entradas com nó nulo — já não
  aquece, já não bloqueia o fantasma nem o acordar.
- O passo 0 das missões (chegar aos destroços) continua por
  posição — os destroços são um ponto real da ilha, não um fantasma.
- `_fire_pos` / `get_fire_pos()` / `set_fire_pos()` ficam como
  LEGADO (guardados no save por compatibilidade); já não abrem o
  crafting nem aquecem. Saves antigos carregam na mesma — o valor
  herdado é ignorado pela lógica.

## Ficheiros

- `scripts/resources.gd` — `WRECKAGE_POS` (-22,1,5); `_near_fire()`
  reescrito (fogueiras reais + destroços); `has_real_fire()`;
  `_can_craft("fogueira")` exige fogueira real; caderno com o
  motivo quando indisponível.
- `scripts/warmth.gd` — `_heat_rate()` sem o bloco da fogueira
  original; fogueiras reais com o alcance do `day_night`
  (9,5→12,5 com o nível); comentário do desmaio atualizado
  (sem abrigos reais, acorda no spawn).
- `scripts/placement.gd` — `setup()` só regista o abrigo se o nó
  existir; `get_shelter_infos()` filtra nós nulos.

## Auditoria (`laboratorio_visual/ferramentas/auditoria_6c.gd`)

120 quadros headless, **0 ERROR / 0 SCRIPT ERROR** (só os 3
warnings `specular` pré-existentes e o ruído ALSA da VM):
- Calor à noite: spawn -10,0 em 6 s; (15,5) -6,67 em 4 s;
  (8,-5) -6,67 em 4 s — os três pontos drenam (antes, (15,5)
  e (8,-5) aqueciam).
- Crafting: false no spawn, true nos destroços, false em (15,5).
- Receita "Fogueira forte": false sem fogueira real (caderno:
  "Precisas de uma fogueira acesa"), true com fogueira real.
- Fogueira real em (10,10): crafting true junto a ela; calor
  +25,0 em 3 s a partir de 50; alcance 9,5 → 10,5 no Nv 1.
- Missões ponta a ponta: destroços passo 1, 3 coletas passo 2,
  tocha passo 3, cama (posicionamento + Confirmar no spawn)
  passo 4, dormir às 22:00 até às 06:11 passo 5 (concluída).
- Save/load v2: repõe o Nino em (5,1,5).
- Abrigos reais 0, fogueiras reais 0 no arranque; ícones 25/25.

## Capturas (1280×720, Xvfb)

- `ilha-de-aurora-6c-dia.png` — dia nos destroços, 394 dc.
- `ilha-de-aurora-6c-noite.png` — noite junto à fogueira real
  em (10,10), pílula do calor visível (~40%), 420 dc.

## O que NÃO muda

- O save `fire_pos` continua a ser escrito/lido (compat), mas é
  ignorado pela lógica. O formato do save não mudou.
- O desmaio continua a acordar no abrigo real mais próximo — ou
  no spawn, se não houver abrigo nenhum.
- A tocha continua a aquecer sozinha (+4,0/s); o desmaio só
  acontece sem tocha e longe de calor real.
