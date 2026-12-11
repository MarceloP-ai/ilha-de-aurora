# Varredura Final — Fase 9

Varredura final da integração laboratório → produção (Fases 1–8).
Data: 2026-12-11. Head remoto antes da Fase 9:
`8f168bf6d5230e3d51e9f6a2c7ac90587ce8df66` (Fases 5, 6–8).
Nada foi empurrado para o GitHub nesta fase (o coordenador empurra).

## 1. README

`README.md` atualizado (o resto foi lido na íntegra e mantido):

- **Mapa:** GridMap 72x72 (5.184 células), ilha 60x60 com 2.793 m² de
  terra; setor integrado em `main.tscn` (offset +46 X): ruínas com
  arco e altar, caverna com teto que desvanece, ponte de 10 m a
  y=2,7, limite leste do Nino em 55,0.
- **Visual:** vento na vegetação (força 0,7), cores de vértice nos
  blocos do chão, vegetação da ilha principal em MultiMesh (22
  adereços em 6 MultiMesh).
- **Guardar/carregar:** save v2 documentado — saves v1 ainda
  carregam e migram (posição do Nino ×2,5; âncora da fogueira
  por omissão (6, 2) → (15, 5)).

## 2. Auditoria (`laboratorio_visual/ferramentas/auditoria_fase9.gd`)

Corrida headless, 120 quadros + física: **erros=0, EXIT 0**.

| Verificação | Resultado |
|---|---|
| Adereços ilha principal | 16 corpos de colisão, 0 MeshInstance3D filhos; 6 MultiMesh, 22 instâncias, `use_colors=true` |
| Vento — setor | 9 MultiMesh com vento 0,7 (72 instâncias), 4 sem vento |
| Estrelas | 90 instâncias, invisíveis de dia |
| MeshLibrary | 6 itens; ARRAY_COLOR em Areia, Grama, AreiaClara, GramaEscura; sem cor em Água e Espuma |
| Ilha 60x60 | 5.184 células, terra 2.793 m²; `island_limit_east=55.0` |
| Setor | pos (46,0,0); ponte com tábuas + 5 colisores; CavernaTeto alfa 1,0 fora |
| Spawn / sistemas | Nino em (0,1,0) no chão; missões passo 0 ("Chegar aos destroços do avião"); calor 100,0 de dia; hora 8,15 |
| Ícones | 25 PNG em `ui/icons/` |
| Nós de pedra no corredor z=0 | `RecursoPedra47` em (4,1,0), `RecursoPedra44` em (25,1,0) — registo, não movidos |
| Botão circular desativado | Diverge (tema bg (0.45,0.42,0.38,1) borda 2 px vs cena bg (0.25,0.22,0.2,0.9) borda 3 px) — registado, decisão pendente, não é falha |
| Contagem de nós | MeshInstance3D=288, MultiMeshInstance3D=28, StaticBody3D=136; 6/6 MultiMesh dos adereços |
| Colisão (corpo de prova) | Pedra1: contorna sem penetrar; Arbusto1: para seco a z=-8,13 |
| Save/load v2 | Save em (20,1,-8) calor 73 → load repõe (20,1,-8) e calor 73,0 exatos; save apagado |
| Migração v1 → v2 | Save v1 escrito à mão (Nino (4,1,1), fire_pos (6,2)) → load repõe Nino em (10,1,2,5) e fire_pos (15,1,5); save apagado |
| Calor noturno longe do calor | No spawn, 23h: 98,88 → 88,89 em ~6 s (cai ~10, como esperado) |
| Calor junto à âncora (15,1,5) | 23h: `heat_rate=8,33`, calor fica em 100,0 — a âncora invisível da fogueira original continua a aquecer aí mesmo sem fogueira visível (ver §6) |

## 3. Corrida headless de `main.tscn`, 120 quadros

`godot --headless --path . --quit-after 120 res://scenes/main.tscn`:
**0 ERROR, 0 SCRIPT ERROR, EXIT 0.**

