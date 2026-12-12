# Ícones de Pular e Agachar com arte enviada pelo Marcelo (teste, 2026-12-12)

Pedido: "Icones de pular e abaixar" — uma imagem com dois botões
circulares castanhos com rebordo dourado e figura em bloco: à
esquerda a saltar/correr (Pular), à direita agachada (Agachar).
O ficheiro enviado era JPEG 1024×1024 com fundo branco (apesar da
extensão .png), como o do direcional.

## Processamento

- Círculos detetados: centros (279,5; 511,5) e (743,5; 511,5),
  diâmetro 402 px.
- **`ui/botao_pular.png`** (256×256 RGBA, 88.523 bytes) e
  **`ui/botao_agachar.png`** (256×256 RGBA, 87.906 bytes): máscara
  circular com inset de ~2 px e feather de ~3 px, fundo
  transparente fora do círculo, sem franja branca (verificado
  sobre fundo escuro, claro e areia). RGB castanho escuro nos
  píxeis transparentes, para a filtragem/mipmaps não criarem
  halo claro.
- Ambos com `mipmaps/generate=true` no `.import` (redução
  256→68 px sem aliasing).

## Ligação em produção

`ui/botao_circular.gd`: flag `USE_BUTTON_ART := true`, mapa
`BUTTON_ART` por `icone_nome` (pular/agachar). A arte já traz o
anel dourado, por isso ocupa a **face completa** do botão
(68×68, sem as margens de 14 px do ícone desenhado) e o
StyleBox da cena é substituído por um só com a sombra circular
(fundo transparente, sem rebordo) — sem anel duplo, mas com a
sombra dos outros botões do arco.

Estados: premir mantém o squash de escala (0,90) e o
deslocamento de 2 px e escurece a arte (modulate 0,82);
desativado esbate (modulate alfa 0,75) — Pular/Agachar nunca
são desativados no jogo, mas o estado lê-se. Tamanho, posição
no arco, alvo de toque (68×68) e ação do InputMap intactos;
os outros botões mantêm ícone + StyleBox normais.

**Reverter em um passo:** pôr `USE_BUTTON_ART := false` em
`ui/botao_circular.gd` — os ícones desenhados em código
(`ui/icons/icone_pular.png` / `icone_agachar.png`) voltam. Se
os PNGs faltarem num clone (antes do upload), cai para o ícone
normal automaticamente.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_botoes_pular_agachar.gd`
(Xvfb/opengl3, 1280×720): **erros=0** — arte de face completa
nos dois, 68×68, sem sobreposição com Coletar/joystick/entre
si, Nino salta ao premir Pular (y 1,00→2,25), agacha ao segurar
Agachar e levanta ao soltar, ações não ficam presas, estados
premido/desativado lêem-se. Headless 120 quadros: 0 SCRIPT
ERROR. Draw calls no repouso de dia: 395–399 em duas corridas
(antes 396 no mesmo enquadramento — sem aumento).

Capturas: `ilha-de-aurora-botoes-{repouso,pular,agachar,noite}.png`
(fora do repositório, em `~/workspace/godot/`).
