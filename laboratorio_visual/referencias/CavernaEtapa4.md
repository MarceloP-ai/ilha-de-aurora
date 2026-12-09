# Caverna — Etapa 4 (laboratório)

Protótipo da caverna no laboratório, ligado às ruínas da Etapa 3.
Só no laboratório: nenhum ficheiro de produção foi alterado.
Validação no S24 pendente (tal como os Itens 2–8 e as Etapas 1–3).

## Decisões

- **Estrutura:** `Caverna.tscn` instancia `Ruinas.tscn` (que instancia
  `ExpansaoIlha.tscn`) e constrói o interior em runtime via `caverna.gd`,
  no mesmo padrão das Etapas 2–3. Não é uma cena interior isolada:
  a caverna faz parte do mesmo setor, com as mesmas coordenadas da
  entrada (3.0, −2.0), virada a sul.
- **Tamanho real (desvio registado):** o interior livre é
  **~10 × 6 m** (x −1.95..7.95 = 9.9 m; z −2.05..−7.95 = 5.9 m),
  e não 10 × 8 m como planeado. O planalto só tem 7 m de profundidade
  (z −8..−2) e a base da maquete termina em z = −9; 10 × 8 m ficaria
  fora da base. O piso fica ao nível do chão das ruínas (topo y = 1.0),
  o teto a y = 3.0 (2.0 m de altura livre; o Nino tem 1.7 m).
- **Entrada ao nível do chão:** o jogador entra a andar, sem salto e
  sem rampa. O piso da caverna (topo y = 1.0) está ao mesmo nível do
  chão das ruínas; não há degrau no limiar (> 0.1 m = 0).
  A largura livre da porta é **1.0 m** (faces internas das ombreiras
  x 2.5..3.5) — a Etapa 3 dizia 1.6 m, mas esse era o tamanho da
  BocaEscura; o vão andável real é 1.0 m, o dobro da cápsula do Nino
  (0.5 m).
- **BocaEscura removida:** o nó `BocaEscura` (1.6 × 2.0 × 0.1) e o seu
  colisor foram removidos em `caverna.gd` (runtime, só na instância
  do laboratório). Nada fica a bloquear a entrada; sem colisão
  residual. Confirmado no log de runtime.
- **Casca:** 23 caixas de rocha fundidas num único ArrayMesh
  (paredes, 2 lajes de teto y 3.0..3.5, 5 afloramentos no telhado,
  4 estalactites, 4 estalagmites, baú de pedra), com `material_rocha`
  e cores de vértice cinzentas + variação por vértice (padrão Item 3:
  modo 0 = sem gradiente para afloramentos; modo 1 = gradiente só nas
  faces viradas para dentro, por produto escalar com o centro interior;
  modo 2 = sempre, para estalactites/estalagmites/baú). As faces
  exteriores das paredes foram deslocadas 0.05 m para dentro para
  evitar faces coplanares com as células do planalto (z-fighting).
- **Piso:** laje separada 11 × 0.5 × 6 m, topo exatamente y = 1.0, com
  um GradientTexture2D criado em runtime como albedo (creme na entrada
  → quase preto no fundo). Orientação confirmada por amostragem de
  píxeis: perto da câmara (58,48,42) → meio (50,38,32) → junto ao baú
  (37,25,39); parede do fundo quase preta (3,3,6); teto escuro quente
  (57,42,31).
- **Células da grelha removidas em runtime (só na instância do lab):**
  y = 1: 69 células (66 na pegada x −2..8, z −8..−3 + 3 na porta
  x 2..4, z = −2); y = 0: 66 células. As células y = 0 em z = −2
  foram mantidas como limiar nivelado. 22 instâncias MultiMesh sobre
  a pegada foram escondidas (movidas para y = −100; o MultiMesh
  continua a ser 1 draw call por tipo — só visual).
- **Tochas decorativas:** 3 tochas (paus de madeira fundidos + chamas
  laranja emissivas, energia 2.5), **só EMISSÃO, sem luz**.
- **Recompensa:** baú de pedra em (3.0, −7.6) + 3 fragmentos de cristal
  roxo (emissivos 0.6), 2 ao lado e 1 em cima do baú.
- **Iluminação:** ambiente fraco (o WorldEnvironment global da
  expansão, 0.7 — não pode ser enfraquecido só no interior sem tocar
  no projeto); **2 OmniLights, SEM sombra** (entrada (3.0,2.3,−3.5),
  quente 1.0,0.8,0.55, energia 1.0, alcance 5.0; recompensa
  (3.0,2.3,−7.0), 1.0,0.7,0.4, energia 0.9, alcance 4.5).
  Dentro do limite Mobile de 8 OmniLights por malha. O teto bloqueia
  o sol (sombra), por isso o interior lê-se escuro com poças de luz
  quente.
