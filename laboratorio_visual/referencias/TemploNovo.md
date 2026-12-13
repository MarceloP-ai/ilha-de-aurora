# Novo templo — prévia no laboratório

Data: 2026-12-13. Pedido do Marcelo (folha de referência):
"Esse é o novo modelo do templo, vamos substituir e veja a
proporção o personagem deve caber lá dentro e ter espaço
para explorar". Prévia em `laboratorio_visual/ilha/
TemploNovo.tscn` + `templo_novo.gd`. Aprovado pelo Marcelo
("Sim", 2026-12-13) e aplicado em produção (secção 5).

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

## 5. Aplicado em produção (2026-12-13)

- `scripts/livro_templo.gd`: câmara da caverna substituída
  pelo templo — geometria estática fundida com cor por
  vértice (frente/este/telhado em malhas próprias com fade
  alfa 0,15), cristal-alvo na janela redonda, barreira na
  porta 1,8x3,0 m, livro no altar, baú noroeste, pegadas
  altar -> baú, escada em rampa de colisão.
- `scripts/main.gd`: terraço norte novo no GridMap do setor
  (136 células, z -16..-9), BaseSetor estendida para norte
  (z -16,6..8), GuardaNorte recuada para z=-15,9; fade do
  teto da caverna removido (o fade do templo vive no
  livro_templo.gd). Ponte e limite leste 55,0 intocados.
- Save: chaves atuais mantidas; save resolvido abre a
  barreira da porta com espelhos alinhados.
- Auditoria: sonda `auditar_ruinas_producao.gd` (rota ponte
  -> praça -> espelhos -> escada/barreira -> Sol -> templo
  -> 4 lados do altar -> livro -> baú -> sair, 512
  combinações sem cruzamentos, noite, calor, save novo/
  antigo) + coleta/missões + interseções + headless.
  Resultados e capturas no relatório de entrega.

## 6. Templo texturizado — duas imagens (2026-12-13)

- Marcelo enviou folha do modelo (`374786_23_wq0e.jpg`) +
  folha só de texturas (`374787_24_4u1y.jpg`, amostras
  242x242 px) e pediu aplicar as texturas no templo, que
  estava sem texturas (cor por vértice).
- Extração (`tools/extrair_texturas_templo.py`): 12 PNGs em
  `materiais/texturas/templo_*.png` — tijolo de pedra, piso
  rachado com musgo, tijolo com musgo, painel de colunas,
  pedra irregular, madeira (baú), friso grego, placa e
  dobradiça de bronze, 3 trepadeiras sprite com alfa.
  Tileáveis por blend de offset; mipmaps ligados no import.
  Paleta amostrada: #aba89b #969385 #768182 #d2ccbb #c4a775
  #83847b #839954 #6c8651 #ac8e63 #a58a6c #e1dbca #74787b.
- Aplicação em `scripts/livro_templo.gd`: peças do templo
  levam etiqueta de material (6.º elemento) e fundem por
  material com UV de mundo pelo eixo dominante da normal
  (contínuo entre peças; coluna/bronze/madeira usam UV da
  primitiva). Paredes/frontão em tijolo, base das paredes e
  plataforma inferior em tijolo com musgo, piso/escadas/
  plataforma em piso, pilastras e colunas do pórtico com a
  textura de colunas, entablamentos/capitéis com friso
  grego, telhado/escombros/guardioes em pedra irregular,
  altar com placa de bronze, filetes de bronze na porta,
  baú em madeira com dobradiça de bronze, trepadeiras
  sprite nas paredes. Frente/este/telhado (e trepadeiras
  dessas faces) continuam a desvanecer alfa 0,15 dentro.
- Geometria, colisores, puzzle, feixe, save: intocados
  (só tiras decorativas finas de musgo/bronze sem colisor).

## 7. Correção da planta pendente (2026-12-13)

- Marcelo viu musgo/planta a descer a parede superior
  direita (este) com textura de pedra. Causa dupla:
  (1) as vinhas de geometria antigas (caule + folhas) iam
  nos grupos frente/este sem etiqueta de material e caíam
  no padrão `tijolo_fade`; (2) os sprites de trepadeira
  não desenhavam — quad de costas para a câmara (cull) e
  ordenação transparente atrás das paredes com fade.
- Correção em `scripts/livro_templo.gd`: peças de fade
  sem etiqueta fundem em `TemploPlantasFade` com cor por
  vértice verde + fade; sprites com `CULL_DISABLED` e
  `render_priority = 1`. Sem binários novos.
- Auditoria: ruínas produção 109 OK, 0 erros; headless
  0 SCRIPT ERROR. Capturas antes/depois do canto este:
  `ilha-de-aurora-templo-planta-{antes,depois}.png`.
