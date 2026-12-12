# Livro do templo, habilidade e puzzle — pesquisa e protótipo (laboratório)

Data: 2026-12-11. Regra do projeto: pesquisar a melhor ferramenta antes
de implementar; prévia no laboratório antes de aplicar em produção.
O Marcelo aprovou avançar ("Vamos fazer") e pediu explicitamente uma
animação ao pegar o livro.

## 1. Decisão registada — qual habilidade?

O Marcelo aprovou um livro no altar das ruínas que desbloqueia uma
habilidade, mas **não escolheu qual**. O protótipo usa por omissão o
**Livro da Luz**: revela pegadas/runas douradas escondidas no chão e
liga-se às tochas da caverna e ao puzzle de luz. Se o Marcelo preferir
Vento ou Salto, a estrutura (livro, coleta, toast, ícone, estado
guardável) mantém-se e só muda o efeito da habilidade e o puzzle.

## 2. Pesquisa — ferramentas comparadas

| Ferramenta | Licença / custo | Godot 4.7.2 / Mobile | Prós | Contras | Veredicto |
|---|---|---|---|---|---|
| **Godot nativo: Area3D + sinais + ação `interagir` existente** | MIT (motor), grátis | Nativo; `body_entered`/`body_exited` exigem `monitoring=true` | Zero dependências; prompt por proximidade; reutiliza E/toque já aprovados; fácil de auditar | Exige código próprio para escolher o alvo mais próximo | **VENCEDORA (interação)** |
| **Tween chains em código** | MIT (motor), grátis | Nativo; anima posição/rotação/escala/alfa e sequencia com `await` | Ideal para voo do livro, capa, páginas, feixe e pulso do ícone; tempos ajustáveis sem editor | Sequências longas precisam de disciplina para não lutar com outros donos da pose | **VENCEDORA (coleta)** |
| **AnimationPlayer autoral** | MIT (motor), grátis | Nativo; anima quase qualquer propriedade | Bom para uma cutscene fixa e repetível; edição visual | O alvo (mãos do Nino) depende da posição/yaw; faixas para livro+braços+UI espalham a sequência por vários nós | **2.º lugar** — reserva se a coleta virar cutscene fixa |
| **AnimationTree existente (Parado/Andar/Pular)** | MIT (motor), já integrado | Nativo; controla animações do AnimationPlayer | Locomoção já aprovada; pernas/tronco misturados | Não tem faixas de braços (decisão da Onda 2); não deve virar dono do puzzle | **Manter só para locomoção** |
| **GPUParticles3D pequeno (56)** | MIT (motor), grátis | Nativo; processo na GPU; Mobile/Vulkan suportado | Explosão dourada barata numa só emissão; já há Poeira GPUParticles3D no jogo | Em hardware muito antigo pode falhar; exige validar no S24 | **VENCEDORA (partículas)** |
| **CPUParticles3D** | MIT (motor), grátis | Nativo; processo na CPU, desenho na GPU | Documentação oficial: melhor suporte a hardware antigo/telemóveis | Menos flexível; custo de CPU por partícula; desnecessário para 56 partículas no S24 | **Reserva** se o S24 mostrar problema |
| **Dialogue Manager (Nathan Hoad)** | MIT; v4 para Godot 4.6+, construído para 4.7 | Add-on com editor, autoload, balões, condições/mutações e traduções | Excelente para diálogo ramificado | O jogo não tem diálogos; seria peso e âmbito novos para um prompt + toast | **Rejeitado** — ferramenta certa, problema errado |
| **Enum de código para estado do puzzle** | Código próprio | Nativo | Estado legível, testável e guardável no save (`passo`, `resolvido`, `desbloqueada`) | Sem editor visual | **VENCEDORA (estado)** |
| **AnimationNodeStateMachine para o puzzle** | MIT (motor), grátis | Nativo, mas é máquina de estados de **animação** | Gráfico visual de estados | Não foi feita para lógica de gameplay/save; misturaria puzzle com locomoção | **Rejeitado para lógica** |

Fontes consultadas: documentação oficial do Godot para Area3D
(`body_entered` requer `monitoring`):
https://docs.godotengine.org/en/4.2/classes/class_area3d.html ;
AnimationTree/AnimationPlayer:
https://docs.godotengine.org/en/4.5/tutorials/animation/animation_tree.html ;
sistemas de partículas 3D (GPU vs CPU e suporte mobile):
https://docs.godotengine.org/en/stable/tutorials/3d/particles/index.html ;
Dialogue Manager (MIT, v4/Godot 4.7, editor + runtime de diálogo
ramificado): https://nathanhoad.itch.io/godot-dialogue-manager?ac=3puyjq5TkvG

