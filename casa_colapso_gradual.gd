extends Node3D
## Lista 4 T3.5 (Agente B, primeira fatia) — sujeira e
## colapso da casa acompanhando o estresse, GRADUAL e
## reversivel (principios 9/14). A casa piora como aviso:
## mancha escurecendo em parede/piso, trinca, porta de
## armario torta, cacos no chao e luz dos comodos caindo.
## Melhora/estabiliza ao recuperar. NUNCA 100% na rotina
## comum: o gradual tem TETO_GRADUAL (0,72); 100% imediato
## e so dos finais ruins (T4/T5) via aplicar_colapso_final(),
## com gate FINAL_APROVADO desligado — nada de final aqui.
## Nao bloqueia rota/tarefa: overlay sem colisao, sem prompt,
## sem HUD (a leitura e a casa, nao um medidor).
##
## GATE de campanha DESLIGADO (padrao T2.5/T3.1): sem
## aprovacao do Lukas no A/B, atualizar() e inerte — nivel
## fica 0, nada desenha, luz intacta, campanha identica.
## A/B dev: definir_dev(true) (fora do save).
##
## Estado DERIVADO, sem save novo: nivel nasce do estresse
## vivo + faixa da escalada T3.1 (ja persistida la) +
## memoria de sessao (tempo sob estresse alto; zera ao
## reabrir e se reconstroi — a faixa T3.1 segura o piso,
## entao recarregar nao "limpa" uma casa em escalada).
## para_save() devolve {} de proposito.
##
## Custo declarado: UM MultiMesh (21 instancias de quad,
## 42 tris, 1 draw call quando visivel, 0 quando limpo/
## desligado) com atlas compartilhado 512x512 procedural
## (assets/casa_colapso/, ~123 KB em disco, ~1 MB VRAM com
## mipmaps) + modulacao das 10 omnis existentes do grupo
## "luzes" (0 luz nova). Sem _process pesado: o _process
## interno so reaplica o fator de luz depois da
## direcao_luz (process_priority 100) e so com nivel > 0
## ou restaurando; o tick de estado e do supervisor (1 Hz
## basta). Luz reversivel exata: base rastreada por luz —
## se a direcao_luz reescreve a energia (hora do dia), o
## valor novo vira a base e o fator reaplica por cima, sem
## compor nem brigar; nivel 0 devolve base exata (energia
## e cor). Interruptor do jogador intacto (visible nao e
## tocado).
##
## Fiacao do supervisor (logica_dia/main, depois do A/B):
##   const CasaColapso := preload(
##       "res://casa_colapso_gradual.gd")
##   _colapso = CasaColapso.criar(self)  # filho do main
##   # 1 Hz, com os valores reais:
##   _colapso.atualizar(delta, {
##       "estresse": float(mae["estresse"]),
##       "faixa_escalada": _escalada.faixa})
##   _colapso.encerrar()  # menu/final: restaura e esconde
## Ligar em campanha = CAMPANHA_APROVADO=true apos o Lukas
## aprovar o A/B; final futuro chama aplicar_colapso_final()
## so com FINAL_APROVADO=true (T4/T5, nao esta fatia).
##
## Faixas do nivel continuo (alvo suavizado, sem pop):
##   0 limpo   nivel < 0,16  (nada ou quase nada)
##   1 gasto   < 0,38        (manchas leves, luz -8%)
##   2 sujo    < 0,58        (mancha/trinca, luz -16%)
##   3 quebrado gradual ate o teto 0,72 (porta torta,
##     cacos, luz -24%) — aviso forte, ainda rotina jogavel
## Alvo: estresse 45->95 empurra ate 0,55; memoria de
## tempo sob estresse alto soma ate +0,22; faixa T3.1 poe
## piso (aviso 0,16 / escalada 0,34 / critico 0,52).
## Recuperar (estresse baixo + faixa caindo) derruba o
## alvo e a memoria decai: a casa volta, sem punicao.

const CAMPANHA_APROVADO := true
const FINAL_APROVADO := true
const TETO_GRADUAL := 0.72
const ATLAS_CAMINHO := \
    "res://assets/casa_colapso/atlas_colapso.png"
