extends Node3D
## Lista 4 T2.2b — piscada do espelho como linguagem
## (prototipo isolado, IDEIA DEFINIDA p/ o Final 3; uso fora
## dele em aberto). Domingo a noite, mae diante do espelho:
## a imagem pisca por alguns segundos com pequenas rupturas,
## ela diz "ate amanha filho" e a rotina continua. Este
## modulo NAO explica o que a piscada mostra, nao canoniza
## causa nenhuma e nao mexe no reflexo de ninguem: e so a
## ruptura curta, legivel como ruptura, nao como defeito de
## renderizacao. Aprovacao visual do Lukas (A/B) pendente.
##
## Forma escolhida p/ nao editar arquivo de ninguem: um veu
## proprio (1 quad) a 6 cm do vidro, no lado do comodo,
## cobrindo o retangulo do espelho com 1 cm de folga da
## moldura. O shader amostra a tela ja desenhada
## (hint_screen_texture) e devolve a MESMA imagem fatiada em
## bandas horizontais: as bandas desalinham, depois apagam
## p/ o fundo escuro do espelho, depois voltam desalinhadas
## e assentam. A copia espelhada (pedidos_filhas.gd) nao e
## tocada: ela continua sincronizando pose/expressao/roupa
## por baixo do veu, entao a ruptura e da imagem, nao do
## corpo — e some sem deixar estado p/ tras.
##
## Custo: inativo = 0 draw call, 0 _process, quad oculto
## (criado so no primeiro disparo). Ativo (~2,4 s): 1 draw
## call + 1 copia de backbuffer (preco do screen texture no
## Compatibility, igual a lente_estresse.gd). 0 textura nova,
## 0 render target, 0 asset. Deterministico: linha do tempo
## fixa, sem RNG — a mesma piscada toda vez (repetir igual ou
## variar entre semanas e PONTO EM ABERTO do Lukas, T6).
##
## Acessibilidade: nunca clareia acima da imagem original
## (so escurece/dessatura/desloca), 2 rupturas no total em
## ~2,4 s (sem strobe; longe do limite de 3 flashes/s),
## deslocamento maximo 11 px a 1280 de largura. Intensidade
## 1.0 cheia, 0.5 metade (desloca ~5 px, apagao parcial),
## 0.0 = nada acontece (disparar devolve false e quem chama
## segue direto p/ a fala; a cena nao trava esperando).
##
## Fiacao do supervisor (Final 3; 3 linhas, nenhum arquivo
## deste modulo precisa mudar):
##   const Piscada := preload("res://piscada_espelho.gd")
##   _piscada = Piscada.criar(self, intensidade_acessibilidade)
##   # na cena de domingo a noite, mae ja diante do espelho:
##   if not _piscada.disparar("banheiro"):
##       _fala_ate_amanha()  # intensidade 0: direto p/ fala
##   _piscada.terminou.connect(_fala_ate_amanha)
## Espelho "quarto" tambem funciona (corpo inteiro); qual dos
## dois encena o Final 3 e decisao do Lukas. O modulo nao
## sabe de domingo, estresse nem final: quem chama decide
## quando. Nao disparar em rotina comum sem aprovacao dele
## (uso fora do Final 3 segue em aberto).

signal terminou

## Geometria copiada de pedidos_filhas.gd (ESPELHOS, J2):
## centro do plano, tamanho do retangulo e lado do comodo
## (banheiro: pessoa ao norte, lado -1; quarto: ao sul, +1).
## Se o espelho mudar la, atualizar aqui — e o unico acoplamento.
const ESPELHOS := {
    "banheiro": {
        "centro": Vector3(6.10, 1.50, -0.21),
        "tamanho": Vector2(0.80, 0.82), "lado": -1.0,
    },
    "quarto": {
        "centro": Vector3(6.05, 1.35, -5.90),
        "tamanho": Vector2(0.70, 1.70), "lado": 1.0,
    },
}
const DURACAO_PADRAO := 2.4
const DESLOC_MAX_PX := 11.0     # ruptura principal, int. 1
const DESLOC_RUPTURA1_PX := 6.0
const APAGAO_MAX := 0.85        # some p/ fundo, nao p/ preto
const FOLGA_MOLDURA := 0.01     # veu 1 cm dentro do rect
const AFASTAMENTO_VIDRO := 0.06  # copia e volumetrica e a
# frente dela passa ~3 cm do plano p/ dentro do comodo
# (comprime ancorada no olho, pedidos_filhas J2): veu a
# 1,2 cm ficava ATRAS da frente da copia e o reflexo
# desenhava nitido por cima das bandas (visto na captura
# A/B). 6 cm mantem o veu na frente da copia sem encostar
# em quem olha de perto; de frente (cena final) o paralaxe
# contra a moldura nao le, e a borda do veu e fundida.