- **Oclusão (só no laboratório):** 1 OccluderInstance3D (ArrayOccluder3D,
  caixa do volume da caverna x −2.5..8.5, y 1.0..3.5, z −2.5..−8.5).
  Ver medições abaixo — o resultado na VM foi **0 draw calls
  poupadas**; ver a secção de oclusão antes de decidir.

## Colisões (8 caixas simples — só caixas, nada mais)

| # | Nome | Tamanho (m) | Posição |
|---|------|-------------|---------|
| 1 | Piso | 11 × 0.5 × 6 | (3.0, 0.75, −5.5) |
| 2 | Teto | 11 × 0.5 × 6 | (3.0, 3.25, −5.5) |
| 3 | Parede sul (esq. da porta) | 5 × 2.5 × 0.5 | (0.0, 2.25, −2.25) |
| 4 | Parede sul (dir. da porta) | 5 × 2.5 × 0.5 | (6.0, 2.25, −2.25) |
| 5 | Parede norte | 11 × 2.5 × 0.5 | (3.0, 2.25, −8.25) |
| 6 | Parede oeste | 0.5 × 2.5 × 6 | (−2.25, 2.25, −5.5) |
| 7 | Parede este | 0.5 × 2.5 × 6 | (8.25, 2.25, −5.5) |
| 8 | Baú (recompensa) | 1.2 × 1.0 × 0.8 | (3.0, 1.5, −7.6) |

**Como se entra e sai:** entra-se pelo arco das ruínas (abertura
1.5 × 2.4 m), anda-se 1.5 m para norte até à porta da caverna
(abertura livre 1.0 m de largura × 2.0 m de altura, piso ao nível
y = 1.0, sem degrau). Lá dentro o piso é plano até ao baú. A saída
é pelo mesmo caminho, de costas para o baú, sem obstáculos: a porta
é o único vão e está sempre livre. Não há queda nem salto em nenhum
ponto do percurso.

## Otimização das ruínas (feita dentro da Etapa 4, antes da caverna)

- 36 dos 37 blocos das ruínas foram fundidos em **2 ArrayMesh**
  (33 de rocha + 3 de madeira) em `ruinas.gd`, mantendo os **26
  colisores invisíveis**. A BocaEscura ficou separada para a Etapa 4
  a poder remover. A fusão preserva a rotação por bloco (Basis YXZ),
  a variação de desgaste ±5% e a cor por face. Um erro de parse foi
  corrigido no caminho (`Basis.EULER_ORDER_YXZ` não existe — a
  constante global é `EULER_ORDER_YXZ`; enquanto o script falhou,
  a cena correu só como expansão, 149 draw calls).
- Medido na mesma cena/câmara (Ruinas, sombra ON): **341 → 205 draw
  calls (−136, −40%)**, primitivas idênticas (45 948).
- Rótulo redundante "Ruínas — reservado (Etapa 3)" removido de
  `expansao_ilha.gd` (a Etapa 3 está feita; documentado em comentário
  no código): **205 → 203 draw calls (−2)**, primitivas
  45 948 → 45 852 (−96).
- Rótulo redundante "Entrada da caverna — Etapa 4" removido de
  `ruinas.gd` (a cena Caverna tem o seu próprio rótulo
  "Entrada — nível do chão" no mesmo sítio; sobrepunham-se).

## Medições de desempenho (VM, llvmpipe, 1280×720 — NÃO é FPS de telefone)

Sonda: `laboratorio_visual/ferramentas/sonda_etapa4.gd`
(60 frames de estabilização + 30 amostras, mesma cena e mesma câmara).

| Cena / modo | Draw calls | Objetos | Primitivas |
|---|---|---|---|
| ExpansaoIlha (sem ruínas) | 149 | 149 | 40 708 |
| Ruinas, antes da fusão (sombra ON) | 341 | 341 | 45 948 |
| Ruinas, depois da fusão (sombra ON) | 205 | 205 | 45 948 |
| Ruinas, depois da fusão + rótulo removido | 203 | 203 | 45 852 |
| Caverna, vista geral (PSSM 4) | 222 | 224 | 41 044 |
| Caverna, vista geral, antes de remover o rótulo | 224 | — | — |
| Caverna, sombra ortogonal | 129 | — | — |
| Caverna, PSSM 2 splits | 129 | — | — |
| Caverna, PSSM 4 splits | 222 | — | — |

As primitivas caíram de Ruinas (45 852) para Caverna (41 044) porque
135 células da grelha foram removidas e as instâncias escondidas
deixaram de ser submetidas. A caverna soma 5 malhas (casca, piso,
paus das tochas, chamas, cristais) + 3 rótulos, mais os seus passes
de sombra.

