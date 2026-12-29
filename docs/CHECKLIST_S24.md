# Checklist S24 — por build (APK debug)

Instalar o APK debug (artefato do CI ou `lume-debug.apk` local) no
Galaxy S24, abrir e registar abaixo. Meta: 60 FPS, sem travadas.
FPS aparece nas Configurações do jogo (opção FPS).
Sessão longa instrumentada: ver `docs/PROVA_APARELHO.md`
(Configurações → Prova aparelho + Exportar log).

## Arranque e identidade
- [ ] Ícone LUME (cristal azul) no launcher, nome "LUME"
- [ ] Splash/loading LUME, painel translúcido, só dica embaixo
- [ ] Silhueta a correr sobre a barra, sem tremer, pés na barra
- [ ] Tempo até jogar: ____ s (cronometrar)
- [ ] Landscape fixo, sem barras do sistema sobre o HUD (immersive)
- [ ] Save antigo carrega (se existir neste aparelho/pacote)

## Vilarejo medieval — zona inicial (2026-12-21)
- [ ] Andar do Nino (correção 2026-12-22 "não anda, flutua"):
      joystick devagar/depressa, pés plantam sem patinar nem
      flutuar, joelho dobra no balanço, parar assenta, idle
      longo senta e levanta ao mexer; escadas/interiores/píer
- [ ] Acesso ao mapa (2026-12-22): andar com o polegar do
      portão à galeria/cripta da catedral, adega/quartos da
      taberna, quarto do Rui (subir e descer), quintais pelos
      portões, margens do lago e ponta do píer sem andar
      sobre a água nem ficar preso em escada/portal/cerca
- [ ] NPCs auditados 2026-12-22: mercado listras do avental,
      olhos/nariz/orelha no perfil; taberna e Rui leitura
      dia/noite à distância de jogo
- [ ] Texturas personagens 2026-12-22: Rui/mercado sólidos de
      frente/lado/costas/3/4 sem interior oco ao martelar,
      pesar, cobrir, sentar e dormir; taberna/mercado de
      olhos fechados a dormir; Nino/taberna sem cintilação
      em lenço/mochila/colete/avental; FPS praça/loja
- [ ] Rosto do Rui (correção 2026-12-22): testa sólida sem
      céu entre franja e sobrancelhas, olhos/sobrancelhas
      legíveis, cabeça do tamanho da do Nino, barba ligada
      ao maxilar, martelar/enxugar/falar/dormir sem oco nem
      cintilação, leitura dia/noite à distância de jogo
- [ ] Começa no portão sul, sem objetivo/HUD/marcador, sem praia/naufrágio; treina/compra/pesca/explora se quiser
- [ ] Save antigo migra e continua no vilarejo
- [ ] Praça/mercado/fonte, catedral por dentro, Taberna do Lume
- [ ] Rui: rotina de dia, diálogo/reparo, loja FECHADO à noite, sono
- [ ] Dono da Taberna: balcão/cozinha/despensa de dia, movimento
      ao entardecer, fecho 21:00, dorme no quarto, reabre de
      manhã; prompt/diálogo com o polegar, refeição 8◉/quarto
      12◉/descanso 4◉ sem cobrança dupla, cabeça = Nino
- [ ] Treino: espada/esquiva/arco com o polegar; mira treme,
      arrasto/joystick compensa, segurar Respirar firma a
      mira drenando energia (recarga depois de soltar),
      cancelar funciona, HUD mostra Arco Nv./XP (treino
      até Nv.3, depois caça/combate)/estabilidade/respiro
- [ ] Mochila/Configurações/modo foto abrem e fecham sem prender toque
- [ ] FPS praça ____ / catedral ____ / loja do Rui ____ / taberna ____ / noite ____

## FPS por zona antiga (legado, fora do caminho inicial)
- [ ] Praia sul / destroços: ____ FPS
- [ ] Bosque (anexo leste): ____ FPS
- [ ] Ruínas / templo (planalto): ____ FPS
- [ ] Obelisco à noite com aura: ____ FPS
- [ ] Tempestade de verão + gotas na tela: ____ FPS
- [ ] Cabana nova por dentro (fade): ____ FPS

