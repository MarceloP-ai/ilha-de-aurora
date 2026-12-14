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

## Auditoria de modelagem (2026-12-14, a pedido do Marcelo)

Verificação completa da geometria/topologia/proporções/simetria/pivôs/poses
antes de qualquer comportamento. Erros encontrados e corrigidos no
laboratório:

| Gravidade | Erro | Causa | Correção |
|---|---|---|---|
| Alta | Garras invertidas (ponta para dentro da pata, base larga para a frente; liam blocos escuros soltos) | Rotação X do cone a -102° | +102°, cone de 12 lados, 0,15 m, ponta para a frente/baixo |
| Alta | Orelhas enterradas atrás da testa (+5 cm), interior sem ler de frente; 48 triângulos degenerados e 24 arestas não-manifold | Bevel igual a metade da espessura das placas finas | Bevel limitado a 42% da menor dimensão; orelhas salientes até 1,75 m, interior bege virado para a frente |
| Alta | Volumes fechados apenas sobrepostos (faces internas e costuras de caixas empilhadas no tronco/cabeça/focinho/pernas) | Peças só juntadas (join), sem união | Boolean union por material antes do join; restam só componentes intencionais (detalhes embutidos) |
| Média/alta | Cabeça alta fundida no tronco, sem pescoço; topo da cabeça e corcova à mesma altura | Cabeça a 1,75 m como a corcova | Cabeça mais baixa (topo ~1,58 m sem orelhas), pescoço inclinado, corcova arredondada a 1,75 m |
| Média | Olhos cubos salientes metálicos, sobrancelhas enterradas/salientes, focinho curto e achatado, nariz/boca fendas no mesmo plano | Detalhes em caixas com ruído e amostra escura com brilho | Olhos pequenos rente à face, sem sobrancelhas (a folha não tem), focinho/mandíbula mais longos, nariz saliente, boca recuada, escuro escurecido no shader |
| Média | Corcova placa escura rectangular; 3 elipsóides de musgo como adesivos no dorso | Destino errado das amostras escura/musgo | Corcova na pelagem marrom; musgo fora do corpo (é detalhe do ambiente da caverna) |
| Média | Barriga caixa saliente sob o tronco / babador no pescoço, invisível no bípede | Posição/eixos errados para as duas posturas | Elipsóide oval na parte inferior do tronco: discreta no quadrúpede, oval no peito/barriga do bípede |
| Média | Pernas caixas empilhadas; 4 garras à frente e 3 atrás; patas compridas | Volumes sobrepostos e contagem inconsistente | Volumes unidos, patas mais curtas, 4 garras em cada pata |
| Média | Assimetria esquerda/direita e detalhes deformados | Ruído radial amostrado sem espelho e aplicado a olhos/garras | Ruído com \|x\| (simétrico), só na pelagem marrom, amplitude menor |
| Média | Caixas "insufladas" e costuras falsas de sombreamento | Smooth em todos os polígonos | Auto-smooth 0,65 rad: faces voxel planas, bevels suaves |
| Média | Andar afundava/flutuava, idle levantava/afundava as 4 patas, bípede olhava para baixo com patas em prateleira | Balanço 0,50 rad, escala Y no tronco, compensações curtas | Balanço 0,34 rad + elevação do tronco, idle só X/Z, cabeça bípede compensada 68°, patas dianteiras a 42° |
| Baixa | Comprimento 2,44 m (folha 2,40 m); cauda mal lia | Cauda recuada | Cauda avançada: 2,40 m exatos, cauda curta legível de trás/lado |

Métricas depois: quadrúpede 1,382 × 1,751 × 2,400 m; bípede 2,83 m de
altura e 1,49 m de largura total; 4.464 triângulos, 17 superfícies, GLB de
544.032 bytes. Topologia medida no GLB e guardada na sonda: 0 triângulos
degenerados, 0 faces viradas, 0 bordas abertas, 0 arestas não-manifold,
componentes só intencionais por parte (Torso 2, Cabeça 5, Focinho 4,
pernas 5, Cauda 1), pares de pernas simétricos ao centímetro, destinos
UV2 guardados. Contacto ao chão medido nos vértices reais (o AABB rodado
inventa penetração): andar entre -4 mm e +7 mm, idle a 0 mm.

Limites restantes: sem esqueleto (poses rodam pivôs das partes; pulsos,
mandíbula, orelhas e coluna não articulam), detalhes (olhos, interior das
orelhas, nariz/boca, garras) continuam componentes fechados embutidos por
desenho, e a leitura final no S24 continua pendente. Comportamento e
aplicação no jogo base pendentes de aprovação.
