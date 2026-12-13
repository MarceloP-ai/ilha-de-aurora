# Água nova (folhas do Marcelo, duas imagens — 2026-12-13)

Modelo `378620_25_c0pt.jpg` + texturas `378621_26_m66g.jpg`.
Extração direta (`tools/extrair_texturas_agua.py`, grade 242 px):
`agua_superficie`, `agua_ondas`, `agua_profunda`, `agua_margem`,
`agua_causticas`, `agua_bolhas` (alfa), `espuma_faixa` (alfa),
`agua_faixa_margem` em `materiais/texturas/`. Paleta amostrada:
`#ffffff #a9e6ea #5acbcf #2fc3d1 #299db4 #1d8097 #b0d8d7
#a0e0e7 #dec79e #386675 #d6edef #9dd5d3`.

## Aplicação

- `shaders/water.gdshader`: amostragem por **coordenadas do
  mundo** (tile ~5 m atravessa as células sem marcar a grelha),
  duas escalas/direções misturadas, mancha lenta para a profunda,
  cáusticas e bolhas a derivar, face lateral com gradiente de
  profundidade. Alfa 0,78 / lateral 0,92, colisão e
  `night_factor`/`sunset_factor` inalterados.
- `shaders/espuma.gdshader` (novo): faixa de onda branca da
  folha por UV do mundo, duas camadas cruzadas, pulso lento;
  substitui o StandardMaterial3D com `uv1_offset` por célula.
  `main.gd` passa só `night_factor`.
- `mesh_library.res` regenerada (água/espuma ShaderMaterial).

Capturas: `ilha-de-aurora-agua-{praia-dia,margem-perto,
entardecer,noite,panorama}.png`.
