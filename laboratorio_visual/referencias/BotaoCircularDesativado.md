# Botão circular desativado — alinhamento tema/cena (recomendação 2)

## A divergência

O estado desativado do botão circular tinha DOIS valores:
- **Tema** (`TemaBase.tres`, `StyleBoxFlat_circ_d`): bg
  (0,45, 0,42, 0,38, 1), rebordo (0,7, 0,65, 0,55), 2 px.
- **Cena** (`scenes/botao_circular.tscn`, `StyleBoxFlat_disabled`):
  bg (0,25, 0,22, 0,2, 0,9), rebordo (0,5, 0,45, 0,38), 3 px.

Os outros estados (normal/hover/pressed) já eram byte-idênticos
nos dois lados. Em produção vence a cena — os botões instanciam
`botao_circular.tscn` com `theme_override_styles`, e o
`BotaoCircular` do tema só existe como referência.

## A decisão (pela captura)

A tarefa pedia para usar o valor do tema, salvo se ele se provasse
errado visualmente. A captura de comparação
(`ilha-de-aurora-botao-desativado.png`) provou que o valor do tema
está errado: o desativado do tema é um círculo cinzento-bege CLARO,
mais claro que o botão normal — lê-se como "selecionado/ativo" e
não como desativado. O valor da cena é escuro e apagado, lê-se
claramente como desativado.

**Decisão: fica o valor da CENA nos dois lados.** O tema foi
corrigido para bg (0,25, 0,22, 0,2, 0,9), rebordo
(0,5, 0,45, 0,38), 3 px. A cena não mudou.

Prova por píxeis (centro do botão, captura depois):
- normal: (97,8, 76,0, 59,6)
- desativado tema: (81,4, 72,6, 66,5)
- desativado cena: (81,4, 72,6, 66,5) — idênticos, e mais
  escuros que o normal.

## Ficheiros

- `laboratorio_visual/ui/TemaBase.tres` — `StyleBoxFlat_circ_d`
  alinhado com a cena.
- `scenes/botao_circular.tscn` — sem alteração (já tinha o
  valor correto).

## Auditoria

- Captura de comparação antes/depois (Xvfb, 1280×720):
  `ilha-de-aurora-botao-desativado.png` (MD5
  `a26bb20a5a7437be9cd442b6861429b1`) e
  `ilha-de-aurora-botao-desativado-depois.png` (MD5
  `2dee6500625b5c5c58de851081ba5c86`).
- A sonda 6C continua a passar com **0 erros** depois da mudança
  (o jogo abre e o tema carrega sem erros).

## Nota

Outros tipos do tema usam o mesmo cinzento claro (0,45, 0,42, 0,38)
nos seus estados desativados — fora do âmbito desta alteração,
que é só o botão circular. Se um dia se alinharem, o mesmo
critério aplica-se: um desativado deve ser mais escuro que o
normal do mesmo botão.
