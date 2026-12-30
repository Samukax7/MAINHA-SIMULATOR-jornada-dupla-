extends CharacterBody3D
## Jogador do apartamento: a mae anime nova do Lukas (rig Mixamo,
## sueter mostarda, rosto em textura) como
## personagem, com duas visoes alternaveis na tecla V (acao
## "alternar_visao" do InputMap):
## - Primeira pessoa: camera sobre a cabeca (1,45 m, altura dos
##   olhos da personagem de 1,60 m) e modelo oculto sem
##   operacao, para a cabeca nao obstruir a mira. Segurando/
##   gesticulando o modelo aparece com a cabeca encolhida
##   pelo osso: o braco entra no quadro (2026-12-29).
## - Terceira pessoa: camera um pouco acima e atras, num
##   SpringArm3D com colisao (mascara mundo+interativo), para nao
##   atravessar parede no apartamento apertado; distancia do
##   braco suavizada e translacao interpolada entre passos
##   de fisica no _process (ver constantes TP).
##   A personagem gira suavemente para a direcao do movimento.
## WASD + mouse, Shift corre, sem pulo de proposito (pe-direito
## 2,7 m). Controles vem do InputMap: remapeie la, nao aqui.
## Animacoes do Mixamo vem embutidas no mae.glb e sao misturadas
## numa AnimationTree montada em _ready: parado = idle, andando =
## walk, correndo (Shift) = correr (velocidade dos ciclos casada
## com a do movimento, ver VEL_NATURAL_WALK/CORRER), e por cima
## uma "acao" (sentar, preparar bebida, gestos) que entra/sai com
## mistura suave. Sentar toca antes a transicao sentar_transicao
## (Stand_To_Sit do filho, via retarget Mixamo). API:
##   jogador.tocar_animacao("sentar")   # loop ate parar/mover
##   jogador.tocar_animacao("negar")    # gesto: toca e volta
##   jogador.parar_animacao()
##   jogador.animacao_atual() / lista_animacoes()
## Tecla G toca o proximo gesto da lista (teste rapido);
## deitada nao toca (levantar tem transicao propria, E e a
## saida limpa) -- sentada/no vaso o gesto substitui o
## sentar e o main/casa restauram o estado no cancelamento.
## Deitada na cama (definir_deitada, chamado pelo main.gd): a
## origem fica no centro da cama, o modelo gira p/ cabeca ao
## norte e lado leste a leste, a camera de 1a pessoa vai p/ a
## cabeca no travesseiro olhando p/ cima (modelo visivel) e a de
## 3a enquadra a cama do lado oeste. Deitar/levantar sao acoes
## geradas por codigo sobre o rig (mae_deitar.py): nao ha FBX.
## Props na mao (Lista 3 K1/K14: celular ao atender/HUD e
## controle da TV) moram em props_mao.gd, filho do Jogador;
## aqui so o acoplamento minimo (criar no _ready).
## Bracos (item 2): camada procedural pose_bracos.gd sobre a
## arvore (segurar uma/duas maos, colo, alcancar alto) --
## anda segurando porque so os bracos sao sobrepostos; quem
## decide a pose e _pose_do_contexto() lendo quem esta
## carregando o que. API: definir_pose_bracos (manual, ""
## volta pro contexto), alcancar_alto(), pose_bracos_estado().
const PropsMao := preload("res://props_mao.gd")
const PoseBracos := preload("res://pose_bracos.gd")

signal visao_alternada(terceira_pessoa: bool)
signal animacao_terminada(nome: StringName)
## Parar por movimento/E ou substituicao por outra acao em
## tocar_animacao (nao fim natural do gesto): quem agenda
## sequencia (bocejo -> cama, pensando -> roupa, telefone)
## cancela por aqui. Sem isto a flag de quem agendou ficava
## presa quando outra acao tomava o lugar (soft-lock B/C).
signal animacao_cancelada(nome: StringName)
signal exaustao_mudou(nivel: float)

## Velocidades do apartamento de 60 m2: 1,6 m/s andando e
## 2,9 m/s correndo; o ciclo walk acompanha sem patinar.
@export var velocidade := 1.6
@export var velocidade_corrida := 2.9
@export var sensibilidade_mouse := 0.0022
## Reduzido pelo main.gd ao carregar mobilia (peca pesada = mais devagar).
var fator_velocidade := 1.0
## Fase D: logica_dia.gd reduz (colo, urgência, sono/estresse)
## sem brigar com o fator de mobília do main.
var fator_logica := 1.0
## main.gd liga enquanto o inventario esta aberto (mouse livre p/ clicar).
var inventario_aberto := false
## Correcao Fase D: pausa/leitura do dia sao modais de verdade.
## Alem do get_tree().paused (este no e PAUSABLE), esta flag
## bloqueia WASD/olhar/gesto mesmo se algo despausar a arvore.
var congelado_modal := false
var modo_touch := false  # HUD nova: joystick/camera touch
var _entrada_touch := Vector2.ZERO
## Controles (2026-12-28): L3 liga/desliga correr
## (controles_sistema.gd alterna); Shift/L3 segurado e a
## acao "correr" de sempre. Roda aberta: analogico direito
## e mouse escolhem o item, nao giram a camera.
var correr_travado := false
var roda_aberta := false
var terceira_pessoa := false
## Fase I: retangulo jogavel (x, z) — condominio cercado por
## padrao; gancho Fase J3 troca pelo retangulo do mercado
## durante a ida e restaura na volta (ver MERGE.md).
var limites_mundo := Rect2(-9.35, -6.25, 19.5, 12.7)
var deitada := false  # na cama: camera/modelo em modo deitada
var _yaw_cama_deitada := 0.0  # yaw da cama (cabeca ao norte dela)

