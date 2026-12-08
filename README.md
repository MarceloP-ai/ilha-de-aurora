# Ilha de Aurora

Aventura 2D em visão de cima, estilo diorama de brinquedo em miniatura, feita em **Godot 4.7.2** para **Android em paisagem**.

**Nino**, 19 anos, curioso, corajoso e teimoso, acorda numa praia depois de um acidente de avião, perto dos destroços. O objetivo inicial é explorar a praia, coletar destroços e recursos, construir um abrigo simples e acender uma fogueira para passar a primeira noite. O pet **Puff**, guardião da ilha, está adiado para depois — ainda não existe no jogo.

Sem combate, sem piratas, sem copiar nenhum jogo, personagem ou mundo existente.

## Como abrir

1. Instale o **Godot 4.7.2**.
2. No Godot, **Importar** e selecione o `project.godot` desta pasta.
3. Aguarde a reimportação terminar e pressione **Play** (a cena principal é `main.tscn`).

> **Primeira abertura:** o `mesh_library.tres` (biblioteca de blocos do chão) não está no repositório porque é gerado por código e tem 12,4 MB. Antes de abrir o projeto pela primeira vez, regenere-o com:
> ```
> godot --headless --path . -s res://tools/build_mesh_library.gd
> ```
> O ficheiro gerado é byte a byte igual ao original (texturas pintadas por código, sem assets externos). Depois disso, abra o projeto normalmente e pressione Play. As traduções compiladas do Gohud (`addons/gohud/i18n/*.translation`) também não estão no repositório e são regeneradas automaticamente na importação.

Configuração: renderizador **Mobile**, modo de escala `canvas_items`, janela 1280x720, câmara 3D ortográfica isométrica (~45°/45°), alvo de 60 FPS num celular intermediário.

## Como testar no celular

Clone o repositório, regenere o `mesh_library.tres` com o comando da secção "Como abrir" acima, abra o `project.godot` no Godot instalado no aparelho (Galaxy S24, por exemplo) e pressione Play. Ainda não há APK exportado (os templates de exportação do Godot 4.7.2 não estão instalados neste ambiente).

## Estado atual

- **Mapa:** GridMap 32x32 (1.024 células), ilha andável de ~24x24 com clareira central, floresta a norte, praia larga a sul, morro a leste e destroços a oeste, ligados por caminhos de areia.
- **Construções:** abrigo de madeira com telhado de folhas, fogueira com anel de pedras e destroços do avião — com colisão real. As construções podem ser posicionadas e rodadas no mapa (fantasma translúcido verde/vermelho, confirmar/cancelar).
- **Ciclo dia/noite:** 240 segundos por dia, sol/lua, estrelas, fogueira mais forte à noite.
- **Coleta e crafting:** 30 nós finitos por sessão (madeira, folhas, pedra, sucata) mais rocha dura e pontos de areia; caderno de crafting com 4 páginas (ferramentas, fogo e luz, abrigo, reparar).
- **Ferramentas:** machado, picareta, facão e pá, cada uma com animação própria; dureza por material e durabilidade (reparo com madeira + minério).
- **Missões:** "A primeira noite" — chegar aos destroços, coletar 3 recursos, criar uma tocha, criar a cama de folhas e dormir na cama à noite (até de manhã, 2h ou 4h).
- **Sobrevivência noturna leve:** calor 0–100 à noite; longe do calor o Nino sente frio, treme e, se chegar a 0 por ~10 s, desmaia e acorda no abrigo às 06:00, sem perder nada.
- **Inventário:** "Mochila do Nino" com o personagem 3D, slots de equipamento (mão direita/esquerda, cabeça, peito), arrastar para equipar e abas de filtro (Tudo / Recursos / Ferramentas).
- **Guardar/carregar:** save nativo em ConfigFile (`user://ilha_save.cfg`), com autosave silencioso de 60 s; sons gerados em código, sem ficheiros de áudio.
- **HUD:** retrato circular do Nino, cápsula de recursos com ícones desenhados, pílula de objetivo, relógio com sol/lua, botões circulares de madeira com borda dourada em arco para o polegar, joystick virtual translúcido.

## Add-ons

O único add-on é o **Gohud 1.3.0** (MIT), em `addons/gohud/`, usado para o tema da HUD, a barra de durabilidade e as margens de área segura. Todo o resto (save, sons, joystick, inventário, câmara) é nativo do Godot. As traduções compiladas do Gohud (`addons/gohud/i18n/*.translation`) não entram no repositório: são regeneradas na importação a partir de `addons/gohud/i18n/gohud.csv`.

## Licença

Projeto pessoal, em desenvolvimento. Os assets são procedurais/desenhados em código, sem copiar assets de jogos existentes.
