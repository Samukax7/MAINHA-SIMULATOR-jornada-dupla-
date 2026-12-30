# MAINHA SIMULATOR

Uma rotina adorável. Uma responsabilidade interminável.

Jogo em **Godot 4.8** (Compatibility, leve): mãe freelancer de T.I.,
filho de 5 anos, gato e um condomínio inteiro puxando o dia dela pra
lados diferentes. Dia jogável de 45 minutos reais, cozinhar, trabalho
agrupando cores, visitas, mercado de táxi, save pelo celular.

## Abrir e jogar
- Godot 4.8: Import > `project.godot` desta pasta > F5.
- Controles e sistemas: ver o restante deste README e `ABRIR.txt`.
- Navegador instalável no Android (PWA): ver `docs/WEB_PWA.md`.

> **Estado do repositório (2026-12-27):** fonte de texto completa
> (scripts, cenas, presets). Os assets binários de `assets/`
> (GLB/PNG/JPG/áudio, ~19 MB) ainda precisam ser enviados — o
> conector da Muse só sobe arquivos de texto. Envio: arrastar a
> pasta `assets/` do zip do projeto pra página do repositório no
> GitHub (Add file > Upload files) ou `git push` de uma cópia local.

---

# MAINHA SIMULATOR — casa mobiliada, mãe jogável e filho NPC

Tour pelo apartamento de 60 m² modelado no Blender, com a **mãe**
(modelo anime novo do Lukas, rig Mixamo) como personagem jogável em **primeira e
terceira pessoa** (tecla **V** alterna),
montado na **Godot 4.8** (renderer Compatibility, leve para notebook
fraco). Você começa **do lado de fora**, abre a porta de entrada e
encontra a casa **mobiliada** (16 peças colocadas: sofá, mesa de
centro, rack com TV, planta, estante, mesa de jantar (vazia: a
louça vem do armário) com 2 cadeiras, geladeira no final do L, micro-ondas na bancada, cama de
casal, mesas de cabeceira e o **segundo quarto como escritório** —
escrivaninha com PC, cadeira e planta), com o **filho rondando a
sala/cozinha** como NPC de presença e o gato preto passeando. A
casa inteira é interativa: banheiro, guarda-roupa com troca de
roupa da mãe, escritório, TV e objetos da mesa de centro, além da
cozinha. Só a mãe é jogável; a lógica do dia (Fase D) e o save
pelo celular (Fase E) já rodam — o jogo de 3 dias da Bíblia está
pronto para o protocolo do Lukas (ver Fase E abaixo). As outras 9 peças continuam no
**papel de inventário** (prancheta na parede oeste, entre a sala e
a estante, ou tecla **I**), e toda peça colocada continua podendo
ser pega/movida (**E**) e devolvida (**F**) — só no **modo
inventário** (Fase B1, abaixo); fora dele, E só usa a casa.

**Voltar à casa vazia:** no modo inventário, devolva as peças com
**F** (ou carregue um
layout vazio salvo com F6/F9), ou mude `NASCER_MOBILIADA` para
`false` no topo do `main.gd` para a casa nascer vazia de novo.

> Histórico: uma versão antiga duplicava tudo (os GLBs "fixos"
> ainda continham sofá, poltrona, TV e camas junto das peças
> separadas). Os fixos foram reexportados só com estrutura,
> cozinha/banheiro fixos e guarda-roupas
> (`~/workspace/godot/scripts/exportar_casa_vazia_glb.py`); a
> mobília nasce colocada pelo layout, não pelos GLBs fixos.


## Correções do playtest de 2026-12-27 (5 bugs do Lukas)

Portadas do projeto principal para esta integração Lista 2
(Fases A–J) sem regredir exterior/condomínio, cutscene,
mercado/pedidos das filhas, leveza ou qualidade:

- **Lavar a louça do armário:** louça da rotina na pia (prato,
  copo, talher — suja, servida ou limpa — e panela suja) conta
  pra lavar; antes só prato com estado "sujo" contava e o **T**
  na pia virava "beber água", além de o filho por perto
  sequestrar o T pro colo (demanda urgente dele, degrau ≥ 2,
  continua na frente). Lavada, a louça sai pro escorredor da
  bancada em estado "limpo": pega e guarda no armário alto
  mirando a origem com a porta aberta.
- **Mesa nasce vazia:** os utensílios que já nasciam postos na
  mesa (e a panela no fogão) saíram, incluindo a louça/fruteira
  assadas na malha do GLB da mesa (madeira e caminho ficam);
  pegar/guardar é com a louça do armário da rotina.
- **Vaso e chuveiro sem som** (o Lukas adiciona os dele depois):
  flag `SOM_VASO_E_CHUVEIRO` em `audio.gd`, clique genérico do
  chuveiro/tampa silenciado, interações intactas.
- **Visita não atravessa o sofá:** ela continua nascendo na
  portaria e vindo pelo grafo do condomínio, mas os nós
  `porta_dentro`/`hall`/`ronda_4` saíram de dentro do sofá e
  todo trecho executado (grafo ou direto: entrada, conversa,
  ronda, sentar — cadeira de jantar por trás —, levantar e
  sair) contorna o retângulo real do sofá e da mesa de centro
  (`planejar_rota()`, margem 0,22 m).
- **Câmera em 3ª pessoa perto, sobre o ombro** (1,45 m, pivô
  1,50 m, elevação 0,16 m, lateral 0,32 m, FOV 78 só em 3ª;
  era 2,35 m e atrapalhava a locomoção; encostada na parede o
  modelo some até afastar). 1ª pessoa e o toggle **V** intactos.

Regressão: `TESTE_BUGFIX_2026_12_27` no fim da suíte
`--teste-interacao` (depois da Fase J); fotos
`--screenshot=mesa_vazia` e `--screenshot=visita_contorna_sofa`.

## Como abrir

1. Descompacte o zip.
2. Na Godot 4.8: **Importar** → selecione a pasta `tour-apartamento`
   (o arquivo `project.godot`).
3. Aperte **Play** (F5). A cena principal é `menu.tscn` (tela de título).

## Tela de título (menu flutuante)

O jogo abre no **menu** (`menu.tscn` + `menu.gd`): letreiro 3D
"MAINHA SIMULATOR" construído no Blender a partir da arte do Lukas
(`assets/letreiro_titulo.glb`, script
`~/workspace/blender/scripts/letreiro_mainha.py`) flutuando com
balanço suave — ornamentos e letras com fases próprias — sobre o
apartamento de verdade ao fundo (a cena do jogo instanciada em
`modo_menu`: sem HUD, mãe sentada no sofá, filho e gato nas
rotinas), com câmeras estáticas por cômodo (sala, cozinha, quarto,
entrada) e crossfade entre elas a cada 5 s. **PLAY** (ou Enter)
começa a campanha nova (dia 1, 05:30 na cama); havendo save,
**CONTINUAR · Dia N** retoma o mais recente (manual ou autosave
da leitura) sem apagar nada; **SAIR** fecha. No jogo,
**Esc** abre a pausa (Continuar / Menu principal / Sair). O
letreiro usa material sem luz e sem sombra, sempre na frente do
fundo, para ler como a arte e não pesar no notebook fraco.

**Abertura leve (polimento 2026-12-26):** a build anterior não
abriu no notebook fraco do Lukas. O menu agora abre só com
letreiro + botões sobre fundo pastel e o apartamento carrega em
segundo plano (`ResourceLoader` threaded), entrando atrás quando
ficar pronto — PLAY funciona antes do fundo chegar. O letreiro
foi decimado de 104 mil para ~37 mil triângulos (leitura
conferida em preview A/B), a suíte de validação não roda mais a
cada F5 (só com `--validar`/`--teste-interacao`) e o zip leva o
cache de arquivos do editor (`.godot/editor/filesystem_cache10`),
que cortou a abertura do editor de 7,1 s para 3,9 s na VM.
Teste do ciclo: `--teste-menu` (menu → PLAY → pausa → menu).

## Controles

- **WASD / setas** — andar · **Mouse** — olhar (clique recaptura)
- **V** — alterna primeira/terceira pessoa (transição suave)
- **Shift** — correr · **Esc** — solta o mouse
- **E** — interagir com o que está na mira: abrir/fechar porta,
  acender/apagar interruptor, abrir o papel de inventário,
  pegar/soltar móvel (**só no modo inventário** — I/Tab/papel;
  fora dele, E em móvel só faz a interação normal dele); **perto
  do sofá/poltrona/cadeira, E senta** (sentada, E ou mover
  levanta); **perto da bancada da cozinha, E prepara bebida**
  (E de novo para); **mirando gaveta/porta de armário, geladeira,
  forno ou micro-ondas, E abre e fecha**; **mirando prato ou
  utensílio da mesa, E pega** e **E coloca** na mesa, na bancada,
  no fogão ou dentro da pia (fantasma verde cabe, vermelho não;
  pratos empilham na cuba; **F** devolve o utensílio pra mesa);
  **no banheiro, E usa o vaso (tampa, senta, descarga), abre o
  espelho deslizante e a gaveta, liga a torneira, abre a porta
  do box, entra e liga o chuveiro no registro; no quarto,
  E abre o guarda-roupa e
  mirando as roupas penduradas troca a roupa da mãe; no
  escritório, E liga PC/luminária; na sala, pega
  livro/xícara/controle/vaso da mesa de centro e **com o controle
  na mão, E mirando a TV liga/desliga** (sem controle, E na TV só
  mostra a dica); perto da cama de
  casal, E deita e o filho vem dormir ao lado**
- **G** — toca o próximo gesto da mãe (teste rápido da biblioteca);
  sentada/no vaso o gesto levanta ela e restaura o estado,
  deitada não toca (E levanta)
- **1** — **evento da campainha**: um NPC aleatório dos 12 aparece
  na porta e o aviso vermelho **ATENDA A PORTA** surge no canto
  superior direito; policial/bombeiro/carteiro conversam na porta
  e vão embora, faz-tudo e visitas comuns entram, conversam,
  fazem ronda, sentam e vão embora (ver seção NPCs)
- **2 / 3 / 0** — testes de som/evento: **telefone
  tocando (a mãe atende com `falar_telefone`)**, coração, desliga
- **4** — teste da exaustão: gira 0 → 0,5 → 0,85 (rosto e marcha
  cansada; ver tabela de ações abaixo)
- **I** (ou Tab) — abre a lista do inventário de qualquer lugar e
  ativa o **modo inventário** (arrumar a casa); fechar a lista
  (Esc/I) mantém o modo para mirar e pegar móvel colocado, e
  **I com a lista fechada desliga o modo**
- **F** — no modo inventário, devolve a peça mirada/carregada ao
  inventário (utensílio/objeto na mão: F devolve pra origem sempre)
- **L** — acende/apaga a luz do cômodo onde você está
- **H** — mostra/esconde a caixa de ajuda inicial (ela some sozinha
  depois da primeira interação; **H** traz de volta quando quiser)
- **R / Q** — gira a peça posicionando/carregada (passos de 15°)
- **F6 / F9** — salva / carrega só o **layout** (peças, portas e
  luzes); a campanha inteira é o save do celular (abaixo)
- **C** — abre/guarda o **celular** (hora, necessidades,
  objetivos, saldo e o **save da campanha**: botões ou
  **7 salvar · 8 carregar · 9 apagar** com o celular aberto;
  abrir solta o mouse p/ clicar, C/Esc guarda e recaptura)
- **T** — ação contextual da lógica do dia (prompt verde embaixo):
  colo, atender o filho, lavar pratos, resolver dívida, gato,
  beber água, atender telefone
- **Y** — chama o filho (ele vem atrás, manhoso) · **B** — dá um
  objeto ao filho perto dele
- **F8** — **[dev]** avança 1 hora de jogo; **1** campainha,
  **2** telefone, **3/0** coração, **4** exaustão também são
  [dev]: só funcionam em build debug, suíte ou `--dev`, nunca
  na pausa/leitura, e estão documentados na ajuda em jogo (H,
  que inclui T/Y/B/C)
- **Sem pulo, de propósito:** pé-direito de 2,7 m.

## Animações da mãe

Biblioteca completa no `assets/mae.glb`, **33 animações** (Mixamo,
rig de 41 ossos, raiz horizontal centrada na importação — o
bartending vinha com o quadril ~0,39 m atrás da origem — mais as
três de deitar geradas por código sobre o rig, sem FBX):

- **Loop:** `idle` (8,3 s), `walk` (0,97 s), `correr` (0,67 s, o
  Running do Lukas, rig dela; ciclo natural ~2,76 m/s medido pelo
  pé, colado nos 2,9 m/s do Shift — mistura idle→walk→correr por
  velocidade), `sentar` (9,5 s, pernas cruzadas),
  `preparar_bebida` (13,5 s, o bartending), `mudar_peso` (9,3 s,
  balanço de peso parado), `idle_visita` (16,6 s) e
  `idle_visita_masculino` (8,3 s) — idles de personagens NPC novos,
  retargetados (ver "Reaproveitar animações"), prontos pra uma
  visita futura; `deitar` (4,0 s, deitada de costas respirando,
  cabeça no travesseiro virada pro lado leste, mão na barriga)
- **Transições one-shot:** `sentar_transicao` (2,2 s, o Stand_To_Sit
  do filho via retarget): `tocar_animacao("sentar")` toca a
  transição de pé→sentado antes e depois fica no loop.
  `deitar_transicao`/`levantar_transicao` (2,4 s cada, geradas em
  `~/workspace/blender/scripts/mae_deitar.py`): de pé ao lado leste
  da cama → senta na borda → gira/reclina → deitada, e o inverso.
  `tocar_animacao("deitar")` encadeia transição → loop respirando
- **Gestos one-shot** (Gestures Pack, 0,9–3,2 s): `reconhecer`,
  `brava`, `irritada`, `confiante`, `dispensar`, `feliz`,
  `concordar_forte`, `concordar`, `concordar_devagar`,
  `desviar_olhar`, `suspiro_alivio`, `ironica`, `negar`,
  `pensativa`. O 16º arquivo do pacote era só a pose base
  (2 quadros), ficou de fora.

API no `player.gd` (ação entra/sai com mistura suave sobre o
idle/walk; tentar mover encerra a ação):

```gdscript
jogador.tocar_animacao("sentar")        # loop até parar/mover
jogador.tocar_animacao("negar")         # gesto: toca e volta
jogador.parar_animacao()
jogador.animacao_atual()                # StringName ("" = nenhuma)
jogador.lista_animacoes()               # as 33
# sinais: jogador.animacao_terminada(nome) (fim natural ou parar)
#         jogador.animacao_cancelada(nome) (parou por mover/E ou
#         foi substituída por outra ação em tocar_animacao — quem
#         agendou a ação limpa o estado aqui, ex. sentar -> gesto)
```

No jogo: **E perto de sofá/poltrona/cadeira senta** na borda do
assento (cápsula desligada enquanto sentada; E/mover levanta e
volta pra onde estava), **E perto da bancada** coloca a mãe
preparando bebida em frente à perna leste do L e **E perto da cama
de casal deita**: ela senta na borda leste, gira e deita de costas
com o cobertor drapeado (`assets/cobertor_cama.glb`, filho do nó da
cama, desliza do pé até a cintura) por cima das pernas, rosto
cansada → exausta (olho fechado, sem piscar por cima). **E ou
tentar mover levanta** e devolve ela de pé ao lado leste da cama,
rosto neutro. Em 1ª pessoa deitada a câmera fica na cabeça no
travesseiro olhando pro teto (modelo visível); em 3ª enquadra a
cama do lado oeste e o mouse orbita sem girar o corpo. **G** gira
pelos gestos; sentada (sofá, cadeira do PC trabalhando, vaso) o
gesto substitui o sentar e o cancelamento restaura posição,
cápsula e estado (trabalho do PC encerra), e deitada o G não toca
— levantar tem transição própria e o E é a saída limpa.
Limites: sentar é na borda (a pose é de pernas
cruzadas, não afunda na almofada), preparar não tem
copo/coqueteleira na mão (o FBX não traz props), gesto desloca o
quadril até ~6 cm em relação ao idle na transição, deitar só na
cama de casal (a de solteiro não) e a entrada/saída da cama é
sempre pelo lado leste, com um corte seco de posição ao começar
(igual ao sentar).

### Ações novas do polimento (2026-12-26)

FBXs enviados pelo Lukas (rig/mesh da mãe), aparados nas caudas
paradas, gestos longos acelerados, raiz centrada/detrendada
(`~/workspace/blender/scripts/acoes_polimento_mainha.py`).
Duplicados: **Talking__1 venceu Talking** (gesticula com os dois
braços, pernas neutras; o outro segura uma mão na cintura) e
**Running_Tired venceu o __1** (são a mesma animação; o arquivo
inteiro não é ciclo — ela corre cansada, para e fica curvada —
então `andar_cansada` é só o ciclo inicial de 0,83 s, velocidade
natural ~1,22 m/s).

| Ação | Gatilho no jogo | API p/ a lógica |
| --- | --- | --- |
| `pegar_objetos` (2,9 s) | pegar utensílio da cozinha, objeto da sala ou móvel leve (pesado não agacha) | sinais `utensilio_pego`/`objeto_pego` já ligados |
| `nao_filho` (3,0 s) | filho faz birra na ronda (mãe livre: não deitada/sentada/preparando/telefone/roupa) | `filho.fazer_bagunca(motivo)` emite `baguncou`; `main.filho_baguncou` |
| `conversa` (7,5 s, loop) | — (diálogo ainda não existe) | `Conversa.tocar/parar/esta_conversando(personagem)` em `conversa.gd`: mãe, filho e os 12 NPCs |
| `falar_telefone` (8,0 s, loop) | tecla **2**: toca e ela atende por ~8 s (sentada levanta; deitada/bocejando/pensando na roupa não atende) | `main.telefone_tocando(duracao)` + sinal `telefone_tocou` |
| `andar_cansada` (0,83 s, loop) | exaustão ≥ 0,35 troca walk/correr pelo ciclo cansado (tecla **4** testa; ir dormir sobe p/ 0,55, levantar zera) | `jogador.set_exaustao(0..1)` / `esta_cansada()` / sinal `exaustao_mudou` |
| `pensando` (3,3 s) | trocar de roupa no guarda-roupa: ela pensa, escolhe e a roupa troca no meio; mover cancela e não troca | `casa.trocando_roupa()`; troca instantânea p/ testes com `alternar(id, true)` |
| `bocejo` (4,8 s) | **E** perto da cama: boceja e só então deita; mover cancela e ela não deita | `_ir_dormir()` no `main.gd` |

