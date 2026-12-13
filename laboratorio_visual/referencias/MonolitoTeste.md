# Teste do modelo monolítico — monolito (laboratório)

Folha única do Marcelo (2026-12-13): monolito/obélisco de pedra com
vistas iso/frente/lado/topo, variante quebrada, amostras de textura
(tijolo, painel de glifos, tijolo com musgo, pedra rachada, piso,
piso rachado, trepadeiras, bronze, escombros) e paleta.

## Método testado

1. **Extração direta**: as amostras foram recortadas da própria folha
   (grade regular detectada por ocupação de pixels), inset de 3 px,
   upscale 144→256 px, unsharp leve e tileable por blend de offset
   (exceto painel de glifos, usado inteiro). Paleta amostrada dos
   swatches: `#a09e91 #8c8a7d #5e6c6d #7a8d4d #5c793f #b69254
   #8b6e4e #d6ceb7 #58554c`.
2. **Geometria em código** seguindo as vistas: plataforma em degraus
   6,4 m com escadas e muretas nos 4 lados, pedestal com painéis de
   glifos nas 4 faces, obelisco afunilado (frustum ArrayMesh com UV)
   com painéis de glifos inclinados, piramidion, trepadeiras sprite
   com alfa, escombros. Altura total ~6,1 m (Nino 2,5 m).
3. **Variante quebrada**: topo partido e oco com borda irregular,
   bloco grande encostado, escombros.

## Fidelidade

- Bateu: silhueta e proporções, glifos legíveis e idênticos aos da
  folha (extração), musgo nas juntas, escadas nos 4 lados, topo
  quebrado oco.
- Divergiu: texturas extraídas são 144 px de origem — de perto
  (captura textura-perto) lê pixelado/borrado vs. pintor em código
  a 512 px; trepadeira sprite é plana (folha sugere volume);
  bronze da folha não foi usado (sem lugar óbvio no modelo);
  plataforma um pouco mais larga/baixa que a folha.

## Auditoria

Sonda `auditar_monolito.gd` (Xvfb/opengl3 1280×720): 0 erros,
53 colisores, 144 malhas, 7 capturas nos ângulos da folha.
Headless 0 SCRIPT ERROR. Produção intacta (MD5s conferidos).

## Veredito

O modelo monolítico funciona: uma folha traz geometria, texturas e
paleta suficientes, e a extração direta preserva os glifos melhor
que recriar. Limite: resolução das amostras (144 px) — para produção,
extrair e depois repintar/upscale por cima, ou pedir amostras
maiores na folha.
