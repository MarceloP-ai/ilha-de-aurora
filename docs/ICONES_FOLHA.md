# Ícones da folha nova (48)

Ordem do Marcelo (2026-12-30): recortar a folha gerada
(`438208`, grade 6×8, fundo preto) e aplicar no HUD,
mochila, loja e status.

- **Recorte**: `tools/gerar_atlas_icones_folha.py` — alpha por
  flood-fill do fundo preto conectado às bordas (partes
  escuras internas como corvo e carvão não viram buraco),
  feather de borda, despill contido sem halo, minérios com
  fecho morfológico nas facetas escuras, normalização para
  112 px em célula de 128, atlas 768×1024 quantizado a 256
  cores (~222 KB) em
  `materiais/texturas/icones_folha_atlas.png.b64.txt`
  (entra no export pelo `include_filter="*.b64.txt"`).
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
  células próprias e os aliases; capturas em
  `capturas/hud-folha-*.png` (`tools/capturar_hud_folha.gd`)
  e `capturas/hud-folha-loja.png`. VM/Xvfb, não é S24.
