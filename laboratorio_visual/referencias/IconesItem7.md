# Ícones — Item 7: TextureRect + TextureButton

Data: 2026-12-09 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main

## Status

Item 7 implementado e auditado no laboratório; validação no S24 pendente.

## 1. Auditoria dos 25 ícones (todos 256×256, todos usados)

Caminho único no jogo: **textura primeiro**. O `BotaoCircular`
resolve a textura no TextureRect filho `Icone`
(`ui/botao_circular.gd`, `_textura_para` → `res://ui/icons/icone_<nome>.png`,
com cache); `ThemedButtons._draw_icon()` (`ui/themed_buttons.gd`)
põe a textura num TextureRect e só desenha por código quando não
há textura (fallback — nunca fica em branco).

**Não existe nenhum TextureButton no jogo fora do laboratório**
(grep em `scripts/` e `ui/`: 0 ocorrências). O único TextureButton
do projeto vive na cena `ThemeTeste` do item 6
(`texture_normal = icone_mochila.png`).

### Tabela por ícone

| Ícone (ficheiro) | Tamanho | Usado onde (ficheiro:linha) | Via |
|---|---|---|---|
| icone_agachar.png | 256×256 | scripts/main.gd:643 (BotaoCircular "agachar") | TextureRect "Icone" do BotaoCircular |
| icone_calor.png | 256×256 | scripts/warmth.gd:254 (_draw_icon "fogueira" → icone_calor.png); scripts/day_night.gd (relógio, via "calor" n/a) | TextureRect em _draw_icon |
| icone_cancelar.png | 256×256 | scripts/main.gd:579, scripts/resources.gd:918, scripts/missions.gd:392, ui/inventory.gd:1179 (style_button "cancelar") | TextureRect em _draw_icon |
| icone_coletar.png | 256×256 | scripts/resources.gd:711 (BotaoCircular "coletar"); scripts/resources.gd:1441 (mãos vazias) | TextureRect "Icone" / _draw_icon |
| icone_config.png | 256×256 | scripts/main.gd:559, 571 (style_button "config") | TextureRect em _draw_icon |
| icone_confirmar.png | 256×256 | scripts/main.gd:606, ui/inventory.gd:1039 (style_button "confirmar") | TextureRect em _draw_icon |
| icone_criar.png | 256×256 | scripts/resources.gd:729 (BotaoCircular "criar") | TextureRect "Icone" do BotaoCircular |
| icone_dormir.png | 256×256 | scripts/missions.gd:305 (BotaoCircular "dormir"); scripts/missions.gd:371, 378, 385 (style_button "dormir") | TextureRect "Icone" / _draw_icon |
| icone_facao.png | 256×256 | scripts/resources.gd:1014, 1044 (_nb_draw_tool "facao"); scripts/tools.gd (ferramenta) | TextureRect em _nb_draw_tool |
| icone_frio.png | 256×256 | scripts/warmth.gd:250, 252 (_draw_icon "floco" → icone_frio.png) | TextureRect em _draw_icon |
| icone_lua.png | 256×256 | scripts/day_night.gd:393 (relógio, noite) | TextureRect do relógio |
| icone_machado.png | 256×256 | scripts/resources.gd:1044 (_nb_draw_tool "machado"); scripts/tools.gd | TextureRect em _nb_draw_tool |
| icone_mochila.png | 256×256 | ui/inventory.gd:952 (BotaoCircular "mochila"); ThemeTeste (TextureButton) | TextureRect "Icone" / TextureButton (lab) |
| icone_pa.png | 256×256 | scripts/resources.gd:1044 (_nb_draw_tool "pa"); scripts/tools.gd | TextureRect em _nb_draw_tool |
| icone_picareta.png | 256×256 | scripts/resources.gd:1044 (_nb_draw_tool "picareta"); scripts/tools.gd | TextureRect em _nb_draw_tool |
| icone_pular.png | 256×256 | scripts/main.gd:631 (BotaoCircular "pular") | TextureRect "Icone" do BotaoCircular |
| icone_recurso_folhas.png | 256×256 | scripts/resources.gd:660 (_draw_icon "folhas", cápsula) | TextureRect em _draw_icon |
| icone_recurso_madeira.png | 256×256 | scripts/resources.gd:660 (_draw_icon "madeira", cápsula) | TextureRect em _draw_icon |
| icone_recurso_minerio.png | 256×256 | scripts/resources.gd:660 (_draw_icon "minerio", cápsula) | TextureRect em _draw_icon |
| icone_recurso_pedra.png | 256×256 | scripts/resources.gd:660 (_draw_icon "pedra", cápsula) | TextureRect em _draw_icon |
| icone_recurso_sucata.png | 256×256 | scripts/resources.gd:660 (_draw_icon "sucata", cápsula) | TextureRect em _draw_icon |
| icone_rotacionar.png | 256×256 | scripts/placement.gd:707 (BotaoCircular "rotacionar") | TextureRect "Icone" do BotaoCircular |
| icone_sol_dia.png | 256×256 | scripts/day_night.gd:380 (relógio, "sol" → icone_sol_dia.png) | TextureRect do relógio |
| icone_sol_entardecer.png | 256×256 | scripts/day_night.gd:391 (relógio, pôr-do-sol/entardecer) | TextureRect do relógio |
| icone_tocha.png | 256×256 | scripts/resources.gd:1046, 1048 (caderno); scripts/resources.gd:1441 (tocha na mão) | TextureRect em _nb_draw_tool / _draw_icon |

