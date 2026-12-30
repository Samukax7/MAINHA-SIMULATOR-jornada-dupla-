# NPCs de visita — elenco do evento da campainha

Elenco composto em 2026-12-26 a pedido do Lukas. Desde a mesma
noite eles **entram no jogo pelo evento da campainha**
(`visita_evento.gd`, tecla 1): NPC aleatório na porta, aviso
vermelho ATENDA A PORTA; policial/bombeiro/carteiro conversam na
porta e vão embora, faz-tudo e visitas comuns entram, conversam,
fazem ronda, sentam e vão embora.

## O elenco (12)

| id | quem | altura |
|---|---|---|
| `policial_m` / `policial_f` | policial PMSE, farda azul-petróleo, bolsos/brasão/tarjeta, quepe | 1,72 / 1,62 m |
| `bombeiro_m` / `bombeiro_f` | bombeiro, roupa preta de aproximação, faixas amarelo-prata-amarelo, capacete vermelho | 1,72 / 1,62 m |
| `carteiro_m` / `carteiro_f` | carteiro Correios, camisa amarela/ombros azuis, calça/boné/bolsa azuis | 1,72 / 1,62 m |
| `faztudo_m` / `faztudo_f` | faz-tudo/encanador, macacão jeans sobre camiseta, cinto de ferramentas | 1,72 / 1,62 m |
| `visita_m1`, `visita_m2`, `visita_f1`, `visita_f2` | pessoas comuns p/ visita aleatória | 1,72 / 1,62 m |

Detalhe completo (visual, acessórios, triângulos, API) em
[`elenco.json`](elenco.json) nesta pasta. Os `.blend` de origem ficam
fora do projeto, em `~/workspace/your_files/npcs/`; geração em
`~/workspace/blender/scripts/npcs_compor_base_rigada.py` +
`npcs_atlas.py` (regenerável mudando a tabela).

## O que cada GLB já traz

- **Rig Mixamo do Lukas preservado** (bases `npc_male_idle.fbx` /
  `npc_female_Idle.fbx` que ele mandou com rig em idle pose):
  masculino 41 ossos, feminino 65 com dedos completos, pesos
  originais. Origem no chão, altura real.
- **Animações:** `idle_visita` (loop, idle original dele), `walk`
  (loop, walk dele por sexo: `npc_male_Walking.fbx` 1,03 s nos
  masculinos, `female_npc_Walk.fbx` 1,0 s nos femininos, in-place
  com raiz detrendada; `npcs_walk_lukas.py`) e `conversa` (loop
  7,5 s, retarget do Talking__1 do Lukas — mesma ação da mãe e do
  filho). Os 6 que entram (faz-tudo + visitas) têm também
  `sentar` (loop 9,2 s, retarget do sentar de pernas cruzadas da
  mãe; `npcs_sentar_visita.py`). Receita em
  `~/workspace/blender/lib/retarget_mixamo.py`; geração em
  `~/workspace/blender/scripts/acoes_polimento_mainha.py`.
- **Rig restaurado (2026-12-26):** a composição original escalava
  head/tail dos ossos conectados um a um e embaralhava
  espinha/ombros (o idle sobrevivia, walk/conversa esticavam o
  corpo para ~2,8 m). Os ossos voltaram ao FBX base escalado e o
  `walk` foi refeito. Conferido em render: idle/walk/conversa
  anatômicos.
- **Rosto em textura:** material `Rosto_Textura`, atlas de **5
  células** embutido no GLB, na ordem
  `neutra, feliz, preocupada, brava, piscando`. O UV já vem assado
  na primeira célula (u 0..0,2), igual à mãe/filho.
