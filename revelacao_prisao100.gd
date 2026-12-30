extends Node3D
## Lista 4 T5.6 (Agente B) — revelacao: texturas da
## mae/crianca + prisao 100% do Final 2. IDEIA DEFINIDA
## do Lukas (2026-12-28); visual exato e A/B dele.
## Chamado pela cutscene T5.0 no corte da virada:
## aplicar_revelacao(mae, filho) em 11,0 s e
## aplicar_prisao_100(1.0) em 11,6 s (hooks() entrega os
## dois Callable prontos p/ o ctx). Sem explicacao
## verbal, sem gore, causa NAO canonizada: a cena mostra
## a realidade, nao explica o que aconteceu.
##
## O 100% e SO deste cenario e nao vaza p/ a rotina:
## os gates finais de T3.5/T3.6/T3.7/T3.8 sao const
## false e o dev deles trava no teto gradual 0,72 —
## este modulo NAO edita os deles (padrao T4.1). Ele
## dirige cada um ao teto dele e soma, por cima, a
## camada que passa de 0,72 ate o maximo:
##   1. casa: T3.5 em 0,72 + overlay proprio 1 draw com
##      o atlas T3.6 na faixa 4 "maximo" (a faixa que a
##      rotina nunca alcanca), posicoes reais reusadas
##      das INSTANCIAS do T4.1 ampliadas, alfa 1,0;
##   2. utensilios: T3.7 em 0,72 + instance uniform
##      "desgaste" das malhas registradas AQUI levado a
##      1,0 (o shader do T3.7 ja clampa 0..1; o estado
##      interno dele segue 0,72, honesto em estado());
##   3. pragas: intensidade MODERADA documentada —
##      PRAGAS_NIVEL 0,45 (faixa "presente" do T3.8 em
##      todos os comodos, cap 16/janela/fuga dele), NAO
##      a contagem final preparada [10,10,4]: realidade
##      sem enxame dominando a cena. A/B do Lukas:
##      0,35 / 0,45 / 0,60 (PRAGAS_AB);
##   4. luz: queda total 1 - 0,52 = -52% + dessaturacao
##      0,55 sobre a base original capturada, com
##      restauracao EXATA (padrao T4.1, prioridade 102);
##   5. mae/crianca: overlay com o atlas de revelacao
##      do T3.6 (celula mae/crianca, placeholder
##      tecido/pele existente — arte final e A/B do
##      Lukas) + expressao do atlas atual (mae
##      "exausta", crianca "sonolento" olhos fechados,
##      sem celula nova e sem gore), piscar desligado
##      durante a cena. Overlay anterior, expressao
##      anterior e piscar anterior sao capturados e
##      restaurados exatos.
##
## GATE de campanha LIGADO (conclusao Lista 4 2026-12-29; antes desligado) (padrao T2.5/T3.x/T4.x):
## sem CAMPANHA_APROVADO e sem definir_dev(true) (A/B
## dev, fora do save), aplicar_* RECUSA e nada muda.
## aplicar_prisao_100 so aceita intensidade exatamente
## 1,0: outro valor recusa (nao finge 100% parcial —
## faixa alta parcial e o T4.1, outro final).
##
## Sem peso residente fora da cena: overlay da casa e
## materiais/atlas (casa faixa 4 + revelacao) nascem
## no aplicar e sao liberados no restaurar (atlas
## carregado com CACHE_MODE_IGNORE p/ sair da VRAM
## junto; liberacao no fim do frame do restaurar).
## Inerte/restaurado = 0 draw proprio. Estado
## DERIVADO, sem save: para_save() = {}, aplicar_save
## restaura (nova tentativa nunca nasce a 100%).
##
## Reversivel / reset limpo: restaurar() (alias
## encerrar()) devolve personagens, luz exata e
## submodulos encerrados com o dev anterior deles.
## Idempotente; aplicar de novo depois funciona.
## Restaurar NAO volta ao gradual anterior (encerra os
## submodulos): quem voltar a rotina reaplica o
## gradual pelos sinais vivos (padrao T4.1). Durante a
## cena, um vigia a 2 Hz repoe nivel/uniforme se um
## tick gradual da logica sobrescrever — mas o
## supervisor deve pausar os ticks T3.5/T3.7/T3.8 na
## cutscene e restaurar o T4.1 antes (finais nao
## coexistem).
##
## Fiacao do supervisor (integracao, nao esta fatia):
##   const Revelacao := preload(
##       "res://revelacao_prisao100.gd")
##   _revelacao = Revelacao.criar(main)
##   _revelacao.configurar(_casa_colapso, null, _pragas)
##   # utensilios reais da cozinha (id/tipo do T3.7):
##   _revelacao.registrar_utensilio("prato_mae", no,
##       "prato")  # ... idem os demais
##   # no ctx do disparar() da T5.0, mesclar:
##   ctx.merge(_revelacao.hooks())
##   # ao sair p/ menu/nova tentativa (T5.5):
##   _revelacao.restaurar()
## Ligado em campanha: CAMPANHA_APROVADO=true aqui
## desde a conclusao Lista 4 (2026-12-29), idem os
## gates das outras cenas do Final 2.
##
## Custo declarado aplicado: overlay casa 1 draw /
## 38 quads / 76 tris + T3.5 1 draw + T3.8 ate 3 draws
## (cap 16) + T3.7 1 draw/malha registrada + 1 draw/
## malha de personagem (overlay). Textura nova: 0
## (atlas T3.6 ja existem, ~143 KB disco os dois).
## Luz nova: 0. Som: 0.

