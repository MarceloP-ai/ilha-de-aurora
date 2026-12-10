# Protótipo de animação do Nino com AnimationTree (laboratório)

## Ferramenta escolhida — e porquê

**AnimationTree + AnimationNodeStateMachine**, por cima de um
AnimationPlayer. É a ferramenta nativa do Godot para misturar
animações com transições suaves:

- O AnimationPlayer sozinho troca de animação com um corte seco.
- O código atual do Nino (`scripts/nino.gd::_animate`) interpola
  tudo à mão, sem máquina de estados — funciona, mas cada nova
  animação (pegar, colocar, golpe, agachar, tremer de frio) é mais
  um `if` com envelopes `sin(p * PI)` e alvos misturados à mão.
- A árvore dá: estados nomeados, transições com tempo de mistura
  (xfade) declarado, e condução por `travel()` ou por condições
  (parâmetros booleanos / floats).

O Tween continua a ser a ferramenta certa para UI e efeitos
rápidos (painéis, fade do teto da caverna) — não compete com a
árvore, que é para o corpo do personagem.

## O que o protótipo contém

- `laboratorio_visual/animacao/AnimacaoNino.tscn` — cena do
  laboratório: instancia o Nino REAL (`res://scenes/nino.tscn`,
  escala 1.3 como na `main.tscn`), chão de areia com o material
  real `res://materiais/material_terreno_areia.tres`, Sol
  direcional com sombras, ambiente e câmara ortográfica isométrica
  (45°/45°, size 5.0) como a do jogo.
- `laboratorio_visual/animacao/animacao_nino.gd` — constrói em
  runtime o AnimationPlayer (3 animações), a AnimationTree
  (máquina de estados) e o piloto automático em ciclo.
- `laboratorio_visual/ferramentas/sonda_animacao.gd` — verificação
  (fase automática + fase manual com passos de 1/60 s).
- `laboratorio_visual/ferramentas/sonda_animacao_perf.gd` — medição
  de draw calls.
- `laboratorio_visual/ferramentas/capturar_animacao_nino.gd` —
  captura o Nino a meio do andar.

Nenhum ficheiro de produção foi alterado. Nenhum shader novo.
Nenhum material duplicado (o chão reusa o material de areia).

## As animações (valores copiados do _animate atual)

Todas as chaves animam os pivôs reais do Nino (`scenes/nino.tscn`):
`PernaEsquerda/Direita`, `BracoEsquerdo/Direito`, `CorpoGrupo`
(rotação/posição/escala), `CabecaGrupo` (rotação) e os olhos
(`scale.y`, piscar). O Nino instanciado não luta com a árvore:
o `_animate` em código só corre dentro de `move()`, que ninguém
chama no laboratório.

| Animação | Duração | Loop | Conteúdo |
|---|---|---|---|
| Parado | 2,0 s | sim | Respiração (CorpoGrupo scale.y 1,00–1,02), olhar ao redor (cabeça rotation.y até 0,25), piscar (olhos 0,15 por 0,12 s), braços quase parados |
| Andar | 0,8 s | sim | Pernas ±0,55 rad em oposição, braços ∓0,55 em oposição, tronco inclinado 0,07 rad, balanço vertical 0,05 m — os mesmos valores do `_animate` atual |
| Pular | 0,7 s | não | Salto: Nino sobe 0,45 m (position.y), pernas encolhidas a -0,9 rad e braços a -0,6 rad (os mesmos valores do `_animate` no ar), estica ao aterrar (scale.y 1,06) e volta |

## Máquina de estados

```
Start ──(xfade 0,0)──▶ Parado
Parado ◀──(0,20 s)──▶ Andar
Andar  ◀──(0,15 s)──▶ Pular
Pular  ──(0,20 s)──▶ Andar
Pular  ──(0,25 s)──▶ Parado
Parado ──(0,15 s)──▶ Pular
```

Tempos de mistura (xfade):

| Transição | Xfade |
|---|---|
| Parado → Andar | 0,20 s |
| Andar → Parado | 0,20 s |
| Andar → Pular | 0,15 s |
| Pular → Andar | 0,20 s |
| Pular → Parado | 0,25 s |
| Parado → Pular | 0,15 s |

Piloto automático do protótipo (demonstração): Parado 2,5 s →
Andar 4,0 s → Pular 1,2 s → Andar 3,0 s → volta ao Parado.
Durante o Andar o Nino desloca-se em pingue-pongue em X (±1,6 m
a 2,0 m/s) e vira para o movimento.

## Como conduzir a árvore a partir de código

```gdscript
var playback := tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
playback.travel("Andar")   # viaja com o xfade declarado
playback.get_current_node() # estado atual ("Parado", "Andar", "Pular")
playback.start("Parado")    # coloca a máquina num estado (ver abaixo)
```

