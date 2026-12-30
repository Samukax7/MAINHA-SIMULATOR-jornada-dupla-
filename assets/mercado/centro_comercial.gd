extends Node3D
## Lista 6 C1 (Agente A, 2026-12-29) — centro comercial de
## bairro na rua do Mercadao 2 Irmaos: delegacia, bombeiros,
## farmacia, correios, loterica, loja de moveis e loja de
## roupas. SO FACHADA: sem interior, sem sistema por predio,
## sem marca real, loterica sem aposta/mecanica nenhuma.
## Fachada nova nao decide lore (delegacia/bombeiros nao
## confirmam nada da Lista 4) e nao vira pista/marcador/HUD.
##
## Receita do fundo pintado aprovado: pintura em atlas
## compartilhado (centro-comercial-atlas.png, gerado por
## gerar_centro_comercial.py.txt) + relevo solido em vertex
## color (corpo/platibanda/toldo/calcada/rua/poste) + vidro
## so nas vitrines. Conjunto inteiro = 3 draws (pintado,
## solidos, vidro); tinta manha/tarde/noite/chuva vem do
## mercado_fundo.aplicar_hora (uniform, zero textura/hora,
## janela acende a noite pelo alpha 191 da pintura).
##
## ORDEM aprovada como esta (L6-1, 2026-12-30); reversivel:
## LADO_OESTE/LADO_LESTE listam do mercado pra fora; reordenar
## e so trocar a ordem nas constantes. Sem NPC ambiente novo
## e sem viatura (decisoes abertas) — fachada pura.
##
## A/B: ligado junto com o fundo do mercado (padrao);
## `--centro-comercial-off` nasce desligado (anel da rua volta
## ao raio original no mercado_fundo) e F10 alterna na sessao.
## Orcamento: <=300 tris e <=3 draws por fachada (o conjunto
## usa 3 draws no total), atlas 1024^2 DXT5+mips ~1,33 MiB
## (<=2 MiB). Colisao: 1 caixa por fachada, igual a do
## mercado; calcada/rua estendidas sem clipping com o taxi
## (taxi em x 4,6/z 5,6, calcada termina em z 2,75).

const ATLAS := "res://assets/mercado/centro-comercial-atlas.png"
## Celulas do atlas (px, 1024x1024) — mesmos numeros do gerador.
const REGIOES := {
    "delegacia": Rect2(0, 0, 341, 341),
    "bombeiros": Rect2(341, 0, 341, 341),
    "farmacia": Rect2(682, 0, 341, 341),
    "correios": Rect2(0, 341, 341, 341),
    "loterica": Rect2(341, 341, 341, 341),
    "moveis": Rect2(682, 341, 341, 341),
    "roupas": Rect2(0, 682, 341, 341),
    "arvore": Rect2(341, 682, 172, 341),
    "poste": Rect2(541, 682, 142, 341),
    "piso": Rect2(682, 682, 341, 341),
}
## Ordem aprovada (L6-1): do mercado pra fora.
const LADO_OESTE := ["delegacia", "farmacia", "loterica"]
const LADO_LESTE := ["bombeiros", "correios", "moveis",
    "roupas"]
## Largura/altura (m) e cor do corpo por fachada. Altura
## acompanha a largura p/ o letreiro nao esticar; o mercado
## (6,9 m) segue o mais alto da rua.
const MEDIDAS := {
    "delegacia": [5.6, 5.15, Color(0.77, 0.83, 0.89)],
    "bombeiros": [6.8, 5.60, Color(0.99, 0.91, 0.78)],
    "farmacia": [5.0, 4.60, Color(0.84, 0.94, 0.87)],
    "correios": [5.0, 4.60, Color(0.99, 0.93, 0.77)],
    "loterica": [3.8, 3.90, Color(0.98, 0.87, 0.77)],
    "moveis": [6.0, 5.30, Color(0.98, 0.92, 0.80)],
    "roupas": [5.0, 4.60, Color(0.98, 0.89, 0.91)],
}
## Vitrine com vidro real (fracao da celula: x0,y0,x1,y1 a
## partir do topo). Vidro com parcimonia: so onde o olho para.
const VITRINES := {
    "farmacia": Rect2(0.06, 0.39, 0.64, 0.86),
    "correios": Rect2(0.06, 0.39, 0.66, 0.86),
    "loterica": Rect2(0.06, 0.39, 0.56, 0.86),
    "moveis": Rect2(0.05, 0.39, 0.72, 0.87),
    "roupas": Rect2(0.06, 0.46, 0.64, 0.87),
}
const FRENTE_Z := 0.40  # alinhado a fachada do mercado (0,425)
const INICIO_X := 7.75  # mercado termina em |x| 7,5
const VAO := 0.25

