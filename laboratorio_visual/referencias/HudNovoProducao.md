# Novo HUD — aplicado em produção

Data: 2026-12-11 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main

## Status

Layout do protótipo do laboratório (`HudNovo.md`, commit
`1060b1d4`) aplicado ao game base após aprovação do Marcelo
("Pode aplicar o novo hud"). Validação no S24 pendente.

## O que foi aplicado (elemento a elemento)

| Elemento | Antes (produção) | Depois (protótipo aplicado) |
|---|---|---|
| Barra superior | 5 pílulas flutuantes + título | 1 barra única 12,12..1268,88: retrato 64 + cápsula 372×44 + objetivo 308×36 + relógio 104×44 + calor 148×44 + FPS 164×44, gaps de 12 px |
| Cápsula | 450×44, fonte 20 | 372×44, fonte 16, ícones 24 px, barra de durabilidade 64 px |
| Objetivo | 562×36, texto completo | 308×36, fonte 16 com elipse; texto completo na faixa de detalhe e na lista |
| Detalhe | só no caderno/Mochila | Tocar numa pílula da barra abre a faixa de detalhe (12,96..1092,132); tocar outra vez fecha |
| Prioridade | inexistente | Secção POR PRIORIDADE 12,144..436,440 recolhível: cartões Alta/Média/Baixa 124×48, filtros Todas/Recursos/Ações/Sistema 90×36, lista com selos, linha ≥44 px expande detalhe + toast |
| Lista | — | Gerada dos sistemas reais (calor, objetivo, tocha, durabilidade, abrigo, livro/puzzle, noite, FPS, mochila), atualiza 1×/s quando muda |
| Calor | pílula 344×36 em 16,180, barra 220 | Na barra, 148×44: ícone + barra 72 + número; só à noite e < 100, lugar reservado |
| FPS | 220×28 ao centro, "N FPS · X ms · pior Y ms" | Na barra, 164×44, "N FPS · X ms"; o "pior" vive no detalhe e na lista; lugar reservado quando desligado |
| Título | "Ilha de Aurora" flutuante | Sai; o nome vive no detalhe do retrato |
| Config/Mochila | 68 px em y 66..134 | 68 px em y 96..164, por baixo da barra |
| Dica de posicionar | centro-topo y 200, 840 px | y 140..174, 580 px, fonte 18 com elipse (não tapa prioridades nem Config/Mochila) |
| Toast | centro-inferior −150..−110 | −120..−72 (posição do protótipo) |
| Arco | raio 175, Rotacionar 260/67,5°, Luz 260/22,5° | Igual; Rotacionar escondido até posicionar (já era assim) |
| Joystick | 240×240 em 32,−272 | Igual (ver adaptações) |

As pílulas são as mesmas da produção (RecursosHUD, MissoesHUD,
Relogio, CalorHUD, MonitorFPS, RetratoNino), reparentadas para
a barra por `ui/hud_novo.gd` — nenhum sistema mudou. Estilos só
do TemaBase.tres via IlhaGohud. A barra/painel/detalhe ficam por
baixo dos painéis (Mochila/caderno/Configurações/dormir); o
painel de prioridades e a faixa de detalhe escondem-se com
Mochila/caderno/Configurações abertos.

## Adaptações registadas

- **Calor sempre visível** era demonstração do protótipo; fica a
  regra aprovada (só à noite e abaixo de 100), com lugar
  reservado na barra para ela não saltar. Idem FPS desligado.
- **Cápsula 372** (protótipo 360): o chip da ferramenta real tem
  nome + barra de durabilidade, não só o número.
- **Objetivo 308** (protótipo 360): cápsula e FPS reais são mais
  largos que os da demonstração.
- **Painel 144..440** (protótipo 144..476): o joystick real
  (240×240) começa aos 448 px, não aos 484 da zona demo.
- **Joystick sem zona recolhível**: o do protótipo era
  demonstração (não arrastava); o real mantém tamanho/posição.
