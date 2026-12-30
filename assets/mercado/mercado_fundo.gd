extends Node3D
## Sequencia 28 / Agente A (MERCADO) — fundo externo pintado +
## interior com cara de mercado, A/B reversivel.
##
## Receita do backdrop do condominio aprovada (plano curvo
## pintado + tinta por horario, zero textura por hora) aplicada
## a rua do Mercadao 2 Irmaos, e o vocabulario da pesquisa
## (gondola cheia COM preco le mercado; produto solto nao):
## - EXTERIOR: anel curvo pintado (casinhas, poste, arvore,
##   calcada) ao redor do mercado + chao e faixa de pedestres.
##   Tinta manha/tarde/noite/chuva por uniform (shader), janela
##   acende a noite pelo alpha da pintura. Taxi continua 3D.
## - INTERIOR: frentes de gondola pintadas com etiquetas de
##   preco, pontas de gondola com cartaz, paredes laterais e
##   chiller de bebidas pintados (vidro na frente, mesmo plano
##   de vidro aprovado na fachada), faixa de setores no fundo,
##   cartazes de oferta pendurados, hortifruti colorido na
##   entrada e impulso pintado na frente do caixa (ao lado da
##   saida, como ja era). Um atlas so (mercado-fundo-atlas.png,
##   gerado por gerar_mercado_fundo.py.txt).
## - Produto de fundo sai do 3D: com o fundo ligado, o no
##   Mercado_Produtos do GLB (2.688 tris, 78% do interior)
##   some e a pintura assume; alvo de mira, rotulo de preco,
##   caixa, NPCs e colisao nao mudam. So produto que a mao
##   pega viraria 3D leve (hoje nenhum na prateleira).
##
## A/B: ligado por padrao (B); F11 alterna na sessao e
## `--mercado-fundo-off` nasce no A (antes). Desligar devolve
## o mercado de hoje intacto (produtos 3D voltam, planos somem).
## Colisao nova: so a mesa do hortifruti (encostada na parede
## da entrada, fora da rota porta/gondola/caixa/taxi).
## Nao espalha pra outras areas do jogo.

const ATLAS := "res://assets/mercado/mercado-fundo-atlas.png"
## Lista 6 C1: centro comercial (so fachadas) dos dois lados
## do mercado; modulo proprio em centro_comercial.gd, ligado
## aqui p/ nao tocar pedidos_filhas/main. --centro-comercial-off
## desliga (A) e o anel da rua volta ao raio original.
const CentroComercial := preload(
    "res://assets/mercado/centro_comercial.gd")
## Regioes do atlas (px, 1024x1024) — mesmos numeros do gerador.
const REGIOES := {
    "rua": Rect2(0, 0, 1024, 300),
    "gondola": Rect2(0, 300, 512, 256),
    "parede": Rect2(512, 300, 512, 256),
    "hortifruti": Rect2(0, 556, 400, 240),
    "chiller": Rect2(400, 556, 400, 240),
    "cartaz": Rect2(800, 556, 224, 240),
    "impulso": Rect2(0, 796, 400, 180),
    "faixa": Rect2(400, 796, 624, 180),
}

var _main
var _produtos: Node3D
var _ativo := true
var _construido := false
var _mat_rua: ShaderMaterial
var _centro  # centro_comercial.gd (Lista 6 C1)


## Chamado por pedidos_filhas._construir_mercado apos o interior
## entrar em cena. Constroi ja (padrao ligado); com a flag off
## nao constroi nada ate o primeiro F11 (VRAM do A intacta).
func setup(main, interior: Node3D) -> void:
    _main = main
    _produtos = interior.get_node_or_null(
        "Mercado_Produtos") as Node3D
    if OS.get_cmdline_user_args().has("--mercado-fundo-off"):
        _ativo = false
        visible = false
        print("MERCADO_FUNDO desligado (A) ", JSON.stringify(
            stats()))
        return
    definir_ativo(true)


func ativo() -> bool:
    return _ativo


func definir_ativo(ligar: bool) -> void:
    if ligar and not _construido:
        _construir()
    _ativo = ligar
    visible = ligar
    if _produtos and is_instance_valid(_produtos):
        _produtos.visible = not ligar
    print("MERCADO_FUNDO ", "ligado (B)" if ligar
        else "desligado (A)", " ", JSON.stringify(stats()))


func alternar() -> void:
    definir_ativo(not _ativo)


