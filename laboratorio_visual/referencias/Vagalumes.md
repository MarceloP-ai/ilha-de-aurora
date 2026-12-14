# Vagalumes (folhas do Marcelo, duas imagens — 2026-12-13)

Modelo `378626_27_jnky.jpg` + texturas `378627_28_gnxj.jpg`.
Extração direta (`tools/extrair_texturas_vagalumes.py`, grade
242 px): `vagalume_casco`, `vagalume_torax`, `vagalume_ventre`,
`vagalume_abdomen`, `vagalume_asa` (alfa) e `vagalume_halo`
(alfa) em `materiais/texturas/`. Paleta amostrada:
`#403c3d #2d2e32 #dc9444 #ce7742 #c0946d #58463a #f6fe97
#e0f49f #fefbb6 #e6f4f5 #bee2e2 #fdfff5`.

## Comportamento padronizado

- Só à noite: fade pelo `night_factor` do ciclo de 15 min
  (entra ao entardecer, sai ao amanhecer; de dia invisíveis,
  0 draw calls).
- 30 vagalumes: praia sul (10, perto da água), grama/centro
  (12, vegetação) e templo/ruínas (8).
- Voo lento em curvas suaves (Lissajous determinístico) a
  ~2–3,5 m de altura; desviam suavemente do Nino, sem colisor.
- Piscar individual (período 2,4–4,6 s, pulso suave com pausa
  escura), asas a bater, halo falso — nenhuma OmniLight.

## Implementação

`scripts/vagalumes.gd`, criado em runtime por `main.gd` depois
das ruínas. 5 MultiMesh (corpo voxel com texturas da folha,
abdómen com shader `vagalume_abdomen.gdshader` e
INSTANCE_CUSTOM para piscar/fade, asa esquerda/direita, halo
billboard) = 5 draw calls à noite. Modelo: cabeça escura com
olhos e antenas, tórax laranja, élitros escuros, seis patas,
asas translúcidas pálidas e ponta do abdómen amarelo-verde
brilhante.

Capturas: `ilha-de-aurora-vagalumes-{dia,entardecer,
praia-noite,grama-noite,templo-noite,perto}.png`.
Sonda: `laboratorio_visual/ferramentas/auditar_vagalumes.gd`.