## Sistemas recentes
- [ ] Nino melhorado (2026-12-20): rosto/paleta a distancia de jogo, piscar/respiro/balanco de cabeca sem distrair, ferramenta na mao
- [ ] Nino corrigido modelo/texturas (2026-12-20): fivelas douradas fechadas, orelhas visiveis, pupila centrada, maos fora das bolsas do cinto, botas no chao sem afundar
- [ ] Nino nota maxima (2026-12-20): cabelo em mechas sem placas de cima, cabeca maior sem raspar nas portas das casas, lenco leve sem massa no peito
- [ ] Idle longo do Nino (2026-12-20): parado 8 s olha ao redor, 12 s alonga, 15 s boceja e 21 s senta; mexer/coletar levanta sem atraso, com ferramenta/tocha ou Reduzir movimento nao senta
- [ ] Noite: leitura, rim no Nino/lobo/interagível, HUD curto
- [ ] Chuva: gotas na tela subtis, sem cobrir HUD/botões;
      interruptor nas Configurações funciona e guarda
- [ ] Lobo noturno: uivo ao entardecer, olhos âmbar, recua da
      fogueira, captura suave sem perder itens
- [ ] Cabana nova: telhado de uma água, remendos, interior com
      cama, fade frente/lateral/telhado, fantasma verde/vermelho
- [ ] Plantas: vento, flores à distância da câmara, rim à noite
- [ ] Poço: Encher balde pelo botão de interação
- [ ] Tábuas da praia: coletar à mão, leitura sobre a areia
- [ ] Blocos de água: 8 variantes no Livro, fantasma encosta
      sem margem, massa sem parede interna de aquário,
      transparência/ordenação em massa, lume à noite,
      Mover/Remover reconstrói vizinhos, save/load
- [ ] Muros: seletor de peça no Livro (Reto/Canto/Junção T/
      Extremidade/Portão), fantasma encosta sem margem,
      continuar a posicionar após Confirmar, Abrir/Fechar
      portão pelo botão de interação, folha não atravessa
      o Nino, save/load mantém portão aberto, Mover/Remover

- [ ] Casas com telhado: 8 variantes no Livro, fantasma
      verde/vermelho, entrar pela porta com o polegar,
      cama encostada ao fundo, fade frente/leste/telhado
      dentro e opaco fora, Mover com a cama, Remover com
      reembolso, save/load, FPS com várias casas

## Peixes e pesca no lago
- [ ] Peixes visíveis a nadar de dia/noite, salto com respingo
- [ ] Nenhum peixe atravessa o barquinho (proa incluída), o píer ou a roda do moinho; desvio legível sem prender
- [ ] Novo modelo/textura dos peixes legível no S24: listras da tilápia, faixa rosa da truta, bigodes do bagre, dourado da carpa, prata do lambari; captura pendurada a bater cauda/peitorais
- [ ] Pegar vara/iscas no suporte do píer; botão Pescar só píer/margem
- [ ] Lançar boia, fisgada com ❗/som/vibração, Puxar no tempo
- [ ] Minijogo: marcador na zona verde legível com o polegar
- [ ] Captura mostra espécie/peso; Mochila come peixe
- [ ] Vender peixes ao Dono (taberna aberta) e comprar iscas
- [ ] Cancelar pesca liberta o movimento; nível/XP persistem
- [ ] Água do moinho: calha → queda nas pás → espuma no lago legível dia/entardecer/noite e à distância, sem cortina opaca nem espuma flutuando; roda gira sem atravessar apoios

## Dono do Mercado (NPC nº 3)
- [ ] Cabeça/escala legíveis à distância de jogo, dia e noite; cabelo com volume, sem franja
- [ ] Gesto de pesar na balança C sem cruzar o rosto; pratos/correntes/pesos, lona/caixa do dinheiro legíveis dia/noite
- [ ] Diálogo por toque: pão 5◉, fruta 4◉, flechas 6◉, vender produtos; sem moedas não cobra
- [ ] Diálogo do mercado não avança objetivo; compra/venda livres
- [ ] Fecho 17:30: cobre a barraca, tranca a caixa, vai para casa; noite dorme com Zzz à porta
- [ ] Prompt só em frente à porta quando dorme; insistir reage sem cobrar
- [ ] Amanhecer: descobre a barraca e volta ao posto; FPS na praça com os 7 NPCs
- [ ] Nino não fica preso nele nem atravessa o NPC

