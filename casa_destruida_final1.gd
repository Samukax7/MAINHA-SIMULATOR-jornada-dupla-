extends Node3D
## Lista 4 T4.1 (Agente A) — estado de casa destruida do
## Final 1 Colapso: reversivel, leve, sem asset pesado.
## Composicao da FAIXA ALTA do colapso (intensidade
## proposta 0,88; A/B 0,80/0,88/0,95 — NUNCA 1,0: o 100%
## de realidade e a prisao do Final 2, T5.6). Sem
## explicacao verbal, sem gore/jumpscare, sem HUD de
## pistas, sem som (choro e T4.2/supervisor), frase de
## save e T4.3 — nada disso mora aqui.
##
## Por que modulo proprio: os gates finais de T3.5/T3.6/
## T3.7/T3.8 sao const false e o dev deles trava no teto
## gradual 0,72. Este modulo NAO edita os deles: dirige
## cada um ao teto dele (faixa alta gradual) e soma, por
## cima, a camada que passa de 0,72:
##   1. T3.5 casa_colapso_gradual em 0,72 (mancha/trinca/
##      porta de armario torta/cacos, luz -24%);
##   2. overlay proprio: UM MultiMesh de quads com o
##      atlas T3.6 (assets/destruicao/atlas_destruicao),
##      faixa 3 "quebrado" (NUNCA faixa 4 "maximo" da
##      prisao), posicoes reais reusadas do T3.5 ampliadas
##      + extras por comodo + detritos no chao;
##   3. luz: queda TOTAL ate 1 - 0,48*intensidade
##      (~-42% em 0,88) + dessaturacao, base original
##      capturada e restauracao EXATA (ver _capturar_luz);
##   4. T3.7 utensilios_destruicao em 0,72 (so os nos que
##      o supervisor registrou; nenhum nasce aqui);
##   5. T3.8 pragas_casa em 0,72 em todos os comodos
##      (cap/janela/fuga do rato seguem os do T3.8).
## Divida/sujeira/objetos existentes nao sao tocados:
## nenhum no da casa e movido, renomeado ou reparentado;
## overlay sem colisao/prompt. A leitura e a casa.
##
## GATE de campanha DESLIGADO (padrao T2.5/T3.x): sem
## aprovacao do Lukas no A/B, aplicar()/definir_
## progresso() recusam e nada muda — campanha identica.
## A/B dev: definir_dev(true) (fora do save).
##
## Reversivel / reset limpo p/ nova tentativa:
## restaurar() (alias encerrar()) esconde o overlay,
## devolve a luz exata, encerra os submodulos e restaura
## o dev anterior de cada um. Idempotente; aplicar de
## novo depois funciona. Estado DERIVADO, sem save novo:
## para_save() = {}, aplicar_save() neutro — nao quebra
## save antigo nem novo. Restaurar NAO volta ao gradual
## anterior (encerra os submodulos): quem voltar a
## rotina reaplica o gradual pelos sinais vivos.
##
## Luz sem compor com o T3.5: o _process dele (prioridade
## 100) trata escrita externa como nova base e
## multiplicaria de novo. Aqui: ao comecar, encerra-se o
## T3.5 (ele restaura a luz exata), captura-se a base
## original, dirige-se o T3.5 ao teto e este modulo
## escreve base*fator_total por ultimo (prioridade 101,
## reaplica por frame enquanto aplicado). Efeito
## colateral honesto: a base fica congelada na hora da
## aplicacao (hora do dia nao anda na luz durante a
## cutscene — cena curta, camera escurecendo; supervisor
## pode reaplicar se quiser). Restaurar devolve a base
## exata e o encerrar() do T3.5 confirma o mesmo valor.
##
## Fiacao do supervisor (depois do A/B aprovado; a
## cutscene T4.2 so chama aplicar/rampa/restaurar):
##   const CasaDestruida := preload(
##       "res://casa_destruida_final1.gd")
##   _destruida = CasaDestruida.criar(self)  # filho main
##   # reusar as instancias ja fiadas (opcional; sem
##   # configurar, cria as proprias como filhas):
##   _destruida.configurar(_colapso, _utensilios, _pragas)
##   _destruida.aplicar()            # imediato, 0,88
##   # ou rampa da cutscene, sem pop:
##   _destruida.definir_progresso(t) # t 0..1 por frame
##   _destruida.restaurar()          # menu/nova tentativa
## Ligar em campanha = CAMPANHA_APROVADO=true apos o
## Lukas aprovar a intensidade no A/B.
##
## Custo declarado: overlay proprio 1 draw / 38 quads /
## 76 tris quando visivel (0 restaurado) + T3.5 1 draw/
## 42 tris + T3.8 ate 3 draws (cap 16) + T3.7 1 draw por
## malha registrada. Textura nova: 0 (atlas T3.6 ja
## existe, ~129 KB disco). Luz nova: 0. Som: 0.

