# Água B enriquecida em produção (2026-12-13)

Marcelo aprovou ("Sim") aplicar o máximo recomendado no
renderer Mobile, a partir da prévia do laboratório
(`AguaOpcoes.md`, opção B) e da pesquisa de teto
(`AguaTetoGodot.md`).

## Implementação

- `scripts/agua_plano.gd` + `shaders/agua_plano.gdshader`:
  plano único subdividido (140x110) a y=0,52 sobre a maquete
  (x -36,5..56,2, z -36,5..36,5) + saia lateral em gradiente
  até y=-1,02. **2 draw calls.**
- Shader: cor raso→profundo por profundidade real
  (`hint_depth_texture`) com absorção Beer-Lambert por canal,
  refração pela textura de tela (`hint_screen_texture`)
  pesada pela transmitância, dois normais em scroll cruzado
  (`nrm_agua`), Fresnel para o céu, glitter do sol nas
  cristas, ondas Gerstner leves de vértice (amplitude total
  ~0,05 m), espuma por profundidade + ruído animado,
  cáusticas no raso e cristas da folha do Marcelo discretas
  (`agua_superficie`). Recorte ao footprint unido ilha+setor
  com fade de borda; terra/objetos à frente do plano são
  descartados por profundidade (ponte/templo lêem certo).
- A cor profunda soma a distância aproximada à margem
  (elipse da ilha + caixa do setor) à profundidade real,
  porque o fundo da maquete é plano (base a y=-1): só a
  profundidade real daria raso em todo o lado.
- Células de água do GridMap **invisíveis** (malha do item 2
  trocada por malha vazia em runtime): colisão 1x4x1, limites
  e validação de posicionamento continuam nas células
  (2.006 células de água, 385 de espuma na ilha principal).
- Células de espuma mantidas na margem, alfa suavizado
  0,55 → 0,34 em runtime (a 0,55 liam como placas brancas
  retangulares sobre o plano contínuo). Plano/saia com
  `render_priority = -1` para a espuma desenhar por cima.
- Dia/noite: o próprio `agua_plano.gd` lê o ciclo
  (`night_factor`/`sunset_factor`, cache de 0,002); o
  `main.gd` já não anima o material antigo das células.
  O shader antigo (`water.gdshader`) fica no repositório
  (modo embed e histórico), sem uso em produção.
- Sem binários novos: texturas reutilizadas da folha da água.
  `mesh_library.res` intacta (a troca de malha é em runtime).

## Performance (guarda Mobile)

1 plano + 1 saia; custo por pixel moderado (depth + screen
texture quebram subpasses no Mobile — penalidade real a
medir no S24, validação pendente). Draw calls VM (llvmpipe,
não é FPS do S24): praia 166, perto 65, panorama 785,
canal/templo 425, entardecer 233, noite 306.

## Auditoria

- `auditar_agua_plano.gd` (novo): 0 erros — nó/plano/saia,
  parâmetros, células invisíveis com colisão intacta, espuma
  mantida, fatores dia/noite no shader, 6 capturas
  (`ilha-de-aurora-agua-plano-{praia,perto,panorama,
  canal-templo,entardecer,noite}.png`, inspecionadas:
  superfície contínua sem padrão por célula, faixa turquesa
  rasa, espuma suave na margem, canal sob a ponte e templo
  sem água por cima, noite azul profundo com vagalumes).
- `auditar_agua_nova.gd` atualizado para a nova arquitetura.
- Ruínas produção, coleta/missões e interseções revalidadas
  (ver relatório da entrega); headless 0 SCRIPT ERROR.