func _unhandled_input(evento: InputEvent) -> void:
    if evento is InputEventKey and evento.pressed \
            and not evento.echo \
            and (evento as InputEventKey).keycode == KEY_F11 \
            and preload("res://modo_dev.gd").explicito():
        alternar()
        get_viewport().set_input_as_handled()


## Tris/draws dos planos novos (0 antes de construir).
func stats() -> Dictionary:
    var tris := 0
    var draws := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no == _centro:
            continue  # centro tem stats proprios (Lista 6)
        pilha.append_array(no.get_children())
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh == null:
                continue
            draws += mi.mesh.get_surface_count()
            for s in mi.mesh.get_surface_count():
                var arrays: Array = mi.mesh.surface_get_arrays(s)
                var indices = arrays[Mesh.ARRAY_INDEX]
                var verts = arrays[Mesh.ARRAY_VERTEX]
                tris += (indices.size() if indices != null
                    else verts.size()) / 3
    return {"tris": tris, "draws": draws, "ativo": _ativo,
        "produtos_3d_visiveis": _produtos != null
            and _produtos.visible}


func testar() -> Dictionary:
    var antes := _ativo
    definir_ativo(true)
    var ligado_ok := _ativo and visible and _produtos != null \
        and not _produtos.visible
    var s := stats()
    definir_ativo(false)
    var desligado_ok := not _ativo and not visible \
        and _produtos != null and _produtos.visible
    definir_ativo(antes)
    return {
        "liga": ligado_ok, "desliga": desligado_ok,
        "tris": int(s["tris"]), "draws": int(s["draws"]),
        "centro": _centro.testar() if _centro else {},
    }


## Tinta por horario: mesma formula do backdrop do condominio
## (manha fria, tarde quente, noite azulada + janela acesa,
## chuva escurece/dessatura). So uniform, zero PNG por hora.
func aplicar_hora(hora: float, _quadro: Array) -> void:
    if _mat_rua == null:
        return
    var noite := 0.0
    if hora < 5.5 or hora >= 19.6:
        noite = 1.0
    elif hora < 7.0:
        noite = 1.0 - (hora - 5.5) / 1.5
    elif hora > 17.8:
        noite = (hora - 17.8) / 1.8
    noite = clampf(noite, 0.0, 1.0)
    var tarde := 0.0
    if hora > 16.4 and hora < 19.6:
        tarde = clampf((hora - 16.4) / 1.1, 0.0, 1.0) \
            * clampf((19.6 - hora) / 0.9, 0.0, 1.0)
    var manha := 0.0
    if hora > 5.5 and hora < 9.5:
        manha = clampf((hora - 5.5) / 1.5, 0.0, 1.0) \
            * clampf((9.5 - hora) / 1.5, 0.0, 1.0)
    var chuva := 0.0
    var logica = _main.get("_logica") if _main else null
    var onda2 = logica.get("_onda2") if logica else null
    if onda2 and onda2.has_method("intensidade"):
        chuva = float(onda2.intensidade())
    var tinta := Color(1, 1, 1)
    tinta = tinta.lerp(Color(0.92, 0.96, 1.05), manha * 0.7)
    tinta = tinta.lerp(Color(0.95, 0.74, 0.60), tarde * 0.8)
    tinta = tinta.lerp(Color(0.30, 0.37, 0.57), noite)
    if chuva > 0.0:
        var cinza := (tinta.r + tinta.g + tinta.b) / 3.0
        var alvo := Color(cinza, cinza, cinza) \
            .lerp(Color(0.50, 0.55, 0.66), 0.55) \
            * lerpf(0.80, 0.55, chuva)
        tinta = tinta.lerp(alvo, clampf(chuva, 0.0, 1.0))
    _mat_rua.set_shader_parameter("tinta",
        Vector3(tinta.r, tinta.g, tinta.b))
    _mat_rua.set_shader_parameter("noite", noite)
    if _centro and _centro.has_method("aplicar_tinta"):
        _centro.aplicar_tinta(tinta, noite)


# ---------- construcao ----------