const CAMPANHA_APROVADO := true
const INTENSIDADE := 1.0          # prisao: so 1,0
const FAIXA_ATLAS := 4            # "maximo" T3.6
const TETO_ROTINA := 0.72         # teto gradual T3.x
const PRAGAS_NIVEL := 0.45        # moderado: presente
const PRAGAS_AB := [0.35, 0.45, 0.60]
const LUZ_QUEDA := 0.52           # -52% no 100%
const LUZ_DESSAT := 0.55
const ESCALA_OVERLAY := 1.15      # sobre as pos. T4.1
const FORCA_REVELACAO := {"mae": 0.55, "crianca": 0.48}
const EXPRESSAO_REVELACAO := {
    "mae": [&"exausta", &"triste"],
    "crianca": [&"sonolento", &"neutra"],
}
const ALTURA_REF := {"mae": 1.60, "crianca": 1.20}
const EPSILON := 0.004

const _Texturas := preload("res://destruicao_texturas.gd")
const _Colapso := preload("res://casa_colapso_gradual.gd")
const _Utensilios := preload(
    "res://utensilios_destruicao.gd")
const _Pragas := preload("res://pragas_casa.gd")
const _Final1 := preload("res://casa_destruida_final1.gd")

var _dev := false
var _prisao_aplicada := false
var _revelacao_aplicada := false
var _mmi: MultiMeshInstance3D        # overlay casa faixa 4
var _mat_casa: ShaderMaterial
var _mat_personagem: ShaderMaterial  # atlas revelacao
var _colapso: Node
var _utensilios: Node
var _pragas: Node
var _proprios := {}   # nome -> true se criado aqui
var _dev_antes := {}  # nome -> dev anterior do submodulo
var _luzes_base := {} # id -> {luz, energia, cor}
var _utensilios_reg := {}  # id -> {no, tipo, malhas}
var _personagens := {}     # papel -> registro aplicado
var _vigia_acum := 0.0


static func criar(pai: Node) -> Node:
    var no = load(
        "res://revelacao_prisao100.gd").new()
    no.name = "RevelacaoPrisao100"
    pai.add_child(no)
    return no


func _ready() -> void:
    # final roda com a arvore pausada pela leitura:
    # relogio da cena nao congela (inativo = sem _process,
    # pausa normal da rotina nao e afetada)
    process_mode = Node.PROCESS_MODE_ALWAYS
    # depois do T3.5 (100) e do T4.1 (101): luz por ultimo
    process_priority = 102
    set_process(false)  # inerte: custo zero fora da cena


func ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


## A/B dev fora do save (padrao T3.x). Desligar
## restaura tudo na hora.
func definir_dev(valor: bool) -> void:
    _dev = valor
    if not ligado() and aplicado():
        restaurar()