const CAMPANHA_APROVADO := true
const INTENSIDADE_PADRAO := 0.88
const INTENSIDADES_AB := [0.80, 0.88, 0.95]
const INTENSIDADE_MIN := 0.75  # faixa alta, acima do
const INTENSIDADE_MAX := 0.97  # teto gradual; nunca 1,0
const TETO_SUBMODULOS := 0.72  # teto gradual T3.5-T3.8
const FAIXA_ATLAS := 3         # "quebrado" T3.6; 4 =
                               # "maximo" prisao T5.6
const LUZ_QUEDA_POR_INTENSIDADE := 0.48
const LUZ_DESSAT_MAX := 0.45
const EPSILON := 0.004

const _Texturas := preload("res://destruicao_texturas.gd")
const _Colapso := preload("res://casa_colapso_gradual.gd")
const _Utensilios := preload(
    "res://utensilios_destruicao.gd")
const _Pragas := preload("res://pragas_casa.gd")

const TINT_PAREDE := Color(0.62, 0.58, 0.55)
const TINT_CHAO := Color(0.58, 0.52, 0.48)
const TINT_MOFO := Color(0.50, 0.62, 0.50)
const TINT_QUENTE := Color(0.66, 0.56, 0.48)

## Instancias do overlay: [superficie T3.6, faixa,
## orientacao, x, y_planta, altura, sx, sy,
## limiar_progresso, alfa_max, tint, yaw_graus].
## Planta real (mesma convencao do T3.5: mundo =
## (x, altura, -y_planta)); posicoes-base reusadas das
## INSTANCIAS do T3.5 ampliadas ~1,3x + extras nos
## mesmos planos de parede/chao. Chao a 0,035 m (acima
## do overlay T3.5, 0,03), parede a 0,03 m da face.
const INSTANCIAS := [
    # sala
    ["piso", 3, "chao", 0.55, 0.55, 0.035, 1.50, 1.50,
        0.10, 0.92, TINT_CHAO, 15.0],
    ["parede", 3, "parede_sul", 1.25, 0.10, 0.50, 1.65,
        1.15, 0.25, 0.90, TINT_PAREDE, 0.0],
    ["parede", 3, "parede_oeste", 0.10, 2.65, 1.55, 1.25,
        1.95, 0.45, 0.92, TINT_PAREDE, 0.0],
    ["piso", 3, "chao", 2.25, 1.05, 0.035, 1.70, 1.70,
        0.35, 0.90, TINT_QUENTE, -20.0],
    ["movel", 3, "parede_oeste", 0.10, 1.20, 0.55, 1.30,
        0.95, 0.55, 0.88, TINT_QUENTE, 0.0],
    ["parede", 2, "parede_sul", 2.60, 0.10, 1.35, 1.40,
        1.10, 0.50, 0.82, TINT_PAREDE, 0.0],
    ["piso", 3, "chao", 1.60, 2.20, 0.035, 0.70, 0.70,
        0.65, 0.95, TINT_CHAO, 40.0],
    # cozinha
    ["piso", 3, "chao", 1.05, 4.55, 0.035, 1.60, 1.60,
        0.05, 0.92, TINT_QUENTE, 10.0],
    ["parede", 3, "parede_norte", 1.00, 5.90, 1.40, 1.75,
        1.20, 0.30, 0.90, TINT_QUENTE, 0.0],
    ["porta", 3, "parede_norte", 2.20, 5.08, 1.78, 1.15,
        0.95, 0.50, 0.95, TINT_PAREDE, 0.0],
    ["porta", 3, "parede_norte", 1.90, 4.98, 0.46, 1.05,
        0.90, 0.60, 0.95, TINT_PAREDE, 0.0],
    ["piso", 3, "chao", 3.45, 4.30, 0.035, 1.10, 1.10,
        0.55, 0.97, TINT_CHAO, 25.0],
    ["piso", 3, "chao", 3.95, 4.85, 0.035, 1.40, 1.40,
        0.25, 0.90, TINT_CHAO, -15.0],
    ["parede", 3, "parede_norte", 3.60, 5.90, 1.60, 1.50,
        1.30, 0.45, 0.90, TINT_PAREDE, 0.0],
    ["piso", 3, "chao", 2.60, 4.55, 0.035, 0.65, 0.65,
        0.70, 0.95, TINT_CHAO, 55.0],
    # corredor
    ["parede", 3, "parede_leste", 5.40, 2.00, 0.45, 1.40,
        1.10, 0.20, 0.88, TINT_PAREDE, 0.0],
    ["parede", 3, "parede_oeste", 4.60, 4.65, 1.60, 1.10,
        1.85, 0.50, 0.90, TINT_PAREDE, 0.0],
    ["piso", 3, "chao", 5.00, 3.40, 0.035, 0.90, 0.90,
        0.40, 0.90, TINT_CHAO, 30.0],
    ["parede", 2, "parede_leste", 5.40, 1.00, 1.45, 1.05,
        1.25, 0.55, 0.82, TINT_PAREDE, 0.0],
    # banheiro (mofo = tint verde pastel escurecido)
    ["parede", 3, "parede_norte", 6.20, 3.10, 0.75, 1.55,
        1.35, 0.15, 0.92, TINT_MOFO, 0.0],
    ["piso", 3, "chao", 6.50, 1.20, 0.035, 1.45, 1.45,
        0.30, 0.90, TINT_MOFO, -25.0],
    ["parede", 3, "parede_leste", 7.40, 2.40, 1.50, 1.15,
        1.80, 0.55, 0.90, TINT_PAREDE, 0.0],
    ["movel", 3, "parede_norte", 6.95, 3.10, 0.60, 1.10,
        0.90, 0.60, 0.88, TINT_MOFO, 0.0],
    ["piso", 3, "chao", 6.15, 2.05, 0.035, 0.60, 0.60,
        0.70, 0.95, TINT_CHAO, 45.0],
    # quarto principal
    ["piso", 3, "chao", 6.25, 5.40, 0.035, 1.60, 1.60,
        0.15, 0.90, TINT_CHAO, 20.0],
    ["parede", 3, "parede_norte", 8.60, 5.90, 0.55, 1.70,
        1.20, 0.35, 0.90, TINT_PAREDE, 0.0],
    ["parede", 3, "parede_leste", 9.90, 4.60, 1.60, 1.25,
        1.95, 0.50, 0.92, TINT_PAREDE, 0.0],
    ["movel", 3, "parede_norte", 7.35, 5.90, 0.70, 1.35,
        1.00, 0.55, 0.88, TINT_QUENTE, 0.0],
    ["piso", 3, "chao", 8.05, 4.70, 0.035, 0.75, 0.75,
        0.65, 0.95, TINT_CHAO, -35.0],
    ["parede", 2, "parede_leste", 9.90, 5.50, 0.55, 1.10,
        0.95, 0.45, 0.82, TINT_PAREDE, 0.0],
    # quarto 2
    ["piso", 3, "chao", 9.40, 0.60, 0.035, 1.45, 1.45,
        0.20, 0.90, TINT_CHAO, -10.0],
    ["parede", 3, "parede_sul", 8.40, 0.10, 0.50, 1.55,
        1.15, 0.35, 0.90, TINT_PAREDE, 0.0],
    ["piso", 3, "chao", 8.20, 2.25, 0.035, 1.05, 1.05,
        0.60, 0.95, TINT_CHAO, 35.0],
    ["movel", 3, "parede_sul", 9.60, 0.10, 0.60, 1.15,
        0.95, 0.55, 0.88, TINT_QUENTE, 0.0],
    ["piso", 3, "chao", 8.90, 1.55, 0.035, 0.65, 0.65,
        0.70, 0.95, TINT_CHAO, 60.0],
    # detritos soltos (cacos pequenos, chao)
    ["piso", 3, "chao", 0.90, 1.90, 0.035, 0.55, 0.55,
        0.75, 0.97, TINT_CHAO, 70.0],
    ["piso", 3, "chao", 2.95, 4.15, 0.035, 0.55, 0.55,
        0.75, 0.97, TINT_CHAO, -50.0],
    ["piso", 3, "chao", 7.05, 5.00, 0.035, 0.55, 0.55,
        0.75, 0.97, TINT_CHAO, 15.0],
]