Mover encerra qualquer gesto (como os outros). Limites honestos:
telefone/bocejo/pensando têm prioridade sobre pegar/"não" (evento
que chega com ela ocupada passa, sem fila); conversa ainda não
tem diálogo nem virar um para o outro; exaustão ainda não tem
lógica completa (só os gatilhos simples acima).

## Reaproveitar animações Mixamo em outro personagem

Sim, dá — provado em 2026-12-26 com os arquivos do Lukas (folha
comparativa em `~/workspace/your_files/retarget-mixamo-prova.png`,
receita em `~/workspace/blender/lib/retarget_mixamo.py`, importação
em `~/workspace/blender/scripts/animacoes_completar_retarget.py`):

- **Os nomes de osso são os mesmos** (`mixamorig:*`) em todo rig
  Mixamo, então a ação cola em outro personagem sem erro. Osso que
  falta no destino (NPC feminino tem 65 ossos com dedos completos,
  mãe 41, filho 33 sem polegar) é simplesmente ignorado.
- **Cópia direta só presta se a pose de descanso for a mesma.**
  Mãe e filho são T-pose: gesto dela no filho e Stand_To_Sit dele
  nela funcionam quase direto (só o quadril desce na escala de
  quem gravou — sentado de adulto vira cadeira alta, de criança
  vira cadeira baixa). Os NPC novos são **A-pose** (braço ~57°
  abaixo da horizontal): colando o idle deles na mãe, o braço fica
  levantado na diferença entre as poses de descanso, porque a
  rotação da ação é relativa à pose de descanso de quem gravou.
- **O conserto é retarget**: assar a ação de novo mirando a
  orientação absoluta de cada osso no espaço do esqueleto, com a
  hierarquia/comprimentos do destino e o deslocamento do quadril
  escalado pela razão das alturas do quadril. É assim que entraram
  `idle_visita`, `idle_visita_masculino`, `sentar_transicao` da mãe
  e `correr`/`gesto_feliz` do filho.
- **Limites:** proporção diferente muda o contato — pé pode flutuar
  ou afundar um pouco, mão não alcança o mesmo ponto do corpo.
  Pra idle, gesto, sentar e corrida estilizada sobra; contato
  preciso (mão no copo, pé no degrau) pede ajuste fino depois.
- Armadilhas do Blender 4.5: trocar `animation_data.action` sem
  trocar o `action_slot` congela a pose; objeto com `hide_viewport`
  sai do depsgraph e a pose de origem congela no bake; recriar uma
  action apaga a referência da trilha NLA antiga (strip sem action
  exporta pose de descanso no GLB — conferir as chaves no GLB).

## A mãe como player (primeira e terceira pessoa)

A personagem é o modelo anime novo que o Lukas refez (rig Mixamo de
41 bones, rabo lateral loiro, suéter mostarda, meias 3/4 marrom-escuras,
1,60 m), em `assets/mae.glb` (6.876 triângulos, 26 animações dele
embutidas — ver "Animações da mãe" abaixo). O modelo
veio sem textura: o corpo foi pintado por cor de vértice a partir da
imagem de referência dele (costas inferidas) e o **rosto é textura**,
não peça — o modelo já veio de rosto liso, sem olhos modelados, e a
surface `Rosto_Textura` carrega um atlas modular de 10 expressões no
estilo da referência (olho verde grande, blush; manifesto em
`assets/mae-rosto-atlas.json`). A mãe chibi antiga ficou de backup
fora do projeto em `~/workspace/your_files/mae-chibi-backup.glb`
(e a de rosto em peças em `mae-pecas-rosto-backup.glb`). Cápsula de
colisão de 0,22 m de raio × 1,60 m, mesma pegada de antes — rotas e
portas não mudaram.

- **Primeira pessoa:** câmera sobre a cabeça, a **1,45 m** (altura
  dos olhos), e o modelo fica **oculto** para a cabeça não tampar a
  mira. Olhar para baixo não mostra o corpo.
- **Terceira pessoa:** câmera um pouco acima (pivô a 1,58 m + 0,32 m)
  e **2,35 m atrás**, num `SpringArm3D` com colisão nas camadas
  mundo+interativo: encostando numa parede, a câmera aproxima em vez
  de atravessar. A personagem gira suavemente para a direção do
  movimento; parada, mantém a última direção.
- **Mira e interação** continuam do centro da tela nas duas visões;
  o alcance é medido a partir da personagem, então em terceira
  pessoa não dá para interagir de mais longe.
- **Animações idle/walk do modelo novo** (idle de 8,3 s; walk com
  ciclo de 0,97 s, já **in-place** no FBX do Lukas — quem move é o
  `CharacterBody3D`), misturadas numa `AnimationTree` montada pelo
  `player.gd` dentro do `Modelo`: parado é idle, andando é walk, e
  a mistura segue a velocidade real. O ciclo anda naturalmente a
  ~1,1 m/s (medido pelo pé na fase de apoio): velocidades do jogador
  **1,6 m/s andando e 2,9 m/s correndo**, velocidade dos ciclos
  casada com a do movimento (walk `velocidade / 1,1`, correr
  `velocidade / 2,76`), sem patinar; o Shift mistura walk→correr
  em vez de só acelerar o walk. Carregando peça pesada, anda
  mais devagar e o passo acompanha.

### Expressão facial da mãe (atlas em textura + piscar)

Componente em `expressao_facial.gd`, nó `Jogador/Expressao` na cena:
acha a surface `Rosto_Textura`, **duplica o material por instância**
(a troca de UV não vaza para outra cópia do GLB) e troca a expressão
deslizando `uv1_offset.x` de 0,1 em 0,1 (o UV já vem assado na
primeira célula do atlas, então `uv1_scale` fica `(1,1,1)`). Troca
seca, sem osso de rosto. **10 expressões:** `neutra`, `cansada`,
`exausta`, `preocupada`, `triste`, `brava_contida`, `aliviada`,
`surpresa`, `piscando`, `feliz` (enum `Expressao` e mapa de colunas
no script; ordem = manifesto `assets/mae-rosto-atlas.json`).

**API para o loop do MVP** (delegada no `player.gd`):

```gdscript
jogador.set_expressao("cansada")            # pelo nome
jogador.set_expressao_por_exaustao(0.8)     # 0..1 -> neutra/cansada/exausta
jogador.expressao_atual()                   # StringName atual
# direto no componente:
$Jogador/Expressao.set_expressao_por_indice(2)   # enum Expressao
$Jogador/Expressao.definir_piscar_ativo(false)   # desliga o piscar
$Jogador/Expressao.piscar_agora()                # pisca uma vez
# sinal: Expressao.expressao_mudou(nome)
```

**Piscar automático:** a cada 2,4–5,5 s (aleatório), olho fechado
por 0,12 s e volta para a expressão atual. Não pisca sobre
`piscando` nem sobre `exausta` (olho já quase fechado). Limite
conhecido: a célula `piscando` tem boca/sobrancelha neutras, então
piscar sobre outra expressão troca o rosto inteiro por 0,12 s — se
incomodar, o caminho é gerar célula de piscar por expressão no
atlas. De perfil o olho pintado aparece desenhado na borda, sem
paralaxe (preço da textura). Fotos de prova:
`-- --screenshot=mae_rosto_neutra|mae_rosto_cansada|mae_rosto_exausta|mae_rosto_piscando|mae_rosto_feliz`.

## O filho como NPC (presença, sem lógica de jogo ainda)

O filho é o modelo anime novo do Lukas (1,20 m, suéter mostarda de
gola alta combinando com a mãe, bermuda marrom, meias 3/4 e sapatos
marrons, cabelo loiro claro curto, rig Mixamo de 33 bones, 12.024
triângulos), importado dos FBX dele por
`~/workspace/blender/scripts/filho_anime_importar.py`: corpo pintado
por cor de vértice a partir da referência (costas inferidas, a
referência é só frente) e rosto em textura. Biblioteca própria de
**10 animações**: `idle`, `walk`, `andar_preguicoso`, `pular`
(one-shot), `bravo`, `sentar_chao`, `sentar_cadeira`,
`sentar_transicao` (Stand_To_Sit dele, one-shot; encadeia antes
do `sentar_cadeira`), `correr` e `gesto_feliz` (da mãe, via
retarget; correr natural ~1,7 m/s na escala dele, acima do
seguir da ronda, fica pra API/cena futura). Raiz horizontal
normalizada; o andar preguiçoso viajava no ciclo e virou
in-place. Filho chibi antigo de backup fora do projeto:
`~/workspace/your_files/filho-chibi-backup.glb`. Cápsula própria de
0,17 m × 1,20 m na camada
`jogador`: ele colide com paredes, móveis, portas e com a mãe, e a
mãe colide com ele (não atravessa nem empurra de forma estranha).
Comportamento em `filho_npc.gd`, simples de propósito:

- **4 rotinas em ronda** (pedido do Lukas, 2026-12-26),
  repetindo em ciclo: **R1** ronda comum pelos pontos da sala;
  **R2** vai até a cozinha, fica um pouco e volta; **R3** segue
  a mãe por ~9 s, manhoso, mantendo ~0,85 m (se ela estiver fora
  de casa ou além do corredor, espera no meio da sala olhando pra
  porta); **R4** vai no corredor, para e **olha o gato** com
  expressão surpresa, e o ciclo recomeça. Expressões combinam:
  feliz/neutra andando, manhoso seguindo, surpreso no corredor
  (com pulinho ao olhar o gato). Volta da cozinha **sonolento no
  andar preguiçoso**, senta **em assento alto** na pausa (ponta
  norte do sofá; se movido/ocupado, cadeira de jantar, poltrona
  ou banqueta — com a transição Stand_To_Sit e a origem elevada
  pro bumbum apoiar no tampo e as pernas balançarem; sem assento
  livre, espera em pé, **nunca senta no chão** com essa animação)
  e faz
  **birra** (`bravo` + expressão) se a mãe não aparece pra seguir.
  Waypoints seguros em `PONTOS`/`LIGACOES` (sala, cozinha,
  passagem e corredor), trechos que não atravessam móvel nem
  parede; se travar num móvel movido, pula pra próxima ação.
