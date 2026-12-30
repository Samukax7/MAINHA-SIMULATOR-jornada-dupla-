extends Node3D
## P1.3+P1.4 (lista de prioridades) — backdrop definitivo do
## exterior inteiro: o B aprovado pelo Lukas no P1.2 espalhado
## pras 4 direcoes, consolidando draws/atlas.
##
## - B e o PADRAO (sem flag). --backdrop-prototipo gera tambem
##   o lado A (exterior antigo) e F10 alterna A/B ao vivo;
##   --exterior-a abre direto no A (F10 volta). Caminho de
##   volta barato, sem pagar o A no jogo normal.
## - Atlas unico 2048x2048 (assets/backdrop/, gerador Pillow
##   reproduzivel): vizinhos medio+skyline das 4 direcoes,
##   fachadas dos andares do bloco, copa/canteiro/casca de
##   impostor, nuvem sprite, placas pintadas e a camada de
##   janelas acesas (UV2 no mesmo atlas, sem textura extra).
## - Chao pintado = plano unico 32x22 m (area comum, caminho
##   da visita, gramas, calcadas, rua sul), material sombreado
##   (recebe sombra de verdade).
## - Caixa invisivel so-sombra nos volumes dos vizinhos perto
##   das 4 direcoes: a sombra que entra na casa continua.
## - P1.4: tinta manha/tarde/noite + chuva K30 so por uniform/
##   modulate (0 textura/draw/material novo por horario);
##   janelas acesas sobem com o uniform noite nas 4 direcoes;
##   nuvens sprite com a mesma tinta; fog do motor casa com
##   skyline (chuva aproxima o fog, backdrop escurece junto).
## - Intactos: colisao invisivel, rota/spawn da visita na
##   portaria, placa do taxi interativa, carros/gato/passaros/
##   particulas/varal vivos (exterior_vivo.gd).
## - Orcamento medido em _medir() e impresso (BACKDROP_P13);
##   tetos: tris exterior <=3.500, draws pior moldura <=16,
##   VRAM backdrop <=7 MB, disco <=1,5 MB.
##
## Foto de validacao: --backdrop-foto-dir=<pasta absoluta>
## (com --backdrop-prototipo captura A/B do mesmo angulo;
## sem flag so o B) gira 360, 4 direcoes, 8h/17h30/21h30/
## chuva, janela da sala; imprime draws/primitivas e fecha.

const BIT_EXTERIOR := 256
const ATLAS := "res://assets/backdrop/backdrop_atlas.png"
const CHAO := "res://assets/backdrop/backdrop_chao.png"
## K42 fatia L3 (rua, so o que ja existe no projeto): grao
## no chao pintado via detail multiplicador com o bake de
## pedra 256 da Fase H (quase-branco, media 248/255: so
## variacao de +-4%, nenhuma cor nova, pintura/faixa
## intactas). Textura ja carregada p/ bancada = 0 VRAM
## nova, 0 draw novo; UV2 ladrilha ~3,6 m/tile sem tocar
## o UV da pintura. Sem foto crua, sem download.
## --k42-luz=antes desliga (A/B/rollback).
const K42_RUA_DETAIL := \
    "res://assets/materiais_h/pedra_base.jpg"
const K42_RUA_TILES := Vector2(9.0, 6.0)
const JANELAS_PINTADAS := 758  # gerar_backdrop.py.txt
# regioes do atlas 2048x2048 (gerador, prateleiras)
const REGIOES := {
    "medio_oeste": Rect2(0, 0, 2048, 448),
    "jan_oeste": Rect2(0, 1768, 512, 128),
    "medio_sul": Rect2(0, 840, 1280, 320),
    "jan_sul": Rect2(516, 1768, 448, 112),
    "medio_norte": Rect2(0, 1164, 832, 256),
    "jan_norte": Rect2(1780, 1768, 256, 96),
    "medio_leste": Rect2(836, 1164, 832, 256),
    "jan_leste": Rect2(584, 1900, 256, 96),
    "skyline": Rect2(0, 1620, 2048, 144),
    "fachada_sul": Rect2(0, 452, 832, 384),
    "jan_fach_sul": Rect2(1032, 1424, 384, 144),
    "fachada_oeste": Rect2(836, 452, 544, 384),
    "jan_fach_oeste": Rect2(1420, 1424, 256, 144),
    "fachada_norte": Rect2(1384, 452, 640, 320),
    "jan_fach_norte": Rect2(1680, 1424, 320, 128),
    "fachada_leste": Rect2(1284, 840, 448, 320),
    "jan_fach_leste": Rect2(1804, 1164, 224, 128),
    "copa": Rect2(1736, 840, 288, 288),
    "canteiro": Rect2(388, 1424, 640, 160),
    "casca": Rect2(1672, 1164, 128, 256),
    "nuvem": Rect2(0, 1424, 384, 192),
    "placa_portaria": Rect2(968, 1768, 320, 112),
    "placa_bloco_a": Rect2(1292, 1768, 320, 112),
    "placa_101": Rect2(1616, 1768, 160, 112),
    "placa_avisos": Rect2(0, 1900, 288, 112),
    "placa_onibus": Rect2(292, 1900, 288, 112),
}
const ARVORES := [
    [Vector3(-7.6, 0, 2.2), 1.0], [Vector3(-6.4, 0, -4.8), 1.0],
    [Vector3(-2.2, 0, 5.6), 1.0], [Vector3(3.2, 0, 4.4), 1.0],
    [Vector3(8.2, 0, 3.0), 1.0],
    [Vector3(-11.0, 0, 12.3), 1.15], [Vector3(-1.0, 0, 12.3), 1.15],
    [Vector3(9.0, 0, 12.3), 1.15], [Vector3(18.0, 0, 12.3), 1.15],
]
# volumes dos vizinhos perto (sombra que entra na casa)
const CAIXAS_SOMBRA := [
    [Vector3(-16.5, 4.0, -7.5), Vector3(6, 8, 10)],
    [Vector3(-15.5, 3.2, 7.5), Vector3(6, 6.4, 8)],
    [Vector3(-4.0, 4.5, 16.5), Vector3(11, 9, 6)],
    [Vector3(9.5, 3.6, 15.5), Vector3(9, 7.2, 6)],
    [Vector3(4.0, 4.2, -14.5), Vector3(12, 8.4, 6)],
    [Vector3(15.5, 4.4, -2.5), Vector3(6, 8.8, 11)],
]