Avisos (não erros, pré-existentes): 3×
`WARNING: Godot 3.x SpatialMaterial remapped parameter not found: specular`
ao carregar a cena — um material guarda um parâmetro legado do
Godot 3.x. Registado no §6; não foi tocado.

## 4. Capturas (`laboratorio_visual/ferramentas/capturar_fase9.gd`)

Xvfb, opengl3, 1280x720, em `~/workspace/godot/`. EXIT 0.
Transforms MultiMesh verificados sob Xvfb: **22/22**,
cores por instância ok: **22/22**. Movimento do vento no
close-up (40 quadros): média 1,13/255, máx. 122,67/255.
Teto da caverna com o Nino dentro: **alfa 0,10** (esperado 0,10).
Todas as 7 imagens foram vistas e conferidas.

| Ficheiro | MD5 | Conteúdo verificado |
|---|---|---|
| `ilha-de-aurora-final-dia.png` | `d02bc596efbbaae1cb2be02d8dbd1da3` | Praia iso 20, 10:56, Nino de pé no spawn, HUD completa |
| `ilha-de-aurora-final-noite.png` | `644f25ff3c1ba5a060603060147fcdf0` | Mesmo plano, 23:24, lua, estrelas, pílula de calor visível |
| `ilha-de-aurora-final-praia.png` | `dee58687b792f2f81e194514fa3c2037` | Praia sul iso 22, 10:16, areia limpa, espuma na costa |
| `ilha-de-aurora-final-ruinas.png` | `d5f9d7d43ef9355b5a9b89fa15353541` | Ruínas iso 16, 10:36, arco, vegetação, ponte ao fundo |
| `ilha-de-aurora-final-caverna.png` | `6d0dfbfec3cd73c5720c8b4aa354c41b` | Câmara do jogo, Nino dentro da caverna, teto desvanecido, cristais e tochas |
| `ilha-de-aurora-final-hud.png` | `c89f2f537b05dce05cddae55f5c9c9bc` | Câmara do jogo, dia, 10:40, Nino no spawn |
| `ilha-de-aurora-final-vento.png` | `dc34fac6c86c739be4007573d6ca930c` | Close-up iso 6 da copa do Arbusto1, 11:56 |

Nota: as capturas foram gravadas primeiro dentro do projeto
(o Godot resolve caminhos relativos para a pasta do projeto) e
movidas para `~/workspace/godot/`; não fica nenhum PNG final
dentro do repositório.

## 5. Sondas

- **Rota** (`sonda_fase2.gd` + `motor_sonda_fase2.gd`, headless):
  **34/34 waypoints, CONCLUÍDA em 2.497 frames, EXIT 0.**
  3 desvios laterais registados (a contornar as pedras de (4,1,0)
  e (25,1,0) no corredor z=0, como desenhado na Fase 2).
- **Missões:** passo 0 no arranque ("Chegar aos destroços do avião").
- **Calor:** ver §2 (dia 100,0; noite cai ~10/6 s longe do calor;
  aquece a 8,33/s junto à âncora (15,1,5)).
- **Save/load:** v2 ida e volta exata (§2); migração v1 → v2 (§2).
- **Ícones:** 25/25 PNG em `ui/icons/`.

## 6. Draw calls (Xvfb, opengl3)

| Plano | Draw calls | Objetos | Primitivas |
|---|---|---|---|
| Dia, câmara do jogo (size 12,5) | 356 | 472 | 241.124 |
| Dia, iso 20 (praia) | 569 | 685 | 272.336 |
| Noite 23h, iso 20 (sem fogueira) | 563 | 679 | 657.160 |
| Noite 23h, câmara do jogo (sem fogueira) | 359 | 475 | 622.924 |
| Praia sul, iso 22 | 538 | 654 | 273.416 |
| Ruínas, iso 16 | 388 | 504 | 154.964 |
| Caverna, câmara do jogo | 357 | 473 | 146.780 |
| Vento close-up, iso 6 | 166 | 282 | 327.728 |

