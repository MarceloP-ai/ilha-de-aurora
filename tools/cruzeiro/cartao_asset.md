# Cartão do asset — Bote e destroços do cruzeiro

Produção 2026-12-16 pelo ciclo novo aprovado pelo Marcelo, sem ZIP. GLB em modelos/cruzeiro/ sem texturas embutidas; atlas partilhado materiais/texturas/cruzeiro_atlas.png (gerar_atlas.py). Nino de 2,59 m como régua. Frente em −Z no Godot, pivô no centro da base (porta do contêiner com pivô na dobradiça), sem luzes/câmeras e sem transparência.

| Peça | Classificação | Dimensões medidas (m) | Triângulos | Orçamento |
|---|---|---|---:|---:|
| bote_salva_vidas.glb | organico (Blender por script) | 1.64 × 3.2 × 0.902 | 740 | 900 |
| casco_cruzeiro.glb | organico (Blender por script) | 4.933 × 1.737 × 3.427 | 1072 | 1400 |
| conteiner.glb | reto/montavel (codigo parte a parte) | 2.52 × 2.558 × 2.61 | 660 | 900 |
| caixa_suprimentos.glb | reto/montavel (codigo parte a parte) | 1.21 × 1.21 × 1.1 | 276 | 400 |
| barril.glb | reto/montavel (codigo parte a parte) | 0.737 × 0.756 × 0.99 | 172 | 300 |
| boia.glb | prop (Blender por script) | 1.214 × 1.214 × 0.277 | 240 | 300 |
| ancora.glb | prop (Blender por script) | 1.406 × 0.235 × 1.192 | 468 | 500 |

Conjunto: **3628 triângulos**. Setores medidos em produção na auditoria tools/auditar_cruzeiro.gd, abaixo dos 60.000; não é FPS do S24.

## Destinos de textura

BoteLaranja (tubo/fundo), CascoBranco (faixas, casco superior, boia), CascoAzul (casco inferior, contêiner), MadeiraClara (bancos, remo, caixa), MetalEnferrujado (vigias, guarda-corpo, molduras, barril, âncora), ColeteLaranja (colete, boia), Corda, InteriorEscuro, VigiaQuebrada, Musgo e AreiaMolhada. Ferrugem suavizada na extração: casco branco 14,9% → 7,3% de pixels quentes, metal 21,9% → 1,0%.

## Colisores propostos

- bote_salva_vidas.glb: caixa 1,45 x 0,75 x 3,0 m (Godot), interior livre para o Nino deitado
- casco_cruzeiro.glb: caixa 4,7 x 3,2 x 1,6 m (Godot)
- conteiner.glb: caixa 2,4 x 2,6 x 2,4 m (Godot); porta com pivo na dobradica
- caixa_suprimentos.glb: caixa 1,1 m
- barril.glb: cilindro r=0,36 m, h=0,95 m
- boia.glb: caixa 1,1 x 0,35 x 1,1 m deitada na areia
- ancora.glb: caixa 1,05 x 1,2 x 0,3 m

Nota: dimensões do contêiner são do corpo; com a porta aberta o conjunto avança cerca de 1,0 m para a frente. Colocações e áreas reservadas em scripts/cruzeiro.gd.