## Reusa instancias ja fiadas pelo supervisor (null =
## cria a propria no aplicar). Utensilios registrados
## aqui sao re-registrados na instancia configurada.
func configurar(colapso: Node, utensilios: Node,
        pragas: Node) -> void:
    if aplicado():
        restaurar()
    _colapso = colapso
    _utensilios = utensilios
    _pragas = pragas
    _proprios = {}
    if _utensilios != null:
        for id in _utensilios_reg:
            var reg: Dictionary = _utensilios_reg[id]
            _utensilios.registrar(id, reg["no"],
                String(reg["tipo"]))


func colapso() -> Node:
    return _colapso


func utensilios() -> Node:
    return _utensilios


func pragas() -> Node:
    return _pragas


## Hooks prontos p/ o ctx da cutscene T5.0 (assinaturas
## exatas dela: revelacao (mae, filho) -> bool em
## 11,0 s; prisao (intensidade) -> bool em 11,6 s).
func hooks() -> Dictionary:
    return {
        "ao_aplicar_revelacao": Callable(self,
            "aplicar_revelacao"),
        "ao_aplicar_prisao_100": Callable(self,
            "aplicar_prisao_100"),
    }


## Registra utensilio real (no da cozinha) no T3.7 e
## guarda as malhas p/ o uniforme 1,0 da prisao. Item
## registrado direto no T3.7 (sem passar aqui) para no
## teto 0,72 dele — o 100% visual exige este registro.
func registrar_utensilio(id: String, no: Node3D,
        tipo: String) -> bool:
    if no == null:
        return false
    _garantir_utensilios()
    if not _utensilios.registrar(id, no, tipo):
        return false
    var malhas: Array = []
    var pilha: Array = [no]
    while not pilha.is_empty():
        var parte: Node = pilha.pop_back()
        var nome := String(parte.name)
        if nome.begins_with("Conteudo") or nome == "Vapor":
            continue  # comida nao trinca (padrao T3.7)
        if parte is MeshInstance3D:
            malhas.append(parte)
        pilha.append_array(parte.get_children())
    _utensilios_reg[id] = {"no": no, "tipo": tipo,
        "malhas": malhas}
    if _prisao_aplicada:
        _aplicar_uniforme_utensilios()
    return true


## Fator TOTAL de luz da prisao sobre a base original.
static func fator_luz_total() -> float:
    return 1.0 - LUZ_QUEDA


## Cue 11,0 s da T5.0: textura/expressao de revelacao
## na mae e na crianca, no corte da virada. Filho pode
## ser o no da revelacao da T5.3 (troca de pose e
## dela); aqui so textura/expressao, reversivel.
func aplicar_revelacao(mae: Node, filho: Node) -> bool:
    if not ligado():
        return false
    var ok := true
    if mae != null:
        ok = _aplicar_personagem("mae", mae) and ok
    if filho != null:
        ok = _aplicar_personagem("crianca", filho) and ok
    _revelacao_aplicada = not _personagens.is_empty()
    set_process(aplicado())
    return ok and _revelacao_aplicada


## Cue 11,6 s da T5.0: casa/utensilios no maximo
## (100%), pragas moderadas, luz da realidade. So
## intensidade exatamente 1,0; sem gate/dev recusa.
func aplicar_prisao_100(intensidade := INTENSIDADE) \
        -> bool:
    if not ligado():
        return false
    if absf(intensidade - INTENSIDADE) > EPSILON:
        return false
    if _prisao_aplicada:
        _repor_niveis()
        return true
    _comecar_prisao()
    _repor_niveis()
    _criar_overlay_casa()
    _aplicar_luz()
    set_process(true)
    return true


## Conveniencia A/B/check: revelacao + prisao juntas.
func aplicar(mae: Node = null, filho: Node = null) \
        -> bool:
    if not ligado():
        return false
    var ok := true
    if mae != null or filho != null:
        ok = aplicar_revelacao(mae, filho) and ok
    ok = aplicar_prisao_100(INTENSIDADE) and ok
    return ok


func aplicado() -> bool:
    return _prisao_aplicada or _revelacao_aplicada


