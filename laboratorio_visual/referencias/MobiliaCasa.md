# Mobília dentro da casa — cama e baú (laboratório)

Pedido do Marcelo (2026-12-12): "É possível colocar coisas
dentro da casa como baú, cama e outras coisas?" -> "Testa no
laboratório: cama e baú dentro da casa". Protótipo só no
laboratório; produção intocada. Construção modular e
desmontagem continuam pendentes de aprovação em separado.

## O que foi testado

Cena `laboratorio_visual/ilha/MobiliaCasa.tscn` (instancia a
`ConstrucaoModular.tscn`, que instancia a `main.tscn` real) +
`mobilia_casa.gd`. Casa 3x3 da sonda anterior (células
x -2..0, z 12..14, porta a sul).

### Cama dentro

- A cama é a **real de produção** (`resources.add_bed_at`),
  colocada sobre o chão de madeira (topo y=1,06, registada
  com y=1,06). Custo de produção: 4 madeira + 4 folhas.
- Fantasma (meios-metros, 2 m à frente, Rodar 0/90°) funciona
  **dentro de casa com o telhado esmaecido** (alpha 0,15):
  encostada à parede norte em (-1,12), caminho da porta livre
  (entrar/sair verificado a andar com cama a norte e baú a
  este).
- **Dormir dentro funciona**: `can_sleep` junto à cama,
  `_begin_sleep(1h)` às 22:08, Nino deitado sobre a cama
  (pos -0,48, 1,23, 12), tempo avançou para 23:14.
- **Dois defeitos de produção medidos** (não corrigidos aqui):
  1. `SLEEP_Y` absoluto (1,23) foi pensado para cama a y=1,0;
     sobre o chão a cama sobe 6 cm e o corpo fica ~5 cm dentro
     do colchão. Correção em produção: `bed_pos.y + 0,23`.
  2. **Acorda fora de casa**: `placement.find_wake_spot` não
     conhece paredes modulares e rejeita |z|>11 (limite da
     ilha antiga); os candidatos dentro de casa (z 12..14) são
     todos rejeitados e o Nino acorda a norte da casa
     (-1, 1, 11), atravessando a parede. Em produção o wake
     tem de conhecer paredes/mobília modulares (e o limite
     |11| tem de sair).

### Baú simples

- Peça nova em código: caixa de tábuas 0,84x0,64, cintas
  escuras, tampa com pivô atrás (abre -1,85 rad com tween),
  fecho dourado. Colisão própria. Ícone `icone_bau.png`
  (10.371 B, MD5 `2fa4477a…`) no sistema desenhado em código,
  em `laboratorio_visual/ui/icones_guia/` (PNG para o pai
  subir; produção iria para `ui/icons/`).
- Posicionável **sobre o chão** (antes das paredes, verificado)
  e **no terreno lá fora** (verificado e removido). Porta de
  1 m não é problema: o fantasma coloca antes ou depois das
  paredes — não se carrega móvel pela porta.
- Interagir perto (<1,9 m): dica "E / toque: Abrir o baú",
  tampa abre e surge UI na linguagem da Mochila (painel
  madeira/dourado, grades Mochila | Baú com ícones reais dos
  recursos, toque move a pilha inteira, Fechar). Em produção
  entra na arbitragem do "interagir" pelo alvo mais perto
  (hoje as dicas da porta e do baú aparecem as duas).
- **Capacidade proposta: 12 espaços, pilhas até 99**, só
  recursos empilháveis (madeira/folhas/pedra/sucata/minério).
  Ferramentas ficam de fora por agora (durabilidade é estado
  próprio — decisão). Medido: guardar 20, guardar 5 de 7,
  pegar 8, pilha trava nos 99 (moveu 87), pegar pilha
  inteira — contagens exatas dos dois lados.
- **Custo proposto: 4 madeira + 1 sucata** (o fecho). Baú com
  conteúdo não se remove ("Esvazia o baú primeiro").
- Save: conteúdo + posição/rotação na lista de mobília;
  carregar não cobra e o conteúdo sobrevive (5 folhas).

### Fogueira dentro (breve)

- Validação sobre o chão OK a oeste (-2,13); o canto sudoeste
  (-2,14) é **recusado com motivo** — a folha da porta, ao
  abrir até 1,85 rad, varre esse canto (medido: ponto
  (-1,6, 13,8) dentro do arco). Custo de produção 3+2,
  posição registada para o calor (`posicoes_fogueira()`).
