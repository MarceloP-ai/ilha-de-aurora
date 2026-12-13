# SkyBox — pesquisa e prévia no laboratório (2026-12-13)

O Marcelo está a pensar aplicar um SkyBox. Antes de mexer na
produção, compararam-se as vias do Godot 4.7 na cena real
(`SkyBoxLab.tscn` instancia `main.tscn`; o ciclo dia/noite manda
primeiro e só o material do céu muda).

## Estado atual (produção)

Já existe céu: `ProceduralSkyMaterial` em `main.tscn`, com as
cores topo/horizonte/chão animadas pelos keyframes de
`scripts/day_night.gd` (ciclo de 15 min), mais nuvens em blocos,
90 estrelas MultiMesh e lua em esfera. Ambiente com fonte Color
(não o céu), por isso trocar o SkyBox não muda a iluminação.

## Descoberta central

Com câmara **ortográfica a ~45°**, a direção de vista (EYEDIR) é
a mesma em todos os píxeis e aponta para baixo. Qualquer SkyBox
clássico — Procedural, Physical ou Panorama — lê como **uma cor
chapada** em volta da base da maquete: sem gradiente, sem disco
do sol, sem nuvens do panorama. As primeiras capturas das três
opções confirmaram: fundo plano, diferenças só de tom.

Para o céu ter vida neste enquadramento, o fundo tem de ser
desenhado em **espaço de ecrã** (`SCREEN_UV` no shader de céu),
como cenário de diorama — ou aceitar a cor chapada atual.

## Opções comparadas

| Via | Visual em ortho 45° | Ciclo 15 min | Custo mobile | Veredito |
|---|---|---|---|---|
| A. Procedural refinado (atual + curvas) | Cor chapada, tom certo por hora | Já integrado | Barato; já corre a 120 FPS no S24 | Base segura, ganho visual ~zero |
| B. PhysicalSkyMaterial | Cor chapada, tom menos dirigível; noite quase preta | Sol automático, cores não | Ligeiramente mais caro que o procedural (docs Godot) | Não compensa aqui |
| C. PanoramaSkyMaterial (imagem 2:1) | Cor chapada (um ponto da imagem); detalhe invisível | Imagem fixa congela a hora; 4 panoramas em crossfade exigiriam shader | Barato (1 textura) | Só via shader com texturas |
| D. Shader diorama (SCREEN_UV) | Gradiente, brilho do sol a atravessar o topo, nuvens a derivar, mar de nuvens sob a maquete, estrelas | Uniformes dos mesmos keyframes | Ruído 3 oitavas só no fundo; 0 draw calls novos | **Recomendada** |

Fontes: docs Godot (Environment and post-processing — 3 materiais
de céu; Physical ligeiramente mais caro que Procedural; panorama
2:1, HDR .hdr/.exr; shader personalizado para nuvens) e docs de
sky shaders (EYEDIR, SCREEN_UV, AT_CUBEMAP_PASS, LIGHT0_*).

## Prévia D (shader diorama)

`laboratorio_visual/shaders/ceu_diorama.gdshader` +
`laboratorio_visual/ilha/skybox_lab.gd`:

- Gradiente base→horizonte→topo com as cores dos keyframes;
- brilho do sol (lua pálida à noite) a atravessar o topo do
  quadro conforme a hora;
- nuvens estilizadas a derivar na metade superior e mar de
  nuvens em baixo — a maquete lê como flutuante;
- estrelas no shader à noite (em produção poderiam substituir
  as 90 estrelas MultiMesh, poupando 1 draw call);
- no passo do cubemap de radiância usa o gradiente clássico
  por EYEDIR, para a luz refletida ficar coerente.
- Sem texturas, sem binários novos.

Capturas (vista diorama ortho 58, 1280×720; no enquadramento de
jogo ortho 12,5 o céu ocupa só os cantos): 3 opções × amanhecer
06:30 / meio-dia / entardecer 18:00 / noite, prefixo
`ilha-de-aurora-skybox-` em `~/workspace/godot/`.

## Medidas (VM llvmpipe — não é FPS do S24)

Draw calls idênticos nas 3 opções: 986 meio-dia / 985 noite
(vista afastada com a ilha inteira). Tempo de quadro na VM
saturado (~0,9–1,1 s/quadro em software rendering), diferenças
entre opções dentro do ruído — o céu é um passe de fundo, não
adiciona draw calls. Validação de FPS só no S24.

## Auditoria

Sonda `ferramentas/auditar_skybox.gd`: 12 capturas, material
original reposto, cores de produção intactas ao meio-dia,
night_factor intacto — 0 erros, 0 SCRIPT ERROR, 0 SHADER ERROR.
Produção intacta (MD5s conferidos: `main.tscn e800c0f6…`,
`day_night.gd a7e21e50…`, `main.gd 0645c9ca…`,
`project.godot 1eb0ff4f…`, `mesh_library.res 7f871c49…`).

## Plano de produção (se aprovado)

1. `day_night.gd`: trocar o material do céu pelo shader diorama
   e alimentar os uniformes a partir dos keyframes existentes
   (mesmas cores, mesma paleta);
2. decidir manter ou retirar estrelas MultiMesh e nuvens em
   blocos (o shader já desenha as duas coisas);
3. validar no S24: leitura do fundo nos cantos em jogo, FPS.
