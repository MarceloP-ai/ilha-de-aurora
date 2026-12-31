# Visuais aproveitáveis 1+2+3+5 (2026-12-31)

Integração no jogo base, por ordem do Marcelo após a prévia
aprovada (`aproveitaveis-1a5-preview`, ≈8,5/10). Módulo único
`scripts/visuais_aproveitaveis.gd`, instanciado nas 4 zonas.
**Item 4 (sombra omni) ficou fora** pelo custo medido na
prévia: 3 lanternas com sombra = +940 draws, prim 312→817 mil,
+66% ms/quadro na VM. Nenhuma sombra nova foi adicionada.

## 1. Color grading por zona/hora — custo zero
Interpolação contínua dia → entardecer (fator quente) → noite
(fator noite), mesmos fatores do ciclo/skybox:
vilarejo dia sat 1,14 · entardecer 1,20 · noite 0,90;
**floresta dia 1,08** (1,17 da prévia lia verde neon);
mina 0,94 fria; fazenda dia 1,06 · entardecer 1,12
(grama da fazenda já é viva; 1,13 lia neon).
Draw/prim idênticos (só `Environment.adjustment_*` + exposição).

## 2. Camera shake — custo zero
Amplitude 0,12 m/0,35 s com decaimento (mina mantém o dela:
slam 0,16). Ligado a eventos reais: dano pesado ≥8 no
vilarejo (bloqueio 0,07), dano ≥10 na floresta, demolição na
fazenda (0,10). **Reduzir movimento = amplitude ×0,25**
(preferência `hud/reduzir_movimento`, mesma do HUD enxuto).

## 3. Partículas com teto
Pólen 120 + folhas 60 seguindo o jogador de dia
(vilarejo/floresta/fazenda, +2 draws por zona), poeira
suspensa 90 na mina. **Correção 2026-12-31 (quadrados
verdes flutuando, apontado pelo Marcelo):** a folha era
QuadMesh sólido 0,30×0,22 sem alpha — virou losango
pontudo com dobra (4 tris, ~1/3 da área), tom variado
por partícula, queda mais lenta e vida menor.
**Faíscas 80 na boca da forja do Rui** (na prévia o emissor
ficou dentro da construção e não lia), maiores/quentes,
`amount_ratio` segue `rui_forja_nivel`.

## 5. Scatter procedural — fatiado por quadrante
+8 draws por zona (4 quadrantes × 2 tipos; mina +4), com
culling real por frustum e só o quadrante visível contando
no orçamento de tris por setor do vilarejo (~60 mil).
Seed fixa, MultiMesh, sem colisão, sem sombra:
vilarejo 500 tufos + 220 pedras/flores (fora da praça e do
caminho central); floresta 650+220 (fora da trilha, covil,
acampamento e aproche da mina); fazenda 420+140 **só no
entorno**, nunca dentro do lote construível; mina 260 de
entulho fora dos trilhos. Tufo de **7 lâminas triangulares (7 tris)** com gradiente
base escura → ponta clara, base enterrada no chão
(correção 2026-12-31: a cruz de quads trapezoidais
sólidos lia como placa verde; escala/altura e tom
também reduzidos).

## Auditoria
`tools/auditar_visuais_aproveitaveis.gd` (VM/Xvfb, HOME
isolado): grading das 4 zonas, tetos de partículas, posição
das faíscas, shake normal × reduzir, scatter/draws e zero
sombra omni; capturas `capturas/aproveitaveis-*.png`.
Regressões de zona: `--rapido`, `--floresta`, `--mina`,
`--fazenda`. Prova no S24 pendente (frame time/thermal).