Alternativa por condições (não usada no protótipo, mas pronta):
definir parâmetros na árvore (`tree.set("parameters/andando", true)`)
e pôr cada transição com `advance_condition = "andando"` /
`"not andando"`. O `travel()` é mais direto para 3 estados; as
condições valem a pena quando houver muitos estados (agachar,
pegar, colocar, golpe) e as transições dependerem de vários
sinais ao mesmo tempo.

## Dois defeitos reais encontrados e corrigidos (Godot 4.7.2)

1. **`AnimationNodeStateMachine` não tem `start_node` na 4.7.2**
   (atribuir dá SCRIPT ERROR e aborta o `_ready`). O estado
   inicial é a transição do pseudo-estado `Start` para o primeiro
   estado — por isso existe a transição `Start → Parado`.
2. **A transição `Start → Parado` não dispara sozinha**: a pose
   do Parado já era aplicada, mas `get_current_node()` ficava em
   `"Start"` e o piloto automático nunca saía de lá. Correção:
   `playback.start("Parado")` no `_ready`, depois de
   `tree.active = true`. O primeiro quadro ainda mostra `"Start"`;
   do segundo em diante é `"Parado"`.

## Verificação (VM, Xvfb/opengl3 — NÃO é telefone)

- Cena headless ~30 s: **0 ERROR / 0 SCRIPT ERROR** (só os 3
  avisos pré-existentes de `specular` em `scenes/nino.tscn:8`).
- Sonda `sonda_animacao.gd`:
  - Fase 1 (automática): ciclo completo `Parado → Andar →
    Pular → Andar → Parado`, transições aos tempos exatos
    2,50 s / 6,50 s / 7,70 s / 10,70 s.
  - Fase 2 (manual, passos de 1/60 s): maior salto de rotação
    da perna por passo durante o blend Andar → Pular:
    **0,188 rad** (primeiro passo 0,046 rad), contra 0,046 rad
    por passo no andar estável — **sem corte seco** (um corte
    seria ~1,4 rad num só passo). Retorno ao Parado confirmado.
- Desempenho (VM, Xvfb/opengl3): **128 draw calls, 128 objetos,
  1536 primitivas** na cena do protótipo (Nino + chão + rótulo).
  Em headless o contador devolve 0 — por isso se mediu sob Xvfb.
  O número é só referência da VM (llvmpipe), não é FPS de telefone.
- Capturas (VM): Nino a meio do andar, perna esquerda 0,38 rad.

## Limitações observadas (honestas)

- O chão de areia lê-se quase branco nas capturas da VM — o
  material real `material_terreno_areia.tres` fica muito claro sob
  Compatibility/opengl3 + ambiente 0,7. No S24 (Mobile/Vulkan)
  pode ler-se diferente. Não é defeito da animação; é render da VM.
- O salto do protótipo é "física de mentira" (position.y animado,
  sem gravidade nem colisão). Na produção o salto usa física de
  verdade (`JUMP_VELOCITY 7,5`, `GRAVITY 20,0`).
- O protótipo só cobre Parado/Andar/Pular. Pegar, colocar, golpes,
  agachar, tremer de frio, deitar/acordar e o braço da tocha/
  ferramenta continuam em código (`nino.gd`) e precisariam de
  estados próprios na árvore (ver integração).

## O que a integração na produção exigiria (NÃO feito)

A integração é uma decisão separada, com aprovação do Marcelo.
Tocaria, no mínimo:

1. `scenes/nino.tscn` — acrescentar os nós AnimationPlayer e
   AnimationTree ao Nino (ou criá-los por código no `_ready`).
2. `scripts/nino.gd` — substituir o `_animate` (ou parte dele)
   pela condução da árvore: `travel()` a partir de
   `move_direction`, `is_on_floor()`, `_crouch_held`,
   `_pickup_t`, `_place_t`, `_swing_t`, `_shivering`,
   `_lie_amount` — cada um viraria um estado ou uma condição.
   Manter a lógica dos pivôs seguirem o tronco (o bloco "PIVÔS
   SEGUEM O TRONCO" no fim do `_animate`) ou reproduzi-la nas
   animações — hoje a árvore não move os pivôs com o tronco.
3. Atenção ao braço da tocha/ferramenta (`TORCH_ARM_ROT_X -1,0`):
   é uma pose mantida, não uma animação — na árvore seria um
   estado "Segurar" ou uma camada (AnimationNodeBlendTree com
   blend por cima do andar), senão o braço volta a balançar.
4. Testar de novo tudo o que o `_animate` cobre hoje (acordar,
   pegar, colocar, dormir, agachar, golpes, tremer de frio,
   squash ao aterrar) antes de apagar o código — a árvore não
   pode perder nenhum comportamento.

Recomendação: integrar por fases — primeiro só Parado/Andar/Pular
(como este protótipo), validar no S24, e só depois migrar os
estados especiais um a um.
