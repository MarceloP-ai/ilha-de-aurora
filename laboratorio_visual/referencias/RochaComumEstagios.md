# Rocha comum com estágios de dano (2026-12-13)

Folha de referência do Marcelo ("Essa é a rocha comum de pedra
com todos os estágios até ser destruída"): aglomerado de
blocos cinzentos em degraus, intacta com rachaduras subtis,
depois muito rachada/fraturada, por fim pilha de entulho de
cubinhos e pedrinhas. Paleta de cinzentos com base castanha.

## Aplicado em produção

- `scripts/rocha_comum.gd` (novo): construtor do aglomerado
  (12 blocos em 3 camadas + satélites, fraturas em tiras
  escuras nas faces frente/lado/topo, faixa castanha na base),
  fundido numa só malha com cor por vértice (1 draw call por
  rocha). Variação determinística a partir da posição do nó
  (rumo, tons, jitter iguais em todas as sessões/estágios).
- Aplica-se aos nós `pedra` (16, +1 Pedra, escala 0,60) e
  `rocha_praia` (6, +2 Pedra, escala 0,88 — a mesma rocha em
  versão maior). A rocha dura de minério (`rocha`, cristais
  roxos, 5 golpes de picareta) NÃO muda.
- Estágios trocados a cada golpe em `resources.gd`
  (`_aplicar_estagio_rocha`): à mão (3 golpes) intacta ->
  rachada (blocos separam-se um pouco, rede de fraturas) ->
  muito rachada (separação/inclinação maiores, fragmentos
  aos pés) -> entulho; com picareta (2 golpes) o 1.º golpe
  já a deixa muito rachada. Lascas cinzentas e abanão nos
  golpes não finais, como nas árvores/minério.
- Golpe final: `desmontagem.gd` `quebrar_rocha_comum` —
  14 cubinhos + 6 pedrinhas tombam para fora, assentam como
  pilha de entulho ~2,2 s e limpam (pool), colisor desligado
  logo no golpe final, nada bloqueia. Som de quebra.
- A rocha assenta no chão (sem o balanço vertical dos outros
  nós; mantém pulso de escala e abanão do golpe).
- Inalterado: golpes (3 mão / 2 picareta), rendimentos
  (+1/+2 Pedra), durabilidade, colisores (0,55 / 0,95),
  posições e índices dos nós (saves antigos carregam; golpes
  parciais guardados repõem o estágio de dano no load).

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_rocha_comum.gd`
(Xvfb/opengl3 1280x720, cena real): 16+6 nós, malha fundida,
AABB no chão (pedra 0,66x0,55, praia 1,12x0,81 diagonal),
estágios nos dois caminhos (mão e picareta), lascas, toast,
entulho visível e limpeza total, colisor desligado,
rendimentos +1/+2, durabilidade -12 na picareta, save/load
(parcial repõe estágio, destruída continua coletada, load não
relança entulho). Missões 0->5 revalidadas pela sonda de
coleta; interseções e headless verificados. Capturas:
intacta/rachada/entulho/praia. Validação no S24 pendente.

## Rocha ampliada (2026-12-13)

Marcelo: "Achei a rocha pequena". Escala da pedra comum
0,60 -> 1,00 (1,67x; AABB medido 1,10 x 0,92 x 0,96 m) e da
rocha da praia 0,88 -> 1,25 (1,42x; AABB 1,59 x 1,15 x
1,49 m) — a da praia chega à cintura do Nino (2,5 m).
Colisores acompanham: 0,55 -> 0,90 (altura 0,90) e 0,95 ->
1,35 (altura 1,15), um pouco menores que a diagonal do
visual para o Nino encostar e coletar dentro do raio de
coleta (1,6 m do centro). Escala com fonte única
(`RochaComum.escala_de`), lida também pelo entulho do
`desmontagem.gd`: estágios, fragmentos e pilha de entulho
ampliam juntos. Golpes, rendimentos, posições e saves
inalterados. Sonda atualizada com AABB/colisores novos;
capturas `ilha-de-aurora-rocha-ampliada-*.png`. Validação
no S24 pendente.