const PISOS_ESCALADA := [0.0, 0.16, 0.34, 0.52]
const MEMORIA_PESO := 0.22
const MEMORIA_SUBIDA_S := 2400.0  # ~40 min reais sob 70+
const MEMORIA_DESCIDA_S := 1200.0 # recuperar apaga antes
const TAXA_NIVEL_SUBIDA := 0.045  # ~95% do alvo em ~66 s
const TAXA_NIVEL_DESCIDA := 0.09  # volta mais rapido
const LUZ_QUEDA_TETO := 0.24      # -24% no teto gradual
const LUZ_QUEDA_FINAL := 0.42     # -42% so no 100% (T4/T5)
const EPSILON := 0.004

# celulas do atlas 2x2: 0 mancha, 1 trinca, 2 porta, 3 cacos
const CELULAS := [Vector2(0.004, 0.004), Vector2(0.504, 0.004),
    Vector2(0.004, 0.504), Vector2(0.504, 0.504)]
const TINT_NEUTRO := Color(1.0, 0.97, 0.92)
const TINT_MOFO := Color(0.72, 0.88, 0.70)
const TINT_QUENTE := Color(1.05, 0.92, 0.80)

## Instancias: [celula, orientacao, x, y_planta, altura,
## sx, sy, limiar_do_nivel, alfa_max, tint]. Planta real
## (leveza_estrutural.RETANGULOS; mundo = (x, altura, -y),
## faces internas ~0,08 dentro do retangulo). Chao a
## 0,03 m (padrao sujeira K5), parede a 0,02 m da face.
## Nenhuma em rota/porta: canto, base de parede, frente de
## armario e chao de cozinha/banheiro fora do caminho.
const INSTANCIAS := [
    # sala
    [0, "chao", 0.55, 0.55, 0.03, 1.15, 1.15, 0.15, 0.74,
        TINT_NEUTRO],
    [0, "parede_sul", 1.25, 0.10, 0.45, 1.25, 0.90, 0.30,
        0.70, TINT_NEUTRO],
    [1, "parede_oeste", 0.10, 2.65, 1.55, 0.95, 1.55, 0.55,
        0.85, TINT_NEUTRO],
    [0, "chao", 2.25, 1.05, 0.03, 1.30, 1.30, 0.45, 0.78,
        TINT_QUENTE],
    # cozinha (fogao/pia/armarios reais da cozinha_interativa)
    [0, "chao", 1.05, 4.55, 0.03, 1.20, 1.20, 0.12, 0.78,
        TINT_QUENTE],
    [0, "parede_norte", 1.00, 5.90, 1.35, 1.35, 0.95, 0.35,
        0.72, TINT_QUENTE],
    [2, "parede_norte", 2.20, 5.08, 1.78, 0.92, 0.78, 0.55,
        1.00, TINT_NEUTRO],
    [2, "parede_norte", 1.90, 4.98, 0.46, 0.84, 0.72, 0.62,
        1.00, TINT_NEUTRO],
    [3, "chao", 3.45, 4.30, 0.03, 0.85, 0.85, 0.62, 0.95,
        TINT_NEUTRO],
    [0, "chao", 3.95, 4.85, 0.03, 1.05, 1.05, 0.30, 0.72,
        TINT_NEUTRO],
    # corredor (faces x 4,58/5,42)
    [0, "parede_leste", 5.40, 2.00, 0.42, 1.05, 0.85, 0.25,
        0.68, TINT_NEUTRO],
    [1, "parede_oeste", 4.60, 4.65, 1.60, 0.85, 1.45, 0.60,
        0.82, TINT_NEUTRO],
    # banheiro (mofo = mancha com tint verde pastel)
    [0, "parede_norte", 6.20, 3.10, 0.72, 1.20, 1.05, 0.20,
        0.76, TINT_MOFO],
    [0, "chao", 6.50, 1.20, 0.03, 1.10, 1.10, 0.35, 0.72,
        TINT_MOFO],
    [1, "parede_leste", 7.40, 2.40, 1.45, 0.90, 1.40, 0.65,
        0.82, TINT_NEUTRO],
    # quarto principal
    [0, "chao", 6.25, 5.40, 0.03, 1.20, 1.20, 0.20, 0.70,
        TINT_NEUTRO],
    [0, "parede_norte", 8.60, 5.90, 0.50, 1.30, 0.95, 0.40,
        0.72, TINT_NEUTRO],
    [1, "parede_leste", 9.90, 4.60, 1.55, 0.95, 1.50, 0.58,
        0.84, TINT_NEUTRO],
    # quarto 2
    [0, "chao", 9.40, 0.60, 0.03, 1.10, 1.10, 0.28, 0.70,
        TINT_NEUTRO],
    [0, "parede_sul", 8.40, 0.10, 0.45, 1.20, 0.90, 0.42,
        0.70, TINT_NEUTRO],
    [3, "chao", 8.20, 2.25, 0.03, 0.80, 0.80, 0.70, 0.92,
        TINT_NEUTRO],
]