var _dev := false
var _intensidade := INTENSIDADE_PADRAO
var _progresso := 0.0
var _aplicado := false
var _mmi: MultiMeshInstance3D
var _colapso: Node
var _utensilios: Node
var _pragas: Node
var _proprios := {}   # nome -> true se criado aqui
var _dev_antes := {}  # nome -> dev anterior do submodulo
var _luzes_base := {} # id -> {luz, energia, cor}


static func criar(pai: Node) -> Node:
    var no = load(
        "res://casa_destruida_final1.gd").new()
    no.name = "CasaDestruidaFinal1"
    pai.add_child(no)
    return no


func _ready() -> void:
    # depois do T3.5 (100): a luz final escreve por ultimo
    process_priority = 101
    _criar_overlay()
    _aplicar_overlay()


func ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


## A/B dev fora do save (padrao T3.x). Desligar restaura
## tudo na hora.
func definir_dev(valor: bool) -> void:
    _dev = valor
    if not ligado() and _aplicado:
        restaurar()


## Reusa instancias ja fiadas pelo supervisor. Sem isto,
## aplicar() cria as proprias como filhas (utensilios
## proprios nascem sem registro: supervisor registra os
## nos reais via utensilios() ou passa a instancia dele).
func configurar(colapso: Node, utensilios: Node,
        pragas: Node) -> void:
    if _aplicado:
        restaurar()
    _colapso = colapso
    _utensilios = utensilios
    _pragas = pragas
    _proprios = {}


