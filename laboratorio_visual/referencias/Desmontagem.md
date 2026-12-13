# Desmontagem de árvores e minérios (laboratório)

Pedido do Marcelo (2026-12-12): "As animações das árvores e
minérios ao serem 'quebrados' podem se desmontar não só
sumirem". Hoje o golpe final põe `dying = 0.30` e o visual
encolhe até sumir (`scripts/resources.gd`, `_update_nodes`).
Protótipo só no laboratório; produção intocada.

## Pesquisa (ferramenta primeiro, regra de 2026-12-10)

| Ferramenta | Licença | Veredicto |
|---|---|---|
| **Peças cinemáticas em código** (pool de `MeshInstance3D`, integração própria em `_process`: gravidade, arrasto, ressalto, repouso, encolher) | MIT, nativo | **Vencedora.** As peças são as mesmas primitivas e cores com que o nó foi construído (tronco/copa/cocos fundidos, blocos/cristais da rocha), por isso a desmontagem lê como o mesmo brinquedo. Determinístico a partir da posição, zero colisões com o Nino/terreno, custo limitado pelo pool, sem alocações por quebra. |
| `GPUParticles3D` com malhas no draw pass | MIT, nativo | **2.º lugar / complemento.** 1 draw call por emissor e barato em massa, mas as partículas nascem de um ponto com distribuição aleatória: não reproduzem o tronco a tombar em segmentos, os cocos a quicar nem as folhas a assentarem espalhadas. Bom para lascas/poeira por cima das peças, se um dia se quiser. Nota: `emit_particle` não existe no renderer Compatibility. |
| `RigidBody3D` (blocos físicos) | MIT, nativo | Rejeitado: camadas de colisão, peças a empurrar/bloquear o Nino, tunneling em quedas rápidas, sleep imprevisível e custo de física por peça — muito risco para um efeito de 2 s. |
| `AnimationPlayer` autoral | MIT, nativo | Rejeitado: cada árvore tem rumo/inclinação próprios (semente da posição) e a direção da queda depende de onde o Nino está; tracks autorais não espalham nem assentam no chão. |
| Add-ons de destruição: godot-destruction-plugin (Jummit, MIT, Godot 4.2, último release 2024-06) | MIT | Rejeitado: exige malhas pré-fratutadas no Blender (Cell Fracture) e transforma cada fragmento em `RigidBody3D` — os dois problemas acima, mais uma dependência nova. |
| Smash The Mesh (beta, CSG) / Destructibles CSharp (.NET) | — | Rejeitados: beta com exigência de malhas manifold (CSG) / exige projeto C# com .NET, que o jogo não é. Packs pagos de VFX também fora (custo + arte alheia). |

## Desenho

- **Palmeira (16 peças):** tronco em 3 segmentos de cilindro
  (o do meio com a cor do anel) que tombam para longe de quem
  bateu e se separam; centro da copa cai e quica pouco; 12
  folhas (7 + 5, as mesmas da copa) espalham, flutuam
  (gravidade 3,6, arrasto, queda máxima 1,25 m/s) e assentam
  espalhadas. Geometria replicada de `_build_palmeira`
  incluindo a semente da posição — as peças nascem exatamente
  onde a árvore estava.
- **Coqueiro (19 peças):** igual, mais os 3 cocos, que caem,
  quicam (restituição 0,55) e rolam.
- **Rocha dura/minério (8 peças):** 6 blocos escuros tombam
  para fora e assentam como entulho; os 2 cristais roxos
  saltam mais alto com emissão e brilham no chão.
- **Limpeza:** vida de 1,9–2,4 s; nos últimos 0,35 s cada peça
  encolhe até sumir e volta ao pool. Nenhum resíduo fica no
  mundo, nada bloqueia o movimento (peças sem colisão; o
  colisor do nó já é desligado pelo `collect_nearest`).
- **Pool:** 80 `MeshInstance3D` criadas uma vez, materiais e
  malhas partilhados em cache; se o pool esgotar (muitas
  quebras seguidas), a peça mais antiga é reciclada à força —
  nunca cresce sem limite. Sombras das peças desligadas
  (custo); o assentamento lê pelo contacto com o chão.
- **Golpes não finais (opcional):** 6 lascas pequenas da cor
  do material saltam do impacto (cristal roxo no minério),
  vida 0,8 s, por cima do abanão `rotation.z` que já existe.
  Registado como opcional em produção.
- **Som:** já existe o ruído gerado `"break"` em
  `scripts/sound.gd` (hoje usado quando a ferramenta parte);
  em produção, tocar uma variante no golpe final é trivial —
  não aplicado no laboratório para não tocar em produção.
- Cores das peças escurecidas vs originais: sem o shader de
  vento da copa e com a face de cima a apanhar a luz toda, as
  folhas liam verde-menta e os blocos cinzento claro nas
  primeiras capturas.

## Protótipo

- `laboratorio_visual/ilha/Desmontagem.tscn` — instancia a
  `main.tscn` real.
- `laboratorio_visual/ilha/desmontagem.gd` — pool + peças +
  `desmontar_no(no, pos_nino)` chamado depois do
  `collect_nearest` real (rendimento/toast/colisor são os de
  produção; só se troca o encolher pelas peças).
