# Novo visual do Nino — prévia no laboratório

Folha de referência do Marcelo (2026-12-13): explorador voxel,
cabeça grande quadrada, cabelo castanho escuro com volume varrido,
sobrancelhas determinadas, camisa azul clara de manga curta, lenço
laranja, mochila castanha com alças/fivelas/bolsos, cinto com
bolsas, calça cargo azul escura com bainha dobrada, botas
castanhas, relógio no pulso esquerdo.

## Abordagem

Reconstruir as malhas em caixas (`BoxMesh`, materiais planos da
paleta da folha) sob os **mesmos pivôs de produção**
(`CorpoGrupo`, `CabecaGrupo`, `PernaEsquerda/Direita`,
`BracoEsquerdo/Direito`), escondendo as malhas antigas. Nenhum
pivô, colisão, AnimationTree ou API de `nino.gd` muda: a troca em
produção é só visual. Os olhos continuam nos nós
`OlhoEsquerdo/Direito` (o piscar em código escala esses nós),
agora branco + pupila; sobrancelhas grossas inclinadas.

Alternativa considerada: pintar texturas/face em textura —
rejeitada porque a referência é volume voxel (cabelo, mochila,
lenço, bolsas) e textura achataria; caixas mantêm leitura na
câmera ortográfica e combinam com o resto do jogo em caixas.

## Arquivos (só laboratório)

- `laboratorio_visual/personagem/nino_novo_visual.gd` — construtor
  `aplicar(nino)`, 69 caixas novas.
- `laboratorio_visual/personagem/NinoNovoVisual.tscn` +
  `nino_novo_lab.gd` — atual vs novo lado a lado (instâncias reais
  de `scenes/nino.tscn`, escala 1,3).
- `laboratorio_visual/ferramentas/auditar_nino_novo_visual.gd` —
  sonda com capturas e poses via `move()` real.

## Auditoria

- Pivôs idênticos aos de produção (6/6); altura no mundo
  2,50 m vs 2,42 m do atual (cabelo com mais volume; escala da
  Mochila/pedestal preservada); pés no chão.
- Malhas visíveis: 74 no novo vs 31 no atual (+43 draw calls do
  personagem; cena do laboratório 155). Em produção, fundir por
  pivô/material reduz para ~15–20 se o FPS pedir.
- Poses reais: andar anima pernas, agachar, braço da tocha a
  −1,0 rad, salto sobe — tudo pela API atual, sem tocar em
  `nino.gd`. Headless 0 SCRIPT ERROR; produção intacta (MD5s
  conferidos).

## Plano de produção / decisões

1. Mover o construtor para `scripts/` e chamar no `_ready` do
   Nino (ou assar as caixas em `scenes/nino.tscn`); revalidar
   Mochila (pedestal/equipado), livro (braços), deitar/dormir,
   missões e capturas dia/noite.
2. Decisões do Marcelo: expressão determinada (como a folha) ou
   mais amigável; mochila sempre nas costas (visual) ou só quando
   fizer sentido; voxel de arestas vivas ou suavizar para o
   brinquedo arredondado atual.