const ALTURA_OLHOS := 1.45      # camera 1a pessoa, sobre a cabeca
## 3a pessoa (Lukas, 2026-12-27: "muito longe e mal
## posicionada, dificulta a locomocao"): era 2,35 m atras com
## pivo a 1,58 + elevacao 0,32 (camera a ~1,90 m, ela pequena
## no meio e o comodo apertado virando parede). Agora perto e
## sobre o ombro: 1,45 m atras, pivo na altura dos olhos,
## elevacao curta e deslocamento lateral leve -- ela ocupa
## menos tela, o chao a frente le melhor e o SpringArm (mesma
## mascara/margem) encurta menos nas paredes. FOV abre um
## pouco so em 3a (72 -> 78) p/ ler comodo pequeno; 1a pessoa
## e o toggle V ficam intactos.
const ALTURA_PIVO_TP := 1.50    # pivo da camera em 3a pessoa
const DISTANCIA_TP := 1.45      # comprimento do SpringArm em 3a
const ELEVACAO_TP := 0.16       # camera um pouco acima do pivo em 3a
const LATERAL_TP := 0.32        # sobre o ombro direito em 3a
const FOV_1A := 72.0
const FOV_3A := 78.0
## Doom x peso (Lukas, 2026-12-28: "a mae esta andando
## estranho em primeira pessoa, como se estivesse travando
## a cada passo; faz o efeito de visao em primeira pessoa
## do Doom, que parece deslizar fluido, e na terceira
## pessoa da o peso"). Nao havia head-bob aqui: o que
## quebrava o deslize em 1a era (a) o tremor+respiracao da
## logica_dia (_atualizar_corpo) escrevendo h/v_offset a
## ~2 Hz com amplitude ate 0,028 m -- frequencia de passo,
## lido como travada a cada passada; (b) o FOV por comodo
## da beleza_visual (64-74, lerp 2,6/s) valendo so em 1a,
## zoomando a cada porta; (c) olho rigido no corpo
## interpolado, herdando snap de chao/scraping em movel
## sem nenhum filtro, e aceleracao linear seca (18 m/s2
## com quina). Correcao, so neste arquivo:
## - 1a pessoa desliza: olho suavizado no tempo de render
##   (exponencial, sem overshoot; horizontal responsivo,
##   vertical mais filtrado p/ absorver degrau/snap),
##   FOV 72 cravado igual ao 78 da 3a, tremor atenuado a
##   20% (sobra um fio de exaustao, sem sacudir o passo).
##   Sem bob novo: Doom e velocidade constante e olho
##   estavel. Atraso do olho andando ~7 cm, correndo
##   ~12 cm, sempre dentro da capsula (raio 0,22).
## - 3a pessoa com peso: aceleracao do corpo exponencial
##   mais lenta (arranca/para/vira com inercia, sem quina
##   nem lungada), pivo da camera com lag controlado
##   sobre a translacao ja interpolada (sem o judder que
##   a suavizacao antiga tinha, porque o alvo agora e
##   continuo) e giro do modelo um pouco mais pesado.
##   SpringArm/teto do braco/excursao/colo/V intactos.
## O lugar limpo do tremor e a logica_dia escalar na
## fonte; aqui atenua porque o _process do player
## (prioridade 40) roda depois do dela (0) e a frente
## desta correcao e so o player.gd.
const TAXA_GLIDE_1A := 24.0     # /s, olho horizontal em 1a
const TAXA_GLIDE_Y_1A := 10.0   # /s, olho vertical em 1a
const TAXA_PIVO_TP := 18.0      # /s, lag do pivo em 3a
const TREMOR_FATOR_1A := 0.20   # fracao do tremor em 1a
const TREMOR_FATOR_TP := 0.35   # fracao do tremor em 3a
const ACEL_1A := 16.0           # /s exponencial, corpo em 1a
const ACEL_TP := 10.5           # /s exponencial, corpo em 3a
## 3a pessoa encostada na parede (corredor/banheiro): se o
## SpringArm encurtar abaixo disso a camera esta colada na
## cabeca e o modelo tampa a tela -- oculta ate afastar.
## Sentada/deitada e 1a pessoa nao entram nessa regra.
## Histerese (Lukas, 2026-12-27: "camera muito instavel na
## terceira pessoa"): limiar unico fazia o modelo piscar
## quando o braco pairava em ~0,60 na beira de parede/movel.
const LIMIAR_OCULTAR_MODELO_TP := 0.55
const LIMIAR_MOSTRAR_MODELO_TP := 0.72
## Estabilizacao da 3a pessoa (mesmo relato): o SpringArm3D
## sobrescreve a posicao local dos filhos p/ (0, 0, hit) a
## cada frame de fisica -- o offset sobre o ombro
## (LATERAL/ELEVACAO) nunca valia, a camera ficava morta
## atras da cabeca, e na transicao do V o _aplicar_visao
## zerava o z todo frame: ela so recuava num solavanco
## quando a transicao assentava. Alem disso o hit_length
## cru pula 1,45 <-> 0,4 num frame ao passar beira de
## parede/movel (mascara mundo+interativo) e o FOV 78 era
## desfeito pelo FOV por comodo da beleza_visual (64-74).
## Correcao em _atualizar_camera_terceira (_process, depois
## da fisica): distancia do braco suavizada assimetrica
## (entra rapido p/ nao clipar, sai devagar), rotacao rigida
## (mira nao nada), offset lateral/elevacao aplicados de
## verdade e FOV da 3a reafirmado todo frame.
## Translacao (Lukas, 2026-12-28: "fisica da camera estavel
## em terceira e fluida em primeira"): o corpo anda na
## fisica de 60 Hz e o render do notebook roda em outra
## taxa -- a 45 fps entram 2,1,1 passos de fisica por frame
## desenhado e a camera rigida no corpo alternava
## 0,053/0,027/0,027 m por frame andando reto (velocidade
## aparente 2,4/1,2 m/s = judder; medido em
## your_files/mainha-camera-fisica). A suavizacao exponencial
## do pivo (18/s) so amortecia isso na 3a e somava atraso.
## Agora a translacao e INTERPOLADA entre os dois ultimos
## passos de fisica com a fracao do motor
## (Engine.get_physics_interpolation_fraction, valida mesmo
## com a interpolacao global do projeto desligada -- ligar a
## global mexeria em tudo que se move no _process: cutscene,
## portas, NPCs). Vale p/ camera 1a e 3a e p/ translacao do
## modelo (senao ela treme em relacao a camera na 3a);
## rotacao/yaw/pitch seguem rigidos do mouse. Atraso maximo
## de 1 passo de fisica (16,7 ms), sem elastico.
## Deitada intacta (origem e a cama, nao o corpo).
const ATAQUE_BRACO_TP := 22.0        # /s, parede chegando
const LIBERACAO_BRACO_TP := 5.5      # /s, espaco abrindo
## Teto de velocidade do passo da distancia (Lukas,
## 2026-12-28: "camera estranha, como se estivesse
## pulando"): o hit do raio e binario na beira de
## parede/movel (1,45 <-> ~1,0 num frame) e a exponencial
## de ataque fechava 67% do salto num frame de 50 ms do
## notebook fraco = lungada de ~30 cm. O teto nao muda
## ajuste fino (salto pequeno segue a exponencial), so
## limita salto grande a deslize rapido; custo: ao girar
## p/ parede a camera pode ficar alem dela ~0,1 s a mais.
const VEL_MAX_BRACO_ENTRA_TP := 3.0  # m/s, encurtando
const VEL_MAX_BRACO_SAI_TP := 1.7    # m/s, afastando
## Teto/chao da 3a pessoa (prova visual 2026-12-27): o offset
## gira com o pivo, entao olhar p/ baixo (pitch -60) jogava a
## camera a 2,79 m, dentro da laje (pe-direito 2,7) = tela
## cinza solida, e olhar p/ cima (pitch +75) descia a 0,15 m
## do chao. O _pitch NAO e clampado (mira E e 1a pessoa
## intactas, rotacao da camera idem): em
## _atualizar_camera_terceira o offset inteiro (distancia,
## lateral e elevacao) encolhe suave ao longo do braco ja
## liberado pelo SpringArm quando a excursao vertical passa
## do inicio, saturando no maximo -- camera entre ~0,35 e
## ~2,45 m do piso, sem salto (derivada continua no inicio)
## e sem tocar o enquadramento normal (pitch -25..+45).
const EXCURSAO_INICIO_CIMA_TP := 0.80  # comeca a encolher
const EXCURSAO_MAX_CIMA_TP := 0.95     # camera <= ~2,45 m
const EXCURSAO_INICIO_BAIXO_TP := 0.95
const EXCURSAO_MAX_BAIXO_TP := 1.15    # camera >= ~0,35 m
## Velocidade natural do ciclo walk da mae anime: pe percorre
## ~0,65 m p/ tras na fase de apoio do ciclo de 0,97 s (medido no
## FBX do Lukas, ja in-place) = ~1,1 m/s sem patinar.
const VEL_NATURAL_WALK := 1.10
## Velocidade natural do ciclo correr (Running.fbx do Lukas, rig
## da mae): pe recua ~0,46 m em ~0,17 s de apoio = ~2,76 m/s,
## colada nos 2,9 m/s do Shift.
const VEL_NATURAL_CORRER := 2.76
## Ciclo andar_cansada (Running_Tired do Lukas, trecho inicial
## detrendado): ~0,83 s, quadril viajando ~1,06 m no ciclo.
const VEL_NATURAL_CANSADA := 1.22
## A partir daqui a marcha vira andar_cansada (mesmo limiar em
## que o rosto vira "cansada" em expressao_facial.gd).
const LIMIAR_CANSADA := 0.35
## Acoes em loop (ficam ate parar_animacao ou o jogador mover);
## o resto da biblioteca e gesto one-shot: toca e volta pro idle.
const ANIMACOES_LOOP := ["idle", "walk", "correr", "sentar",
    "preparar_bebida", "mudar_peso", "idle_visita",
    "idle_visita_masculino", "deitar", "conversa",
    "falar_telefone", "andar_cansada",
    # FBX novos do Lukas (2026-12-29): dancas p/ TV (loop de
    # 1 min do tv_danca_desenho chama tocar_animacao direto),
    # sentado_idle/digitar sao o clip do estado sentar (abaixo)
    "danca_belly", "danca_silly", "sentado_idle", "digitar"]
const GESTOS := ["reconhecer", "brava", "irritada", "confiante",
    "dispensar", "feliz", "concordar_forte", "concordar",
    "concordar_devagar", "desviar_olhar", "suspiro_alivio",
    "ironica", "negar", "pensativa", "pegar_objetos",
    "nao_filho", "pensando", "bocejo", "abrir_coisas",
    "danca_belly", "danca_silly"]
## One-shot que SEGURA a pose final em vez de voltar pro idle:
## queda_colapso (Golf_Pre-Putt ate o quadro 170, Final 1) fica
## curvada/de joelhos ate parar_animacao()/mover/encerrar da
## cutscene. Loop linear repetiria a queda, por isso nao entra
## em ANIMACOES_LOOP.
const ANIMACOES_SEGURAR_FIM := ["queda_colapso"]

var gravidade: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _yaw := 0.0                 # direcao do olhar (corpo acompanha)
var _pitch := 0.0
var _transicao := 0.0           # 0 = primeira pessoa, 1 = terceira
var _pivo_ultimo := Vector3.ZERO  # pivo suavizado da 3a (lag)
var _olho_suave := Vector3.ZERO   # olho deslizado da 1a pessoa
var _olho_pronto := false         # _olho_suave valido
var _pos_fisica_anterior := Vector3.ZERO  # corpo no passo -1
var _pos_fisica_atual := Vector3.ZERO     # corpo no passo atual
var _pos_fisica_pronta := false
var _dist_suave := 0.0           # distancia suavizada do braco (3a)
var _cam_suave_pronta := false   # _pivo_ultimo/_dist_suave validos
var _cam_snap := false           # teleporte/toggle: sem deslizar
var _frac_colisao_cam := 1.0     # fracao do offset 3a sem parede
var _arvore: AnimationTree      # mistura idle <-> walk
var _mistura := 0.0             # 0 idle, 1 walk, 2 correr
var _escala_walk := 1.0         # velocidade do ciclo walk
var _escala_correr := 1.0       # velocidade do ciclo correr
var _proxima_acao := &""        # sentar apos a transicao
var _animacao_congelada := false  # testes/screenshots seguram a pose
var _tocador: AnimationPlayer     # biblioteca dentro do mae.glb
var _acao_atual := &""            # sentar/preparar_bebida/gesto
var _acao_mistura := 0.0          # 0 = idle/walk, 1 = acao
var _acao_alvo := 0.0
var _acao_tempo := -1.0           # resto do gesto one-shot (-1 loop)
var _gesto_indice := -1           # tecla G gira pelos gestos
var nivel_exaustao := 0.0         # 0..1 (logica do MVP alimenta)
var _no_walk: AnimationNodeAnimation
var _no_correr: AnimationNodeAnimation
var _pose_bracos: Node3D     # pose_bracos.gd no Skeleton3D
var _pose_manual := &""      # API/screenshot; "" = contexto
var _modelo_escritorio := false  # K43: visivel em 1a sentada no PC
## Braco em 1a pessoa (Lukas, 2026-12-29: "eu ainda nao
## vejo o braco em primeira pessoa"; Lista 7 B0: reusar
## modelo/IK, sem mao flutuante nem malha nova, discreto
## sem operacao). Durante operacao/gesto/segurando o modelo
## inteiro aparece em 1a (a pose_bracos ja posava os bracos,
## so faltava desenhar) e a CABECA encolhe pelo osso
## (escala ~0, suave) p/ nao tampar a mira -- a malha v6 e
## fundida por material, cabeca nao separa por surface, e
## near plane maior cortaria antebraco/bancada junto.
## Sem operacao volta tudo: modelo oculto, cabeca normal
## (espelho/menu/camera livre/cutscene leem o modelo de
## fora e nunca veem cabeca encolhida: guardas em
## _atualizar_braco_primeira). Trocar V no meio do gesto:
## a cabeca cresce de volta conforme a transicao recua
## (0,18 -> 0,55), sem pop nos dois sentidos.
var _esqueleto_mae: Skeleton3D
var _osso_cabeca := -1
var _cabeca_escala := 1.0  # escala atual aplicada ao osso
var _bracos_1a := false    # operacao/gesto/segurando agora
const CABECA_ESCALA_1A := 0.01
const NEAR_NORMAL := 0.05   # main.tscn Camera3D near
const NEAR_ESPELHO_1A := 0.24
var _irmaos_pose := {}       # modulos irmaos (sob demanda)
var _roupa_indice := 0            # cor/padrao atual (guarda-roupa)
var _mat_roupa: ShaderMaterial    # shader SO da surface Roupa

