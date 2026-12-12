# Livro da Luz aplicado em produção + auditoria do laboratório

Data: 2026-12-11. Ordem do Marcelo: "Pode aplicar todas as mudanças do laboratório no game base".

## Auditoria do laboratório (o que estava onde)

Já integrado em produção antes desta aplicação: ilha 60×60, setor
ruínas/caverna (+46 X, ponte, fade do teto), cores de vértice nos
blocos, vento na vegetação, MultiMesh, TemaBase no HUD, água
refinada, AnimationTree, texturas v2, palmeiras/coqueiros/rochas
da praia, ciclo de 15 min, pivô no quadril (levantar).

Só no laboratório e aplicado agora: o Livro da Luz + habilidade +
puzzle das tochas (protótipo `laboratorio_visual/ilha/LivroTemplo.tscn`,
commit 8123c544).

Ficou de fora, de propósito: Itens 9–11 (pausados pelo Marcelo),
Item 13 (não começado), layout do protótipo de HUD novo (não
adotado; a Onda 2 migrou só o estilo), ícones AI/Kenney
(rejeitados), bake de LightmapGI (inviável neste ambiente,
decisão em aberto), Puff (adiado para o fim). As restantes cenas
do laboratório são bancadas de teste dos itens já integrados
(terreno, vegetação, shaders, UI, animação) — não há nelas
funcionalidade aprovada por aplicar.

## O que entrou em produção

- `scripts/livro_templo.gd` (novo): controlador adaptado do
  protótipo. `setup(nino, canvas, recursos, main)` chamado pelo
  `main.gd` (nó `LivroTemplo`). Sem teleporte de arranque, sem
  rótulo de laboratório, sem pausar a física da ilha.
- API pública no Nino (`scripts/nino.gd`): `begin_book_pickup(yaw)`,
  `set_book_arms(v)`, `end_book_pickup()`, `is_book_pickup()`.
  Movimento bloqueado, vira para o altar, dois braços a −1,18 rad
  com abertura lateral; tocha (esquerda) e ferramenta (direita)
  acompanham os pivôs e ficam verticais pela compensação que já
  existia. Tronco continua a pivotar no quadril: gap
  tronco/pernas medido 0,000 durante a coleta.
- Interação sem conflito: o prompt só ganha o `interagir` quando
  o alvo do livro/tocha é o mais perto
  (`resources.gd:get_nearest_node_distance()`); um nó de recurso
  mais perto fica com o toque. Nunca coletar e ler ao mesmo tempo.
- Ícone 26 `ui/icons/icone_luz.png` (256×256 RGBA, 28.029 bytes),
  desenhado pelo mesmo sistema em código dos outros 25
  (`tools/desenhar_icones_novos.py`, função `ic_luz`): livro aberto
  turquesa com sol dourado a nascer das páginas. Regenerar os 26
  reproduz os 25 anteriores byte a byte.
- Ranhura definitiva da Luz no arco: segundo anel (260 px) a
  22,5°, entre Criar (0°) e Agachar (45°)
  (`ui/ilha_gohud.gd:arc_centers`, chave `luz`). Nenhuma ranhura
  aprovada muda; folga mínima ~119 px aos vizinhos.
- Save: `abilities/light_unlocked`, `abilities/light_puzzle_step`,
  `abilities/light_puzzle_solved` em `user://ilha_save.cfg`
  (`scripts/save_game.gd`). Saves antigos sem `abilities/*`
  carregam com false/0. Já desbloqueado: livro fica no altar sem
  repetir a coleta, ícone volta ao arco, barreira respeita o
  estado guardado.
- Draw calls: pegadas em MultiMeshInstance3D (19 instâncias,
  1 draw call), símbolos fundidos (1 cada), corpo do livro,
  páginas, capa, tochas e barreira fundidos com cor por vértice.
  Mesmo enquadramento junto ao altar: baseline sem livro 396,
  com livro 410 (+14), pegadas reveladas 410, puzzle resolvido
  411. No laboratório era +39 antes da coleta e +53 revelado.

## Auditoria

Sonda nova `laboratorio_visual/ferramentas/auditar_livro_producao.gd`
(Xvfb/opengl3, 1280×720): 36 verificações OK, 0 erros — sequência
completa (braços/voo/abertura/feixe/toast/fim), desbloqueio uma
só vez, gap tronco/pernas 0,000, ícones 26/26, Luz liga/desliga,
ordem errada repõe, Sol→Lua→Estrela dissolve a barreira, save
`abilities/*` roundtrip real (escreve, lê, carrega, apaga).

Regressões: sonda da praia (missões 0→5, craft Machado/Fogueira/
Cama, posicionamento), Fase 2 (setor, calor, save v2), Fase 9
atualizada (26 ícones, corredor z=0 livre, migração v1→v2),
interseções (ilha principal 0 pares; 25 no total — 20 de
vegetação natural pré-existentes, 4 de vegetação/escombro junto
às tochas do puzzle por AABB, 1 halo intencional do livro),
headless 120 quadros 0 SCRIPT ERROR.

Validação no S24 pendente: leitura do prompt e da animação,
toque no ícone da Luz, partículas/feixe, pegadas de dia e de
noite, FPS.
