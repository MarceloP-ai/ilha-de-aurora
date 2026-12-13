# Novo coqueiro — folha de referência (2026-12-13)

Pedido do Marcelo: "Vamos trocar o coqueiro por esse", com folha de
referência (tronco curvo segmentado, copa de folhas serrilhadas,
cacho de cocos, raízes na base). Só o coqueiro muda; a palmeira
mantém o visual anterior.

## Implementação

- `scripts/coqueiro.gd` (novo): construtor partilhado.
  - Tronco alto (3,5 m) e curvo (topo deslocado 0,65 m na direção
    determinística da posição), 7 segmentos empilhados a afinar
    (0,44 → 0,27 m) com anéis escuros nas juntas e 5 raízes
    pequenas na base. Fundido = 1 draw call.
  - Copa: miolo + 8 folhas (5 baixas a descair, 3 altas arqueadas,
    ~2,05 m) com talo em 5 trechos e folíolos serrilhados em
    geometria dos dois lados; cacho de 5 cocos castanhos sob a
    copa. Fundida com o shader de vento (força 0,7) = 1 draw call.
  - `geometria(pos)` devolve segmentos/folhas/cocos para a
    desmontagem lançar exatamente o que estava de pé.
- `scripts/resources.gd`: ramo `coqueiro` separado da palmeira;
  colisor só no tronco (0,55 × altura da copa, segue a curva).
- `scripts/desmontagem.gd`: `quebrar_coqueiro` — 21 peças
  (7 segmentos + miolo + 8 folhas + 5 cocos), folhas flutuam,
  cocos quicam, tudo assenta e limpa (~2,4 s).

Inalterado: só com machado, 3 golpes, +2 Madeira +2 Folhas,
lascas/abanão, posições/índices dos nós, saves, missões.

## Auditoria

Sonda `auditar_coqueiro.gd` (Xvfb/opengl3 1280×720):
32 verificações OK, 0 erros — geometria fundida, copa acima da
cabeça do Nino com vento, recusa sem machado sem registar golpe,
3 golpes com rendimento exato, desmontagem de 21 peças com
limpeza total, colisor desligado, save/load. Missões 0→5 e
interseções revalidadas; headless 0 SCRIPT ERROR. Draw calls no
spawn: 329 (VM llvmpipe, não é FPS do S24).

Capturas: `ilha-de-aurora-coqueiro-{dia,desmontagem,noite}.png`
em `~/workspace/godot/`. Validação no S24 pendente.

## Estágios de destruição (folha do Marcelo, mesmo dia)

"Esse são os estágios de destruição do coqueiro, aplique após
concluir a tarefa anterior" — aplicado a seguir, commit próprio.

- **Golpe 1 — danificado:** entalhe escuro com madeira clara e
  farpas a ~40% da altura do tronco, parte de cima inclina +7°,
  2 folhas rasgadas (curtas, acastanhadas), 1 folha e 1 coco
  caídos na base com lascas.
- **Golpe 2 — muito danificado:** tronco partido no entalhe
  (fresta + farpas), parte de cima tomba +18°, copa descaída e
  acastanhada com 3 folhas e 3 cocos já no chão.
- **Golpe 3 — destruído:** desmontagem a partir do estágio 2 —
  toco lascado (~1/3 da altura) fica como peça que assenta
  ~2,4 s e limpa, 4 segmentos acima do corte tombam, 5 folhas
  espalham, 2 cocos quicam (13 peças, nada bloqueia, colisor
  desligado no golpe final).
- Golpes parciais guardados repõem o estágio no load
  (`get_estagio_coqueiro`); rendimentos/missões inalterados.

Auditoria: sonda `auditar_coqueiro.gd` atualizada, 39
verificações OK, 0 erros, capturas de cada estágio
(`ilha-de-aurora-coqueiro-{estagio1,estagio2,destruido}.png`).
Validação no S24 pendente.
