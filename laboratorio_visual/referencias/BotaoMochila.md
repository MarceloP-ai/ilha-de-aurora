# Ícone da Mochila com arte enviada pelo Marcelo (teste, 2026-12-12)

Pedido: "Aqui a mochila" — um botão circular castanho com rebordo
dourado e uma mochila de couro, no mesmo estilo do direcional e
dos botões de Pular/Agachar. O ficheiro enviado era JPEG
1024×1024 com fundo branco (apesar da extensão .png).

## Processamento

- Círculo detetado: centro (511; 512), diâmetro ~761 px.
- **`ui/botao_mochila.png`** (256×256 RGBA, 93.187 bytes,
  MD5 `4200688ecd40394f35ce2057fa75a5fa`): máscara circular com
  inset de ~2 px e feather de ~3 px, fundo transparente fora do
  círculo, sem franja branca (verificado sobre fundo escuro,
  claro e areia).
- `mipmaps/generate=true` no `.import` (redução 256→68 px sem
  aliasing).

## Ligação em produção

O botão da Mochila já era um `BotaoCircular` (criado em
`ui/inventory.gd`, `icone_nome = "mochila"`, ação `mochila`), por
isso bastou acrescentar `"mochila": "res://ui/botao_mochila.png"`
ao mapa `BUTTON_ART` em `ui/botao_circular.gd`, atrás da mesma
flag `USE_BUTTON_ART`. A arte já traz o anel dourado, por isso
ocupa a **face completa** do botão (68×68, sem as margens de
14 px do ícone desenhado) e o StyleBox da cena é substituído por
um só com a sombra circular — sem anel duplo.

Estados: premir mantém o squash de escala (0,90) e o
deslocamento de 2 px e escurece a arte (modulate 0,82);
desativado esbate (modulate alfa 0,75). Tamanho, posição
(1186,96, por baixo da barra superior, ao lado de
Configurações), alvo de toque (68×68) e ação do InputMap
intactos; abrir/fechar a Mochila inalterado.

**Reverter em um passo:** pôr `USE_BUTTON_ART := false` em
`ui/botao_circular.gd` — os ícones desenhados em código voltam
(também nos Pular/Agachar). Se o PNG faltar num clone (antes do
upload), cai para o ícone normal automaticamente.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_botao_mochila.gd`
(Xvfb/opengl3, 1280×720): **27 verificações OK, erros=0** — arte
de face completa, 68×68, sem sobreposição com Configurações nem
com a barra superior, Mochila abre ao premir e fecha ao premir
outra vez, abas Tudo/Recursos/Ferramentas com 12/7/5 itens,
ação não fica presa, estados premido/desativado lêem-se.
Headless 120 quadros: 0 SCRIPT ERROR. Draw calls no repouso de
dia: 396 (antes 396 no mesmo enquadramento — sem aumento).

Capturas: `ilha-de-aurora-mochila-{repouso,aberta,noite}.png`
(fora do repositório, em `~/workspace/godot/`).
