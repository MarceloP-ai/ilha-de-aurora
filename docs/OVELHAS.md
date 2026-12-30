# Ovelhas — floresta, seguir com trigo, curral, tosquia, abate (2026-12-30)

Integração ao jogo base por ordem expressa do Marcelo, a partir do
asset aprovado em `~/workspace/godot/ovelha/` (variantes
creme/cinza/marrom/preta + tosquiadas, 11 superfícies/1 material/
444 tris com lã, 312 tosquiada, 5 clips
idle/caminhada/pastando/dano/morte, emissivo zero, balido de
síntese própria CC0 em 3 takes). Sem objetivos, missões ou
marcadores. Validação VM/Xvfb — **não é prova no S24**; CI/APK
pendentes; sem ZIP/APK manual.

## Comportamento

- **Floresta**: rebanho selvagem de 5 (2 creme, cinza, marrom,
  preta rara) numa clareira ao sul do território da alcateia,
  pastando/andando com líder e coesão. Fogem devagar se o Nino
  correr até elas; aceitam aproximação furtiva (agachado) ou com
  trigo equipado; aproximação normal muito perto afasta um passo.
  Balido ocasional com distância/cooldown pelo `AudioLume`
  (evento `ovelha_balido`, 3 takes CC0).
- **Seguir com trigo**: trigo é o item real da colheita da
  fazenda; equipado pela Mochila (toque põe na mão/guarda, não
  consome), uma ovelha perto passa a seguir o Nino pela trilha
  dos passos dele (atravessa portão/porteira sem atravessar
  parede) e atravessa o loading floresta → vilarejo → fazenda.
  Sem trigo equipado ela para e pasta onde está (o estado
  "seguindo" não se perde).
- **Curral**: na fazenda, ao entrar numa área cercada
  (cerca/porteira/parede fechando a área; porteira conta como
  fecho e a passagem física dela continua livre) a ovelha vira
  **residente**: pasta e anda dentro do curral (caminho por
  células), estado salvo, não some nem duplica ao recarregar
  zonas. Residente pode ser atraída de novo com trigo (Nino
  dentro do curral) para mudar de lugar.
- **Tosquia**: tesoura de tosquia (item novo) na **forja da
  fazenda: 2 ferro + 1 madeira**, uma só — obtenção mínima
  coerente, sem economia nova. Com a tesoura no inventário,
  prompt discreto perto (E/botão) gera **+1 lã**, troca para a
  variante tosquiada da mesma cor e a lã cresce de volta em
  **3 dias de jogo**.
- **Abate**: dano do kit (floresta: espada/arco/etc.; fazenda:
  U/botão Cortar com arma equipada perto dela), morte sem gore
  (clip morte, some), drop **+2 carne de cordeiro +1 couro**.
  O lugar no rebanho selvagem renasce no dia seguinte, sem
  duplicar residentes do curral.
- **Lobo**: um lobo da alcateia em patrulha caça a ovelha
  selvagem próxima (persegue, morde, sem gore; desiste se ela
  fugir para sul, se o Nino se aproximar ou após ~7 s). Na
  fazenda não há lobos: curral fechado protege as residentes
  por construção da zona.

## Itens novos na Mochila (40 → 43)

`la` (Lã), `carne_cordeiro` (Carne de cordeiro), `tesoura`
(Tesoura de tosquia). Trigo e couro já existiam. Ordem antiga da
Mochila migra com os novos no fim.

## Save v4 compatível

Chave opcional `"ovelhas"` dentro de `vilarejo/estado`
(`ausentes_dia`/`tosquias_dia` por lugar do rebanho,
`residentes`, `seguindo`), via `EstadoZona` com merge — nunca
apaga chaves. Save antigo sem a chave carrega com o rebanho
intacto e sem residentes; versão continua 4.

## Técnico

- Assets `modelos/ovelha/*.glb.b64.txt` (8 GLB) +
  `audio/animais/ovelha_balido_*.wav.b64.txt` (3 takes),
  padrão b64 do projeto, `include_filter *.b64.txt` já existente.
- Módulo separável `scripts/ovelhas.gd` (padrão corvo/cidadãos);
  zonas ligam ganchos (dia/modo/altura/colisão/banner/itens/
  curral/alcateia). Sem colisão pesada (sem corpo físico), sem
  luzes novas, sombra só no líder/seguindo/primeira residente,
  culling por distância (55 m) como os setores da floresta.
- Áudio: 32 eventos / 92 ficheiros no `AudioLume`
  (`--auditar-audio`).

## Auditoria (VM/Xvfb, não S24)

- Floresta `--ovelhas`: 16 checks, 0 falhas (rebanho/coesão,
  fuga ao correr vs furtivo/trigo, seguir, tosquia + lã +
  crescimento, abate drops, lugar ausente no dia e respawn no
  dia seguinte sem duplicar, lobo caça selvagem, save antigo).
- Fazenda `--ovelhas`: 10 checks, 0 falhas (curral fechado
  protege, seguindo chega, vira residente, recarregar sem
  duplicar, pasta dentro da cerca, tosquia, crescimento,
  tesoura na forja, abate residente e não volta).
- Vilarejo `--ovelhas`: 5 checks, 0 falhas (seguindo atravessa
  o vilarejo, espera sem trigo, tosquia pelo prompt, estado
  preservado p/ a fazenda).
- Capturas em `capturas/`: `floresta-ovelhas-clareira.png`,
  `floresta-ovelhas-seguindo-trigo.png`,
  `fazenda-ovelhas-curral.png`, `floresta-ovelhas-tosquiada.png`
  (+ `fazenda-ovelhas-tosquiada.png`,
  `ovelhas-vilarejo-seguindo.png`).
- Regressões VM/Xvfb: floresta `--floresta` 15 OK, fazenda
  `--fazenda` 21 OK, vilarejo `--rapido` 147 OK, áudio
  `--auditar-audio` 145 checks/0 falhas, kit `--kit-armas`
  162 checks/0 falhas.

Margem honesta: toque/FPS/thermal no S24 pendentes; balido
sintetizado sem escuta humana; reprodução/crias e venda de lã
não foram pedidos nem implementados.