- **Calor de produção NÃO aquece dentro da casa**: medido
  50 -> 44,9 em 3 s à noite, sem tocha, dentro da casa
  fechada com fogueira do laboratório acesa. O `warmth.gd`
  só conhece fogueiras do `placement.gd` e abrigo colocado.
  Integração em produção: registar fogueiras modulares e o
  retângulo da casa fechada como abrigo (proposta anterior).
  Fumo/telhado: sem sistema de fumo; a chama lê bem através
  do telhado esmaecido (captura dormir-dentro).

### Validação da mobília

Pegada (AABB) toda sobre células com chão — cavalgar a borda
recusado ("A mobília tem de caber toda no chão") — ou toda em
terra firme lá fora; sem sobrepor outra mobília, paredes/porta
(arestas) nem o **arco de abertura da porta** (setor de 0,80 m
a partir da dobradiça, amostrado a 0,1 m). Recusas com motivo
e sem desconto. Medidas que importam: baú com meia-largura
0,42 cabe encostado à parede da célula; fogueira 0,40 cabe no
canto (mas o arco da porta manda).

### Correção no protótipo modular

O beiral do telhado era uma **laje opaca cheia** (1,2x1,2):
mesmo com a pirâmide esmaecida, tapava o interior. Passou a
moldura de 4 tiras em `construcao_modular.gd` — interior
visível nas capturas. Só laboratório.

## Auditoria

Sonda `auditar_mobilia_casa.gd` (Xvfb/opengl3, 1280x720, cena
real): **66 verificações OK, 0 erros** — chão 3x3, baú antes
das paredes, recusas (arco da porta, cavalgar borda, sobre
baú, meio dentro/meio fora) sem desconto, fantasma da cama
dentro com telhado esmaecido, custo exato, `bed_built()`,
entrar/sair com mobília, guardar/pegar exatos, teto 99,
abrir/fechar baú, baú no terreno, fogueira dentro, calor a
cair (integração pendente), dormir dentro, acordar fora
(defeito medido), save/load casa+mobília+conteúdo sem cobrar.
Draw calls: 322 antes, 684 interior com casa+mobília, 674 no
fim (VM llvmpipe, não é FPS do S24). Headless 120 quadros da
cena do laboratório e da produção: 0 SCRIPT ERROR. Produção
intocada (MD5s iguais aos do head `a12ea0dc`: `main.tscn
e800c0f6…`, `resources.gd ea28769b…`, `placement.gd
1d991a83…`, `nino.gd 5fa09214…`, `missions.gd 55c8ca49…`,
`warmth.gd fb8e7a3f…`, `inventory.gd e917d213…`,
`mesh_library.res d305673d…`, `project.godot 1eb0ff4f…`).

Capturas: interior cama+baú, baú fechado, baú aberto (UI),
interior com fogueira, dormir dentro à noite, casa exterior
depois do load.

## Plano de produção + decisões

1. Módulo de mobília junto ao modular (ou dentro do
   `placement.gd`): cama/baú/fogueira no Livro de
   Sobrevivência (POSICIONAR), custos no sítio único de
   `resources.gd`; baú entra no catálogo com ícone.
2. Corrigir `SLEEP_Y` para relativo à cama e ensinar
   `find_wake_spot` a conhecer paredes/mobília modulares
   (tirar o limite |11|).
3. Calor: fogueiras modulares registadas + casa fechada conta
   como abrigo. Arbitragem do "interagir" (porta/baú/livro/
   recursos) pelo alvo mais perto; dicas não duplicam.
4. Save v2 ganha mobília + conteúdo dos baús (saves antigos
   carregam com zero peças). Remover mobília: reembolso de
   metade como nas peças modulares (proposta); cama única
   continua regra de produção (1 cama) — decisão se a casa
   pode ter cama extra além da da missão.
5. Economia continua o limite (ver TamanhoBaseColisao.md):
   casa 3x3 + cama + baú + fogueira passa muito do que a
   ilha tem sem rebalancear custos/respawn.

Decisões do Marcelo: capacidade do baú (12x99 proposto),
custo do baú (4 madeira + 1 sucata), ferramentas dentro do
baú ou só recursos, toque move pilha inteira ou quantidade
parcial, calor dentro de casa fechada, fogueira dentro de
casa permitida ou só fora, e a economia (custos/respawn).
