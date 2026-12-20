# Casas com telhado

Aplicadas ao jogo base em 2026-12-20, por ordem do Marcelo
("Pode aplicar"), a partir da prévia auditada
`telhados-previa` (média cega 8,57; telhado verde sem o
chevron das bandas e palha a ler menos esteira, melhorias
aplicadas na prévia antes de portar). Stack open-source em
teste separado: ArrayMesh por código + atlas pintado por
código (`scripts/casas_telhado.gd`, atlas 4×4 embutido em
`materiais/texturas/casas_telhado_atlas.b64.txt`).

## Variantes (Livro, depois da Caverna)

| Variante | Custo |
| --- | --- |
| Casa de telha cerâmica | 8 Madeira + 6 Pedra |
| Casa de ardósia | 6 Madeira + 8 Pedra |
| Casa de palha | 8 Madeira + 8 Folhas |
| Casa de tábuas | 12 Madeira + 2 Pedra |
| Casa verde esmaltada | 8 Madeira + 6 Pedra + 1 Sucata |
| Casa mansarda | 10 Madeira + 8 Pedra + 1 Sucata |
| Casa pirâmide de palha | 8 Madeira + 10 Folhas |
| Casa de beiral levantado | 8 Madeira + 6 Pedra + 2 Folhas |

Remover reembolsa metade de cada recurso (arredondado para
baixo), como nas outras construções. Mover é grátis e a
cama dentro acompanha.

## Como funciona

- Casa 4,4×3,6 m, parede 2,5 m, beiral 0,38 m; pegada de
  validação 4,4×3,6 (fundação 4,64×3,84 no espaçamento).
- **Abrigo**: interior vazio 4,04×3,24 m com vão de porta
  real na frente (folha aberta para dentro), piso de
  madeira a +0,07 m do terreno, cama encaixa encostada ao
  fundo e o Nino acorda no corredor. Aquece à noite como
  Cabana/Tenda/Caverna; o lobo contorna a pegada.
- **Fade**: frente, lateral leste e telhado desvanecem
  com o Nino dentro (material opaco fora do fade, shader
  com alfa só durante o fade — lição da Cabana no S24).
- Colisores: 6 caixas de parede; o vão da porta fica
  livre. Telhado sem colisão (acima da cabeça).
- Fantasma verde/vermelho, rotação em 90°, zona de
  entrada livre à frente, save compatível sem mudança de
  versão (kind `casa_telhado_<variante>` em `placed`).
- 2 nós de desenho por casa (corpo + frente/telhado),
  malhas em cache por variante, rim azul da noite.

## Verificação (VM/Xvfb, não é S24)

Auditoria das casas 69/69 (variantes/UV, Livro/custos/ícones,
fantasma inválido/válido com toque real no Confirmar, custo,
6 colisores, interior/cama, fade dentro e opaco fora,
save/load, save antigo sem casas, Mover com a cama, Remover
com reembolso, sem recursos). Atlas export 19/19 (inclui
`casas_telhado` 2048×2048 no APK). Posicionamento geral
256/256. Playtest primeira noite 29/29. Loading 66/67 na VM
lenta (bloqueio de quadros 1705 ms; o CI confirma).

## Limites honestos

- Janelas são pintadas (sem vão nem vidro); a folha da
  porta é fixa aberta, não abre/fecha.
- Sem chaminé funcional nem fumo; interior vazio de
  propósito (cama e o que o jogador posicionar fora).
- Atlas por código segura a nota máxima; folha de
  texturas do Marcelo segue o maior ganho.
- Validação no S24 pendente: toque no fantasma, entrar
  pela porta com o polegar, fade no aparelho, FPS com
  várias casas. Ver `docs/CHECKLIST_S24.md`.