func prisao_aplicada() -> bool:
    return _prisao_aplicada


func revelacao_aplicada() -> bool:
    return _revelacao_aplicada


## Reset limpo (menu/nova tentativa/fim da cutscene):
## personagens exatos, overlay/atlas liberados, luz
## exata, submodulos encerrados e dev anterior deles
## restaurado. Idempotente.
func restaurar() -> void:
    for papel in _personagens.keys():
        _restaurar_personagem(papel)
    _personagens = {}
    _revelacao_aplicada = false
    _mat_personagem = null  # atlas revelacao sai junto
    if _prisao_aplicada:
        _prisao_aplicada = false
        if _mmi != null:
            _mmi.queue_free()  # libera no fim do frame
            _mmi = null
        _mat_casa = null
        _restaurar_luz()
        for nome in ["colapso", "utensilios", "pragas"]:
            var sub: Node = _sub(nome)
            if sub == null:
                continue
            sub.encerrar()
            sub.definir_dev(bool(
                _dev_antes.get(nome, false)))
        _dev_antes = {}
        # uniforme volta a zero nas malhas registradas
        for id in _utensilios_reg:
            for mi in _utensilios_reg[id]["malhas"]:
                if is_instance_valid(mi):
                    (mi as MeshInstance3D) \
                        .set_instance_shader_parameter(
                            "desgaste", 0.0)
    set_process(false)


func encerrar() -> void:
    restaurar()


## Reaplica ja (harness de captura, arvore pausada).
## O uniforme 1,0 dos utensilios vai POR ULTIMO: o
## aplicar_agora do T3.7 reaplica o desgaste interno
## dele (0,72) e sobrescreveria o maximo da prisao.
func aplicar_agora() -> void:
    if _prisao_aplicada:
        _repor_niveis()
        for nome in ["colapso", "utensilios", "pragas"]:
            var sub: Node = _sub(nome)
            if sub != null and sub.has_method(
                    "aplicar_agora"):
                sub.aplicar_agora()
        _aplicar_uniforme_utensilios()
        _aplicar_luz()


## Estado derivado: nada p/ salvar (ver cabecalho).
func para_save() -> Dictionary:
    return {}


func aplicar_save(_dados: Dictionary) -> void:
    restaurar()  # nova tentativa nunca nasce a 100%


func _sub(nome: String) -> Node:
    match nome:
        "colapso":
            return _colapso
        "utensilios":
            return _utensilios
        _:
            return _pragas


func _garantir_utensilios() -> void:
    if _utensilios == null:
        _utensilios = _Utensilios.criar(self)
        _proprios["utensilios"] = true


## Primeira aplicacao da prisao: garante submodulos,
## registra o dev anterior, encerra o T3.5 p/ capturar
## a luz-base original e liga o dev deles p/ forcar o
## teto (padrao T4.1; base congelada durante a cena).
func _comecar_prisao() -> void:
    if _colapso == null:
        _colapso = _Colapso.criar(self)
        _proprios["colapso"] = true
    _garantir_utensilios()
    if _pragas == null:
        _pragas = _Pragas.criar(self)
        _proprios["pragas"] = true
    for nome in ["colapso", "utensilios", "pragas"]:
        _dev_antes[nome] = bool(
            _sub(nome).estado().get("dev", false))
    _colapso.encerrar()  # devolve a luz exata: base
    _capturar_luz()
    for nome in ["colapso", "utensilios", "pragas"]:
        _sub(nome).definir_dev(true)
    _prisao_aplicada = true


## Niveis da prisao nos submodulos + uniforme 1,0.
## Chamado no aplicar e pelo vigia se um tick gradual
## sobrescrever durante a cena.
func _repor_niveis() -> void:
    if _colapso != null:
        _colapso.forcar_nivel_dev(TETO_ROTINA)
    if _utensilios != null:
        _utensilios.forcar_nivel_dev(TETO_ROTINA)
    if _pragas != null:
        _pragas.forcar_nivel_dev(PRAGAS_NIVEL)
    _aplicar_uniforme_utensilios()


