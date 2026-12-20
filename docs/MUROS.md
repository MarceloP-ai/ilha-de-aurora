# Muros e paredes modulares (2026-12-19)

Aplicado em produção por ordem do Marcelo ("Pode aplicar tudo"),
a partir da prévia auditada `paredes-muros-previa` (87/87, média
cega 8,59). Substitui o placeholder "Cerca (Em breve)" do Livro;
a Corda continua em breve.

## O que existe

- **8 variantes** no Livro de Sobrevivência: pedra rústica, pedra
  aparelhada, tábuas, taipa, tijolo, ruína com musgo, bambu e
  paliçada.
- **5 peças** por variante, escolhidas no seletor do detalhe:
  Reto, Canto, Junção T, Extremidade e Portão (40 kinds
  `muro_<variante>_<peça>` no placement).
- Segmento de **2 m na grelha**: peças vizinhas encostam sem a
  margem de 0,15 (muro contínuo com canto/T/portão), sobrepor
  continua recusado. Rotação de 90° como as outras construções.
- **Portão abre e fecha** pelo botão de interação (menu
  Abrir/Fechar portão, ~0,7 s); a folha tem colisão própria que
  a segue, e o estado aberto/fechado guarda-se no save
  (5.º elemento, como o balde do Poço; saves antigos carregam
  fechado, versão do save inalterada).
- **Continuar a posicionar**: depois de Confirmar um muro, o
  fantasma reabre com a mesma peça/rotação enquanto houver
  materiais; Cancelar termina a série.
- Mover/Remover no menu da construção (reembolso de metade),
  fantasma verde/vermelho, rim de noite, e o lobo contorna os
  braços/pilares reais (portão aberto só bloqueia nos pilares).

## Custos

| Família | Reto | Canto/T | Extremidade | Portão |
|---|---|---|---|---|
| Pedra (rústica, aparelhada, tijolo, ruína) | 3 Pedra | 4 Pedra | 3 Pedra | 4 Pedra + 2 Madeira + 1 Sucata |
| Madeira (tábuas, paliçada) | 2 Madeira | 3 Madeira | 2 Madeira | 4 Madeira + 1 Sucata |
| Taipa | 2 Madeira + 2 Folhas | 3 Madeira + 2 Folhas | 2 Madeira + 2 Folhas | 4 Madeira + 2 Folhas + 1 Sucata |
| Bambu | 2 Madeira + 1 Folhas | 3 Madeira + 1 Folhas | 2 Madeira + 1 Folhas | 4 Madeira + 1 Folhas + 1 Sucata |

## Implementação

- `scripts/muros.gd` — geometria (cache por variante+peça),
  `construir()` fantasma/sólida, abertura do portão,
  retângulos para o lobo.
- `scripts/muros_atlas_dados.gd` +
  `materiais/texturas/muros_atlas.b64.txt` — atlas 2304×2304
  embutido (export já inclui `*.b64.txt`);
  `tools/gerar_atlas_muros.py` reproduz byte a byte.
- `shaders/muros.gdshader` — atlas por destino, vento do musgo,
  metal do ferro, rim de noite.
- `tools/auditar_muros.gd` — auditoria completa com capturas.

## Limites honestos

- Atlas pintado por código segura a nota; uma folha de texturas
  do Marcelo é o maior ganho possível (principalmente pedra
  aparelhada, a mais lavada, e taipa).
- Validação no S24 pendente (ver `docs/CHECKLIST_S24.md`):
  toque no seletor, continuar-a-posicionar com o polegar,
  leitura do portão e FPS com um pátio fechado.