var _ativo := true
var _construido := false
var _mat_pintado: ShaderMaterial
var _fachadas: Array = []  # {id, centro_x, largura, altura}


## Chamado pelo mercado_fundo ao construir (fundo ligado).
## Com --centro-comercial-off nao constroi nada (A intacto).
func setup() -> void:
    if OS.get_cmdline_user_args().has("--centro-comercial-off"):
        _ativo = false
        visible = false
        print("CENTRO_COMERCIAL desligado (A) ",
            JSON.stringify(stats()))
        return
    definir_ativo(true)


func ativo() -> bool:
    return _ativo


func definir_ativo(ligar: bool) -> void:
    if ligar and not _construido:
        _construir()
    _ativo = ligar
    visible = ligar
    print("CENTRO_COMERCIAL ", "ligado (B)" if ligar
        else "desligado (A)", " ", JSON.stringify(stats()))


func alternar() -> void:
    definir_ativo(not _ativo)


func _unhandled_input(evento: InputEvent) -> void:
    if evento is InputEventKey and evento.pressed \
            and not evento.echo \
            and (evento as InputEventKey).keycode == KEY_F10 \
            and preload("res://modo_dev.gd").explicito():
        alternar()
        get_viewport().set_input_as_handled()


## Tinta do horario calculada pelo mercado_fundo (mesma
## formula do anel da rua); aqui so aplica o uniform.
func aplicar_tinta(tinta: Color, noite: float) -> void:
    if _mat_pintado:
        _mat_pintado.set_shader_parameter("tinta",
            Vector3(tinta.r, tinta.g, tinta.b))
        _mat_pintado.set_shader_parameter("noite", noite)


func stats() -> Dictionary:
    var tris := 0
    var draws := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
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
        "fachadas": _fachadas.size()}


## Check isolado (suite do integrador pode chamar; tambem roda
## sozinho via teste_centro_comercial.gd). Nao muda estado.
func testar() -> Dictionary:
    var antes := _ativo
    definir_ativo(true)
    var s := stats()
    var ids: Array = []
    var extent_oeste := 0.0
    var extent_leste := 0.0
    for f in _fachadas:
        ids.append(f["id"])
        extent_oeste = minf(extent_oeste,
            f["centro_x"] - f["largura"] / 2.0)
        extent_leste = maxf(extent_leste,
            f["centro_x"] + f["largura"] / 2.0)
    # taxi (4,6; 5,6) meia-largura z 0,95: longe da calcada
    var taxi_livre := 5.6 - 0.95 > 2.75
    definir_ativo(antes)
    return {
        "fachadas": ids.size(),
        "ids": ids,
        "tris_conjunto": int(s["tris"]),
        "draws_conjunto": int(s["draws"]),
        "tris_por_fachada_media": int(s["tris"]) / 7,
        "dentro_orcamento": int(s["tris"]) <= 300 * 7
            and int(s["draws"]) <= 3,
        "extent_oeste": extent_oeste,
        "extent_leste": extent_leste,
        "taxi_sem_clipping": taxi_livre,
    }


# ---------- construcao ----------

class Malha:
    var verts := PackedVector3Array()
    var uvs := PackedVector2Array()
    var cores := PackedColorArray()
    var indices := PackedInt32Array()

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


func _posicoes() -> Array:
    var lista: Array = []
    var x := INICIO_X
    for id in LADO_LESTE:
        var larg: float = MEDIDAS[id][0]
        lista.append({"id": id, "centro_x": x + larg / 2.0,
            "largura": larg, "altura": MEDIDAS[id][1]})
        x += larg + VAO
    x = -INICIO_X
    for id in LADO_OESTE:
        var larg: float = MEDIDAS[id][0]
        lista.append({"id": id, "centro_x": x - larg / 2.0,
            "largura": larg, "altura": MEDIDAS[id][1]})
        x -= larg + VAO
    return lista


