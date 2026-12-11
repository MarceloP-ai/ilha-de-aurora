# Texturas novas — pesquisa e prévia (laboratório)

Data: 2026-12-11. Regra do projeto: pesquisar a melhor ferramenta antes de
implementar; prévia no laboratório antes de aplicar em produção.

## 1. O problema (captura do S24, 2026-12-11)

- O teto da caverna lê como uma laje cinzenta gigante e lisa.
- O planalto lê verde escuro, não cinzento de rocha.
- As ruínas e a água leem bem; a relva/areia atuais são aceitáveis mas planas.

Descoberta importante: o problema do teto **não é só a textura**. A laje
do teto tem UV 0..1 numa peça de ~10 m, por isso uma textura 256 estica-se
até ficar lisa. Sem repetição de UV, nenhuma textura resolve. A prévia
mostra as duas coisas juntas: rocha nova + UV repetido (1 tile por 2,5 m).

## 2. Pesquisa — ferramentas comparadas

| Ferramenta | Licença / custo | Godot / Mobile | Prós | Contras | Veredicto |
|---|---|---|---|---|---|
| **Estender o pintor em código (GDScript, tools/paint_textures.gd)** | Grátis, código próprio | Nativo, 0 custo runtime (PNGs cozidos) | Paleta de 17 cores garantida; tileable por construção (wrap); coeso com os ícones desenhados em código; reprodutível; sem instalação | Exige programar cada detalhe; iteração mais lenta que pintar à mão | **VENCEDORA** |
| **Material Maker** | MIT, grátis (itch.io) / US$ 14,99 Steam | Exporta PNG + .tres para Godot 4; CLI sem UI; grafos .ptex em JSON | Alternativa gratuita ao Substance Designer; 200+ nós; biblioteca da comunidade; feito em Godot | App novo para instalar e aprender; grafos precisam de re-bloqueio à paleta; exporta ORM (canais empacotados) que o projeto não usa | **2.º lugar** — reserva se o pintor não chegar a um aspeto |
| **Substance 3D Painter/Designer** | Texturing US$ 24,99/mês; Collection US$ 59,99/mês; perpétuo Steam US$ 199,99 | Exporta para motores; PBR completo | Padrão da indústria; smart materials; baking de mapas | Assinatura cara para texturas estilizadas planas; precisa de UVs/malhas high-poly; exagero para low-poly diorama | Rejeitado — custo sem benefício aqui |
| **Blender (pintura de texturas / baking)** | GPL, grátis | Exporta PNG; pipeline manual | Ferramenta completa; pintura direta no modelo | Curva de aprendizagem alta; pintura manual não garante tiling nem paleta; fluxo manual por textura | Rejeitado — lento e sem garantias |
| **IA (ComfyUI + SDXL, Colab já validado)** | Modelos com licenças próprias; ComfyUI GPL-3.0 | PNGs; precisa de GPU (Colab T4) | Detalhe rico e rápido; o caderno Colab já existe | Coesão fraca entre texturas (já visto nos ícones: rostos com manchas); tiling exige nós próprios (seamless-tiling); só gera albedo — normal/roughness precisam de CHORD/TextureAlchemy; risco de sair da paleta | Rejeitado para texturas — o mesmo motivo dos ícones |
| **Kenney / pacotes CC0** | CC0, grátis | PNG | Legalmente limpo; rápido | Estilo PS1/protótipo, não casa com o diorama; já rejeitado para os ícones pelo mesmo motivo; sem rocha/relva no estilo do jogo | Rejeitado — estilo errado |
| **Godot nativo (NoiseTexture2D + Gradient + Vertex Colors)** | Nativo | Nativo | Já no laboratório (Itens 2–4) | Não pinta detalhe por píxel; complementa, não substitui o albedo | Complemento, não ferramenta principal |
| **Triplanar / shader de detalhe** | Nativo | Custo Mobile: +1 amostra de textura por material | Resolve o UV do teto sem refazer malhas | Shader novo em produção; custo por píxel; não resolve a textura em si | Opção B para o teto se o UV repetido não bastar |

