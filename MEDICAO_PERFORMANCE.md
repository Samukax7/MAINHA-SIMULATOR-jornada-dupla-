# Medição de performance — F1 (Lista 2, Fase F)

Overlay opcional (**F3** no jogo e no menu, desligado por padrão):
lugar atual, FPS (atual e mínimo desde que ligou), tempo de frame,
draw calls, tris/primitivas, objetos, CPU (processo/física),
CPU/GPU de render, VRAM, scaling 3D e tamanho da janela. Texto
atualiza 4×/s. Desligado, custa zero (sem `_process`, sem medir
render).

## P0.3 — Medir no notebook do Lukas (números-base)

É esta medição que falta: 2 núcleos, GPU integrada. No jogo ou no
menu, **F3 liga, F3 desliga**. O título do overlay diz o lugar
(menu, sala, cozinha, quarto principal, quarto 2, banheiro,
corredor, área comum / exterior, mercado, mercado (fora)).

Roteiro por lugar (menu, sala, cozinha, quarto, área comum,
mercado; repetir um deles à noite e com chuva se der):

1. Chegar no lugar, ficar parado olhando a vista típica.
2. **Desligar e religar o F3** (zera o FPS mínimo), esperar ~10 s
   sem mexer.
3. Anotar: **FPS, FPS min, draw calls, tris/primitivas** (e, se
   quiser, GPU ms e VRAM). Foto da tela com o overlay serve.

| Lugar | FPS | FPS min | Draw calls | Tris/primitivas | GPU ms | VRAM |
|---|---|---|---|---|---|---|
| menu | | | | | | |
| sala | | | | | | |
| cozinha | | | | | | |
| quarto | | | | | | |
| área comum | | | | | | |
| mercado | | | | | | |
| noite/chuva (qual?) | | | | | | |

Como ler: **FPS min** é o número honesto (o atual oscila);
**draw calls** é o que mais pesa em GPU integrada fraca quando há
muita pecinha separada; **tris/primitivas** inclui o passe de
sombra; **GPU ms** perto de 33 ms = teto de ~30 FPS pela placa,
CPU processo/física alto = teto pelo processador. Cada item da
lista de otimização só prova ganho comparando esta tabela
antes/depois no mesmo lugar e na mesma vista.

## Roteiro das 3 cenas fixas

Mesmas vistas sempre, 1280×720, qualidade **Alta forçada** na
medição (o automático não contamina a base; para medir outro nível,
acrescente `--qualidade=media` ou `--qualidade=baixa`). Cada cena
aquece 2 s e amostra 5 s, imprimindo uma linha `MEDICAO_F1 {...}`
com médias e mínimos:

```sh
godot --path . --resolution 1280x720 -- --medir=sala
godot --path . --resolution 1280x720 -- --medir=cozinha
godot --path . --resolution 1280x720 -- --medir=menu
```

- **sala** — sala cheia mobiliada, câmera da vista `sala`.
- **cozinha** — cozinha montada (geladeira/micro-ondas no lugar),
  câmera da vista `cozinha_montada`.
- **menu** — tela de título com o apartamento ao fundo já montado
  e o letreiro (pior caso do menu; no jogo ele carrega adiado).

No notebook do Lukas, o mesmo roteiro roda no executável exportado
com F3 aberto nas 3 cenas (anotar FPS/draw calls do overlay) ou
pela linha de comando acima se a Godot estiver à mão.

## Números-base provisórios (VM, 2026-12-27)

> **A VM renderiza por software (Mesa llvmpipe, sem GPU).** FPS e
> tempos de CPU/GPU daqui **não** representam o notebook do Lukas —
> servem só de base provisória e para comparar antes/depois na
> mesma máquina. Draw calls, primitivas, objetos e VRAM são da
> cena e valem em qualquer máquina. **A medição no notebook
> (2 núcleos, GPU integrada, ~1,78 GB RAM) continua pendente do
> Lukas** — é ela que confirma ou ajusta os orçamentos.

