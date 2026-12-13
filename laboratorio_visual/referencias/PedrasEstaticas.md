# Pedras e minérios estáticos (2026-12-13)

Pedido do Marcelo: "eu quero as pedras e minérios estaticos".

## O que animava

Em `scripts/resources.gd` (`_update_nodes`), todos os nós ativos
tinham animação ociosa para se lerem coletáveis:

- **Pedra comum e rocha da praia**: já assentavam no chão
  (`position.y = 0`), mas **pulsavam ±3% na escala**.
- **Rocha dura de minério**: **flutuava** (`y = 0,10 ± 0,06`)
  e pulsava ±3%.

## Correção

Os três tipos (`pedra`, `rocha_praia`, `rocha`) ficam com
`position.y = 0` e `scale = 1` fixos em repouso. Os outros nós
(madeira, folhas, sucata, areia, árvores) continuam a balançar.
O abanão do golpe (`rotation.z`), as lascas, os estágios de
dano e a desmontagem são feedback de interação e mantêm-se.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_pedras_estaticas.gd`
(Xvfb/opengl3 1280x720): transformações de todos os nós de
pedra/praia/minério amostradas com 5 s de intervalo e idênticas
(y=0, escala 1, rotação 0), com um tronco testemunha a continuar
a balançar; golpe na pedra racha (estágio 1) com abanão; minério
recusa sem picareta e destrói em 5 golpes com +1 Minério;
save/load repõe parcial e coletado. Validação no S24 pendente.