- `laboratorio_visual/ferramentas/auditar_desmontagem.gd` —
  sonda Xvfb 1280×720 com sequência de capturas.

## Auditoria (2026-12-12)

Sonda: **0 erros** — palmeira 16 peças, coqueiro 19, minério
8, lascas 6+6 nos golpes 1/3 e 2/3 com o nó ainda ativo,
rendimentos inalterados (+2 Madeira +2 Folhas; +2 Pedra +1
Minério), colisores desligados, limpeza completa nas três
quebras e pool de volta a 0 peças ativas. Headless 120
quadros da cena do laboratório e da produção: 0 SCRIPT
ERROR. Draw calls (VM llvmpipe, não é FPS do S24): palmeira
275 antes → 285 durante → 266 depois; minério 441 → 453 →
442. Ou seja, durante a desmontagem são ~+10–12 draw calls
transitórios (peças visíveis menos o nó que saiu) e depois
volta ao normal. Produção intocada (MD5s de `main.tscn`,
`resources.gd`, `sound.gd`, `mesh_library.res`,
`project.godot` iguais aos do head `fd4059d1`).

## Plano de produção (pendente de aprovação)

1. Mover o módulo para `scripts/desmontagem.gd`, criado pelo
   `resources.gd` (ou pelo Main, como o LivroTemplo).
2. No ramo final de `collect_nearest`, para
   palmeira/coqueiro/rocha: chamar `desmontar_no` em vez de
   `dying = 0.30`; os outros tipos mantêm o encolher por
   agora. Lascas nos golpes não finais: decisão do Marcelo.
3. Som de quebra no golpe final (variante do `"break"`).
4. Auditoria completa: missões 0→5, coleta com ferramentas
   específicas, save/load (nó coletado continua coletado, sem
   peças ao carregar), calor, rota do setor, interseções.
5. Extensão futura, se ele quiser: tronco caído, monte de
   folhas, pedra comum, rocha da praia e sucata com o mesmo
   sistema (peças ainda mais simples); lascas de
   `GPUParticles3D` por cima, se o S24 aguentar e ele gostar.

Riscos: peças sem sombra podem ler "a flutuar" em ecrã
pequeno (validar no S24; ligar sombra só nos segmentos do
tronco/blocos é uma linha); quebras muito seguidas reciclam
as peças mais antigas (aceitável, nunca bloqueia); o tempo
de vida (até 2,4 s) pode parecer longo ou curto no telemóvel
— são constantes no topo de cada função.

## Aplicado em produção (2026-12-13) — resistência + desmontagem

Pedido do Marcelo: "As árvores e minérios devem ter
resistência, notei que as árvores caem com uma batida só, e a
animação delas é simplesmente encolher e sumir e mais uma
coisa vamos testar a linguagem em GDScript". Tudo em GDScript
(o projeto já era 100% GDScript; sem C#, sem add-on novo —
o único add-on continua o Gohud).

- **Resistência** (`_hits_needed`, `scripts/resources.gd`):
  palmeira/coqueiro **3 golpes de machado** (antes 1); rocha
  dura **5 golpes de picareta** (antes 3). Abanão cresce com o
  dano acumulado, lascas em cada golpe não final, toast de
  progresso ("Palmeira 2/3", "Rocha dura 4/5"). Durabilidade
  por golpe inalterada: machado -15 por árvore (5×3),
  picareta -30 por rocha (6×5). Economia conferida: machado
  novo (100) derruba 6 árvores (90) = +12 Madeira +12 Folhas,
  mais do que tocha+fogueira+cama+cabana pedem; picareta nova
  parte 3 rochas (90). Outros nós inalterados (tronco 2 à
  mão/1 machado, folhas 1, pedra/sucata 3 à mão/2 picareta,
  areia 2 pá) e mantêm o encolher curto.
- **Desmontagem em produção**: módulo promovido para
  `scripts/desmontagem.gd`, criado pelo `resources.gd` no
  `setup()`; no golpe final de palmeira/coqueiro/rocha,
  `collect_nearest` chama `desmontar_no` em vez de
  `dying = 0.30`, com som `"break"` e vibração maior.
  Palmeira 16 peças, coqueiro 19, minério 8; limpeza em
  ~2,4 s, pool volta a 0, colisor desligado no golpe final.
- **Save/load**: nó desmontado continua coletado e carregar
  não relança peças; `apply_save_data` passou a repor também
  `visual.visible` (a desmontagem esconde o visual — sem isto,
  um save antigo com a árvore ativa repunha corpo/colisor mas
  a árvore ficava invisível).
- **Descrições atualizadas**: machado/picareta em
  `scripts/tools.gd` e `ui/inventory.gd` dizem os golpes;
  README regista resistência + desmontagem.
- **Auditoria**: sonda nova
  `auditar_resistencia_desmontagem.gd` (Xvfb 1280×720, cena
  real) e sonda de coleta/missões
  `auditar_coleta_ferramentas.gd` com expectativas de
  durabilidade atualizadas (missões 0→5). Capturas:
  `ilha-de-aurora-resistencia-lascas-palmeira.png`,
  `ilha-de-aurora-resistencia-desmontagem-palmeira.png`,
  `ilha-de-aurora-resistencia-desmontagem-minerio.png`
  (fora do projeto, em `~/workspace/godot/`).
