# Otimização do vilarejo inicial — checklist 2026-12-28

Aplicado localmente, sem APK e sem push.

## Visual 16x/32x
- Texturas procedurais de casas/catedral/praça/treino amostradas em blocos lógicos 32x (256/8) e materiais com `TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`.
- Atlas de árvores, casas, muros e cerca viva quantizados para 32 texels por célula e `filter_nearest_mipmap`.
- Vegetação baixa, árvores e cerca viva com `ALPHA_SCISSOR_THRESHOLD = 0.5` (alpha binário, sem blend).

## Desempenho
- 106 árvores convertidas para 51 `MultiMeshInstance3D` por variante+setor de 12 m, preservando culling, pivô/base e colisão dos troncos.
- Arbustos/vegetação baixa já estavam fundidos por setor de 12 m; barracas já estavam fundidas por destino na praça. Converter esses dois para MultiMesh aumentaria nós/tris visíveis, por isso a fusão foi mantida.
- Muros e casas já usavam `BoxShape3D`; cerca do treino ganhou 5 `BoxShape3D` físicos, com entrada oeste livre confirmada por raycast.
- Nós de desenho: 1.584 → 1.531. Tris totais: 361.902 → 362.058. Pior setor: 57.543 tris (inalterado). Colisores: 384 → 389.

## Noite
- Emissivo mantido em janelas, lampiões, vitrais/entrada da catedral e luzes práticas existentes.
- Fill frio direcional sem sombra, energia 0,20 só à noite, somado ao rim existente de árvores/muros/casas e ambiente noturno 0,44.

## Auditoria
- `--otimizacao`: 147/147 checks, 0 falhas, cerca=true, entrada livre=true.
- Capturas 314–319 em `capturas/`.
- FPS/draw da câmera de jogo medidos em VM/Xvfb llvmpipe; não é prova no S24.
- Perfil VM no portão sul (câmera de jogo): draw calls médios 811, primitivas médias 244.691; FPS VM 0,8 em llvmpipe não representa o S24.
