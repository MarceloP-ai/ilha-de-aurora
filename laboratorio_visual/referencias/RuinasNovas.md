# Novas ruínas + puzzle interativo — pesquisa e protótipo (laboratório)

Data: 2026-12-13. Pedido do Marcelo: "Vamos mudar a área das
ruínas, achei tudo muito apertado e muito junto, vamos pensar
em um puzzle mais interativo". Regra do projeto: pesquisar
antes, prévia no laboratório, produção só depois de aprovação.

## 1. Diagnóstico medido — por que está apertado

- As ruínas de produção vivem numa reserva de **7×6 m**
  (`RUINAS_MIN/MAX` em `expansao_ilha.gd`: x local 0..6,
  z -1..4) e o altar (49, 2) + os 3 braseiros
  (47,7/0,7 · 50,3/0,7 · 48,25/-1,25) cabem num raio de
  **~2,6 m**: espaçamento mínimo entre elementos ~1,3 m.
- O setor, porém, tem terra de **17×15 m** (global
  x 38,5..55,5, z -8,5..6,5). **Não é preciso expandir o
  setor** (ponte, limite leste 55,0 e base de maquete ficam):
  é preciso usar a terra que já existe. Custo de expansão
  evitado: nova base, novo limite, nova guarda norte e
  revalidação da rota inteira.

## 2. Pesquisa — padrões de puzzle avaliados

| Padrão | Leitura no telemóvel | Encaixe na Luz | Veredicto |
|---|---|---|---|
| Acender 3 braseiros por ordem (atual) | Boa | Direto | **Substituído**: é só tocar por ordem, sem mexer no mundo |
| **Espelhos giratórios + feixe de luz** | Excelente: o feixe mostra o progresso | Perfeito: é literalmente a habilidade da Luz | **Vencedor** — girar, ver dobrar, experimentar sem castigo (padrão dos puzzles de luz calmos: sem temporizador, sem falha, feixe sempre visível) |
| **Bloco empurrável + placa de pressão** | Boa: físico e legível | Neutro (complemento) | **Vencedor como 2.ª mecânica** — dá corpo ao puzzle e usa o pátio |
| Carregar chama entre pontos com vento | Média (frustração se apagar) | Bom | Reserva: risco de castigo disfarçado |
| Alavancas espalhadas por ordem | Boa | Fraco | Rejeitado: é o puzzle atual com outra pele |
| Memória sonora/sequência | Média em telemóvel sem som | Fraco | Rejeitado |
| Temporizadores/brazeiros cronometrados | Má sob pressão | — | Rejeitado: contra o tom gentil do jogo |

Implementação (Godot 4.7.2/Mobile, GDScript, zero add-ons):
`interagir` existente + Tween para girar/descer/dissolver +
feixe como cilindros emissivos orientados em código (sem
raycast físico: o caminho é desenhado por troços e cada troço
só aparece quando o espelho anterior acerta — feedback
imediato e auditável) + bloco empurrado por toque em passos
de 1 m no cardinal dominante (sem RigidBody3D: determinístico,
sem tunneling, sem bloquear o Nino — mesma lição da
desmontagem). Placa por distância do bloco (sem Area3D a
contar corpos; em produção pode virar Area3D se houver mais
pesos).

## 3. Novo layout (global, chão topo y=1,0)

```
 z=-8,5 ┌──────────── câmara da caverna (baú 41,5/-6,8) ───┐
        │        entrada+barreira (45,5/-5,5)              │
 z=-3,5 │   Sol (45,5) ──────── terraço norte ──── Estrela (53) │
 z=-1,5 ├────────────── muro + portão (47,5) ──────────────┤
 z= 0,5 │  chegada da ponte        pátio central           │
 z= 2,5 │        bloco (45,5) → placa (47,5)               │
 z= 4,5 │  altar/livro (42,5) ── passeio sul ── Lua (53)   │
 z= 6,5 └──────────────────────────────────────────────────┘
          x=38,5                                    x=55,5
```

- Pegada usada: **~14×13 m** (antes 7×6). Espaçamento mínimo
  entre elementos do puzzle: **4,47 m** medido na sonda
  (antes ~1,3 m). Caminhos de pedra de 2,4 m ligam os pontos;
  pátio central de areia 7×4,6 m livre para empurrar o bloco.
- Feixe: altar→Lua **10,5 m**, Lua→Estrela **8 m**,
  Estrela→Sol **7,5 m**, Sol→cristal da barreira **2 m**.
- Percurso do jogador (ida): entrada→altar ~6 m, altar→Lua
  ~11 m, Lua→pátio ~7 m, portão→Estrela ~8 m, Estrela→Sol
  ~7 m, Sol→baú ~7 m ≈ **46 m ≈ 10 s a andar** (5 m/s) sem
  contar pensar/girar/empurrar — ritmo de exploração, não de
  corredor. Antes: tudo a ≤3 m do altar.
- Marcos legíveis na ortográfica (vista ~22 m): colunas nos
  cantos, arco do portão (vão 2,0×2,6 m), estátuas-espelho
  com símbolo colorido e nome, câmara da caverna a noroeste.
- A placa fica **a sul do portão**: a primeira versão punha-a
  em frente ao portão e o bloco sobre ela tapava a passagem
  (medido na sonda) — corrigido no protótipo.

## 4. O puzzle — "Os Três Espelhos"

1. **Livro** no altar da praça sudoeste (coleta com braços +
   voo, como produção; aqui versão curta). Desbloqueia a Luz.
2. **Luz (L)** revela pegadas douradas pelo percurso e o feixe
   do cristal do altar até à Lua.