Referência Fase 5: dia iso 20 era 560 dc — agora 569 dc (+9).
Diferença pequena e sem causa atribuída com certeza (nesta
captura o Nino está acordado/de pé e a hora é 10:00, contra o
Nino deitado da Fase 5); fica registado, não é regressão
demonstrada. **Noite + fogueira não foi medida:** numa cena
fresca não há fogueira colocada e a luz da fogueira original é
null desde a 6B — não há plano "noite+fogueira" honesto sem
construir uma fogueira em jogo; fica em aberto.

FPS na VM (llvmpipe): 7–8 FPS, ~133 ms — número da VM, não do
celular; no S24 o jogo já correu a 120 FPS antes das Fases 1–8.

## 7. MD5s finais dos 6 ficheiros de produção

| Ficheiro | MD5 |
|---|---|
| `scenes/main.tscn` | `e800c0f66ce9a95c26b58742cc04a466` |
| `scripts/main.gd` | `7adffff39d345ce71f1b07083c9030e2` |
| `scripts/nino.gd` | `6d6eff667eb9762dcade4532809bcedb` |
| `mesh_library.res` | `2ebe8ca6554a3b2a18676f7fe332f4a2` |
| `shaders/water.gdshader` | `b0c0937ea73cee72aa5504d35f66fc9e` |
| `project.godot` | `1eb0ff4f519ac70a91f958629592a74d` |

Nenhum ficheiro de produção foi alterado nesta fase (a Fase 9 só
leu, auditou, capturou e documentou, exceto o README).

## 8. Ficheiros prontos para push (relativos à raiz do projeto)

- `README.md` (editado)
- `laboratorio_visual/ferramentas/auditoria_fase9.gd` (novo)
- `laboratorio_visual/ferramentas/capturar_fase9.gd` (novo)
- `laboratorio_visual/referencias/VarreduraFinalFase9.md` (novo)

As 7 capturas finais ficam em `~/workspace/godot/` (fora do
repositório, como as anteriores) e NÃO entram no push. O ZIP de
entrega não foi reconstruído, por instrução da tarefa.

## 9. Pontos em aberto (honestos)

1. **Âncora de calor invisível em (15,1,5):** depois da 6B a
   praia começa sem fogueira, mas `resources.gd` mantém
   `FIRE_POS = (15,1,5)` e o calor noturno sobe 8,33/s aí mesmo
   sem nenhuma fogueira visível. A 6C não re-fez as âncoras.
   Não foi alterado — exige decisão (mover a âncora com a
   fogueira colocada, ou só aquecer com fogueira real).
2. **Nós de pedra em (4,1,0) e (25,1,0)** no corredor z=0
   spawn→ponte: a sonda desvia-se (34/34) e o jogador com
   joystick contorna-os; não foram movidos, por instrução.
3. **Botão circular desativado diverge** entre TemaBase
   (`circ_d`) e `scenes/botao_circular.tscn` (cores e borda) —
   decisão pendente desde a Fase 7; o botão renderiza o estilo
   da cena.
4. **3 warnings `specular`** (parâmetro legado Godot 3.x num
   material) em cada arranque headless/Xvfb — 0 ERROR, mas
   fica o ruído; origem do material por identificar.
5. **Noite + fogueira sem medição de draw calls** (§6) — não há
   fogueira numa cena fresca; medir exigiria construir uma em
   jogo.
6. **Dia iso 20: 569 dc vs 560 dc da Fase 5** (+9, causa não
   isolada — ver §6).
7. **Por validar no S24** (pendente do utilizador): tudo o que
   as Fases 1–8 e esta varredura mediram na VM — FPS real,
   relevo dos normal maps, água/glow, vento, ponte, fade do
   teto da caverna e praia limpa.
8. **Intocados por desenho:** bake do LightmapGI, Itens 9–11
   (pausados), Puff (adiado), correção da chama da fogueira
   (adiada), 6C além das coordenadas, estilo retrato.
