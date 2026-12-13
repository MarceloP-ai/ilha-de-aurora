# Ilha de Aurora

Aventura 3D em câmara ortográfica isométrica (~45°/45°), com chão de blocos feito em GridMap e estilo diorama de brinquedo em miniatura, feita em **Godot 4.7.2** para **Android em paisagem**.

**Nino**, 19 anos, curioso, corajoso e teimoso, acorda numa praia depois de um acidente de avião, perto dos destroços. O objetivo inicial é explorar a praia, coletar destroços e recursos, construir uma cabana simples e acender uma fogueira para passar a primeira noite. O pet **Puff**, guardião da ilha, está adiado para depois — ainda não existe no jogo.

Sem combate, sem piratas, sem copiar nenhum jogo, personagem ou mundo existente.

## Como abrir

1. Instale o **Godot 4.7.2**.
2. No Godot, **Importar** e selecione o `project.godot` desta pasta.
3. Aguarde a reimportação terminar e pressione **Play** (a cena principal é `main.tscn`).

> **Nota:** a biblioteca de blocos do chão (`mesh_library.res`, formato binário do Godot, 2,5 MB) já está no repositório. Ela é gerada por código e é determinística — se algum dia precisar de a regenerar, use:
> ```
> godot --headless --path . -s res://tools/build_mesh_library.gd
> ```
> O ficheiro gerado tem os mesmos pixels do original (texturas pintadas por código, sem assets externos). As traduções compiladas do Gohud (`addons/gohud/i18n/*.translation`) não estão no repositório e são regeneradas automaticamente na importação.

Configuração: renderizador **Mobile**, modo de escala `canvas_items`, janela 1280x720, câmara 3D ortográfica isométrica (~45°/45°), MSAA 3D 4x (`msaa_3d=2` no `project.godot` — o valor é o índice do enum: 0 desligado, 1 = 2x, 2 = 4x, 3 = 8x), sombra direcional PSSM 2, alvo de 60 FPS num celular intermediário.

## Como testar no celular

Clone o repositório, abra o `project.godot` no Godot instalado no aparelho (Galaxy S24, por exemplo) e pressione Play — o `mesh_library.res` já vem no repositório, não é preciso regenerar nada. Ainda não há APK exportado (os templates de exportação do Godot 4.7.2 não estão instalados neste ambiente).

## Estado atual

