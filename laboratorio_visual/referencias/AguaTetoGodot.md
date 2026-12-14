# Água — teto do Godot para Ilha de Aurora (2026-12-13)

Pergunta: qual o máximo que o Godot entrega em água mantendo
a essência (diorama ortho 45°, Mobile, S24 120 FPS)?

## Hoje (produção + opção B do laboratório)

Produção: células GridMap com textura da folha — padrão por
célula e margem dura. Opção B (lab): plano único, cor
raso→profundo por `hint_depth_texture`, cristas discretas,
ruído, especular, 1 draw call, células de espuma mantidas.

## Máximo recomendado no Mobile (sem trocar renderer)

Shader espacial próprio num plano recortado à maquete:
depth fade Beer-Lambert, refração por `hint_screen_texture`
(distorce o fundo), dois normal maps em scroll cruzado,
Fresnel para céu, glitter especular do sol, ondas Gerstner
leves de vértice (amplitude pequena, essência brinquedo),
espuma por profundidade + ruído animado, cáusticas
projetadas no fundo raso (textura animada no shader do
fundo ou decal), saia lateral em gradiente, dia/noite por
uniformes. Reflexo: céu procedural + ReflectionProbe
estática (Mobile suporta, 8/malha). Custo: 1 draw call,
custo por pixel moderado; leitura de screen/depth quebra
subpasses no Mobile (penalidade real, medir no S24).
Interação barata: ondulações em anel por uniformes
(posição/tempo de até N eventos), esteira simples atrás de
objetos, flutuação por amostragem analítica da mesma onda
no CPU (sem física de fluido).

## Teto absoluto Godot (Forward+ desktop)

Tudo acima + SSR nativo (só Forward+; transparente exige
shader SSR próprio), SDFGI/VoxelGI, fog volumétrico, TAA,
sombras PCSS direcionais, compute shaders para FFT de
ondas (Tessendorf), simulação de ondulações em textura
(compute), cáusticas por ray tracing falso/projeção
avançada, reflexos planares por segunda câmera/Viewport.
Nada disso é viável a 120 FPS no S24 nem combina com
ortho diorama: em 45° ortográfico não há horizonte nem
ângulo rasante, Fresnel/reflexo leem pouco, e realismo
quebra a essência de maquete.

## Limites honestos

- Sem simulação de fluido real (SPH/FLIP) nativa: seria
  compute próprio, caro e fora da essência.
- Transparência: ordenação por objeto; água única evita
  quase tudo, partículas/objetos submersos transparentes
  continuam limitados.
- Subaquático: possível (fog/cor por câmera abaixo do
  plano), mas a câmera ortho nunca mergulha — ganho zero.
- Mobile: sem SSR/SSAO/SSIL/volumétrico; HDR limitado
  por padrão; MSAA máx 4x.

## Veredito

O teto útil é a B enriquecida (refração + normais +
glitter + Gerstner leve + espuma/cáusticas). Acima disso
é vitrine técnica que o S24 e o estilo não aproveitam.
