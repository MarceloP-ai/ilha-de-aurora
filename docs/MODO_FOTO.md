# Modo foto do LUME

Implementado em 2026-12-19, na sequência da fase de
acessibilidade do plano de destaque do LUME.

## Como usar

1. Toca no botão circular **Modo foto**, por baixo de
   Configurações, no canto superior direito. O botão pode ser
   movido e redimensionado no editor de HUD.
2. O mundo pausa e a HUD desaparece. Arrasta com um dedo para
   enquadrar e usa pinça ou **Zoom +/−** para aproximar/afastar.
3. **Girar** orbita em passos de 15° e **Inclinação** alterna
   35°/45°/55°. **Recentrar** volta ao Nino e ao ângulo aprovado
   do jogo. **Nino** permite esconder/mostrar o protagonista.
4. **Formato** alterna Livre, Postal 3:2, Retrato 4:5 e
   Quadrado 1:1. A área fora do recorte escurece e a **Grade**
   mostra os terços.
5. **Cartão** ligado compõe um cartão postal com moldura creme,
   marca LUME, local, dia, estação, hora e clima. Desligado,
   guarda só a fotografia limpa, sem HUD.
6. **Fotografar** mostra a pré-visualização. **Guardar** grava o
   PNG; **Compartilhar** abre a folha de partilha do Android;
   **Nova foto** volta ao enquadramento; **Fechar** sai e repõe
   exatamente a câmara, o foco e a HUD do jogo.

O modo foto não abre com Mochila, Configurações, caderno de
criação, posicionamento de construção, editor de HUD, sono ou
desmaio ativos. Não altera save, economia, custos, missões nem a
câmara aprovada fora do modo foto.

## Onde ficam as imagens

- Sempre em `user://fotos/lume_AAAAMMDD_HHMMSS_NN.png`.
- No Android 10 ou superior, **Guardar** e **Compartilhar**
  publicam também em `Pictures/LUME`, através do MediaStore,
  sem pedir permissão nova de armazenamento. A escrita usa
  `IS_PENDING` e só conclui a imagem depois de gravar o PNG.
- **Compartilhar** envia o URI de conteúdo da galeria com
  `ACTION_SEND`, tipo `image/png`, legenda e
  `FLAG_GRANT_READ_URI_PERMISSION`.
- Se a galeria/partilha não estiver disponível, o PNG continua
  guardado em `user://fotos/` e a interface diz isso por escrito.
  Fora do Android, **Compartilhar** copia o caminho do PNG.

Tamanhos do cartão postal: Postal 1800×1200, Retrato
1440×1800, Quadrado 1600×1600 e Livre 1920×1080. Sem cartão, a
imagem mantém a resolução do ecrã recortada no formato escolhido.

## Acessibilidade

Todos os comandos têm texto escrito e alvos de pelo menos 54 px
(o botão Fotografar tem 68 px). Texto 100/115/130%, alto
contraste, ícones + texto, área segura e reduzir movimento são
respeitados; com reduzir movimento não há flash de captura. O
estado Guardado/Compartilhar é sempre escrito, nunca só por cor.

## Validação

A auditoria `tools/auditar_modo_foto.gd` usa toque real
(`InputEventScreenTouch/Drag`) em 1280×720: entrada, pausa, HUD
escondida, arrasto, zoom, rotação, inclinação, formatos, grade,
cartão, captura limpa, guardar, compartilhar fora do Android,
nova foto, saída com câmara reposta e texto a 130%.

A VM/Xvfb não prova a galeria nem a folha de partilha do
Android. No S24 falta confirmar: botão e arrasto com o polegar,
pinça, imagem em `Pictures/LUME`, folha de partilha com uma
aplicação real e leitura a 130% de texto.