- **Andar natural:** rumo gira com taxa limitada, corpo acelera
  e freia suave, desacelera chegando no destino e a escala do
  ciclo walk segue a velocidade real do corpo (antes a perna
  marchava rápido com o corpo lento e deslizava — o "andando
  estranho").
- **Vigia anti-sumiço:** se ele sair da sala/cozinha/corredor,
  cair, subir num móvel ou ficar querendo andar sem sair do
  lugar (preso atrás de móvel movido), ele replana uma vez e,
  travando de novo, teleporta de volta pro canto dele na sala e
  recomeça a ronda. Parado de propósito, olhando o gato ou
  seguindo a mãe de perto não conta como travado.
- **Limites desta build:** ele não abre portas nem entra nos
  quartos sozinho (sala, cozinha e corredor), não tem fala,
  necessidade nem interação — é presença para o MVP construir em
  cima.

### Expressão facial do filho (atlas em textura + piscar)

Mesmo tratamento da mãe: o modelo novo já veio com o rosto liso
(sem olhos modelados), então o rosto é textura desde o início —
atlas modular de criança no estilo da referência (olho verde
grande, blush) na surface `Rosto_Textura` do `assets/filho.glb`
(manifesto `assets/filho-rosto-atlas.json`, gerado por
`~/workspace/blender/scripts/filho_anime_rosto_atlas.py`).

Componente é o mesmo `expressao_facial.gd` (nó `Filho/Expressao`),
com `mapa_colunas`/`sem_piscar` próprios exportados na cena e
material duplicado por instância (não vaza para a mãe).
**10 expressões de criança:** `neutra`, `feliz`, `rindo`,
`chorando` (com lágrima), `manhoso` (pedindo), `sonolento`,
`surpreso`, `bravo` (birra), `aliviado`, `piscando`.

**API para o loop do MVP** (delegada no `filho_npc.gd`):

```gdscript
filho.set_expressao("manhoso")   # pelo nome
filho.expressao_atual()          # StringName atual
filho.tocar_animacao("pular")    # one-shot; loop: bravo/sentar_*
filho.parar_animacao()
filho.animacao_atual() / filho.lista_animacoes()
# sinal: filho.animacao_terminada(nome)
# direto no componente:
$Filho/Expressao.definir_piscar_ativo(false)
$Filho/Expressao.piscar_agora()
# sinal: Expressao.expressao_mudou(nome)
```

**Piscar automático:** a cada 2,4–5,5 s, olho fechado por
0,12 s e volta para a expressão atual. Não pisca sobre
`piscando`, `rindo` nem `sonolento`. Mesmos limites da mãe:
piscar troca o rosto inteiro por 0,12 s e de perfil o olho
pintado aparece na borda, sem paralaxe. Fotos de prova:
`-- --screenshot=filho_rosto_manhoso|filho_rosto_chorando|filho_rosto_rindo|filho_rosto_piscando|filho_sentado|filho_pulando|filho_bravo|mae_e_filho_sala|rotinas_sala|gato_bancada|gato_sentado|gato_pulando|gato_deitado|quarto_passagem|mae_deitada|mae_levantando`.

## O papel de inventário

Na parede oeste, entre a sala e a estante, há uma **prancheta sobre
um caixote** com o rótulo "📋 Inventário" (ela saiu da entrada: no
layout mobiliado o caixote antigo ficava dentro do sofá e bloqueava
a passagem). A caixa do inventário **não aparece sozinha no
início**: ela só abre ao mirar na prancheta e apertar **E**, ou com a
tecla **I** em qualquer lugar. Depois desse primeiro uso pelo papel, a
**prancheta/caixote some** (você pegou o papel) e o inventário continua
acessível pelo **I**. A lista tem as 25 peças com nome, se é pesada e
quantas restam no inventário (as 14 colocadas mostram 0; devolver
com **F** libera a peça de novo). Clique numa peça e ela vira
um **fantasma** que acompanha a mira no chão:

- **Verde** = cabe ali · **vermelho** = não cabe (parede, outro móvel,
  área de giro de porta ou a prancheta)
- **R/Q** gira · **clique ou E** coloca · **Esc** cancela e volta à lista

Peça colocada continua interativa **no modo inventário**: feche a
lista, mire e aperte **E** para pegar, carregar (pesada anda mais
devagar), girar e soltar em outro lugar, ou **F** para devolver ao
inventário e liberar a peça na lista. Fora do modo, o prompt do
móvel mostra a dica do I e E só faz a interação normal (sentar,
deitar, abrir geladeira/micro-ondas mirando a porta; mover
geladeira/micro-ondas é mirar o corpo com o modo ativo).

**As 25 peças:** sofá, poltrona, mesa de centro (com objetos), mesa de
jantar (posta), 4 cadeiras de jantar, 3 banquetas da ilha, 2 plantas,
luminária de chão, estante de livros, **geladeira** (pesada),
**micro-ondas**, rack com TV, cama de casal, 2 mesas de cabeceira
(com abajur), cama de solteiro, escrivaninha, cadeira do escritório
e plantinha.

A bancada da cozinha é um **L encostado nas paredes** (trecho norte +
perna leste junto à divisória, tampo contínuo) e a **geladeira fica no
final do L**, na ponta sul da perna leste, de frente para oeste: ao
posicionar o fantasma dela perto dali, ele encaixa certinho no lugar.
As banquetas ficam ao longo da perna do L.

O **micro-ondas é peça de apoio**: o fantasma mira no tampo e ele
assenta sobre a bancada da cozinha (inclusive a perna do L), a
bancada do banheiro ou
mesas/escrivaninha/rack já colocados — e também pode ficar no chão.
Se não couber inteiro no tampo, o fantasma fica vermelho (não flutua
metade fora).

**Fixos da casa** (não saem do lugar): bancada em L/armários da
cozinha, banheiro, guarda-roupas, painel ripado, cortinas e
pendentes. Mirar neles mostra o aviso. (A antiga ilha solta virou a
perna leste do L encostada na parede, com a geladeira no final;
antes ela atravessava o vão da geladeira e o micro-ondas flutuava
sobre a bancada — os dois viraram peças do inventário.)

## Portas e luzes

- **Portas:** entrada, banheiro, quarto principal e quarto 2 abrem e
  fecham mirando + **E**, com giro suave e colisão acompanhando a folha.
  Todas começam fechadas; você começa na calçada, de frente para a
  porta de entrada. Se você estiver no caminho que a folha vai varrer,
  ela não gira e avisa para afastar — ninguém fica preso nem é
  empurrado para dentro da parede.
  > Revisão das portas (2026-12-25): as folhas internas tinham sido
  > exportadas giradas (diagonais atravessando a parede, diferentes da
  > colisão); a maçaneta da entrada estava perto da dobradiça e só do
  > lado de dentro; e a porta do quarto 2 abria contra o guarda-roupa
  > fixo. Corrigido com `~/workspace/godot/scripts/corrigir_portas_glb.py`:
  > folhas fechadas no vão, maçanetas dos dois lados a ~1,02 m,
  > dobradiça do quarto 2 no lado leste, batentes ao redor dos vãos e
  > áreas de giro reais (mobília não bloqueia a folha).
  > Passagem do quarto principal (2026-12-26, print do Lukas): a
  > folha aberta apontava para dentro do quarto e bloqueava a
  > lateral oeste, o vão no pé da cama era 0,45 m para uma cápsula
  > de 0,44 m e a mesa de cabeceira leste ficava a 0,23 m do
  > guarda-roupa. Corrigido: dobradiça no batente norte com a folha
  > encostando na parede oeste (interruptor foi para o lado sul, da
  > fechadura), cama de casal no padrão 1,44 × 1,86 m encostada na
  > parede norte (vão no pé: 0,76 m; lateral leste: 0,93 m) e mesas
  > de cabeceira encostadas ao norte. `TESTE_QUARTO_CIRCULACAO`
  > dirige a mãe com colisão real do corredor até a mesa leste.
- **Interruptores:** um por cômodo (sala, cozinha, corredor, banheiro,
  quarto principal, quarto 2), centro a **1,15 m**, encostados na
  parede a ~0,15 m do batente, do lado da fechadura e fora do giro
  das folhas, com tecla que acende quando a luz está ligada. Mirar +
  **E** alterna; **L** alterna a luz do cômodo atual. A casa começa
  com as luzes acesas e o sol entrando pelas janelas.
  > Revisão dos interruptores (2026-12-25): o do quarto 2 estava
  > dentro do vão da porta, flutuando; o do corredor estava no vão da
  > abertura; o da cozinha ficava longe da circulação; todos estavam
  > a 1,25 m; e interruptores decorativos do modelo duplicavam os
  > funcionais (um flutuava no vão do corredor). Corrigido: funcionais
  > reposicionados (cozinha e corredor costas com costas na divisória
  > junto à abertura; quarto 2 do lado da fechadura) e decorativos
  > removidos da exportação. (2026-12-26: com a remoção do
  > guarda-roupa do escritório, o interruptor dele voltou para
  > dentro do escritório.)
- **Banheiro alinhado** às referências de banheiro compacto: bancada
  linear de 0,90 × 0,50 m com tampo a **0,88 m**, cuba e espelho
  centrados nela (espelho com centro a 1,50 m), vaso com eixo a
  **0,40 m** da parede leste e caixa encostada na parede sul, box de
  vidro de ~0,92 × 0,92 m com molduras, chuveiro saindo da parede do
  box a 2,12 m, registro a 1,10 m e porta-toalha a 1,20 m na parede
  leste, fora do giro da porta. Antes a bancada atravessava o vaso,
  o tampo/cuba estavam altos demais e as toalhas flutuavam na parede
  da porta.

O **gato do Lukas** (`gato_npc.gd`, `assets/gato.glb`) também faz
**4 rotinas em ronda**: **R1** senta na sala, senta no corredor e
deita na sala; **R2** sobe na mesa de jantar, sobe no sofá, sobe
nas bancadas da cozinha e desce (pulos com arco + animação, pouso
sentado no topo; os topos acompanham a peça se você mover
sofá/mesa, e a parada é pulada se a peça estiver no inventário);
**R3** segue a criança; **R4** segue a mãe. Anda por um grafo de
pontos seguros da casa inteira: atravessa porta aberta, com porta
fechada espera sentado ou escolhe outro ponto — nunca atravessa
parede/porta. O modelo é o `black_cat_3d_model__1.glb` que o Lukas
mandou (preto, olho verde, textura original reduzida a 512 px) —
ele **não tinha esqueleto** (nem o `gato.obj`, mesmo modelo sem
textura), então o rig foi feito por código em
`~/workspace/blender/scripts/gato_rig.py`: esqueleto quadrúpede de
26 ossos (coluna/pescoço/cabeça/orelhas, 4 patas articuladas,
cauda de 6 ossos), pesos por distância e animações
`idle`/`andar`/`sentar`/`pular`/`deitar`, com API
`tocar_animacao(nome)` espelhando mãe/filho. Forma preservada,
escala real (0,32 m na ponta da orelha). O gato preto antigo de
peças ficou de backup em `~/workspace/your_files/gato-preto-antigo-backup.glb`.
Cada cômodo mostra uma legenda ao se aproximar.

## Cozinha interativa (assets antigos do Lukas, 2026-12-26)

Os arquivos antigos do Lukas (cozinha isométrica e móveis GLB com
cores) viraram biblioteca leve articulada em
`assets/cozinha_interativa/` (medidas em `biblioteca.json`, script
em `~/workspace/blender/scripts/cozinha_interativa_lukas.py`).
Honestidade de origem: os originais eram cascas únicas fechadas
(sem interior nem peças separadas), então cada peça foi
**reconstruída das proporções e cores dele** (turquesa amostrado
do `AZUL_METAL`, metallic baixado) já oca, com pivô de dobradiça
e interior simples — não é decimate direto da malha dele.

- **13 articulados com colisão própria** (`cozinha_interativa.gd`):
  3 gavetas, portas do armário baixo/alto e do armário da pia,
  porta do forno (dobradiça inferior, grade dentro), freezer +
  geladeira (prateleiras dentro) e micro-ondas (prato giratório).
  E na mira abre/fecha com animação suave e som de selecionar.
  Geladeira e micro-ondas continuam peças do inventário: mover,
  girar e devolver funciona, e as portas acompanham (fecham e
  perdem colisão fora da casa).
- **Pia com cuba escavada de verdade** (fundo a 0,78 m, ralo e
  torneira), não textura: pratos cabem dentro e empilham.
- **10 utensílios com colisão** sobre a mesa (4 pratos, panela,
  tigela, 2 copos, xícara, talheres): E pega, fantasma verde/
  vermelho mostra onde cabe (mesa, bancada norte/leste, fogão,
  cuba da pia), R/Q gira, E ou clique coloca, F devolve pra mesa.
  Utensílio colocado na mesa é filho dela: acompanha mover a mesa.
- A cozinha fixa perdeu as faces das aberturas dos módulos
  (`cozinha_fixa_aberturas.py`) e, no refino de interpenetração
  (2026-12-26, `refino_interpenetacao_assets.py`), também a faixa
  frontal do tampo, o cooktop antigo sobre o fogão novo, a casca
  do armário alto direito e o plano lateral que cortava o armário
  baixo — eram as peças "atravessando uma a outra" na cozinha.
  Portas/gavetas agora recusam abrir através da mãe ou de móvel
  no arco (aviso na tela), e a mesa de jantar desceu 22 cm p/
  sul para as portas dos armários abrirem sem bater nela.
- **Peso medido:** biblioteca inteira (5 módulos + geladeira +
  micro-ondas + 6 utensílios) = **6.700 tris / 498 KB**, contra
  101.910 tris da cozinha isométrica original dele e orçamento
  declarado de 18.000 tris / 700 KB. Cena mobiliada completa:
  ~129 mil tris (cena completa com casa interativa e escritório).
  A mesa de jantar perdeu os pratos decorativos
  fundidos (208 → 96 KB), já que os utensílios viraram objetos.
- API p/ lógica: `_cozinha.alternar(id)`, `esta_aberto(id)`,
  `pegar(id)`, `colocar_em(id, superficie, posicao)`,
  `superficie_utensilio(id)`; sinais `articulado_alternado`,
  `utensilio_pego`, `utensilio_colocado`.

## Casa interativa — refino geral (2026-12-26)

Pedido do Lukas depois da cozinha: interpenetração, banheiro e
sala interativos, guarda-roupa, cores/padrões pra mãe, segundo
quarto escritório, filho dormindo na cama de casal e assentos sem
afundar. Componente novo `casa_interativa.gd` (mesmo molde da
cozinha: registro de interativos/objetos, mira com colisão, E
alterna/pega, fantasma verde/vermelho, API e sinais
`interativo_alternado`/`objeto_pego`/`objeto_colocado`/`bloqueado`).

- **Interpenetração:** auditoria numérica na suíte
  (`TESTE_AUDITORIA_ESPACIAL`): móveis colocados × caixas fixas/
  paredes e × uns aos outros (>2 cm), arcos de abertura de todos
  os articulados (cozinha + casa) livres de móvel, utensílios e
  objetos pousados na altura da superfície. Correções: cascas
  antigas da cozinha fixa removidas (acima); `planta_2` fora do
  layout inicial (atravessava parede oeste, bancada e fogão —
  continua no inventário); rack da TV −3 cm e estante +8 cm
  (entravam na parede); poltrona afastada da estante; utensílios
  da mesa de jantar a 0,79 m (afundavam 1,5–2,8 cm no tampo/
  trilho); mesa de jantar 22 cm p/ sul; porta norte do
  guarda-roupa abre 52° (cama/mesa de cabeceira no arco total).
- **Banheiro acessível como jogador** (correção 2026-12-26, print
  do Lukas: "nem o vaso e nem o chuveiro estao acessiveis"): a
  mira do vaso era só a tampa, inteira dentro da caixa fixa do
  vaso — o raio batia na caixa fixa e o prompt nunca aparecia;
  agora a mira é generosa e sai p/ frente da caixa, e sentada o
  prompt/E de levantar não dependem da mira. O box era fechado
  sem porta, com a mira do chuveiro atrás do vidro e uma caixa
  física invisível no meio do box; agora a folha sul leste é
  **porta de vidro que abre p/ dentro** (`banheiro_porta_box`,
  folha fixa removida do `banheiro.glb` por
  `~/workspace/blender/scripts/banheiro_porta_box.py`), a mira
  do chuveiro fica no registro e ela entra no box. De quebra:
  espelho virou **deslizante** (a folha que girava varria a
  posição natural em frente à pia e recusava abrir), a gaveta
  desliza 0,20 m e o bloqueio de gaveta/porta mede a cápsula
  dela de verdade — tudo provado dirigindo com input real no
  `TESTE_BANHEIRO_ACESSO` (fecha a porta do banheiro, usa o
  vaso, torneira, espelho, gaveta, abre o box, entra, liga e
  desliga o chuveiro, sai e fecha). Armário do espelho abre
  (prateleiras + frascos), gaveta da bancada desliza, torneira
  e chuveiro ligam com água
  translúcida simples (cilindros, sem partícula) e som de água
  gerado em código (ruído filtrado em loop, sem arquivo novo;
  `Audio.agua`). **Vaso completo** (pedido do Lukas): E perto do
  vaso abre a tampa, a mãe senta por ~4 s (contato medido:
  assento a 0,46 m, origem a 0,175 m, sem afundar), levanta, dá
  descarga (água descendo na cuba + som gerado baixo,
  `Audio.descarga`) e a tampa fecha. E de novo ou mover levanta
  na hora, com descarga do mesmo jeito. API:
  `_casa.usando_vaso()` / `fase_vaso()`.
- **Quarto / roupas da mãe:** guarda-roupa fixo virou interativo
  (2 portas, prateleiras com roupa dobrada, cabideiro com 6
  peças). Mirando as roupas penduradas, **E troca a roupa da
  mãe**: mostarda original, roxo liso, **xadrez vermelho**,
  **listrado azul**, **floral rosa**, verde liso — shader em
  `player.gd` que repinta só suéter e meias (zonas medidas na
  malha), sem tocar pele/cabelo/rosto. API:
  `jogador.trocar_roupa(indice)`, `roupa_atual()`.
- **Escritório:** segundo quarto montado com escrivaninha (PC com
  **uma tela só** — a duplicada do GLB saiu —, teclado com
  fileiras e mouse no mousepad), cadeira, planta e prateleira
  com livros; luminária de mesa liga com luz própria. Ligar o
  PC (E) abre menu **Trabalhar / Sair**: Trabalhar ainda não tem
  lógica (estado honesto — ela senta na cadeira, tela com linhas
  de trabalho, E/mover levanta e encerra; API `_casa.trabalhar()`
  / `trabalhando()` / `encerrar_trabalho()`); Sair desliga. A cama de
  solteiro saiu do quarto e fica no inventário. O guarda-roupa
  fixo do canto noroeste foi removido a pedido do Lukas
  (2026-12-26: "como é só um escritório não é necessário") —
  modelo, colisão e texto de interação fora; o interruptor do
  escritório voltou para dentro dele, ao lado da fechadura. O
  guarda-roupa interativo do quarto principal não muda.
- **Filho dorme com a mãe:** 3 animações novas geradas por código
  (`filho_deitar.py`, biblioteca do filho com 13): quando a mãe
  deita na cama de casal, o filho vem pelo grafo de pontos
  (corredor → quarto → lado oeste da cama), deita ao lado dela
  com cobertor próprio e expressão sonolenta; quando ela levanta,
  ele levanta e volta pra ronda. Se a porta do quarto estiver
  fechada, ele espera no corredor com cara de manhoso (não abre
  portas). API: `filho.ir_dormir(centro, yaw)`, `acordar()`,
  `esta_dormindo()`.
- **Sala:** TV liga **só com o controle remoto na mão mirando
  nela** (Fase B2; tela emissiva + luz azul suave + clique) e as peças
  da mesa de centro viraram objetos pegáveis com colisão (livro,
  xícara, controle, vaso), colocáveis na mesa de centro, no rack
  e na mesa de jantar; F devolve pra mesa de centro. A decoração
  fundida saiu do GLB da mesa (208 → 30 KB).
- **Assentos sem afundar:** alturas reais medidas na malha
  (sofá 0,505 m, cadeira de jantar 0,537, poltrona 0,490,
  banqueta 0,748, cadeira de escritório 0,490) e contato do
  bumbum na animação `sentar` medido na malha posada (0,285 m
  acima da origem; filho 0,245 m). A origem da mãe agora sobe
  `tampo − 0,285` acompanhando a transição — antes ficava no
  chão e ela afundava no sofá/cadeiras. `TESTE_ASSENTOS_CONTATO`
  imprime a tabela. Os pés danglam nos assentos altos (a pose
  manda), o bumbum pousa no tampo.
- **Peso:** componente casa = 7.524 tris procedurais; cena
  mobiliada completa 129.490 tris / 521 meshes / 13 luzes
  (10 do cômodo + TV + luminária + sol com sombra).

## NPCs de visita + evento da campainha

Em `assets/npcs/` está o elenco de visitas composto a pedido do
Lukas (2026-12-26): policial, bombeiro, carteiro e
faz-tudo/encanador, masculino e feminino, mais 4 pessoas comuns
para visita aleatória — 12 GLBs com rig Mixamo do Lukas
preservado, `idle_visita` + `walk` (walk dele por sexo:
masculino 1,03 s ~1,40 m/s, feminino 1,0 s ~1,34 m/s, in-place;
o evento casa o ciclo com os 0,95 m/s da ronda via
`speed_scale`, sem patinar) + **`conversa`** (retarget do
Talking__1, API comum em `conversa.gd`) e rosto em textura com 5
expressões (neutra, feliz, preocupada, brava, piscando). Os 6 que
entram na casa (faz-tudo + visitas) têm também **`sentar`**
(retarget do sentar da mãe, pernas cruzadas). Catálogo em
`assets/npcs/elenco.json` e `assets/npcs/README.md`.

**Evento da campainha (`visita_evento.gd`, tecla 1):** um NPC
aleatório aparece na porta de entrada e o aviso vermelho
**ATENDA A PORTA** fica no canto superior direito até a mãe abrir
a porta e chegar perto. Policial, bombeiro e carteiro **não
entram**: conversam com a mãe na porta (animação `conversa` dos
dois) e vão embora. Faz-tudo e visitas comuns **entram**,
conversam com a mãe, fazem uma ronda pela sala/cozinha, sentam
num assento livre (sofá primeiro), levantam e vão embora. Um
evento por vez (apertar de novo não empilha); paciência de 25 s
esperando na porta, senão a visita desiste. Movimento por
waypoints em linha reta, sem pathfinding nem colisão própria:
móvel arrastado para cima da rota pode ser atravessado, e se a
porta fechar com a visita dentro ela espera perto dela (aviso
volta) até abrir. Diálogo ainda sem texto, só a animação. API:
`_visita.tocar_campainha(id_opcional)`, `ativo()`, `estado()`,
sinais `visita_chegou/atendida/saiu` e `campainha_tocou` no main.

**Roupa × cabelo separados:** a malha da mãe tem surfaces
próprias `Roupa` / `Cabelo` / `Pele` / `Rosto_Textura`
(`mae_separar_roupa_cabelo.py`); o shader de troca de roupa entra
só na surface Roupa e ainda guarda pela paleta exata — trocar de
roupa nunca toca cabelo, pele ou rosto.

**Banheiro:** armário do espelho com caixa/moldura de madeira,
gaveta com caixa visível, cone do chuveiro afunilado e
transparente. **Torneira da pia sem som** (Lukas achou o barulho
alto e removeu; ele traz um depois) — só o chuveiro soa, baixo
(-16 dB).

## Fase A — assets e placeholders (2026-12-26)

Ordem aprovada pelo Lukas ("começa pela Fase A") da lista
`mainha-lista-de-tarefas.md`. Tudo em `fase_a_placeholders.gd`
(procedural, sem GLB/textura novo) + manifesto de ids em
`assets/fase_a_placeholders.json`. Placeholder honesto: bloco
colorido com rótulo, não asset final. Nenhuma lógica de jogo
nova — a rotina de cozinhar é a Fase C, a lógica é a D.

- **A1 geladeira cheia:** 20 comidas com ids estáveis
  (`leite`, `ovo`, `legume`, `proteina`, `fruta`, `sobra`,
  congelados, porta com água/molho/manteiga) como filhos da
  geladeira — andam com ela e somem no inventário.
- **A2 armários:** `panela_guardada` + forma/potes/óleo no
  baixo; pratos/copos/xícaras/talheres/tigelas/temperos no
  alto; `talheres_gaveta` desliza com a gaveta. Os utensílios
  da mesa/fogão seguem sendo o conjunto em uso; os guardados
  são a reserva/origem registrada p/ a Fase C (ids próprios,
  sem duplicar).
- **A3 gato:** `pote_racao` (com colisão), `tigela_gato` e
  `tigela_agua_gato` no canto oeste da cozinha, fora da rota
  da mesa. API `definir_tigela_gato(cheia)`.
- **A4 estados da comida:** ~~amostra na bancada norte~~ —
  removida no Ajuste 3 (2026-12-27, era a panela solta
  duplicada das filhas): no jogo normal só existe a
  `panela_guardada`, com conteúdo/vapor da rotina (Fase C).
  Os 4 estados (crua/na panela/pronta/passada) vivem só na
  ferramenta de validação `preparar_foto_estados()`
  (`--screenshot=fase_a_estados`), fora do jogo e do save;
  `comida_amostra` de save antigo é ignorado com aviso.
  Check: `TESTE_AJUSTE3_UMA_PANELA` (+ `--teste-ajuste3`).
- **A5 trabalho:** 6 cartões de demanda coloridos + 3 grupos
  na tela do PC, visíveis só com o PC ligado. Nada paga ainda.
- **A6 balão de fala:** `mostrar_fala(personagem, texto,
  duracao, altura)` reutilizável, vira p/ a câmera e some
  sozinho. Ligar falas à campainha é a D7.
- **A7 celular no HUD:** tecla **C** mostra/esconde a moldura
  no canto inferior direito (relógio 05:30, 9 necessidades com
  barras vazias, objetivos placeholder; sem números vivos).
  Não tapa mira nem prompts e ignora o mouse.

Peso: 44 itens, 188 meshes, ~12,3 mil triângulos de
placeholder; cena em ~141 mil triângulos (teto do teste:
145 mil). Arquivo novo: só o script + o manifesto (~45 KB).
Screenshots: `-- --screenshot=fase_a_geladeira|fase_a_armarios|fase_a_gato|fase_a_estados|fase_a_pc_cartoes|fase_a_balao_celular`.

## Fase B — ajustes no que já tem (2026-12-26)

- **B1 móveis só com inventário ativo:** I/Tab ou o papel abrem a
  lista e ativam o **modo inventário** (📋 no prompt); fechar a
  lista mantém o modo para mirar um móvel colocado e pegar/mover
  (E, mesmo perto do assento/cama), girar (R/Q) e devolver (F);
  I com a lista fechada desliga o modo. Fora dele, E em móvel só
  faz a interação normal (sentar, deitar, abrir a porta da
  geladeira/micro-ondas) e o prompt mostra a dica do I; F em móvel
  mirado também não devolve. Mover geladeira/micro-ondas é mirar
  o corpo (não a porta) com o modo ativo. Utensílios e objetos da
  mesa de centro continuam pegáveis sem o modo (são uso da casa).
- **B2 TV pelo controle:** sem o controle na mão, E na TV não liga
  (prompt/aviso: "pegue o controle remoto"); com o controle na mão
  mirando a TV, E liga/desliga com clique (`select`), sem pousar o
  controle. Soltar em superfície válida (mesa de centro/rack/mesa
  de jantar) e F devolver pra mesa de centro continuam como antes.
  De quebra, duas miras que nunca ganhavam o raio foram corrigidas:
  a da TV (dentro da caixa do rack) saiu para a frente do rack e a
  do controle (dentro da caixa da mesa de centro) ganhou altura
  mínima de mira — sem isso, nem TV nem controle eram miraveis.
- Validação: 3 checks novos `TESTE_FASE_B_*` com tecla de verdade
  (E/I/F), mira e prompt nos dois modos; suíte 113/113. Limite
  honesto: `alternar("sala_tv", true)` instantâneo (foto/teste/
  lógica) continua ligando sem controle — o gate é do E do jogador
  e do `alternar` normal. Abrir a geladeira de frente continua
  recusando com a mãe no arco da folha (regra anterior, aviso
  "afaste-se"); de lado abre normal.

## Fase C — rotina completa de cozinhar (2026-12-27)

Componente novo `cozinha_rotina.gd` adota os placeholders da
Fase A (20 comidas, `panela_guardada`, louça guardada, pote/
tigela do gato) sem duplicar item. A sequência do Lukas roda
inteira, com prompt em cada passo e fantasma verde/vermelho:

1. **C1** abrir a geladeira, pegar a comida (o prompt diz o
   destino dela), colocar na bancada; devolver é mirar a
   origem com o fantasma ou apertar **F**.
2. **C2** panela do armário baixo → bancada (devolver idem).
3. **C3** comida na mão + **E** mirando a panela põe dentro
   (conteúdo visível, sem tampa); **F** mirando a panela tira
   a comida crua de volta — só antes de começar a cozinhar.
4. **C4** cada comida declara destino: fogão (`proteina`,
   `legume`, `ovo`, `legume_congelado`, `verdura_gaveta`,
   `manteiga`, `molho`, `tempero_porta`), forno (`queijo`,
   `proteina_congelada`), micro-ondas (`sobra`,
   `sobra_congelada`, vai no pote direto, sem panela) ou não
   cozinha (leite, suco, iogurte, garrafas, fruta, sorvete —
   a panela recusa). Destino errado recusa com o motivo no
   prompt; **micro-ondas não aceita panela de metal**; forno
   e micro só cozinham de porta fechada (abrir pausa).
5. **C5** crua → cozinhando (vapor, som, brilho na boca/
   forno/micro) → pronta (aviso + som) → passada do ponto se
   esquecer (fumaça escura). Mãe livre enquanto espera; tirar
   da boca pausa sem resetar. Tempos placeholder em segundos
   reais (número de ajuste, relógio do dia é a Fase D):
   fogão pronta 25 s, passada +20 s; forno 35 s/+25 s;
   micro-ondas 12 s/+10 s.
6. **C6** pratos/talheres/copos do armário alto → mesa, nos
   lugares da mãe (oeste) e do filho (leste), durante o
   cozimento sem interromper.
7. **C7** **E** no pote pega a ração, fantasma na tigela
   enche (a tigela agora nasce vazia); o gato vem pelo grafo,
   come (6 s) e a tigela esvazia; porta fechada no caminho =
   ele tenta 3 vezes, desiste pra ronda com a tigela cheia e
   volta sozinho quando a porta abre (sem travar a ronda).
8. **C8** panela na mão + **E** mirando o prato serve (cada
   comida rende 2 porções); panela esvazia e fica suja;
   servir passada do ponto pode e fica registrado no prato.
   Prato sujo ou já servido recusa.
9. **C9** mãe senta na cadeira oeste e come (8 s; levantar
   no meio mantém o progresso); ao servir o prato do filho
   ele é chamado, senta na cadeira leste (chega por trás,
   pernas balançando) e come (10 s), depois levanta e volta
   à ronda. Pratos sujos vão pra cuba da pia empilhando.

Mira nova: o raio coleta vários hits, então comida dentro
da geladeira/armário/forno/micro é miravel com a porta
aberta (fechada, não) e mirar a folha da geladeira/micro
abre a porta em vez de mover a peça. Validação: 5 checks
novos `TESTE_FASE_C_*` (C1→C9 numa sessão com E/F de
verdade + recusas de destino/micro com panela + micro e
forno de porta fechada); atalho `-- --teste-fase-c` roda só
a rotina. Suíte 118/118 na entrega (127/127 depois das
correções abaixo). Screenshots:
`-- --screenshot=fase_c_bancada|fase_c_fogao|fase_c_mesa_gato|fase_c_comendo`
(cópias em `mainha-fase-c-fotos/` fora do projeto).
Limites honestos: a mesa já nasce posta com o conjunto em
uso e há duas panelas (fogão e armário) — os lugares da
rotina pousam **sobre** o conjunto em uso já posto; a
comida some ao servir as 2 porções, nos dois caminhos
(panela e pote do micro-ondas), e outra receita usa outra
comida da geladeira; sem fome/relógio ainda (Fase D).

## Correções dos avaliadores das Fases B e C (2026-12-27)

Rodada de correção das ressalvas, sem avançar pra Fase D.
Suíte **127/127** (9 checks novos `TESTE_CORRECAO_*` com
input real onde dá; atalho `-- --teste-correcoes` roda
Fases B+C+correções). Screenshot `fase_c_comendo` refeito
esperando o filho sentado de verdade na cadeira dele.

**Fase B**

- **B1** I/papel não abrem o inventário com mãos ocupadas
  (controle, utensílio, item da rotina, móvel) nem em
  estado ocupado (sentada, deitada, vaso, preparando
  bebida, telefone, trocando roupa, bocejando) — aviso diz
  o motivo; escolher item da lista guarda igual. Desligar
  o modo com I continua sempre possível.
- **B2** pegar/devolver móvel guarda bocejo, mãe deitada e
  filho dormindo/a caminho da cama; `_deitar()` aborta sem
  cama colocada/carregando/posicionando ou com mãos
  ocupadas; ativar o modo inventário cancela o bocejo
  (pelo I/papel bocejando, recusa abrir com aviso).
- **B3** objeto da sala em cima da peça (controle, livro,
  xícara, vasinho sobre mesa de centro/rack/mesa de
  jantar) impede mover/devolver a peça até tirar — nada
  some junto. F devolver o controle só com a mesa de
  centro colocada; sem ela, aviso e o controle fica na mão.
- **B4** F9 não teleporta peça ocupada: mãe sentada/
  deitada, filho sentado/dormindo/a caminho, visita em
  assento ou peça que sumiria com objeto em cima/em uso
  recusam o carregamento inteiro com aviso (nada muda pela
  metade). **Decisão registrada:** F6/F9 fora do modo
  inventário é exceção intencional de sistema (save/load,
  não arrumar móvel à mão); os guardas de ocupação valem
  igual dentro e fora do modo. Peça que continua no layout
  teleporta com o que está em cima/dentro **quando é filho
  da peça** (louça na mesa acompanha) — exceção no
  fechamento abaixo: comida no micro-ondas não é filha do
  nó da peça e recusa o F9.
- **B5** clique esquerdo com o controle mirando a TV
  alterna igual ao E.
- **B6** indicador 📋 persistente no prompt com o modo
  ativo; mirando a TV no modo, a dica diz pra mirar a
  parte baixa do rack pra mover. **TV sentada implementada**
  (era simples e sem ambiguidade): sentada mirando o
  controle com mãos livres, E pega sem levantar; sentada
  com o controle mirando a TV, E/clique alterna sem
  levantar; mover ou E fora dessas miras levanta.

**Fase C**

- **C1** rechamada do filho derivada do prato servido
  válido: se ele não está sentado na cadeira nem andando/
  subindo pra ela, rechama a cada 2 s — cobre caminho
  bloqueado/desistência, mãe pegou e recolocou o prato e
  mãe deitou (dormindo não é chamado; ao acordar, a
  rechamada pega). Comer só com o prato na mesa colocada e
  perto da cadeira do dono (≤ 0,80 m); longe ou com a mesa
  devolvida, ninguém come e o prompt explica. Cadeira do
  filho com prato servido/chamado é reservada: visita e
  ronda não sentam nela nem sobreposta a ele.
- **C2** gato desiste após 3 tentativas com porta fechada,
  mantém a tigela cheia e volta à ronda; checagem periódica
  traz ele de volta quando a rota abre, sem encher de novo.
- **C3** peça em uso pela rotina não move/devolve, com
  aviso: micro-ondas com comida dentro; mesa com prato
  servido (devolver também com qualquer louça/comida da
  rotina em cima; mover com louça limpa acompanha);
  cadeira com prato servido esperando ou filho a caminho.
  **Decisão registrada:** geladeira move/devolve com a
  comida dentro acompanhando (volta com ela), com aviso.
- **C4** cozimento paralelo por recipiente: panela no
  fogão/forno e comida no micro cozinham independentes.
  Micro ocupado recusa a segunda comida com o nome da que
  está dentro. Comida do micro some ao servir as 2 porções
  e libera a mão, igual à da panela. **Decisão registrada:**
  panela suja não recebe comida nova; lava na pia com
  E/clique mirando a cuba com ela na mão (continua na mão,
  limpa; prato empilhado na pia não bloqueia).
- **C5** prompts honestos: servir/colocar na panela só
  prometem quando pode, senão dizem o motivo (mesmo motivo
  da recusa); prato do filho/tigela não prometem vinda se
  dormindo/bloqueado/longe; aviso de cozimento diz o tempo
  que falta, não o total. **Regra registrada pra folha com
  item na mão:** mirar a folha/porta/interruptor com o
  fantasma fora do aparelho abre/fecha/alterna e o item
  continua na mão (nunca pousa por engano); mirar pra
  dentro do aparelho é da rotina (coloca/devolve ou recusa
  com motivo: metal no micro, micro ocupado, destino
  errado). Vaso/roupas/PC com item na mão recusam com
  aviso de mãos ocupadas.

**Fechamento da re-aprovação B/C (2026-12-27)**

Rodada curta, sem Fase D. Suíte **134/134** (7 checks novos
`TESTE_FECHAMENTO_*`; atalho `-- --teste-correcoes` roda
Fases B+C+correções+fechamento).

- **Soft-lock bocejo/telefone:** substituir uma ação ativa
  em `player.tocar_animacao()` agora emite
  `animacao_cancelada` da anterior — bocejo → trocar de
  roupa (pensando) limpa `_bocejando_para_cama` sem deitar
  (I volta a abrir, `_ir_dormir` não fica preso) e telefone
  substituído por roupa/sentar encerra a ligação
  (`_telefone_ativo` limpa). Exceções: mesma ação
  reiniciando, ação já saindo (parar/fim natural já avisou)
  e a progressão interna transição → loop
  (`sentar_transicao → sentar` não cancela, senão o vaso
  levantava no meio da subida). `preparar_bebida`
  substituída limpa `_preparando` pelo mesmo caminho.
- **Soft-lock gesto × sentar/trabalhar/deitar:** G sentada
  substituía o `sentar` e ninguém restaurava o estado —
  `_sentado_em`/`_trabalhando` presos, cápsula desligada e
  ela caía pelo móvel/chão em loop de reset (idem no PC).
  Agora `main._ao_animacao_cancelada` trata
  `sentar`/`sentar_transicao` com a mesma restauração do
  `terminada` (helper idempotente `_restaurar_apos_sentar`:
  limpa `_sentado_em`, mata o tween, religa a cápsula, volta
  pra posição de antes, encerra o trabalho do PC) — vale
  pra qualquer substituidor futuro, não só o G; no vaso
  quem restaura continua sendo a casa (descarga). Deitada
  o G não toca (nem avança a lista de gestos) e a física
  segura ela na cama mesmo se um evento substituir o
  `deitar` direto pela API — sem queda com cápsula
  desligada, E levanta limpo. Checks
  `TESTE_FECHAMENTO_G_SENTADA` (restaura, I abre, senta de
  novo), `TESTE_FECHAMENTO_G_PC` e
  `TESTE_FECHAMENTO_G_DEITADA`, com G de verdade.
- **F9 × micro-ondas:** com comida dentro, o F9 recusa o
  carregamento inteiro com o aviso de peça em uso
  ("micro-ondas em uso com … dentro — tire a comida
  antes"), mesmo com o micro continuando no layout: a
  comida não é filha do nó da peça e teleportar o micro
  deixava ela flutuando cozinhando. Tirou a comida, carrega.
- **Prompt do prato do filho:** "vem sentar" só quando a
  cadeira dele está alcançável agora (mesma lista que
  `sentar_em` consulta); mãe na aproximação, gato na
  cadeira ou móvel bloqueando dizem "cadeira dele está
  bloqueada agora — libera a aproximação pra ele vir"
  (prompt e aviso de servir).
- **Rechamada com filho sentado em outro assento:** ele
  desce pela fase normal de descida (deslize até a
  aproximação, sem snap da origem pro chão dentro do
  móvel) e só então vai pra cadeira dele; rechamada no
  meio da descida não reinicia nem duplica a ação.

## Fase D — lógica do dia L1–L8 (2026-12-27)

Componente novo `logica_dia.gd` (sem inchar o `main.gd`: só
integração, guardas e checks). **PLAY liga o modo dia**: 05:30
ela acorda deitada na cama com o filho (5 anos, sem nome —
placeholder neutro) dormindo ao lado; ~06:00 ele acorda. E
levanta; quem só quer explorar, explora — o relógio anda igual.
Suíte **156/156** após o fechamento (9 checks `TESTE_FASE_D_*` +
9 `TESTE_CORRECAO_D_*` da correção + 4 `TESTE_FECHAMENTO_D_*`,
com input
real T/Y/B/F8/G/E; atalho `-- --teste-fase-d`). Screenshots em
`~/workspace/your_files/mainha-fase-d-fotos/`. Sem zip/
executável novo (entrega final é depois da Fase E).

- **D1 Relógio/celular:** dia de **45 min reais** (05:30→22:30)
  com velocidade por fase da Bíblia §4 — manhã 05:30–08:00 em
  11 min reais (3–4 voltas de ronda), expediente/almoço/tarde/
  noite comprimidos; sol, cor e exposição acompanham a hora.
  Celular vivo (**C**): hora, fase, 9 barras 0–100, até 3
  objetivos (com dono) e saldo. Deitar a partir das **21:00**
  fecha o dia com leitura (a noite da Bíblia existe); antes é
  cochilo, mesmo cruzando 18:30. Teto do relógio **23:30**:
  mesmo sem levantar da cama o dia fecha. **F8** é [dev].
- **D2 Corpo dela:** energia (acorda ~70, −6/h), fome (−8/h),
  sede (−10/h), higiene (−4/h), banheiro (urgência +12/h),
  beleza (exigência social; aperto só estresse interno leve,
  registrado — aperto maior espera decisão) e estresse, todos
  no celular. Três sentidos no corpo: marcha cansada/exaustão,
  tremor e respiração na câmera, atraso do olhar, coração
  audível >70 de estresse, rosto. Resolve nas interações
  existentes: vaso, chuveiro no box, torneira (lavar o rosto),
  guarda-roupa, café na bancada, comer (Fase C), **T** beber
  água na pia. Café +15 (metade com fome <30).
- **D3 Filho:** necessidades (fome/sede/atenção/tédio/sono/
  higiene/banheiro) em **3 degraus no rosto** — sinal
  (manhoso) → pedido (bravo + aviso) → crise (chorando,
  estresse dela sobe em rampa). Redirecionar com custo: **T**
  colo perto dele (curto 25 s; prolongado 60 s com estresse
  baixo ou fim de tarde/noite; ocupa as mãos e anda devagar),
  **Y** chamar, **B** dar objeto (compra minutos, depois vira
  bagunça no chão). **T** perto dele atende demanda específica
  (água/banheiro/etc.) custando tempo. Devolução: riso,
  silêncio e estresse −6.
- **D4 Tarefas/dívida:** itens com estado e lugar de origem
  (brinquedo, roupa, café derramado, copo do gato, bagunça),
  dívida por cômodo, organização alimentando o estresse,
  **lavar pratos na pia com T**, café com precisão degradando
  com sono/estresse (derramar cria limpeza e suja a roupa),
  gato com comida (tigela da Fase C), água e caixa como tarefa
  curta com **T**.
- **D5 Expectativas:** até 3 visíveis no celular com dono e
  prazo suave (café do filho 07:30, bloco da manhã 12:00,
  tempo pra mim; dia 2+ apresentável/bloco da tarde, dia 3+
  casa p/ visita) em conflito de propósito. Cumprir devolve
  algo concreto (filho calmo, dinheiro, energia, alívio); não
  cumprir vira dívida/estresse/cobrança amanhã, sem derrota.
- **D6 Trabalho/dinheiro:** PC → Trabalhar abre os cartões de
  cores/demandas jogáveis (clique ou teclas 1–6 + 7/8/9):
  selecionar a cor e agrupar em A quentes/B frias/C destaque.
  **20 dinheiros por tarefa concluída por hora de jogo**
  (teto registrado: 2 tarefas pagas/hora no expediente
  07:30–12:00 e 13:00–17:30, 1/hora fora dele com estresse
  de hora extra), saldo inicial **2027**
  com as contas do pacote inicial pagas (−500; saldo jogável
  1527), despesas **500/mês agregadas** (detalhamento não
  decidido), saldo no celular, negativo = pressão/cobrança,
  não game over. Levantar interrompe sem apagar progresso;
  retomar cobra 6 s de "retomar o fio". Trabalhar em pé +
  G/mover encerra com aviso honesto (ressalva da avaliação).
- **D7 Eventos:** diretor por estado (hora/estresse/caos) em
  cotidiano/complicação/sobrecarga, com aviso, escolha, custo
  e consequência e **respiro de 120 s pós-sobrecarga**. Gato
  derruba copo (dívida), telefone **não revela quem liga
  antes de atender** (filtrar ao atender: entrega/cobrança
  com escolha pagar/adiar/telemarketing/trabalho; **T**
  atende), visita nasce do estado (carteiro
  de manhã, bombeiro com comida no fogo, policial com choro,
  faz-tudo com dívida, amigos/parentes à tarde) com balão
  placeholder e **"bom dia/boa tarde/boa noite"** por hora
  pras profissões; falas de amigos/parentes são placeholder
  neutras. Gato na bancada: uma vez comédia, depois só
  irrita com estresse alto.
- **D8 Dia repetível:** leitura completa ao deitar/desabar
  (feito, pendente/dívida, como ela está, momento bom,
  saldo), **dívida atravessa** pro dia seguinte, expectativas
  variam por dia, 3+ dias seguidos sem soft-lock (check roda
  dia 1→4). Desabar de exaustão acorda 06:30 com menos
  energia — custo narrativo, sem game over. Terror **fora**
  (decisão do Lukas; gatilho é o teste dos 3 dias, Fase E).

Limites honestos da Fase D: placeholders visuais de dívida/
água/caixa do gato são blocos com rótulo; atender demanda do
filho com T é atalho de tempo (a refeição completa continua
sendo a Fase C); respiração é visual na câmera (sem som
próprio ainda); save da campanha é Fase E — fechar o jogo
recomeça no dia 1. Peso: cena 140.614 triângulos medidos
(`TESTE_CENARIO_JOGO`), extras da Fase D +84 triângulos.

### Correção da Fase D (avaliador — aprovado com ressalvas, sem liberar a Fase E)

Suíte **152/152** na correção (143 + 9 checks novos
`TESTE_CORRECAO_D_*`:
cama fecha/cochilo/teto, pausa/leitura modais com WASD real,
cobrança dia 1→3 resolvendo, anti-spam colo/B/Y/café/lavar,
trabalho clique+teclas 1–9 e teto, desabar/deitar reais,
balão da visita por hora, respiro/dívida/UI, limpeza do
próximo dia). Sem zip/executável novo.

- **Fechamento/modal:** teto 23:30 fecha mesmo sem levantar
  da cama; deitar ≥21:00 fecha, antes cochilo; estresse >90
  sustentado (20 min de jogo, com aviso) e exaustão desabam
  com custo (acorda 06:30, energia menor). Pausa e leitura
  congelam relógio/mundo (`get_tree().paused` + bloqueio de
  input, WASD inclusive); Enter não avança com pausa ou
  inventário abertos. `proximo_dia` limpa sentado/vaso/
  preparando/telefone/roupa/carregando/posicionando/
  inventário/menu PC/visita/cozinhando (comida no calor passa
  do ponto). Pendente/escolha/telefone/visita ao fechar viram
  cobrança/custo, não somem.
- **Cobrança/expectativas:** cobrança cumprível (pagar ou
  resolver a condição limpa cobrança + expectativa), dedupe
  de ids, sem "Resolver: Resolver:", saldo negativo cobra
  uma vez até resolver, dono aparece no celular, "tempo pra
  mim" não cumpre trabalhando e não cumprir custa energia
  menor amanhã (−12).
- **Anti-spam/guardas:** colo rende ao longo (não na pegada)
  com cooldown ao soltar; B/Y com cooldown; café cancelado
  não paga e café repetido rende metade; torneira/roupa com
  cooldown, banho com teto de alívio/descanso, vaso sem
  urgência não rende; lavar pratos só o que contou (utensílio
  na pia conta e sai pro escorredor, contagem cai); canal T
  não reinicia/troca no meio; guardas de estado da mãe em
  T/colo/Y/B/telefone (deitada/vaso/trabalhando não atende
  sem custo/levantar); prompt T = ação T sempre (escolha >
  telefone); soltar colo sem teleporte (na área da ronda ele
  se vira pelo grafo, fora dela espera onde ficou); filho
  sentado em crise é atendível e sono vira "colocar pra
  dormir" com T.
- **Trabalho/dev:** teto por hora registrado acima, retomada
  sempre cobra 6 s, cartões resetam/rebuild por dia, cadeira
  do escritório ocupada recusa com aviso (não vira trabalho
  em pé silencioso; sem cadeira, em pé é avisado e G/mover
  encerra), cartão feito não paga de novo. F8 e 1–4/0 atrás
  de flag dev (debug/suíte/`--dev`), documentados na ajuda
  em jogo (com T/Y/B/C), nunca na pausa.
- **Eventos/dívida/UI:** dívida com cap 12, dedupe por
  tipo+cômodo e cômodo real da posição; respiro pós-sobrecarga
  cobre entrega ignorada (vira cobrança) e nem a tecla manual
  [dev] fura empilhando visita+telefone; caixa do gato limpa
  no banheiro (lugar certo); prompt T sem sobreposição com a
  legenda; celular sem corte de saldo e com throttle (não
  reconstrói escondido nem a cada frame); leitura com scroll
  e resumo com teto. Quem liga só se revela ao atender.
- **Decisões registradas nesta correção:** deitar ≥21:00
  fecha (antes cochilo), teto 23:30, estresse >90 por 20 min
  de jogo desaba, teto de trabalho 2/h expediente e 1/h hora
  extra com estresse, "tempo pra mim" perdido −12 de energia
  amanhã. **Decisões abertas intactas:** nome do filho,
  despesas detalhadas (500/mês agregadas), falas definitivas,
  aperto da beleza (só estresse interno leve), terror fora.

### Fechamento da Fase D (avaliador não re-aprovou — cobrança impossível)

Suíte **156/156** (152 + 4 checks novos
`TESTE_FECHAMENTO_D_*`: cobranças quatro ids dia 1→3 +
retorno direto, painel/menu/teclas/tween, anti-farm
residual, limiares/visita/objeto). Sem Fase E, sem
zip/executável novo.

- **Nenhuma cobrança impossível:** `telefone`, `entrega`,
  `trabalho_telefone` e `visita_ignorada` têm **prazo de
  fim de dia (21:30)**, não 10:00. Com uma delas pendente,
  a **ligação/visita garantida dispara a partir das
  08:00, na janela até as 21:00 (uma vez por dia e por
  id)** — inclusive cobrança de telefone com saldo
  saudável, que antes nunca tocava; se respiro/visita/
  telefone ocuparem o caminho, tenta de novo até caber
  dentro da janela (depois das 21:00 só o retorno direto
  no T, até o prazo das 21:30). **Atender a ligação do trabalho resolve
  `trabalho_telefone`; atender a visita resolve
  `visita_ignorada`**; atender entrega/pagar cobrança
  seguem resolvendo os seus. Como caminho sempre
  disponível, o **T oferece a ação direta de retorno pelo
  celular** (pagar a cobrança, confirmar a entrega na
  portaria, retornar a ligação do trabalho, ligar de
  volta pra visita) — decisão registrada desta rodada.
  Ignorar a garantida e o retorno ainda cobra de novo
  amanhã, mas sempre com caminho de resolução no dia.
- **UI/input:** fechar o dia trabalhando (ou com o menu
  do PC aberto) **esconde painel de trabalho e menu PC**
  antes da leitura — nenhum dos dois cobre o painel de
  leitura. **T/Y/B/F8 (e G do trabalho em pé) não vazam**
  por inventário nem menu PC abertos. Tweens do `main`
  (porta, sentar/levantar, cobertor) usam
  `TWEEN_PAUSE_STOP`: congelam na pausa/leitura e retomam
  depois (check da porta). Parêntese duplicado do D7
  removido acima.
- **Anti-farm residual:** alívio de estresse do banho tem
  **teto por dia** (ligar/desligar o chuveiro não reseta);
  café repetido no dia rende **1 → ½ → ¼ → 0** de energia
  com estresse crescente (tremor); devolução do filho
  rende estresse **−6 → −3 → −1,5 → 0** no dia e o
  cooldown do colo ao soltar subiu pra **45 s**.
- **Expectativas/visita:** apresentável exige **beleza
  ≥ 65** (nasce 55) e casa p/ visita **organização ≥ 85**
  (nasce ~77) — nenhuma das duas nasce cumprida nem se
  cumpre sem ação. Visita em conversa ao fechar o dia
  conta como atendida (resolve a cobrança de ontem) com
  custo de estresse e registro na leitura; visita ainda
  na casa idem registro/custo; **objeto na mão do filho
  ao fechar vira bagunça no chão** (dívida + registro),
  não some na noite.
- **Decisões abertas intactas:** nome do filho, despesas
  detalhadas (500/mês agregadas), falas definitivas,
  aperto da beleza (só estresse interno leve), terror
  fora. **Limites:** a garantida é uma vez por dia/id —
  ignorar ela e o retorno direto mantém a cobrança pro
  dia seguinte (com nova garantida); retorno direto é
  ação de celular no T, sem cena própria; limiares
  65/85 são números de ajuste desta rodada.

## Fase E — fechamento: save pelo celular + protocolo (2026-12-27)

Componente novo `save_campanha.gd`. Suíte **161/161** (156 + 5
checks `TESTE_FASE_E_*`, atalho `-- --teste-fase-e`, com input
real C/7/8/9/Esc/Enter). Screenshots em
`~/workspace/your_files/mainha-fase-e-fotos/`.

- **E1 Save pelo celular:** **C** abre o celular com botões
  **Salvar / Ler / Apagar** + linha do autosave, ou teclas
  **7/8/9** com o celular aberto. Dois slots em `user://`
  (nunca no projeto): manual `save-campanha.json` e
  **autosave da leitura** `save-campanha-auto.json`, gravado
  sozinho ao fechar o dia. Apagar pede confirmação (9/clicar
  de novo) e apaga só o manual. Menu ganha **CONTINUAR · Dia N**
  quando há save; PLAY começa campanha nova sem apagar o save.
  Salva dia, hora, estado (abertura/dia/leitura), necessidades
  mãe/filho/gato, saldo, expectativas com dono, cobranças de
  amanhã, dívida por cômodo, feito do dia, trabalho (cartões,
  teto por hora, retomada), tetos/cooldowns anti-farm do dia,
  layout da casa reaproveitando o F6/F9 (peças/portas/luzes),
  interativos/objetos da casa, articulados/utensílios da
  cozinha, rotina de cozinhar em andamento (comida na
  panela/micro com tempo no calor, prato servido, tigela do
  gato), roupa/expressão/posição da mãe e posição do
  filho/gato. Fechar e reabrir continua o mesmo dia/estado,
  sem duplicar item nem zerar dívida (check salva no meio do
  dia, muta o mundo inteiro, carrega e confere os campos).
- **Recusas honestas:** não salva no meio de visita, telefone
  tocando/escolha, colo, canal, sentada, deitada de cochilo,
  trabalhando, vaso ou de mãos ocupadas no meio do dia — o
  celular recusa dizendo o motivo e nada muda. Na leitura
  salva sempre (as mãos são guardadas pra origem, como o
  próximo dia já fazia). **Save corrompido ou de versão
  antiga é recusado com aviso antes de mexer em qualquer
  estado** — o jogo em andamento fica intacto.
- **E2 Protocolo dos 3 dias preparado** (quem joga é o Lukas):
  roteiro em `~/workspace/your_files/mainha-protocolo-3-dias.md`
  (como jogar/controles, dev atrás de flag e fora do teste, o
  que registrar por dia — hesitação, ignorou, riu, desconforto,
  quis acelerar, pendências —, perguntas de saída da Bíblia
  §13 e a decisão sobre o terror). Registro fácil: a leitura
  do dia resume e é exportada sozinha para
  `user://resumo-dia-N.txt`, com botão **Copiar resumo** na
  leitura.
- **Limites:** filho/gato voltam na posição salva e retomam a
  ronda do começo da fila (não é o mesmo passo da rotina);
  placeholders continuam placeholders; decisões abertas
  intactas (nome do filho, despesas detalhadas, falas
  definitivas, aperto da beleza, terror fora até o teste).
- **Ressalvas da Fase D registradas, não bloqueantes:** flaky
  `TESTE_CORRECAO_D_SPAM` na suíte cheia (rerodado nesta fase,
  ver validação), carteiro resolve `visita_ignorada` e não
  entrega (o T cobre), retorno de telefone paga deitada, e a
  redação da garantida corrigida acima (janela 08:00–21:00).

## Onde ajustar

- **Velocidade / sensibilidade / câmeras / animação:** `player.gd`
  (topo do arquivo: `velocidade`, `velocidade_corrida`,
  `ALTURA_OLHOS`, `DISTANCIA_TP`, `ELEVACAO_TP`,
  `VEL_NATURAL_WALK`).
- **Peças do inventário:** `assets/moveis.json` (nome, GLB, centro
  original, colisão, pesada) — gerado por
  `~/workspace/godot/scripts/exportar_moveis_glb.py`.
- **Casa vazia / portas:** GLBs fixos e folhas de porta gerados por
  `~/workspace/godot/scripts/exportar_casa_vazia_glb.py` (listas
  brancas estritas: nada de mobília nos fixos).
- **Portas, luzes, interruptores, prancheta:** constantes `PORTAS`,
  `LUZES`, `INTERRUPTORES` e `PAPEL_POS` em `main.gd`.
- **Casa mobiliada:** `NASCER_MOBILIADA` e `_montar_layout_video()`
  em `main.gd` (mesmas posições da gravação do vídeo de 15 s).
- **Filho NPC:** `filho_npc.gd` (rotinas em `_montar_fila`,
  waypoints `PONTOS`/`LIGACOES`, velocidades e tempos no topo).
- **Gato NPC:** `gato_npc.gd` (rotinas em `_montar_fila`, grafo
  `PONTOS`/`LIGACOES`, trechos de porta em `TRECHOS_PORTA`).
- **Paredes e fixos:** constantes `CAIXAS` e `FIXOS` em `main.gd`
  (coordenadas da planta `[x1, y1, x2, y2, altura]`; conversão para a
  Godot é `(x, altura, -y)`, função `B()`).

## Validação automática

A suíte **não roda a cada F5** (pesava a abertura no notebook
fraco): rode com `-- --teste-interacao` (161 checks, todos OK em
2026-12-27, incluindo os 7 `TESTE_FASE_A_*`, os 3 `TESTE_FASE_B_*`,
os 5 `TESTE_FASE_C_*`, os 9 `TESTE_CORRECAO_*` das ressalvas
das Fases B/C, os 7 `TESTE_FECHAMENTO_*` da re-aprovação
(atalho `-- --teste-correcoes`), os 9 `TESTE_FASE_D_*`, os
9 `TESTE_CORRECAO_D_*` da correção da Fase D e os
4 `TESTE_FECHAMENTO_D_*` do fechamento
(atalho `-- --teste-fase-d`), os 5 `TESTE_FASE_E_*` do save
(atalho `-- --teste-fase-e`),
os 7 `TESTE_ACAO_*`, o
`TESTE_VISITA_CAMPAINHA`, o `TESTE_VASO`, o
`TESTE_BANHEIRO_ACESSO` e o `TESTE_PC`) ou
`-- --validar`. Ao validar, o console imprime
`APTO_OK … pecas_colocadas=16`,
`TESTE_CASA_MOBILIADA`, `TESTE_EXPRESSAO_MAE` (material do rosto
duplicado, offsets das 10 expressões, exaustão→expressão, piscar e
voltar, sem piscar sobre exausta), `TESTE_EXPRESSAO_FILHO` (idem
com o mapa de criança, material próprio sem vazar para a mãe, sem
piscar sobre sonolento), `TESTE_FILHO_PRESENCA` (rig, animações,
trechos entre waypoints livres), testes de colisão (portas
fechadas bloqueiam) e `TESTE_ROTA_mobiliada` (BFS da rua até cada
cômodo com os móveis colocados). Com `-- --teste-interacao` roda
também: nasceu mobiliada, esvazia e roda a suíte clássica (abrir a
porta de entrada, apagar/
acender a luz da sala, mirar no papel, abrir o inventário, posicionar
o sofá pelo fantasma, recusar fantasma na parede, pegar/mover/girar/
soltar, devolver ao inventário, rota livre com peças colocadas e
geladeira/micro-ondas (encaixar no final do L, rota livre com ela
colocada, assentar na perna do L, pegar,
soltar no chão e devolver; inventário com 25 peças) e as quatro
portas (geometria da folha fechada, mira/prompt abrir e fechar,
fechada bloqueia, aberta passa, interruptor acessível e recusa de
girar com o jogador no caminho da folha).
e `TESTE_FILHO_NPC` (passeia entre waypoints, olha pra mãe,
segue mantendo distância e volta pra casa dele, com o relógio
acelerado), `TESTE_JOGO gato_sem_trajetoria_e_porta` (animação
do gato sem a trajetória embutida; grafo bloqueia com porta
fechada e libera aberta) e `TESTE_ROTINAS` (simula ~100 s: os
dois completam as 4 rotinas e voltam pra R1, filho vai ao
corredor e olha o gato, gato sobe na bancada, ninguém sai da
casa nem teleporta, escala do walk acompanha a velocidade) e
`TESTE_QUARTO_CIRCULACAO` (mãe dirigida com colisão real em 3ª
pessoa: corredor → lateral oeste → mesa oeste → pé da cama →
frente do guarda-roupa → mesa leste, 9/9 pontos).
Screenshots de prova: `-- --screenshot=banheiro_vaso_prompt|banheiro_box_prompt|banheiro_chuveiro_dentro|entrada|porta_entrada_aberta|porta_interna|porta_quarto2|vazia|inventario|fantasma|montada|cozinha_vazia|cozinha_montada|banheiro|interruptor|mae_primeira_sala|mae_terceira_sala|mae_terceira_cozinha|mae_terceira_corredor|mae_idle_terceira|mae_andando_terceira|mae_e_filho_sala|filho_quarto|casa_mobiliada|mae_rosto_neutra|mae_rosto_cansada|mae_rosto_exausta|mae_rosto_piscando|mae_rosto_feliz|filho_rosto_neutra|filho_rosto_feliz|filho_rosto_rindo|filho_rosto_chorando|filho_rosto_manhoso|filho_rosto_sonolento|filho_rosto_bravo|filho_rosto_piscando|filho_sentado|filho_pulando|filho_bravo|rotinas_sala|gato_bancada|gato_sentado|gato_pulando|gato_deitado|quarto_passagem|mae_deitada|mae_levantando`
(as vistas `vazia|fantasma|cozinha_vazia|luzes_apagadas` esvaziam a
casa antes da foto; `filho_quarto` encena o filho no quarto 2 —
no jogo ele fica na sala/cozinha nesta build)
(`entrada` mostra a caixa de ajuda e nenhuma caixa de inventário;
`sala|quarto_principal|quarto_2|luzes_apagadas|exterior` são as
vistas da revisão como cenário de jogo;
`porta_entrada_aberta`, depois da primeira interação, já sem ela).

## Referências de design usadas

Apartamento compacto de 60 m², 2 quartos, sala/cozinha integrada —
medidas aplicadas na casa fixa (banheiro, interruptores, circulação):

- Viva Decora — banheiro de apartamento decorado (medidas de
  referência: box, altura/profundidade da bancada, espaço livre):
  https://arquitetura.vivadecora.com.br/banheiro-de-apartamento-decorado/
- A Casa Nômade — planta de banheiro pequeno (circulação de 60 cm,
  box 80×90, bancada de 45 cm):
  https://acasanomade.com.br/banheiro/planta-de-banheiro-pequeno
- Arquiteto Agora — projeto de banheiro pequeno (eixo do vaso,
  chuveiro a 2,10–2,20 m, registro a ~1,10 m):
  https://arquitetoagora.com.br/projeto-de-banheiro-pequeno-medidas-minimas/
- ABB — altura ideal de tomadas e interruptores (NBR 5410,
  interruptores a 1,10–1,30 m perto das portas):
  https://loja.br.abb.com/blog/post/qual-a-altura-ideal-para-instalacao-de-tomadas-e-interruptores
- JP Peruibe — alturas padrão (interruptores a 1,05–1,15 m, 10–15 cm
  do batente, lado da fechadura, nunca atrás da folha):
  https://jpperuibe.com.br/blog/altura-padrao-recomendada-para-tomadas-baixas-medias-altas-e-interruptores/

## Limitações

- Materiais procedurais do Blender viram cores fiéis simplificadas;
  espelhos refletem o ambiente, não a sala de verdade.
- A peça carregada flutua à frente sem física (para antes de parede/
  móvel e só solta em lugar válido). O fantasma exige linha de visão
  e posiciona a até 5 m.
- Colisão é caixa simplificada e perdoadora; objetos pequenos sobre
  uma peça vão junto com ela. A porta do box abre p/ dentro;
  com ela aberta, o espaço dentro do box continua apertado.
- Executáveis Windows/Linux exportados na entrega final da
  Fase E (zips ao lado do zip do projeto); o projeto continua
  abrindo na Godot 4.8 pelo Play.
- Correndo, o ciclo de andar acelera ~5x (pernas curtas): funciona
  e não patina, mas uma animação "Running" do Mixamo ficaria mais
  natural que o walk acelerado. Em primeira pessoa o corpo não
  aparece ao olhar para baixo (modelo oculto).
- O filho não abre portas (sala, cozinha, corredor e — só p/
  dormir — o quarto principal pela porta aberta), e se você
  mover um móvel para cima da rota dele
  ele pula pra próxima ação da rotina — sem pathfinding de
  verdade, de propósito nesta build. O gato não tem animação de
  sentar (pose neutra congelada) nem colisão própria: segue o
  grafo de pontos, então um móvel movido bem em cima de um
  trecho pode fazê-lo encostar na peça ao passar.

## Como cenário de jogo (revisão 2026-12-25)

O apartamento foi revisado como base para construir um jogo em cima:
casa mobiliada (layout do vídeo), inventário de 25 peças,
portas/luzes interativas, gato e o filho NPC de presença.

### Mapa do projeto

- `main.tscn` — cena principal: `WorldEnvironment` (céu/ambiente),
  `Sol` (única luz com sombra), GLBs fixos por cômodo, `GatoPreto`,
  `Jogador` (CharacterBody3D + `Modelo` da mãe, com a
  `ArvoreAnimacao` idle/walk montada pelo `player.gd` dentro dele, +
  `PivoCamera/BracoCamera/Camera3D`) e `Filho` (CharacterBody3D +
  `Modelo` + `filho_npc.gd`).
- `main.gd` — sistemas do cenário. Constantes no topo, em
  coordenadas da planta do Blender `(x, y, altura)` → Godot
  `(x, altura, -y)` pela função `B()`: `PONTOS` (legendas), `CAIXAS`
  (paredes/fixos), `FIXOS`, `PORTAS`, `LUZES`, `INTERRUPTORES`,
  `SUPORTES` (tampos p/ micro-ondas). Depois: portas, luzes,
  mobília/inventário, fantasma, pegar/mover, gato, salvar/carregar,
  HUD e testes.
- `player.gd` — player com duas visões (V alterna; velocidade,
  sensibilidade e alturas de câmera no topo).
- `assets/*.glb` — fixos por cômodo + folhas de porta + gato +
  `mae.glb` e `filho.glb` (personagens com rig e idle/walk);
  `assets/moveis/*.glb` + `assets/moveis.json` — as 25 peças.
- Scripts de exportação Blender→GLB em `~/workspace/godot/scripts/`
  (fora do zip): `exportar_casa_vazia_glb.py`, `exportar_moveis_glb.py`,
  `corrigir_portas_glb.py`.

### Para construir em cima

- **InputMap:** todas as teclas são ações (`mover_frente` etc.,
  `interagir`, `inventario`, `devolver`, `girar_*`, `luz`, `ajuda`,
  `alternar_visao` V, `salvar_layout` F6, `carregar_layout` F9) —
  remapeie em Project Settings > Input Map, sem tocar no código.
- **Camadas de física:** 1 `mundo` (paredes/fixos), 2 `jogador`
  (mãe e filho), 3 `interativo` (portas, interruptores, peças,
  papel, fixos nomeados). Mãe e filho colidem com 1+2+3; os raios
  de interação miram só 1+3, então o filho não bloqueia a mira.
- **Grupos:** `portas`, `interruptores`, `luzes`, `pecas_mobilia`,
  `papel_inventario`, `filho_npc` —
  `get_tree().get_nodes_in_group(...)`.
- **Sinais do `main.gd`:** `porta_alternada(id, aberta)`,
  `luz_alternada(comodo, acesa)`, `peca_colocada(id)`,
  `peca_devolvida(id)`, `comodo_mudou(nome)` — ligue missões, sons,
  NPCs e objetivos neles.
- **Salvar/carregar:** F6 salva peças/portas/luzes em
  `user://layout_apartamento.json`, F9 carrega. A casa nasce
  mobiliada; carregar um layout vazio esvazia. Por código:
  `salvar_layout()` / `carregar_layout()`.
- **Nova peça:** exporte o GLB (origem no centro da base), ponha em
  `assets/moveis/` e adicione a entrada em `assets/moveis.json`
  (id, nome, arquivo, centro, tamanho, colisão, pesada; `apoio: true`
  para peça de tampo). Ela entra no inventário sozinha.
- **Novo cômodo:** GLB fixo na cena + caixas em `CAIXAS`, luz em
  `LUZES`, interruptor em `INTERRUPTORES`, legenda em `PONTOS` e o
  retângulo dele em `_comodo_atual()`.

### Correções desta revisão

- Fantasma não posiciona mais através da parede (linha de visão) e
  peça carregada para antes do obstáculo; não dá para colocar peça
  em cima do jogador e prendê-lo.
- Quintal com **cerca viva visível** ao redor (antes o limite era
  parede invisível no meio da calçada e dava para fugir para trás
  da casa).
- Bulbos dos pendentes apagam junto com o interruptor do cômodo.
- Malha de latão da sala escondida: a escala exportada do Blender
  transformava varão/aros numa parede dourada sobre a janela.
- Gato desvia de mobília colocada, da prancheta e do jogador
  (inverte o sentido da ronda) em vez de atravessar tudo.
- Fora de casa é cômodo `exterior`: L não apaga luz de dentro.
- Caixa de ajuda menor (não corta na direita), aceleração suave do
  jogador, luz/exposição reequilibradas (menos estourado; com tudo
  apagado continua luz do dia pelas janelas, nenhum cômodo preto).
- Suíte de testes não roda mais no boot do jogo exportado (só em
  debug, `--validar` ou `--teste-interacao`).

### Performance (medido na cena, casa mobiliada com mãe e filho)

520 meshes visíveis, ~129 mil triângulos, 200 materiais, 13 luzes
(12 omni sem sombra + sol com sombra 1024, alcance 28 m) na cena
do jogo; o menu soma o letreiro decimado (~37 mil triângulos) e
carrega o apartamento em segundo plano. Renderer Compatibility,
MSAA desligado, sombras 1024 e anisotropia 2x para o notebook
fraco. O teste `TESTE_CENARIO_JOGO` imprime os números da cena a
cada validação.

## Arquivo jogável (exportação)

Presets em `export_presets.cfg`: **Windows Desktop** e **Linux**,
release x86_64, PCK embutido (arquivo único), renderer Compatibility,
janela 1280×720, MSAA desligado para notebook fraco. O executável
Windows é o caminho mais leve para jogar no notebook fraco (sem o
editor da Godot aberto junto, que sozinho passa de 700 MB de RAM).
Para exportar de novo (templates 4.8.stable instalados):

```text
godot --headless --path . --export-release "Windows Desktop" "build/windows/MAINHA SIMULATOR.exe"
godot --headless --path . --export-release "Linux" "build/linux/MAINHA SIMULATOR.x86_64"
```

O executável Windows não é assinado: na primeira abertura o
SmartScreen pode mostrar "O Windows protegeu o computador" — clique
em **Mais informações → Executar assim mesmo**.

## Áudio (sons do Lukas, 2026-12-26)

Autoload `Audio` (`audio.gd`), barramentos **Musica / Efeitos /
Ambiente**. Arquivos tratados em `assets/sons/` (originais do
Lukas em MP3; músicas viraram OGG com loop e fade nas pontas,
efeitos viraram WAV mono cortados no fim do som, sem o silêncio
de ~1,5 s que os arquivos traziam):

| Som | Onde toca |
| --- | --- |
| `musica_menu.ogg` (59,8 s) | tela de título, loop |
| `musica_dia_a_dia.ogg` (173,5 s) | gameplay, loop baixo, crossfade com o menu |
| `select.wav` | passar o mouse/foco nos botões (menu e pausa) |
| `confirme.wav` | PLAY, colocar/soltar móvel, continuar/voltar no menu |
| `selecionar_moveis.wav` | pegar móvel, escolher no inventário, devolver (F) |
| `passo.wav` | passos da mãe (volume/frequência pela velocidade) e do filho (mais leves) |
| `cozinhando.wav` | loop baixo enquanto prepara bebida na bancada |
| `campainha.wav` / `telefone.wav` | eventos p/ a lógica; teclas de teste **1** e **2** |
| `coracao.wav` | batida p/ estresse; tecla **3** liga acelerado, **0** desliga |

API p/ a lógica: `Audio.campainha()`, `Audio.telefone()`,
`Audio.coracao(nivel 0..1)` (55→115 bpm), `Audio.cozinhando(bool)`,
`Audio.efeito(nome)`. Teste `TESTE_AUDIO` confere barramentos,
os 10 streams e o loop da música.

**Sons gerados removidos (2026-12-28, pedido do Lukas — "todos os
sons que eu não coloquei, pode remover"):** saíram o ruído de chuva
(`chuva_lista_tempo.gd`, chuva visual continua), a música gerada da
dança na TV (`tv_danca_desenho.gd`) e os ruídos gerados de
água/descarga (`audio.gd`, já estavam desligados). Ficam só os 10
arquivos do Lukas acima. Relatório/inventário:
`~/workspace/your_files/mainha-npcs-sons/RELATORIO-NPCS-SONS.md`.

## Limpeza de peso (2026-12-26)

Projeto: 247 MB → 42 MB; zip: 37 MB → 31 MB.
Saiu: executáveis exportados em `build/` (regeneráveis pelos presets;
zips jogáveis ficam fora do projeto), screenshots soltas na raiz,
atlas antigo do filho chibi, shader cache e cache de editor da VM
(machine-specific, regeneram), cache de importação órfão (screenshots
antigas, gato preto antigo, atlas velhos) e músicas recomprimidas
153 → ~100 kbps (mesma duração).
Ficou de propósito: cache `.godot/imported` limpo (sem ele a primeira
abertura importa tudo do zero — 14 s na VM, minutos no notebook fraco)
e as texturas externas ao lado dos GLB (atlas de rosto, gato_Color,
xadrez do letreiro): as cenas importadas dependem delas, apagar quebra
mãe/filho/gato/NPCs. NPCs em `assets/npcs/` intactos pra lógica.
Candidatos à próxima etapa de assets leves: móveis duplicados por
instância (cadeiras/banquetas/mesas de cabeceira idênticas viram
1 GLB reusado).

### Polimento + abertura leve (2026-12-26, noite)

Screenshots dentro do projeto: **nenhuma** (só texturas usadas);
o modo screenshot agora grava em `user://screenshots/`, fora do
projeto, para não sujar de novo. Saíram as pastas `build/` vazias
do zip. Letreiro 104 mil → ~37 mil triângulos (GLB 2,38 MB →
0,93 MB, leitura igual no preview). Chaves densas das animações
antigas simplificadas (mãe/filho/NPCs), compensando as 7 ações
novas da mãe + conversa do filho e dos 12 NPCs. Menu com fundo
adiado, validação só sob demanda e cache de arquivos do editor no
zip (ver "Tela de título"). Medido descompactando do zero na VM:
zip 31,97 MB → **28,40 MB**, projeto 42,98 MB → **39,77 MB**,
assets 26,24 MB → 25,08 MB, cache de importação 16,28 MB →
14,17 MB (mesmo com as ações novas); editor abre em 4,4 s
(antes 7,1 s, pico ~738 MB — o editor sozinho, vazio, já pica
~735 MB, por isso o executável Windows é o caminho leve p/ jogar);
menu headless 1,9 s. Suíte completa 99/99 no zip descompactado.

## Fase F — Medir e quick wins (Lista 2, 2026-12-27)

Implementada na cópia isolada `lista2/tour-apartamento` (integração
no projeto principal depois, com a lógica terminada). Módulos novos,
`main.gd`/`menu.gd` só ligam:

- **F1 Medir** (`overlay_performance.gd`): overlay de performance
  com **F3** no jogo e no menu, desligado por padrão (custo zero):
  FPS, frame, draw calls, primitivas, objetos, CPU processo/física,
  CPU/GPU de render, VRAM, scaling/cap. Roteiro das 3 cenas fixas
  (`-- --medir=sala|cozinha|menu`, Alta forçada) e números-base em
  `MEDICAO_PERFORMANCE.md`. **Base provisória da VM** (llvmpipe, sem
  GPU): sala 552 draw calls / 172 mil primitivas, cozinha 1.219 /
  204 mil, menu 535 / 104 mil, VRAM ~52 MB. Draw call confirma o
  gargalo e estoura o teto de 350 do pior cômodo — o corte grande é
  a Fase G. **Medição no notebook do Lukas pendente dele.**
- **F2 Higiene de pacote**: `build/` fora do projeto (presets agora
  exportam pra `../build/`, fora da pasta), export sem `*.md`/
  `ABRIR.txt`/screenshots (JSON de assets fica: `moveis.json` é
  lido em runtime), `.gitignore` novo. Export Linux provado na VM
  (87 MB com PCK embutido, sem README/ABRIR dentro). Zip do projeto
  (sem cache de editor/shader): 29,07 MB → **28,79 MB** — ainda
  acima do teto de 25 MB; o corte grande é o G7 (NPCs sob demanda).
- **F3 Atlas de rosto menor**: célula 512² → 256² na mãe, no filho
  e nos 12 NPCs (média exata 2×, UV normalizado, offset não muda).
  VRAM por atlas: mãe/filho ~14 MB → **~3,5 MB** (teto 4 MB ✓),
  NPC ~7 MB → ~1,75 MB. Sem compressão VRAM no import de propósito:
  com a célula menor o teto já fecha e não há risco de sangrar
  expressão vizinha no bloco comprimido. Leitura igual em
  screenshot (antes/depois em `lista2/fotos-fase-f/`).
- **F4 Qualidade adaptativa** (`qualidade_visual.gd`): botão
  **Qualidade: Automático/Alta/Média/Baixa** no menu principal e na
  pausa, escolha salva em `user://qualidade.cfg`. Alta = scaling
  1,0 + sombra 1024; Média = 0,85 + sombra 512; Baixa = 0,75 + sem
  sombra do sol + cap 30 FPS. Automático (padrão) ajusta pelo FPS
  médio com histerese (desce com <24 FPS sustentado, sobe com
  >50 sustentado, resfriamento de 8 s). Na VM, sala em Baixa:
  552 → 283 draw calls, metade das primitivas, +33% FPS.
- **F5 Direção de luz/cor/hora** (`direcao_luz.gd`): paleta fechada
  da casa (pastel quente 60-30-10 + acentos roxo neon/rosa/ciano
  do Lukas), luz quente no teto × janela fria, e
  `aplicar_hora(h)`/`aplicar_hora_minutos(m)` dirigindo sol,
  ambiente, céu e fog (fog só depois de 16 m, não lava o interior)
  por keyframes: manhã fria, meio-dia neutro, fim de tarde
  dourado, noite só lâmpada com lua fraca. Tonemap **AgX** (testado
  contra Filmic em screenshot, `--tonemap=filmic|agx`) + ajuste
  leve de contraste/saturação. Gancho com o relógio da lógica: lê
  `logica.hora_min` quando o dia está ativo (nó depois da lógica
  na árvore, vence o `_atualizar_sol` dela sem editar a lógica);
  na integração, o limpo é a lógica parar de escrever no sol.
  Screenshots da mesma sala às 7h/12h/17h/21h em
  `lista2/fotos-fase-f/depois/` — aprovação visual do Lukas
  pendente.

Checks novos na suíte: `TESTE_FASE_F_F1_OVERLAY`,
`TESTE_FASE_F_F4_QUALIDADE` (histerese simulada + níveis reais),
`TESTE_FASE_F_F5_LUZ`. Vistas novas: `--screenshot=fase_f_sala_07h|
fase_f_sala_12h|fase_f_sala_17h|fase_f_sala_21h|fase_f_overlay|
fase_f_qualidade_baixa|fase_f_pausa_qualidade`, atalhos
`--hora=17.5`, `--qualidade=baixa`, `--overlay`.

Nota honesta do snapshot: a cópia veio com `logica_dia.gd` sem
compilar (inferência de tipo em variáveis de nós sem tipo) — foram
anotadas/removidos `:=` só onde o parse quebrava, sem mudar lógica.
A suíte do snapshot já tinha falhas pré-existentes das Fases C/D
(lógica em andamento no projeto principal); a Fase F não mexeu
nelas.

Correções do avaliador da Fase F (2026-12-27, mesma cópia):
automático não fica mais preso na Baixa (cap 30 impedia atingir o
limiar de subida de 50 — agora bater no cap, ≥28,5 FPS sustentado,
sobe pra Média); escolha de qualidade em cache (sem reler
`qualidade.cfg` do disco todo frame) e troca na pausa ressincroniza
a instância (manual→Automático liga na hora); direção de luz
reaplica todo frame depois da lógica (aplicar 4×/s deixava o
`_atualizar_sol` da lógica valendo nos outros frames, com flash a
cada ~1 s — check `reaplica_logica` na suíte); botão de qualidade
do menu não sobrepõe mais a dica de baixo. Suíte do avaliador:
antes 139 OK / 7 FALHOU, depois 140 OK / 6 FALHOU (a suíte C/D
tem checks de tempo que viram entre execuções; os 12 FALHOU
relatados pelo implementador não se reproduziram) — as falhas
restantes são das Fases C/D (lógica em andamento), nenhuma da
Fase F. `--teste-menu` completo antes e depois, inclusive com
`qualidade.cfg` corrompido (cai pra Automático e regrava). Pendências do Lukas: medição no notebook (F1) e
aprovação visual das horas/tonemap (F5).

## Fase G — Leveza estrutural (Lista 2, 2026-12-27)

Implementada na cópia isolada `lista2/tour-apartamento` (integração
no projeto principal depois, com a lógica terminada). Módulo novo
`leveza_estrutural.gd` concentra G1/G5/G6; `main.gd` só liga
(`_criar_fase_g`/`_testar_fase_g`, flag de debug `--leveza-off`).
Ferramentas fora do projeto, em `lista2/ferramentas-fase-g/`
(`glb_dieta.py`, `decimar.py`); originais em
`lista2/originals-fase-g/`; screenshots A/B em
`lista2/fotos-fase-g/{antes,depois}/`.

- **G1 Luzes**: luz de teto só nos cômodos visíveis (cômodo +
  adjacentes), luz fria de janela só no cômodo da câmera —
  máximo 5 de cômodo (+ TV/luminária ligadas, alcance 3 m),
  contra 12 omni sempre ligadas. Alcance enxuto (teto 5,5 m,
  janela 4 m), fade por distância, máscara de luz por cômodo;
  interruptor do jogador continua mandando. Sombra do sol:
  estático só estrutura/exterior projeta, malha pequena
  (<0,38 m) não projeta; personagens/móveis grandes sim.
- **G2 Throttle**: mira (raycast) sob demanda no ramo ocioso —
  só quando a câmera se move ou a cada 50 ms; com item na mão
  continua todo frame (fantasma/prompt C5 intactos). Legenda
  10×/s. Varredura casa/cozinha 10×/s mas imediata quando
  carregar/posicionar/colocada muda (forma de colisão não
  atrasa a mira). Timers de cozimento/comer da rotina 10×/s
  com delta acumulado. Decisão da visita na porta 10×/s.
  Expressão sem piscar desliga o `_process`. **Física 30 Hz
  testada e revertida**: suíte headless caiu de 141 OK/6
  FALHOU (60 Hz) para falhas novas na Fase C inteira — a mira
  de teste espera 2 physics frames e a 30 Hz a mãe ainda está
  assentando quando o E age. Fica 60 Hz explícito no
  `project.godot` com a nota.
- **G3 Dieta de chaves** (`glb_dieta.py dieta`, tolerância
  3 mm / 0,7° / escala 0,002, erro máximo garantido pela
  subdivisão): mãe 120.178 → 23.817 chaves (−80%),
  3,16 → 1,84 MB; filho 55.501 → 11.940 (−78%),
  1,79 → 1,19 MB. Durações/loops intactos (suíte
  `TESTE_ANIMACOES*` verde).
- **G4 Malhas gordas** (Blender headless, Decimate Collapse,
  nomes/armature/animações preservados): sofá 11.996 → 4.392
  tris (718 → 323 KB; a manta xadrez fina NÃO decima — collapse
  nela estilhaçava a peça, correção do avaliador), gato
  14.630 → 5.966 (781 → 482 KB,
  5 animações intactas), letreiro 36.904 → 14.883
  (911 → 538 KB, leitura igual no A/B do menu — prioridade do
  Lukas), cobertor 4.288 → 1.500 (79 → 30 KB). Estante/rack
  fundem em runtime pelo G6 (não no asset: peças nomeadas e
  acréscimos de outros módulos continuam endereçáveis).
- **G5 Não desenhar invisível**: camadas visuais por cômodo +
  adjacentes (sem tocar em `visible` — inventário, fantasma e
  suíte intactos), conteúdo de geladeira/freezer/armários/
  gaveteiro/guarda-roupa/micro/forno só com a porta aberta,
  exterior escondido de dentro e vice-versa (janela continua
  mostrando o exterior: adjacente). Personagens/visita sempre
  desenhados. Máscara também no sol.
- **G6 Fusão + materiais**: lista branca explícita no módulo
  (raízes fixas, módulos da cozinha fora dos pivôs, casa
  estática fora de pivôs/roupas/água, placas de interruptor,
  peças/objetos/utensílios fundidos dentro da própria raiz,
  folhas dentro do pivô, papel do inventário). Cor vira
  vertex color, material canônico compartilhado por chave de
  propriedades: superfícies visíveis 689 → 437, materiais
  323 → 150 (59 canônicos de fusão; o resto é
  placeholder/item não fundido). MultiMesh não usado: as
  repetições são peças móveis individuais e a fusão com
  vertex color entrega redução equivalente sem prender peça.
  Armadilha registrada: `SalaFixa_Latao` nasce oculto no GLB
  com escala ~105 — fundir malha oculta ressuscita um plano
  dourado gigante; o coletor ignora `visible == false`.
- **G7 NPC sob demanda**: só o sorteado carrega, em segundo
  plano durante a campainha (`load_threaded_request`, estado
  continua `esperando`, paciência correndo, cancelar/desistir
  invalida o spawn). Animações saíram dos 12 corpos para duas
  bibliotecas compartilhadas por sexo
  (`assets/npcs/animacoes_m.glb` 172 KB, `animacoes_f.glb`
  255 KB — dados byte-idênticos dentro de cada sexo,
  verificados por hash, já com dieta: masc 10.184 → 2.716
  chaves, fem 24.038 → 3.465). `visita_evento.preparar_npc`
  anexa a biblioteca (spawn e suíte); suíte valida os 12
  (idle/walk/conversa + sentar de quem entra). NPCs:
  ~10,1 → 6,7 MB.

Medição (VM llvmpipe, Alta forçada, `-- --medir=...`, antes =
base Fase F): sala 552 → **180** draw calls, 172,3k → 120,6k
primitivas; cozinha 1.219 → **311** (teto 350 ✓), 204k →
112,1k; menu 535 → **298**, 104,2k → 80,1k. VRAM sobe ~3 MB
(51,8 → 54,8 na sala): geometria fundida duplica buffers
enquanto os originais ocultos seguem referenciados — troca
consciente por draw call, registrada. Zip do projeto (sem
cache de editor/shader): 28,79 → **21,20 MB** (teto 25 ✓).
Suíte headless: **141 OK / 6 FALHOU** (base 140/6 + check novo
`TESTE_FASE_G_LEVEZA`; as 6 são as pré-existentes C/D).
Atenção: suíte sob xvfb/llvmpipe a 1280×720 falha checks de
tempo da Fase C mesmo sem a Fase G (`--leveza-off` igual) —
render por software a ~3 FPS contamina os timers; headless é
a referência. `--teste-menu` completo OK.

Correções do avaliador da Fase G (2026-12-27, mesma cópia):
**G7 estava quebrado** — a biblioteca de animações dos NPCs
importa os ossos como Node3D (sem skin) e as trilhas
`Rig_Mixamo_Lukas/mixamorig_*` não resolviam no `Skeleton3D`
dos corpos: os 12 NPCs congelavam na pose de descanso (a suíte
só checava `has_animation`). `visita_evento._extrair_biblioteca`
reescreve as trilhas para `Rig_Mixamo_Lukas/Skeleton3D:osso` e
o check dos 12 agora exige pose mudando no walk. **G4**: manta
do sofá re-decimada preservando a peça (acima). **G2**:
`piscar_agora()` com piscar automático desligado religava o
`_process` (olho não fica fechado). Falha de carga da biblioteca
em segundo plano também cai pro carregamento síncrono.
Medição refeita pelo avaliador: sala 180 draw / 121,4k
primitivas, cozinha 311 / 112,1k, menu ~298 / 80,3k; zip
21,21 MB. Materiais 323 → 150 (59 canônicos de fusão; resto é
placeholder/item dinâmico não fundível) e primitivas da sala
encostando no teto de 120k (com passe de sombra) ficam como
ressalva registrada, não bloqueio: draw calls dentro do teto.

## Fase H — Bonito sem pesar (Lista 2, 2026-12-27)

Implementada na cópia isolada `lista2/tour-apartamento` (integração
no projeto principal depois, com a lógica terminada). Módulo novo
`beleza_visual.gd` concentra H1–H5; `main.gd` só liga em dois
tempos (`_criar_fase_h_pre` antes da fusão G6, `_criar_fase_h_pos`
depois), `menu.gd` ganha o botão de efeitos e `player.gd` o easing
de câmera. Bakes gerados por
`lista2/ferramentas-fase-h/gerar_materiais_h.py` (receitas da
biblioteca `materiais_procedurais.py`, autoradas em numpy
determinístico e tileável em vez de Blender: as malhas já têm UV e
cor por material, e o bake é multiplicador em volta de 1,0).
Screenshots A/B em `lista2/fotos-fase-h/{antes,depois}/`, folha
oficial (6 cômodos × 8h/12h30/17h30, sem HUD) em
`lista2/fotos-fase-h/oficiais/`. Debug: `--beleza-off` (A/B da fase
inteira), `--efeitos=off|glow|particulas|feixes|tudo` (custo por
efeito), `--sem-hud` (oficiais), vistas
`--screenshot=fase_h_noite|fase_h_pausa|fase_h_chuveiro`.

- **H1 Sombra falsa/AO**: AO em vertex color em runtime sobre as
  malhas fundidas da G6 (escolha leve documentada: assar no Blender
  não sobreviveria à fusão, que reescreve a cor no vértice — o AO
  multiplica depois dela; zero textura, zero draw call). Estático
  ganha gradiente de parede, canto por proximidade das caixas de
  parede, embaixo de bancada e teto fechado; peça ganha contato de
  base local (acompanha mover o móvel). 48.176 vértices, 18.931
  escurecidos, fator médio 0,864. Faixas de contato
  rodapé/batente/bancada num mesh só (1 draw call, seguindo as
  caixas de parede — vão de porta não ganha faixa flutuando).
  Blob shadow mãe/filho/gato/visita (4 quads shader radial,
  enfraquece com a altura; gato sobre móvel ancora no móvel).
- **H2 Materiais bakeados**: ORM 256 (G=roughness, B=metallic;
  R=AO já assado no multiplicador da base — a feature AO do
  material bloquearia a fusão G6) em madeira (mesa/bancada/piso/
  portas), metal escovado com oxidação (cromo/inox/latão), plástico
  com microtextura e arranhão (preto fosco/turquesa/laca), pedra
  salpicada (bancada), azulejo e tecido. 4–34 KB por material
  (teto 160 KB), 135 materiais tratados. **Não quebrou a fusão —
  melhorou**: bake entra na chave do material canônico e o
  agrupamento por textura fundiu mais (superfícies 437 → 400,
  materiais 150 → 138). Vidro por parâmetro (alpha do GLB +
  roughness 0,08 + specular), zero textura.
- **H3 Leitura**: roughness por superfície sem bake (louça 0,18,
  parede 0,94, espelho metálico 0,05…), padrão procedural leve via
  bake tileável (azulejo metro na cozinha/banheiro, trama de
  tecido no sofá/cobertor/cortina; a ripa da sala já é geometria),
  emissivo com intenção (lâmpada 1,6, LED, display do micro-ondas,
  vidro da janela azulado à noite em cópia própria), rim leve
  mãe/filho (0,42; rosto fora pra não lavar o atlas). **Outline por
  casca invertida não entrou**: +~19 mil tris não cabem na sala
  (primitivas já encostavam no teto); o rim separa do fundo no A/B.
- **H4 Câmera/UI/oficiais**: FOV por cômodo com easing (sala/
  cozinha 68, corredor/banheiro 74, quartos 66, exterior 64),
  easing exponencial na transição 1ª/3ª pessoa (`player.gd`),
  HUD/celular/pausa na paleta do Lukas (roxo neon/preto/rosa/
  ciano, outline consistente), fade menu→jogo (já existia) +
  fade de entrada do menu e do jogo + dim com fade na pausa.
  Folha oficial: 18 screenshots (sala, cozinha, quarto principal,
  escritório, banheiro, exterior × 8h/12h30/17h30) sem HUD em
  `fotos-fase-h/oficiais/` — aprovação do Lukas pendente.
- **H5 Efeitos com interruptor**: glow do Compatibility com
  threshold alto (0,85; só emissivo forte floresce), fog exterior
  sutil seguindo o interruptor, partículas GPU 56 no total
  (poeira na janela 20, vapor da panela 12 seguindo
  `esta_cozinhando`, respingo do chuveiro 24 seguindo o
  interruptor do box), 2 feixes de luz de janela fracos dirigidos
  pela hora. Botão **Efeitos** no menu e na pausa
  (`user://efeitos.cfg`); qualidade Baixa desliga tudo.
  **SSAO testado e fora**: sonda isolada no Compatibility não
  produziu oclusão de contato mensurável (só escureceu o fundo
  pelo caminho HDR) — quem entrega oclusão é o AO do H1.
  Armadilha registrada: CPUParticles + billboard ignorava a escala
  e virava quadrado gigante; emissores são GPU com quad em metros.

Medição (VM llvmpipe, Alta forçada, antes = base Fase G): sala
180 → **168** draw calls, 121,4k → 111,9k primitivas; cozinha
311 → **276**, 112,1k → 112,6k; menu ~298 → **279**, 80,5k →
82,1k. Pior cômodo bem abaixo do teto de 350 — a beleza pagou
draw call via agrupamento dos bakes. Custo por efeito na sala
(`--efeitos=`): desligado 166 draw / FPS VM 3,06; glow +0 draw,
+1,2 MB VRAM, FPS 2,79 (é o efeito caro no llvmpipe; em GPU real
a cadeia de mips é barata, e Baixa/interruptor desligam);
partículas +1 draw/+40 primitivas; feixes +1 draw. VRAM da sala
54,8 → 63,6 MB (texturas dos bakes +4,7 MB, glow ~+1,2 MB) —
registrado como custo consciente. Zip 21,20 → **21,62 MB**
(teto 25 ✓). Suíte headless: **142 OK / 6 FALHOU** (141/6 da G +
check novo `TESTE_FASE_H_BELEZA`; as 6 são as pré-existentes C/D).
`--teste-menu` completo OK. Medição no notebook do Lukas e
aprovação visual (oficiais, rim, glow) pendentes dele.

Correções do avaliador da Fase H (2026-12-27, mesma cópia):
números do implementador reproduzidos ao dígito (sala 168 draw /
111.910 primitivas / VRAM 63,6 MB; cozinha 276 / 112.616 /
64,0; menu 279 / ~82,1k / 46,2; suíte 142/6; `--teste-menu` OK).
**Bakes estavam sem mipmap e sem compressão VRAM** (cintilavam de
longe, ripa salpicada, e inflavam a VRAM): os 12 imports de
`materiais_h/` agora são compressão VRAM (S3TC) + mips — VRAM da
sala 63,6 → **61,1 MB**, menu 46,2 → 43,8, leitura igual ou mais
limpa de longe. **Partícula lia como quadrado duro** no vapor/
respingo: alfa radial gerado em código (zero arquivo). **Fog não
segue mais o interruptor de efeitos** (é da F5; desligar efeitos
apagava o exterior e quebrava o check F5 com config salva
desligada). Config de efeitos corrompida/tipo errado cai no
padrão ligado (só bool de verdade desliga). Blob só com o
personagem visível em cena (sem sombra órfã da visita entre
eventos). `--qualidade=baixa` de medição agora vale pra quem
consulta o nível (Baixa desliga efeitos também no `--medir`:
sala Baixa 131 → 129 draw, FPS VM 4,62 → 4,96). Julgamento do
custo: VRAM total ~61 MB é troco perto dos 1,78 GB compartilhados;
o custo real é banda do glow (−10% FPS na VM por software) —
interruptor + Baixa bastam, sem exigir corte de bake; medição no
notebook do Lukas segue pendente pra decidir o padrão.

## Fase I — Ambiente externo vivo + condomínio (Lista 2, 2026-12-27)

Implementação na cópia `lista2/` (snapshot antigo da lógica;
integração/rebase no principal depois). Módulos novos:
`exterior_vivo.gd` (diorama+condomínio+rua+vida barata),
`rota_condominio.gd` (grafo da visita) e
`diretor_cutscene.gd` (abertura/fim de dia). Alterados pra
rebase: `main.gd` (criação pre/pos G6, checks, vistas,
`--medir=exterior`, flags `--exterior-off`/`--cutscene-off`/
`--cutscene`), `direcao_luz.gd` (ouvintes de hora, fog
16→95 m, lua fraca legível), `visita_evento.gd` (spawn na
portaria, grafo, watchdog), `menu.gd` (1ª vista = exterior do
condomínio atrás do letreiro), `beleza_visual.gd` (partículas
internas 56→44 pra dividir o teto), `player.gd` (clamp até a
área comum/portaria, sem rua), `leveza_estrutural.gd` (longe
da porta no quadrante sudoeste o interior atrás da fachada
não desenha).

- **I1 Hora em pacote só**: `direcao_luz.aplicar_hora` agora
  avisa ouvintes registrados com o quadro interpolado; o
  exterior recebe céu/sol/ambiente/fog/janelas juntos e deriva
  o fator `noite` pro uniform dos shaders. Fog começa em
  16 m (depois da diagonal do apartamento) e termina em 95 m
  (camada longe dissolve); noite com lua fraca (sol 0,12,
  ambiente 0,16) pra fachada ler sem lavar o interior.
- **I2/I5 Diorama + condomínio moldura**: geometria em código
  mesclada por direção (sul/norte/oeste/leste/sempre, pra G5
  cortar atrás da parede) × tipo, vertex color com AO falso
  na base. Perto (8–15 m, projeta sombra): blocos vizinhos com
  caixa d'água/antena/varal/AC. Média (20–45 m): 13 blocos
  pastel. Longe (50–90 m): 13 blocos no fog. Bloco da mãe com
  2 andares de fachada (sem interior vizinho), casca do térreo
  com vãos reais de janela/porta + fechamento só de longe (o
  bloco não flutua quando o interior não desenha), portaria
  com guarita/grade/placa, corredor coberto até a porta 101,
  escada externa mínima, área comum (bancos, quadro AVISOS,
  árvores, postes, canteiro), placas BLOCO A/101/PORTARIA/
  AVISOS/ÔNIBUS. Exterior antigo (`exterior.glb`) e cerca
  oeste/sul removidos antes da fusão G6 (a fusão coleta filhos
  do main sem checar `visible` — esconder não basta).
- **I3/I4 Vida barata + rua**: 386 janelas MultiMesh (por
  direção) acendendo à noite por uniform com limiar por
  instância; 9 nuvens lowpoly derivando; bando de 7 pássaros
  (2 quads cada) cruzando de tempos em tempos; varais com
  vento no shader de vértice (árvores idem); antenas piscando;
  gato sentado no muro sul. Rua sul: muro, calçadas, asfalto
  com faixa, postes emissivos com poça falsa em disco de alfa
  radial, ponto de ônibus, 2 carros caixinha em loop com
  farol/lanterna emissivos + blob. Materiais do exterior: 7
  (pastel vertex color, janelas, folhagem/vento, nuvem, alfa,
  emissivo, Label3D das placas). Partículas: 44 internas +
  12 folhas na área comum = **56** (teto 60).
- **I6 Visita nasce do condomínio**: grafo autoral AStar3D
  (15 nós, 17 arestas; aresta da porta desabilita com a folha
  fechada), slots reserváveis com expiração (porta/assento) e
  watchdog (replaneja 1×, depois desiste gracioso). Campainha
  vira interfone da portaria: NPC nasce fora do portão,
  profissional vem pelo corredor e conversa na porta,
  faz-tudo só entra com `tocar_campainha(id, true)` (serviço
  pedido), amigo/parente atravessa a área comum, entra, faz
  ronda pelos nós, senta e volta; saída/desistência voltam
  até a portaria e despawnam. 1 visita por vez, NPC sob
  demanda e biblioteca de animação do G7 intactos; balão é o
  placeholder existente (`…`), sem diálogo definitivo.
  Paciência 25→45 s (inclui a vinda da portaria).
- **I7 Menu + cutscene leve**: menu abre no exterior do
  condomínio atrás do letreiro (vistas internas seguem na
  rotação). Diretor próprio sem addon/vídeo: abertura do dia
  8 s e fim de dia 6 s, câmera por âncoras na rota real
  (portaria→corredor→hall→cama e volta) com véu cobrindo a
  travessia da porta, letterbox, legenda DIA N/FIM DO DIA N,
  balão placeholder com typewriter que **pausa** timeline e
  câmera (toque completa, toque avança), skip por
  `seek(duracao, true, true)` aplicando o estado final sem
  disparar o evento do meio, relógio da lógica pausado
  durante a cena (sem `get_tree().paused`: filho/gato/exterior
  seguem vivos). Liga nos sinais `dia_comecou`/`dia_terminou`
  da cópia; em suíte/screenshot/medição nasce desligado
  (`--cutscene` força). **Save do fim de dia é gancho da
  cópia**: `user://save_fim_dia.json` (dia/hora/leitura) +
  layout via `salvar_layout`; na integração, trocar só o
  corpo de `diretor_cutscene._salvar_gancho()` pelo save final
  da lógica do principal.

Orçamento exterior medido (check `TESTE_FASE_I_EXTERIOR`):
**10.115 tris** (teto 30 mil), **28 draw calls na pior
moldura** (teto 35; 38 somando todas as direções), **7
materiais**, **386 janelas** (200–400), partículas totais
**56** (teto 60), 1 luz com sombra. Medição VM 1280×720
(llvmpipe, antes = base Fase H): sala 168 → **189** draw /
116,3k primitivas; cozinha 276 → **297** / 125,9k; menu 279 →
**médio 187, máx 302** (vista exterior barata; máx é vista
interna da rotação) / 42,5k; exterior (área comum) **94**
draw / 33,6k. Pior cômodo (cozinha 297) abaixo do teto de
350; primitivas da cozinha sobem com o diorama norte/oeste +
passe de sombra da camada perto — registrado. Zip 21,62 →
**21,87 MB** (teto 25 ✓). Suíte headless: **145 OK / 6
FALHOU** (142/6 da H + 3 checks novos da I; as 6 são as
pré-existentes da lógica antiga). `--teste-menu` completo OK.
Fotos em `../fotos-fase-i/` (antes/depois do menu, exterior/
janela/porta às 8h/17h30/21h30, área comum, abertura, fim de
dia, visita na porta). Pendentes: medição no notebook do
Lukas, aprovação visual e integração/rebase no principal
(save final, sinais da lógica nova).

Correções do avaliador da Fase I (2026-12-27, mesma cópia):
**placas Label3D com `font_size` variado geravam um atlas de
fonte por placa** (+9,7 MB de textura / VRAM da sala 73,1 MB
no A/B `--exterior-off`); fonte única 64 + `pixel_size`
escalado e fundo claro mesclado no emissivo — VRAM da sala
**64,4 MB**, texturas 34,0 MB, BLOCO A/101 legíveis (BLOCO A
subiu pra cima da laje do corredor). **Material das
partículas era o 8º do exterior** (o check não contava a
partícula): folhas usam o pastel compartilhado e o check
conta o material da partícula — 7 materiais de verdade.
Draw da pior moldura agora inclui o passe de sombra:
**31** (teto 35), tris **10.149**. Casca do térreo ganhou
rodapé escuro e vidro do fechamento escuro com caixilho (o
bloco lia flutuando / vão lia buraco pro céu na foto do
exterior). Grade da portaria com passagem central (a visita
atravessava as barras). Visita esperando a folha fechada
não trava mais: entrando desiste em 15 s e volta pra
portaria, saindo abre a porta ela mesma. Cutscene: painel
de leitura da lógica escondido durante o fim de dia e
restaurado no fim/skip (ficava por cima da cena), HUD
(prompt/ajuda) fora da cena, balão do fim de dia no
exterior do bloco (em 0,45 a câmera estava colada na
folha). Checks I reforçados: placas/fechamento, amigo via
área comum × profissional sem, relógio pausado + mundo
vivo no `OK`, skip com balão aberto, save gancho lido de
volta, painel some/volta. Primitivas da cozinha (125,9k,
com passe de sombra) acima do teto de 120k de cena visível
ficam como **ressalva registrada**: draw 297 < 350, tris do
exterior 10,1k de 30k, e a medição no notebook é o portão
real. Fotos refeitas: exterior 8h, área comum, porta 21h,
menu, abertura, fim de dia.

## Fase J — Pedidos das filhas (Lista 2, 2026-12-27)

Portada da cópia isolada pra integração F–I sobre a lógica
final. Módulo próprio `pedidos_filhas.gd` (J1+J2+J3) ligado
nas APIs finais — decisões do porte:

- **Dinheiro**: `logica_dia.saldo` (inteiro). Preços
  **placeholder** com centavos (cartazes: leite 4,99, pão
  0,99, refrigerante 6,99, arroz 19,99, feijão 7,99; resto
  inventado pra fluxo) debitam arredondados pro inteiro mais
  perto (10,97 → 11). Balanceamento é depois (tabela
  `CATALOGO`).
- **Estoque**: não há API de estoque na lógica final — menor
  adaptação honesta. Id que já existe na `cozinha_rotina`
  (leite/suco/iogurte/queijo/ovo/fruta/proteina/legume)
  repovoa o item de verdade: porções += 2 por unidade (o item
  nasce com 2) e item consumido/escondido volta pra geladeira
  na origem, cru e visível. Id novo sem item visual
  (refrigerante/pao_frances/arroz/feijao) fica num ledger
  mínimo `_estoque_extra` persistido no save.
- **Save**: padrão `estado_save()`/`aplicar_estado_save()` da
  campanha — chave `pedidos` (roupa do filho + ledger) no
  `save_campanha.gd`; porções e saldo persistem pelas chaves
  rotina/lógica. Save anterior à J (sem a chave) carrega
  normal. Salvar no meio da ida é recusado com motivo;
  carregar/novo dia cancela ida presa (`cancelar_ida()`).
- **Tempo**: o relógio do dia **pausa a ida inteira**
  (`logica.set_process(false)`); filho/gato ficam em casa
  parados e a casa sai de cena (oculta). Cobrar minutos da ida
  não foi decisão deste porte — se um dia custar, cobrar em
  `tempo_ida_terminou()` via `logica.avancar_minutos_jogo`.
- **Modal**: módulo PAUSABLE (pausa/leitura congelam
  táxi/fade/espelho, correção D); Esc com painel de compra
  aberto fecha o painel antes de abrir a pausa. Chamar táxi
  recusa com visita na casa, telefone/escolha/canal ativos,
  filho no colo ou mãos ocupadas, com aviso do motivo.

- **J1 roupa do filho**: E perto dele gira 6 variantes
  (mostarda original, azul liso, xadrez vermelho, listrado
  verde, bolinhas rosa, roxo liso), expressão reage (feliz de
  dia, manhoso à noite), escolha persiste no save da campanha.
  `filho.glb` não tem surface Roupa: shader só na `Corpo` com
  guarda por paleta+altura-mundo — cabelo/pele/rosto intactos.
  API no filho final (`trocar_roupa`/`trocar_roupa_proxima`/
  `roupa_atual`/`roupa_indice`/`material_roupa`), sem regredir
  o `esperando_mae` da correção D.
- **J2 espelho do banheiro**: cópia espelhada atrás do vidro,
  sem render target, pose osso a osso + expressão (uv) + roupa
  sincronizadas, recorte no retângulo do espelho por discard.
  Só ativa com espelho fechado, câmera no banheiro e
  personagem perto (mãe e filho); longe/aberto some. Cópias
  nascem lazy na primeira aproximação. Custo medido na
  integração: **+7 draw máx / +11,5k primitivas** ligado ×
  desligado (`--medir=espelho|espelho_sem`, flag
  `--espelho-off`). Ressalva visual: vão pescoço/ombro no
  reflexo da mãe e o filho só aparece da cabeça (espelho alto
  pra ele).
- **J3 Mercadão 2 Irmãos**: placa TÁXI na área comum chama o
  carro pela rua sul (E de novo dispensa), E no táxi = fade
  pra frente do mercado (ambiente à parte em (60,60), casa
  oculta), fachada/interior dos assets prontos
  (`assets/mercado/`, vidros sem sombra), 4 clientes de
  ambiente + operador sentado + empacotador em pé no caixa
  (elenco G7, idle/conversa/sentar), colisão por caixas.
  Compra: imagem+preço+contador 1–9, botão vermelho não /
  verde sim; sem saldo o verde bloqueia com aviso gentil.
  Caixa paga debitando `logica.saldo`, sair sem pagar é
  recusado, sair sem comprar/devolver tudo funciona. Volta no
  mesmo táxi, fade, entrada de casa, itens repovoados na
  geladeira/despensa + texto avisando.

**Leve manda**: mercado carrega **só ao chamar o táxi**
(threaded + `CACHE_MODE_IGNORE`, libera ao voltar); preload no
setup custava +11,2 MB de VRAM permanentes na casa e continua
proibido. Texturas do mercado com compressão VRAM + mipmaps
no import, `generate_lods=false` nos 3 GLBs. Medido na
integração (VM llvmpipe, 1280×720, Alta forçada): sala
**202 draw, 117,1k primitivas, VRAM 57,9 MB, texturas
26,0 MB** — texturas idênticas aos 26,0 MB pré-J (mercado não
residente ✓; VRAM +2,1 MB sobre os 55,8 pré-J são placa
TÁXI/UI/fundo do espelho residentes, draw +2 da placa);
cozinha **309 draw** (teto 350 ✓), VRAM 58,3 MB; mercado
**146 draw, 145,2k primitivas, VRAM 63,5 MB, texturas
28,7 MB** (casa oculta). Zip do projeto com cache
**21,4 MB** (teto 25 ✓; receita do empacotamento, sem
`build/`/`.godot/editor`).

Checks: suíte `--teste-interacao` **172 OK / 0 FALHOU**
(169 F–I + 3 da J no fim da sequência, depois da Fase E);
`--teste-fase-j` OK (J1 persiste via `estado_save`, J2
liga/sincroniza/desliga, J3 ciclo completo
cancelar/sem-saldo/compra→caixa→volta→estoque+aviso/relógio
pausado); `--teste-menu` OK. Vistas:
`--screenshot=fase_j_roupa_filho|fase_j_roupa_azul|xadrez|listrado|bolinhas|roxo`,
`fase_j_espelho|fase_j_taxi_rua|fase_j_mercado_fachada|interior|compra|caixa`;
medição `--medir=mercado|espelho|espelho_sem`. Pendentes:
medição no notebook do Lukas, aprovação visual (espelho),
balanceamento de preços.

**Fechamento Lista 2 (2026-12-27):** correções da avaliação J
reaplicadas nesta integração sem regredir o porte
(saldo/estoque/save): guarda da roupa do filho só por paleta
(fonte + espelho), posição dos ossos da cópia do espelho =
repouso a cada sync (cabeça conectada ao tronco; filho só
cabeça é geometria do espelho alto, ressalva), fundo do
espelho gateado por câmera no banheiro, colisão no vão da
porta do mercado, Esc no caixa só fecha o painel (não devolve
a cestinha), E na placa entra no táxi quando ele chega
(dispensar só a caminho), dispensar/cancelar solta o preload
threaded, fade invisível fora do fade, UI solta o atlas de
produtos ao fechar, check de nomes únicos J1 real e
`await _testar_visoes()` com `await _validar()` no `_ready`
(sem o segundo await a sequência de interação começava no
meio do validar: 152 OK/20 FALHOU medido e corrigido).
Validação final (VM llvmpipe, 1280×720, Alta): suíte
`--teste-interacao` **172 OK / 0 FALHOU**, `--teste-fase-j`
J1/J2/J3 OK, `--teste-menu` OK; `--medir` sala **200 draw
(máx 201), 117,1k primitivas, VRAM 57,9 MB, texturas
26,0 MB**; cozinha **308 draw** (teto 350 ✓), 127,1k,
VRAM 58,3/texturas 26,4; mercado **145 draw**, 145,2k,
VRAM 61,5/texturas 28,7 (casa oculta); espelho **61 draw
médio (máx 63), 38,2k** × sem espelho **56 draw, 29,5k**
(custo do reflexo: ~+5–7 draw, +8,7k primitivas, texturas
iguais). Entrega: zip do projeto + executáveis Windows/Linux
em `your_files/`; fotos em `your_files/mainha-lista2-fotos/`.
Ressalvas: medição no notebook do Lukas, aprovação visual,
preços placeholder, minutos da ida (relógio pausa), zip sem
cache (~10,2 MB) é opção dele.

**Integração final com bugfixes (2026-12-27):** os 5 fixes acima
foram portados função a função do projeto principal para esta
cópia Lista 2 (a entrega anterior das 07:26 BRT tinha saído sem
eles), preservando os hunks só-Lista 2 (throttles de leveza,
`limites_mundo`/espelho no player, NPC sob demanda + grafo da
portaria, Fases F–J). Adaptação única: a visita nasce na
portaria, então o desvio do sofá roda sobre os trechos do grafo
e os nós internos saíram de dentro do sofá. Suíte
`--teste-interacao` headless: **172 OK / 0 FALHOU antes →
173 OK / 0 FALHOU depois** (só o `TESTE_BUGFIX_2026_12_27` a
mais; `dist_camera=1,3`, `braco_parede=0,4`). Fotos em
`your_files/mainha-bugfix-fotos/` (mesa vazia, visita fora do
sofá, câmera 3ª perto). Entrega reempacotada: zip do projeto
(com `.godot/imported`, sem `build/`) + executáveis
Windows/Linux em `your_files/`, validada descompactando do zero.

**Integração colo × câmera (2026-12-28):** duas frentes sem
conflito de arquivo — colo (`filho_npc.gd`, `logica_dia.gd`,
`casa_interativa.gd`: física do filho não roda no colo,
âncora no peito do modelo, vassoura fora da passagem do
corredor; check `TESTE_COLO_ANDAR`) e câmera (só
`player.gd`: translação interpolada entre passos de física,
FOV 78 cravado na 3ª). Ressalva da câmera confirmada na
integração: o filho ancorava na posição da física e o
modelo renderiza interpolado (até ~2,7 cm atrás), então o
offset filho–modelo oscilava andando. Ajuste mínimo:
`player.posicao_renderizada()` expõe a posição interpolada
e a âncora do colo usa ela (gameplay/colisão seguem na
física). O `TESTE_COLO_ANDAR` mede o offset a 45 fps no fim
da cadeia de `_process`: **0,290/0,290 m** (constante =
`COLO_DISTANCIA`), asserção travada. Falha fora das frentes
investigada sem mascarar: `TESTE_FECHAMENTO_D_EXPECTATIVAS`
(org=83 nas rodadas do colo, 75 na suíte completa) não era
sorteio nem regressão — a organização ganhou termos novos
(tigela vazia −5, quebra do dia 2 −8, mancha −4, louça na
pia) e o estado vazado decidia o limiar; pré-condição do
check agora limpa a casa de verdade e cria 2 dívidas
próprias (org 82 pendente → 100 cumprida, limiar intacto),
com `EXPECTATIVAS_DEBUG` se voltar a falhar. Suíte
canônica `--teste-interacao` headless: **216 OK / 2 FALHOU**
antes (EXPECTATIVAS + um `TESTE_FASE_C_C5_C6_C7`
intermitente de mira, com `C6_DEBUG` novo pra próxima
ocorrência) → **218 OK / 0 FALHOU** depois; Fase D isolada
38/38. Fotos em `your_files/mainha-colo-camera-fotos/`
(frontal esconde o filho atrás dela — encenação antiga da
vista; lateral mostra o apoio). Builds Windows/Linux +
zip do projeto sem cache reexportados em `your_files/`.