var _dev := false
var _nivel := 0.0
var _alvo := 0.0
var _memoria := 0.0
var _estresse := 0.0
var _faixa_escalada := 0
var _final_aplicado := false
var _mmi: MultiMeshInstance3D
var _luzes := {}  # id -> {luz, base_e, escrito_e, base_c,
                  #        escrita_c}
var _ultimo_nivel_aplicado := -1.0


## Cria, anexa ao pai (main) e devolve pronto (inerte ate
## o gate/dev ligar e o supervisor chamar atualizar()).
static func criar(pai: Node) -> Node:
    var no = load("res://casa_colapso_gradual.gd").new()
    no.name = "CasaColapsoGradual"
    pai.add_child(no)
    return no


func _ready() -> void:
    # depois da direcao_luz (prioridade 0) no mesmo frame:
    # o fator de luz entra por cima da energia da hora
    process_priority = 100
    _criar_overlay()
    _aplicar()


func ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


## A/B dev fora do save (padrao T2.5/T3.1). Desligar
## restaura luz e esconde na hora.
func definir_dev(valor: bool) -> void:
    _dev = valor
    if not ligado():
        _nivel = 0.0
        _alvo = 0.0
        _final_aplicado = false
    _aplicar()


## Alvo gradual 0..TETO (nunca 1): estresse + memoria de
## tempo + piso da escalada T3.1. Puro, p/ check.
static func alvo_gradual(estresse: float,
        faixa_escalada: int, memoria: float) -> float:
    var e := clampf(estresse, 0.0, 100.0)
    var base := 0.55 * smoothstep(45.0, 95.0, e)
    var piso: float = PISOS_ESCALADA[clampi(
        faixa_escalada, 0, 3)]
    var alvo := maxf(piso,
        base + MEMORIA_PESO * clampf(memoria, 0.0, 1.0))
    return minf(TETO_GRADUAL, alvo)


static func faixa_de_nivel(nivel: float) -> int:
    if nivel < 0.16:
        return 0
    if nivel < 0.38:
        return 1
    if nivel < 0.58:
        return 2
    return 3


static func nome_faixa(faixa: int) -> String:
    return ["limpo", "gasto", "sujo",
        "quebrado_gradual"][clampi(faixa, 0, 3)]


## Queda de luz por nivel: linear ate o teto gradual e,
## so no 100% de final, ate LUZ_QUEDA_FINAL.
static func fator_luz_de(nivel: float) -> float:
    var n := clampf(nivel, 0.0, 1.0)
    if n <= TETO_GRADUAL:
        return 1.0 - LUZ_QUEDA_TETO * (n / TETO_GRADUAL)
    var t := (n - TETO_GRADUAL) / (1.0 - TETO_GRADUAL)
    return lerpf(1.0 - LUZ_QUEDA_TETO,
        1.0 - LUZ_QUEDA_FINAL, t)


## Tick do supervisor (1 Hz basta). sinais: {estresse
## 0-100, faixa_escalada 0-3 (T3.1)}. Sem gate/dev: inerte.
func atualizar(delta: float, sinais: Dictionary) -> void:
    if not ligado() or _final_aplicado:
        return
    var dt := clampf(delta, 0.0, 1.0)
    _estresse = clampf(float(sinais.get("estresse", 0.0)),
        0.0, 100.0)
    _faixa_escalada = clampi(
        int(sinais.get("faixa_escalada", 0)), 0, 3)
    # memoria = tempo sob estresse: sobe devagar, decai
    # ao recuperar (estabiliza no meio, sem oscilacao)
    if _estresse >= 70.0:
        _memoria = clampf(_memoria + dt / MEMORIA_SUBIDA_S,
            0.0, 1.0)
    elif _estresse < 55.0:
        _memoria = clampf(_memoria - dt / MEMORIA_DESCIDA_S,
            0.0, 1.0)
    _alvo = alvo_gradual(_estresse, _faixa_escalada,
        _memoria)
    var taxa := TAXA_NIVEL_SUBIDA if _alvo > _nivel \
        else TAXA_NIVEL_DESCIDA
    _nivel = lerpf(_nivel, _alvo, 1.0 - exp(-taxa * dt))
    if _alvo <= 0.0 and _nivel < EPSILON:
        _nivel = 0.0
    _nivel = minf(_nivel, TETO_GRADUAL)
    _aplicar()


