# Auditoria do Item 1 — StandardMaterial3D + laboratorio_visual

Data: 2026-12-09 · Godot 4.7.2 · Repositório: MarceloP-ai/ilha-de-aurora, branch main

## Status: APROVADO

Após as correções abaixo. Nenhum defeito nos materiais em si.

## 1. Cenas do laboratório — todas abrem e correm com 0 erros

Importação headless do editor: 0 ERROR. As 11 cenas correram em Xvfb/opengl3,
40 quadros cada, 0 SCRIPT ERROR e 0 erros do Godot (só ALSA, VM sem placa de som).

| Cena | Nós / malhas | Materiais |
|---|---|---|
| laboratorio_visual/Main.tscn | 29 / 24 | 15/15 |
| terreno/TerrenoBase.tscn | 8 / 4 | 4 de terreno |
| terreno/MisturaBiomas.tscn | 20 / 16 | 4 de terreno |
| terreno/TexturasRuido.tscn | 11 / 7 | 6 com textura |
| vegetacao/Grama.tscn | 16 / 12 | grama + folha |
| vegetacao/Arvores.tscn | 11 / 7 | grama + tronco + folha |
| vegetacao/Pedras.tscn | 8 / 4 | areia + rocha |
| agua/AguaTeste.tscn | 8 / 4 | areia + água + espuma + rocha |
| shaders/VentoVegetacao.tscn | 8 / 3 | grama + folha |
| shaders/EfeitosAmbiente.tscn | 8 / 3 | grama + folha |
| ui/HUDTeste.tscn | 8 / 0 | UI, TemaBase.tres |

Nenhuma cena tem GridMap. O Main.tscn usa os 15 materiais, confirmado em runtime.

## 2. Materiais completos (6)

Todos com albedo, normal e roughness em ficheiro externo, 0 PackedByteArray.

- areia: tex/nrm/rgh_areia.png próprios; cor (1.14, 1.12, 1.06, 1); roughness 1.0
- areia clara: tex_areia_clara.png próprio; nrm/rgh partilhados com a areia
- grama: tex/nrm/rgh_grama.png próprios; cor (1.14, 1.12, 1.06, 1); roughness 1.0
- grama escura: tex_grama_escura.png próprio; nrm/rgh partilhados com a grama
- água simples: tex/nrm/rgh_agua.png próprios; alfa 0.78; roughness 0.14; sem shader
- espuma: tex/nrm/rgh_espuma.png próprios; alfa 0.42; roughness 0.4; emissão (0.45, 0.68, 0.82) × 0.05

Partilhas julgadas CORRETAS, a manter: mesma superfície, só a cor base muda.

## 3. Materiais incompletos (9) — cor lisa, sem textura

rocha (0.45, 0.47, 0.52), folha (0.32, 0.58, 0.18), tronco (0.45, 0.30, 0.16),
pele (0.93, 0.78, 0.62), cabelo (0.25, 0.16, 0.10), roupa (0.16, 0.55, 0.62),
madeira (0.58, 0.40, 0.20), metal (0.85, 0.87, 0.90; metallic 0.35),
telha (0.32, 0.58, 0.18).

Atenção especial: terra/areia — completa. Rocha — incompleta. Areia clara — completa
(albedo próprio + nrm/rgh partilhados, correto). Grama escura — completa (idem).

## 4. Decisão para cada material incompleto

- rocha → (a) normal e roughness PRÓPRIOS, a gerar no Item 2/3. Ruído grosseiro,
  baixa frequência, semente própria. Não é bloqueador; o liso atual não é defeito.
- folha → (b) REUTILIZAR nrm/rgh da grama (nrm_grama.png / rgh_grama.png).
  Aplicar no Item 2.
- tronco → (a) PRÓPRIAS, a gerar no Item 2. Veios verticais de casca.
- pele → (c) NENHUMA — intencionalmente liso (vinil). Manter.
- cabelo → (c) NENHUMA — intencionalmente liso (vinil mate). Manter.
- roupa → (c) NENHUMA — intencionalmente liso (tecido de boneco). Manter.
- madeira → (a) PRÓPRIAS, a gerar no Item 2 (veios; partilhar com o tronco
  se o padrão servir — decidir no Item 2).
- metal → (c) NENHUMA — intencionalmente liso (chapa polida). Manter.
- telha → (b) REUTILIZAR nrm/rgh da grama, como a folha. Aplicar no Item 2.

