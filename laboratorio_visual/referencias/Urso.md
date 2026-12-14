# Urso da caverna GLB — laboratório (2026-12-14)

Criatura da folha do Marcelo (`390343_12_igvk.png`:
4 vistas, partes individuais com destino de textura,
medidas/escala, amostras seamless grandes e posturas
quadrúpede/bípede com o Nino), modelada no Blender e
importada em GLB, mesmo método da caverna. Só o
modelo e poses de prévia — sem IA, combate ou
comportamento. Produção intacta; comportamento e
aplicação no jogo base pendentes de aprovação.

## Pipeline

1. `tools/extrair_texturas_urso.py`: recortes diretos
   das quatro amostras da folha (pelagem marrom,
   bege do focinho/interior, escuro de
   garras/focinho, musgo de detalhe), cor/contraste
   originais, tileáveis por mistura de bordas;
   atlas `materiais/texturas/urso_atlas.png` 3x2
   (pelagem/bege/garras/musgo/pelagem escura
   derivada/bege claro derivado).
2. `tools/modelar_urso_blender.py` (bpy 5.3.1
   headless): caixas arredondadas com ruído orgânico
   leve, leitura voxel da folha. Partes individuais
   com pivô próprio e hierarquia para pose/animação
   futura sem esqueleto nesta etapa:
   `Torso` (raiz, pivô no quadril) > `Cabeca` >
   `Focinho`, e `Torso` > `PernaDianteiraEsq/Dir`,
   `PernaTraseiraEsq/Dir`, `Cauda`. Destinos de
   textura na UV2 (x = região do atlas, y = modo/
   escala do triplanar), com o flip de V do glTF
   decodificado no shader (auditoria da caverna).
   GLB sem Draco com texturas embutidas, `.blend`
   editável ao lado com importador `keep`.
3. No Godot, `Urso.tscn` aplica a textura das
   amostras por cima em triplanar contínuo
   (`urso_glb_continua.gdshader`) e mostra as vistas
   iso/frente/lateral/trás/partes (explodido com
   rótulos)/quadrúpede (perfil com cotas)/bípede/
   escala (quadrúpede + Nino + bípede)/caverna
   (urso à entrada da caverna de produção)/idle
   (respiração)/andar (passo diagonal). As poses
   rodam os pivôs das partes; a bípede roda o torso
   no quadril, a cabeça compensa, as dianteiras
   viram braços e as traseiras ficam plantadas.

## Medidas medidas na malha (sonda `auditar_urso_glb.gd`)

- Quadrúpede: **1,75 m** de altura, **2,44 m** de
  comprimento (folha: 1,75 × 2,40 m), 1,42 m de
  largura, patas assentes no chão.
- Bípede (pose do laboratório): **2,82 m** de
  altura (folha: 2,85 m), **1,55 m** de largura
  dos ombros/braços (folha: 1,55 m).
- 5.972 triângulos, 21 superfícies (uma por
  material em cada parte), GLB de 794.676 bytes
  (quase só texturas embutidas).
- Destinos UV2 auditados parte a parte (pares
  região/1−modo): pelagem no corpo, pelagem escura
  na corcova/sobrancelhas, bege no focinho/barriga/
  interior das orelhas, bege claro no topo do
  focinho/brilho dos olhos, escuro em
  garras/nariz/olhos/boca, musgo discreto no dorso.

## Limites honestos

- Modelo gerado por script, não esculpido à mão: a
  cabeça ainda lê um pouco fundida com o torso de
  perfil e as orelhas são discretas.
- 21 superfícies/draw calls por causa dos materiais
  por parte; em produção vale fundir por material
  ou reduzir slots.
- Poses são prévias estáticas/animadas no
  laboratório (idle/andar por código nos pivôs),
  sem esqueleto, colisão, IA ou comportamento.
- Validação visual/FPS no S24 pendente.