func _aplicar_uniforme_utensilios() -> void:
    for id in _utensilios_reg:
        for mi in _utensilios_reg[id]["malhas"]:
            if mi != null and is_instance_valid(mi):
                (mi as MeshInstance3D) \
                    .set_instance_shader_parameter(
                        "desgaste", INTENSIDADE)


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
    if not _prisao_aplicada:
        return
    for id in _luzes_base:
        var reg: Dictionary = _luzes_base[id]
        var luz := reg.get("luz") as OmniLight3D
        if luz == null or not is_instance_valid(luz):
            continue
        var base_c: Color = reg["cor"]
        var cinza := (base_c.r + base_c.g + base_c.b) / 3.0
        luz.light_energy = float(reg["energia"]) \
            * fator_luz_total()
        luz.light_color = base_c.lerp(
            Color(cinza, cinza, cinza), LUZ_DESSAT)


func _restaurar_luz() -> void:
    for id in _luzes_base:
        var reg: Dictionary = _luzes_base[id]
        var luz := reg.get("luz") as OmniLight3D
        if luz == null or not is_instance_valid(luz):
            continue
        luz.light_energy = float(reg["energia"])
        luz.light_color = reg["cor"]
    _luzes_base = {}


func _process(delta: float) -> void:
    if not aplicado():
        set_process(false)
        return
    if _prisao_aplicada:
        _aplicar_luz()  # direcao_luz reescreve por frame
        _vigia_acum += delta
        if _vigia_acum >= 0.5:
            _vigia_acum = 0.0
            # tick gradual sobrescreveu? repoe a prisao
            if _colapso != null and absf(
                    _colapso.nivel() - TETO_ROTINA) \
                    > 0.01:
                _repor_niveis()
            elif _pragas != null and absf(
                    _pragas.presenca("cozinha")
                    - PRAGAS_NIVEL) > 0.01:
                _repor_niveis()
            elif not _utensilios_reg.is_empty() \
                    and _uniforme_utensilios() \
                    < INTENSIDADE - 0.01:
                # tick do T3.7 reaplicou 0,72 no uniforme
                _aplicar_uniforme_utensilios()


