# Botão de Coletar com arte do Marcelo (teste, 2026-12-12)

Mesmo padrão dos testes do direcional, Pular/Agachar, Mochila e
Configurações: o Marcelo enviou um botão redondo castanho com
rebordo dourado e uma mão a pegar uma pedra ("Vamoa adicionar
esse icone de coletar").

- Imagem enviada: JPEG 1024×1024 com fundo branco (extensão
  .png). Círculo: centro (511; 511,5), diâmetro ~760 px.
- Extraído com máscara circular (inset ~2,5 px, feather ~4 px a
  384 px), fundo transparente fora do círculo, sem franja
  branca — verificado sobre fundo escuro, claro e areia.
- `ui/botao_coletar.png` — 384×384 RGBA (o Coletar é 96×96, os
  outros 68×68; 384 mantém o supersampling ~4× dos 256 dos
  outros), 186.138 bytes, MD5 `c4564d7789c652ad3d7d3554648698b6`,
  mipmaps ligados.
- Ligação: o botão já era `BotaoCircular` com
  `icone_nome = "coletar"` (scripts/resources.gd); bastou
  acrescentar `"coletar": "res://ui/botao_coletar.png"` ao mapa
  `BUTTON_ART` em `ui/botao_circular.gd`, atrás da mesma flag
  `USE_BUTTON_ART`.
- Contexto: o Coletar só aparece com um nó de recurso perto e o
  ícone nunca troca — livro/tochas usam o prompt de texto do
  LivroTemplo, com prioridade ao alvo mais perto (nunca coletar
  e ler no mesmo toque). A arte vale sempre que o botão aparece.
- Face completa 96×96 sem margens, StyleBox só com sombra
  circular (sem anel duplo). Premir: squash 0,90 + deslocamento
  2 px + escurecer arte (modulate 0,82); desativado esbate
  (alfa 0,75). Tamanho, posição no arco (1148,588), alvo de
  toque e ação `interagir` intactos.
- Auditoria: `auditar_botao_coletar.gd` (Xvfb/opengl3, 1280×720)
  — 22 verificações OK, erros=0: coleta real pelo botão (pedra,
  3 golpes à mão, +1 Pedra), prompt do livro no altar com o
  Coletar escondido e coleta do livro completa (desbloqueio uma
  vez), sem sobreposição com Pular/Agachar; headless 120 quadros
  0 ERROR/0 SCRIPT ERROR; draw calls em repouso de dia 421 com e
  sem o botão (sem aumento estrutural).
- Reverter em um passo: `USE_BUTTON_ART := false` em
  `ui/botao_circular.gd` (volta também
  Pular/Agachar/Mochila/Configurações aos ícones desenhados).
  Clone sem o PNG cai para o ícone desenhado automaticamente
  (`ResourceLoader.exists`).
- Validação no S24 pendente: leitura da mão a 96 px e toque
  para coletar junto a recursos.
