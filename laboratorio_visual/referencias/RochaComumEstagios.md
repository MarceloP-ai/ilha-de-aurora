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

## Rochas à altura do rosto (2026-12-13)

Marcelo: "As rochas devem ter quase o tamanho do
personagem, mais ou menos na altura do rosto" (Nino
~2,5 m, rosto ~2,2 m). Pedra comum escala 2,35 (AABB
2,59 x 2,17 x 2,26 m), rocha da praia 2,50 (AABB
3,18 x 2,30 x 2,98 m) e rocha dura de minério escala
2,65 (topo dos cristais 2,17 m, largura ~2,0 m;
`ESCALA_MINERIO` em desmontagem.gd, mesma escala no
visual e nas peças). Largura proporcional à altura;
estágios, lascas (altura de impacto ~1,1 m) e entulho
escalam juntos. Colisores 2,10 / 2,30 / 1,85: meia-
largura + cápsula do Nino (0,325) = 1,38 / 1,48 /
1,25 m do centro, dentro do raio de coleta de 1,6 m —
o Nino encosta e coleta sem ficar longe. Estáticas em
repouso mantidas. Duas pedras afastadas o mínimo para
não sobrepor vizinhos com o novo tamanho ((-6,5.5) ->
(-5,4), (-3.5,11) -> (-4.5,10); índices/saves iguais).
Sondas atualizadas (aproximação a 1,50 m): rocha comum,
pedras estáticas, coleta/missões, interseções (pares
restantes são os intencionais pré-existentes do
livro/feixe). Capturas `ilha-de-aurora-rochas-rosto-*.png`.
Validação no S24 pendente.

## Nova rocha das folhas modelo+texturas (2026-12-13)

Marcelo forneceu modelo e texturas separados: monte piramidal
de blocos cinzentos em degraus, vista destruida com centro
abatido, amostras face/rachada/musgo/estratos/areia/entulho e
paleta cinzentos/musgo/areia. Extrator
`tools/extrair_texturas_rocha.py` gera seis PNG tileaveis e
`rocha_atlas.png` (3x2) em `materiais/texturas/`.
`scripts/rocha_comum.gd` reconstrói pedra comum e rocha da
praia como monte escalonado texturizado (topos face/rachada,
laterais estratos, juntas baixas musgo, base areia, satelites
e fragmentos entulho), fundido numa superficie com UV por
regiao do atlas (1 draw call/rocha), 8 rumos deterministicos
e malhas em cache por rumo/tamanho/estagio. Altura do rosto
mantida (pedra ~2,21 m de altura AABB, praia ~2,35 m, pegada comprimida a 76% no plano para nao invadir vizinhos), estatica,
colisores 2,10/2,30 e raio de coleta intactos. Estagio 1
separa/rachaduras, estagio 2 abre o topo e abate, golpe
final desmonta em pecas com textura de entulho que assentam
e limpam. Rocha dura de minerio: cristais roxos, 5 golpes e
colisor intactos; base e pecas adotam estratos da folha
tingidos de cinzento-azulado para coesao. Golpes,
rendimentos, durabilidade, indices e saves inalterados; duas pedras afastadas o minimo
((16,-7,5)->(15,6,-7,1), (6,5,2)->(6,9,2)) para o monte
mais largo nao invadir vizinhos. Capturas `ilha-de-aurora-rocha-nova-*.png`.
Validacao no S24 pendente.

## Correcoes S24 (2026-12-13, noite)

Marcelo relatou queda de FPS ao destruir rochas, bug ao
rachar, destruicao a mao indevida e pediu rever a textura
(destruicao aprovada, mantida). Causas: malhas dos estagios
1/2 so construidas no primeiro golpe de cada rumo/tamanho
(VM ~1,8-5,3 ms a frio vs ~0,01 ms em cache) + textura de
entulho carregada no golpe final; abanao rotation.z ate
~0,15 rad e tiras de fratura pretas salientes liam como bug.
Correcoes: fila de pre-aquecimento inclui pedra/rocha da
praia (uma por quadro, desenhada debaixo da ilha);
desmontagem pre-cria/desenha materiais e malhas do entulho
no arranque; abanao da rocha <=~0,035 rad; tiras removidas,
separacao/inclinacao dos estagios reduzidas a metade;
textura revista (margem do atlas 0,045->0,085 contra
sangramento, escala UV 0,42->0,34, musgo so nas juntas
mais baixas). Rochas grandes so com picareta, 3 golpes
(estagios 1/2/final, durabilidade -18); pedrinhas soltas
novas (+1 Pedra a mao, 12 nos no fim da lista, 8 na praia)
dao a pedra inicial (machado 2 + picareta 3 + fogueira 2)
sem soft-lock e sem mudar indices/saves antigos.
Capturas `ilha-de-aurora-rocha-corrigida-*.png`.
Validacao no S24 pendente.
