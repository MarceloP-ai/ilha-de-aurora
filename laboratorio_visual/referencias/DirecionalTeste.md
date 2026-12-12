# Direcional com arte enviada pelo Marcelo (teste, 2026-12-12)

Pedido: "Troque o direcional por esse para fazermos um teste" — imagem
circular: anel castanho escuro com filete dourado e setas
(cima/baixo/esquerda/direita), disco interno claro e botão octogonal
dourado central com gema verde-menta brilhante. O ficheiro enviado era
JPEG 1024×1024 com fundo branco (apesar da extensão .png).

## Processamento

- Círculo detetado: centro (511,5; 511,5), raio 486,5 px.
- **Base** `ui/joystick_direcional.png` (512×512, RGBA): máscara
  circular com inset de ~2 px e feather, sem franja branca. O centro
  onde estava o octógono está **transparente** (pedido do Marcelo,
  2026-12-12: ao mover a manopla, o preenchimento claro lia como fundo
  branco): furo octogonal com a pegada da manopla a 96% (219 px na
  textura, para não espreitar anel transparente em repouso), borda com
  feather de ~3 px e RGB castanho escuro nos píxeis transparentes,
  para a filtragem/mipmaps não criarem halo claro. Comparado com um
  centro semitransparente sobre areia/relva/fundo escuro — o totalmente
  transparente leu melhor e foi o escolhido.
- **Manopla** `ui/joystick_manopla.png` (256×256, RGBA): o octógono
  central recortado por segmentação de cor (distância à cor uniforme
  do disco), para se mover como a manopla. Cortar o octógono em vez
  de pôr uma manopla simples por cima evita duplicar o botão central
  da arte.
- Ambos com `mipmaps/generate=true` no `.import` (redução 512→220 e
  256→98 px sem aliasing).

## Ligação em produção

`ui/joystick.gd`: flag `USE_IMAGE_ART := true`. Base desenhada a
220×220 px (RADIUS 110), manopla a 98×98 px (proporção do octógono
na arte) centrada em `center + _knob_offset`. Comportamento de
entrada intacto: mesmo raio de arrasto, mesmo `get_value()`, mesmo
soltar, mesmo multitouch (nada mudou fora do `_draw`).

**Reverter em um passo:** pôr `USE_IMAGE_ART := false` em
`ui/joystick.gd` — o desenho em código (areia/folha/madeira) ficou
intacto por baixo da flag. Se os PNGs faltarem num clone (antes do
upload web-UI), o joystick cai para o desenho em código
automaticamente (`ResourceLoader.exists`).

Nota: a arte é opaca, ao contrário da base antiga semitransparente —
tapa mais o mundo no canto inferior esquerdo. Se incomodar no S24,
modular o alfa no `draw_texture_rect` é uma linha.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_direcional.gd`
(Xvfb/opengl3, 1280×720): arte carregada, 240×240, sem sobreposição
com painel de prioridades nem botões do arco, valor cima (0,−1),
diagonal com clamp |v|=1, soltar volta a zero, Nino anda nas 4
direções + diagonal e para ao soltar, capturas
repouso/cima/diagonal/noite, draw calls no spawn de dia.
