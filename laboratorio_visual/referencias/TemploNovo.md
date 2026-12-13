# Novo templo — prévia no laboratório

Data: 2026-12-13. Pedido do Marcelo (folha de referência):
"Esse é o novo modelo do templo, vamos substituir e veja a
proporção o personagem deve caber lá dentro e ter espaço
para explorar". Prévia em `laboratorio_visual/ilha/
TemploNovo.tscn` + `templo_novo.gd`; produção intocada.

## 1. Proporções (Nino = 2,5 m, cápsula r = 0,325 m)

| Medida | Valor |
|---|---|
| Plataforma | 10,6 × 8,4 m, topo y = 1,45 |
| Interior livre | **8,3 × 6,2 m (51 m²)** |
| Altura livre interior | **3,45 m** (chão 1,45 → entablamento 4,90) |
| Porta | **1,8 × 3,0 m** (barreira nela) |
| Corredores | ≥ 1,6 m; 3,0 m livres de cada lado do altar |
| Escada sul | 3 degraus visuais + rampa de colisão 16° |
| Frontão | degraus voxel, janela redonda com cristal-alvo |
| Telhado | partido em degraus, claraboia sobre o altar |

A câmara da caverna atual tem 2,8 m de fundo — um templo
explorável não cabe nela. O setor **expande para norte**
(terraço novo até z = −15,9, base de maquete por baixo);
limite leste 55,0, ponte, espelhos, bloco/placa/portão e
espaçamentos ficam como estão.

## 2. Desenho

- Plataforma em degraus, escada com guardiões de pedra,
  pórtico de 4 colunas, entablamento partido ao centro
  (vão por onde o feixe sobe), frontão com janela redonda.
- O feixe final (Sol → janela) sobe em diagonal até ao
  cristal da janela e dissolve a barreira da porta.
- Interior: altar central com o Livro da Luz, baú no canto
  noroeste, nichos com urnas na parede do fundo, pilastras
  encostadas às paredes, escombros nos cantos, cristais,
  feixe de luz da claraboia sobre o altar.
- Musgo e trepadeiras a escorrer da fachada e do telhado.
- Frente/este/telhado desvanecem (alfa 0,15) com o Nino
  dentro, como o teto da caverna em produção; colisores
  sempre ativos.

## 3. Auditoria

Sonda `laboratorio_visual/ferramentas/auditar_templo_novo.gd`
(Xvfb/opengl3 1280×720, Nino real a andar): rota completa
praça → Lua → bloco/placa/portão → Estrela → escada
(barreira bloqueia a porta) → Sol → entrar → explorar os
quatro lados do altar → livro → pegadas → baú → sair;
512 combinações de espelhos sem o feixe atravessar
geometria; noite com luz armazenada. Resultados e capturas
no relatório de entrega.

## 4. Plano de produção (após aprovação)

1. `livro_templo.gd`: substituir a câmara da caverna pelo
   templo (geometria fundida por material, fade frente/
   este/telhado), cristal-alvo na janela, barreira na porta,
   livro no altar, baú e pegadas reposicionados.
2. `main.gd`/setor: terraço norte novo (terra + base),
   guarda norte e limite norte revistos; ponte e limite
   leste intocados.
3. Save: chaves atuais mantêm-se (ângulos/portão/bloco,
   `light_unlocked`/`light_puzzle_solved`); save resolvido
   abre a barreira da porta com espelhos alinhados.
4. Revalidar rota da ponte, interseções, calor, missões
   0→5 e S24 (leitura do interior com fade, FPS).