## Roupas da mae trocaveis no guarda-roupa: a malha tem surfaces
## separadas por material (Roupa / Cabelo / Pele / Rosto_Textura,
## separacao em mae_separar_roupa_cabelo.py depois que o Lukas
## notou a troca afetando o cabelo). O shader entra SO na surface
## Roupa e ainda guarda por distancia da paleta do sueter/meias:
## cabelo, pele e rosto nunca sao repintados.
const ROUPAS := [
    {"nome": "mostarda original", "modo": 0,
     "a": Color(0.84, 0.57, 0.17), "b": Color(0.70, 0.45, 0.11),
     "meia": Color(0.16, 0.10, 0.08)},
    {"nome": "roxo liso", "modo": 1,
     "a": Color(0.48, 0.30, 0.72), "b": Color(0.38, 0.22, 0.58),
     "meia": Color(0.10, 0.10, 0.14)},
    {"nome": "xadrez vermelho", "modo": 2,
     "a": Color(0.78, 0.25, 0.28), "b": Color(0.94, 0.88, 0.76),
     "meia": Color(0.30, 0.16, 0.12)},
    {"nome": "listrado azul", "modo": 3,
     "a": Color(0.25, 0.45, 0.80), "b": Color(0.94, 0.95, 0.97),
     "meia": Color(0.16, 0.22, 0.38)},
    {"nome": "floral rosa", "modo": 4,
     "a": Color(0.92, 0.62, 0.70), "b": Color(0.98, 0.92, 0.90),
     "meia": Color(0.55, 0.35, 0.38)},
    {"nome": "verde liso", "modo": 1,
     "a": Color(0.30, 0.62, 0.42), "b": Color(0.22, 0.48, 0.32),
     "meia": Color(0.24, 0.18, 0.12)},
]
const SHADER_ROUPA := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform int modo = 0;
uniform vec3 cor_a : source_color = vec3(0.84, 0.57, 0.17);
uniform vec3 cor_b : source_color = vec3(0.70, 0.45, 0.11);
uniform vec3 cor_meia : source_color = vec3(0.16, 0.10, 0.08);
varying vec3 pos_local;
void vertex() {
    pos_local = VERTEX;
}
void fragment() {
    vec3 base = COLOR.rgb;
    vec3 resultado = base;
    float fator = 0.72 + 0.48 * max(base.r, max(base.g, base.b));
    // malha local do GLB: Y = altura (0 pes..1,60 topo)
    float altura = pos_local.y;
    // guarda pela paleta exata: vertice de cabelo/pele que caia
    // num poligono de fronteira da surface Roupa nao repinta
    bool sueter = distance(base, vec3(0.84, 0.56, 0.17)) < 0.16
        || distance(base, vec3(0.70, 0.45, 0.11)) < 0.16;
    bool meia = distance(base, vec3(0.09, 0.01, 0.01)) < 0.10;
    if (modo > 0 && sueter) {
        vec3 padrao = cor_a;
        if (modo == 2) {
            float xadrez = mod(floor(pos_local.x * 14.0)
                + floor(altura * 14.0), 2.0);
            padrao = mix(cor_a, cor_b, xadrez);
        } else if (modo == 3) {
            float listra = mod(floor(altura * 22.0), 2.0);
            padrao = mix(cor_a, cor_b, listra);
        } else if (modo == 4) {
            vec2 grade = vec2(pos_local.x * 14.0,
                altura * 14.0);
            vec2 centro = floor(grade) + 0.5;
            float dist = length(grade - centro);
            padrao = mix(cor_b, cor_a, smoothstep(0.16, 0.24, dist));
            if (dist < 0.09) {
                padrao = vec3(0.95, 0.75, 0.30);
            }
        }
        resultado = padrao * fator;
    } else if (modo > 0 && meia) {
        resultado = cor_meia * (0.8 + 0.4 * base.r);
    }
    ALBEDO = resultado;
    ROUGHNESS = 0.85;
}
"""

@onready var modelo: Node3D = $Modelo
@onready var expressao: Node = $Expressao  # expressao_facial.gd
@onready var pivo: Node3D = $PivoCamera
@onready var braco: SpringArm3D = $PivoCamera/BracoCamera
@onready var camera: Camera3D = $PivoCamera/BracoCamera/Camera3D

func _ready() -> void:
    # camera de 3a posicionada no _process DEPOIS do main e
    # da beleza_visual (prioridade 0) e antes de HUD (100)/
    # props (110). Era -10 ("antes da mira"), mas ai o FOV
    # por comodo da beleza (64-74) rodava depois e desfazia
    # os 78 da 3a todo frame, puxando com forca proporcional
    # ao delta: no notebook fraco (delta irregular) o FOV
    # renderizado oscilava 75,5-77,8 parado = zoom pulando
    # (Lukas, 2026-12-28). Com 40 quem escreve o FOV por
    # ultimo e o player nas duas visoes (72 cravado em 1a,
    # 78 em 3a; o por comodo zoomava a 1a a cada porta).
    # A prioridade tambem faz a atenuacao do tremor da
    # logica_dia (h/v_offset) rodar depois dela.
    # Custo: mira/cull leem a posicao da camera do frame
    # anterior (direcao e do mouse, nao muda); 1 frame.
    process_priority = 40
    _pos_fisica_anterior = global_position
    _pos_fisica_atual = global_position
    _pos_fisica_pronta = true
    _preparar_material_corpo()
    _montar_animacoes()
    _montar_pose_bracos()
    _aplicar_visao()
    var foto := false
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot"):
            foto = true
    var no_menu := get_parent() != null and get_parent().has_meta("modo_menu") \
        and bool(get_parent().get_meta("modo_menu"))
    var props_mao := PropsMao.new()
    props_mao.name = "PropsMao"
    add_child(props_mao)
    props_mao.setup(self, no_menu)
    if not foto and not no_menu:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Surfaces separadas no GLB (Roupa/Cabelo/Pele/Rosto_Textura):
## so a "Roupa" vira o shader de troca; cabelo e pele ficam com o
## material original e o rosto com o atlas (expressao_facial.gd).
func _preparar_material_corpo() -> void:
    var shader := Shader.new()
    shader.code = SHADER_ROUPA
    _mat_roupa = ShaderMaterial.new()
    _mat_roupa.shader = shader
    _mat_roupa.resource_name = "Roupa"  # espelho classifica por aqui
    _aplicar_roupa()
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var mat := mi.mesh.surface_get_material(s)
                    if mat and mat.resource_name == "Roupa":
                        mi.set_surface_override_material(s, _mat_roupa)
        pilha.append_array(no.get_children())

func _aplicar_roupa() -> void:
    if _mat_roupa == null:
        return
    var roupa: Dictionary = ROUPAS[_roupa_indice]
    _mat_roupa.set_shader_parameter("modo", int(roupa["modo"]))
    _mat_roupa.set_shader_parameter("cor_a", roupa["a"])
    _mat_roupa.set_shader_parameter("cor_b", roupa["b"])
    _mat_roupa.set_shader_parameter("cor_meia", roupa["meia"])

## API p/ guarda-roupa/logica: troca cor/padrao do sueter e das
## meias. Retorna o nome da roupa atual.
func trocar_roupa(indice: int) -> String:
    _roupa_indice = wrapi(indice, 0, ROUPAS.size())
    _aplicar_roupa()
    return roupa_atual()

func trocar_roupa_proxima() -> String:
    return trocar_roupa(_roupa_indice + 1)

func roupa_atual() -> String:
    return String(ROUPAS[_roupa_indice]["nome"])

func roupa_indice() -> int:
    return _roupa_indice


## Fase J2: o reflexo do espelho sincroniza a roupa por aqui.
func material_roupa() -> ShaderMaterial:
    return _mat_roupa

## Nomes dos materiais das surfaces do modelo (teste da separacao
## roupa x cabelo: Roupa/Cabelo/Pele/Rosto_Textura separados).
func materiais_modelo() -> Array:
    var nomes: Array = []
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var mat := mi.mesh.surface_get_material(s)
                    nomes.append(mat.resource_name if mat else "?")
        pilha.append_array(no.get_children())
    return nomes

## Expressao facial por textura (atlas modular, ver
## expressao_facial.gd): neutra, cansada, exausta, preocupada,
## triste, brava_contida, aliviada, surpresa, piscando, feliz.
## O piscar e automatico. API para o loop do MVP:
##   jogador.set_expressao("cansada")
##   jogador.set_expressao_por_exaustao(nivel_0_a_1)
func set_expressao(nome: StringName) -> bool:
    return expressao.set_expressao(nome)

## Exaustao 0..1: rosto (neutra/cansada/exausta) E marcha --
## cansada/exausta ela anda com o ciclo andar_cansada no lugar
## do walk/correr. Sem logica completa ainda: quem chama e o
## loop do MVP (tecla de teste 4 no main.gd; ir dormir sobe
## para 0,55 e levantar zera).
func set_exaustao(nivel: float) -> bool:
    nivel_exaustao = clampf(nivel, 0.0, 1.0)
    var ok: bool = expressao.set_expressao_por_exaustao(
        nivel_exaustao)
    _aplicar_marcha()
    exaustao_mudou.emit(nivel_exaustao)
    return ok

func set_expressao_por_exaustao(nivel: float) -> bool:
    return set_exaustao(nivel)

func esta_cansada() -> bool:
    return nivel_exaustao >= LIMIAR_CANSADA

## Troca os ciclos da base conforme a exaustao (mesmos nos do
## Blend3: so muda a animacao que cada no toca).
func _aplicar_marcha() -> void:
    if _no_walk == null or _no_correr == null:
        return
    if esta_cansada() and _tocador \
            and _tocador.has_animation(&"andar_cansada"):
        _no_walk.animation = &"andar_cansada"
        _no_correr.animation = &"andar_cansada"
    else:
        _no_walk.animation = &"walk"
        _no_correr.animation = &"correr"

func expressao_atual() -> StringName:
    return expressao.expressao_atual()

func alternar_visao() -> void:
    definir_visao(not terceira_pessoa)

func definir_visao(terceira: bool, instantaneo := false) -> void:
    terceira_pessoa = terceira
    if instantaneo:
        _transicao = 1.0 if terceira else 0.0
        _cam_snap = true  # foto/save: camera ja no lugar
        _aplicar_visao()
        _snap_camera_agora()
    else:
        visao_alternada.emit(terceira_pessoa)

func definir_deitada(valor: bool, yaw_cama := 0.0) -> void:
    deitada = valor
    _yaw_cama_deitada = yaw_cama
    _cam_snap = true  # ao sair da cama nao desliza de volta
    _aplicar_visao()

func _aplicar_visao() -> void:
    var t := _transicao * _transicao * (3.0 - 2.0 * _transicao)
    if deitada:
        # origem no centro da cama: 1a pessoa na cabeca (travesseiro
        # leste, offset de mundo leste 0,28/norte 0,56), 3a pessoa
        # pivo no centro da cama, braco mais longo p/ enquadrar
        var cabeca_local := Basis(Vector3.UP, -_yaw) \
            * (Basis(Vector3.UP, _yaw_cama_deitada)
            * Vector3(0.28, 0.85, -0.56))
        braco.spring_length = 2.35 * t
        pivo.position = cabeca_local.lerp(Vector3(0.0, 0.98, 0.0), t)
        # z = hit atual, nunca 0: zerar fazia a camera pular
        # p/ o pivo a cada chamada (mouse deitada/transicao)
        camera.position = Vector3(0.0, 0.28 * t,
            minf(braco.get_hit_length(), braco.spring_length))
        camera.fov = FOV_1A
        modelo.visible = true  # corpo/cobertor na periferia da 1a
        return
    braco.spring_length = DISTANCIA_TP * t
    pivo.position = Vector3(0.0,
        lerpf(ALTURA_OLHOS, ALTURA_PIVO_TP, t), 0.0)
    # idem deitada: preserva a distancia do braco; quem
    # posiciona de verdade (suavizado) e o _process abaixo
    camera.position = Vector3(LATERAL_TP * t,
        ELEVACAO_TP * t,
        minf(braco.get_hit_length(), braco.spring_length))
    camera.fov = lerpf(FOV_1A, FOV_3A, t)
    # modelo aparece quando a camera ja recuou um pouco; em primeira
    # pessoa fica oculto para a cabeca nao tampar a mira (o braco
    # encurtado pela parede refina isso todo frame, abaixo).
    # Excecao K43: sentada na cadeira do escritorio a camera
    # fica acima da cabeca (origem elevada + olhos 1,45) e o
    # corpo nao tampa a mira -- modelo visivel em 1a pessoa
    # p/ o gesto de alcancar/teclar no PC ler nas duas visoes,
    # como ja acontece deitada.
    modelo.visible = _transicao > 0.18 \
        or _sentada_no_escritorio() or _bracos_1a

## K43: sentada na cadeira do escritorio (estado do main,
## lido como no contexto de pose)? So ai o modelo aparece
## em 1a pessoa sentada; sofa/vaso seguem como eram.
func _sentada_no_escritorio() -> bool:
    if _acao_atual not in [&"sentar", &"sentar_transicao"]:
        return false
    var pai := get_parent()
    return pai != null and "_sentado_em" in pai \
        and String(pai.get("_sentado_em")) \
            == "cadeira_escritorio"


## Todo frame de fisica (o get_hit_length so atualiza nela;
## no _process ele lia o valor velho da 1a pessoa e escondia
## o modelo ao trocar p/ 3a): braco encurtado pela parede
## (< LIMIAR) oculta o modelo; afastou, ele volta. 1a pessoa
## nao mexe (quem manda e _aplicar_visao -- e o menu, que
## mostra a mae sentada no sofa com a transicao em 0 e a
## fisica do jogador desligada), exceto K43 sentada no
## escritorio; sentada/deitada em 3a pessoa sempre visivel.
func _atualizar_visibilidade_modelo() -> void:
    if deitada:
        modelo.visible = true
        return
    if _sentada_no_escritorio():
        _modelo_escritorio = true
        modelo.visible = true
        return
    if _transicao <= 0.18:
        # braco em 1a: operacao/gesto/segurando mostra o
        # modelo (cabeca encolhida no _process); sem
        # operacao some de novo, discreto
        if _bracos_1a and not _modelo_lido_de_fora():
            modelo.visible = true
            return
        # levantou do escritorio em 1a: corpo volta a sumir
        # (em pe a cabeca tamparia a mira); so esconde o que
        # a excecao K43 mostrou, sem brigar com vista manual
        if _modelo_escritorio:
            _modelo_escritorio = false
            modelo.visible = false
        return
    if _acao_atual in [&"sentar", &"sentar_transicao",
            &"deitar", &"deitar_transicao",
            &"levantar_transicao"]:
        modelo.visible = true
        return
    # histerese: entre os limiares mantem o estado (sem piscar
    # na beira de parede/movel com o braco em ~0,6)
    var hit := braco.get_hit_length()
    if hit < LIMIAR_OCULTAR_MODELO_TP:
        modelo.visible = false
    elif hit > LIMIAR_MOSTRAR_MODELO_TP:
        modelo.visible = true

## Monta a AnimationTree sobre o AnimationPlayer que vem dentro do
## mae.glb: idle e walk em loop, walk passando por um TimeSeek
## (para testes/screenshots) e um TimeScale (velocidade do ciclo),
## misturados num Blend2 conforme a velocidade do movimento.
func _montar_animacoes() -> void:
    var tocador: AnimationPlayer = null
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            tocador = no
        pilha.append_array(no.get_children())
    if tocador == null:
        push_warning("mae.glb sem AnimationPlayer: sem animacao")
        return
    _tocador = tocador
    for nome in tocador.get_animation_list():
        tocador.get_animation(nome).loop_mode = \
            Animation.LOOP_LINEAR if nome in ANIMACOES_LOOP \
            else Animation.LOOP_NONE
    var grafo := AnimationNodeBlendTree.new()
    var no_idle := AnimationNodeAnimation.new()
    no_idle.animation = &"idle"
    var no_walk := AnimationNodeAnimation.new()
    no_walk.animation = &"walk"
    var no_correr := AnimationNodeAnimation.new()
    no_correr.animation = &"correr"
    _no_walk = no_walk
    _no_correr = no_correr
    grafo.add_node("idle", no_idle, Vector2(-420, -140))
    grafo.add_node("walk", no_walk, Vector2(-420, 40))
    grafo.add_node("correr", no_correr, Vector2(-420, 220))
    grafo.add_node("busca_walk", AnimationNodeTimeSeek.new(),
        Vector2(-240, 40))
    grafo.add_node("velocidade_walk", AnimationNodeTimeScale.new(),
        Vector2(-80, 40))
    grafo.add_node("busca_correr", AnimationNodeTimeSeek.new(),
        Vector2(-240, 220))
    grafo.add_node("velocidade_correr",
        AnimationNodeTimeScale.new(), Vector2(-80, 220))
    # Blend3: -1 idle, 0 walk, 1 correr (mistura 0..2 vira -1..1)
    grafo.add_node("mistura", AnimationNodeBlend3.new(),
        Vector2(80, 0))
    grafo.connect_node("busca_walk", 0, "walk")
    grafo.connect_node("velocidade_walk", 0, "busca_walk")
    grafo.connect_node("busca_correr", 0, "correr")
    grafo.connect_node("velocidade_correr", 0, "busca_correr")
    grafo.connect_node("mistura", 0, "idle")
    grafo.connect_node("mistura", 1, "velocidade_walk")
    grafo.connect_node("mistura", 2, "velocidade_correr")
    # acao por cima: sentar/preparar/gesto misturado sobre a base
    var no_acao := AnimationNodeAnimation.new()
    no_acao.animation = &"sentar"
    grafo.add_node("acao", no_acao, Vector2(-420, 320))
    grafo.add_node("busca_acao", AnimationNodeTimeSeek.new(),
        Vector2(-240, 320))
    grafo.add_node("mistura_acao", AnimationNodeBlend2.new(),
        Vector2(260, 0))
    grafo.connect_node("busca_acao", 0, "acao")
    grafo.connect_node("mistura_acao", 0, "mistura")
    grafo.connect_node("mistura_acao", 1, "busca_acao")
    grafo.connect_node("output", 0, "mistura_acao")
    _arvore = AnimationTree.new()
    _arvore.name = "ArvoreAnimacao"
    _arvore.tree_root = grafo
    # a arvore precisa morar dentro do Modelo, junto do
    # AnimationPlayer do GLB: fora dele as poses nao aplicam
    modelo.add_child(_arvore)
    _arvore.anim_player = _arvore.get_path_to(tocador)
    _arvore.active = true
    _aplicar_marcha()
    _aplicar_animacao()

func _aplicar_animacao() -> void:
    if _arvore:
        _arvore.set("parameters/mistura/blend_amount",
            _mistura - 1.0)
        _arvore.set("parameters/velocidade_walk/scale", _escala_walk)
        _arvore.set("parameters/velocidade_correr/scale",
            _escala_correr)
        _arvore.set("parameters/mistura_acao/blend_amount",
            _acao_mistura)

## Biblioteca completa da mae (idle, walk, correr, sentar,
## sentar_transicao, preparar_bebida, mudar_peso, idle_visita,
## idle_visita_masculino, deitar, deitar_transicao,
## levantar_transicao e os gestos), na ordem do mae.glb.
func lista_animacoes() -> PackedStringArray:
    return _tocador.get_animation_list() if _tocador \
        else PackedStringArray()

func animacao_atual() -> StringName:
    return _acao_atual

func esta_em_animacao() -> bool:
    return _acao_atual != &""

## Toca uma acao por cima do idle/walk, com mistura suave de
## entrada/saida. Loop (sentar, preparar_bebida, mudar_peso) fica
## ate parar_animacao() ou o jogador tentar mover; gesto toca uma
## vez e volta sozinho. Enquanto a acao esta ativa o movimento
## horizontal para (sentada nao desliza). Retorna false se o nome
## nao existe na biblioteca.
func tocar_animacao(nome: StringName, imediato := false) -> bool:
    return _tocar_animacao(nome, true, imediato)

## Gesto de abrir coisas (Opening.fbx, mao direita alcanca e
## puxa): so com maos livres e sem acao de corpo inteiro em
## curso -- colo/item segurado/posicionando movel/sentada/
## deitada nao sao substituidos pelo gesto (quem chama abre a
## porta do mesmo jeito, so sem a animacao). Mover cancela,
## como todo gesto.
func tocar_abrir_coisas() -> bool:
    if deitada or _acao_atual != &"" \
            or _pose_do_contexto() != &"" \
            or _pose_manual != &"":
        return false
    return tocar_animacao(&"abrir_coisas")

func _tocar_animacao(nome: StringName, encadear: bool,
        imediato := false, da_cadeia := false) -> bool:
    if _tocador == null or not _tocador.has_animation(nome) \
            or nome in [&"idle", &"walk", &"correr",
                &"andar_cansada"]:
        return false
    # sentar entra pela transicao (de pe -> sentado na cadeira,
    # retarget do Stand_To_Sit do filho) e depois fica no loop;
    # deitar idem (de pe ao lado da cama -> sentada na borda ->
    # deitada respirando), gerado por codigo sobre o rig
    if encadear and nome in [&"sentar", &"deitar"]:
        var transicao := StringName(str(nome) + "_transicao")
        if _tocador.has_animation(transicao):
            var ok := _tocar_animacao(transicao, false, imediato)
            _proxima_acao = nome if ok else &""
            return ok
    # Fechamento B/C: substituir uma acao ATIVA cancela a
    # anterior (bocejo -> pensando nao deixa _bocejando preso;
    # telefone -> sentar/roupa encerra a ligacao). Excecoes:
    # mesma acao reiniciando (quem chamou mantem o estado),
    # acao ja saindo (_acao_alvo 0: parar/fim natural ja
    # avisou) e a progressao interna transicao -> loop
    # (da_cadeia: sentar_transicao -> sentar nao e cancelamento,
    # senao o vaso levantava no meio da subida).
    if not da_cadeia and _acao_atual != &"" \
            and _acao_atual != nome and _acao_alvo > 0.0:
        var anterior := _acao_atual
        _proxima_acao = &""
        animacao_cancelada.emit(anterior)
    _proxima_acao = &""
    _acao_atual = nome
    _acao_alvo = 1.0
    if _pose_bracos and nome != &"sentar":
        _pose_bracos.cancelar_alcancar()
        _pose_bracos.cancelar_gesto()
    if imediato:
        _acao_mistura = 1.0
    _acao_tempo = -1.0 if nome in ANIMACOES_LOOP \
        else _tocador.get_animation(nome).length
    if _arvore:
        var grafo := _arvore.tree_root as AnimationNodeBlendTree
        (grafo.get_node("acao") as AnimationNodeAnimation) \
            .animation = _clip_da_acao(nome)
        _arvore.set("parameters/busca_acao/seek_request", 0.0)
        _arvore.advance(0.0)
    return true


## Clip que o estado toca de verdade. O estado continua sendo
## "sentar" (fisica/visibilidade/cancelamento leem ele), mas o
## clip sentado e o FBX novo do Lukas: digitar trabalhando no
## PC, sentado_idle sentada sem operacao (sofa/vaso/mesa). Sem
## os clips na biblioteca, cai no sentar antigo.
func _clip_da_acao(nome: StringName) -> StringName:
    if nome != &"sentar" or _tocador == null:
        return nome
    var casa := _irmao_pose("CasaInterativa")
    var pai := get_parent()
    if casa and casa.has_method("trabalhando") \
            and casa.trabalhando() and pai \
            and "_sentado_em" in pai \
            and String(pai.get("_sentado_em")) \
                == "cadeira_escritorio" \
            and _tocador.has_animation(&"digitar"):
        return &"digitar"
    if _tocador.has_animation(&"sentado_idle"):
        return &"sentado_idle"
    return nome


## Clip atual do no de acao (leitura p/ check: estado sentar
## pode estar tocando sentado_idle/digitar).
func animacao_clip_atual() -> StringName:
    if _arvore == null:
        return _acao_atual
    var grafo := _arvore.tree_root as AnimationNodeBlendTree
    return (grafo.get_node("acao") as AnimationNodeAnimation) \
        .animation


## Trabalhando ligou/desligou com ela ja sentada (sentou antes
## de clicar Trabalhar, ou encerrou sem levantar): troca o
## clip sentado sem mexer no estado nem reiniciar a mistura.
func atualizar_animacao_sentada() -> void:
    if _acao_atual != &"sentar" or _arvore == null:
        return
    var clip := _clip_da_acao(&"sentar")
    if clip == animacao_clip_atual():
        return
    var grafo := _arvore.tree_root as AnimationNodeBlendTree
    (grafo.get_node("acao") as AnimationNodeAnimation) \
        .animation = clip
    _arvore.set("parameters/busca_acao/seek_request", 0.0)
    _arvore.advance(0.0)

## Encerra a acao sem mistura nem sinal (levantar da cama: a
## origem volta p/ ao lado da cama e o idle assume no lugar).
func encerrar_acao_imediato() -> void:
    _proxima_acao = &""
    _acao_atual = &""
    _acao_alvo = 0.0
    _acao_mistura = 0.0
    _acao_tempo = -1.0
    _aplicar_animacao()

func parar_animacao(cancelada := true) -> void:
    if _acao_atual == &"":
        return
    _proxima_acao = &""
    var nome := _acao_atual
    _acao_alvo = 0.0
    _acao_tempo = -1.0
    if cancelada:
        animacao_cancelada.emit(nome)
    animacao_terminada.emit(nome)

## Segura uma acao num instante (screenshot/teste): mistura cheia
## e relogio parado ate soltar_animacao().
func congelar_acao(nome: StringName, tempo: float) -> void:
    if _tocar_animacao(nome, false):
        _animacao_congelada = true
        if _arvore:
            _arvore.process_callback = \
                AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        _acao_mistura = 1.0
        _acao_tempo = -1.0
        _aplicar_animacao()
        if _arvore:
            _arvore.set("parameters/busca_acao/seek_request", tempo)
            _arvore.advance(0.0)

## ---------- bracos: segurar / alcancar (pose_bracos.gd) ----------

func _montar_pose_bracos() -> void:
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            _esqueleto_mae = no
            _osso_cabeca = no.find_bone("mixamorig_Head")
            _pose_bracos = PoseBracos.new()
            _pose_bracos.name = "PoseBracos"
            no.add_child(_pose_bracos)
            _pose_bracos.setup(modelo, "mae")
            return
        pilha.append_array(no.get_children())


## Pose manual (teste/screenshot/API): segurar_uma_mao,
## segurar_duas_maos, segurar_celular, segurar_colo,
## alcancar_alto, teclar_pc; "" devolve pro contexto.
func definir_pose_bracos(nome: StringName) -> bool:
    if _pose_bracos == null:
        return false
    if nome != &"" and not _pose_bracos.definir_pose(nome):
        return false
    _pose_manual = nome
    _atualizar_pose_bracos()
    return true


## Levanta o braco direito p/ prateleira alta (armario alto
## ao pegar/devolver): sobe, segura, desce, por cima da pose
## segurada. Substitui o pegar_objetos de corpo inteiro
## nesse caso (agachar nao alcanca prateleira).
func alcancar_alto() -> bool:
    if _pose_bracos == null or deitada:
        return false
    if _acao_atual == &"pegar_objetos":
        parar_animacao(false)
    elif _acao_atual != &"":
        return false
    _pose_bracos.tocar_alcancar()
    _atualizar_pose_bracos()
    return true


## K43: alcanca mouse/teclado sentada (ligar/abrir o menu
## do PC sem levantar). So na acao sentar (a camada de
## bracos ja vale sobre ela, sem suprimir): em pe o gesto
## nao toca, ligar em pe continua como era. Trabalhando, a
## mesma pose fica segurada pelo contexto abaixo.
func alcancar_pc() -> bool:
    if _pose_bracos == null or deitada:
        return false
    if _acao_atual not in [&"sentar", &"sentar_transicao"]:
        return false
    if not _pose_bracos.tocar_gesto(&"teclar_pc"):
        return false
    _atualizar_pose_bracos()
    return true


## K45: gesto de cozinha one-shot sobre a pose segurada
## (despejar_cozinha/servir_cozinha/mexer_panela, poses em
## pose_bracos.gd) -- a mao que segura e a que age, em 1a e
## 3a pessoa, sem mao flutuante. Em pe (ou sentada, ex.:
## servir alcancando a mesa); deitada ou em acao de corpo
## inteiro (pegar_objetos/preparar/telefone) nao toca --
## quem chama e a cozinha_rotina no sucesso da operacao, e
## gesto recusado nunca trava a operacao. Mexer dura mais
## (a elipse precisa de voltas p/ ler); despejar/servir sao
## o envelope curto de sempre.
func gesto_cozinha(nome: StringName) -> bool:
    if _pose_bracos == null or deitada:
        return false
    if _acao_atual == &"pegar_objetos":
        # despejar/servir logo depois de pegar: a operacao
        # aposenta o agachar do recolher (igual alcancar_alto)
        parar_animacao(false)
    elif _acao_atual not in [&"", &"sentar",
            &"sentar_transicao"]:
        return false
    var duracao := 1.6 if nome == &"mexer_panela" else 0.95
    if not _pose_bracos.tocar_gesto(nome, duracao):
        return false
    _atualizar_pose_bracos()
    return true


func congelar_pose_bracos(nome: StringName) -> bool:
    if _pose_bracos == null \
            or not _pose_bracos.congelar_pose(nome):
        return false
    _pose_manual = nome
    return true


func pose_bracos_estado() -> Dictionary:
    return _pose_bracos.estado() if _pose_bracos else {}


func _irmao_pose(nome: String) -> Node:
    if _irmaos_pose.get(nome) == null and get_parent():
        _irmaos_pose[nome] = get_parent().get_node_or_null(nome)
    return _irmaos_pose.get(nome)


## O que as maos estao fazendo agora, lido dos donos do
## estado (mesmo desenho do props_mao): colo > item da
## rotina (panela = duas maos, resto uma) > utensilio >
## objeto da casa (controle/livro) > brinquedo > movel
## carregando/posicionando (duas) > celular do HUD em 3a.
func _pose_do_contexto() -> StringName:
    var logica := _irmao_pose("LogicaDia")
    if logica and logica.has_method("no_colo") \
            and logica.no_colo():
        return &"segurar_colo"
    var rotina := _irmao_pose("CozinhaRotina")
    if rotina and rotina.has_method("carregando") \
            and rotina.carregando() != "":
        var tipo := String(rotina.item(
            rotina.carregando()).get("tipo", ""))
        return &"segurar_duas_maos" if tipo == "panela" \
            else &"segurar_uma_mao"
    var cozinha := _irmao_pose("CozinhaInterativa")
    if cozinha and cozinha.has_method("carregando") \
            and cozinha.carregando() != "":
        return &"segurar_duas_maos" \
            if String(cozinha.carregando()).begins_with(
                "panela") else &"segurar_uma_mao"
    var casa := _irmao_pose("CasaInterativa")
    if casa and casa.has_method("carregando") \
            and casa.carregando() != "":
        return &"segurar_uma_mao"
    # K43: trabalhando sentada na cadeira do escritorio, as
    # maos ficam no mouse/teclado; trabalhando em pe (sem a
    # cadeira na casa) a pose sentada nao vale -- maos livres
    var pai_pc := get_parent()
    if casa and casa.has_method("trabalhando") \
            and casa.trabalhando() and pai_pc \
            and "_sentado_em" in pai_pc \
            and String(pai_pc.get("_sentado_em")) \
                == "cadeira_escritorio":
        return &"teclar_pc"
    var fase_a := _irmao_pose("FaseAPlaceholders")
    if fase_a and fase_a.has_method("brinquedos_roupa"):
        var brinq = fase_a.brinquedos_roupa()
        if brinq and brinq.mae_com_brinquedo() != "":
            return &"segurar_uma_mao"
    var pai := get_parent()
    if pai and "_carregando" in pai \
            and (String(pai.get("_carregando")) != "" \
                or String(pai.get("_posicionando")) != ""):
        return &"segurar_duas_maos"
    if fase_a and fase_a.has_method("celular_visivel") \
            and fase_a.celular_visivel() and terceira_pessoa:
        return &"segurar_celular"
    return &""


## Todo frame: pose do contexto (ou manual), precedencia da
## acao de corpo inteiro (sentar segurando copo vale; preparar
## bebida/telefone/gesto/deitar assumem os bracos e a camada
## sai suave, voltando quando a acao acaba) e velocidade do
## corpo p/ o balanco do segurar andando.
func _atualizar_pose_bracos() -> void:
    if _pose_bracos == null:
        return
    _pose_bracos.definir_pose(_pose_manual \
        if _pose_manual != &"" else _pose_do_contexto())
    # acao saindo (_acao_alvo 0) ja libera: a pose entra em
    # crossfade com o gesto acabando, sem esperar ele sumir
    _pose_bracos.definir_suprimido(deitada \
        or (_acao_atual != &"" and _acao_alvo > 0.0 \
            and _acao_atual != &"sentar"))
    _pose_bracos.definir_velocidade(
        Vector2(velocity.x, velocity.z).length())


## Maos fazendo algo agora (segurando, colo, gesto de
## cozinha/alcancar, pose externa comer/varrer, gesto de
## corpo inteiro)? E o gatilho do braco em 1a pessoa. O
## peso da camada segura a visibilidade no fade-out da
## pose (~0,2 s), sem pop ao pousar o item.
func _bracos_em_operacao() -> bool:
    if deitada:
        return false
    if _pose_manual != &"" or _pose_do_contexto() != &"":
        return true
    if _pose_bracos and (_pose_bracos.alcancando() \
            or _pose_bracos.gestando() \
            or _pose_bracos.pose_externa() != &"" \
            or _pose_bracos.peso_atual() > 0.02):
        return true
    if _acao_alvo > 0.0 and (_acao_atual in GESTOS \
            or _acao_atual in [&"abrir_coisas",
                &"pegar_objetos", &"preparar_bebida",
                &"falar_telefone", &"conversa"]):
        return true
    return false


## Alguem le o modelo de fora agora (menu, camera livre do
## inventario, cutscene)? Ai a cabeca fica inteira e quem
## manda na visibilidade e esse dono, nao o braco em 1a.
func _modelo_lido_de_fora() -> bool:
    var pai := get_parent()
    if pai == null:
        return false
    if pai.has_meta("modo_menu") \
            and bool(pai.get_meta("modo_menu")):
        return true
    if "_cam_livre" in pai and bool(pai.get("_cam_livre")):
        return true
    if "_diretor" in pai:
        var diretor = pai.get("_diretor")
        if diretor and diretor.has_method("rodando") \
                and diretor.rodando():
            return true
    return false


## Espelho refletindo a mae agora (copia do pedidos_filhas
## copia escala osso a osso: cabeca encolhida viraria
## reflexo sem cabeca). Nesse caso a cabeca fica inteira
## e quem clipa ela da camera e o near plane, so ai.
func _espelho_refletindo_mae() -> bool:
    var pai := get_parent()
    if pai == null or not ("_pedidos" in pai):
        return false
    var pedidos = pai.get("_pedidos")
    return pedidos != null \
        and pedidos.has_method("espelho_ativo") \
        and pedidos.espelho_ativo("mae")


## Todo frame (prioridade 40: depois da AnimationTree,
## antes da pose_bracos 100): modelo visivel em 1a so em
## operacao, cabeca encolhendo/crescendo suave e near do
## espelho. Em 3a/deitada/escritorio a visibilidade segue
## as regras de sempre; aqui so a cabeca volta ao normal.
func _atualizar_braco_primeira(delta: float) -> void:
    _bracos_1a = _bracos_em_operacao()
    var fora := _modelo_lido_de_fora()
    var espelho := _espelho_refletindo_mae()
    var alvo_escala := 1.0
    if _bracos_1a and not deitada and not fora \
            and not espelho \
            and not _sentada_no_escritorio():
        # V no meio do gesto: a cabeca cresce conforme a
        # camera recua, sem pop; voltando p/ 1a encolhe
        # no mesmo ritmo da transicao
        alvo_escala = lerpf(CABECA_ESCALA_1A, 1.0,
            smoothstep(0.18, 0.55, _transicao))
    _cabeca_escala = move_toward(_cabeca_escala,
        alvo_escala, 6.0 * delta)
    if _esqueleto_mae and _osso_cabeca >= 0:
        _esqueleto_mae.set_bone_pose_scale(_osso_cabeca,
            Vector3.ONE * _cabeca_escala)
    var near_alvo := NEAR_ESPELHO_1A if (_bracos_1a \
        and espelho and not fora \
        and _transicao <= 0.18) else NEAR_NORMAL
    camera.near = move_toward(camera.near, near_alvo,
        1.2 * delta)
    if deitada or fora or _transicao > 0.18:
        return
    if _sentada_no_escritorio():
        modelo.visible = true
    else:
        modelo.visible = _bracos_1a


## Leitura p/ check/screenshot: braco desenhado em 1a agora.
func bracos_primeira_pessoa_ativos() -> bool:
    return _bracos_1a and _transicao <= 0.18 \
        and modelo.visible


func cabeca_escala_atual() -> float:
    return _cabeca_escala


## Mistura idle/walk/correr e velocidade dos ciclos a partir da
## velocidade horizontal real: mistura 0 parado, 1 na velocidade
## de andar, 2 na de corrida (Shift). Escala de cada ciclo =
## vel/velocidade natural dele, sem patinar; abaixo do andar a
## escala do walk fica na do andar e quem reduz o passo e a
## mistura, entao o pe nao desliza.
func _atualizar_animacao(delta: float, vel_h: float) -> void:
    if _animacao_congelada:
        return
    var alvo := vel_h / velocidade if vel_h <= velocidade \
        else 1.0 + (vel_h - velocidade) \
            / maxf(0.01, velocidade_corrida - velocidade)
    _mistura = move_toward(_mistura, clampf(alvo, 0.0, 2.0),
        6.0 * delta)
    if esta_cansada():
        # mesmo ciclo cansado andando e "correndo": escala pela
        # velocidade natural dele, com teto p/ nao virar desenho
        # animado no Shift (o pe desliza um pouco, ela esta exausta)
        _escala_walk = clampf(
            maxf(vel_h, velocidade) / VEL_NATURAL_CANSADA, 0.8, 2.2)
        _escala_correr = clampf(
            maxf(vel_h, 2.3) / VEL_NATURAL_CANSADA, 0.8, 2.2)
    else:
        _escala_walk = clampf(
            maxf(vel_h, velocidade) / VEL_NATURAL_WALK, 0.8, 5.5)
        _escala_correr = clampf(
            maxf(vel_h, 2.3) / VEL_NATURAL_CORRER, 0.8, 1.6)
    _aplicar_animacao()

## Segura uma pose para teste/screenshot: mistura fixa e o ciclo
## walk posicionado em tempo_walk segundos. Solta com
## soltar_animacao(). Nao mexe na posicao do jogador.
func congelar_animacao(mistura: float, tempo_walk: float) -> void:
    _animacao_congelada = true
    if _arvore:
        _arvore.process_callback = \
            AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    _mistura = clampf(mistura, 0.0, 2.0)
    _escala_walk = 1.0
    _escala_correr = 1.0
    _aplicar_animacao()
    if _arvore:
        _arvore.set("parameters/busca_walk/seek_request", tempo_walk)
        _arvore.set("parameters/busca_correr/seek_request",
            tempo_walk)
        _arvore.advance(0.0)

func soltar_animacao() -> void:
    _animacao_congelada = false
    if _pose_bracos:
        _pose_bracos.soltar_congelamento()
    if _arvore:
        _arvore.process_callback = \
            AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE

func _process(delta: float) -> void:
    _atualizar_pose_bracos()
    _atualizar_braco_primeira(delta)
    if not _animacao_congelada:
        if not is_equal_approx(_acao_mistura, _acao_alvo):
            _acao_mistura = move_toward(_acao_mistura, _acao_alvo,
                4.0 * delta)
            _aplicar_animacao()
        # fora do if da mistura: sentar+levantar antes da mistura
        # subir deixava a acao travada (mae nao andava mais)
        if _acao_alvo == 0.0 and _acao_mistura < 0.01:
            _acao_atual = &""
        if _acao_tempo > 0.0:
            _acao_tempo -= delta
            if _acao_tempo <= 0.0:
                if _acao_atual in ANIMACOES_SEGURAR_FIM:
                    # pose final segurada (queda do Final 1):
                    # sem voltar pro idle nem repetir a queda
                    _acao_tempo = -1.0
                elif _proxima_acao != &"":
                    var proxima := _proxima_acao
                    _proxima_acao = &""
                    _tocar_animacao(proxima, false, false, true)
                else:
                    parar_animacao(false)  # fim natural do gesto
    var alvo := 1.0 if terceira_pessoa else 0.0
    if not is_equal_approx(_transicao, alvo):
        # Fase H (H4): easing exponencial 1a<->3a pessoa —
        # sai rapido da cabeca e assenta suave no enquadramento
        # (antes era linear 3,2/s com parada seca)
        _transicao = lerpf(_transicao, alvo,
            1.0 - exp(-5.5 * delta))
        if absf(_transicao - alvo) < 0.002:
            _transicao = alvo
        _aplicar_visao()
    _olhar_analogico(delta)
    _atualizar_camera_terceira(delta)


## Controles (2026-12-28): analogico direito gira a camera
## como o mouse capturado (deadzone 0.2, curva quadratica
## p/ mira fina no comeco do curso). O esquerdo anda pelas
## acoes mover_* (eixos no InputMap). Roda aberta, modal ou
## inventario: o analogico e de quem esta na frente.
func _olhar_analogico(delta: float) -> void:
    if congelado_modal or inventario_aberto or roda_aberta:
        return
    var vetor := Vector2.ZERO
    for joy in Input.get_connected_joypads():
        var v := Vector2(
            Input.get_joy_axis(joy, JOY_AXIS_RIGHT_X),
            Input.get_joy_axis(joy, JOY_AXIS_RIGHT_Y))
        if v.length() > vetor.length():
            vetor = v
    var magnitude := vetor.length()
    if magnitude < 0.2:
        return
    var forca := (magnitude - 0.2) / 0.8
    var giro := vetor.normalized() * forca * forca \
        * 2.6 * delta  # rad/s no curso maximo
    _yaw -= giro.x
    var pitch_min := deg_to_rad(-30.0) if deitada \
        else deg_to_rad(-75.0)
    var pitch_max := deg_to_rad(80.0) if deitada \
        else deg_to_rad(75.0)
    _pitch = clampf(_pitch - giro.y, pitch_min, pitch_max)
    rotation.y = _yaw
    pivo.rotation.x = _pitch
    if deitada:
        _aplicar_visao()

## Registra a posicao do corpo ao fim de cada passo de
## fisica (inclusive nos retornos antecipados: modal,
## sentada/deitada -- sem registrar, a fracao ciclando
## faria a camera deslizar entre os dois ultimos passos).
## Salto > 0,5 m num passo = teleporte externo (sentar,
## save, teste): os dois registros nascem no destino.
func _registrar_posicao_fisica() -> void:
    if not _pos_fisica_pronta \
            or global_position.distance_to(_pos_fisica_atual) > 0.5:
        _pos_fisica_anterior = global_position
    else:
        _pos_fisica_anterior = _pos_fisica_atual
    _pos_fisica_atual = global_position
    _pos_fisica_pronta = true

## Posicao do corpo interpolada p/ o frame desenhado: entre
## o passo anterior e o atual, na fracao que o motor ja
## calcula p/ a interpolacao fisica. Andando reto o avanco
## por frame vira velocidade x delta do render em qualquer
## taxa (30/45/60/120), sem o 2,1,1 passos do judder.
## Teleporte ainda nao registrado/fisica desligada: vale a
## posicao real, sem deslizar pelo apartamento.
func _posicao_interpolada() -> Vector3:
    if not _pos_fisica_pronta or not is_physics_processing() \
            or global_position.distance_to(_pos_fisica_atual) > 0.5:
        return global_position
    return _pos_fisica_anterior.lerp(_pos_fisica_atual,
        Engine.get_physics_interpolation_fraction())

## Mesma posicao p/ quem ancora no corpo DESENHADO (filho
## no colo): ancorar na fisica deixava o filho ate 2,7 cm
## a frente do modelo interpolado, oscilando a cada frame
## (medido 0,261-0,286 m de offset a 45 fps, integracao
## colo x camera 2026-12-28). Gameplay/colisao continua
## na global_position.
func posicao_renderizada() -> Vector3:
    return _posicao_interpolada()

## Colisao FINAL da camera (auditoria 2026-12-29): o
## SpringArm so testa o eixo -Z do pivo; o offset lateral
## (ombro) + elevacao entrava depois, sem teste, e em giro
## rapido perto da parede a camera atravessava a parede
## (familia parede cinza/pop ao acordar a leste da cama).
## Um raio base->desejada na mesma mascara do braco (5:
## mundo+interativo) encurta o offset inteiro ate a
## margem do SpringArm. Ataque instantaneo (nunca dentro
## da parede), liberacao suave (sem pop ao girar de volta).
func _camera_sem_parede(base: Vector3, desejada: Vector3,
        delta: float, instantaneo := false) -> Vector3:
    var desloc := desejada - base
    var comprimento := desloc.length()
    if comprimento < 0.001 or not is_inside_tree():
        _frac_colisao_cam = 1.0
        return desejada
    var consulta := PhysicsRayQueryParameters3D.create(
        base, desejada)
    consulta.collision_mask = braco.collision_mask
    consulta.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state \
        .intersect_ray(consulta)
    var frac_alvo := 1.0
    if not hit.is_empty():
        var livre := base.distance_to(hit["position"]) \
            - braco.margin
        frac_alvo = clampf(livre / comprimento, 0.0, 1.0)
    if instantaneo or frac_alvo < _frac_colisao_cam:
        _frac_colisao_cam = frac_alvo
    else:
        _frac_colisao_cam = lerpf(_frac_colisao_cam,
            frac_alvo, 1.0 - exp(-LIBERACAO_BRACO_TP * delta))
        _frac_colisao_cam = minf(_frac_colisao_cam, frac_alvo)
    return base + desloc * _frac_colisao_cam


## Posiciona a camera no render (_process roda depois da
## fisica, entao sobrescreve o (0, 0, hit) que o SpringArm
## impoe aos filhos): translacao interpolada entre passos
## de fisica (1a e 3a, modelo junto), distancia do braco
## suavizada na 3a, rotacao (yaw/pitch do mouse) rigida,
## offset sobre o ombro aplicado. Deitada nao toca (origem
## e a cama). Custo: poucas contas por frame.
func _atualizar_camera_terceira(delta: float) -> void:
    if deitada:
        _cam_suave_pronta = false
        _olho_pronto = false
        _cam_snap = false
        # FOV cravado tambem na cama (o por comodo zoomava
        # deitada ao trocar de comodo logico); tremor da
        # logica fica inteiro aqui: deitada nao e deslize
        camera.fov = FOV_1A
        if modelo.position != Vector3.ZERO:
            modelo.position = Vector3.ZERO
        return
    var pos_interp := _posicao_interpolada()
    # modelo acompanha a translacao interpolada (na 3a ela
    # nao treme contra a camera; na 1a os props na mao
    # acompanham). Rotacao do modelo segue na fisica.
    modelo.global_position = pos_interp
    # olho deslizado (Doom): exponencial no tempo de render
    # sobre o olho interpolado, sem overshoot -- velocidade
    # aparente continua mesmo se o corpo raspar em movel,
    # snapar no chao ou o fps do notebook oscilar. Snap em
    # teleporte/toggle instantaneo/1o frame, como o braco.
    var alvo_olho := pos_interp + Vector3(0.0, ALTURA_OLHOS, 0.0)
    if _cam_snap or not _olho_pronto \
            or _olho_suave.distance_to(alvo_olho) > 1.5:
        _olho_suave = alvo_olho
        _olho_pronto = true
    else:
        var k_h := 1.0 - exp(-TAXA_GLIDE_1A * delta)
        var k_y := 1.0 - exp(-TAXA_GLIDE_Y_1A * delta)
        _olho_suave.x += (alvo_olho.x - _olho_suave.x) * k_h
        _olho_suave.z += (alvo_olho.z - _olho_suave.z) * k_h
        _olho_suave.y += (alvo_olho.y - _olho_suave.y) * k_y
    var t := _transicao * _transicao \
        * (3.0 - 2.0 * _transicao)
    # FOV e do player nas duas visoes: reafirma todo frame
    # e, com process_priority 40 (depois da beleza_visual),
    # e a ultima escrita do frame -- o FOV por comodo
    # (64-74) nao desfaz os 78 da 3a nem zooma a 1a a cada
    # porta (era metade da sensacao de travar andando).
    camera.fov = lerpf(FOV_1A, FOV_3A, t)
    # tremor/respiracao da logica_dia (h/v_offset, ~2 Hz,
    # ate 0,028 m): atenua depois dela (prioridade 40 > 0)
    # p/ sobrar exaustao sem sacudir a cada passo. Ela
    # reescreve do zero todo frame, entao nao acumula.
    var fator_tremor := lerpf(TREMOR_FATOR_1A,
        TREMOR_FATOR_TP, t)
    camera.h_offset *= fator_tremor
    camera.v_offset *= fator_tremor
    if _transicao <= 0.001:
        # 1a pessoa: olho deslizado sobre a cabeca; a
        # rotacao continua vindo do pivo (yaw/pitch). O
        # deslize nao atravessa parede/movel na esquina:
        # segmento olho_real->olho_deslizado testado igual.
        _cam_suave_pronta = false
        _cam_snap = false
        _frac_colisao_cam = 1.0
        camera.global_position = _camera_sem_parede(
            alvo_olho, _olho_suave, delta, true) \
            if _olho_suave.distance_to(alvo_olho) > 0.01 \
            else _olho_suave
        return
    var hit := braco.get_hit_length()
    # hit 0 com braco aberto = cast ainda nao rodou apos o
    # toggle (o pivo nunca fica a <0,12 da parede atras:
    # capsula de 0,22 + margem 0,1); vale o comprimento
    var alvo_dist := braco.spring_length if hit <= 0.001 \
        else minf(hit, braco.spring_length)
    # pivo interpolado: corpo entre passos de fisica +
    # altura do pivo (x/z locais sao 0 fora da cama)
    var alvo_pivo := pos_interp + Vector3(0.0, pivo.position.y, 0.0)
    if _cam_snap or (_cam_suave_pronta \
            and _pivo_ultimo.distance_to(alvo_pivo) > 1.5):
        # teleporte (ir_para/save/foto): nasce no lugar,
        # sem deslizar pelo apartamento
        _dist_suave = alvo_dist
        _pivo_ultimo = alvo_pivo
        _cam_suave_pronta = true
        _cam_snap = false
    else:
        if not _cam_suave_pronta:
            # entrando na 3a pelo V: o braco nasce fechado
            # e abre pelo teto de velocidade abaixo; nascer
            # aberto fazia a mistura do V lungar (medido
            # 0,237 m/frame a 30 fps contra 0,159 antes)
            _dist_suave = 0.0
            _pivo_ultimo = alvo_pivo
            _cam_suave_pronta = true
        var taxa := ATAQUE_BRACO_TP if alvo_dist < _dist_suave \
            else LIBERACAO_BRACO_TP
        # passo exponencial com teto de velocidade: salto
        # binario do hit na beira nao vira lungada num frame
        var passo := (alvo_dist - _dist_suave) \
            * (1.0 - exp(-taxa * delta))
        var teto := (VEL_MAX_BRACO_ENTRA_TP if passo < 0.0 \
            else VEL_MAX_BRACO_SAI_TP) * delta
        _dist_suave += clampf(passo, -teto, teto)
        # peso: o pivo acompanha com lag controlado sobre
        # o alvo ja interpolado (continuo, sem judder);
        # andando o atraso e ~9 cm, na curva ela "puxa"
        # a camera em vez de a camera estar soldada nela.
        # O hit do SpringArm segue no pivo real do corpo,
        # entao o teto anti-lungada nao muda.
        _pivo_ultimo = _pivo_ultimo.lerp(alvo_pivo,
            1.0 - exp(-TAXA_PIVO_TP * delta))
    # ombro some conforme a camera encosta na cabeca (menos
    # clip lateral na parede); elevacao mantem
    var lateral := LATERAL_TP * t * clampf(
        _dist_suave / DISTANCIA_TP, 0.0, 1.0)
    var offset := Vector3(lateral, ELEVACAO_TP * t, _dist_suave)
    var desloc := braco.global_transform.basis * offset
    # teto/chao (constantes EXCURSAO_*_TP): nos extremos do
    # pitch o offset encolhe suave rumo ao pivo, sem mudar a
    # rotacao -- a camera nao fura a laje nem o piso e a mira
    # E so ganha uma origem mais perto do pivo, mesma direcao
    var excursao := absf(desloc.y)
    var inicio := EXCURSAO_INICIO_CIMA_TP if desloc.y > 0.0 \
        else EXCURSAO_INICIO_BAIXO_TP
    if excursao > inicio:
        var maximo := EXCURSAO_MAX_CIMA_TP if desloc.y > 0.0 \
            else EXCURSAO_MAX_BAIXO_TP
        var alvo := inicio + (maximo - inicio) * (1.0 - exp(
            -(excursao - inicio) / (maximo - inicio)))
        desloc *= alvo / excursao
    # mistura so a base olho deslizado -> pivo com lag; o
    # deslocamento do braco entra inteiro (ja limitado
    # pelo teto de velocidade), senao o t do V multiplica
    # a distancia e a camera lungava ao alternar andando.
    # Colisao final testa o offset INTEIRO (lateral incluso).
    var base_cam := _olho_suave.lerp(_pivo_ultimo, t)
    camera.global_position = _camera_sem_parede(
        base_cam, base_cam + desloc, delta)

## HUD nova (touch): joystick virtual soma ao WASD; arrastar
## o polegar direito gira a camera como o mouse capturado.
func definir_entrada_touch(vetor: Vector2) -> void:
    _entrada_touch = vetor.limit_length(1.0)


func olhar_touch(delta: Vector2) -> void:
    if congelado_modal or inventario_aberto:
        return
    _yaw -= delta.x * sensibilidade_mouse * 2.2
    var pitch_min := deg_to_rad(-30.0) if deitada \
        else deg_to_rad(-75.0)
    var pitch_max := deg_to_rad(80.0) if deitada \
        else deg_to_rad(75.0)
    _pitch = clampf(_pitch - delta.y
        * sensibilidade_mouse * 2.2, pitch_min, pitch_max)
    rotation.y = _yaw
    pivo.rotation.x = _pitch
    if deitada:
        _aplicar_visao()


func _unhandled_input(event: InputEvent) -> void:
    if congelado_modal:
        return
    if event is InputEventMouseMotion and not roda_aberta and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _yaw -= event.relative.x * sensibilidade_mouse
        var pitch_min := deg_to_rad(-30.0) if deitada \
            else deg_to_rad(-75.0)
        var pitch_max := deg_to_rad(80.0) if deitada \
            else deg_to_rad(75.0)
        _pitch = clampf(_pitch - event.relative.y * sensibilidade_mouse,
            pitch_min, pitch_max)
        rotation.y = _yaw
        pivo.rotation.x = _pitch
        if deitada:
            _aplicar_visao()  # pivo da cabeca acompanha o olhar
    if inventario_aberto:
        return
    if event.is_action_pressed("alternar_visao") \
            and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        alternar_visao()
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_G \
                and (Input.mouse_mode \
                    == Input.MOUSE_MODE_CAPTURED \
                    or OS.get_cmdline_user_args().has(
                        "--teste-interacao") \
                    or OS.get_cmdline_user_args().has(
                        "--teste-correcoes")):
            # headless o mouse nunca captura (mesma excecao
            # do main.gd p/ o E de verdade da suite)
            # deitada (incl. transicoes de deitar/levantar) o
            # gesto nao substitui: capsula desligada + gravidade
            # derrubava ela pela cama; E levanta limpo
            if not deitada and _acao_atual not in [
                    &"deitar", &"deitar_transicao",
                    &"levantar_transicao"]:
                _gesto_indice = (_gesto_indice + 1) \
                    % GESTOS.size()
                tocar_animacao(
                    StringName(GESTOS[_gesto_indice]))
        elif event.is_action_pressed("ui_cancel"):
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventMouseButton and event.pressed and not inventario_aberto and not modo_touch and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    _atualizar_visibilidade_modelo()
    if congelado_modal or inventario_aberto:
        # modal/inventario aberto: WASD nao anda nem cancela acao
        velocity.x = 0.0
        velocity.z = 0.0
        _registrar_posicao_fisica()
        return
    var entrada := Input.get_vector("mover_esquerda", "mover_direita",
        "mover_frente", "mover_tras")
    if _entrada_touch.length() > 0.08:
        entrada = (entrada + _entrada_touch).limit_length(1.0)
    if _acao_atual != &"" and entrada.length() > 0.1 \
            and _acao_atual not in [&"deitar_transicao",
            &"levantar_transicao"]:
        parar_animacao()  # tentar mover levanta/encerra a acao
    if deitada or _acao_atual in [&"sentar",
            &"sentar_transicao", &"deitar",
            &"deitar_transicao", &"levantar_transicao"]:
        # sentada/deitada: sem gravidade nem deslize (capsula
        # off). O `deitada` cobre substituidor futuro da acao
        # deitar (evento chamando tocar_animacao direto): ela
        # continua na cama ate o E levantar, sem cair
        velocity = Vector3.ZERO
        _registrar_posicao_fisica()
        return
    var correndo: bool = Input.is_action_pressed("correr") \
        or correr_travado \
        or _entrada_touch.length() > 0.92
    var vel := (velocidade_corrida if correndo
        else velocidade) * fator_velocidade * fator_logica \
        * clampf(entrada.length(), 0.35, 1.0)
    var direcao := Basis(Vector3.UP, _yaw) * Vector3(entrada.x, 0.0, entrada.y)
    direcao.y = 0.0
    direcao = direcao.normalized() if direcao.length() > 0.01 else Vector3.ZERO
    # aceleracao exponencial sem quina (antes linear 18
    # m/s2: arrancava/parava em ~0,09 s com derivada
    # pulando = sensacao de travar a cada toque). 1a
    # pessoa responsiva tipo Doom (90% em ~0,14 s); 3a
    # mais pesada (90% em ~0,22 s, inercia na curva e
    # deslize curto ao parar), misturado pelo _transicao
    # p/ o V nao trocar a fisica de repente. Velocidade
    # final e a mesma: ciclo walk nao patina mais que
    # antes, so a rampa e curva em vez de reta com quina.
    var alvo := direcao * vel
    var k_acel := 1.0 - exp(
        -lerpf(ACEL_1A, ACEL_TP, _transicao) * delta)
    velocity.x = lerpf(velocity.x, alvo.x, k_acel)
    velocity.z = lerpf(velocity.z, alvo.z, k_acel)
    if is_on_floor():
        velocity.y = -0.5
    else:
        velocity.y -= gravidade * delta
    move_and_slide()
    # condominio cercado (Fase I: portaria a oeste, muro sul
    # p/ rua, cerca viva leste/norte) ou mercado (Fase J3);
    # rede de seguranca aqui
    global_position.x = clamp(global_position.x,
        limites_mundo.position.x,
        limites_mundo.position.x + limites_mundo.size.x)
    global_position.z = clamp(global_position.z,
        limites_mundo.position.y,
        limites_mundo.position.y + limites_mundo.size.y)
    if global_position.y < -2.0:
        global_position = Vector3(limites_mundo.position.x + 6.65,
            0.2, limites_mundo.position.y + 5.2)
        velocity = Vector3.ZERO
    _girar_modelo(delta, direcao)
    var vel_h := Vector2(velocity.x, velocity.z).length()
    _atualizar_animacao(delta, vel_h)
    if is_on_floor() and _acao_atual == &"":
        Audio.passo("mae", vel_h, delta)
    _registrar_posicao_fisica()

## Em terceira pessoa a personagem encara a direcao do movimento;
## em primeira, encara o olhar (modelo oculto, mas ja alinhado
## quando a camera recua). Parada, mantem a ultima direcao.
func _girar_modelo(delta: float, direcao: Vector3) -> void:
    if deitada:
        # modelo alinhado ao mundo (cabeca ao norte) qualquer que
        # seja o olhar: a camera orbita, o corpo nao gira junto
        modelo.rotation.y = _yaw_cama_deitada - _yaw
        return
    # o GLB vem com a frente para +Z: soma PI para encarar o -Z
    var alvo_local := PI
    if terceira_pessoa:
        if direcao.length() < 0.01:
            return
        alvo_local = wrapf(atan2(-direcao.x, -direcao.z) - _yaw + PI,
            -PI, PI)
    # giro com peso na 3a (7/s contra 10/s): o corpo leva
    # um instante p/ encarar a nova direcao, sem patinar
    # de lado; em 1a (modelo oculto) segue alinhando rapido
    modelo.rotation.y = lerp_angle(modelo.rotation.y, alvo_local,
        minf(1.0, lerpf(10.0, 7.0, _transicao) * delta))

## Teleporta olhando para um alvo (inicio do tour e screenshots).
## A personagem nasce encarando o alvo nas duas visoes.
func ir_para(posicao: Vector3, alvo: Vector3) -> void:
    global_position = posicao
    velocity = Vector3.ZERO
    _cam_snap = true  # camera de 3a nao desliza ate o teleporte
    _pos_fisica_anterior = posicao
    _pos_fisica_atual = posicao
    _pos_fisica_pronta = true
    var d := alvo - (posicao + Vector3(0.0, ALTURA_OLHOS, 0.0))
    _yaw = atan2(-d.x, -d.z)
    _pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()),
        deg_to_rad(-75.0), deg_to_rad(75.0))
    rotation.y = _yaw
    pivo.rotation.x = _pitch
    modelo.rotation.y = PI  # frente do GLB (+Z) alinhada ao olhar
    _snap_camera_agora()


## Teleporte/toggle instantaneo: camera ja no destino NESTE
## frame (olho/pivo suavizados nascem no lugar, offset 3a
## com colisao final). Sem isso a mira lia a camera do
## lugar anterior ate o proximo _process (mira_terceira
## lia a porta do quarto_2 estando na entrada; foto/save/
## acordar davam um frame de parede cinza). Deitada nao:
## a origem e a cama (_aplicar_visao manda).
func _snap_camera_agora() -> void:
    if deitada or not is_inside_tree():
        return
    _olho_suave = global_position + Vector3(0.0, ALTURA_OLHOS, 0.0)
    _olho_pronto = true
    _pivo_ultimo = global_position + Vector3(0.0, pivo.position.y, 0.0)
    _frac_colisao_cam = 1.0
    if _transicao <= 0.001:
        camera.global_position = _olho_suave
        return
    var t := _transicao * _transicao * (3.0 - 2.0 * _transicao)
    _dist_suave = DISTANCIA_TP * t
    _cam_suave_pronta = true
    var lateral := LATERAL_TP * t
    var offset := Vector3(lateral, ELEVACAO_TP * t, _dist_suave)
    var desloc := braco.global_transform.basis * offset
    var base_cam := _olho_suave.lerp(_pivo_ultimo, t)
    camera.global_position = _camera_sem_parede(
        base_cam, base_cam + desloc, 0.0, true)
