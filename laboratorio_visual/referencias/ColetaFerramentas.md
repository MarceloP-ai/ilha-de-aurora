# Coleta com ferramentas específicas (2026-12-12)

Pedido do Marcelo: "Arvores e minérios só podem ser coletados
com ferramentas especificas".

## Regra aplicada (produção, `scripts/resources.gd`)

| Nó | Exige | Golpes | Rendimento |
|---|---|---|---|
| Palmeira / Coqueiro (árvores de pé) | **Machado equipado** | 1 | +2 Madeira, +2 Folhas |
| Rocha dura (minério) | **Picareta equipada** (já era assim) | 3 | +2 Pedra, +1 Minério |
| Monte de areia | Pá equipada (já era assim) | 2 | +1 Pedra (+1 Sucata de 2 em 2) |
| Tronco caído ("madeira") | à mão (1 com machado) | 2 à mão | +1 Madeira |
| Monte de folhas ("folhas") | à mão (facão: +1 extra de 2 em 2) | 1 | +1 Folhas |
| Pedra comum / Rocha da praia | à mão (2 com picareta) | 3 à mão | +1 / +2 Pedra |
| Sucata | à mão (2 com picareta) | 3 à mão | +1 Sucata |

Sem a ferramenta certa equipada: nem um golpe, nada descontado,
aviso no ecrã — "Precisa de um machado para derrubar a árvore" /
"Precisa de uma picareta para o minério". O botão Coletar
continua a aparecer junto ao nó; o toque dá o aviso.

## Por que troncos e montes de folhas ficaram à mão

Os nós "madeira" são **troncos caídos no chão** e os "folhas"
são **montes de folhas**, não árvores de pé. Se também exigissem
machado, o jogo travava no arranque: o primeiro machado custa
2 Madeira + 2 Pedra e não haveria fonte nenhuma de madeira antes
dele — nem a tocha (2 Madeira + 1 Folhas) nem a cama seriam
possíveis e a cadeia "A primeira noite" quebrava. Com a regra
nas árvores de pé, o arranque é: troncos + pedra à mão → machado
no Livro → palmeiras/coqueiros. Nenhuma receita foi alterada.

Se o Marcelo quiser troncos/montes também travados, o caminho é
mudar a receita do machado para não usar madeira (ex.: pedra +
sucata) — decisão dele, não aplicada.

O facão mantém o papel: corta os montes de folhas com bónus de
+1 folha de 2 em 2 cortes. Pedra comum continua à mão (o pedido
foi minérios, não pedra).

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_coleta_ferramentas.gd`
(Xvfb/opengl3, 1280×720, cena real): recusa à mão e com
ferramenta errada na palmeira e no minério (sem golpes, sem
desconto, aviso certo), derrube com machado (+2/+2, −5
durabilidade), extração com picareta (+2/+1, −18), arranque à
mão (troncos, pedra comum, rocha da praia, sucata, folhas),
bónus do facão e cadeia de missões 0→5 completa pela ordem real.
Captura da recusa junto à palmeira:
`ilha-de-aurora-coleta-recusa-arvore.png`.

Descrições do machado/picareta no Livro e linha do README
atualizadas. Validação no S24 pendente.
