# Acessibilidade — fase inicial (2026-12-19)

Objetivo: não deixar leitura, cor, movimento, chuva ou coleta
repetida decidirem quem consegue jogar o LUME. Todas as opções
vivem em **Configurações → Acessibilidade**, ficam guardadas em
`user://ilha_settings.cfg` (`hud/*`) e não mudam save, economia,
custos, dano, clima nem progresso.

## Opções

- **Texto: 100% / 115% / 130%** — escala fontes do HUD,
  Configurações, Mochila, diálogos e avisos. Controles criados
  depois herdam a regra; voltar a 100% repõe a base aprovada.
- **Alto contraste** — texto branco quente com contorno e sombra
  pretos; desligar repõe as cores originais guardadas por
  controle.
- **Ícones + texto** — botões circulares ganham rótulo escrito
  (Pular, Agachar, Mochila, Configurações…), o Interagir ganha
  símbolo por origem (◆ recurso, ! viking, ▲ ruínas, ■
  construção, ▶ coleta automática) e o fantasma já diz
  “✓ local válido / ✕ local inválido”, sem depender só de
  verde/vermelho.
- **Reduzir movimento** — sem antecipação da câmera, câmera mais
  lenta, nuvens a 25%, sem pulso do Interagir, sem gotas na tela,
  sem clarão/fita de raio, vento visual a 30% e painéis de
  Configurações sem tween.
- **Chuva suave** — partículas de chuva/respingos a 35%, sem
  gotas na tela, sem clarão e som de chuva a 55%. Probabilidade,
  duração, frio, estações e save da chuva não mudam.
- **Vibração: Ligada/Desligada** — separada do som, como já
  existia, agora na coluna de acessibilidade.
- **Coleta: Segurar / Toque a toque / Alternância** —
  segurar é o padrão aprovado; toque a toque desliga a
  repetição ao segurar; alternância liga a repetição sobre o
  recurso com um toque e desliga com outro toque, ao sair do
  recurso ou ao abrir Mochila/posicionamento. Diálogos,
  construções e ruínas continuam a exigir toque deliberado.

## Verificação

Auditoria `tools/auditar_acessibilidade.gd` com toque real
(`InputEventScreenTouch`) em cada interruptor e na coleta por
alternância, painel dentro de 1280×720 e alvos ≥44 px.
Resultados e limites ficam registados na entrega da fase;
validação de leitura/toque no S24 continua pendente.

## Interface Configurações V2 (2026-12-19)

A referência enviada pelo Marcelo foi recriada por código, sem
colar a imagem: painel largo azul-petróleo, **Jogo** à esquerda
e **Acessibilidade** à direita, linhas com ícone da família do
jogo, estado escrito e pílula nos interruptores, seletores com
valor entre ‹ ›, Progresso e Prova do aparelho em linha dupla,
Reiniciar sessão/Continuar no rodapé e × para fechar.

Mantidos da produção: **Prova do aparelho/Exportar**, limite
como seletor **60/120 FPS** (não interruptor), confirmação em
dois toques para reiniciar e todas as opções de acessibilidade
acima. Auditoria: `tools/auditar_configuracoes_v2.gd`, com
toque real, painel em 1280×720 a 100% e 130%, alvos ≥44 px e
sem sobreposição. Leitura/toque no S24 continuam pendentes.

Ícones do painel (2026-12-19): os 18 ícones fornecidos pelo
Marcelo (16 + extras Ícones + texto e Reduzir movimento, cujos
ficheiros vinham com o nome trocado em relação ao desenho —
o destino segue o desenho) vivem num atlas embutido em base64
(`materiais/texturas/icones_configuracoes_atlas.b64.txt`,
gerador `tools/gerar_atlas_icones_configuracoes.py`), para
entrar no export Android pelo `include_filter="*.b64.txt"`.
