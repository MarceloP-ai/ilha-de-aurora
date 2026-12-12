# Construção modular — chão, parede, porta, telhado (laboratório)

Pedido do Marcelo (2026-12-12): "Vamos adicionar parede, chão,
telhado e porta para construção, uma regra: primeiro precisa
ter o chão de algum material para poder colocar as paredes e
portas". Protótipo só no laboratório; produção intocada.
A desmontagem de árvores/minérios continua pendente de
aprovação em separado — não foi aplicada aqui.

## Pesquisa

| Ferramenta | Licença | Veredicto |
|---|---|---|
| **Estender o fantasma do placement.gd** (verde/vermelho, grelha 1 m, Confirmar/Cancelar/Rodacionar, custo ao confirmar) + registo por célula/aresta | Já no projeto | **Vencedora.** O jogador já conhece o gesto (Fogueira/Cabana/Cama); a regra do chão é uma validação a mais no mesmo sítio; zero dependências; a porta gira e colide como nó próprio. |
| GridMap novo para as peças (um por camada: chãos, paredes N/O, telhados) | MIT, nativo | **2.º lugar.** Batching bom, mas uma célula guarda um item só (daí as camadas), a porta que abre teria de ser cena à parte na mesma, e o fantasma/validação/custos continuavam por escrever. Fica como otimização futura se as draw calls pesarem. |
| Grid Placement (Chris' Tutorials), 2D+3D, GridMap, sockets de aresta, save/load | Pago (US$ 30; Lite grátis), Godot 4.5–4.7 | Rejeitado: pago, substitui o sistema que já funciona e traz UI própria fora da linguagem do jogo. A ideia de "socket de aresta" é a mesma que o registo por aresta faz aqui. |
| Build Placement Template (flatymen, itch.io) | Pago, Godot 4.3+ | Rejeitado: fantasma/custos/destruir que já temos; integração nova sem ganho. |
| Kits modulares de malhas (snap 1 m, origens na grelha) | Vários/CC0 | Referência de medidas apenas: peças em metros inteiros, parede 0,14–0,25 de espessura, origem na base. As malhas são as nossas (caixas/pirâmide em código, paleta do jogo). |

## Desenho

- **Chão de madeira** (tile 1×1, topo a y=1,06 — laje fina,
  6 cm acima do terreno; o Nino sobe sem saltar, verificado
  y=1,06 dentro de casa). Campo `material` já existe:
  "madeira" agora, "pedra" como evolução futura (mesa).
  Só em terra firme; duplicado recusado.
- **Parede de madeira** (segmento 1 m × 2,6 m numa **aresta**
  de célula; postes nas pontas tapam os cantos). A altura
  subiu de 2,3 para 2,6 na auditoria: o Nino tem 2,21 m e
  batia com a cabeça no lintel da porta.
- **Porta de madeira**: ocupa o mesmo lugar de uma parede
  (a aresta fica ocupada vista dos dois lados), folha com
  pivô que abre para dentro com "interagir" perto dela
  (dica "E / toque: Abrir a porta"), maçaneta dourada.
  Fechada bloqueia, aberta passa — verificado a andar.
- **Telhado de folhas** (pirâmide baixa 1,18 de base com
  beiral; tiles vizinhos leem como palha contínua). Regra
  de apoio: chão na célula E (parede/porta numa aresta OU
  telhado vizinho) — é o que permite fechar o centro de
  uma casa 3×3 depois do perímetro. Com o Nino dentro, os
  telhados esmaecem para alpha 0,15, como o teto da caverna.
- **A regra do chão**: parede/porta só com chão em pelo
  menos uma das duas células da aresta; telhado só com chão
  na célula. Sem chão, fantasma vermelho e motivo
  "Precisa de um chão primeiro" (dica no topo e toast ao
  tentar confirmar), sem desconto nenhum.
- **Fantasma**: mesmo padrão da produção — 2 m à frente do
  Nino; chão/telhado encaixam no centro da célula,
  parede/porta encaixam na **aresta mais perto** do ponto
  alvo; Rodacionar troca a orientação da parede/porta.
  Custo só ao Confirmar.
- **Custos propostos** (básicos, sem mesa; evolução com
  pedra fica para a mesa de trabalho): chão 1 madeira;
  parede 2 madeira; porta 2 madeira + 1 folhas; telhado
  1 madeira + 2 folhas. Casa 3×3 completa (9 chãos,
  11 paredes, 1 porta, 9 telhados) = **42 madeira +
  19 folhas** — bem mais que a Cabana pronta (6 + 4), o que
  é justo para uma casa à medida, mas é decisão do Marcelo.
- **Remover** devolve metade do custo (proposta); chão com
  telhado/paredes em cima não sai (ordem inversa da regra).
  Mover não se aplica a peças modulares: remover e
  reconstruir (proposta).
- **Save**: listas `pisos/paredes/telhados` (célula, aresta,
  material, porta aberta); carregar não cobra e respeita a
  ordem chão → paredes/portas → telhado.
- **Calor**: proposta — dentro de espaço com chão, paredes
  e telhado conta como abrigo para o calor da noite. Não
  implementado no laboratório.
- A **Cabana** pronta continua a existir ao lado disto.

## Protótipo e auditoria

- `laboratorio_visual/ilha/ConstrucaoModular.tscn` instancia
  a `main.tscn` real; `construcao_modular.gd` liga-se ao
  Nino e aos Recursos reais (inventário, spend, toast, som).
- Sonda `auditar_construcao_modular.gd` (Xvfb/opengl3,
  1280×720): **0 erros** — recusas sem chão com motivo e
  sem desconto, chão na água/duplicado recusados, telhado
  sem apoio recusado e centro apoiado nos vizinhos, casa
  3×3 completa com custo exato (42 madeira + 19 folhas),
  aresta ocupada dos dois lados, porta fechada bloqueia
  (z=14,87), aberta entra (y=1,06 sobre o chão), telhado
  alpha 0,15 dentro e 1,0 fora, parede bloqueia por dentro,
  save/load repõe a casa sem cobrar, remover com reembolso
  de metade, fantasma válido/inválido e custo só ao
  confirmar.
- Draw calls no enquadramento da praia: 322 antes, 576 com
  a casa (peças com travessas/postes contam ~117 meshes +
  sombras; VM llvmpipe, não é FPS do S24). Em produção,
  fundir as partes de cada peça numa malha só (como os nós
  de recursos) corta isto para ~30 — registado no plano.
- Headless 120 quadros: 0 ERROR/SCRIPT ERROR. Produção
  intocada (MD5s iguais aos do head `8d45be58`).
- 4 ícones novos no sistema desenhado em código
  (`desenhar_icones_construcao.py`): chão, parede, porta,
  telhado em `laboratorio_visual/ui/icones_guia/` (PNG para
  o pai subir; na produção iriam para `ui/icons/`).

## Plano de produção + decisões

1. Módulo para `scripts/construcao_modular.gd` (ou dentro do
   `placement.gd`), criado pelo `main.gd` como o LivroTemplo.
2. Peças no Livro de Sobrevivência, secção Construção
   (POSICIONAR como Fogueira/Cabana/Cama); catálogo/custos
   no sítio único de `resources.gd`.
3. Validação soma adereços, nós de recursos, construções já
   colocadas e entrada da Cabana (reusar `_validate`), e o
   fantasma usa os botões Confirmar/Cancelar/Rodacionar do
   arco que já existem.
4. Porta entra na arbitragem do "interagir" pelo alvo mais
   perto (como o Livro da Luz); sentido de abertura para
   dentro conforme o lado do chão.
5. Save v2 ganha a secção modular (saves antigos sem ela
   carregam com zero peças); calor dentro de casa fechada.
6. Fundir geometria por peça; auditoria completa (missões
   0→5, coleta, calor, rota, interseções, save antigo).

Decisões do Marcelo: custos (casa 3×3 = 42 madeira +
19 folhas), reembolso de metade ao remover, calor dentro
de casa, telhado esmaecido vs. escondido, e se chão/parede
de pedra nascem já ou só com a mesa de trabalho.
