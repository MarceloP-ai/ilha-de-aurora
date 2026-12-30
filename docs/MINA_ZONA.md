# Mina Aberta — zona separada (Fase 2, 2026-12-30)

Integração ao jogo base por ordem expressa do Marcelo
("integrar tudo"; esta fase é só a mina), a partir das
prévias `kit-mina-aberta` (≈9,15/10) e
`picareta-lendaria-minerador` (≈9,0/10). Sem objetivos,
missões ou marcadores. Validação VM/Xvfb — **não é prova
no S24**; CI/APK não confirmados nesta fase; sem ZIP/APK
manual.

## Fluxo entre zonas

- **Entrada**: portal da mina na borda norte da floresta
  (antes fechado na Fase 1). E/botão "Entrar na mina"
  junto ao vão, ou andar até ao fundo do túnel
  (z < −30,6) → tela de loading → `scenes/mina.tscn`
  (Nino nasce no salão, virado para norte).
- **Saída**: E/botão "Voltar à floresta" na borda sul do
  salão (z > 15,4) → loading → floresta, renascendo em
  frente ao portal virado para sul
  (`EstadoZona.retorno_mina`).
- Estado atravessa pelo autoload `EstadoZona`
  (vida/energia/moedas/inventário/equipado/hora/dia) e
  grava por merge no mesmo save v4: chave opcional
  `"mina"` dentro de `vilarejo/estado`
  (`nos_esgotados`, `totem`, `alavanca`,
  `boss_derrotado_dia`, `recompensa`). Save antigo sem a
  chave carrega com a mina intacta; versão continua 4.

## A mina 36×36 m (3 setores, níveis Y0/Y1/Y2)

1. **Salão de mineração Y0**: trilhos bifurcados com
   batentes, paredões com escoras, lanternas, placa,
   barris/caixotes e nós minerais coletáveis dos 5 tipos
   (carvão/cobre/ferro/ouro/âmbar + rocha comum; +1 veio
   de âmbar encostado ao paredão oeste na integração
   para os 5 tipos já no salão).
2. **Puzzle Y1** via escada larga de 6 m: totem de âmbar
   (oeste) + alavanca de trilho (leste), interação real
   E/botão junto a cada peça; o portão/barricada de 6 m
   só abre com os dois (peças de estado + colisão
   alternam juntas, omnis de feedback). Estado persiste
   no save.
3. **Arena Boss Y2** via segunda escada: cava 8×8 m com
   ponte/passarela norte-sul, rampas laterais,
   carrinho tombado (cobertura), lanternas moldurando a
   cava, veios de âmbar/ouro no fundo e na cava.

24 nós coletáveis no total (comum 11, carvão 2, cobre 3,
ferro 2, ouro 3, âmbar 3); nós das bancadas laterais
(|x| > 11,5) são decoração do maciço.

## Mineração e a Picareta Lendária

- Botão/tecla **U (Picareta)** junto a um veio, com
  picareta real no inventário. Recurso vai para a
  Mochila real (`pedra_comum`, `carvao`, `cobre`,
  `ferro`, `ouro`, `ambar` — os dois últimos novos).
  Nó esgotado sai da malha fundida e renasce no dia
  seguinte.
- **Picareta de ferro** (kit): coleta comum/carvão/
  cobre/ferro, **não quebra ouro/âmbar** (banner
  explica). Golpes por nó: comum 3, carvão 4, cobre 5,
  ferro/ouro/âmbar 6, +1 recurso/golpe.
- **Picareta de Guerra do Minerador** (recompensa do
  boss): minera ao dobro (2/golpe, mesmo rendimento
  total, cooldown menor) e quebra ouro/âmbar. É item do
  kit (`kit_picareta_lendaria`, dano 36, gesto de uso da
  picareta, escudo nas costas), equipável pela Mochila,
  mas **fora da lista de compra/forja** — Mercador e Rui
  não a vendem/forjam. Na floresta a lendária também
  minera ao dobro (regra coerente entre zonas).