| Cena | FPS médio (VM) | Draw calls | Primitivas/frame | Objetos | VRAM | Texturas |
|---|---|---|---|---|---|---|
| sala (Alta) | 1,6 | 552 | 172.301 | 1.180 | 51,8 MB | 30,8 MB |
| cozinha (Alta) | 1,6 | 1.219 | 204.013 | 1.982 | 52,1 MB | 31,1 MB |
| menu (Alta) | 1,3 | 535 | 104.144 | 859 | 41,0 MB | 22,6 MB |
| sala (Baixa, F4) | 2,0 | 283 | 89.926 | 905 | 48,7 MB | 27,7 MB |

Leitura (o que vale fora da VM):

- **Draw call é o gargalo confirmado**: 552 na sala e 1.219 na
  cozinha (a vista da cozinha enxerga a casa quase toda +
  placeholders dentro de móvel fechado), muito acima do teto de
  350 do pior cômodo. O passe de sombra do sol redesenha a cena:
  na qualidade Baixa (sem sombra, scaling 0,75, cap 30) a sala cai
  pra 283 draw calls e metade das primitivas — dentro do teto já
  hoje, como rede de segurança.
- Primitivas/frame incluem o passe de sombra (por isso passam dos
  140.614 tris da cena mobiliada contados na suíte).
- VRAM total ~52 MB com texturas ~31 MB: os atlas de rosto já
  reduzidos na F3 são ~3,5 MB (mãe) + ~3,5 MB (filho); o resto é
  textura de GLB/letreiro e buffers.
- FPS/tempos da VM (llvmpipe, ~550 ms de render por frame) só
  comparam antes/depois na VM: Baixa rendeu +33% de FPS sobre Alta
  na mesma cena/máquina. **Não** é previsão do notebook.


## Orçamentos (Lista 2) × medido

| Orçamento | Teto | Medido (VM) | Leitura |
|---|---|---|---|
| Cena visível | ≤ 120 mil tris | 140.614 tris na cena mobiliada (suíte, `TESTE_CENARIO_JOGO`) | **Acima** — fecha nas Fases G (fusões/malhas gordas), não na F |
| Draw calls pior cômodo | ≤ 350 | ver tabela acima | idem: G5/G6 são o corte grande |
| Atlas de rosto | ≤ 4 MB VRAM cada | mãe/filho ~3,5 MB, NPC ~1,75 MB (F3) | dentro |
| Zip do projeto | ≤ 25 MB | ver README, seção Fase F | acima; G7 (NPCs sob demanda) é o corte grande |

## Como repetir depois de cada fase

Rodar os 3 comandos, colar as linhas `MEDICAO_F1` numa tabela nova
com data/máquina/qualidade e comparar draw calls/primitivas (e FPS,
se for a mesma máquina). Regressão de draw call sem ganho visual
não entra.

## Depois da Fase G (VM, 2026-12-27, Alta forçada)

| Cena | Draw calls | Primitivas/frame | Objetos | VRAM |
|---|---|---|---|---|
| sala | 552 → **180** | 172.301 → 120.614 | 1.180 → 801 | 51,8 → 54,8 MB |
| cozinha | 1.219 → **311** | 204.013 → 112.058 | 1.982 → 1.065 | 52,1 → 55,1 MB |
| menu | 535 → **298** | 104.144 → 80.144 | 859 → 617 | 41,0 → 43,2 MB |

- Teto de 350 draw calls no pior cômodo: **dentro** (cozinha
  311). Primitivas da sala (120,6k, inclui passe de sombra)
  encostam no teto de 120k tris visíveis; cozinha 112k.
- VRAM +~3 MB: buffers da geometria fundida coexistem com os
  originais ocultos referenciados (G6). Troca por draw call.
- FPS da VM (llvmpipe) não representa o notebook; medição no
  notebook do Lukas continua pendente.
- Zip do projeto: 28,79 → **21,20 MB** (teto 25 MB ✓).
- Avaliador (2026-12-27, pós-correções G4/G7): sala 180 draw /
  121.402 primitivas, cozinha 311 / 112.058, menu ~298 /
  80.294, VRAM sala 54,8 MB — números do implementador
  reproduzidos (primitivas da sala +788 pela manta do sofá
  preservada).

## Depois da Fase H (VM, 2026-12-27, Alta forçada)

