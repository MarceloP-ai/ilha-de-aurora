# Vilarejo medieval — zona inicial (2026-12-21)

Decisão do Marcelo: abandonar praia/premissa do naufrágio e
investir na temática medieval. O vilarejo da prévia isolada
(`vilarejo-medieval-previa`) entrou no jogo base como zona
inicial jogável.

- Boot: loading LUME → `scenes/vilarejo_medieval.tscn`.
  Nino (oficial de produção, escala 1.3) começa junto ao
  portão sul, de manhã, com objetivo medieval (taberna →
  mercado → catedral → loja do Rui → treino → portão).
- Conteúdo: praça/mercado/fonte, catedral acessível,
  Taberna do Lume acessível, loja/forja do Rui, treino com
  arco, 12 casas, lago escavado, muros/portão, vegetação,
  animações ambientais e ciclo dia/noite com relógio.
- NPC: exatamente 1 — Rui, o ferreiro (método do Nino),
  rotina diurna de 28 s, fecho 17:30, noite em casa,
  sono 21:00–05:30, amanhecer e reabertura; diálogo e
  reparo só em horário de trabalho.
- Sistemas de produção reaproveitados
  (`scripts/vilarejo_sistemas.gd`): som, modo foto, prova
  de aparelho, Mochila organizável, Configurações/
  acessibilidade e save.
- Save: mesmo `user://ilha_save.cfg`, versão 4. Save
  antigo da ilha (v3 ou anterior) migra automaticamente:
  todas as secções ficam preservadas como `legado_*` e o
  jogador começa no portão sul; settings em
  `user://ilha_settings.cfg` intactos. `config/name`
  interno continua "Ilha de Aurora" para não esconder
  dados. A ilha antiga fica arquivada no código
  (`scenes/main.tscn`), fora do caminho inicial.
- Arco: mira com tremor e nível persistente no save v4
  (save antigo sem os campos começa Nv.1/0 XP). XP por
  acerto — centro 12, anéis 9/6/3, boneco 5; subir pede
  30 XP no Nv.1 e +25 por nível até ao Nv.10. Tremor cai
  com o nível e sobe com distância, energia baixa,
  desgaste e fadiga de segurar; arrasto de dedo ou
  joystick compensa, botão cancela a mira.
- Auditoria: `--rapido` na cena do vilarejo (98 checks),
  `--integracao` no boot completo (sistemas/save/painéis/
  captura) e `tools/auditar_loading.gd -- --rapido` (CI).
- Prova no S24 pendente: FPS/toque/legibilidade não estão
  provados por VM/Xvfb.