var _main
var _exterior
var _nos_b: Array = []       # malhas do backdrop (lado B)
var _estado_b := true
var _tem_a := false
var _rotulo: Label
var _mat_backdrop: ShaderMaterial
var _mat_nuvem: ShaderMaterial
var _mat_chao: StandardMaterial3D
var _tex_atlas: Texture2D
var _nuvens: MeshInstance3D
var _foto_dir := ""
var _k42_antes := false  # --k42-luz=antes: rua sem detail


## Mesclador com UV + UV2 (camada janelas acesas).
class Malha:
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var uvs := PackedVector2Array()
    var uvs2 := PackedVector2Array()
    var indices := PackedInt32Array()

    func tris() -> int:
        return indices.size() / 3

    func _v(p: Vector3, n: Vector3, uv: Vector2,
            uv2: Vector2) -> void:
        verts.append(p)
        normais.append(n)
        uvs.append(uv)
        uvs2.append(uv2)

    ## a=baixo-esq, b=baixo-dir, c=cima-dir, d=cima-esq
    ## (vistos de dentro do condominio); uv2 padrao = canto
    ## transparente do atlas (sem janela acesa)
    func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
            uv: Rect2,
            uv2 := Rect2(0.499, 0.995, 0.002, 0.002)) -> void:
        var n := (b - a).cross(d - a).normalized()
        var base := verts.size()
        _v(a, n, Vector2(uv.position.x, uv.end.y),
            Vector2(uv2.position.x, uv2.end.y))
        _v(b, n, Vector2(uv.end.x, uv.end.y),
            Vector2(uv2.end.x, uv2.end.y))
        _v(c, n, Vector2(uv.end.x, uv.position.y),
            Vector2(uv2.end.x, uv2.position.y))
        _v(d, n, Vector2(uv.position.x, uv.position.y),
            Vector2(uv2.position.x, uv2.position.y))
        indices.append_array([base, base + 1, base + 2,
            base, base + 2, base + 3])

    func quad_centro(centro: Vector3, direita: Vector3,
            cima: Vector3, uv: Rect2) -> void:
        quad(centro - direita - cima, centro + direita - cima,
            centro + direita + cima, centro - direita + cima, uv)

    ## Plano curvo em arco numa direcao ("oeste"/"sul"/
    ## "norte"/"leste"): recua quadraticamente nas bordas
    ## (parallax contra o muro ao girar 360).
    func arco(dir: String, span0: float, span1: float,
            dist: float, curva: float, centro: float,
            y0: float, y1: float, uv: Rect2, uv2: Rect2,
            segmentos := 16) -> void:
        for i in segmentos:
            var sa := lerpf(span0, span1, float(i) / segmentos)
            var sb := lerpf(span0, span1,
                float(i + 1) / segmentos)
            var ua := lerpf(uv.position.x, uv.end.x,
                float(i) / segmentos)
            var ub := lerpf(uv.position.x, uv.end.x,
                float(i + 1) / segmentos)
            var u2a := lerpf(uv2.position.x, uv2.end.x,
                float(i) / segmentos)
            var u2b := lerpf(uv2.position.x, uv2.end.x,
                float(i + 1) / segmentos)
            var pa := _ponto_arco(dir, sa, dist, curva, centro)
            var pb := _ponto_arco(dir, sb, dist, curva, centro)
            # ordem p/ normal virada p/ dentro do condominio
            if dir in ["oeste", "sul"]:
                quad(Vector3(pb.x, y0, pb.z),
                    Vector3(pa.x, y0, pa.z),
                    Vector3(pa.x, y1, pa.z),
                    Vector3(pb.x, y1, pb.z),
                    Rect2(ua, uv.position.y, ub - ua, uv.size.y),
                    Rect2(u2a, uv2.position.y, u2b - u2a,
                        uv2.size.y))
            else:
                quad(Vector3(pa.x, y0, pa.z),
                    Vector3(pb.x, y0, pb.z),
                    Vector3(pb.x, y1, pb.z),
                    Vector3(pa.x, y1, pa.z),
                    Rect2(ua, uv.position.y, ub - ua, uv.size.y),
                    Rect2(u2a, uv2.position.y, u2b - u2a,
                        uv2.size.y))

    func _ponto_arco(dir: String, s: float, dist: float,
            curva: float, centro: float) -> Vector3:
        var d := dist + curva * pow(s - centro, 2.0)
        match dir:
            "oeste":
                return Vector3(-d, 0, s)
            "leste":
                return Vector3(d, 0, s)
            "sul":
                return Vector3(s, 0, d)
            _:
                return Vector3(s, 0, -d)

    func cilindro(centro: Vector3, raio: float, altura: float,
            uv: Rect2, segmentos := 5) -> void:
        var y0 := centro.y - altura * 0.5
        var y1 := centro.y + altura * 0.5
        for i in segmentos:
            var a0 := TAU * float(i) / segmentos
            var a1 := TAU * float(i + 1) / segmentos
            var p0 := centro + Vector3(cos(a0) * raio, 0,
                sin(a0) * raio)
            var p1 := centro + Vector3(cos(a1) * raio, 0,
                sin(a1) * raio)
            var ua := lerpf(uv.position.x, uv.end.x,
                float(i) / segmentos)
            var ub := lerpf(uv.position.x, uv.end.x,
                float(i + 1) / segmentos)
            quad(Vector3(p1.x, y0, p1.z), Vector3(p0.x, y0, p0.z),
                Vector3(p0.x, y1, p0.z), Vector3(p1.x, y1, p1.z),
                Rect2(ua, uv.position.y, ub - ua, uv.size.y))

    func caixa(centro: Vector3, tamanho: Vector3) -> void:
        var h := tamanho * 0.5
        var uv := Rect2(0, 0, 0.01, 0.01)
        var cantos := []
        for sx in [-1.0, 1.0]:
            for sy in [-1.0, 1.0]:
                for sz in [-1.0, 1.0]:
                    cantos.append(centro + Vector3(
                        sx * h.x, sy * h.y, sz * h.z))
        var faces := [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6],
            [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]
        for f in faces:
            quad(cantos[f[0]], cantos[f[1]], cantos[f[2]],
                cantos[f[3]], uv)

    func malha(material: Material) -> ArrayMesh:
        var arrays: Array = []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = verts
        arrays[Mesh.ARRAY_NORMAL] = normais
        arrays[Mesh.ARRAY_TEX_UV] = uvs
        arrays[Mesh.ARRAY_TEX_UV2] = uvs2
        arrays[Mesh.ARRAY_INDEX] = indices
        var m := ArrayMesh.new()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        if material:
            m.surface_set_material(0, material)
        return m


