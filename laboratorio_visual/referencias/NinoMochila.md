# Nino da Mochila desmontado — correção (2026-12-12)

Bug reportado pelo Marcelo no S24: na vista 3D da Mochila o Nino
estava desmontado — cabeça flutuante, tronco caído, um cubo ao
lado, sem pernas nem braços ligados.

## Causa

`_reset_vp_pose()` em `ui/inventory.gd` repunha a pose de pé do
boneco da vista com valores anteriores ao pivô no quadril
(commit `18f0fd76`):

- `CorpoGrupo.position = (0, 0, 0)` — desde o pivô no quadril o
  grupo vive em y=0,52 com os filhos do tronco deslocados -0,52;
  repô-lo em y=0 derrubava o tronco 0,52 e a cabeça (reposta em
  y=1,16) ficava a flutuar com um buraco de ~0,63 m (escala 1,3).
- Braços e pernas só tinham a rotação reposta; as posições
  deslocadas por `_seguir_tronco()` na pose deitado da intro
  (braços y~0,26 z~-0,58, pivôs das pernas y=0,19) ficavam —
  braços escondidos atrás do tronco (o "cubo ao lado") e pernas
  afundadas abaixo do disco.

## Correção

Só `_reset_vp_pose()`: repõe rotações E posições de volta às da
cena `nino.tscn` — CorpoGrupo (0, 0,52, 0), CabecaGrupo
(0, 1,16, 0), braços (±0,43, 1,10, 0), pernas (±0,17, 0,52, 0).
Nenhuma mudança em `nino.gd`: o pivô no quadril (excesso 0,000)
e a direção das pernas deitado ficam intactos.

## Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_nino_mochila.gd`
(Xvfb/opengl3, 1280×720): antes 7 erros (peças fora do sítio,
pés afundados, cabeça a flutuar); depois **erros=0** — peças nas
posições da cena, AABBs encadeadas pernas→tronco→cabeça sem
buracos, pés no disco, machado equipado aparece na mão direita
da vista com o braço a -1,0 e desequipar repõe, abas 12/7/5.
Draw calls Mochila aberta: 476 antes e depois.
Regressões: `auditar_pernas_deitado` erros=0,
`auditar_praia_recursos` erros=0 (missões 0→5), headless
120 quadros sem ERROR/SCRIPT ERROR.