## 3. O que foi construído (laboratório)

- `tools/pintar_texturas_novas.gd` — pintor v2: fbm 4 oitavas, domain warp,
  rocha com fendas Voronoi + estratos + musgo, normal map da rocha mais
  forte (força 2,2), areia com ripples, relva com 1700 tufos + trevo.
- `laboratorio_visual/terreno/TexturasNovas.tscn` + `texturas_novas.gd` —
  ANTES vs DEPOIS lado a lado (rocha, grama, grama escura, areia, areia
  clara) + maqueta do teto da caverna (ANTES UV 0..1 vs DEPOIS UV repetido)
  + maqueta do planalto (grama escura nova + afloramentos de rocha nova).
- `laboratorio_visual/ferramentas/auditoria_texturas_novas.gd` — auditoria.
- `laboratorio_visual/ferramentas/medir_texturas_novas.gd` — draw calls.
- Texturas geradas em runtime: nenhum PNG novo no repositório.

## 4. Medições

- Carga + geração das 15 texturas (5 albedo + 5 normal + 5 roughness):
  **5,7 s** (só no laboratório; em produção os PNGs são cozidos uma vez).
- Auditoria headless 120 frames: **0 ERROR / 0 SCRIPT ERROR** (só o ruído
  ALSA da VM e os 3 WARNINGs `specular` pré-existentes).
- Draw calls da cena (Xvfb): **86 dc / 1.062 primitivas / 86 objetos**.
- Memória: 0 bytes novos no repositório (runtime); os PNGs cozidos em
  produção serão 15 × 256×256, do mesmo tamanho dos atuais (~700 KB total).
- Produção intacta — MD5s verificados: main.tscn e800c0f6…, main.gd
  7adffff3…, nino.gd 6d6eff66…, mesh_library.res d305673d…, water.gdshader
  b0c0937e…, project.godot 1eb0ff4f….

## 5. Leitura honesta da prévia

- A rocha nova é o maior salto: fendas, estratos e musgo leem-se bem no
  close-up; o teto DEPOIS deixa de ser uma laje lisa.
- Ponto fraco: as células Voronoi leem um pouco como "pedras de calçada"
  — a grelha é regular demais. Ajuste possível antes de aplicar: células
  maiores (9 → 7) + mais warp.
- A relva nova tem mais vida (tufos, trevo, flores); a areia nova tem
  ripples subtis sem marcar a grelha.
- O relevo dos normal maps não se prova na VM (llvmpipe ignora-os, como
  no Item 2) — só o S24 confirma.

## 6. Plano de aplicação em produção (não aplicado)

1. Cozer os 15 PNGs com o pintor v2 (script de bake, como a v1).
2. Substituir `tex_*/nrm_*/rgh_*` dos 5 materiais em `materiais/texturas/`
   (rocha, grama, grama escura, areia, areia clara).
3. Refazer o UV do teto da caverna em `laboratorio_visual/ilha/caverna.gd`
   e na produção integrada: UV repetido 1 tile por 2,5 m (a malha do teto
   é a mesma; só os UVs mudam). Sem isto, a rocha nova no teto continua
   esticada.
4. Opcional: afloramentos de rocha no planalto (7 caixas, como na maqueta)
   — ou deixar o planalto só com a textura nova.
5. Regenerar `mesh_library.res` (o construtor já carrega os `.tres`) e
   subir por web-UI; auditar 120 frames + capturas dia/noite; push.
6. Validar no S24: teto, planalto, relevo dos normal maps, FPS.

## 7. Capturas

- `~/workspace/godot/ilha-de-aurora-texturas-novas.png` (vista geral)
- `~/workspace/godot/ilha-de-aurora-texturas-novas-closeup.png` (rocha/relva)