class Malha:
    var verts := PackedVector3Array()
    var uvs := PackedVector2Array()
    var cores := PackedColorArray()
    var indices := PackedInt32Array()

    ## Quad p1(baixo-esq) p2(baixo-dir) p3(cima-dir) p4(cima-esq)
    ## visto de frente; uv = retangulo normalizado do atlas.
    func quad(p1: Vector3, p2: Vector3, p3: Vector3,
            p4: Vector3, uv: Rect2,
            cor := Color(1, 1, 1)) -> void:
        var base := verts.size()
        verts.append_array([p1, p2, p3, p4])
        uvs.append_array([
            Vector2(uv.position.x, uv.position.y + uv.size.y),
            Vector2(uv.position.x + uv.size.x,
                uv.position.y + uv.size.y),
            Vector2(uv.position.x + uv.size.x, uv.position.y),
            Vector2(uv.position.x, uv.position.y)])
        for i in 4:
            cores.append(cor)
        indices.append_array([base, base + 1, base + 2,
            base, base + 2, base + 3])

    func caixa(centro: Vector3, tam: Vector3, cor: Color) -> void:
        var a := centro - tam / 2.0
        var b := centro + tam / 2.0
        var uv := Rect2(0.001, 0.995, 0.002, 0.002)
        quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z),
            Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), uv,
            cor)
        quad(Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z),
            Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), uv,
            cor)
        quad(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z),
            Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), uv,
            cor)
        quad(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z),
            Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), uv,
            cor)
        quad(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z),
            Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), uv,
            cor)

    func mesh() -> ArrayMesh:
        var normais := PackedVector3Array()
        normais.resize(verts.size())
        for t in range(0, indices.size(), 3):
            var i0 := indices[t]
            var i1 := indices[t + 1]
            var i2 := indices[t + 2]
            var n := (verts[i1] - verts[i0]).cross(
                verts[i2] - verts[i0]).normalized()
            normais[i0] = n
            normais[i1] = n
            normais[i2] = n
        var arrays := []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = verts
        arrays[Mesh.ARRAY_NORMAL] = normais
        arrays[Mesh.ARRAY_TEX_UV] = uvs
        arrays[Mesh.ARRAY_COLOR] = cores
        arrays[Mesh.ARRAY_INDEX] = indices
        var m := ArrayMesh.new()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
            arrays)
        return m


func _uv(nome: String) -> Rect2:
    var r: Rect2 = REGIOES[nome]
    # margem de meio texel contra sangria entre regioes
    return Rect2((r.position.x + 1.0) / 1024.0,
        (r.position.y + 1.0) / 1024.0,
        (r.size.x - 2.0) / 1024.0, (r.size.y - 2.0) / 1024.0)


func _adicionar(m: Malha, material: Material,
        nome: String) -> void:
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = m.mesh()
    mi.material_override = material
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = 1
    add_child(mi)