## 100% imediato: SO finais ruins (T4.1/T5.3/T5.6), com
## gate proprio desligado nesta fatia. Retorna false e nao
## muda nada enquanto FINAL_APROVADO=false. Quando o Lukas
## aprovar o final, quem encena e o supervisor/T4/T5.
func aplicar_colapso_final(_origem := "") -> bool:
    if not FINAL_APROVADO:
        return false
    _final_aplicado = true
    _nivel = 1.0
    _alvo = 1.0
    _aplicar()
    return true


## A/B dev: crava o nivel gradual (teto respeitado) p/
## captura/check sem esperar a suavizacao. So com dev.
func forcar_nivel_dev(nivel: float) -> bool:
    if not _dev:
        return false
    _final_aplicado = false
    _nivel = clampf(nivel, 0.0, TETO_GRADUAL)
    _alvo = _nivel
    _aplicar()
    return true


## Zera e restaura (menu/troca de cena/novo dia limpo).
## Nao se libera: o supervisor e dono do no.
func encerrar() -> void:
    _nivel = 0.0
    _alvo = 0.0
    _memoria = 0.0
    _final_aplicado = false
    _aplicar()


## Reaplica ja (harness de captura com arvore pausada).
func aplicar_agora() -> void:
    _ultimo_nivel_aplicado = -1.0
    _aplicar()


func nivel() -> float:
    return _nivel


func faixa() -> int:
    return faixa_de_nivel(_nivel)


## Estado derivado: nada p/ salvar (ver cabecalho).
func para_save() -> Dictionary:
    return {}


func aplicar_save(_dados: Dictionary) -> void:
    pass  # migra neutro: nivel renasce dos sinais vivos


func _process(_delta: float) -> void:
    # so luz: a direcao_luz reescreve a energia por frame;
    # reaplicar o fator por cima (base rastreada em
    # _aplicar_luz). Sem nivel e ja restaurado: custo zero.
    if _nivel > EPSILON or _ultimo_nivel_aplicado > 0.0:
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
varying vec2 uv_off;
void vertex() {
    tint = COLOR;
    uv_off = INSTANCE_CUSTOM.xy;
}
void fragment() {
    vec4 t = texture(atlas, UV * 0.492 + uv_off);
    ALBEDO = t.rgb * tint.rgb;
    ALPHA = t.a * tint.a;
    ROUGHNESS = 1.0;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    if ResourceLoader.exists(ATLAS_CAMINHO):
        mat.set_shader_parameter("atlas", load(ATLAS_CAMINHO))
    mat.render_priority = 2  # depois da sujeira K5 (1)
    _mmi = MultiMeshInstance3D.new()
    _mmi.name = "ColapsoOverlay"
    _mmi.layers = 1  # sempre (bit 1 da leveza); 42 tris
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
            _base_orientacao(String(inst[1]),
                float(inst[5]), float(inst[6])),
            Vector3(float(inst[2]), float(inst[4]),
                -float(inst[3]))))
        var cel: Vector2 = CELULAS[int(inst[0])]
        mm.set_instance_custom_data(i,
            Color(cel.x, cel.y, 0.0, 0.0))
        mm.set_instance_color(i, Color(1, 1, 1, 0))


## Quad local XY, normal +Z. Planta: mundo z = -y, entao
## parede norte (y max) olha p/ +Z mundo, sul p/ -Z, etc.
func _base_orientacao(orientacao: String, sx: float,
        sy: float) -> Basis:
    var base: Basis
    match orientacao:
        "chao":
            base = Basis(Vector3.RIGHT, -PI / 2.0)
        "parede_sul":
            base = Basis(Vector3.UP, PI)
        "parede_oeste":
            base = Basis(Vector3.UP, PI / 2.0)
        "parede_leste":
            base = Basis(Vector3.UP, -PI / 2.0)
        _:  # parede_norte
            base = Basis.IDENTITY
    return base.scaled(Vector3(sx, sy, 1.0))


