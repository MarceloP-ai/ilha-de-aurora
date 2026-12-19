# Auditoria de mecânicas — 2026-12-19

## Estado antes

O LUME já tinha um ciclo coerente: coleta com ferramentas, Livro de
Sobrevivência, construções posicionáveis com fantasma/validação,
calor noturno, lobo, clima sazonal, ruínas, viking, save/autosave e
missão da primeira noite. As lacunas de maior impacto não eram falta
de sistemas novos, mas orientação, prevenção e confiança:

- a bússola do objetivo era um ícone parado, sem alvo nem distância;
- o Livro dizia apenas “Faltam materiais”, sem dizer onde procurar;
- avisos importantes podiam apagar-se uns aos outros no mesmo toast;
- a ferramenta só avisava quando já se partia;
- o entardecer não resumia preparação nem risco do clima;
- acordar não resumia dia, estação e previsão;
- o save era um único ficheiro: corrupção ou fecho a meio da escrita
  podia tornar o progresso ilegível.

## Melhorias implementadas

1. **Save recuperável** (`scripts/save_game.gd`)
   - escrita em temporário validado antes de promover;
   - save anterior válido preservado em `ilha_save.cfg.bak`;
   - carregamento cai para o backup se o principal estiver inválido;
   - apagar remove principal, backup e temporário;
   - formato e versão do save não mudam; saves antigos continuam válidos.

2. **Bússola funcional** (`scripts/missions.gd`, `ui/hud_novo.gd`)
   - seta roda no rumo de ecrã da câmara isométrica;
   - passo 1: destroços; passo 2: fonte coletável acessível;
   - tocha/cama: fonte do material em falta;
   - dormir: cama; depois da missão, ao entardecer/noite: abrigo,
     fogueira ou cama mais próximos;
   - tocar no objetivo mostra alvo, distância e rumo;
   - atualização limitada a cerca de 4 vezes por segundo.

3. **Fonte de material mais próxima** (`scripts/resources.gd`)
   - mapa recurso → fontes que realmente o rendem;
   - prefere fonte utilizável com as ferramentas atuais;
   - o Livro passa a dizer o que falta, a fonte, distância, rumo e
     ferramenta necessária quando aplicável.

4. **Avisos sem se apagarem** (`scripts/resources.gd`)
   - fila curta para avisos importantes;
   - spam de coleta não apaga objetivo/frio/ferramenta/clima;
   - duração cresce com o tamanho do texto, com teto.

5. **Prevenção**
   - ferramenta avisa ao cruzar 20 de durabilidade, com golpes
     restantes e caminho de reparo/fonte do material em falta;
   - ao entardecer, um aviso único lista abrigo/fogueira/tocha/cama
     em falta e a previsão do clima;
   - ao acordar de manhã, resumo de dia, estação e previsão.

6. **Previsão honesta do clima** (`scripts/clima.gd`)
   - usa o estado já decidido pelo sistema, sem segundo sorteio;
   - nublado anuncia chuva a chegar; limpo com evento próximo
     anuncia risco; chuva atual é nomeada.

## O que não foi alterado

- economia, rendimentos, custos, durabilidade e limites;
- escopo: sem combate, piratas, dungeon ou Puff;
- decisões pendentes: regeneração de arbustos/Galhos, sede/uso da
  água do poço, molhado/frio extra e remoção de objetivos;
- formato/versão do save e índices dos nós;
- visual aprovado, HUD e câmara.

## Lacunas seguintes para destacar o LUME

1. Demo curta com começo/meio/fim e testadores externos.
2. Arco depois da primeira noite e do viking: objetivo de médio prazo
   e razão para voltar, sem inventar sistemas complexos.
3. Construções mais reativas ao terreno e ao uso diário.
4. Clipes completos do Nino e decisão sobre o Nino Froxel em prévia.
5. Validação em Android mais fracos, AAB/keystore e página de loja.
6. Decisões de Marcelo sobre regeneração, sede e objetivos.

## Verificação

- `tools/auditar_mecanicas.gd`: save corrompido recupera backup,
  bússola, fontes, fila de avisos, ferramenta, clima e entardecer.
- Regressões: loading, modularização e playtest determinístico da
  primeira noite. Números finais no relatório de entrega.
- VM/Xvfb não é validação no S24.
