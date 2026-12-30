extends CanvasLayer
## Lista 4 T1.4 — lente de estresse (aviso gradual, nao final).
## Vinheta fechando a visao + cores cinzentas ao longo do
## estresse + glitch curto e raro so em faixa alta. Volta ao
## normal ao recuperar; nao e medidor de sanidade, nao pune,
## nao atrapalha tarefa. Maior/imediato fica reservado aos
## finais ruins (fora daqui, nada de final implementado).
##
## Custo declarado: UM ColorRect full-rect com UM shader
## canvas_item (hint_screen_texture) faz dessaturacao +
## vinheta + offset RGB do glitch. 0 textura/asset novo,
## 0 geometria. Enquanto visivel: 1 draw call + 1 copia de
## backbuffer (preco do screen texture no Compatibility).
## Oculto (estresse < 55 ja suavizado, recuperado ou
## intensidade 0): 0 draw call, 0 copia — custo zero no
## jogo normal. Sem _process proprio: quem chama e o
## supervisor, com o estresse real mae["estresse"] 0-100.
##
## Layer 2 de proposito: prompt/mira moram na layer 3
## (main._criar_hud) e a HUD nova na 4 (hud_nova.setup);
## dim de pausa 5, fade de entrada 10. A lente desenha
## ANTES de prompt/HUD, entao o screen texture aqui so
## contem o 3D: prompt e HUD nunca dessaturam, escurecem
## nem deslocam — legibilidade intacta por construcao.
## Anexar como filho do main (Node3D), NAO da camera nem
## da HUD: CanvasLayer ja e tela cheia e segue o viewport.
##
## Fiacao do supervisor (3 linhas + 1 por frame):
##   const LenteEstresse := preload("res://lente_estresse.gd")
##   _lente = LenteEstresse.criar(self)  # intensidade 1.0
##   # no _process do main/logica, com o valor real:
##   _lente.atualizar(delta, float(mae["estresse"]),
##       {"pausado": _pausa.visible, "modal": _modal})
##   _lente.definir_intensidade(0.5)  # acessibilidade
##   _lente.encerrar()  # zera e esconde (dono da queue_free)
##
## Faixas (continuas, sem pop; alvo suavizado no tempo):
##   < 55 nada | 55-74 leve | 75-89 media | 90+ forte jogavel
## Glitch: so estresse >= 85, deterministico (sem RNG):
## cooldown 14 s (85) -> 7 s (100) entre inicios, duracao
## 0,18 s, offset RGB <= 5 px, direcao alterna por contador,
## sem flash de luminancia. Contexto bloqueado (pausa/
## modal/menu/cutscene) cancela glitch e congela a subida
## (a descida/recuperacao continua).

const LAYER := 2
const ESTRESSE_INICIO := 55.0
const ESTRESSE_GLITCH := 85.0
const GLITCH_DURACAO := 0.18
const GLITCH_COOLDOWN_85 := 14.0
const GLITCH_COOLDOWN_100 := 7.0
const GLITCH_ESPERA_ENTRADA := 3.0  # ao entrar na faixa alta
const GLITCH_PX_85 := 2.0
const GLITCH_PX_100 := 5.0
const DESSAT_MAX := 0.55     # 100/int.1: cinza forte, cor le
const VINHETA_MAX := 0.58    # escurecimento maximo no canto
const VINHETA_RAIO_MIN := 0.55
const VINHETA_RAIO_MAX := 0.98
const BRILHO_QUEDA_MAX := 0.08
const TAXA_SUBIDA := 0.9     # exp: ~95% do alvo em ~3,3 s
const TAXA_DESCIDA := 1.4    # recuperar volta mais rapido
const EPSILON := 0.004

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture,
    repeat_disable, filter_linear;
