# Botão de Configurações com arte do Marcelo (teste, 2026-12-12)

Mesmo padrão dos testes do direcional, Pular/Agachar e Mochila:
o Marcelo enviou um botão redondo castanho com rebordo dourado
e engrenagem dourada ("Aqui esta a engrenagem").

- Imagem enviada: JPEG 1024×1024 com fundo branco (extensão
  .png). Círculo: centro (511; 511,5), diâmetro ~764 px.
- Extraído com máscara circular (inset ~2 px, feather ~3 px a
  256 px), fundo transparente fora do círculo, sem franja
  branca — verificado sobre fundo escuro, claro e areia.
- `ui/botao_configuracoes.png` — 256×256 RGBA, 93.558 bytes,
  MD5 `e3cf1e6ecc8aed64e84e5f1a67a935b8`, mipmaps ligados.
- Ligação: o botão já era `BotaoCircular` com
  `icone_nome = "config"` (scripts/main.gd `_build_settings`);
  bastou acrescentar `"config": "res://ui/botao_configuracoes.png"`
  ao mapa `BUTTON_ART` em `ui/botao_circular.gd`, atrás da
  mesma flag `USE_BUTTON_ART`.
- Face completa 68×68 sem margens, StyleBox só com sombra
  circular (sem anel duplo). Premir: squash 0,90 + deslocamento
  2 px + escurecer arte (modulate 0,82); desativado esbate
  (alfa 0,75). Tamanho, posição (1106,96, abaixo da barra, à
  esquerda da Mochila), alvo de toque e sinal `pressed`
  intactos. Painel (Som, FPS, Reiniciar, Guardar/Carregar,
  Continuar) abre/fecha como antes.
- Auditoria: `auditar_botao_configuracoes.gd` (Xvfb/opengl3,
  1280×720) — 20 verificações OK, erros=0; headless 120
  quadros 0 ERROR/0 SCRIPT ERROR; draw calls em repouso de dia
  397 (auditoria da Mochila no mesmo enquadramento: 396 —
  variação entre corridas, sem aumento estrutural).
- Reverter em um passo: `USE_BUTTON_ART := false` em
  `ui/botao_circular.gd` (volta também Pular/Agachar/Mochila
  aos ícones desenhados). Clone sem o PNG cai para o ícone
  desenhado automaticamente (`ResourceLoader.exists`).
- Validação no S24 pendente: leitura da engrenagem a 68 px ao
  lado da Mochila e toque para abrir/fechar.
