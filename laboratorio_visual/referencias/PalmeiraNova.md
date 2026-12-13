# Nova palmeira — folha de referência (2026-12-13)

Pedido do Marcelo: "Essa é a nova palmeira", com folha de
referência (mesma família do coqueiro novo, sem cocos, saia de
fibras castanhas pendente sob a copa).

## Implementação

- `scripts/palmeira.gd` (novo): construtor partilhado no padrão
  do coqueiro.
  - Tronco alto (3,7 m, um pouco mais alto e fino que o
    coqueiro) e curvo (topo deslocado 0,60 m na direção
    determinística da posição), 7 segmentos empilhados a afinar
    (0,38 → 0,23 m) com anéis escuros nas juntas e 5 raízes
    pequenas na base. Fundido = 1 draw call.
  - Copa: miolo + 8 folhas (5 baixas a descair, 3 altas
    arqueadas, ~2,15 m) com talo em 5 trechos e folíolos
    serrilhados em geometria dos dois lados; **saia de 10
    tiras de fibra castanha** pendentes sob a copa, sem cocos.
    Fundida com o shader de vento (força 0,7) = 1 draw call.
  - `geometria(pos, estagio)` devolve segmentos/folhas/fibras
    para a desmontagem lançar exatamente o que estava de pé.
- `scripts/resources.gd`: ramo `palmeira` usa o construtor novo
  (o `_build_palmeira` antigo e os seus ajudantes saíram);
  colisor só no tronco (0,55 × altura da copa, segue a curva).
- Estágios de destruição no padrão do coqueiro:
  - **Golpe 1 — danificada:** entalhe com madeira clara e
    farpas a ~40% da altura, parte de cima inclina +7°, 2 folhas
    rasgadas, 1 folha caída na base, saia perde 3 tiras.
  - **Golpe 2 — muito danificada:** tronco partido no entalhe,
    parte de cima tomba +18°, copa descaída e acastanhada com
    3 folhas no chão, saia perde 6 tiras.
  - **Golpe 3 — destruída:** `quebrar_palmeira` na desmontagem
    a partir do estágio 2 — toco lascado (~1/3 da altura) assenta
    ~2,4 s e limpa, 4 segmentos acima do corte tombam, 5 folhas
    espalham e flutuam, 4 fibras caem (15 peças, nada bloqueia,
    colisor desligado no golpe final).
- Golpes parciais guardados repõem o estágio no load
  (`get_estagio_palmeira`).

Inalterado: só com machado, 3 golpes, +2 Madeira +2 Folhas,
lascas/abanão, posições/índices dos nós, saves, missões. O
coqueiro não muda.

## Auditoria

Sonda `auditar_palmeira.gd` (Xvfb/opengl3 1280×720, cena real):
39 verificações OK, 0 erros — geometria fundida (2 draw calls),
copa ~3,5 m de largura acima da cabeça do Nino com vento,
colisor só no tronco, recusa sem machado sem registar golpe,
estágios 1/2 após cada golpe, destruída com 15 peças e limpeza
total do pool, rendimento exato, save/load (parcial repõe
estágio, derrubada continua coletada sem relançar peças).
Missões 0→5 e interseções revalidadas; headless 0 SCRIPT ERROR.
Draw calls no spawn: 331 (VM llvmpipe, não é FPS do S24).

Capturas: `ilha-de-aurora-palmeira-{dia,estagio1,estagio2,
destruido,noite}.png` em `~/workspace/godot/`. Validação no
S24 pendente.