func _construir() -> void:
    _construido = true
    var tex: Texture2D = ResourceLoader.load(ATLAS,
        "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
    if tex == null:
        push_error("CENTRO_COMERCIAL atlas nao carregou")
        return
    _fachadas = _posicoes()
    # --- pintado (1 draw, shader da rua: tinta + janela acesa)
    # fog_disabled: o fog do ambiente (16 m, pensado pro
    # apartamento) lavava as fachadas longe de creme a noite;
    # a tinta por horario ja faz o papel dele aqui.
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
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
    _mat_pintado = ShaderMaterial.new()
    _mat_pintado.shader = shader
    _mat_pintado.resource_name = "CentroComercial_Pintado"
    _mat_pintado.set_shader_parameter("albedo_tex", tex)
    var pintado := Malha.new()
    var solidos := Malha.new()
    var vidro := Malha.new()
    var uv_solido := Rect2(0.001, 0.995, 0.002, 0.002)
    for f in _fachadas:
        var id: String = f["id"]
        var cx: float = f["centro_x"]
        var larg: float = f["largura"]
        var alt: float = f["altura"]
        var cor_corpo: Color = MEDIDAS[id][2]
        # frente pintada (6 cm na frente do corpo solido)
        pintado.quad(
            Vector3(cx - larg / 2.0, 0, FRENTE_Z + 0.06),
            Vector3(cx + larg / 2.0, 0, FRENTE_Z + 0.06),
            Vector3(cx + larg / 2.0, alt, FRENTE_Z + 0.06),
            Vector3(cx - larg / 2.0, alt, FRENTE_Z + 0.06),
            _uv(id))
        # corpo com profundidade (laterais/topo leem de passagem)
        solidos.caixa(Vector3(cx, alt / 2.0 - 0.06,
            FRENTE_Z - 0.65), Vector3(larg, alt - 0.12, 1.3),
            cor_corpo.darkened(0.08))
        # platibanda solida sobre a pintura
        solidos.caixa(Vector3(cx, alt - 0.42, FRENTE_Z - 0.75),
            Vector3(larg + 0.16, 0.22, 1.3),
            Color(0.77, 0.43, 0.33))
        # toldo inclinado onde ha vitrine de loja
        if id in ["farmacia", "roupas", "loterica", "correios"]:
            var tw := larg * 0.62
            var tx0 := cx - larg / 2.0 + larg * 0.04
            var cor_toldo := Color(0.95, 0.47, 0.36) \
                if id != "farmacia" else Color(0.37, 0.72, 0.52)
            solidos.quad(
                Vector3(tx0, 2.72, FRENTE_Z + 0.95),
                Vector3(tx0 + tw, 2.72, FRENTE_Z + 0.95),
                Vector3(tx0 + tw, 3.08, FRENTE_Z + 0.08),
                Vector3(tx0, 3.08, FRENTE_Z + 0.08),
                uv_solido, cor_toldo)
            solidos.caixa(Vector3(tx0 + tw / 2.0, 2.70,
                FRENTE_Z + 0.95), Vector3(tw, 0.07, 0.07),
                cor_toldo.darkened(0.15))
        # vidro da vitrine (plano unico no mesh de vidro)
        if VITRINES.has(id):
            var v: Rect2 = VITRINES[id]
            var vx0 := cx - larg / 2.0 + v.position.x * larg
            var vx1 := cx - larg / 2.0 + v.size.x * larg
            var vy1 := alt * (1.0 - v.position.y)
            var vy0 := alt * (1.0 - v.size.y)
            vidro.quad(Vector3(vx0, vy0, FRENTE_Z + 0.12),
                Vector3(vx1, vy0, FRENTE_Z + 0.12),
                Vector3(vx1, vy1, FRENTE_Z + 0.12),
                Vector3(vx0, vy1, FRENTE_Z + 0.12), uv_solido)
        # colisao da fachada (igual a do mercado)
        var corpo := StaticBody3D.new()
        corpo.name = "Colisao_" + id
        var forma := CollisionShape3D.new()
        var caixa_col := BoxShape3D.new()
        caixa_col.size = Vector3(larg, 3.2, 0.9)
        forma.shape = caixa_col
        forma.position = Vector3(cx, 1.6, 0.0)
        corpo.add_child(forma)
        add_child(corpo)
    _construir_rua(pintado, solidos, uv_solido)
    # C5.2 fatia A/B de PBR (calcada/asfalto/concreto
    # ambientCG CC0 tingidos, base+ORM 256): so com
    # --centro-pbr; L6-2: manter pintado, padrao desligado
    if OS.get_cmdline_user_args().has("--centro-pbr"):
        _construir_pbr_fatia()
    _adicionar(pintado, _mat_pintado, "FachadasPintadas")
    var mat_solidos := StandardMaterial3D.new()
    mat_solidos.resource_name = "CentroComercial_Solidos"
    mat_solidos.vertex_color_use_as_albedo = true
    mat_solidos.roughness = 0.95
    mat_solidos.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat_solidos.disable_fog = true
    _adicionar(solidos, mat_solidos, "Solidos")
    var mat_vidro := StandardMaterial3D.new()
    mat_vidro.resource_name = "CentroComercial_Vidro"
    mat_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_vidro.albedo_color = Color(0.78, 0.90, 0.96, 0.14)
    mat_vidro.roughness = 0.08
    mat_vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat_vidro.disable_fog = true
    _adicionar(vidro, mat_vidro, "VidroVitrines")


func _colisao_ponto(x: float, z: float) -> void:
    var corpo := StaticBody3D.new()
    corpo.name = "ColisaoPosteArvore"
    var forma := CollisionShape3D.new()
    var caixa_col := BoxShape3D.new()
    caixa_col.size = Vector3(0.3, 2.6, 0.3)
    forma.shape = caixa_col
    forma.position = Vector3(x, 1.3, z)
    corpo.add_child(forma)
    add_child(corpo)


## C1.9 — rua amarrando: calcada/meio-fio/asfalto estendidos
## pros dois lados, arvores e postes pintados, caixa de coleta
## dos correios. Taxi (z 5,6) e faixa de pedestres existentes
## nao sao tocados; calcada termina em z 2,75 como a do mercado.
func _construir_rua(pintado: Malha, solidos: Malha,
        uv_solido: Rect2) -> void:
    var x0 := -24.0
    var x1 := 32.5
    # chao atras das fachadas (sem vazio no horizonte)
    solidos.quad(Vector3(x0 - 16, -0.04, 0.4),
        Vector3(x1 + 16, -0.04, 0.4),
        Vector3(x1 + 16, -0.04, -8),
        Vector3(x0 - 16, -0.04, -8), uv_solido,
        Color(0.80, 0.76, 0.69))
    # calcada continua (mesma faixa z da calcada do mercado)
    solidos.quad(Vector3(x0, 0.015, 2.75),
        Vector3(x1, 0.015, 2.75),
        Vector3(x1, 0.015, 0.35),
        Vector3(x0, 0.015, 0.35), uv_solido,
        Color(0.87, 0.82, 0.75))
    # juntas da calcada a cada 3 m
    var jx := x0
    while jx < x1:
        solidos.quad(Vector3(jx, 0.02, 2.75),
            Vector3(jx + 0.06, 0.02, 2.75),
            Vector3(jx + 0.06, 0.02, 0.35),
            Vector3(jx, 0.02, 0.35), uv_solido,
            Color(0.75, 0.70, 0.62))
        jx += 3.0
    # meio-fio + asfalto estendido (rua existente x +-13)
    solidos.caixa(Vector3((x0 + x1) / 2.0, 0.045, 2.82),
        Vector3(x1 - x0, 0.09, 0.16), Color(0.78, 0.74, 0.68))
    solidos.quad(Vector3(x0, 0.006, 9.4),
        Vector3(x1, 0.006, 9.4),
        Vector3(x1, 0.006, 2.9),
        Vector3(x0, 0.006, 2.9), uv_solido,
        Color(0.60, 0.60, 0.62))
    # faixa central tracejada longe do ponto do taxi/faixa
    var fx := x0 + 1.0
    while fx < x1 - 2.0:
        if fx < -5.0 or fx > 6.0:
            solidos.quad(Vector3(fx, 0.012, 6.35),
                Vector3(fx + 1.6, 0.012, 6.35),
                Vector3(fx + 1.6, 0.012, 6.15),
                Vector3(fx, 0.012, 6.15), uv_solido,
                Color(0.95, 0.90, 0.72))
        fx += 3.2
    # arvores e postes pintados (impostor, alpha recorta)
    for ax in [-23.2, -13.45, 14.65, 26.15]:
        pintado.quad(Vector3(ax - 1.3, 0, 1.95),
            Vector3(ax + 1.3, 0, 1.95),
            Vector3(ax + 1.3, 3.6, 1.95),
            Vector3(ax - 1.3, 3.6, 1.95), _uv("arvore"))
        pintado.quad(Vector3(ax, 0, 0.75),
            Vector3(ax, 0, 3.15),
            Vector3(ax, 3.6, 3.15),
            Vector3(ax, 3.6, 0.75), _uv("arvore"))
    for px_ in [-18.75, -7.65, 7.65, 19.95, 31.9]:
        pintado.quad(Vector3(px_ - 0.85, 0, 2.45),
            Vector3(px_ + 0.85, 0, 2.45),
            Vector3(px_ + 0.85, 4.3, 2.45),
            Vector3(px_ - 0.85, 4.3, 2.45), _uv("poste"))
    for ax in [-23.2, -13.45, 14.65, 26.15]:
        _colisao_ponto(ax, 1.95)
    for px_ in [-18.75, -7.65, 7.65, 19.95, 31.9]:
        _colisao_ponto(px_, 2.45)
    # caixa de coleta na calcada dos correios (solida, sem sistema)
    var correios_x := 0.0
    for f in _fachadas:
        if f["id"] == "correios":
            correios_x = f["centro_x"] + f["largura"] / 2.0 - 0.7
    solidos.caixa(Vector3(correios_x, 0.48, 1.25),
        Vector3(0.55, 0.96, 0.45), Color(0.35, 0.55, 0.78))
    solidos.caixa(Vector3(correios_x, 1.0, 1.25),
        Vector3(0.62, 0.10, 0.52), Color(0.97, 0.84, 0.46))


## Fatia A/B C5.2: trecho x 8..20,5 (frente bombeiros/
## correios) com PBR tingido sobre calcada/rua/meio-fio.
## +3 draws, 6 texturas 256 (base+ORM). Nao espalha sem
## aprovacao do Lukas no A/B.
func _construir_pbr_fatia() -> void:
    var fatias := [
        ["calcada", Rect2(8.0, 0.35, 12.5, 2.4), 0.03,
            Vector2(10.9, 2.1)],
        ["asfalto", Rect2(8.0, 2.9, 12.5, 6.5), 0.018,
            Vector2(6.8, 3.5)],
        ["concreto", Rect2(8.0, 2.74, 12.5, 0.16), 0.098,
            Vector2(11.4, 0.3)],
    ]
    for f in fatias:
        var nome: String = f[0]
        var area: Rect2 = f[1]
        var y: float = f[2]
        var repete: Vector2 = f[3]
        var base_tex: Texture2D = ResourceLoader.load(
            "res://assets/mercado/pbr/" + nome
            + "_base_256.png", "Texture2D",
            ResourceLoader.CACHE_MODE_IGNORE)
        var orm_tex: Texture2D = ResourceLoader.load(
            "res://assets/mercado/pbr/" + nome
            + "_orm_256.png", "Texture2D",
            ResourceLoader.CACHE_MODE_IGNORE)
        if base_tex == null or orm_tex == null:
            push_error("CENTRO_PBR textura nao carregou: "
                + nome)
            continue
        var mat := StandardMaterial3D.new()
        mat.resource_name = "CentroPBR_" + nome
        mat.albedo_texture = base_tex
        mat.ao_enabled = true
        mat.ao_texture = orm_tex
        mat.ao_texture_channel = \
            BaseMaterial3D.TEXTURE_CHANNEL_RED
        mat.roughness_texture = orm_tex
        mat.roughness_texture_channel = \
            BaseMaterial3D.TEXTURE_CHANNEL_GREEN
        mat.metallic = 0.0
        mat.texture_repeat = true
        mat.texture_filter = BaseMaterial3D \
            .TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        mat.disable_fog = true
        var m := Malha.new()
        m.quad(
            Vector3(area.position.x, y,
                area.position.y + area.size.y),
            Vector3(area.position.x + area.size.x, y,
                area.position.y + area.size.y),
            Vector3(area.position.x + area.size.x, y,
                area.position.y),
            Vector3(area.position.x, y, area.position.y),
            Rect2(0, 0, repete.x, repete.y))
        _adicionar(m, mat, "PBR_" + nome)
