# Ícones da folha nova (48)

Ordem do Marcelo (2026-12-30): recortar a folha gerada
(grade 6×8) e aplicar no HUD, mochila, loja e status.
Em 2026-12-31 ele trocou a folha de fundo preto (`438208`,
com pontinhos de seleção que deixavam pedaços no contorno)
pela de **fundo branco puro** (`438283`).

- **Recorte**: `tools/gerar_atlas_icones_folha.py` — alpha por
  flood-fill do fundo branco conectado às bordas (brancos
  internos como lâmina, olho e mostrador do relógio não
  viram buraco), feather de borda, despill do branco sem
  halo, bolsos de fundo cercados abertos só nos ícones da
  lista `BURACOS` (arco, aljava, pá, tesoura, pescar, fruta,
  balde), minérios com fecho morfológico, normalização para
  112 px em célula de 128, atlas 768×1024 com RGB
  quantizado a 256 cores **preservando o alpha** (quantizar
  o RGBA espalhava fragmentos), 663 KB em
  `materiais/texturas/icones_folha_atlas.png.b64.txt`
  (entra no export pelo `include_filter="*.b64.txt"`).
  Fragmentos de alpha ≤14 px por célula: 19 na folha preta
  → 2 na branca (pedaços legítimos da corda do arco).
- **Prioridade**: `ui/icones_hud_dados.gd` serve a folha nova
  nos nomes que ela cobre; nomes só da folha antiga (noite,
  fechar, cancelar, respirar, alvo, nível, foto, loja,
  direcional do joystick) continuam nela.
- **Mapeamento**: vida/energia/moedas e relógio (a bússola
  da folha marca dia/hora); botões redondos de ação
  (atacar, bloquear, esquiva, interagir, agachar, construir,
  mochila, config, furtivo, tosquiar, cortar, minerar);
  itens reais da mochila por `HudEnxuto.ICONES_ITENS`
  (armas, ferramentas, picareta lendária, recursos,
  minérios, lã, couro, carnes, comida, plantação); loja do
  diálogo com ícone do item à venda pelo nome da opção.
- **Tesoura**: o item usa o botão redondo de tosquiar
  (preferência do Marcelo); a tesoura solta da folha fica
  disponível como `tesoura_solta`. Nenhum item foi inventado
  (o facão da folha anterior não entrou).
- **Auditoria**: `tools/auditar_hud_enxuto.gd` confere as 48
  células próprias e os aliases (45/45 com a folha branca);
  capturas em `capturas/hud-folha-*.png`
  (`tools/capturar_hud_folha.gd`),
  `capturas/icones-folha-branca-{claro,escuro,grama}.png` e
  `capturas/icones-folha-branca-antes-depois-zoom.png`.
  VM/Xvfb, não é S24.
- **Sem círculo preto (2026-12-31)**: Marcelo apontou o
  círculo escuro do HUD atrás dos discos da folha.
  `estilizar_acao` passou a StyleBox transparente em todos
  os estados, disco maior (88/64 px, encolhe com texto
  130%), sombra leve elíptica atrás do disco (tingida pela
  cor de contexto na primária), estados no ícone
  (hover/pressed/disabled) e cooldown centrado no disco.
  Alto contraste: anel branco fino, sem fundo preto.
  Auditoria 46/46; capturas `hud-botoes-{antes,depois}.png`.