## Overlay da casa faixa 4: posicoes reais das
## INSTANCIAS do T4.1 (mesma planta), faixa trocada p/
## "maximo", escala/alfa no teto. Nasce aqui e morre
## no restaurar — nada residente fora da cena.
func _criar_overlay_casa() -> void:
    if _mmi != null:
        return
    var instancias: Array = _Final1.INSTANCIAS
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
    vec2 borda = smoothstep(vec2(0.0), vec2(0.16), UV)
        * smoothstep(vec2(1.0), vec2(0.84), UV);
    ALBEDO = t.rgb * tint.rgb * 0.78;
    ALPHA = pow(t.a, 1.6) * tint.a * borda.x * borda.y;
    ROUGHNESS = 1.0;
}
"""
    _mat_casa = ShaderMaterial.new()
    _mat_casa.shader = shader
    if ResourceLoader.exists(_Texturas.ATLAS_CASA):
        _mat_casa.set_shader_parameter("atlas",
            ResourceLoader.load(_Texturas.ATLAS_CASA,
                "Texture2D",
                ResourceLoader.CACHE_MODE_IGNORE))
    _mat_casa.render_priority = 4  # depois T3.5/T4.1
    _mmi = MultiMeshInstance3D.new()
    _mmi.name = "Prisao100Overlay"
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
    mm.instance_count = instancias.size()
    _mmi.multimesh = mm
    _mmi.material_override = _mat_casa
    add_child(_mmi)
    for i in instancias.size():
        var inst: Array = instancias[i]
        var altura := float(inst[5])
        if String(inst[2]) == "chao":
            altura += 0.005  # acima do overlay T3.5/T4.1
        mm.set_instance_transform(i, Transform3D(
            _base_orientacao(String(inst[2]),
                float(inst[6]) * ESCALA_OVERLAY,
                float(inst[7]) * ESCALA_OVERLAY,
                float(inst[11])),
            Vector3(float(inst[3]), altura,
                -float(inst[4]))))
        var celula: Rect2 = _Texturas.celula_uv(
            String(inst[0]), FAIXA_ATLAS)
        mm.set_instance_custom_data(i, Color(
            celula.position.x, celula.position.y,
            celula.size.x, celula.size.y))
        var cor: Color = inst[10]
        cor = Color(cor.r * 0.82, cor.g * 0.82,
            cor.b * 0.82, 1.0)  # alfa maximo: 100%
        mm.set_instance_color(i, cor)


## Quad local XY, normal +Z (convencao T3.5/T4.1).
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


## Material do overlay de personagem (atlas revelacao
## T3.6, celula por instance uniform). Nasce no
## aplicar_revelacao, morre no restaurar.
func _material_personagem() -> ShaderMaterial:
    if _mat_personagem != null:
        return _mat_personagem
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never,
    cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
instance uniform vec4 celula_rev = vec4(0.0, 0.0, 0.5, 1.0);
instance uniform float forca_rev = 0.4;
instance uniform float altura_rev = 1.6;
varying vec3 local;
void vertex() {
    local = VERTEX;
    VERTEX += NORMAL * 0.002;
}
void fragment() {
    // placeholder tecido/pele do T3.6 esticado pela
    // altura do corpo: veu de desgaste sobre tecido e
    // pele, sem gore e sem trocar o modelo
    float u = fract((local.x + local.z) * 1.4 + 0.5);
    float v = clamp(1.05 - local.y / altura_rev,
        0.03, 0.97);
    vec4 t = texture(atlas, celula_rev.xy
        + vec2(u, v) * celula_rev.zw);
    ALBEDO = t.rgb * 0.58;
    ALPHA = t.a * forca_rev;
    ROUGHNESS = 1.0;
}
"""
    _mat_personagem = ShaderMaterial.new()
    _mat_personagem.shader = shader
    if ResourceLoader.exists(_Texturas.ATLAS_REVELACAO):
        _mat_personagem.set_shader_parameter("atlas",
            ResourceLoader.load(
                _Texturas.ATLAS_REVELACAO, "Texture2D",
                ResourceLoader.CACHE_MODE_IGNORE))
    _mat_personagem.render_priority = 4
    return _mat_personagem


func _aplicar_personagem(papel: String, no: Node) \
        -> bool:
    if _personagens.has(papel):
        if _personagens[papel]["no"] == no:
            return true  # idempotente, nao recaptura
        _restaurar_personagem(papel)  # troca de no T5.3
    var modelo: Node = no.get_node_or_null("Modelo")
    if modelo == null:
        modelo = no
    var mat := _material_personagem()
    var celula: Rect2 = _Texturas.revelacao_uv(papel)
    var malhas: Array = []
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var parte: Node = pilha.pop_back()
        if parte is MeshInstance3D:
            var mi := parte as MeshInstance3D
            malhas.append({"mi": mi,
                "overlay_anterior": mi.material_overlay})
            mi.material_overlay = mat
            mi.set_instance_shader_parameter(
                "celula_rev", Vector4(celula.position.x,
                    celula.position.y, celula.size.x,
                    celula.size.y))
            mi.set_instance_shader_parameter("forca_rev",
                float(FORCA_REVELACAO[papel]))
            mi.set_instance_shader_parameter("altura_rev",
                float(ALTURA_REF[papel]))
        pilha.append_array(parte.get_children())
    # expressao do atlas existente + piscar desligado
    var expressao_antes := ""
    var expressao_aplicada := ""
    var piscar_antes := true
    var no_expressao: Node = no.get_node_or_null(
        "Expressao")
    if no.has_method("expressao_atual"):
        expressao_antes = String(no.expressao_atual())
    if no_expressao != null and "piscar_ativo" \
            in no_expressao:
        piscar_antes = bool(no_expressao.piscar_ativo)
    if no.has_method("set_expressao"):
        for nome in EXPRESSAO_REVELACAO[papel]:
            if bool(no.set_expressao(nome)):
                expressao_aplicada = String(nome)
                break
    if no_expressao != null and no_expressao.has_method(
            "definir_piscar_ativo"):
        no_expressao.definir_piscar_ativo(false)
    _personagens[papel] = {
        "no": no, "malhas": malhas,
        "expressao_antes": expressao_antes,
        "expressao_aplicada": expressao_aplicada,
        "piscar_antes": piscar_antes,
    }
    return not malhas.is_empty()


