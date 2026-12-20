# Blocos de água

Oito variantes selecionáveis no Livro de Sobrevivência, aplicadas
ao jogo em 2026-12-19 a partir da prévia auditada (média cega
8,53; massa ciente de vizinhos 8,61). Fluxo: stack open-source
em teste separado — ArrayMesh por código + atlas pintado por
código (`tools/gerar_atlas_bloco_agua.py`, atlas 4×4 embutido em
base64, incluído no export Android por `*.b64.txt`).

| Variante | Uso | Alfa | Triângulos isolado |
|---|---|---:|---:|
| Água turquesa | praia/família do jogo | 0,60 | 136 |
| Água clássica | lago | 0,66 | 116 |
| Água profunda | fundo/mar | 0,84 | 104 |
| Água rasa | margem/praia | 0,52 | 130 |
| Água correnteza | rio/fluxo (rodar aponta o fluxo) | 0,60 | 164 |
| Água com espuma | marola/quebra | 0,64 | 188 |
| Água lume | plankton que brilha à noite | 0,62 | 118 |
| Água de queda | cachoeira | 0,56 | 180 |

Soma isolada: 1.136 triângulos, 1 nó de desenho por bloco.

## Regras no jogo

- Custo: 2 Folhas + 1 Madeira por bloco (padrão da grama);
  remover reembolsa metade (1 Folha). Mover não custa.
- Bloco sólido decorativo 1×1×1 m com colisão caixa: o Nino
  não atravessa nem nada. Nadar/flutuar não foi decidido e
  não foi inventado nesta entrega.
- Encosta sem margem nos blocos de grama/areia/pedra/água
  para mosaicos contínuos.
- Vizinhos: a face entre dois blocos de água à mesma altura
  é omitida (sem parede interna de aquário), inclusive entre
  variantes diferentes e com rotação de 90°. Espuma/estrias
  só aparecem em topo exposto. Os vizinhos são reconstruídos
  ao posicionar (o fantasma já mostra a massa final), mover,
  cancelar e remover.
- Sem sombra sólida (volume transparente), ordenação pelo
  centro do AABB e rim de noite pelo ciclo; a Água lume emite
  à noite.
- Save: o kind de cada variante guarda-se como nas outras
  construções (sem mudança de versão); saves antigos sem
  água carregam sem migração.

## Limites honestos

- Transparência em massa e ordenação pedem prova no S24
  (Xvfb não é FPS do aparelho).
- O motivo da superfície repete por bloco; continuidade em
  espaço de mundo fica para uma fase futura, se pedida.
- Empilhar não existe no posicionamento atual (como nos
  outros blocos); o construtor já omite topo/fundo entre
  vizinhos verticais para quando isso for decidido.