| Cena | Draw calls | Primitivas/frame | Objetos | VRAM |
|---|---|---|---|---|
| sala | 180 → **168** | 121.402 → 111.910 | 801 → 991 | 54,8 → 63,6 MB |
| cozinha | 311 → **276** | 112.058 → 112.616 | 1.065 → 1.273 | 55,1 → 64,0 MB |
| menu | ~298 → **279** | 80.538 → 82.131 | 617 → 612 | 43,2 → 46,2 MB |

- Draw calls caíram apesar de blobs/faixas/partículas/feixes:
  os bakes ORM agruparam a fusão G6 por textura (superfícies
  visíveis 437 → 400, materiais 150 → 138). Objetos sobem
  (nós novos da fase H), primitivas da sala caem com o passe
  de sombra desenhando menos superfícies.
- Custo por efeito (sala, `--efeitos=`): off 166 draw /
  111.868 primitivas / FPS VM 3,06 / VRAM 62,4 MB; glow +0
  draw, +1,2 MB VRAM, FPS 2,79; partículas +1 draw, +40
  primitivas; feixes +1 draw, +2 primitivas. Glow é o custo
  real (cadeia de mips em tela cheia no llvmpipe); interruptor
  no menu/pausa e qualidade Baixa desligam.
- VRAM +~9 MB na sala: texturas dos bakes 256 com mips
  (+4,7 MB medidos em texturas) + buffers do glow. Zip do
  projeto: 21,20 → **21,62 MB** (teto 25 MB ✓).
- SSAO testado em sonda isolada e descartado: sem oclusão de
  contato mensurável no Compatibility. FPS da VM não
  representa o notebook; medição lá continua pendente.
- Avaliador (2026-12-27, pós-correções H2/H5): bakes com
  compressão VRAM + mips — sala 168 draw / 111.910 primitivas /
  VRAM **61,1 MB** (era 63,6), cozinha 275–276 / 112.616 /
  61,5, menu ~280 / 82,6k / 43,8. Sala Baixa (`--qualidade=baixa`,
  efeitos desligados de verdade): 129 draw / FPS VM 4,96 /
  VRAM 48,7 MB.

## Depois da Fase I (VM, 2026-12-27, 1280×720)

| Cena | Draw calls | Primitivas/frame |
|---|---|---|
| sala | 168 → **189** | 111,9k → 116,3k |
| cozinha | 276 → **297** | 112,6k → 125,9k |
| menu | 279 → **médio 187 / máx 302** | 82,1k → 42,5k |
| exterior (área comum) | **94** | 33,6k |

- Exterior sozinho (check da fase): 10.115 tris, 28 draw na
  pior moldura, 7 materiais, 386 janelas MultiMesh, 12
  partículas (total com interior 56/60), 1 luz com sombra.
- Menu médio cai porque a 1ª vista virou o exterior do
  condomínio e, longe da porta, o interior atrás da fachada
  não desenha (casca do térreo segura a leitura); o máx 302 é
  a vista interna da rotação durante a medição.
- Sala/cozinha sobem ~21 draw com o diorama visível pela
  janela/porta; primitivas da cozinha incluem o passe de
  sombra da camada perto. Pior cômodo 297 < teto 350.
- Zip 21,62 → **21,87 MB** (teto 25 ✓). FPS da VM não
  representa o notebook; medição lá continua pendente.
- Avaliador (2026-12-27, pós-correções I): reproduziu sala
  189 draw / 116,5k primitivas, cozinha 297 / 126,2k, menu
  médio 191 / máx 302, exterior 94 / 33,6k. A/B
  `--exterior-off`: sala 169 / 111,9k / VRAM 63,1 MB —
  o exterior custava +9,9 MB de VRAM (atlas de fonte por
  placa Label3D); com fonte única, sala **190 draw /
  116,6k / VRAM 64,4 MB** (texturas 34,0 MB). Exterior:
  10.149 tris, 31 draw na pior moldura incluindo passe de
  sombra, 7 materiais contando a partícula. Primitivas da
  cozinha acima de 120k = ressalva (inclui sombra; draw
  dentro do teto), não corte — notebook decide.
