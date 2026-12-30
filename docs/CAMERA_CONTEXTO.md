# Câmera por contexto (2026-12-30)

Ordem do Marcelo: manter a câmera ortográfica de produção
(size 15,2 m) nas zonas abertas e aproximar devagar, com
easing e sem corte, para ~10–12 m nos interiores e na arena
do Boss Minerador. Implementado no jogo base; CI/APK e prova
no S24 pendentes (validação VM/Xvfb não é prova no aparelho).

## Como funciona

- `scripts/camera_contexto.gd` é o módulo puro e separável:
  tabela contexto → size e o passo da transição (ease-out
  exponencial, taxa 1,35/s: 90% do caminho em ~1,7 s,
  assentamento <0,01 m em ~4,5 s, independente do
  framerate, delta com teto de 0,1 s para hitch não virar
  salto, monótono e retargetável a meio). Custo Mobile: uma
  `exp()` por frame na zona ativa, sem nós novos.
- Cada zona decide o contexto com a deteção que já tinha:
  - Vilarejo (`vilarejo_medieval.gd`): `cat/tab/fer_dentro`
    + nível, os mesmos flags que escondem tetos.
  - Fazenda (`fazenda_zona.gd`): `celulas_internas`, a mesma
    deteção do telhado que some na casa construída.
  - Mina (`mina_zona.gd`): arena depois do portão (z=1) com
    histerese (entra z<0,5, sai z>1,5) para não oscilar na
    fronteira; recuar ao puzzle/salão restaura o aberto.
  - Floresta: zona aberta, continua a fixar 15,2 m.
- Ao sair de um interior/arena o mesmo passo restaura 15,2 m
  exato. HUD, combate, joystick e save v4 não são tocados
  (nenhuma chave nova no save).

## Sizes por contexto

| Contexto | Size (m) | Antes |
| --- | ---: | ---: |
| aberto (vilarejo, floresta, lote, salão/puzzle da mina) | 15,2 | 15,2 |
| catedral | 11,6 | 14,4 |
| catedral_galeria | 11,2 | 14,4 |
| catedral_cripta | 10,6 | 13,4 |
| taberna | 11,0 | 13,8 |
| taberna_superior | 10,8 | 13,8 |
| taberna_adega | 10,4 | 12,8 |
| forja | 10,8 | 13,6 |
| forja_superior | 10,4 | 13,6 |
| casa_construida (fazenda) | 10,8 | 15,2 |
| arena_mina (Boss Minerador) | 11,4 | 15,2 |

## Modo foto e zoom do jogador

- Modo foto (vilarejo): quem manda no size/zoom é o jogador.
  A árvore pausa durante a foto e `_camera_foto_ativa()`
  guarda explicitamente o passo; ao sair, o modo foto
  restaura o size de entrada e o contexto retoma daí.
- Modo construção (fazenda): a pinça do jogador (11–30 m)
  manda; o contexto não mexe no size. Ao sair da construção
  já não há corte para 15,2 — o size regressa por easing ao
  contexto (acelerado só quando está >6 m do alvo, caso do
  zoom afastado da construção).
- Acessibilidade "reduzir movimento" (vilarejo) encurta a
  transição (taxa 5,0/s) sem a transformar em corte.

## Cemitério (prévia futura, não integrada)

O cemitério continua prévia separada fora do jogo base. O
contexto fica só registado em `CONTEXTOS_FUTUROS`
(`cemiterio: 12,0`, valor provisório a confirmar pelo
Marcelo na integração); `tamanho_alvo()` ignora-o até lá e
devolve o aberto, para nenhuma zona nascer deste registo.

## Auditorias (VM/Xvfb, não S24)

Cada flag corre primeiro a auditoria existente da zona
(regressão) e depois mede a transição a 60 fps
(t90, maior salto por frame, monotonia, size final) com
capturas antes/depois no enquadramento de jogo:

```sh
godot --path . res://scenes/vilarejo_medieval.tscn -- --camera-contexto
godot --path . res://scenes/mina.tscn -- --camera-contexto
godot --path . res://scenes/fazenda.tscn -- --camera-contexto
```

Capturas em `capturas/camera-contexto-*.png`,
`capturas/mina-camera-contexto-*.png` e
`capturas/fazenda-camera-contexto-*.png` ("antes" usa o size
anterior a esta mudança no mesmo enquadramento).