## Instrutor de Treino (NPC nº 4)
- [ ] Cabeça sem achatar/afundar, sem pescoço, barba fora do peito; escala legível dia/noite
- [ ] Rotina no campo sem prender entrada/lanes; reage a acertos de espada/arco/esquiva
- [ ] Diálogo por toque: dicas grátis, aula 6◉ uma vez, postura firma a mira; ✕ Fechar sem cobrar
- [ ] Fecho 17:30: apita, confere suporte, vai para casa; noite dorme com Zzz à porta
- [ ] Prompt só em frente à porta quando dorme; insistir reage sem cobrar; amanhecer reabre
- [ ] Nino não fica preso nele nem atravessa o NPC

## Guardas do Portão em turnos (azul/verde/bordô)
- [ ] Spawn sem prompt aberto; serviço vigia/patrulha/inspeção sem prender spawn/passagem central
- [ ] Trocas 06:30/14:30/22:00: quem entra espera no leste, saudação/chaves, quem sai recolhe; posto nunca vazio
- [ ] Armas sempre nas costas nos 3 (alabarda/lança+escudo/besta+aljava); mãos livres, chaves no cinto
- [ ] Diálogo por toque de cada turno: orientações grátis, sem pedágio; ✕ Fechar sem cobrar; rótulo por proximidade
- [ ] Espada junto ao portão chama inspeção do guarda de serviço; Nino não fica preso nem atravessa NPC
- [ ] Verde com tocha desde 17:30 e bordô com tocha a noite toda, luz legível
- [ ] Fora de turno dorme na sua casa (azul camponesa leste, verde artesão leste, bordô burguesa oeste): Zzz/prompt só à porta, insistir sem cobrar
- [ ] Cabeça/capacete/elmo sem achatar, sem pescoço; leitura dia/noite dos 3 tabardos

## Toque e HUD
- [ ] Joystick, botões do arco e botão de interação respondem
- [ ] Mover/Remover dentro do botão de interação, centro livre
- [ ] Editor de HUD: arrastar botões e guardar
- [ ] Ícones limpos do HUD: leitura dia/noite, Atacar distinto de Espada, Cancelar distinto de Fechar, toque nos botões com ícone sem atraso
- [ ] Nino camponês da época (2026-12-27): túnica musgo/linho/lenço laranja legíveis dia/noite e à distância, machadinha na mão sem tocar o chão ao andar/correr e sumindo com espada/arco em mira/vara, cotovelo natural, alforje/rolo nas costas sem atravessar portas/cadeiras/cama, piscar e idle longo normais, FPS praça/treino/lago
- [ ] Novo diálogo: faixa em gradiente sem cobrir cena, nome/subtítulo legíveis dia/noite, opções à direita com preço, Fechar/Sair sem cobrar, joystick esmaecido sem mover Nino durante conversa e normal ao fechar, texto 115/130% e diálogo longo paginado
- [ ] Direcional do joystick: base/miolo dourado legíveis dia/noite, arrastar nas direções sem travar, soltar volta ao centro, sem bloquear botões
- [ ] Mochila: equipar/desequipar tudo volta ao inventário

## Modo foto
- [ ] Botão Modo foto entra, HUD some e mundo pausa
- [ ] Arrastar, pinça, Girar, Inclinação e Recentrar com o polegar
- [ ] Postal/Retrato/Quadrado/Livre e grade leem-se bem
- [ ] Guardar aparece em Pictures/LUME na galeria
- [ ] Compartilhar abre a folha do Android e envia o PNG
- [ ] Fechar repõe câmara/HUD; texto 130% sem cortes

## Som e vibração
- [ ] Sons gerados (coleta, fogueira, lobo, martelo do viking)
- [ ] Interruptor Som guarda; vibração ao coletar/confirmar

## Regressões a vigiar
- [ ] Fantasma de construção fica vermelho onde não pode
- [ ] Nino sobe a rampa das ruínas sem cair do piso
- [ ] Viking dia 5: rotina sem atravessar o barco
- [ ] Autosave 60 s; fechar e reabrir mantém progresso

Resultado: ____ / ____ itens OK. Build testada: commit ________

## Performance zona inicial (build pós-otimização)
- [ ] FPS mínimo na praça/mercado dia e noite (7 NPCs, balança)
- [ ] FPS no lago/píer com peixes e na catedral dentro/fora
- [ ] Sem pop-in de casas/props ao andar portão→praça→lago
- [ ] Sombras presentes e sem corte visível nas bordas do ecrã
- [ ] Lampiões/janelas acendem à noite; de dia sem luz fantasma
- [ ] Animações (vento/sinos/fumaça/fonte) sem soluço visível
- [ ] Peixes normais ao chegar ao lago; pesca sem atraso
- [ ] Loading até ao portão sem travada longa; exportar log da prova