**Combinação vencedora:** Area3D + sinais + `interagir` existente +
Tween chains + braços em código (como já são) + GPUParticles3D
pequeno + enum de código. **2.º lugar:** AnimationPlayer autoral para
a coleta e CPUParticles3D para as partículas, só se a validação no
S24 o pedir.

## 3. O que foi construído (só laboratório)

- `laboratorio_visual/ilha/LivroTemplo.tscn` — cena do laboratório;
  instancia a produção real (`main.tscn` como `Ilha`, setor +46 X)
  sem alterar nenhum ficheiro de produção.
- `laboratorio_visual/ilha/livro_templo.gd` — overlay completo:
  livro, áreas de interação, sequência de coleta, habilidade,
  pegadas/símbolos, tochas, barreira e UI do laboratório.
- `laboratorio_visual/ferramentas/auditar_livro_templo.gd` — sonda
  com baseline de produção, sequência completa, ordem errada/certa,
  capturas 1280×720 e verificação de missões/calor/save.
- Esta nota.

O laboratório começa com o Nino junto ao altar, de dia, para ver o
protótipo sem atravessar a ilha. Isto é só arranque de laboratório;
em produção o Nino chega lá a jogar.

## 4. Animação de pegar o livro, passo a passo

1. **Flutuar:** livro low-poly (capa azul-petróleo, páginas creme,
   lombada e emblema dourados) sobre o altar global (49, 2), a
   rodar devagar e a balançar, com halo translúcido e uma luz local
   pequena sem sombra.
2. **Prompt:** ao entrar na Area3D do altar aparece
   "E / toque: Ler o Livro da Luz" (ação `interagir` existente;
   o toque no prompt também funciona).
3. **Braços:** o Nino para, vira-se para o altar e levanta os dois
   braços (Tween; a AnimationTree não tem faixas de braços).
4. **Voo:** o livro voa do altar para as mãos com Tween cúbico,
   a endireitar-se para a leitura.
5. **Abertura:** a capa abre pelo pivô da lombada, três páginas
   viram sozinhas, cada uma com o som de página já existente
   (`page`), e 56 partículas douradas GPUParticles3D sobem.
6. **Feixe e desbloqueio:** um feixe dourado liga o livro ao Nino,
   aparece o toast **"Nova habilidade aprendida"** e o ícone da Luz
   entra a pulsar no arco do HUD (BotaoCircular real; no laboratório
   reutiliza o ícone existente do sol).
7. **Regresso:** o livro fecha, volta ao altar como marco, os braços
   descem e o movimento é devolvido. Desbloqueia **uma só vez**.

## 5. Habilidade e puzzle de exemplo

- **Habilidade da Luz:** botão circular no arco ou tecla **L**.
  Ligada, revela pegadas douradas em sequência e os símbolos
  Sol/Lua/Estrela sobre três braseiros; desligada, esconde-os.
- **Puzzle (observação, sem combate):** seguir as pegadas e acender
  **Sol → Lua → Estrela** com `interagir`. Ordem errada apaga as
  chamas e repõe a ordem, sem castigo. Ao acertar nas três, a
  barreira de luz da entrada da caverna dissolve-se e abre o caminho
  para o baú.
- **Porquê este puzzle:** prova o ciclo completo numa só cena —
  livro → habilidade → leitura do mundo escondido → ação na ordem
  certa → recompensa (caminho aberto). O puzzle só de pegadas seria
  fraco como puzzle; o só de tochas não provaria a habilidade.

## 6. Medições

Sonda `auditar_livro_templo.gd` sob Xvfb/opengl3, 1280×720:
**34 verificações OK, 0 erros da sonda, 0 SCRIPT ERROR**. Os únicos
ruídos foram o ALSA da VM (`ERR_CANT_OPEN`, sem placa de som), o
aviso de V-Sync do llvmpipe e os 3 WARNINGs `specular` pré-existentes.
A cena do laboratório também correu headless 180 quadros sem erros.
Números da VM/Xvfb são llvmpipe (7–8 FPS nas capturas), **não** FPS
do telemóvel; no S24 a ilha integrada já mediu 119 FPS.

Draw calls no mesmo enquadramento (câmara do jogo, Nino junto ao altar):