### Oclusão (mesma cena, mesma câmara — VM)

| Condição | Draw calls |
|---|---|
| Caverna, vista geral, PSSM 4, oclusão OFF | 222 |
| Caverna, vista geral, PSSM 4, oclusão ON | 222 |
| Caverna, sombra ortogonal, oclusão OFF | 129 |
| Caverna, sombra ortogonal, oclusão ON | 129 |
| Caverna, câmara baixa (10,4,8), oclusão OFF | 220 |
| Caverna, câmara baixa (10,4,8), oclusão ON | 220 |

**Resultado: 0 draw calls poupadas em todas as condições.** O
interruptor foi confirmado (definição do projeto + `root
.use_occlusion_culling = true`, lidos de volta como `true`).

**Experiências de controlo (provam que o mecanismo funciona na VM):**

| Experiência | OFF | ON |
|---|---|---|
| Mínima "atrás" (placa fina entre câmara e 10 cubos), perspetiva | 11 | 1 |
| Mínima "atrás", câmara ortográfica | 11 | 1 |
| Mínima "dentro" (10 cubos dentro de caixa fechada) | 11 | 1 |
| Réplica da caverna (câmara + oclusor exatos, 4 cubos) | 5 | 4 |
| Cubo isolado no centro (3.0, 2.25, −5.5), ON | — | 2 (não cortado) |
| Cubo isolado no fundo (3.0, 2.3, −7.6), ON | — | 2 (não cortado) |
| Cubo isolado no piso (3.0, 0.75, −5.5), ON | — | 1 (cortado) |

Ferramenta de controlo: `laboratorio_visual/ferramentas/teste_oclusao.gd`
(+ `.tscn`). Conclusão: o occlusion culling funciona nesta VM
(renderer Compatibility / opengl3), com câmara ortográfica e com
ocluídos dentro de uma caixa fechada — mas **na geometria da caverna
só o cubo abaixo da caixa oclusora foi cortado; as malhas do interior
não foram**. Hipótese (não provada): o teste de cobertura da AABB
falha para as malhas do interior nesta vista isométrica alta e com
esta caixa oclusora larga e baixa. O interior tem só 5 malhas, por
isso a poupança máxima possível seria ~5 draw calls em 222 (~2%).
**Recomendação: não ativar o occlusion culling para esta caverna;
o ganho medido é zero. Voltar a testar no S24 (renderer Mobile) só
se a caverna crescer para várias salas.**

### Sombras (mesmo setor, mesma câmara — VM)

| Modo do Sol | Draw calls (Caverna, vista geral) |
|---|---|
| Ortogonal | 129 |
| PSSM 2 splits | 129 |
| PSSM 4 splits (padrão do projeto) | 222 |

O passo de sombra domina os draw calls: o Sol usa PSSM 4 splits, por
isso cada bloco é desenhado até 4× na sombra. Ortogonal e PSSM 2 dão
o mesmo número (129) nesta vista — o custo extra do PSSM 4 (+93)
vem dos splits adicionais. **Recomendação (só medir, não alterar
produção): ortogonal ou PSSM 2 poupam ~42% dos draw calls neste
setor na VM; a decisão final é de aspeto e deve ser confirmada no
S24 (Mobile), onde a sombra ortogonal pode ler-se diferente. Não
alterar a luz de produção sem aprovação.**

## Capturas (Xvfb, opengl3)

- `ilha-de-aurora-lab-caverna.png` (vista geral, câmara da cena)
  — MD5 `367e9aa2bb3357c4e218cea0a792fca2` (450 329 bytes)
- `ilha-de-aurora-lab-caverna-entrada.png` (entrada, câmara (10,8,5),
  size 9; a primeira tentativa com a câmara (3,1,0) size 9 saiu
  partida — câmara ao nível do chão, metade inferior a mostrar a
  parte de baixo da base — e foi repetida)
  — MD5 `972112302da86ce57d13f00cb1bdf88f` (721 067 bytes)
- `ilha-de-aurora-lab-caverna-interior.png` (interior, perspetiva
  dentro da caverna (3.0,2.1,−3.0), pitch −0.10, fov 55, a olhar para
  norte; a câmara orto isométrica não serve dentro da caverna porque
  o teto taparia a vista)
  — MD5 `9382441e9d5119a50fa6f4898f6d2465` (145 588 bytes)

Verificado visualmente: interior escuro com a entrada iluminada,
recompensa visível (baú + cristais roxos a brilhar), saída livre,
sem rosa/magenta, sem texturas em falta. O monte da caverna na vista
geral mede (175,196,218) contra a relva do planalto (114,191,144).

## Auditoria (final, 2026-12-09)