func _construir() -> void:
    _construido = true
    # CACHE_MODE_IGNORE: atlas libera a VRAM ao voltar do
    # mercado, igual aos GLBs (pedidos_filhas._obter_recurso)
    var tex: Texture2D = ResourceLoader.load(ATLAS,
        "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
    if tex == null:
        push_error("MERCADO_FUNDO atlas nao carregou")
        return
    _construir_rua(tex)
    _construir_interior(tex)
    _construir_solidos_e_vidro()
    _centro = CentroComercial.new()
    _centro.name = "CentroComercial"
    add_child(_centro)
    _centro.setup()
    var direcao = _main.get("_direcao_luz") if _main else null
    if direcao and direcao.has_method("registrar_ouvinte_hora"):
        direcao.registrar_ouvinte_hora(aplicar_hora)
        aplicar_hora(float(direcao.hora_atual()), [])


## Anel curvo da rua: casinhas/poste/arvore/calcada pintados,
## ceu transparente (o do motor), janela acende a noite.
func _construir_rua(tex: Texture2D) -> void:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D albedo_tex : source_color,
    filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float noite : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec4 tex = texture(albedo_tex, UV);
    // janela acesa = alpha 191 (0.75); ceu alpha 0 NAO acende
    // (a formula antiga (1-a)*4 acendia o ceu de creme a noite)
    float janela = step(0.60, tex.a) * step(tex.a, 0.90);
    float acesa = janela * noite;
    ALBEDO = mix(tex.rgb * tinta, vec3(1.0, 0.82, 0.48) * 1.6,
        acesa);
    ALPHA = max(tex.a, acesa * 0.75);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""
    _mat_rua = ShaderMaterial.new()
    _mat_rua.shader = shader
    _mat_rua.resource_name = "MercadoFundo_Rua"
    _mat_rua.set_shader_parameter("albedo_tex", tex)
    var m := Malha.new()
    var centro := Vector3(0, 0, -2.0)
    # Lista 6 C1: com o centro comercial ligado o anel vira
    # elipse (raio x 38) p/ nao cruzar na frente das fachadas
    # novas (|x| ate ~31); desligado, raio 18 original (A/B).
    var centro_ligado := not OS.get_cmdline_user_args() \
        .has("--centro-comercial-off")
    var raio_x := 38.0 if centro_ligado else 18.0
    var raio_z := 18.0
    var altura := 8.0
    var segmentos := 64 if centro_ligado else 48
    var repete := 8.0 if centro_ligado else 4.0
    var uv_rua := _uv("rua")
    for i in segmentos:
        var a0 := TAU * float(i) / segmentos
        var a1 := TAU * float(i + 1) / segmentos
        # pintura repete ao redor do anel (casinha ~5 m)
        var u0 := fmod(float(i) / (segmentos / repete), 1.0)
        var u1 := u0 + repete / segmentos
        var p0 := centro + Vector3(sin(a0) * raio_x, 0,
            cos(a0) * raio_z)
        var p1 := centro + Vector3(sin(a1) * raio_x, 0,
            cos(a1) * raio_z)
        var uv := Rect2(uv_rua.position.x + u0 * uv_rua.size.x,
            uv_rua.position.y, (u1 - u0) * uv_rua.size.x,
            uv_rua.size.y)
        m.quad(p1, p0, p0 + Vector3(0, altura, 0),
            p1 + Vector3(0, altura, 0), uv)
    _adicionar(m, _mat_rua, "RuaPintada")


## Interior pintado num mesh so (1 draw): gondolas com preco,
## paredes, chiller, faixa, cartazes, hortifruti, impulso.
func _construir_interior(tex: Texture2D) -> void:
    var mat := StandardMaterial3D.new()
    mat.resource_name = "MercadoFundo_Interior"
    mat.albedo_texture = tex
    mat.roughness = 0.92
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.texture_filter = BaseMaterial3D \
        .TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    var m := Malha.new()
    # gondolas baixas centrais: frente e costas com preco
    for cx_v in [-2.75, 1.25]:
        var cx: float = cx_v
        m.quad(Vector3(cx - 1.78, 0.12, -5.98),
            Vector3(cx + 1.78, 0.12, -5.98),
            Vector3(cx + 1.78, 1.62, -5.98),
            Vector3(cx - 1.78, 1.62, -5.98), _uv("gondola"))
        m.quad(Vector3(cx + 1.78, 0.12, -7.12),
            Vector3(cx - 1.78, 0.12, -7.12),
            Vector3(cx - 1.78, 1.62, -7.12),
            Vector3(cx + 1.78, 1.62, -7.12), _uv("gondola"))
        # pontas de gondola com cartaz de oferta
        for lado_v in [-1.0, 1.0]:
            var lado: float = lado_v
            var x: float = cx + lado * 1.86
            m.quad(Vector3(x, 0.12, -6.55 - lado * 0.36),
                Vector3(x, 0.12, -6.55 + lado * 0.36),
                Vector3(x, 1.62, -6.55 + lado * 0.36),
                Vector3(x, 1.62, -6.55 - lado * 0.36),
                _uv("cartaz"))
        # cartaz pendurado sobre a gondola
        m.quad(Vector3(cx - 0.55, 1.95, -6.55),
            Vector3(cx + 0.55, 1.95, -6.55),
            Vector3(cx + 0.55, 2.85, -6.55),
            Vector3(cx - 0.55, 2.85, -6.55), _uv("cartaz"))
    # paredes laterais de prateleira cheia com preco
    m.quad(Vector3(-5.72, 0.12, -4.55),
        Vector3(-5.72, 0.12, -9.85),
        Vector3(-5.72, 1.72, -9.85),
        Vector3(-5.72, 1.72, -4.55), _uv("parede"))
    m.quad(Vector3(5.72, 0.12, -9.85),
        Vector3(5.72, 0.12, -6.35),
        Vector3(5.72, 1.72, -6.35),
        Vector3(5.72, 1.72, -9.85), _uv("parede"))
    # chiller de bebidas no fundo (garrafas pintadas; o vidro
    # vai na frente em _construir_solidos_e_vidro)
    m.quad(Vector3(-6.0, 0.10, -10.24),
        Vector3(6.0, 0.10, -10.24),
        Vector3(6.0, 2.28, -10.24),
        Vector3(-6.0, 2.28, -10.24), _uv("chiller"))
    # faixa de setores na parede da entrada, vista de dentro
    # (no fundo ela duplicava banner/setores que ja existiam)
    m.quad(Vector3(3.5, 2.60, -1.42),
        Vector3(-3.5, 2.60, -1.42),
        Vector3(-3.5, 3.60, -1.42),
        Vector3(3.5, 3.60, -1.42), _uv("faixa"))
    # hortifruti na entrada (frente + tampo inclinado)
    m.quad(Vector3(-5.2, 0.10, -2.75),
        Vector3(-2.6, 0.10, -2.75),
        Vector3(-2.6, 1.35, -2.75),
        Vector3(-5.2, 1.35, -2.75), _uv("hortifruti"))
    m.quad(Vector3(-5.2, 1.35, -2.75),
        Vector3(-2.6, 1.35, -2.75),
        Vector3(-2.6, 1.08, -1.70),
        Vector3(-5.2, 1.08, -1.70), _uv("hortifruti"))
    m.quad(Vector3(-2.58, 0.10, -1.70),
        Vector3(-2.58, 0.10, -2.75),
        Vector3(-2.58, 1.35, -2.75),
        Vector3(-2.58, 1.35, -1.70), _uv("hortifruti"))
    # impulso pintado na frente do caixa (ao lado da saida)
    m.quad(Vector3(3.7, 0.15, -2.66),
        Vector3(6.1, 0.15, -2.66),
        Vector3(6.1, 1.05, -2.66),
        Vector3(3.7, 1.05, -2.66), _uv("impulso"))
    # cartaz na parede leste, junto do caixa
    m.quad(Vector3(7.12, 1.50, -3.40),
        Vector3(7.12, 1.50, -2.20),
        Vector3(7.12, 2.70, -2.20),
        Vector3(7.12, 2.70, -3.40), _uv("cartaz"))
    _adicionar(m, mat, "InteriorPintado")


## Solidos em vertex color (1 draw) + vidro do chiller (1 draw).
func _construir_solidos_e_vidro() -> void:
    var mat := StandardMaterial3D.new()
    mat.resource_name = "MercadoFundo_Solidos"
    mat.vertex_color_use_as_albedo = true
    mat.roughness = 0.95
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var m := Malha.new()
    var uv := Rect2(0.001, 0.995, 0.002, 0.002)
    # chao do bairro sob a rua pintada (sem vazio no horizonte)
    m.quad(Vector3(-20, -0.05, 18), Vector3(20, -0.05, 18),
        Vector3(20, -0.05, -22), Vector3(-20, -0.05, -22), uv,
        Color(0.80, 0.76, 0.69))
    # faixa de pedestres na frente do mercado
    for i in 5:
        var x := -3.2 + float(i) * 1.6
        m.quad(Vector3(x, 0.012, 7.6), Vector3(x + 0.9, 0.012,
            7.6), Vector3(x + 0.9, 0.012, 5.2),
            Vector3(x, 0.012, 5.2), uv, Color(0.96, 0.94, 0.88))
    # mesa do hortifruti (corpo) + fios dos cartazes
    m.caixa(Vector3(-3.9, 0.42, -2.20), Vector3(2.6, 0.84, 1.05),
        Color(0.85, 0.64, 0.47))
    for cx_v in [-2.75, 1.25]:
        var cx: float = cx_v
        for lado_v in [-0.45, 0.45]:
            var lado: float = lado_v
            m.caixa(Vector3(cx + lado, 3.30, -6.55),
                Vector3(0.02, 0.9, 0.02), Color(0.35, 0.30, 0.28))
    _adicionar(m, mat, "Solidos")
    # colisao so da mesa nova (fora da rota porta/gondola/caixa)
    var corpo := StaticBody3D.new()
    corpo.name = "ColisaoHortifruti"
    var forma := CollisionShape3D.new()
    var caixa_col := BoxShape3D.new()
    caixa_col.size = Vector3(2.6, 1.35, 1.1)
    forma.shape = caixa_col
    forma.position = Vector3(-3.9, 0.68, -2.20)
    corpo.add_child(forma)
    add_child(corpo)
    # vidro do chiller: plano transparente + faixa de brilho
    var mat_vidro := StandardMaterial3D.new()
    mat_vidro.resource_name = "MercadoFundo_VidroChiller"
    mat_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_vidro.albedo_color = Color(0.78, 0.90, 0.96, 0.16)
    mat_vidro.roughness = 0.08
    mat_vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
    var v := Malha.new()
    v.quad(Vector3(-6.0, 0.10, -10.16),
        Vector3(6.0, 0.10, -10.16),
        Vector3(6.0, 2.28, -10.16),
        Vector3(-6.0, 2.28, -10.16), uv)
    v.quad(Vector3(-4.6, 0.10, -10.14),
        Vector3(-3.4, 0.10, -10.14),
        Vector3(-1.6, 2.28, -10.14),
        Vector3(-2.8, 2.28, -10.14), uv)
    _adicionar(v, mat_vidro, "VidroChiller")