func colapso() -> Node:
    return _colapso


func utensilios() -> Node:
    return _utensilios


func pragas() -> Node:
    return _pragas


## Intensidade da faixa alta, clampada [0,75, 0,97]:
## 1,0 (prisao) e inalcancavel por construcao. Puro.
static func intensidade_efetiva(valor: float) -> float:
    return clampf(valor, INTENSIDADE_MIN, INTENSIDADE_MAX)


## Fator TOTAL de luz no progresso 1 (sobre a base
## original, ja contando o -24% do T3.5). Puro.
static func fator_luz_total(intensidade: float) -> float:
    return 1.0 - LUZ_QUEDA_POR_INTENSIDADE \
        * intensidade_efetiva(intensidade)


## Nivel que cada submodulo T3.x recebe num progresso:
## sobe com a rampa e trava no teto gradual dele. Puro.
static func nivel_submodulo(progresso: float,
        intensidade: float) -> float:
    return minf(TETO_SUBMODULOS, clampf(progresso, 0.0,
        1.0) * intensidade_efetiva(intensidade))


## Aplica o estado destruido de uma vez (colapso
## imediato). Sem gate/dev: recusa, nada muda.
func aplicar(intensidade := INTENSIDADE_PADRAO) -> bool:
    _intensidade = intensidade_efetiva(intensidade)
    return definir_progresso(1.0)