## Linha do tempo (fracoes da duracao; a 2,4 s: normal ate
## 0,55 s, ruptura 1 em 0,55-0,79, volta, ruptura 2 em
## 1,15-1,58, retorno desalinhado ate 1,90, normal e some).
const F_R1_INI := 0.23
const F_R1_FIM := 0.33
const F_R2_INI := 0.48
const F_R2_FIM := 0.66
const F_RETORNO_FIM := 0.79

const SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform sampler2D screen_texture : hint_screen_texture,
    repeat_disable, filter_linear;
uniform float desloc_px = 0.0;
uniform float apagao = 0.0;
uniform float dessat = 0.0;
uniform vec2 resolucao = vec2(1280.0, 720.0);
uniform vec3 cor_fundo : source_color = vec3(0.16, 0.22, 0.30);
void fragment() {
    // bandas horizontais deterministicas: direcao alterna
    // por banda, 2 bandas puxam mais (le como imagem
    // rasgando, nao como tremida de camera)
    float banda = floor(UV.y * 10.0);
    float sinal = mod(banda, 2.0) * 2.0 - 1.0;
    float forca_banda = 0.55 + 0.45 * step(7.0, banda)
        + 0.25 * step(banda, 1.0);
    vec2 off = vec2(sinal * forca_banda * desloc_px,
        0.35 * desloc_px * (mod(banda, 3.0) - 1.0))
        / resolucao;
    vec3 c = texture(screen_texture, SCREEN_UV + off).rgb;
    float cinza = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(c, vec3(cinza), dessat);
    // apagao por banda: umas somem antes das outras, e o
    // destino e o fundo escuro do espelho (o mesmo de
    // pedidos_filhas), nunca preto puro nem flash claro
    // contraste entre bandas contido de proposito: banda
    // marcada demais le "persiana"/defeito, nao ruptura
    float apagao_banda = clamp(apagao
        * (0.88 + 0.24 * mod(banda * 7.0, 3.0) / 2.0),
        0.0, 1.0);
    c = mix(c, cor_fundo, apagao_banda);
    c *= 1.0 - 0.12 * apagao;
    // borda do veu funde com o vidro p/ nao desenhar o quad
    vec2 borda = smoothstep(0.0, 0.04, UV)
        * smoothstep(1.0, 0.96, UV);
    ALBEDO = c;
    ALPHA = borda.x * borda.y;
}
"""

var _intensidade := 1.0
var _ativo := false
var _manual := false  # harness/check avancam na mao
var _t := 0.0
var _duracao := DURACAO_PADRAO
var _espelho := ""
var _veu: MeshInstance3D
var _material: ShaderMaterial
var _amostra := {"desloc_px": 0.0, "apagao": 0.0,
    "dessat": 0.0, "fase": "inativo"}


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node, intensidade := 1.0) -> Node:
    var piscada = load("res://piscada_espelho.gd").new()
    piscada.name = "PiscadaEspelho"
    pai.add_child(piscada)
    piscada.definir_intensidade(intensidade)
    return piscada


func _ready() -> void:
    set_process(false)  # custo zero ate o primeiro disparo


## 1.0 cheia, 0.5 metade, 0.0 nada (acessibilidade).
## Mudar p/ 0 no meio cancela limpo, sem sinal.
func definir_intensidade(valor: float) -> void:
    _intensidade = clampf(valor, 0.0, 1.0)
    if _intensidade <= 0.0 and _ativo:
        cancelar()


## Dispara a piscada num espelho ("banheiro" ou "quarto").
## Devolve false sem fazer nada se intensidade 0 ou espelho
## desconhecido. Redisparar no meio recomeca do zero.
func disparar(espelho := "banheiro",
        duracao := DURACAO_PADRAO) -> bool:
    if _intensidade <= 0.0 or not ESPELHOS.has(espelho):
        return false
    _espelho = espelho
    _duracao = maxf(duracao, 0.1)
    _t = 0.0
    _ativo = true
    _garantir_veu()
    _posicionar_veu()
    _aplicar_amostra()  # visibilidade vem da amostra
    set_process(not _manual)
    return true


## Cancela sem emitir terminou e sem deixar resto visual.
func cancelar() -> void:
    _ativo = false
    _t = 0.0
    _amostra = {"desloc_px": 0.0, "apagao": 0.0,
        "dessat": 0.0, "fase": "inativo"}
    if _veu:
        _veu.visible = false
    set_process(false)


## Encerra de vez (dono do queue_free e quem chamou criar).
func encerrar() -> void:
    cancelar()
    queue_free()


## Harness de captura/check: avancar na mao via atualizar().
func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)


func _process(delta: float) -> void:
    atualizar(delta)


## Avanca a linha do tempo; no fim esconde o veu, desliga
## o _process e emite terminou uma unica vez.
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    _t += maxf(delta, 0.0)
    if _t >= _duracao:
        _ativo = false
        _amostra = {"desloc_px": 0.0, "apagao": 0.0,
            "dessat": 0.0, "fase": "fim"}
        if _veu:
            _veu.visible = false
        set_process(false)
        terminou.emit()
        return
    _aplicar_amostra()


func estado() -> Dictionary:
    return {
        "ativo": _ativo, "espelho": _espelho, "t": _t,
        "duracao": _duracao, "intensidade": _intensidade,
        "fase": _amostra["fase"],
        "desloc_px": _amostra["desloc_px"],
        "apagao": _amostra["apagao"],
        "dessat": _amostra["dessat"],
        "visivel": _veu != null and _veu.visible,
        "draw_calls": 1 if (_veu != null and _veu.visible)
            else 0,
    }


## Envelope puro e deterministico da piscada: mesma entrada,
## mesma saida, sem RNG nem estado. t em segundos.
static func amostra_em(t: float, duracao: float,
        intensidade: float) -> Dictionary:
    var f := clampf(t / maxf(duracao, 0.1), 0.0, 1.0)
    var i := clampf(intensidade, 0.0, 1.0)
    var desloc := 0.0
    var apagao := 0.0
    var dessat := 0.0
    var fase := "normal"
    if f >= F_R1_INI and f < F_R1_FIM:
        var u := (f - F_R1_INI) / (F_R1_FIM - F_R1_INI)
        var sino := sin(PI * u)
        desloc = DESLOC_RUPTURA1_PX * sino
        apagao = 0.25 * sino
        dessat = 0.20 * sino
        fase = "ruptura_1"
    elif f >= F_R1_FIM and f < F_R2_INI:
        fase = "volta"
    elif f >= F_R2_INI and f < F_R2_FIM:
        var u := (f - F_R2_INI) / (F_R2_FIM - F_R2_INI)
        var sino := sin(PI * u)
        # termina ja no estado do retorno (desalinhada e
        # meio apagada), sem salto na fronteira das fases
        var residuo := u * u * u * (1.0 - sino)
        desloc = DESLOC_MAX_PX * sino + 5.0 * residuo
        apagao = APAGAO_MAX * sino + 0.30 * residuo
        dessat = 0.50 * sino + 0.15 * residuo
        fase = "ruptura_2"
    elif f >= F_R2_FIM and f < F_RETORNO_FIM:
        var u := (f - F_R2_FIM) / (F_RETORNO_FIM - F_R2_FIM)
        var queda := 1.0 - u
        desloc = 5.0 * queda * queda
        apagao = 0.30 * queda
        dessat = 0.15 * queda
        fase = "retorno"
    return {"desloc_px": desloc * i, "apagao": apagao * i,
        "dessat": dessat * i, "fase": fase}


func _aplicar_amostra() -> void:
    _amostra = amostra_em(_t, _duracao, _intensidade)
    if _veu:
        # veu so aparece com ruptura de verdade: amostrar a
        # tela e redesenhar muda a cor mesmo em zero (visto
        # na captura A x volta), e isso daria pop no inicio
        # e no fim da piscada. Trecho normal = sem veu, sem
        # draw call, imagem byte a byte a do espelho real.
        _veu.visible = _ativo and (_amostra["desloc_px"] > 0.01
            or _amostra["apagao"] > 0.001)
    if _material == null:
        return
    _material.set_shader_parameter("desloc_px",
        _amostra["desloc_px"])
    _material.set_shader_parameter("apagao",
        _amostra["apagao"])
    _material.set_shader_parameter("dessat",
        _amostra["dessat"])
    var vp := get_viewport()
    if vp:
        _material.set_shader_parameter("resolucao",
            Vector2(vp.get_visible_rect().size))


func _garantir_veu() -> void:
    if _veu:
        return
    var shader := Shader.new()
    shader.code = SHADER
    _material = ShaderMaterial.new()
    _material.shader = shader
    _material.render_priority = 5  # depois do vidro (transp.)
    _veu = MeshInstance3D.new()
    _veu.name = "VeuPiscada"
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE  # escala real vem do transform
    _veu.mesh = quad
    _veu.material_override = _material
    _veu.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _veu.extra_cull_margin = 2.0  # quad muda de espelho;
    # sem margem o AABB velho culla o veu no outro comodo
    _veu.visible = false
    add_child(_veu)


func _posicionar_veu() -> void:
    var cfg: Dictionary = ESPELHOS[_espelho]
    var centro: Vector3 = cfg["centro"]
    var tamanho: Vector2 = cfg["tamanho"]
    var lado := float(cfg["lado"])
    # quad no plano do espelho, 1,2 cm p/ dentro do comodo;
    # QuadMesh olha p/ +z: no banheiro (comodo ao norte, -z)
    # gira 180 p/ a face e o UV lerem certos dos dois lados
    global_position = centro + Vector3(0.0, 0.0,
        lado * AFASTAMENTO_VIDRO)
    global_rotation = Vector3(0.0,
        0.0 if lado > 0.0 else PI, 0.0)
    scale = Vector3(tamanho.x - FOLGA_MOLDURA * 2.0,
        tamanho.y - FOLGA_MOLDURA * 2.0, 1.0)
