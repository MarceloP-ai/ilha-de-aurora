# Áudio — Fase 4 (2026-12-30)

Integração dos 26 eventos CC0 do pacote de teste
(`audio-sfx-teste`) às ações reais, sem mudar mecânicas.
Em 2026-12-30 somaram-se 5 eventos de animais por síntese
própria CC0 (`tools/gerar_sons_animais.py`, sem samples):
corvo pouso/alimentado/alerta e cervo alerta/fuga —
31 eventos, 89 ficheiros no total.

## Assets e licenças

- 89 ficheiros (29 one-shots × 3 takes + 2 loops OGG) em
  `audio/<categoria>/<ficheiro>.b64.txt`: base64 do
  WAV/OGG, padrão do projeto para push/CI sem binário
  solto; o preset Android já tem
  `include_filter="*.b64.txt"`, por isso entram no APK.
  Descodificados em runtime (`load_from_buffer`), sob
  demanda e com cache, em `scripts/audio_lume.gd`.
- Tamanho: 4.339.996 bytes raw (≈4,14 MiB);
  5.862.916 bytes em base64 (≈5,59 MiB) no repo/APK.
- Origem/licença por ficheiro: `CREDITS_AUDIO.md`
  (CC0; loops com síntese/processamento próprio CC0).
- AudioEventSystem (geegaz, MIT) em
  `addons/audio_event_system/` (sem demo; pools do
  manager reduzidos para Mobile: 24/4/4). Cada evento é
  um `AudioEvent`: take aleatório, pitch 0,92–1,08,
  volume base ±1,5 dB.

## Barramentos e configurações

`SFX` / `UI` / `Ambience` → `Master`, criados pelo
autoload `AudioLume`. O interruptor "Som" existente e
três volumes novos (Efeitos/Interface/Ambiente,
0–100% em passos) vivem nas Configurações do vilarejo e
persistem em `user://ilha_settings.cfg`
(`hud/som`, `hud/volume_sfx|ui|ambience` opcionais —
settings antigos sem as chaves usam 85/85/70%).
Os tons sintetizados legados (`sound.gd`) seguem nos
nomes antigos, agora nos barramentos SFX/Ambience.

## Ligações por zona

- **Mineração**: floresta (comum/carvão=pedra,
  cobre/ferro=metal) e mina (+ouro=metal,
  âmbar=cristal); nó esgotado e recompensas = pickup.
- **Combate**: swing espada/machado conforme o item
  equipado (vilarejo/floresta/mina), impacto em
  boneco/cervo/bandido, lobo dano/derrota (portão e
  alcateia), boss dano/derrota, baú do acampamento.
- **Passos** por distância acumulada, superfície
  terra/grama/pedra por zona (trilha/covil/acampamento
  na floresta; pedra na mina; fundação/caminho/solo na
  fazenda; praça/interiores pedra, treino/bolsão terra
  no vilarejo); agachado −10 dB, correr +2 dB.
- **Fazenda/construção**: bloco madeira/pedra ao
  colocar (parede_porta=porta, porteira=porteira),
  demolir, machado na lenha, regador, colheita,
  coleta inicial, baú (abrir/depositar/retirar),
  fabricar (forja=metal, bancada=madeira) + confirmação.
- **UI**: clique em todo o `Button` novo (exceto botões
  de ação de jogo e meta `sem_clique_audio`),
  confirmação em equipar/comer/guardar/fabricar/
  recompensas, inventário ao abrir Mochila/baú.
- **Animais** (`tocar_distancia`: alcance, atenuação até
  −14 dB na borda e cooldown por evento, sem spam): corvo
  grasna ao pousar (vilarejo e zonas do pet, alcance 16 m,
  cooldown 8 s), ao ser alimentado (notas macias) e em
  alerta na reação ao ataque do Nino (cooldown 5 s);
  cervos bramem ao alertar (bramido gravado CC0,
  Sadiquecat/Freesound 826420+826419, aprovado por
  Marcelo em 2026-12-30) e bufam ao fugir (síntese
  própria CC0); alcance 26 m, cooldown 10/8 s, pitch
  0,92–1,08; os 2 grupos não duplicam.
- **Loops** (crossfade ~1,2 s na troca): mina =
  `loop_mina_eco` sempre; floresta à noite =
  `loop_floresta_noturna`; vilarejo/fazenda à noite
  reusam o mesmo loop mais baixo (grilos/vento rural);
  de dia nessas zonas não há loop — o pacote não tem
  loop diurno e nenhum asset foi inventado.

## Auditoria

`godot --headless --path . -- --auditar-audio` — 31
eventos existem/descodificam/tocam, 89 ficheiros,
alcance/cooldown das vozes de animais,
variação na faixa, barramentos, loops trocam de zona e
calam de dia, volumes/desligar refletem nos
barramentos, `include_filter` no preset. Passo igual
no CI antes do export. VM/headless não é escuta real
nem prova no S24 (pendente, como o resto).
