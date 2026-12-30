# Banners de nome de zona/local

Ordem do Marcelo (2026-12-30): locais nomeados sem banner
ganham placa de madeira discreta com o nome em
MedievalSharp, sem objetivo nem marcador.

- **Entrada de zona** (`ui/banner_zona.gd`): Floresta,
  Mina e Fazenda mostram o banner ao entrar pelo loading;
  o retorno ao vilarejo (da floresta ou da fazenda) mostra
  "Vilarejo" pelo sistema de banner de locais existente.
  A primeira entrada no jogo (boot no vilarejo) não
  mostra, para não poluir a abertura.
- **Descoberta de local**: Covil dos Lobos e Acampamento
  dos Bandidos só anunciam de perto (≤10 m do centro),
  sem marcador no mundo; rearmam ao sair (≥14 m).
- **Anti-spam**: cooldown por nome partilhado entre cenas
  (30 s zona, 60 s local) — ir e voltar pelo loading não
  repete; fila de 1 quando dois disparam juntos.
- **Apresentação**: mesma arte de placa do banner de
  locais do vilarejo, topo central, entra/fica ~2,2 s/
  some; reduzir movimento desliga o deslize (só fade);
  escala de texto 100–130% respeitada; nome longo encolhe
  a fonte até caber na placa.
- Auditoria: `tools/auditar_banners_zona.gd` (15 checks,
  capturas em `capturas/banner-zona-*.png`), VM/Xvfb —
  prova no S24 pendente.
