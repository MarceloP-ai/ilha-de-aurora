# Travamentos ao bater nas árvores (bug S24, 2026-12-13)

Relato do Marcelo no S24 (ZIP do head `b227e87f`): "ao bater
nas árvores acontecem pequenos travamentos".

## Causa medida

Sonda `laboratorio_visual/ferramentas/perfil_golpe_arvores.gd`
(VM, CPU): cada golpe não final chamava
`Palmeira/Coqueiro.aplicar_estagio`, que reconstruía a
geometria inteira e fundia tronco+copa em malhas novas
(~5.700 vértices) e ainda criava um `ShaderMaterial` de
vento novo — **~11,4 ms síncronos por golpe**, acima do
orçamento de 8,3 ms/quadro a 120 FPS, mais o upload GPU da
malha nova. O golpe final reconstruía os estágios 2 e 3 na
desmontagem: **~10,5–13,3 ms**. Lascas (0,03 ms), som
(pré-gerado no arranque) e toast não contribuíam.

## Correção

- Cache de geometria e de malhas fundidas por posição+estágio
  em `scripts/palmeira.gd` e `scripts/coqueiro.gd`
  (geometria determinística, ninguém a muta).
- `aplicar_estagio` só troca referências de malhas
  pré-construídas e ajusta o `base_y` do material de vento
  existente — nada é reconstruído nem criado no golpe.
- Pré-aquecimento no arranque: `resources.gd` processa uma
  árvore por quadro nos primeiros instantes
  (`preaquecer` constrói estágios 1/2 + toco e devolve um nó
  com as malhas/materiais reais, desenhado um quadro debaixo
  da ilha para upload GPU e compilação do shader acontecerem
  no arranque). O machado só existe minutos depois.
- Desmontagem usa a malha do toco em cache
  (`malha_toco`) e a geometria em cache.

Visuais idênticos: mesmas malhas, mesmos materiais, mesmo
`base_y` por estágio.

## Tempos antes/depois (VM, mesma sonda)

| Caminho | Antes | Depois |
|---|---:|---:|
| `aplicar_estagio` palmeira/coqueiro | ~11,4 ms | ~0,01 ms |
| Golpe final (desmontagem) | ~10,5–13,3 ms | ~0,06–0,08 ms |
| Lascas | 0,03 ms | 0,03 ms |

Custo movido para o arranque: ~28 ms por árvore,
espalhado um por quadro (8 árvores = 8 quadros).

## Auditoria

- `auditar_palmeira.gd`: 40 OK. `auditar_coqueiro.gd`: 40 OK.
- `auditar_coleta_ferramentas.gd` (missões 0→5): ver commit.
- Headless: 0 SCRIPT ERROR.
- Validação no S24 pendente (novo ZIP).
