# Ruínas — Etapa 3 (laboratório)

Cena: `laboratorio_visual/ilha/Ruinas.tscn` + `ruinas.gd`.
Instancia a `ExpansaoIlha.tscn` (Etapa 2) e constrói as ruínas no
centro reservado (x 0..6, z -1..4). Nenhum ficheiro de produção
alterado; sem shaders novos; água de produção; vento só na vegetação.

## Ajuste 2 — O Nino consegue subir o degrau de 1 m? NÃO, a andar.

Valores reais, lidos de `scripts/nino.gd` + `scenes/nino.tscn`:

- Nino: CharacterBody3D, cápsula r=0,25 h=1,7 em (0, 0,85, 0).
- SPEED 5,0; GRAVITY 20,0; JUMP_VELOCITY 7,5.
- `move_and_slide()` SEM `floor_snap_length` e SEM `floor_max_angle`
  definidos em lado nenhum (grep em `scripts/*.gd` e `scenes/*.tscn`
  devolve 0 ocorrências) — valem os defaults do Godot 4:
  `floor_snap_length = 0,1 m`; `floor_max_angle = 45°`.
- NÃO há nenhuma lógica de step-up.
- Altura máxima do salto: v²/2g = 7,5²/40 = **1,41 m**.

Conclusão: a ANDAR, o Nino NÃO sobe um degrau vertical de 1 m
— nem de 0,5 m (0,5 > 0,1): a parede vertical bloqueia-o e ele
desliza ao encostar. A SALTAR, sim: 1,41 m > 1,0 m, com salto
cronometrado a andar para a borda. A DESCER 1 m, basta andar para
fora da borda e cair (sem dano de queda). Nenhum script de
produção foi alterado.

Solução construída no laboratório (dois acessos ao planalto, y=2,0):

- (a) **Rampa transitável a pé**, a x=-0,7: subida de 1,0 m em
  3,0 m de percurso, inclinação atan(1/3) = **18,4° < 45°**
  (floor_max_angle). Laje 1,2×0,3×3,2 rodada 0,3218 rad sobre X;
  o extremo sul fica ao nível do chão (y=1,0) e o extremo norte
  funde-se com o topo do planalto (y=2,0).
- (b) **Degraus de 0,5 m**, a x=5,5 — SÓ COM SALTO: degrau 1 com
  topo y=1,5; degrau 2 com topo y=2,0, ao nível do planalto,
  encostado à face (z=-1,5). Cada degrau pede um salto de 0,5 m.

## Ajuste 1 — Material de pedra

Paredes, colunas, arco, degraus, rampa e entrada da caverna usam
BoxMesh com `material_rocha.tres` (cinzento 0,45/0,47/0,52) +
vertex colors CINZENTAS (topo +8%, faces quentes/frias, item 3)
— nunca os tiles verde-escuros do GridMap. Resultado: as ruínas
lêem-se como pedra cinzenta nas capturas. **MeshLibrary só de
laboratório: NÃO necessária por agora** — fica como reserva se o
teste no S24 disser que as paredes empilhadas lêem mal. Se um dia
for precisa, conteria 1 tile de rocha (BoxMesh 1×1×1 com
material_rocha) e nada mais; a `mesh_library.res` de produção
continuaria intacta.

## O que foi construído

- Paredes quebradas: oeste (x=0,5, com vão a z=2,5), norte
  (z=-0,5, ladeando o arco), este parcial (x=6,0). Alturas
  0,5–1,5 m — ruína, não muro novo.
- Arco: 2 colunas 0,5×2,4×0,5 + lintel 2,5×0,5×0,6. Vão de
  1,5 m de largura e 2,4 m de altura — o Nino passa a andar.
- Colunas: 1 quebrada (1,2 m) e 1 sozinha (2,0 m).
- Altar (3,0; 2,0): base + laje + pedra de topo.
- Baú de pedra (5,5; 0,5): caixa + tampa.
- Fogueira apagada (1,5; 3,0): anel de 6 pedras + 3 troncos
  cruzados, SEM luz e SEM chama.
- Entrada da caverna (3,0; -2,0), virada a sul: ombreiras +
  lintel, vão de 1,6 m × 2,0 m. Boca escura (pedra quase preta)
  COM colisão — a entrada fica BLOQUEADA até à Etapa 4, porque o
  interior ainda não existe.
- Blocos caídos: 2, rodados (25° e -15°), com colisão.
- Escombros: 12 pedras em MultiMesh (2 chunks de 6), sem colisão.
- Vegetação invasora: 8 tufos + 4 arbustos + 6 flores em
  MultiMesh, com vento 0,7 (só ela leva vento).

## Colisões (26, só caixas BoxShape3D)

