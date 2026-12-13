# Teste 2 — modelo duas imagens (monolito, laboratório)

Duas folhas do Marcelo (2026-12-13): folha do modelo (vistas
iso/frente/lado/topo, variante quebrada, detalhe da base) +
folha separada só de texturas (tijolo, painel de glifos,
tijolo com musgo, pedra rachada, piso rachado, entulho no
chão, 3 trepadeiras, friso de glifos, faixa de bronze, paleta).

## Método

- Amostras da folha 2: **241×242 px** (medido por ocupação de
  pixels) vs **144 px** do teste 1 monolítico — 1,67× linear,
  ~2,8× pixels. Extração direta, inset 3 px, 256 px, tileable
  por blend (glifos inteiros), trepadeiras com alfa do fundo
  claro, friso/bronze como tiras 512×42.
- Geometria do teste 1 reutilizada (`monolito2.gd`), com o
  friso de glifos aplicado na cornija do pedestal e a faixa
  de bronze na base — os dois elementos novos que a folha 2
  traz e a monolítica não tinha em condições de usar.
- Paleta: `#a3a194 #8a8778 #626e6e #5f5f53 #b89254 #799048
  #5e7a3f #57743e #a17d4d #927150 #d9d1ba`.

## Comparação vs. monolítico (teste 1)

Nitidez medida (variância do laplaciano da textura extraída):

| Textura | Teste 1 | Teste 2 | Razão |
|---|---:|---:|---:|
| Painel de glifos | 303 | 836 | 2,8× |
| Tijolo de pedra | 104 | 330 | 3,2× |
| Tijolo com musgo | 109 | 294 | 2,7× |

- De perto (captura textura-perto) os glifos lêem nítidos,
  sem o borrão pixelado do teste 1.
- A folha 2 traz elementos que a monolítica não tinha:
  friso de glifos, faixa de bronze, entulho no chão e 3
  variantes de trepadeira.
- Custo: duas imagens para gerar/manter coerentes em vez de
  uma; a folha do modelo sozinha já não basta.

## Auditoria

Sonda `auditar_monolito2.gd` (Xvfb/opengl3 1280×720): 0 erros,
53 colisores, 160 malhas, 7 capturas nos mesmos ângulos do
teste 1. Headless 0 SCRIPT ERROR. Produção intacta (MD5s
conferidos).

## Veredito

Duas imagens ganha em qualidade de textura (~2,7× mais
nítida) e em elementos extra, ao custo de gerar uma segunda
folha coerente. Recomendação: adotar duas imagens para
objetos com detalhe fino (glifos, ornamentos); monolítica
chega para objetos simples.

## Aplicado em produção (2026-12-13, "Aplique no game base")

- Local medido: a praça atual não tinha sítio para a
  plataforma de 6,4 m sem cruzar o feixe (z=4,5 / x=53 /
  z=-3,5) nem tapar bloco/placa/portão; o terraço este do
  templo só cabia a meia escala encostado à borda. O setor
  expandiu para sul (terraço até z=15,9, 153 células, base
  estendida, guarda sul — espelho da expansão norte do
  templo) e o monolito íntegro ficou em escala total em
  (47,5; 10,5), alinhado ao eixo placa/portão, entrada
  pelo vão da muralha sul. Escadas norte a z=6,3 (1,8 m
  livres do feixe); faixa sul andável entre escadas e
  guarda.
- Construtor promovido para `scripts/monolito.gd`, geometria
  fundida por material (11 draw calls); texturas referenciadas
  de `laboratorio_visual/monolito2/texturas/` (já no
  repositório, zero binários novos). Colisores: plataforma +
  escadas cheias (não subíveis), pedestal, obelisco —
  registados nos sólidos da auditoria do feixe (512
  combinações, 0 cruzamentos). Variante quebrada continua
  no laboratório para futuro.
- Auditoria apanhou colisão invisível no terraço novo:
  células de água/espuma antigas a y=-1 (colisão alta, topo
  y=2,5) bloqueavam a terra nova a z=7,0. `main.gd` limpa
  y=-1 nos terraços norte e sul antes de pôr a terra.
  Acesso ao terraço: contornar a muralha sul pelo este ou
  oeste; o vão central é vista para a escada norte.
