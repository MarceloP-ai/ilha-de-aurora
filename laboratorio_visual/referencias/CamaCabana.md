# Cama dentro da Cabana — correção (2026-12-13)

Bug do S24 (captura 363998_8_n8ur.jpg): fantasma da Cabana
vermelho sobre a cama — "a cama ainda não cabe no abrigo".

## Medidas

- Cabana: pegada de validação 3,5 × 2,2 m (half 1,75 × 1,1);
  paredes laterais com faces internas a x=±1,48, parede dos
  fundos com face interna a z=-0,84, postes da frente a z=0,71.
  Interior livre: **2,96 × 1,55 m**; entrada frontal livre entre
  os postes (x=±1,36).
- Cama de folhas: **1,9 × 0,72 m**.
- A cama CABE encostada aos fundos (centro local z=-0,46: bordo
  traseiro a -0,82, corredor de 0,80 à frente para o Nino entrar,
  folgas laterais de 0,53).

## Causa

Não era tamanho: era a validação + a grelha.

1. `_validate` recusava qualquer sobreposição de pegadas —
   cama dentro da Cabana e Cabana sobre a cama eram sempre
   inválidas.
2. A grelha inteira só permitia o centro da cama a 0 ou 1 m do
   centro da Cabana, nunca a -0,46 (encostada aos fundos); a 0
   tapava a entrada, a -1 atravessava a parede dos fundos.

## Correção (placement.gd)

- `_resolve_placement`: cama com alvo na pegada de uma Cabana
  encaixa encostada aos fundos (`BED_IN_SHELTER_LOCAL`); Cabana
  com uma cama na pegada recolhe essa cama para dentro ao
  Confirmar (posição + rotação alinhadas com a Cabana).
- `_validate` usa a posição final resolvida e abre exceção só
  para essa Cabana/cama; todo o resto (adereços, nós, outras
  construções, Nino, terra) continua a bloquear. Cama rodada a
  90° dentro da Cabana continua inválida (1,9 > 1,55 de fundo).
- Fantasma mostra a posição final; Confirmar constrói nela
  (`_build_solid` com `pos_override`).
- Mover a Cabana mantém a cama no lugar relativo, também ao
  rodar.
- `find_wake_spot`: cama dentro da Cabana acorda no corredor à
  frente da cama; limite antigo |x|,|z| ≤ 11 (ilha antiga)
  atualizado para 27,5.
- Bónus: cache de telhados do main.gd reconstrói-se quando uma
  entrada aponta para nó libertado (save/load com a mesma
  contagem dava SCRIPT ERROR em `_update_roof_fade`).

Saves antigos carregam igual (posições não mudam; a exceção é só
de posicionamento).

## Auditoria

Sonda `auditar_cama_cabana.gd` (Xvfb 1280×720, cena real):
26 verificações OK, 0 erros — ordem A (cama primeiro, fantasma
da Cabana verde sobre ela, cama recolhida aos fundos), Nino
entra a andar e fica no corredor, calor sobe dentro, can_sleep,
acordar dentro, dormir na cama dentro; ordem B (Cabana
primeiro, fantasma da cama verde encaixado aos fundos);
save/load repõe a Cabana e mantém a cama. Headless 120 quadros
0 SCRIPT ERROR; interseções mantêm os 20 pares conhecidos do
setor; missões 0→5 pela sonda de coleta com ferramentas.


## Atualização — cama ampliada (2026-12-13, noite)

A cama passou a **2,7 × 1,0 m** (tamanho do Nino, ~2,5 m) e a
Cabana alargou com ela: pegada de validação 3,7 × 2,6 m
(half 1,85 × 1,3), interior livre **3,16 × 1,80 m**, cama
encostada aos fundos em local z=-0,59 com corredor de 0,80 m à
frente. O mecanismo das duas ordens é o mesmo descrito acima;
cama rodada a 90° dentro da Cabana continua inválida
(2,7 > 1,80 de fundo).