- **Mapa:** GridMap 72x72 (5.184 células), ilha andável de 60x60 com 2.793 m² de terra, clareira central, floresta a norte, praia larga a sul, morro a leste e destroços a oeste, ligados por caminhos de areia. O setor de expansão está integrado na cena principal (`main.tscn`, offset +46 X): praça de ruínas espaçosa (~14x13 m) com Cristal do Sol, espelhos Lua/Estrela/Sol, bloco/placa/portão e caverna com teto que desvanece quando o Nino entra, e uma ponte de 10 m a y=2,7 sobre o mar, com o limite leste do Nino em 55,0.
- **Visual:** vento na vegetação (força 0,7, copas a balançar com a base presa), cores de vértice nos blocos do chão (areia, grama e variantes com variação por ruído), vegetação da ilha principal em MultiMesh (22 adereços em 6 MultiMesh), água turquesa com espuma e ondas lentas, sombras suaves coloridas.
- **Nino:** visual da folha de referência do Marcelo (2026-12-13, expressão determinada aprovada): explorador voxel de cabeça grande, cabelo castanho escuro com volume, sobrancelhas determinadas, camisa azul clara, lenço laranja, mochila castanha sempre nas costas, cinto com bolsas, calça cargo com bainha dobrada, botas e relógio. Construído em código (`scripts/nino_visual.gd`, 69 caixas fundidas por pivô/cor em MultiMesh) sobre os mesmos pivôs de animação — andar, pular, agachar, pegar, colocar, livro, tocha/ferramenta e dormir intactos; a instância do pedestal da Mochila usa o mesmo visual.
- **Construções:** a praia começa limpa — a cabana, a fogueira e os destroços do avião **não** existem no arranque (os construtores originais estão preservados no código, mas não correm). O jogador reconstrói a cabana e a fogueira com o sistema de posicionamento (fantasma translúcido verde/vermelho, confirmar/cancelar, rotação); a cama de folhas tem o visual da folha de referência do Marcelo (2026-12-13: estrutura de varas amarradas com corda, esteira creme, cobertor de folha de palmeira e travesseiro de folha enrolada, em `scripts/cama_folhas.gd`, mesma geometria no fantasma e na cama sólida); a costa de destroços a oeste continua a existir como local da primeira missão ("Chegar aos destroços do avião", posição fixa).
- **Ciclo dia/noite:** 15 minutos por dia (10 de dia, 5 de noite), sol/lua, estrelas, fogueira mais forte à noite.
- **Coleta e crafting:** 94 nós finitos por sessão (madeira, folhas, pedra, sucata, rocha dura, pontos de areia, palmeiras, coqueiros e rochas da praia); a praia sul garante os recursos iniciais para o machado, a fogueira e a cama de folhas sem atravessar a ilha; crafts básicos em qualquer lugar pelo **Livro de Sobrevivência** da Mochila (ferramentas, tocha, reparo e posicionar fogueira/cabana/cama; Fogueira forte travada até existir mesa de trabalho; Cerca/Corda/Mesa de Trabalho ainda são placeholders "Em breve"). O antigo botão/caderno "Criar" foi aposentado.
- **Ferramentas:** machado, picareta, facão e pá, cada uma com animação própria; dureza por material e durabilidade (reparo com madeira + minério). Árvores (palmeiras/coqueiros) só com machado e minério (rocha dura) só com picareta; troncos caídos, montes de folhas, pedra comum e sucata continuam à mão. Árvores e minérios têm resistência (3 golpes de machado / 5 de picareta, com abanão e lascas) e ao cair desmontam-se em peças (tronco em segmentos, copa e cocos espalhados, blocos e cristais) em vez de encolherem e sumirem — tudo em GDScript (`scripts/desmontagem.gd`). A rocha comum de pedra (e a rocha da praia, maior) segue a folha de referência do Marcelo: aglomerado de blocos cinzentos em degraus que racha a cada golpe (intacta → rachada → muito rachada) e no golpe final vira pilha de entulho que assenta e limpa (`scripts/rocha_comum.gd`); tamanho ampliado a pedido do Marcelo (pedra ~1,1 x 0,92 m, rocha da praia ~1,6 x 1,15 m, colisores acompanhando). O coqueiro segue a folha de referência do Marcelo (tronco alto e curvo de segmentos com anéis, copa de 8 folhas serrilhadas com vento, cacho de 5 cocos e raízes na base — `scripts/coqueiro.gd`, 2 draw calls; a palmeira mantém o visual anterior) e ao cair desmonta-se nas peças da nova geometria (7 segmentos, 8 folhas, 5 cocos).
- **Missões:** "A primeira noite" — chegar aos destroços, coletar 3 recursos, criar uma tocha, criar a cama de folhas e dormir na cama à noite (até de manhã, 2h ou 4h).
- **Sobrevivência noturna leve:** calor 0–100 à noite; longe do calor o Nino sente frio, treme e, se chegar a 0 por ~10 s, desmaia e acorda na cabana às 06:00, sem perder nada.
- **Novas ruínas — "Os Três Espelhos":** o Cristal do Sol apanha a luz do sol (à noite usa a luz armazenada, o feixe nunca bloqueia) e emite um feixe pela praça. Girar os espelhos Lua, Estrela e Sol (45°/toque, sem castigo ao errar) e empurrar o bloco sobre a placa para abrir o portão do terraço norte faz o feixe acertar o cristal e dissolver a barreira da caverna. Dentro da caverna, guardado num pedestal ao lado do baú, o **Livro da Luz** desbloqueia a habilidade da Luz (animação de coleta: braços levantados, voo, páginas a virar, partículas e feixe); a Luz (botão no arco ou tecla L) revela as pegadas douradas do livro até ao baú e os símbolos sobre os espelhos. O estado guarda-se no save (`abilities/*`, incluindo ângulos/portão/bloco; saves do puzzle antigo migram).
- **Inventário:** "Mochila do Nino" no layout do guia (moldura de madeira, placa, Fechar vermelho), personagem 3D sobre pedestal de pedra, slots Cabeça/Peito/Mão Esquerda/Mão Direita, abas **Inventário** e **Livro de Sobrevivência**, grades de ícones com nomes, detalhe fixo à direita e arrastar para equipar (toque curto seleciona). Os slots do Inventário começam vazios e só ficam ocupados depois de o item ser obtido/criado (ao voltar a zero, esvaziam); ferramenta equipada sai do slot e desequipar — botão do detalhe, arrastar da mão para a grade ou tocar na Mão Direita — devolve-a ao inventário.
- **Guardar/carregar:** save nativo em ConfigFile (`user://ilha_save.cfg`), com autosave silencioso de 60 s; sons gerados em código, sem ficheiros de áudio. Save v2 (ilha 60x60): um save v1 (ilha 32x32) ainda carrega e migra — a posição do Nino é escalada ×2,5 e a âncora da fogueira por omissão (6, 2) passa a (15, 5).
- **HUD:** barra superior limpa à esquerda (só objetivo, relógio com sol/lua, calor da noite e FPS — sem retrato do Nino nem cápsula de recursos, por decisão do Marcelo em 2026-12-12; contagens e durabilidade vivem na Mochila; 34 ícones desenhados em código, PNGs 256x256 transparentes em `ui/icons/`, gerados a partir da paleta de 17 cores do jogo), faixa de detalhe ao tocar numa pílula (a secção "POR PRIORIDADE" foi eliminada em 2026-12-12 por decisão do Marcelo; objetivo/calor ficam na barra e os avisos por toast), botões circulares de madeira com borda dourada em arco para o polegar (Rotacionar só aparece a posicionar), joystick virtual translúcido. **Editar HUD** nas Configurações: reposicionar e redimensionar barra, joystick, Configurações, Mochila e botões do arco (grupo do arco por padrão, individual disponível; snap e clamp à área segura; layout guardado em `user://ilha_hud_layout.cfg`, separado do save; Repor padrão volta ao aprovado).

## Add-ons

O único add-on é o **Gohud 1.3.0** (MIT), em `addons/gohud/`, usado para o tema da HUD, a barra de durabilidade e as margens de área segura. Todo o resto (save, sons, joystick, inventário, câmara) é nativo do Godot. As traduções compiladas do Gohud (`addons/gohud/i18n/*.translation`) não entram no repositório: são regeneradas na importação a partir de `addons/gohud/i18n/gohud.csv`.

## Licença

Projeto pessoal, em desenvolvimento. Os assets são procedurais/desenhados em código, sem copiar assets de jogos existentes.