func _regiao(nome: String) -> Rect2:
    var r: Rect2 = REGIOES[nome]
    return Rect2(r.position.x / 2048.0, r.position.y / 2048.0,
        r.size.x / 2048.0, r.size.y / 2048.0)


func setup(main, exterior) -> void:
    _main = main
    _exterior = exterior
    var args := OS.get_cmdline_user_args()
    for a in args:
        if a.begins_with("--backdrop-foto-dir="):
            _foto_dir = a.trim_prefix("--backdrop-foto-dir=")
        elif a == "--k42-luz=antes":
            _k42_antes = true
    _tem_a = exterior.proto_gerado()
    _tex_atlas = load(ATLAS)
    var tex_chao: Texture2D = load(CHAO)
    if _tex_atlas == null or tex_chao == null:
        push_error("BACKDROP_P13 texturas nao carregaram")
        return
    _criar_materiais()
    _construir(tex_chao)
    if _tem_a:
        _criar_rotulo()
    var direcao = main.get("_direcao_luz")
    if direcao and direcao.has_method("registrar_ouvinte_hora"):
        direcao.registrar_ouvinte_hora(aplicar_hora)
        aplicar_hora(float(direcao.hora_atual()), [])
    definir_estado_b(not args.has("--exterior-a"))
    print("BACKDROP_P13 ", JSON.stringify(_medir()))
    if _foto_dir != "":
        _rodar_fotos.call_deferred()


