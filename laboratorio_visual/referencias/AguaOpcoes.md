# Água — opções de ferramenta (laboratório, 2026-12-13)

Marcelo incomodado com a água atual. Diagnóstico nas capturas:
a textura da folha lê como padrão de pirâmides por célula e a
margem é dura (células de água/espuma do GridMap).

## Vias comparadas (mesma cena, mesmas vistas)

- **A. Shader atual refinado** (`agua_opcao_a.gdshader`):
  texturas da folha mais calmas + `hint_depth_texture` para
  desvanecer e espumar na margem. Melhora a margem, mas o
  padrão por célula da textura continua a ler-se. Custo igual
  ao atual.
- **B. Plano único por profundidade** (`agua_opcao_b.gdshader`):
  um plano sobre a maquete, cor raso→profundo pela
  profundidade real da cena, cristas da folha discretas,
  ruído procedural, especular. Superfície contínua, sem
  grelha; 1 draw call. Limites medidos: o fundo plano da
  maquete torna a faixa de espuma por profundidade fraca
  (manter células de espuma ou máscara de distância à terra
  cozida do GridMap) e o plano precisa de recorte ao
  footprint da base + saia lateral com gradiente.
- **C. Brinquedo em faixas** (`agua_opcao_c.gdshader`):
  plano subdividido, ondas de vértice suaves (Gerstner leve),
  cor cel escalonada e cristas brancas. Essência maquete,
  mas lê chapado/pintado e sem margem (precisa das células
  de espuma). ~25 mil triângulos, 1 draw call.
- **StandardMaterial3D animado**: sem profundidade nem
  margem; volta ao padrão por célula. Rejeitado.
- **Partículas de espuma**: custo e ruído visual em ortho;
  só como tempero, nunca a base. Rejeitado como via.

## Recomendação

**B híbrido**: plano único com ShaderMaterial +
`hint_depth_texture` (a melhor ferramenta do Godot para
isto), cristas da folha discretas para manter a essência,
células de espuma atuais mantidas na margem, recorte ao
footprint da maquete e saia lateral com gradiente de
profundidade. Colisão/limites continuam nas células
invisíveis do GridMap. Dia/noite pelos mesmos
`night_factor`/`sunset_factor`.

Draw calls praia (VM llvmpipe, não FPS do S24): A 170,
B 171, C 171 — diferença desprezável; o ganho é visual.
Produção intacta (MD5s conferidos). Capturas
`ilha-de-aurora-agua-opcao-{a,b,c}-{praia,perto,panorama,
entardecer,noite}.png`; sonda `auditar_agua_opcoes.gd`,
0 erros.
