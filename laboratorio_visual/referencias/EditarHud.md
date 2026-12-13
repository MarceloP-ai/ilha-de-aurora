# Edição do HUD — reposicionar e redimensionar ícones (laboratório)

Pedido do Marcelo (2026-12-12): "Quero a opção de reposicionar os
icones e redimensionar os icones do hud". Protótipo só no
laboratório (`laboratorio_visual/ui/EditarHud.tscn` +
`editar_hud.gd`, instanciando a `main.tscn` real); produção
intocada. Sonda: `laboratorio_visual/ferramentas/auditar_editar_hud.gd`.

## Pesquisa

| Ferramenta | Licença/custo | Veredicto |
|---|---|---|
| **Control nativo: arrasto por `gui_input` + anchors/offsets + `ConfigFile` em `user://`** | MIT, nativo | **Vencedora.** Reaproveita os botões reais (BotaoCircular + arte marrom/dourada), joystick atual e barra superior; zero dependências; layout normalizado serve 1280×720 e ecrãs largos com stretch `expand`; persistência separada do save do jogo. |
| Gohud já instalado (`GoSurface` arrastável/redimensionável, `GoHudAnchor`, `GoJoystick`) | MIT, já no projeto | **2.º lugar / parcial.** Bom para superfícies e âncoras, mas trocar joystick/botões pelos widgets dele mudava sensação e arte aprovadas; não traz editor de layout do jogador pronto para os nossos Control. Continua útil para área segura/tema, como hoje. |
| TouchKit (joysticks/botões + editor de layout no jogo) | Pago (US$ 2,99), Godot 4.2+ | Rejeitado: pago e substitui os controlos atuais (arte, arco, ações) por um sistema próprio; o editor dele é exatamente a funcionalidade, mas ao custo de trocar a base aprovada. |
| Game UI & HUD Creator (editor visual drag-and-resize) | Pago (US$ 2,96) | Rejeitado: ferramenta de desenho/exportação, não editor dentro do jogo para o jogador; arte/licença externas e integração manual na mesma. |
| Anchors/containers puros (sem editor) | MIT, nativo | Rejeitado como solução sozinha: ótimo para layout fixo responsivo (é o que a produção usa), mas não dá ao jogador arrastar/redimensionar nem persistir escolhas. |

## Desenho do protótipo

- Entrada **"Editar HUD"** nas Configurações. O jogo congela
  (`SceneTree.paused`) e aparecem contornos/alças sobre:
  barra superior (objetivo/relógio/calor/FPS como grupo),
  joystick, Configurações, Mochila e todo o arco
  (Coletar/Confirmar/Cancelar/Dormir/Pular/Agachar/Rotacionar/Luz).
  Contextuais escondidos aparecem só na edição.
- **Arrastar** move; **alça ↘** ou **slider "Tamanho"**
  redimensiona o selecionado; **slider "Todos"** põe a mesma
  escala em todos (ajustes individuais por cima depois).
- **Individual vs grupo do arco:** os dois modos estão no
  protótipo. Individual é livre botão a botão. Grupo move/escala
  o arco inteiro à volta do Coletar, preservando a geometria do
  polegar. Recomendação: **grupo como padrão** (menos formas de
  partir o arco aprovado), individual disponível para quem quer
  liberdade total — decisão do Marcelo.
- **Snap** de 8 px ao centro/bordas da área segura e aos centros
  dos outros elementos, com guias. **Clamp** à área segura
  (margens do Gohud/`DisplayServer` via `IlhaGohud.margins_for`):
  nenhum elemento sai do ecrã nem entra no notch.
- **Escalas limitadas:** botões 70–150% (mínimo ≈47 px nos de
  68 px, acima de alvo de toque inutilizável), joystick 65–130%,
  barra 75–125%.
- **Persistência:** centros normalizados (fração do viewport) +
  escala em `user://ilha_hud_layout_lab.cfg` (produção:
  `ilha_hud_layout.cfg`), separado do save do jogo e das
  definições de som/FPS. Confirmar grava; Cancelar repõe o
  layout de entrada; **Repor padrão** volta ao aprovado.
- Botões redimensionam pelo **tamanho real** (offsets +
  `custom_minimum_size`), nunca por `scale` — o squash de premir
  do BotaoCircular e a arte de face completa continuam a
  funcionar. Joystick/barra usam `scale` no protótipo (raio do
  desenho fixo; barra é HBox de pílulas).
- Toast e dica de posicionar ficam fora (transitórios, posição
  derivada); pílulas da barra movem-se como grupo para não
  partir objetivo/relógio.

## Auditoria