**Ícones não utilizados: 0.** Os 25 ficheiros são todos usados.

### Nomes sem ficheiro PNG (fallback desenhado por código)

`mover` (scripts/placement.gd:736, style_pill), `bussola`
(scripts/missions.gd:288), `retrato` (ui/retrato_nino.gd),
`cama` (ramo "cama" em _draw_icon). `_textura_para()` devolve
null e o desenho por código corre — nunca fica em branco.
Não foram criados PNGs para estes nomes (regra do item 7:
não criar ícones novos sem necessidade).

### Importação dos ícones

Todos os `.import` em `ui/icons/` são `CompressedTexture2D`
com `compress/normal_map=0` (correto — são texturas de cor,
não normal maps), `mipmaps/generate=false`. Confirmado por
amostra (icone_coletar, icone_mochila); os 25 seguem o mesmo
padrão gerado na importação.

## 2. Decisões (padrão do item 7)

1. **Botão circular = Button + TextureRect** (estrutura do
   `BotaoCircular`: Button com styleboxes "BotaoCircular" do
   TemaBase.tres + TextureRect filho "Icone" com 14 px de
   margem). Nunca TextureButton — provado no item 6: o
   TextureButton do Godot 4.7.2 não desenha styleboxes sem
   textura.
2. **TextureButton = só para botão com imagem**: `texture_normal`
   obrigatório; `texture_hover`, `texture_pressed` e
   `texture_disabled` recebem a MESMA textura (não há variantes
   por estado no jogo; um slot vazio cai no `texture_normal`,
   por isso atribuir explicitamente documenta a intenção).
   `ignore_texture_size = true` +
   `stretch_mode = STRETCH_KEEP_ASPECT_CENTERED`.
3. **TextureRect**: `expand_mode = EXPAND_IGNORE_SIZE` +
   `stretch_mode = STRETCH_KEEP_ASPECT_CENTERED` em todos os
   usos do jogo (cápsula, relógio, caderno, Mochila,
   BotaoCircular) — confirmado por leitura do código.
4. **TemaBase.tres do item 6 respeitado**: a cena de teste usa
   o tema da raiz; painel de madeira escura, rebordo dourado,
   botões circulares. Nenhum estilo conflituante criado.
5. **Uso atual = uso padronizado.** A auditoria confirma que o
   jogo já segue o padrão; o item 7 não corrige o jogo, fixa
   o padrão e demonstra-o no laboratório.

## 3. Cena de teste

`laboratorio_visual/ui/IconesTeste.tscn` + `icones_teste.gd`:
grelha com os 25 ícones (TextureRect 44 px + rótulo);
comparação lado a lado — "Uso atual (no jogo)": botões
circulares 96/68 px (um desativado), cápsula de recursos,
fallback desenhado (mover, bússola, retrato, cama); "Uso
padronizado (item 7)": TextureButton só com texture_normal,
TextureButton com os 4 estados (mesma textura), TextureButton
desativado, ícone emoldurado + TextureButton com imagem.

## 4. Auditoria

- 25/25 ícones presentes, 256×256 cada; 0 não utilizados.
- IconesTeste.tscn, ThemeTeste.tscn, HUDTeste.tscn: 0 ERROR /
  0 SCRIPT ERROR (só ALSA, VM sem placa de som).
- Cena principal, 120 quadros: 0 ERROR / 0 SCRIPT ERROR (só
  os 3 WARNINGs `specular` pré-existentes de scenes/nino.tscn:8).
- Ilha principal intacta: main.tscn bdfcac88…,
  main.gd 5e7cd409…, mesh_library.res deadbc65…,
  water.gdshader cca0f387… (MD5s re-verificados).
- Nenhum ficheiro fora de `laboratorio_visual/` alterado
  (só `project.godot` com o timestamp tocado pelo import;
  conteúdo byte-idêntico ao remoto, hash-object dad36651…).

## 5. Limitações e próximos passos

- O jogo não tem nenhum TextureButton em produção; o padrão
  dos 4 slots só existe no laboratório até haver um botão com
  imagem no jogo que precise dele.
- Os 4 nomes sem PNG continuam com fallback desenhado; se um
  dia precisarem de textura, gera-se o PNG no mesmo estilo
  (256 px, volume 3D, brilho de vinil) e o caminho
  "textura primeiro" passa a usá-lo sem tocar no código.
- Próximo passo: item 8, ShaderMaterial (água, vento,
  transparência, brilho e efeitos ambientais).