3. **Lua** (sudeste): interagir gira o espelho 45°/toque.
   Ângulo certo → o feixe dobra para norte. Errado → o feixe
   pára no espelho; nada apaga, nada castiga, gira outra vez.
4. **Bloco + placa** (pátio): empurrar o bloco 2 m para leste
   sobre a placa; o portão de pedra desce e **fica aberto**
   (não volta a fechar — sem prender o jogador).
5. **Estrela** (nordeste) e **Sol** (norte): idem; o feixe
   atravessa o terraço e acerta o cristal sobre a entrada.
6. **Barreira dissolve-se**; caverna com baú e cristais.

Mantém-se de produção: livro/animação, habilidade da Luz,
pegadas, barreira, caverna+baú, sem combate, sem temporizador.
Muda: braseiros Sol/Lua/Estrela viram estátuas-espelho com os
mesmos nomes/cores (identidade preservada, mecânica nova).

## 5. Auditoria

Sonda `auditar_ruinas_novas.gd` (Xvfb/opengl3, 1280×720, cena
real com o Nino a andar pela rota): **39 verificações OK,
0 erros** — espaçamento mínimo 4,47 m, espelho não gira antes
do livro, livro desbloqueia, Lua alinha/erra/realinha sem
castigo, portão fechado bloqueia (z=-0,67), bloco empurrado
2× abre o portão, Estrela+Sol dissolvem a barreira, Nino
entra na caverna até ao baú. Headless 120 quadros: 0 SCRIPT
ERROR. Draw calls VM: 454 na entrada, 564 na vista geral
(câmara afastada, setor inteiro + ilha ao fundo) — llvmpipe,
não é FPS do S24; em produção fundir a geometria estática.
Produção intacta (MD5s conferidos: main.tscn e800c0f6…,
main.gd 2bb67af7…, livro_templo.gd 7b90c420…).
Capturas fora do repositório, na VM (`ilha-de-aurora-ruinas-
novas-*.png`): entrada, livro-luz, espelho-lua, portão-aberto,
espelho-estrela, resolvido, caverna-baú, geral-topo.
Draw calls da VM (llvmpipe) não são FPS do S24.

## 6. Plano de produção (não aplicado)

1. **Geometria do setor**: substituir a reserva 7×6 das
   ruínas pela praça 14×13 dentro da mesma terra — na prática,
   `expansao_ilha.gd`/`ruinas.gd`/`caverna.gd` ganham o novo
   desenho (passeios, muro+portão, câmara noroeste) ou o
   módulo novo entra como dono do setor; ponte/limite/base
   intocados. Fundir geometria estática (padrão item 5) para
   não pagar draw calls por caixa.
2. **Puzzle**: `scripts/livro_templo.gd` troca braseiros por
   espelhos+bloco/placa/portão, reutilizando coleta, botão da
   Luz, prompt por proximidade e arbitragem do `interagir`.
3. **Save**: `abilities/light_unlocked` mantém-se;
   `light_puzzle_step` passa a guardar ângulos dos espelhos +
   portão aberto + bloco na placa (ou versão nova da secção);
   `light_puzzle_solved` mantém-se. Save antigo já resolvido
   → barreira aberta e espelhos alinhados; save a meio da
   ordem antiga → recomeça o puzzle novo sem perder a Luz.
4. **Calor/rota/interseções**: fogueira apagada decorativa pode
   ficar na praça; revalidar rota da ponte, fade do teto da
   caverna (câmara nova), interseções e missões 0→5.
5. **Validação no S24**: leitura do feixe de dia/noite, giro
   por toque, empurrar com joystick, FPS na praça.

Decisões do Marcelo: nomes Sol/Lua/Estrela mantidos nos
espelhos? Portão fica aberto para sempre (proposta) ou fecha
se o bloco sair? Bloco empurra por toque (proposta) ou
andando contra ele? Caverna aberta por cima em diorama
(protótipo) ou teto com fade como hoje (produção)?

## 7. Correção — feixe atravessava um muro (2026-12-13)

O Marcelo analisou as capturas e viu o feixe atravessar um
muro. Confirmado e medido: o troço **Lua→Estrela** (x=53,
z 4,5→-3,5) cruzava o **MuroNorteEste** (x 48,6..55,
z=-1,5±0,275, y 1,0..2,5) porque o feixe corria a
**y=2,25**, dentro da altura do muro. Visível em
`espelho-lua`, `portao-aberto`, `espelho-estrela`, `resolvido`
e `geral-topo`. Os outros troços não cruzavam sólidos, mas o
troço final terminava no plano da barreira (z=-5,45), abaixo
do cristal-alvo.

Correção (só laboratório): feixe elevado para **y=2,75**
(0,25 m acima do topo do muro), espelhos mais altos a
acompanhar (poste e símbolo), cristal-alvo a sul da barreira
(z=-5,15, à altura do feixe) para o troço final terminar
nele sem entrar na barreira nem no lintel. Sem abrir vão no
muro (um vão seria passagem e furava o portão) e sem mexer
no layout, espaçamento ou lógica bloco/placa/portão.

Auditoria nova na sonda: registo de sólidos (AABB global de
cada caixa/cilindro com colisor + portão/barreira/bloco) e
teste segmento×AABB dos 4 troços nas **512 combinações** de
ângulos dos 3 espelhos (8³; girar só muda quantos troços
aparecem, nunca a geometria): **0 cruzamentos**. Rota
completa livro→caverna continua 0 erros. Capturas novas com
prefixo `ilha-de-aurora-ruinas-novas-corrigido-`.