Sonda Xvfb/opengl3 1280×720 sobre a cena real (ver relatório da
sessão): entrada pelas Configurações, jogo congelado, arrasto do
joystick pela alça, resize individual com clamps, grupo do arco
(mover+escalar), escala global, clamp com margens de notch
simuladas, gravar/carregar roundtrip, cancelar, Pular e Coletar
reais depois de movidos/redimensionados, centro normalizado para
1600×720, repor padrão e capturas (edição/jogo/reposto).
Produção intocada (MD5s conferidos na sessão).

## Plano de produção (se aprovado)

1. Mover o gestor para `ui/editar_hud.gd` (ou módulo do
   `hud_novo.gd`), criado pelo `main.gd` depois de todos os
   donos do HUD; botão "Editar HUD" real nas Configurações.
2. Reaplicar o layout **depois** de cada `apply_safe_area`/
   resize dos donos atuais (main/resources/placement/missions/
   livro_templo/hud_novo/inventory), para o personalizado
   vencer sempre sem lutar com o arco/área segura.
3. Parametrizar o raio do joystick (desenho + `get_value`) e
   escalar a barra por fontes/mínimos em vez de `scale`.
4. Ficheiro `user://ilha_hud_layout.cfg` com versão; layout
   inválido/antigo cai para o padrão sem erro.
5. Auditoria completa: missões 0→5, posicionar (Confirmar/
   Cancelar/Rotacionar movidos), Mochila/Configurações,
   Dormir, Luz, save/load do jogo intacto, área segura real
   no S24, ecrã largo e draw calls.

Decisões do Marcelo: padrão grupo vs individual; escala global
sim/não; limites de escala; barra superior editável ou fixa;
toast/dica editáveis ou não.

## Aplicado em produção (2026-12-12)

Aprovado pelo Marcelo ("Sim") com **grupo do arco como modo
padrão** (individual disponível no painel). Gestor em
`ui/editar_hud.gd`, criado pelo `main.gd` depois de todos os
donos do HUD; botão "Editar HUD" real nas Configurações.

- Só elementos **personalizados** são reaplicados por cima dos
  donos: o main chama `reaplicar()` no fim de
  `_apply_safe_area_margins` e o resize reaplica um quadro
  depois (o botão Luz ouve `size_changed` por conta própria).
  Sem personalização, o HUD é exatamente o aprovado e o
  overlay escondido não custa draw calls em jogo.
- Joystick com raio parametrizado (`joystick.gd`
  `set_escala`: raio/manopla/desenho acompanham o tamanho
  real) e barra escalada por fontes/mínimos
  (`hud_novo.gd` `aplicar_rect_barra`/`repor_barra`; a faixa
  de detalhe segue a barra). Nunca `scale`.
- Layout `user://ilha_hud_layout.cfg` versão 1 (centros
  normalizados + escala + personalizado + modo); ficheiro
  inválido/de outra versão cai para o padrão sem erro.
- Cancelar/Repor devolvem os não personalizados aos donos
  (tamanhos base + `_apply_safe_area`) antes de reaplicar os
  personalizados — nenhum elemento fica preso no sítio editado.
- Sonda: `laboratorio_visual/ferramentas/auditar_editar_hud_producao.gd`
  (edição, persistência, botões movidos a funcionar —
  Pular/Coletar/Confirmar/Cancelar/Dormir/Luz —,
  Mochila/Configurações, missões, save/load, ecrã largo).
  Validação no S24 (área segura real/notch) pendente.

## Correção do arrasto touch (2026-12-12, reportado no S24)

O Marcelo reportou que tocar/arrastar qualquer ícone fazia o
elemento saltar para o meio da tela. Causa medida com eventos
reais injetados (`Input.parse_input_event`, ecrã largo
1600x720, sonda `reproduzir_arrasto_hud.gd`): no `gui_input`,
o `InputEventScreenTouch/Drag.position` chega em coordenadas
**locais da alça** (o Viewport transforma o touch para o
controlo), não globais como o `global_position` do rato. O
handler tratava como global: dedo +10/-7,5 moveu o Coletar
+32/+32 até ao clamp do canto; joystick com dedo +60/-40 foi
-28/-75. A sonda antiga emitia `gui_input` de rato diretamente
na alça, por isso nunca viu o bug — só touch real o expõe.

Correção em `ui/editar_hud.gd`: converter touch para global
com `alca.get_global_transform() * position`; ignorar eventos
de rato emulados do touch (`device == -2`) para não
sobrescrever o início do arrasto; ao entrar na edição,
sincronizar os não personalizados com a posição real atual.
Depois: press não move, arrasto segue o dedo passo a passo
(Coletar/Joystick/Pular-grupo/Mochila/Barra), resize por touch
respeita clamp. Persistência inalterada. O protótipo do
laboratório (`laboratorio_visual/ui/editar_hud.gd`) tem o
mesmo defeito latente — não corrigido, é só laboratório.
Validação no S24 pendente; o ZIP enviado antes desta correção
não a contém.
