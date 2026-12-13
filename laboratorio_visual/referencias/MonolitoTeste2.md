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