Paredes: Oeste_A (0,5×1,2×1,0) em (0,5; 1,6; 0,5); Oeste_B
(0,5×0,6×1,0) em (0,5; 1,3; 1,5); Oeste_C (0,5×1,0×1,0) em
(0,5; 1,5; 3,5); Norte_A (1,0×1,0×0,5) em (0,5; 1,5; -0,5);
Norte_B (1,0×1,5×0,5) em (1,5; 1,75; -0,5); Norte_C
(1,0×0,8×0,5) em (4,5; 1,4; -0,5); Norte_D (1,0×1,3×0,5) em
(5,5; 1,65; -0,5); Este_A (0,5×0,9×1,0) em (6,0; 1,45; 1,5);
Este_B (0,5×0,5×1,0) em (6,0; 1,25; 2,5). Arco: colunas
(0,5×2,4×0,5) em (2,0; 2,2; -0,5) e (4,0; 2,2; -0,5); lintel
(2,5×0,5×0,6) em (3,0; 3,65; -0,5). ColunaQuebrada
(0,5×1,2×0,5) em (5,5; 1,6; 3,5); ColunaSozinha (0,5×2,0×0,5)
em (1,2; 2,0; 0,2). Altar (1,4×0,9×1,0) em (3,0; 1,45; 2,0);
Baú (0,95×0,75×0,65) em (5,5; 1,375; 0,5); Fogueira
(0,9×0,3×0,9) em (1,5; 1,15; 3,0). Entrada: ombreiras
(0,4×2,0×0,6) em (2,3; 2,0; -2,0) e (3,7; 2,0; -2,0); lintel
(2,2×0,5×0,6) em (3,0; 3,25; -2,0); BocaEscura (1,6×2,0×0,1)
em (3,0; 2,0; -2,4). Blocos caídos: (1,0×0,5×0,7) em (1,0;
1,25; 1,5) rodado 25°; (0,8×0,4×0,6) em (4,5; 1,2; 3,2)
rodado -15°. Rampa (1,2×0,3×3,2) em (-0,7; 1,35; -1,0) rodada
18,4°. Degraus: (1,0×0,5×0,5) em (5,5; 1,25; -0,9);
(1,0×0,5×0,4) em (5,5; 1,75; -1,35).

Como se entra na caverna: pelo arco (vão 1,5×2,4 m) e depois
1,5 m para norte até à entrada (vão 1,6×2,0 m). Hoje a boca
escura bloqueia a passagem; na Etapa 4 ela é substituída pelo
interior.

## Ajuste 4 — Ligação setor ↔ ilha principal (PROPOSTA, nada construído)

Contexto: o setor fica concetualmente a leste da ilha; o canal a
oeste do setor (x -10..-8, 3 células) é a água entre os dois. A
terra da ilha principal chega a x=12 (leste), com o morrinho em
(8..9, -3..-2).

- **Opção A — Ponte de madeira** (recomendada para legibilidade):
  ponte de 5 m × 2 m a z=-2, da costa leste da ilha (x≈12) até à
  costa oeste do setor (x≈-7 em coordenadas do setor). Tábuas
  1,8×0,18×0,45 (padrão dos destroços, material_objeto_madeira)
  + postes; 2 colisores de caixa (tabuleiro + guardas opcionais).
  Sem assets novos.
- **Opção B — Passagem de areia** (mais simples e barata): banco
  de areia com 3 células de largura a z=-2, tiles Areia/AreiaClara
  a y=0 com espuma dos dois lados (regra dos 4 vizinhos),
  transitável ao nível do chão, sem construção. Risco: lê-se como
  praia, menos claro como "ligação".
- **Opção C — Trilha pelo sul**: ligar as costas sul (praia sul
  da ilha, z≈12, à costa sul do setor, z 5..7) com caminho de
  areia e pedras de passagem — mais longa e cénica.

Recomendação: B para o protótipo (zero assets novos, mesmas
regras da costa da ilha), A se a ligação deve ler-se como obra
construída. Tudo proposta — `main.tscn` intacta.

## Desempenho (VM, llvmpipe — NÃO é telefone)

Mesma cena, mesma câmara, 60 quadros de estabilização, 1280×720:

| Medição | Draw calls | Objetos | Primitivas |
|---|---:|---:|---:|
| COM ruínas, sombra ON | 341 | 341 | 45.948 |
| SEM ruínas, sombra ON | 149 | 149 | 40.708 |
| COM ruínas, sombra OFF | 108 | — | 12.408 |
| SEM ruínas, sombra OFF | 51 | — | 10.804 |

Delta COM vs SEM (mesmo setor): **+192 draw calls (+129%),
+5.240 primitivas (+13%)**. Decomposição: passagem principal
+57 (37 MeshInstance3D + 8 MultiMesh + 6 Label3D, com o contorno
a contar 2 chamadas por rótulo); passagem de sombras +135 — a
luz Sol usa PSSM 4 splits (`directional_shadow_mode=2`), por
isso cada bloco é desenhado até 4× na sombra. Otimização medida
para depois (não feita agora): fundir os 37 blocos visuais em
1–2 ArrayMesh (padrão do item 5) mantendo os 26 colisores
invisíveis — cortaria o delta principal e o de sombra
proporcionalmente.

## Correções durante a Etapa 3

1. Rótulos sobrepostos no centro (1.ª captura): 7 rótulos sobre
   6×5 m. "Arco" removido; "Altar" movido para (4,3; 2,5; 2,0)
   para não colidir com o rótulo "Ruínas — reservado" da Etapa 2;
   rótulos pequenos reduzidos para 40 px.
2. Enquadramento do close-up: a entrada da caverna ficava no
   limite superior — câmara recentrada em (3, 1, 0), tamanho 9.

## Riscos e limitações

- A rampa é a única subida a pé para o planalto; os degraus
  exigem salto — se o jogo final quiser subida sem salto em todo
  o lado, a rampa é o padrão a repetir.
- O delta de draw calls (+192) é dominado pela sombra PSSM;
  no S24 (Mobile/Vulkan) o custo pode diferir — validar no telefone.
- A boca escura é um tampão temporário; a Etapa 4 substitui-o
  pelo interior da caverna.
- Tudo o que foi medido é VM (llvmpipe); validação no S24 pendente.

## Próximo passo — Etapa 4 (caverna)

`laboratorio_visual/ilha/Caverna.tscn`: interior ~10×8 m ligado
à entrada (3,0; -2,0), paredes e teto com células empilhadas +
adereços BoxMesh, no máximo 1–2 OmniLights + tochas só com
emissão, OccluderInstance3D e occlusion culling só no
laboratório, GradientTexture2D na transição entrada/fundo,
ponto de recompensa ao fundo e saída clara.