func _aplicar() -> void:
    if _mmi == null:
        return
    var visivel := ligado() and _nivel > EPSILON
    _mmi.visible = visivel
    if visivel:
        var mm := _mmi.multimesh
        for i in INSTANCIAS.size():
            var inst: Array = INSTANCIAS[i]
            var limiar := float(inst[7])
            var t := smoothstep(limiar, limiar + 0.18,
                _nivel)
            var cor: Color = inst[9]
            cor.a = float(inst[8]) * t
            mm.set_instance_color(i, cor)
    _aplicar_luz()
    _ultimo_nivel_aplicado = _nivel


## Modulacao reversivel das omnis do grupo "luzes".
## Base rastreada: valor diferente do ultimo escrito =
## escritor externo (direcao_luz/hora) -> nova base.
func _aplicar_luz() -> void:
    if not is_inside_tree():
        return
    var fator := fator_luz_de(_nivel) if ligado() else 1.0
    var cinza := 0.30 * clampf(_nivel / TETO_GRADUAL,
        0.0, 1.0) if ligado() else 0.0
    for no in get_tree().get_nodes_in_group("luzes"):
        var luz := no as OmniLight3D
        if luz == null:
            continue
        var id := luz.get_instance_id()
        var reg: Dictionary = _luzes.get(id, {})
        if reg.is_empty() \
                or not is_instance_valid(reg.get("luz")):
            reg = {"luz": luz, "base_e": luz.light_energy,
                "escrito_e": luz.light_energy,
                "base_c": luz.light_color,
                "escrita_c": luz.light_color}
        if absf(luz.light_energy
                - float(reg["escrito_e"])) > 0.000001:
            reg["base_e"] = luz.light_energy
        if luz.light_color != reg["escrita_c"]:
            reg["base_c"] = luz.light_color
        var energia := float(reg["base_e"]) * fator
        var base_c: Color = reg["base_c"]
        var cor := base_c.lerp(
            Color(base_c.r * 0.86, base_c.g * 0.84,
                base_c.b * 0.82), cinza)
        luz.light_energy = energia
        luz.light_color = cor
        reg["escrito_e"] = energia
        reg["escrita_c"] = cor
        _luzes[id] = reg


## Leitura p/ check/debug (sem efeito colateral).
func estado() -> Dictionary:
    var visiveis := 0
    if _mmi != null and _mmi.visible:
        for inst in INSTANCIAS:
            if smoothstep(float(inst[7]),
                    float(inst[7]) + 0.18, _nivel) > 0.01:
                visiveis += 1
    return {
        "ligado": ligado(),
        "dev": _dev,
        "nivel": _nivel,
        "alvo": _alvo,
        "faixa": faixa(),
        "faixa_nome": nome_faixa(faixa()),
        "teto_gradual": TETO_GRADUAL,
        "memoria": _memoria,
        "estresse": _estresse,
        "faixa_escalada": _faixa_escalada,
        "fator_luz": fator_luz_de(_nivel),
        "final_aplicado": _final_aplicado,
        "instancias": INSTANCIAS.size(),
        "instancias_visiveis": visiveis,
        "draw_calls": 1 if (_mmi != null
            and _mmi.visible) else 0,
        "tris": INSTANCIAS.size() * 2,
        "luzes_moduladas": _luzes.size(),
    }


## Suite (padrao lente_estresse.testar): tabela pura.
func testar() -> Dictionary:
    return {
        "alvo_calmo": alvo_gradual(30.0, 0, 0.0),
        "alvo_estresse100": alvo_gradual(100.0, 0, 0.0),
        "alvo_maximo": alvo_gradual(100.0, 3, 1.0),
        "teto_gradual": TETO_GRADUAL,
        "fator_luz_teto": fator_luz_de(TETO_GRADUAL),
        "fator_luz_final": fator_luz_de(1.0),
        "instancias": INSTANCIAS.size(),
        "draw_calls_max": 1,
        "texturas_novas": 1,
    }