func _restaurar_personagem(papel: String) -> void:
    if not _personagens.has(papel):
        return
    var reg: Dictionary = _personagens[papel]
    for registro in reg["malhas"]:
        var mi := registro["mi"] as MeshInstance3D
        if mi != null and is_instance_valid(mi):
            mi.material_overlay = \
                registro["overlay_anterior"]
    var no: Node = reg["no"]
    if no != null and is_instance_valid(no):
        var antes := String(reg["expressao_antes"])
        if antes != "" and no.has_method(
                "set_expressao"):
            no.set_expressao(StringName(antes))
        var no_expressao: Node = no.get_node_or_null(
            "Expressao")
        if no_expressao != null and no_expressao \
                .has_method("definir_piscar_ativo"):
            no_expressao.definir_piscar_ativo(
                bool(reg["piscar_antes"]))
    _personagens.erase(papel)



## Maior uniforme "desgaste" nas malhas registradas
## (1,0 aplicado; 0 restaurado).
func _uniforme_utensilios() -> float:
    var uniforme := 0.0
    for id in _utensilios_reg:
        for mi in _utensilios_reg[id]["malhas"]:
            if mi != null and is_instance_valid(mi):
                var valor = (mi as MeshInstance3D) \
                    .get_instance_shader_parameter(
                        "desgaste")
                if valor != null:
                    uniforme = maxf(uniforme,
                        float(valor))
    return uniforme

## Leitura p/ check/debug (sem efeito colateral).
## Niveis internos dos submodulos sao os deles (teto
## 0,72); o 100% mora no overlay faixa 4, no uniforme
## dos utensilios e na intensidade — tudo aqui.
func estado() -> Dictionary:
    var draws := 1 if (_mmi != null
        and _mmi.visible) else 0
    var tris := _Final1.INSTANCIAS.size() * 2 \
        if draws > 0 else 0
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
    var personagens := {}
    var malhas_personagem := 0
    for papel in _personagens:
        var reg: Dictionary = _personagens[papel]
        malhas_personagem += (reg["malhas"] as Array).size()
        personagens[papel] = {
            "malhas": (reg["malhas"] as Array).size(),
            "expressao_antes": reg["expressao_antes"],
            "expressao_aplicada":
                reg["expressao_aplicada"],
        }
    draws += malhas_personagem
    var uniforme := _uniforme_utensilios()
    return {
        "ligado": ligado(),
        "dev": _dev,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "aplicado": aplicado(),
        "prisao_aplicada": _prisao_aplicada,
        "revelacao_aplicada": _revelacao_aplicada,
        "intensidade": INTENSIDADE if _prisao_aplicada \
            else 0.0,
        "faixa_atlas": FAIXA_ATLAS if _prisao_aplicada \
            else 0,
        "instancias_overlay": _Final1.INSTANCIAS.size() \
            if _mmi != null else 0,
        "pragas_nivel": PRAGAS_NIVEL if _prisao_aplicada \
            else 0.0,
        "utensilios_uniforme": uniforme,
        "utensilios_registrados": _utensilios_reg.size(),
        "personagens": personagens,
        "residente": _mmi != null \
            or _mat_personagem != null,
        "draw_calls": draws,
        "tris": tris,
        "luzes_moduladas": _luzes_base.size(),
        "fator_luz_total": fator_luz_total(),
        "texturas_novas": 0,
        "luzes_novas": 0,
        "tem_som": false,
        "save_chaves": para_save().size(),
        "submodulos": sub,
    }


## Suite (padrao T3.x testar): tabela pura.
func testar() -> Dictionary:
    return {
        "intensidade": INTENSIDADE,
        "faixa_atlas": FAIXA_ATLAS,
        "teto_rotina": TETO_ROTINA,
        "pragas_nivel": PRAGAS_NIVEL,
        "fator_luz_total": fator_luz_total(),
        "instancias_overlay": _Final1.INSTANCIAS.size(),
        "texturas_novas": 0,
    }