Resumo: 3 com texturas próprias a gerar (rocha, tronco, madeira), 2 a reutilizar
a grama (folha, telha), 4 intencionalmente lisos para sempre (pele, cabelo, roupa, metal).

## 5. Texturas — importação correta (14/14)

14 PNGs com 14 .import; todos CompressedTexture2D 256×256; 0 ERROR no import.
materiais/texturas/ = 705.217 bytes; materiais/ total = 723.000 bytes.

## 6. Água simples e espuma — corretos

Água: alfa 0.78, roughness 0.14, sem shader, turquesa; mais viva que a água da
ilha (sem fresnel), como previsto. Espuma: faixa fina junto à margem, alfa 0.42,
emissão 0.05; não lê como neve/gelo.

## 7. Problemas encontrados (3, todos no laboratório)

1. Câmeras descentradas em 8 das 10 sub-cenas (defeito real, sistemático):
   posição (0, y, z) com yaw 45° empurra o conteúdo para a direita e corta na
   borda. Main.tscn e TexturasRuido.tscn estavam certos.
2. Texto placeholder cortado em VentoVegetacao/EfeitosAmbiente (linha ~110 chars,
   fonte 48, maior que a viewport).
3. Título do Main sobreposto à copa da árvore (y=4.6).

Não encontrados: rosa/magenta, materiais pretos, texturas em falta, painéis
sobrepostos, geometria cortada no Main.tscn, referências quebradas.

## 8. Correções aplicadas (só em res://laboratorio_visual/, 9 ficheiros)

- Câmeras: TerrenoBase e MisturaBiomas (0, 9, 9) → (6.4, 9, 6.4); Arvores
  (0, 8, 9) → (5.7, 8, 5.7); Grama, Pedras e AguaTeste (0, 7, 8) → (5, 7, 5);
  VentoVegetacao e EfeitosAmbiente (0, 6, 7) → (4.2, 6, 4.2).
- Textos placeholder partidos em linhas que cabem na viewport.
- Título do Main: y 4.6 → 6.0.
- Nenhum material alterado. Re-verificação: 11 cenas, 0 erros do Godot,
  confirmação visual de cada correção.

Commit das correções: 149a25344599aca7d783b664b7f294becaa31d63 (9 .tscn, snapshot).

## 9. Capturas de tela (re-renderizadas após as correções)

- ilha-de-aurora-lab-dia.png — MD5 a3ed3c8b608a8de5d5f1d0dfb2ded936
- ilha-de-aurora-lab-materiais.png — MD5 e98ccd936d5957567a83e76a563f8f56
- ilha-de-aurora-lab-amostras.png — MD5 8f6a71541dd267f952db83136f402e14

Sem rosa/magenta, sem materiais pretos, sem texturas em falta.

## 10. Ilha principal — intacta e a funcionar

MD5s verificados antes, durante e depois da auditoria:

- scenes/main.tscn — bdfcac8871f6d30143e528eddaaea025
- scripts/main.gd — 5e7cd409d310985baa9c8ac8eb802f6a
- mesh_library.res — deadbc659c939e04faeb6bab0b366ec0
- shaders/water.gdshader — cca0f387439389e6d45bfde7118dec6d

Regressão (Xvfb): re-teste 6/6 PASS — missão 0→1 nos destroços, coletar 3
acumulado, tocha criada, cama (2,3) confirmada, dormir 22:00→06:49 com missão
completa e acordar no chão y=1.000. Calor 100→73.3 em 120 quadros longe do fogo
e 73.3→100.0 na fogueira (PASS). Save/load exato PASS e Mochila 12/7/5 PASS
(após corrigir 2 artefactos do guião de teste). 0 SCRIPT ERROR.

## 11. Teste no celular — PENDENTE DO UTILIZADOR

Não foi possível correr o telefone na auditoria. Procedimento: puxar a main no
S24, abrir o project.godot no Godot 4.7.2, abrir laboratorio_visual/Main.tscn e
Play; anotar FPS (alvo 60), tempo de carregamento, estabilidade ao fim de 30 s
e artefactos visuais; repetir para TexturasRuido.tscn e AguaTeste.tscn; enviar
uma captura do Main.tscn no telefone e os 4 valores.

## 12. Recomendação: AVANÇAR PARA O ITEM 2

Item 1 APROVADO. Nada mais precisa de ser corrigido antes do Item 2
(NoiseTexture2D + FastNoiseLite), que usa TexturasRuido.tscn e MisturaBiomas.tscn
e gera as texturas próprias decididas acima para rocha, tronco e madeira, e
aplica as reutilizações da grama na folha e na telha.
