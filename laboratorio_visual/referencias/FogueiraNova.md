# Nova fogueira (folhas do Marcelo, 2026-12-14)

Modelo `386692_33_s13u.jpg` + texturas `386693_34_2wm5.jpg`
("Essa será nossa nova fogueira"), modelo de duas imagens.

## O que mudou

- Construtor partilhado `scripts/fogueira.gd`: fogueira sólida e
  fantasma de posicionamento usam a mesma geometria (o fantasma
  só troca o material pelo verde/vermelho translúcido, sem
  partículas nem luz). O construtor dormente da fogueira original
  em `main.gd` usa o mesmo visual.
- Anel de 12 pedras cinzentas texturizadas (~1,74 m de largura,
  dentro da metade 0,9 da validação), base de cinza, troncos
  cruzados em tenda com casca/madeira e anéis nas pontas,
  carvões escuros — tudo fundido numa malha com atlas 3x2
  (pedra/madeira/casca/brasas/anéis/cinza) = 1 draw call.
- Brasas emissivas no centro (textura da folha).
- Chama pixel animada: 4 planos cruzados com
  `shaders/fogueira_chama.gdshader` (textura da folha a rolar
  numa silhueta de chama em degraus, tremeluzir por tempo e
  escala em `placement.gd`).
- Faíscas (26) e fumaça (12) leves com sprites extraídos da
  folha, sem luz extra.
- Texturas extraídas por `tools/extrair_texturas_fogueira.py`
  para `materiais/texturas/fogueira_*.png` (tileáveis; sprites
  com alfa do papel branco).

## Inalterado

Custo (3 Madeira + 2 Pedra), máx. 2 fogueiras extra, validação/
rotação/mover, colisão (centro + anel), luz omni (0,9 de dia /
2,4 à noite, alcance 5,5/9,5), calor noturno e save. O nível da
Fogueira forte passa também a aumentar luz (+0,6 energia e
+1,0 alcance por nível, mesma fórmula do `day_night.gd`) e
escala da chama (+16%/nível) nas fogueiras colocadas.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_fogueira_nova.gd`
(Xvfb/opengl3 1280x720): 30 verificações OK — fantasma válido
sem partículas/luz, custo exato, malha fundida de 1 superfície,
anel assentado, 4 chamas, colisão centro+anel, faíscas/fumaça/
luz, calor sobe à noite junto à fogueira, Nv3 aumenta o alcance
da luz, save/load repõe fogueira e calor. Headless da cena
principal: 0 SCRIPT ERROR. Capturas dia/noite/fantasma/perto
inspecionadas (chama pixel legível, faíscas a subir; FPS das
capturas é da VM llvmpipe, não do S24).

Validação no S24 pendente.

## Correção do elemento cinza (2026-12-14)

O Marcelo notou um elemento cinza no meio da fogueira. Causa:
o shader da chama usava o render mode inválido
`depth_draw_alpha_prepass`; a compilação falhava
(`SHADER ERROR: Invalid render mode`) e os 4 planos cruzados
caíam no material cinzento padrão — o laranja visível era só
das partículas de faísca. Correção: `depth_prepass_alpha`
(modo válido do Godot 4) + `discard` fora da silhueta da
chama. A sonda passou a verificar o modo válido para não
regredir. Sem binários novos.
