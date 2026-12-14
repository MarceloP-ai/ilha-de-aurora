# Desequipar todos os itens (2026-12-13)

Regra do Marcelo: todo item equipado tem opção de desequipar e
volta ao inventário.

- Registo genérico na Mochila (`item_equipado`, `equipados`,
  `desequipar_item`, `desequipar_slot`, `equipar_item`): as 4
  ferramentas e a tocha; Cabeça/Peito futuros herdam a UI.
- Três vias para qualquer lugar ocupado: botão DESEQUIPAR do
  detalhe, toque no lugar (Cabeça/Peito/Mão Esquerda/Direita) e
  arrastar do lugar para a grade. Lugar vazio: sem ação.
- Tocha: posse (`has_torch`) separada de equipada
  (`is_torch_equipped`/`set_torch_equipped`). Criada nasce
  equipada; desequipada volta ao slot, visual some da mão, não
  ilumina nem aquece; reequipar pela grade/detalhe põe na mão
  direita (esquerda com ferramenta). Missão da tocha conta a
  posse. Save guarda `torch_equipped`; save antigo sem a chave
  carrega equipada, como antes.
- Auditoria `auditar_desequipar_todos.gd`: 4 ferramentas +
  tocha, toque/arrastar/botão, vazios, save/load e save antigo,
  0 erros. Slots e headless limpos.