## Respiro visual (build pós-respiro)
- [ ] Rótulos de ofício/lugar só perto do Nino, sem objetivo sempre visível e sem piscar ao andar
- [ ] Praça/mercado com respiro: barracas recuadas, menos festões/lampiões/bancos/floreiras, rotas livres
- [ ] Dono do Mercado vende/pesa/arruma/cobre/dorme sem prender na barraca recuada
- [ ] Noite legível com luz secundária mais baixa; marcos/NPCs leem primeiro

## Pacote térmico parcial (build pós-térmico)
- [ ] Padrão S24: 60 FPS, escala 3D 100%, MSAA 4X, sombra 2048/58 m; 120 FPS continua opcional
- [ ] Sob carga sustentada a escala 3D desce 100→90→85% sem HUD perder nitidez e volta devagar
- [ ] Economia 30 FPS nas Configurações persiste ao fechar/reabrir; perfil economia MSAA 2X, sombra 1024/45 m, escala até 90%
- [ ] Prova aparelho 15–20 min mesma rota (frio, bateria 40–80%, sem carregar, brilho fixo): exportar log com FPS médio/p95/p99, bateria %/h, temperatura inicial/final/máxima, escala/MSAA/sombra/perfil
- [ ] Sem corte de sombra visível nem serrilhado inaceitável em economia; comparar temperatura máxima e bateria %/h antes/depois

- [ ] Sem objetivos: nenhum HUD/marcador/seta; diálogos não direcionam; save antigo mantém moedas/inventário/níveis
- [ ] Ajustes de HUD (2026-12-24): topo único vida/energia/moedas com barras, faixa de treino fina recolhível só perto do campo e expandida ao mirar sem cobrir o aviso, troca Espada/Arco segmentada sem tocar Atacar por engano, mira só com Atirar/Respirar/Cancelar, relógio com selo DIA/NOITE e Loja aberta/fechada certa à noite, rótulos legíveis à noite sem números no chão, texto 115/130% sem transbordar
- [ ] Banner híbrido de locais: placas 5,2 m na parede/poste/cerca acendem a <=9 m e apagam a >=12 m (taberna/mercado/ferreiro/lago/portão/campo de treino na cerca sul, poste do mercado/lago com colisão sem fechar rota, placa do treino sem fechar entrada/lanes nem duplicar banner de topo), banner de topo menor só ao entrar na catedral, sem duplicar o rótulo 3D, sem bloquear toque e sem repetir ao oscilar na borda; leitura dia/noite no tamanho do celular
- [ ] Fontes de época: MedievalSharp legível nas placas/banner/títulos e Alegreya no diálogo/HUD, dia/noite, sem transbordar placa, ✕/emoji sem caixa vazia, escala de texto 115/130%

## Kit de armas e ferramentas (2026-12-28)
- [ ] Mercador viajante (dia 1/4/7): "Ver armas e ferramentas" lista precos; sem saldo nao debita, compra equipa, repetido nao cobra
- [ ] Rui de dia: "Forjar armas e ferramentas" mais barato que o Mercador; a noite/fecho nao forja nem cobra
- [ ] Mochila: toque em cada item do kit equipa (marca de equipado); aljava nas costas com arco, flecha visivel na mira/voo
- [ ] Troca Espada/Arco, ataque de machado lento/clava empurrando/ferramentas; botoes de combate perto do lobo fora do portao
- [ ] Lobo: espada/machado/clava/flecha causam dano sem gore; fechar/reabrir mantem posse, equipado e moedas (save v4)

## Escudo de carvalho + bloqueio (2026-12-29)
- [ ] Comprar escudo no Mercador (80; sem saldo recusa, repetido nao cobra) ou forjar no Rui de dia (46); equipa logo na mao esquerda
- [ ] Mao esquerda com espada/machado/clava/machadinha sem clipping idle/andar/ataque; costas com arco/picareta/pa (e aljava) sem atravessar o Nino
- [ ] Segurar Bloquear (toque mantido): escudo a frente, nao ataca/mira, anda devagar sem correr; soltar volta ao normal; energia desce devagar ao manter
- [ ] Lobo de frente bloqueado: perde pouca vida (12->3,6), recuo curto, aviso do escudo; de costas/lado morde inteiro
- [ ] Mochila mostra escudo (marca de escudo) e toque equipa; fechar/reabrir mantem posse/equipado (save v4, save antigo sem escudo abre)