| Plano | Draw calls | Objetos | Primitivas |
|---|---:|---:|---:|
| Baseline produção, sem overlay | 385 | 501 | 149.924 |
| Laboratório antes da coleta | 424 | 561 | 161.374 |
| Após desbloqueio | 412 | 595 | 159.138 |
| Pegadas/símbolos revelados | 438 | 642 | 170.312 |
| Puzzle resolvido | 415 | 604 | 179.710 |

Leitura honesta: o overlay de laboratório custa +39 draw calls antes
da coleta e +53 com tudo revelado, porque são muitas malhas pequenas
separadas (livro, pegadas, símbolos, braseiros). Em produção, fundir
pegadas/símbolos ou usar MultiMesh antes de aprovar o custo final.

Capturas 1280×720 (fora do repositório, na VM):

- `~/workspace/godot/ilha-de-aurora-livro-flutuando.png` — MD5 `e0908e334883a2092bf183ae670b7832`
- `~/workspace/godot/ilha-de-aurora-livro-voo.png` — MD5 `21eb54565025c82a5231b4477221a5ba`
- `~/workspace/godot/ilha-de-aurora-livro-abertura.png` — MD5 `1a0cae1d143d961da9355e731ff150aa`
- `~/workspace/godot/ilha-de-aurora-livro-feixe.png` — MD5 `1015aa38ca121365185430be8005be6a`
- `~/workspace/godot/ilha-de-aurora-livro-toast.png` — MD5 `4bc4c83f03fe81e878a45ff6e3990003`
- `~/workspace/godot/ilha-de-aurora-livro-revelado.png` — MD5 `49a035b013122509a250309784796926`
- `~/workspace/godot/ilha-de-aurora-livro-resolvido.png` — MD5 `e4faca3ddaa073557bdcac3cd132f0ae`

Produção intacta, MD5s verificados antes/depois:
`main.tscn e800c0f6…`, `main.gd 7adffff3…`, `nino.gd 6d6eff66…`,
`mesh_library.res d305673d…`, `water.gdshader b0c0937e…`,
`project.godot 1eb0ff4f…`.

## 7. Plano de aplicação em produção (não aplicado)

Ordem proposta, uma fase de cada vez, com auditoria e push:

1. **API do Nino:** método público para bloquear movimento e
   levantar/baixar os braços durante a coleta (sem o laboratório
   mexer em variáveis privadas nem pausar a física da Ilha),
   tratando tocha/ferramenta equipada.
2. **Controlador em produção:** mover o overlay para um script de
   produção (ex.: `scripts/livro_templo.gd`) ligado a partir de
   `main.gd`, reutilizando setor/altar reais; fundir pegadas/
   símbolos ou usar MultiMesh se os draw calls o pedirem.
3. **Interação sem conflito:** integrar o prompt com o botão
   Coletar/`interagir` existente (prioridade ao alvo mais próximo;
   nunca coletar recurso e ler o livro no mesmo toque).
4. **Ícone 26:** desenhar o ícone da Luz pelo mesmo sistema em
   código dos 25 atuais (paleta, grelha, contorno, sombra, brilho),
   gerar PNG 256×256 e subir por web-UI; decidir a ranhura definitiva
   no arco sem partir a geometria aprovada (o laboratório usa a
   ranhura exterior do Rotacionar).
5. **Save da habilidade:** guardar em `user://ilha_save.cfg`, ex.:
   `abilities/light_unlocked`, `abilities/light_puzzle_step`,
   `abilities/light_puzzle_solved`; saves antigos assumem `false/0`
   por omissão; ao carregar já desbloqueado, o livro fica no altar
   sem repetir a coleta e a barreira respeita o estado guardado.
6. **Auditoria completa:** missões, calor, crafting, posicionamento,
   save/load e migração, rota do setor, fade do teto, ícones 26/26.
7. **Validação no S24:** leitura do prompt e da animação, toque no
   ícone, partículas/feixe, FPS e leitura das pegadas de dia/noite.

Riscos: luta de pose com tocha/ferramenta equipada; conflito de
`interagir` com coleta de recursos; ranhura do arco; luz local extra
no Mobile; legibilidade das pegadas em areia clara ao meio-dia.

## 8. O que não foi feito

- Produção intacta: nenhum ficheiro de produção alterado.
- Save da habilidade só planeado, não implementado.
- Ícone novo só planeado; o laboratório reutiliza o sol existente.
- Sem combate, piratas ou sistemas complexos; Puff continua adiado;
  Itens 9–11 continuam em pausa. ZIP não reconstruído.
