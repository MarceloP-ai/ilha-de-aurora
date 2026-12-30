# Corvo pet conquistável

Ordem do Marcelo (2026-12-30). O corvo companion do
vilarejo (publicado em `92779af2`, asset
`modelos/corvo_companion.glb.b64.txt`: 7 superfícies /
1 material / 828 tris, clips idle/caminhada/ataque) pode
ser conquistado como pet por descoberta natural — sem
objetivo, missão ou marcador de HUD ("Não quero objetivos
no jogo"). Até conquistar, o comportamento pré-pet fica
intacto (28 poleiros, voa/anda, reage sem dano, espera
fora de interiores, sem colisão/diálogo).

## Como conquistar

- Oferecer **pão ou fruta** ao corvo em **3 dias distintos
  do jogo** (`ciclo_dia`). Na terceira alimentação ele
  vira pet ("O corvo aceitou o pão. Agora ele acompanha
  você.").
- No máximo **1 progresso por dia**: oferecer de novo no
  mesmo dia **não consome item nem conta** — reação
  discreta ("O corvo já comeu hoje.", asas abertas um
  instante).
- Sem item válido, não alimenta e o prompt nem aparece.
- Prompt contextual discreto ("Oferecer pão ao corvo",
  botão de interação/tecla E) só quando o Nino está perto
  do corvo (≤5 m), fora de interior/diálogo, com item
  válido e antes de virar pet. NPC perto vence sempre
  (prioridade mais baixa da cadeia de interação).
- Ao comer, o corvo desce ao chão à frente do Nino e bica
  o que ganhou (~2,4 s).

## Onde obter pão/fruta (economia existente, nada novo)

Itens reais do inventário, compráveis ao **Dono do
Mercado** no vilarejo: **Pão rústico 5◉** (`pao`) e
**Fruta da estação 4◉** (`fruta`). A **maçã** (`maca`,
também do mercado) conta como fruta. Ordem de oferta:
pão, depois fruta, depois maçã; consome 1 por
alimentação válida.

## Comportamento como pet

Sem colisão, sem dano, sem luz pesada nova (mesmo fill
frio baixo sem sombra do companion). Reusa asset/clips.

| Zona | Comportamento |
|---|---|
| Vilarejo | Segue o Nino de perto: voa atrás quando ele se afasta (>8 m), caminha no chão atrás dele e pousa ao lado (~2,3 m, idle olhando para ele) quando ele para. Teleporte/volta de zona: alcança já perto. |
| Floresta | Atravessa o loading pelo portão sul com o Nino (chega voando e pousa perto); segue pela trilha igual ao vilarejo, inclusive até ao portal da mina. |
| Mina | Acompanha até à **entrada** e **espera pousado ao lado do trilho** (ENTRADA + 2,8 m leste), sem entrar no puzzle do totem/alavanca nem na arena do Boss Minerador (opção segura). Ao sair para a floresta, reencontra o Nino. |
| Fazenda | Atravessa o loading pela bifurcação oeste; segue no lote e pousa ao lado. Se o Nino entra na **casa construída**, espera pousado lá fora, onde estava quando ele entrou; quando ele sai, volta a acompanhar. |
| Interiores do vilarejo | Catedral/taberna/forja: espera pousado num poleiro lá fora (como pré-pet); desce ao lado do Nino quando ele sai e para. |

Módulo separável `scripts/corvo_pet.gd` (padrão
cidadãos/lobo/kit): regra pura de alimentação + corvo
pet nas zonas fora do vilarejo. No vilarejo o nó do
companion existente é reusado, sem duplicar.

## Persistência (save v4, migração segura)

Chave opcional `"corvo"` dentro de `vilarejo/estado`:
`{alimentacoes, ultimo_dia, pet}`. Save antigo sem a
chave carrega pré-pet (0/-1/false); valores são
normalizados (contagem 0–3, pet também derivado da
contagem). O estado atravessa zonas pelo `EstadoZona`
(espelho sincronizado ao sair do vilarejo e gravado por
merge nas outras zonas, preservando o resto do save).
Alimentar grava já no vilarejo (autosave também grava).

## Auditoria (VM/Xvfb, não é S24)

- Vilarejo `--corvo-pet`: regra sem item, prompt
  (oculto sem item / visível com pão), dia 1 conta e
  consome, mesmo dia não conta nem consome, dia 2 conta,
  terceira vira pet, prompt some depois, save round-trip
  + save antigo pré-pet, pet segue, pousa perto, espera
  fora da catedral. Capturas locais
  `capturas/360-corvo-pet-alimentando.png` …
  `363-corvo-pet-espera-interior.png`.
- Floresta/mina/fazenda `--corvo-pet` (força pet só na
  auditoria, sem gravar save): segue e pousa perto na
  floresta (`capturas/floresta-corvo-pet.png`), espera na
  entrada da mina (`capturas/mina-corvo-pet-espera.png`),
  segue/pousa/espera fora da casa/reencontra na fazenda
  (`capturas/fazenda-corvo-pet.png`).
- Resultados (2026-12-30, VM/Xvfb): vilarejo
  `--corvo-pet` 157/157 (10 checks novos `corvo_pet_*`),
  floresta `--corvo-pet` 3/3, mina `--corvo-pet` 3/3,
  fazenda `--corvo-pet` 5/5. Regressões sem regredir:
  `--corvo` 156/156, `--rapido` 147/147, `--floresta`
  15/15, `--mina` 20/20, `--fazenda` 21/21.

Pendente: CI/APK e prova no S24 (toque no prompt, FPS/
thermal com o pet a acompanhar) — VM/Xvfb não é o
aparelho.