- **Faixa de detalhe termina em x=1092** para nunca tapar
  Configurações/Mochila (no protótipo era largura total).

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_hud_novo.gd`
(Xvfb/opengl3, 1280×720): **76 verificações OK, 0 erros** —
geometria da barra e ordem das pílulas, sem sobreposições
(barra, detalhe, prioridades, joystick, dica, prompt do livro,
toast), detalhe abre/fecha, filtros Alta/Sistema, linha expande
+ toast, recolher/expandir, alvos de toque (Coletar 96,
restantes 68, cartões 124×48, filtros 90×36, linhas ≥44),
Rotacionar escondido/visível a posicionar, calor à noite na
barra + item na lista, prompt do livro no altar, Mochila e
caderno abrem por cima.

Draw calls no enquadramento do spawn de dia: **359 → 401**
(+42, painel de prioridades expandido com 7 itens; recolhido
custa muito menos). FPS da VM é llvmpipe, não é o do telemóvel.

Regressões: headless 120 quadros 0 SCRIPT ERROR (só os 3
WARNINGs `specular` pré-existentes); sonda da praia (missões
0→5) e sonda do livro em produção reexecutadas — ver relatório
da tarefa.

Capturas (fora do repositório): `ilha-de-aurora-hud-novo-dia.png`,
`-noite.png`, `-posicionar.png`, `-livro.png`, `-mochila.png`,
`-caderno.png` e `-antes-dia.png` (antes, para comparação).

## Ficheiros

- `ui/hud_novo.gd` (novo) — barra, detalhe, prioridades, área segura
- `scripts/main.gd` — liga o HudNovo, Config desce, título sai, FPS curto
- `scripts/resources.gd` — cápsula compacta, toast, área segura
- `scripts/missions.gd` — objetivo curto com elipse, área segura
- `scripts/warmth.gd` — barra 72 + número, área segura
- `scripts/day_night.gd` — relógio fonte 18, área segura
- `scripts/placement.gd` — dica reposicionada com elipse
- `ui/inventory.gd` — Mochila desce para baixo da barra
- `laboratorio_visual/ferramentas/auditar_hud_novo.gd` (sonda)
- `README.md` — linha do HUD atualizada

## Barra limpa — sem rosto nem itens (2026-12-12)

Decisão do Marcelo depois de testar no S24: "Não gostei da
parte superior Rud com o rosto do personagem e dos itens,
gostei do objetivo, relogio" → "Tira o rosto e os itens,
deixa só objetivo e relógio".

- Retrato do Nino (`RetratoNino`) e cápsula de recursos
  (`RecursosHUD`) escondidos onde nascem (`visible = false`,
  sem toques); os nós ficam para os donos os atualizarem sem
  erro. Contagens e durabilidade da ferramenta vivem na
  Mochila (aba Inventário).
- Barra encolhe de 1256×76 (largura total) para **784×56**
  encostada à esquerda: objetivo 308×44 + relógio 104×44 +
  calor 148×44 + FPS 164×44, gaps de 12 px, margens de 12 px.
  Calor (só noite e <100) e FPS mantêm lugar reservado — a
  barra não salta ao ligar/desligar.
- Faixa de detalhe perde as entradas retrato/cápsula; tocar
  objetivo/relógio/calor/FPS continua a abrir/fechar.
- Painel POR PRIORIDADE, Configurações/Mochila, dica de
  posicionar e toast não mudam de sítio nem de conteúdo.
- Sonda: `laboratorio_visual/ferramentas/auditar_hud_limpo.gd`.

## Painel POR PRIORIDADE eliminado (2026-12-12)

Decisão do Marcelo: "Vamos eliminar essa aba 'Por
Prioridade'". A secção inteira saiu de `ui/hud_novo.gd`
(cartões Alta/Média/Baixa, filtros Todas/Recursos/Ações/
Sistema, lista gerada dos sistemas reais e o refresh de
1×/s) — o ficheiro encolheu de 691 para ~272 linhas e o
`setup()` já não recebe recursos/ferramentas/posicionamento/
livro. `set_painel_prioridade_visivel` passou a
`set_detalhe_visivel` (só esconde a faixa de detalhe com
Mochila/Configurações abertas). Barra superior, faixa de
detalhe, Configurações/Mochila, dica de posicionar, toast,
arco e joystick não mudaram de sítio; o espaço à esquerda
(12,144..436,440) fica livre para o mundo. Objetivo e calor
continuam na barra/faixa de detalhe e o aviso de frio
continua por toast ("Está frio — volta para a fogueira",
`scripts/warmth.gd`). Sonda atualizada:
`laboratorio_visual/ferramentas/auditar_hud_limpo.gd` prova a
ausência do painel e o toast de frio. O ZIP enviado antes
desta mudança (head `619c2fec`) ainda tem o painel.