- Caverna.tscn, Ruinas.tscn e ExpansaoIlha.tscn, 120 frames cada,
  headless (Xvfb, opengl3): **0 SCRIPT ERROR** em todas. Cada cena
  mostra 1 linha `ERROR: ... ERR_CANT_OPEN` — ver abaixo, não é
  defeito da cena.
- Cena principal (`scenes/main.tscn`), 120 frames, headless:
  **0 SCRIPT ERROR**; a mesma 1 linha `ERR_CANT_OPEN`.
- A linha `ERR_CANT_OPEN` foi identificada: é
  `init_output_device (drivers/alsa/audio_driver_alsa.cpp:97)` —
  o motor não consegue abrir um dispositivo de áudio ALSA nesta VM
  sem hardware de som, e cai para o driver de áudio "dummy"
  ("All audio drivers failed, falling back to the dummy driver").
  Aparece também com **o motor a arrancar sem nenhuma cena**
  (1 ocorrência), por isso é um artefacto do ambiente da VM, não
  um defeito do jogo nem do laboratório. Não afeta a auditoria.
- MD5s de produção verificados (ver relatório): `scenes/main.tscn`
  bdfcac8871f6d30143e528eddaaea025, `scripts/main.gd`
  5e7cd409d310985baa9c8ac8eb802f6a, `mesh_library.res`
  deadbc659c939e04faeb6bab0b366ec0, `shaders/water.gdshader`
  cca0f387439389e6d45bfde7118dec6d, `scripts/nino.gd`
  813f460dc2d3e482fdd0455959272783.
- Nenhum ficheiro fora de `laboratorio_visual/` foi alterado
  (verificação por MD5 + comparação com o remoto). `project.godot`
  está byte a byte idêntico ao ficheiro no GitHub no head 77e5990c
  (SHA-1 `6cc16c78d153565c70c0cd6ce40594cd255c9b08`, diff vazio),
  com `run/main_scene="res://scenes/main.tscn"` e
  `rendering_method="mobile"` confirmados. Nota: o hash
  `dad36651…` registado no resumo da Etapa 4 não corresponde nem
  ao ficheiro local nem ao remoto — provavelmente foi mal registado;
  a comparação direta com o remoto é a prova definitiva e confirma
  o ficheiro intacto.

## Limitações e riscos

- O interior é mais pequeno do que o planeado (10 × 6 m, não 10 × 8 m)
  por causa do planalto e da base da maquete — ver "Decisões".
- O ambiente interior é o global da expansão (0.7) e não pode ser
  enfraquecido só dentro da caverna sem tocar no projeto; o interior
  é escuro sobretudo porque o teto bloqueia o sol, não porque o
  ambiente seja fraco.
- O occlusion culling não poupa nada nesta caverna na VM (ver acima);
  não afirmar que funciona até ao teste no S24.
- A recomendação de sombra (ortogonal/PSSM 2) é só medição na VM;
  o aspeto no Mobile pode diferir e a decisão é do Marcelo.
- O interior ainda não tem gameplay: o baú e os cristais são só
  visuais; não há interação, recolha nem objetivo ligado à caverna
  (isso é a Etapa 5, com aprovação).
- Os números de desempenho são da VM (llvmpipe, software); não são
  FPS de telefone. Nada foi validado no S24.

## Ficheiros

Novos (laboratório):
- `laboratorio_visual/ilha/Caverna.tscn` (338 bytes)
- `laboratorio_visual/ilha/caverna.gd` (19 102 bytes)
- `laboratorio_visual/ilha/caverna.gd.uid` (20 bytes)
- `laboratorio_visual/ferramentas/sonda_etapa4.gd` (4 283 bytes)
- `laboratorio_visual/ferramentas/capturar_caverna_interior.gd` (1 763 bytes)
- `laboratorio_visual/ferramentas/teste_oclusao.gd` (3 036 bytes)
- `laboratorio_visual/ferramentas/teste_oclusao.tscn` (199 bytes)
- `laboratorio_visual/referencias/CavernaEtapa4.md` (esta nota)

Modificados (laboratório):
- `laboratorio_visual/ilha/ruinas.gd` (26 135 bytes) — fusão dos 36
  blocos em 2 ArrayMesh + remoção do rótulo "Entrada da caverna —
  Etapa 4".
- `laboratorio_visual/ilha/expansao_ilha.gd` (20 830 bytes) — remoção
  do rótulo "Ruínas — reservado (Etapa 3)".

## Próximo passo

**Etapa 5 — integração com o HUD** (só com aprovação do Marcelo):
reutilizar `TemaBase.tres` e os ícones existentes para marcador /
objetivo / prompt de interação da caverna; sem botões nem ícones
novos sem necessidade. Antes disso, validação no S24 dos Itens 2–8
e das Etapas 1–4.