- **Texturas refeitas (2026-12-28, pedido do Lukas):** antes o
  corpo era cor de vértice por osso dominante interpolada nos
  triângulos (faixas onduladas, distintivo borrão, fronteiras
  esfumaçadas) e o rosto tinha só 4 atlas p/ 12 NPCs (clara ×5 e
  média ×5 idênticos). Agora cada NPC tem atlas facial único
  (`<id>_<id>_rosto.png`, extraído do GLB pela Godot, 5 expressões, mesmo layout/UV de troca) e
  atlas corporal 512×512 (`<id>_<id>_corpo.png`) com ilhas por região
  (tronco/cabeça/braços/pernas) e uniforme brasileiro desenhado
  (PMSE azul-petróleo, bombeiro preto com faixa refletiva
  amarelo-prata-amarelo, Correios amarelo+azul, macacão jeans).
  Geração: `~/workspace/blender/scripts/npcs_gerar_texturas.py` +
  `npcs_aplicar_texturas.py`; .blend em `~/workspace/your_files/npcs/`
  (`<id>_texturas2026.blend`); prancha antes/depois em
  `~/workspace/your_files/mainha-npcs-texturas/`. Rig, pesos,
  acessórios e animações preservados; cor de vértice removida.
- Acessório como relevo simples preso ao osso. Desde a Fase G (Lista 2) os 12 GLBs são só corpo +
  acessório + rosto (~475–525 KB); as animações moram nas
  bibliotecas compartilhadas por sexo `animacoes_m.glb` /
  `animacoes_f.glb` e entram via `visita_evento.preparar_npc`
  (que reescreve as trilhas `Rig_Mixamo_Lukas/mixamorig_*` da
  biblioteca para `Rig_Mixamo_Lukas/Skeleton3D:mixamorig_*` —
  sem isso o NPC congela na pose de descanso).

## Como o evento instancia (visita_evento.gd)

```gdscript
var cena: PackedScene = load("res://assets/npcs/carteiro_f.glb")
var npc := cena.instantiate()
add_child(npc)
npc.global_position = posicao_na_porta  # fora, olhando p/ dentro
var tocador := _visita.preparar_npc(npc, "carteiro_f")
tocador.play("idle_visita")
# conversa (diálogo): API comum mãe/filho/NPC em res://conversa.gd
Conversa.tocar(npc)   # loop; Conversa.parar(npc) volta ao idle
```

- **Expressão:** reaproveitar `expressao_facial.gd` (o mesmo da
  mãe/filho) com `mapa_colunas = {neutra:0, feliz:1, preocupada:2,
  brava:3, piscando:4}` e `sem_piscar = [piscando]`; a troca é
  `uv1_offset.x = coluna / 5` (o componente já divide pelo tamanho
  do mapa) e o material do rosto é duplicado por instância, então
  duas visitas não vazam expressão uma na outra. Piscar automático
  vem de graça.
- **Andar:** `play("walk")` e mover o nó (raiz detrendada, sem
  root motion). Velocidade natural medida no apoio do pé:
  masculino ~1,40 m/s, feminino ~1,34 m/s; o evento anda a
  0,95 m/s e casa com `speed_scale` 0,68/0,71 no
  `visita_evento.gd`, sem patinar.
- **Sair:** `queue_free()` — nada de estado preso no modelo.
- Escolha aleatória de visita comum: sortear entre `visita_*` no
  `elenco.json` (campo `tipo == "visita_aleatoria"`).

## Walk do Lukas (aplicado em 2026-12-26)

Os FBX chegaram e entraram pelo retarget de
`~/workspace/blender/lib/retarget_mixamo.py`
(`npcs_walk_lukas.py`), substituindo o walk retargetado da mãe
nos 12 GLBs — nome continua `walk`, in-place, velocidade casada
no evento. De quebra, a trilha `walk` dos `.blend`, que estava
sem ação, foi refeita.

## Limites conhecidos

Acessórios são formas simples (boné lê um pouco capacete de perto)
e todos do mesmo sexo têm a mesma altura/proporção — a variação é
pele, rosto, cabelo, uniforme/roupa e acessório.