func _criar_materiais() -> void:
    # Um material so p/ backdrop+fachadas+impostores+placas:
    # atlas no UV, janelas acesas no UV2 (mesma textura).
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
    vec4 jan = texture(albedo_tex, UV2);
    float acesa = jan.a * noite;
    ALBEDO = mix(tex.rgb * tinta, jan.rgb * 1.7, acesa);
    ALPHA = max(tex.a, acesa);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""
    _mat_backdrop = ShaderMaterial.new()
    _mat_backdrop.shader = shader
    _mat_backdrop.resource_name = "Backdrop_Atlas"
    _mat_backdrop.set_shader_parameter("albedo_tex", _tex_atlas)
    # Nuvens sprite billboard: centro no VERTEX, deslocamento
    # (direita, cima) na NORMAL; deriva no _process.
    var shader_nuvem := Shader.new()
    shader_nuvem.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D albedo_tex : source_color,
    filter_linear_mipmap, repeat_disable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float noite : hint_range(0.0, 1.0) = 0.0;
void vertex() {
    vec3 direita = vec3(INV_VIEW_MATRIX[0][0],
        INV_VIEW_MATRIX[1][0], INV_VIEW_MATRIX[2][0]);
    vec3 cima = vec3(INV_VIEW_MATRIX[0][1],
        INV_VIEW_MATRIX[1][1], INV_VIEW_MATRIX[2][1]);
    VERTEX = VERTEX + direita * NORMAL.x + cima * NORMAL.y;
}
void fragment() {
    vec4 tex = texture(albedo_tex, UV);
    ALBEDO = tex.rgb * tinta;
    ALPHA = tex.a * mix(0.88, 0.35, noite);
}
"""
    _mat_nuvem = ShaderMaterial.new()
    _mat_nuvem.shader = shader_nuvem
    _mat_nuvem.resource_name = "Backdrop_Nuvem"
    _mat_nuvem.set_shader_parameter("albedo_tex", _tex_atlas)


func _arvore_impostor(m: Malha, pos: Vector3,
        escala: float) -> void:
    m.cilindro(pos + Vector3(0, 0.925 * escala, 0),
        0.105 * escala, 1.85 * escala, _regiao("casca"))
    for yaw in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
        var dir := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
        var base_c := pos + Vector3(0, 1.28 * escala, 0)
        var topo_c := pos + Vector3(0, 3.10 * escala, 0)
        m.quad(base_c - dir * 1.30 * escala,
            base_c + dir * 1.30 * escala,
            topo_c + dir * 0.80 * escala,
            topo_c - dir * 0.80 * escala, _regiao("copa"))


func _construir(tex_chao: Texture2D) -> void:
    var m := Malha.new()
    var sem_janela := Rect2(0.499, 0.995, 0.002, 0.002)
    # vizinhos medio + skyline nas 4 direcoes (parallax real)
    m.arco("oeste", -23.0, 26.0, 18.5, 0.010, 1.5, -0.5, 11.0,
        _regiao("medio_oeste"), _regiao("jan_oeste"), 24)
    m.arco("oeste", -55.0, 55.0, 46.0, 0.006, 0.0, -1.0, 21.0,
        _regiao("skyline"), sem_janela)
    m.arco("sul", -26.0, 26.0, 20.0, 0.010, 0.0, -0.5, 10.5,
        _regiao("medio_sul"), _regiao("jan_sul"), 24)
    m.arco("sul", -55.0, 55.0, 48.0, 0.006, 0.0, -1.0, 21.0,
        _regiao("skyline"), sem_janela)
    m.arco("norte", -22.0, 22.0, 19.0, 0.012, 0.0, -0.5, 10.0,
        _regiao("medio_norte"), _regiao("jan_norte"), 20)
    m.arco("norte", -55.0, 55.0, 48.0, 0.006, 0.0, -1.0, 21.0,
        _regiao("skyline"), sem_janela)
    m.arco("leste", -22.0, 22.0, 19.0, 0.012, 0.0, -0.5, 10.0,
        _regiao("medio_leste"), _regiao("jan_leste"), 20)
    m.arco("leste", -55.0, 55.0, 48.0, 0.006, 0.0, -1.0, 21.0,
        _regiao("skyline"), sem_janela)
    # fachadas dos andares do bloco (caixa 3D atras, vaos do
    # terreo reais intactos, varandas 3D na frente)
    m.quad(Vector3(-0.35, 2.8, 0.34), Vector3(10.35, 2.8, 0.34),
        Vector3(10.35, 8.3, 0.34), Vector3(-0.35, 8.3, 0.34),
        _regiao("fachada_sul"), _regiao("jan_fach_sul"))
    m.quad(Vector3(-0.34, 2.8, -6.35), Vector3(-0.34, 2.8, 0.35),
        Vector3(-0.34, 8.3, 0.35), Vector3(-0.34, 8.3, -6.35),
        _regiao("fachada_oeste"), _regiao("jan_fach_oeste"))
    m.quad(Vector3(10.35, 2.8, -6.34), Vector3(-0.35, 2.8, -6.34),
        Vector3(-0.35, 8.3, -6.34), Vector3(10.35, 8.3, -6.34),
        _regiao("fachada_norte"), _regiao("jan_fach_norte"))
    m.quad(Vector3(10.34, 2.8, 0.35), Vector3(10.34, 2.8, -6.35),
        Vector3(10.34, 8.3, -6.35), Vector3(10.34, 8.3, 0.35),
        _regiao("fachada_leste"), _regiao("jan_fach_leste"))
    # arvores impostor (area comum + outro lado da rua)
    for arvore in ARVORES:
        _arvore_impostor(m, arvore[0], float(arvore[1]))
    for z in [-1.95, -0.15]:  # folhagem dos vasos junto a porta
        for yaw in [0.0, PI / 2.0]:
            var direita := Basis(Vector3.UP, yaw) \
                * Vector3(0.45, 0, 0)
            m.quad_centro(Vector3(-0.55, 0.74, z), direita,
                Vector3(0, 0.45, 0), _regiao("copa"))
    # canteiro florido da parede sul (frente + topo)
    m.quad(Vector3(0.3, 0.12, 0.94), Vector3(9.7, 0.12, 0.94),
        Vector3(9.7, 1.02, 0.94), Vector3(0.3, 1.02, 0.94),
        _regiao("canteiro"))
    m.quad(Vector3(0.3, 0.98, 0.94), Vector3(9.7, 0.98, 0.94),
        Vector3(9.7, 0.98, 0.24), Vector3(0.3, 0.98, 0.24),
        _regiao("canteiro"))
    # placas pintadas (registro do exterior_vivo)
    var regiao_placa := {"PORTARIA": "placa_portaria",
        "BLOCO A": "placa_bloco_a", "101": "placa_101",
        "AVISOS": "placa_avisos", "ÔNIBUS": "placa_onibus"}
    for placa in _exterior.placas():
        var nome_regiao: String = regiao_placa.get(
            placa["texto"], "")
        if nome_regiao == "":
            continue
        var direita := Basis(Vector3.UP, float(placa["yaw"])) \
            * Vector3.RIGHT
        m.quad_centro(placa["pos"],
            direita * float(placa["largura"]) * 0.62,
            Vector3(0, float(placa["altura"]) * 0.62, 0),
            _regiao(nome_regiao))
    _adicionar(m, _mat_backdrop, "Backdrop_Atlas", 90.0)
    # nuvens sprite billboard (deriva como as esferas)
    _construir_nuvens()
    # chao pintado plano unico (recebe sombra de verdade)
    var mat_chao := StandardMaterial3D.new()
    _mat_chao = mat_chao
    mat_chao.resource_name = "Backdrop_Chao"
    mat_chao.albedo_texture = tex_chao
    mat_chao.roughness = 0.96
    mat_chao.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat_chao.texture_filter = BaseMaterial3D \
        .TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if not _k42_antes:
        # K42 L3: grao multiplicador (ver constantes); a
        # mascara e a propria pedra (vermelho ~248/255 =
        # forca quase cheia, modulada pelo proprio grao)
        var grao: Texture2D = load(K42_RUA_DETAIL)
        if grao:
            mat_chao.detail_enabled = true
            mat_chao.detail_albedo = grao
            mat_chao.detail_mask = grao
            mat_chao.detail_uv_layer = \
                BaseMaterial3D.DETAIL_UV_2
            mat_chao.detail_blend_mode = \
                BaseMaterial3D.BLEND_MODE_MUL
            mat_chao.texture_repeat = true
    var chao := Malha.new()
    # x[-16,16] z[-8,14]; u=(x+16)/32, v=(z+8)/22
    # UV2 = ladrilho do detail K42 (sem detail, canto padrao)
    chao.quad(Vector3(-16, 0.04, 14), Vector3(16, 0.04, 14),
        Vector3(16, 0.04, -8), Vector3(-16, 0.04, -8),
        Rect2(0, 0, 1, 1),
        Rect2(0.499, 0.995, 0.002, 0.002) if _k42_antes
            else Rect2(0, 0, K42_RUA_TILES.x, K42_RUA_TILES.y))
    _adicionar(chao, mat_chao, "Backdrop_Chao", 40.0)
    # caixa invisivel so-sombra: volumes dos vizinhos perto
    var sombra := Malha.new()
    for caixa in CAIXAS_SOMBRA:
        sombra.caixa(caixa[0], caixa[1])
    var no_sombra := _adicionar(sombra, null,
        "Backdrop_CaixaSombra", 40.0)
    no_sombra.cast_shadow = GeometryInstance3D \
        .SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _construir_nuvens() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261227
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()
    var uv := _regiao("nuvem")
    for i in 9:
        var centro := Vector3(rng.randf_range(-55, 55),
            rng.randf_range(24, 36), rng.randf_range(-55, 55))
        if centro.length() < 30.0:
            centro = centro.normalized() * 42.0 \
                + Vector3(0, 26, 0)
        var largura := rng.randf_range(8.0, 13.0)
        var altura := largura * 0.42
        var base := verts.size()
        for canto in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5],
                [-0.5, 0.5]]:
            verts.append(centro)
            normais.append(Vector3(canto[0] * largura,
                canto[1] * altura, 0))
            uvs.append(Vector2(
                uv.position.x + (canto[0] + 0.5) * uv.size.x,
                uv.position.y + (0.5 - canto[1]) * uv.size.y))
        indices.append_array([base, base + 1, base + 2,
            base, base + 2, base + 3])
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = normais
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = indices
    var malha := ArrayMesh.new()
    malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
        arrays)
    malha.surface_set_material(0, _mat_nuvem)
    _nuvens = MeshInstance3D.new()
    _nuvens.name = "Backdrop_Nuvens"
    _nuvens.mesh = malha
    _nuvens.cast_shadow = GeometryInstance3D \
        .SHADOW_CASTING_SETTING_OFF
    _nuvens.layers = BIT_EXTERIOR
    _nuvens.set_meta("leveza_bits", BIT_EXTERIOR)
    _nuvens.set_meta("backdrop_proto", true)
    _nuvens.extra_cull_margin = 90.0
    _exterior.grupo_direcao("sempre").add_child(_nuvens)
    _nos_b.append(_nuvens)


func _adicionar(m: Malha, material: Material, nome: String,
        margem: float) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = m.malha(material)
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = BIT_EXTERIOR
    mi.set_meta("leveza_bits", BIT_EXTERIOR)
    mi.set_meta("backdrop_proto", true)
    mi.extra_cull_margin = margem
    _exterior.grupo_direcao("sempre").add_child(mi)
    _nos_b.append(mi)
    return mi


func _criar_rotulo() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 8
    add_child(camada)
    _rotulo = Label.new()
    _rotulo.position = Vector2(14, 10)
    _rotulo.add_theme_font_size_override("font_size", 18)
    _rotulo.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.92))
    _rotulo.add_theme_color_override("font_outline_color",
        Color(0.12, 0.08, 0.14, 0.9))
    _rotulo.add_theme_constant_override("outline_size", 6)
    camada.add_child(_rotulo)


## true = B (backdrop, padrao), false = A (exterior antigo,
## so com flag). So visual: colisao/rota/placa do taxi fora.
func definir_estado_b(ligado_b: bool) -> void:
    _estado_b = ligado_b
    for no in _nos_b:
        (no as Node3D).visible = ligado_b
    if _exterior and _exterior.has_method("definir_proto_b"):
        _exterior.definir_proto_b(ligado_b)
    if _rotulo:
        _rotulo.text = "BACKDROP P1.3: " \
            + ("B backdrop" if ligado_b else "A atual") \
            + "  (F10 alterna)"


func estado_b() -> bool:
    return _estado_b


func _unhandled_input(event: InputEvent) -> void:
    if not _tem_a or _foto_dir != "" or get_tree().paused:
        return
    if event is InputEventKey:
        var tecla := event as InputEventKey
        if tecla.pressed and not tecla.echo \
                and tecla.keycode == KEY_F10 \
                and preload("res://modo_dev.gd").explicito():
            definir_estado_b(not _estado_b)
            print("BACKDROP_P13 estado=",
                "B" if _estado_b else "A")


func _process(delta: float) -> void:
    if _nuvens and _estado_b and not get_tree().paused:
        _nuvens.position.x += delta * 0.35
        if _nuvens.position.x > 70.0:
            _nuvens.position.x = -70.0


## P1.4: mesma tinta por horario do exterior vivo (manha
## fria, tarde quente, noite azulada) + chuva K30 escurecendo
## e dessaturando - so uniform/modulate, sem PNG por horario.
func aplicar_hora(hora: float, _quadro: Array) -> void:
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
        # chuva: escurece e puxa p/ cinza-azulado, casando com
        # o fog aproximado do aplicar_luz_chuva (K30)
        var cinza := (tinta.r + tinta.g + tinta.b) / 3.0
        var alvo := Color(cinza, cinza, cinza) \
            .lerp(Color(0.50, 0.55, 0.66), 0.55) \
            * lerpf(0.80, 0.55, chuva)
        tinta = tinta.lerp(alvo, clampf(chuva, 0.0, 1.0))
    if _mat_backdrop:
        _mat_backdrop.set_shader_parameter("tinta",
            Vector3(tinta.r, tinta.g, tinta.b))
        _mat_backdrop.set_shader_parameter("noite", noite)
    if _mat_nuvem:
        var tinta_nuvem := Color(1.0, 0.98, 0.96).lerp(
            Color(0.30, 0.34, 0.52), noite)
        if tarde > 0.0:
            tinta_nuvem = tinta_nuvem.lerp(
                Color(1.0, 0.78, 0.62), tarde * 0.55)
        if chuva > 0.0:
            tinta_nuvem = tinta_nuvem.lerp(
                Color(0.52, 0.56, 0.64), chuva * 0.8)
        _mat_nuvem.set_shader_parameter("tinta",
            Vector3(tinta_nuvem.r, tinta_nuvem.g,
                tinta_nuvem.b))
        _mat_nuvem.set_shader_parameter("noite", noite)
    if _mat_chao:
        var cor_chao := Color(1, 1, 1).lerp(
            Color(0.95, 0.82, 0.72), tarde * 0.8)
        cor_chao = cor_chao.lerp(Color(0.50, 0.56, 0.74), noite)
        if chuva > 0.0:
            # chao molhado: albedo mais escuro/frio (o sol ja
            # recua no pos-ajuste da chuva; sem tinta dupla)
            cor_chao = cor_chao.lerp(Color(0.62, 0.66, 0.74),
                chuva * 0.55)
        _mat_chao.albedo_color = cor_chao


func _tris_de(no: Node) -> int:
    var tris := 0
    var pilha: Array = [no]
    while not pilha.is_empty():
        var atual: Node = pilha.pop_back()
        pilha.append_array(atual.get_children())
        if atual is MeshInstance3D:
            var mi := atual as MeshInstance3D
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var arrays: Array = mi.mesh.surface_get_arrays(s)
                    var indices = arrays[Mesh.ARRAY_INDEX]
                    var verts = arrays[Mesh.ARRAY_VERTEX]
                    tris += (indices.size() if indices != null
                        else verts.size()) / 3
        elif atual is MultiMeshInstance3D:
            tris += (atual as MultiMeshInstance3D) \
                .multimesh.instance_count * 2
    return tris


func _medir() -> Dictionary:
    var tris_b := 0
    for no in _nos_b:
        tris_b += _tris_de(no)
    var proto: Node = _exterior.grupo_proto()
    var base: int = _exterior.draws_visiveis(
        ["sul", "oeste", "sempre"])  # exclui backdrop e proto
    return {
        "tris_b": tris_b,
        "tris_a_substituidos": _tris_de(proto) if proto else 0,
        "nos_b": _nos_b.size(),
        "draws_b": _nos_b.size(),  # incl. caixa-sombra (shadow)
        "draws_pior_moldura": base + _nos_b.size(),
        "janelas_pintadas": JANELAS_PINTADAS,
        "tem_a": _tem_a,
    }


func testar() -> Dictionary:
    var sombra_only := false
    for no in _nos_b:
        if (no as MeshInstance3D).cast_shadow == GeometryInstance3D \
                .SHADOW_CASTING_SETTING_SHADOWS_ONLY:
            sombra_only = true
    var antes := _estado_b
    var toggle_a := true
    var toggle_b := true
    if _tem_a:
        definir_estado_b(false)
        toggle_a = _exterior.grupo_proto().visible
        for no in _nos_b:
            toggle_a = toggle_a and not (no as Node3D).visible
        definir_estado_b(true)
        toggle_b = not _exterior.grupo_proto().visible
        definir_estado_b(antes)
    var limites: Node = _main.get_node_or_null("LimitesQuintal")
    # tinta/chuva sao so uniform: noite sobe e volta
    aplicar_hora(21.5, [])
    var noite_uniform: float = float(
        _mat_backdrop.get_shader_parameter("noite"))
    var direcao = _main.get("_direcao_luz")
    if direcao:
        aplicar_hora(float(direcao.hora_atual()), [])
    return {
        "atlas": _tex_atlas != null,
        "nos_b": _nos_b.size(),
        "sombra_only": sombra_only,
        "toggle_a": toggle_a,
        "toggle_b": toggle_b,
        "tem_a": _tem_a,
        "noite_uniform": noite_uniform,
        "placa_taxi": _main.find_child("PlacaTaxi", true,
            false) != null,
        "colisao_formas": limites.get_child_count()
            if limites else 0,
        "medidas": _medir(),
    }


# ---------- foto de validacao (A/B + giro + horarios) ----------

func _rodar_fotos() -> void:
    DirAccess.make_dir_recursive_absolute(_foto_dir)
    var diretor = _main.get("_diretor")
    if diretor:
        diretor.habilitado = false
        if diretor.has_method("cancelar"):
            diretor.cancelar()
    var logica = _main.get("_logica")
    if logica:
        logica.set_process(false)
    await get_tree().create_timer(0.8).timeout
    if _rotulo:
        _rotulo.visible = false
    for nome_hud in ["_ajuda", "_legenda", "_titulo", "_prompt"]:
        var hud = _main.get(nome_hud)
        if hud:
            hud.visible = false
    var fase_a = _main.get("_fase_a")
    if fase_a and fase_a.has_method("definir_celular_visivel"):
        fase_a.definir_celular_visivel(false)
    var hud_nova = _main.get("_hud_nova")
    if hud_nova and hud_nova.has_method("definir_visivel"):
        hud_nova.definir_visivel(false)
    var filho = _main.get("_filho")
    if filho and filho.has_method("definir_ativo"):
        filho.definir_ativo(false)
    var gato = _main.get("_gato")
    if gato and gato.has_method("definir_ativo"):
        gato.definir_ativo(false)
    var jogador = _main.get("_jogador")
    if jogador:
        jogador.set("deitada", false)
    var direcao = _main.get("_direcao_luz")
    if direcao:
        direcao.set_process(false)
    _main.set_process(false)
    # [nome, posicao da mae, alvo do olhar, 3a pessoa, hora]
    var vistas := [
        ["portaria", Vector3(-1.8, 0.15, 1.6),
            Vector3(-9.7, 2.0, -1.05), true, 10.0],
        ["giro_sul", Vector3(-4.4, 0.15, 4.6),
            Vector3(-3.6, 1.6, 9.5), true, 10.0],
        ["giro_leste", Vector3(-4.4, 0.15, 4.6),
            Vector3(4.0, 2.3, 0.2), true, 10.0],
        ["giro_norte", Vector3(-4.4, 0.15, 4.6),
            Vector3(-7.5, 1.9, -6.0), true, 10.0],
        ["janela_sala", Vector3(2.2, 0.15, -1.35),
            Vector3(0.4, 1.5, 7.0), false, 10.0],
        ["rua_sul", Vector3(-3.4, 0.15, 5.2),
            Vector3(2.0, 1.8, 12.0), true, 10.0],
        ["atras_casa", Vector3(12.5, 0.15, -3.0),
            Vector3(5.0, 3.0, -3.0), true, 10.0],
    ]
    for vista in vistas:
        if _tem_a:
            await _fotografar(jogador, direcao, vista, false)
        await _fotografar(jogador, direcao, vista, true)
    # giro 360 parado no meio da area comum (8 angulos, B)
    for i in 8:
        var ang := TAU * float(i) / 8.0
        var alvo := Vector3(-4.4, 0.15, 4.6) + Vector3(
            sin(ang) * 8.0, 1.7, cos(ang) * 8.0)
        await _fotografar(jogador, direcao,
            ["giro360_%d" % (i * 45), Vector3(-4.4, 0.15, 4.6),
                alvo, true, 10.0], true)
    # tinta 8h/17h30/21h30 + chuva, mesmo angulo (B)
    for hora in [8.0, 17.5, 21.5]:
        await _fotografar(jogador, direcao,
            ["portaria_%s" % str(hora).replace(".", "h"),
                Vector3(-1.8, 0.15, 1.6),
                Vector3(-9.7, 2.0, -1.05), true, hora], true)
    var onda2 = logica.get("_onda2") if logica else null
    if onda2 and onda2.has_method("forcar_chuva"):
        onda2.forcar_chuva(1)
        await _fotografar(jogador, direcao,
            ["portaria_chuva", Vector3(-1.8, 0.15, 1.6),
                Vector3(-9.7, 2.0, -1.05), true, 10.0], true)
        await _fotografar(jogador, direcao,
            ["giro_sul_chuva", Vector3(-4.4, 0.15, 4.6),
                Vector3(-3.6, 1.6, 9.5), true, 10.0], true)
        onda2.forcar_chuva(-1)
    definir_estado_b(true)
    print("BACKDROP_FOTO_FIM dir=", _foto_dir)
    get_tree().quit()


func _fotografar(jogador, direcao, vista: Array,
        ligado_b: bool) -> void:
    definir_estado_b(ligado_b)
    jogador.definir_visao(bool(vista[3]), true)
    var modelo = jogador.get("modelo")
    if modelo:
        modelo.visible = bool(vista[3])
    jogador.ir_para(vista[1], vista[2])
    await get_tree().create_timer(0.7).timeout
    if direcao:
        direcao.aplicar_hora(float(vista[4]))
    var logica = _main.get("_logica")
    var onda2 = logica.get("_onda2") if logica else null
    if onda2 and onda2.has_method("aplicar_luz_chuva"):
        onda2.aplicar_luz_chuva()
    aplicar_hora(float(vista[4]), [])
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var img := get_viewport().get_texture().get_image()
    var rotulo: String = ("B_" if ligado_b else "A_") + vista[0]
    var caminho := _foto_dir.path_join(rotulo + ".png")
    var erro := img.save_png(caminho)
    print("BACKDROP_FOTO ", rotulo, " erro=", erro,
        " draw_calls=", int(Performance.get_monitor(
            Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
        " primitivas=", int(Performance.get_monitor(
            Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
        " vram_mb=", snappedf(float(Performance.get_monitor(
            Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0,
            0.01))