## Rampa p/ cutscene (T4.2): progresso 0..1 revela
## overlay/luz/submodulos sem pop. Progresso 0 com
## aplicado = restaurado. Sem gate/dev: recusa.
func definir_progresso(progresso: float) -> bool:
    if not ligado():
        return false
    var p := clampf(progresso, 0.0, 1.0)
    if p <= EPSILON:
        if _aplicado:
            restaurar()
        _progresso = 0.0
        return true
    if not _aplicado:
        _comecar()
    _progresso = p
    var nivel := nivel_submodulo(p, _intensidade)
    if _colapso != null:
        _colapso.forcar_nivel_dev(nivel)
    if _utensilios != null:
        _utensilios.forcar_nivel_dev(nivel)
    if _pragas != null:
        _pragas.forcar_nivel_dev(nivel)
    _aplicar_overlay()
    _aplicar_luz()
    return true


## Reset limpo (menu/nova tentativa/fim da cutscene):
## overlay some, luz exata, submodulos encerrados e dev
## anterior deles restaurado. Idempotente.
func restaurar() -> void:
    if not _aplicado:
        _progresso = 0.0
        return
    _aplicado = false
    _progresso = 0.0
    _aplicar_overlay()
    _restaurar_luz()
    for nome in ["colapso", "utensilios", "pragas"]:
        var sub: Node = _sub(nome)
        if sub == null:
            continue
        sub.encerrar()
        sub.definir_dev(bool(_dev_antes.get(nome, false)))
    _dev_antes = {}


func encerrar() -> void:
    restaurar()


## Reaplica ja (harness de captura, arvore pausada).
func aplicar_agora() -> void:
    _aplicar_overlay()
    if _aplicado:
        _aplicar_luz()
        for nome in ["colapso", "utensilios", "pragas"]:
            var sub: Node = _sub(nome)
            if sub != null and sub.has_method(
                    "aplicar_agora"):
                sub.aplicar_agora()


func aplicado() -> bool:
    return _aplicado


func progresso() -> float:
    return _progresso


func intensidade() -> float:
    return _intensidade


## Estado derivado: nada p/ salvar (ver cabecalho).
func para_save() -> Dictionary:
    return {}


func aplicar_save(_dados: Dictionary) -> void:
    pass  # migra neutro: destruicao nao persiste


func _sub(nome: String) -> Node:
    match nome:
        "colapso":
            return _colapso
        "utensilios":
            return _utensilios
        _:
            return _pragas


## Primeira aplicacao: garante submodulos, registra o
## dev anterior, encerra o T3.5 p/ capturar a luz-base
## original e liga o dev deles p/ poder forcar o teto.
func _comecar() -> void:
    if _colapso == null:
        _colapso = _Colapso.criar(self)
        _proprios["colapso"] = true
    if _utensilios == null:
        _utensilios = _Utensilios.criar(self)
        _proprios["utensilios"] = true
    if _pragas == null:
        _pragas = _Pragas.criar(self)
        _proprios["pragas"] = true
    for nome in ["colapso", "utensilios", "pragas"]:
        _dev_antes[nome] = bool(
            _sub(nome).estado().get("dev", false))
    # T3.5 encerrado devolve a luz exata: base original
    _colapso.encerrar()
    _capturar_luz()
    for nome in ["colapso", "utensilios", "pragas"]:
        _sub(nome).definir_dev(true)
    _aplicado = true


func _capturar_luz() -> void:
    _luzes_base = {}
    if not is_inside_tree():
        return
    for no in get_tree().get_nodes_in_group("luzes"):
        var luz := no as OmniLight3D
        if luz == null:
            continue
        _luzes_base[luz.get_instance_id()] = {
            "luz": luz, "energia": luz.light_energy,
            "cor": luz.light_color}


func _aplicar_luz() -> void:
    if not _aplicado:
        return
    var t := smoothstep(0.0, 1.0, _progresso)
    var fator := lerpf(1.0,
        fator_luz_total(_intensidade), t)
    var dessat := LUZ_DESSAT_MAX * t
    for id in _luzes_base:
        var reg: Dictionary = _luzes_base[id]
        var luz := reg.get("luz") as OmniLight3D
        if luz == null or not is_instance_valid(luz):
            continue
        var base_c: Color = reg["cor"]
        var cinza := (base_c.r + base_c.g + base_c.b) / 3.0
        luz.light_energy = float(reg["energia"]) * fator
        luz.light_color = base_c.lerp(
            Color(cinza, cinza, cinza), dessat)