## Boss Minerador

Combate da prévia adaptado ao Nino/HUD reais (dano pelo
item equipado, flecha 40, escudo −70% frontal com custo
de energia, esquiva com i-frames):

- Dorme na cava (lanterna 0,05) até portão aberto +
  aproximação; marcha persegue a 2,2 m/s pelas rampas.
- **Slam** ≤3,6 m: telégrafo 0,85 s raio 3,1 m, dano 28,
  shake/lascas/anel de poeira, poeira do teto perto das
  escoras.
- **Varredura** ≤5,2 m: leque 120°/4,3 m, dano 20 de
  lado/frente (clip dedicado, nó não gira).
- **Investida** ≥6,5 m: dash 8 m/s dano 22; bater no
  carrinho tombado atordoa 2,4 s vulnerável ×1,5
  (carrinho balança e espalha minério).
- Vida 600; **fase 2** <50%: fúria, 2,75 m/s, telégrafo
  0,68 s, slam duplo, lanterna leste da arena apaga.
- **Derrota do boss**: concede a Picareta de Guerra
  (equipada na hora, modelo flutuando na arena), uma só
  vez sem duplicar; boss volta no dia seguinte.
- **Derrota do jogador**: acorda na entrada da mina com
  55 de vida, sem perder itens/moedas, puzzle
  preservado, boss volta a dormir inteiro.

## Técnico

- Assets `modelos/mina/*.glb.b64.txt` (23 GLB: 21 peças
  do kit + veios ouro/âmbar) +
  `modelos/kit_picareta_lendaria.glb.b64.txt`; veios
  comuns/props reusam os GLB já publicados em
  `modelos/floresta/` (md5 idêntico). Padrão b64 do
  projeto, `include_filter *.b64.txt` já existente.
- Estático fundido em **5 faixas z** (interno/veios/
  props por atlas, 1 superfície por grupo), peças de
  estado e boss separados, **culling por faixa** raio
  13 m seguindo o Nino (salão 2/5 faixas, arena 3/5).
  Nino sem passe de sombra (sombra de contato blob,
  −25 draws).
- Skybox/luz do vilarejo com relógio contínuo; noite
  com omnis das lanternas/totem/alavanca e emissivo
  isolado (âmbar/lanternas/capacete do boss).
- Montagem embutida em `scripts/mina_zona.gd`
  (`MONTAGEM_JSON`, fonte `montagem.json` da prévia).

## Auditoria (VM/Xvfb, não S24)

- `--mina`: **20/20 checks** — Nino real, 24 nós/6
  tipos, salão com os 5 tipos, clips do boss, puzzle
  (só totem não abre), BFS (fechado sem rota, aberto
  entrada→boss/fundo/ponte, 0 becos), raycast 33/33
  (maior erro 0,070 m, portão bloqueia/atravessa),
  mineração comum, ouro exige lendária (+2/golpe),
  boss acorda/marcha 2,2 m/s, slam 28/esquiva,
  varredura 20 lado e 0 atrás, investida na cobertura
  atordoa e vulnerável 51, fase 2 slam duplo,
  recompensa ×1 equipada sem duplicar, derrota do
  jogador na entrada, escudo −70%, culling de faixas,
  save espelho. Capturas `capturas/mina-01-salao.png`
  … `mina-06-noite.png` (salão/puzzle/arena/boss/
  recompensa/noite). Draw calls medidos com HUD+Nino:
  salão 73, arena 106 (sombra ON, VM).
- Regressões: floresta `--floresta` **15/15** (portal
  aberto, rotas BFS incl. interior do túnel), vilarejo
  `--rapido` **147/147**, kit `--kit-armas` (lendária
  fora da loja, Mochila 33 itens).

Margem honesta: arena em transição de faixas desenha
mais (4 faixas na entrada da arena); frame time/pop-in
só no S24. Sem som novo nesta fase.