uniform float dessaturacao : hint_range(0.0, 1.0) = 0.0;
uniform float vinheta_forca : hint_range(0.0, 1.0) = 0.0;
uniform float vinheta_raio : hint_range(0.0, 1.5) = 0.98;
uniform float brilho : hint_range(0.0, 1.5) = 1.0;
uniform vec2 glitch_px = vec2(0.0);
uniform vec2 resolucao = vec2(1280.0, 720.0);
void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 off = glitch_px / resolucao;
    vec3 c;
    c.r = texture(screen_texture, uv + off).r;
    c.g = texture(screen_texture, uv).g;
    c.b = texture(screen_texture, uv - off).b;
    float cinza = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(c, vec3(cinza), dessaturacao);
    vec2 p = uv - vec2(0.5);
    p.x *= resolucao.x / resolucao.y;
    float d = length(p);
    float v = smoothstep(vinheta_raio, vinheta_raio + 0.45, d);
    c *= 1.0 - v * vinheta_forca;
    c *= brilho;
    COLOR = vec4(c, 1.0);
}
"""

var _intensidade := 1.0
var _t := 0.0            # forca suavizada 0..1 (sem intensidade)
var _estresse := 0.0
var _retangulo: ColorRect
var _material: ShaderMaterial
var _cooldown := 0.0
var _glitch_restante := 0.0
var _glitch_total := 0
var _glitch_px := 0.0
var _estava_alto := false
var _encerrada := false


## Cria, anexa ao pai (main) e devolve a lente pronta.
static func criar(pai: Node, intensidade := 1.0) -> Node:
    var lente = load("res://lente_estresse.gd").new()
    lente.name = "LenteEstresse"
    pai.add_child(lente)
    lente.definir_intensidade(intensidade)
    return lente


func _ready() -> void:
    layer = LAYER
    # pausa/modal: o supervisor continua chamando atualizar
    # com contexto bloqueado; a lente nao congela sozinha
    process_mode = Node.PROCESS_MODE_ALWAYS
    _material = ShaderMaterial.new()
    var shader := Shader.new()
    shader.code = SHADER
    _material.shader = shader
    _retangulo = ColorRect.new()
    _retangulo.name = "QuadLente"
    _retangulo.color = Color.WHITE
    _retangulo.material = _material
    _retangulo.set_anchors_preset(Control.PRESET_FULL_RECT)
    _retangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _retangulo.visible = false
    add_child(_retangulo)
    get_viewport().size_changed.connect(_atualizar_resolucao)
    _atualizar_resolucao()
    _aplicar()


func _atualizar_resolucao() -> void:
    if _material:
        _material.set_shader_parameter("resolucao",
            Vector2(get_viewport().get_visible_rect().size))


## Acessibilidade: 1.0 cheio, 0.5 reduzido, 0.0 desligado
## (imediato: esconde e cancela glitch, sem fade de saida).
func definir_intensidade(valor: float) -> void:
    _intensidade = clampf(valor, 0.0, 1.0)
    if _intensidade <= 0.0:
        _cancelar_glitch()
    _aplicar()


func intensidade() -> float:
    return _intensidade


## Alvo 0..1 por estresse: continuo nas fronteiras
## (55->0, 75->0,35, 90->0,70, 100->1), sem degrau.
static func alvo_para_estresse(estresse: float) -> float:
    var e := clampf(estresse, 0.0, 100.0)
    if e < 55.0:
        return 0.0
    if e < 75.0:
        return 0.35 * smoothstep(55.0, 75.0, e)
    if e < 90.0:
        return 0.35 + 0.35 * smoothstep(75.0, 90.0, e)
    return 0.70 + 0.30 * smoothstep(90.0, 100.0, e)


static func faixa_de(estresse: float) -> String:
    if estresse < 55.0:
        return "nada"
    if estresse < 75.0:
        return "leve"
    if estresse < 90.0:
        return "media"
    return "forte"


static func cooldown_glitch(estresse: float) -> float:
    return lerpf(GLITCH_COOLDOWN_85, GLITCH_COOLDOWN_100,
        clampf((estresse - ESTRESSE_GLITCH) / 15.0, 0.0, 1.0))


static func amplitude_glitch(estresse: float) -> float:
    return lerpf(GLITCH_PX_85, GLITCH_PX_100,
        clampf((estresse - ESTRESSE_GLITCH) / 15.0, 0.0, 1.0))


## Tick do supervisor. contexto (opcional): chaves bool
## "bloqueado"/"pausado"/"modal"/"menu"/"cutscene".
func atualizar(delta: float, estresse: float,
        contexto: Dictionary = {}) -> void:
    if _encerrada:
        return
    var dt := clampf(delta, 0.0, 0.25)
    _estresse = clampf(estresse, 0.0, 100.0)
    var bloqueado := false
    for chave in ["bloqueado", "pausado", "modal", "menu",
            "cutscene"]:
        if bool(contexto.get(chave, false)):
            bloqueado = true
    var alvo := alvo_para_estresse(_estresse)
    if bloqueado:
        alvo = minf(alvo, _t)  # nao sobe em modal; desce sim
    var taxa := TAXA_SUBIDA if alvo > _t else TAXA_DESCIDA
    _t = lerpf(_t, alvo, 1.0 - exp(-taxa * dt))
    if alvo <= 0.0 and _t < EPSILON:
        _t = 0.0
    _atualizar_glitch(dt, bloqueado)
    _aplicar()


func _atualizar_glitch(dt: float, bloqueado: bool) -> void:
    var alto := _estresse >= ESTRESSE_GLITCH
    if alto and not _estava_alto:
        # entrar na faixa alta nao dispara na hora
        _cooldown = maxf(_cooldown, GLITCH_ESPERA_ENTRADA)
    _estava_alto = alto
    _cooldown = maxf(0.0, _cooldown - dt)
    if not alto or bloqueado or _intensidade < 0.25:
        _cancelar_glitch()
        return
    if _glitch_restante > 0.0:
        _glitch_restante -= dt
        if _glitch_restante <= 0.0:
            _glitch_restante = 0.0
            _glitch_px = 0.0
        else:
            var fase := 1.0 - _glitch_restante / GLITCH_DURACAO
            var envelope := sin(PI * fase)
            var direcao := 1.0 if _glitch_total % 2 == 1 \
                else -1.0
            _glitch_px = direcao \
                * amplitude_glitch(_estresse) \
                * envelope * _intensidade
    elif _cooldown <= 0.0:
        _glitch_total += 1
        _glitch_restante = GLITCH_DURACAO
        _cooldown = cooldown_glitch(_estresse)
        _glitch_px = 0.0  # envelope comeca em zero, sem pop


func _cancelar_glitch() -> void:
    _glitch_restante = 0.0
    _glitch_px = 0.0


## Zera e esconde ja (troca de cena/menu/final). Nao se
## libera: o supervisor e dono do no (queue_free se sair).
func encerrar() -> void:
    _encerrada = true
    _t = 0.0
    _estresse = 0.0
    _cooldown = 0.0
    _glitch_total = 0
    _estava_alto = false
    _cancelar_glitch()
    _aplicar()


## Reabre depois de encerrar() (ex.: novo dia sem recriar).
func retomar() -> void:
    _encerrada = false


func _forca_efetiva() -> float:
    return _t * _intensidade


func _aplicar() -> void:
    if _retangulo == null or _material == null:
        return
    var f := _forca_efetiva()
    var visivel := f > EPSILON and not _encerrada
    _retangulo.visible = visivel
    if not visivel:
        return
    _material.set_shader_parameter("dessaturacao",
        DESSAT_MAX * f)
    _material.set_shader_parameter("vinheta_forca",
        VINHETA_MAX * f)
    _material.set_shader_parameter("vinheta_raio",
        lerpf(VINHETA_RAIO_MAX, VINHETA_RAIO_MIN, f))
    _material.set_shader_parameter("brilho",
        1.0 - BRILHO_QUEDA_MAX * f)
    _material.set_shader_parameter("glitch_px",
        Vector2(_glitch_px, _glitch_px * 0.35))


## Leitura p/ check/debug (sem efeito colateral).
func estado() -> Dictionary:
    var f := _forca_efetiva()
    return {
        "estresse": _estresse,
        "faixa": faixa_de(_estresse),
        "alvo": alvo_para_estresse(_estresse),
        "forca": _t,
        "forca_efetiva": f,
        "intensidade": _intensidade,
        "dessaturacao": DESSAT_MAX * f,
        "vinheta_forca": VINHETA_MAX * f,
        "vinheta_raio": lerpf(VINHETA_RAIO_MAX,
            VINHETA_RAIO_MIN, f),
        "brilho": 1.0 - BRILHO_QUEDA_MAX * f,
        "glitch_px": _glitch_px,
        "glitch_ativo": _glitch_restante > 0.0,
        "glitch_total": _glitch_total,
        "cooldown": _cooldown,
        "visivel": _retangulo != null and _retangulo.visible,
        "layer": layer,
        "draw_calls": 1 if (_retangulo != null
            and _retangulo.visible) else 0,
    }


## Suite (padrao beleza_visual.testar): tabela de faixas e
## tetos do glitch, sem tocar no estado vivo da lente.
func testar() -> Dictionary:
    return {
        "alvo_40": alvo_para_estresse(40.0),
        "alvo_55": alvo_para_estresse(55.0),
        "alvo_65": alvo_para_estresse(65.0),
        "alvo_75": alvo_para_estresse(75.0),
        "alvo_82_5": alvo_para_estresse(82.5),
        "alvo_90": alvo_para_estresse(90.0),
        "alvo_100": alvo_para_estresse(100.0),
        "glitch_duracao": GLITCH_DURACAO,
        "glitch_cooldown_min": cooldown_glitch(100.0),
        "glitch_px_max": amplitude_glitch(100.0),
        "layer": LAYER,
        "texturas_novas": 0,
    }