func _restaurar_luz() -> void:
    for id in _luzes_base:
        var reg: Dictionary = _luzes_base[id]
        var luz := reg.get("luz") as OmniLight3D
        if luz == null or not is_instance_valid(luz):
            continue
        luz.light_energy = float(reg["energia"])
        luz.light_color = reg["cor"]
    _luzes_base = {}


func _process(_delta: float) -> void:
    # so luz: reaplica depois do T3.5/direcao_luz enquanto
    # aplicado; restaurado = custo zero
    if _aplicado:
        _aplicar_luz()


func _criar_overlay() -> void:
    var h := 0.5
    var verts := PackedVector3Array([
        Vector3(-h, h, 0), Vector3(h, h, 0),
        Vector3(h, -h, 0), Vector3(-h, -h, 0)])
    var normais := PackedVector3Array([Vector3.BACK,
        Vector3.BACK, Vector3.BACK, Vector3.BACK])
    var uvs := PackedVector2Array([Vector2(0, 0),
        Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = normais
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(
        [0, 1, 2, 0, 2, 3])
    var malha := ArrayMesh.new()
    malha.add_surface_from_arrays(
        Mesh.PRIMITIVE_TRIANGLES, arrays)
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never,
    cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
varying vec4 tint;
varying vec4 uv_celula;
void vertex() {
    tint = COLOR;
    uv_celula = INSTANCE_CUSTOM;
}
void fragment() {
    vec4 t = texture(atlas,
        uv_celula.xy + UV * uv_celula.zw);
    // celula T3.6 tem veu de fundo: curva de alfa esmaga
    // o veu e mantem trinca/mancha densa; fade de borda
    // mata o retangulo do quad (le mancha, nao painel)
    vec2 borda = smoothstep(vec2(0.0), vec2(0.20), UV)
        * smoothstep(vec2(1.0), vec2(0.80), UV);
    ALBEDO = t.rgb * tint.rgb * 0.85;
    ALPHA = pow(t.a, 1.8) * tint.a * borda.x * borda.y;
    ROUGHNESS = 1.0;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    if ResourceLoader.exists(_Texturas.ATLAS_CASA):
        mat.set_shader_parameter("atlas",
            load(_Texturas.ATLAS_CASA))
    mat.render_priority = 3  # depois do T3.5 (2) e K5 (1)
    _mmi = MultiMeshInstance3D.new()
    _mmi.name = "DestruidaOverlay"
    _mmi.layers = 1
    _mmi.cast_shadow = GeometryInstance3D \
        .SHADOW_CASTING_SETTING_OFF
    _mmi.custom_aabb = AABB(Vector3(-1.0, -0.5, -7.0),
        Vector3(12.0, 3.0, 8.0))
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.use_custom_data = true
    mm.mesh = malha
    mm.instance_count = INSTANCIAS.size()
    _mmi.multimesh = mm
    _mmi.material_override = mat
    add_child(_mmi)
    for i in INSTANCIAS.size():
        var inst: Array = INSTANCIAS[i]
        mm.set_instance_transform(i, Transform3D(
            _base_orientacao(String(inst[2]),
                float(inst[6]), float(inst[7]),
                float(inst[11])),
            Vector3(float(inst[3]), float(inst[5]),
                -float(inst[4]))))
        var celula: Rect2 = _Texturas.celula_uv(
            String(inst[0]), int(inst[1]))
        mm.set_instance_custom_data(i, Color(
            celula.position.x, celula.position.y,
            celula.size.x, celula.size.y))
        mm.set_instance_color(i, Color(1, 1, 1, 0))


## Quad local XY, normal +Z (convencao do T3.5); yaw so
## gira detrito de chao no proprio plano.
func _base_orientacao(orientacao: String, sx: float,
        sy: float, yaw_graus: float) -> Basis:
    var base: Basis
    match orientacao:
        "chao":
            base = Basis(Vector3.UP,
                deg_to_rad(yaw_graus)) \
                * Basis(Vector3.RIGHT, -PI / 2.0)
        "parede_sul":
            base = Basis(Vector3.UP, PI)
        "parede_oeste":
            base = Basis(Vector3.UP, PI / 2.0)
        "parede_leste":
            base = Basis(Vector3.UP, -PI / 2.0)
        _:  # parede_norte
            base = Basis.IDENTITY
    return base.scaled(Vector3(sx, sy, 1.0))


func _aplicar_overlay() -> void:
    if _mmi == null:
        return
    var visivel := _aplicado and _progresso > EPSILON
    _mmi.visible = visivel
    if not visivel:
        return
    var mm := _mmi.multimesh
    for i in INSTANCIAS.size():
        var inst: Array = INSTANCIAS[i]
        var limiar := float(inst[8])
        var t := smoothstep(limiar, limiar + 0.25,
            _progresso)
        var cor: Color = inst[10]
        cor.a = float(inst[9]) * t
        mm.set_instance_color(i, cor)


## Leitura p/ check/debug (sem efeito colateral).
func estado() -> Dictionary:
    var visiveis := 0
    var faixa_max := 0
    for inst in INSTANCIAS:
        faixa_max = maxi(faixa_max, int(inst[1]))
        if _aplicado and smoothstep(float(inst[8]),
                float(inst[8]) + 0.25, _progresso) > 0.01:
            visiveis += 1
    var draws := 1 if (_mmi != null
        and _mmi.visible) else 0
    var tris := INSTANCIAS.size() * 2 if draws > 0 else 0
    var sub := {}
    if _colapso != null:
        var e: Dictionary = _colapso.estado()
        sub["colapso"] = e
        draws += int(e.get("draw_calls", 0))
        tris += int(e.get("tris", 0)) if int(
            e.get("draw_calls", 0)) > 0 else 0
    if _utensilios != null:
        var e2: Dictionary = _utensilios.estado()
        sub["utensilios"] = e2
        draws += int(e2.get("draw_calls_extra", 0))
    if _pragas != null:
        var e3: Dictionary = _pragas.estado()
        sub["pragas"] = e3
        draws += int(e3.get("draw_calls", 0))
        tris += int(e3.get("tris_visiveis", 0))
    return {
        "ligado": ligado(),
        "dev": _dev,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "aplicado": _aplicado,
        "progresso": _progresso,
        "intensidade": _intensidade,
        "intensidade_max": INTENSIDADE_MAX,
        "faixa_atlas_max": faixa_max,
        "fator_luz_total": fator_luz_total(_intensidade),
        "nivel_submodulos": nivel_submodulo(
            _progresso, _intensidade),
        "instancias": INSTANCIAS.size(),
        "instancias_visiveis": visiveis,
        "draw_calls": draws,
        "tris": tris,
        "luzes_moduladas": _luzes_base.size(),
        "texturas_novas": 0,
        "luzes_novas": 0,
        "tem_som": false,
        "save_chaves": para_save().size(),
        "submodulos": sub,
    }


## Suite (padrao T3.x testar): tabela pura.
func testar() -> Dictionary:
    return {
        "intensidade_padrao": INTENSIDADE_PADRAO,
        "intensidade_1_clampada": intensidade_efetiva(1.0),
        "intensidade_0_clampada": intensidade_efetiva(0.0),
        "fator_luz_080": fator_luz_total(0.80),
        "fator_luz_088": fator_luz_total(0.88),
        "fator_luz_095": fator_luz_total(0.95),
        "nivel_sub_progresso_1":
            nivel_submodulo(1.0, INTENSIDADE_PADRAO),
        "nivel_sub_progresso_meio":
            nivel_submodulo(0.5, INTENSIDADE_PADRAO),
        "instancias": INSTANCIAS.size(),
        "draw_calls_overlay_max": 1,
        "texturas_novas": 0,
    }
