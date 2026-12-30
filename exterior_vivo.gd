extends Node3D
## Fase I (Lista 2) I1-I5 — exterior vivo + condominio como
## moldura. Diorama visto por janela/porta/menu, nada de cidade
## aberta nem interior vizinho.
##
## Orcamento duro do exterior inteiro: <=30 mil tris,
## <=25-35 draw calls visiveis, <=7 materiais, particulas
## ambientes compartilhando o teto de 60 com o interior
## (beleza_visual baixou de 56 p/ 44; aqui entram 12 folhas),
## 1 luz com sombra (o Sol existente; nenhum omni novo).
##
## Como cabe: geometria em codigo mesclada por DIRECAO
## (sul/norte/oeste/leste + sempre) e por tipo de material,
## cor no vertex color (AO falso pintado na base de cada
## caixa). Grupo de direcao atras da parede e desligado pelo
## comodo da camera (complementa o corte por camada da G5:
## tudo aqui mora na camada "exterior", bit 256, via meta
## leveza_bits p/ a classificacao da leveza nao reclassificar
## pelo AABB). Janelas emissivas em MultiMesh por direcao
## (200-400 quads, acendem a noite subindo o uniform `noite`
## do pacote de hora do direcao_luz.aplicar_hora).
##
## Materiais no B (P1.3): unificado (pastel/folhagem/
## emissivo/janela por modo), alpha (poca/vidro), pastel
## (particulas) + atlas/chao/nuvem do backdrop = 6. Os
## antigos (folhagem/emissivo/janelas/nuvem-esfera) so
## existem no lado A gerado por flag.
##
## Ligacao: main._criar_fase_i_pre() ANTES da fusao G6, porque
## aqui o exterior antigo (exterior.glb) e a cerca viva
## oeste/sul sao escondidos antes de fundir — senao a fusao
## ressuscitaria os dois. --exterior-off desliga a fase p/ A/B
## (exterior antigo continua, como antes da Fase I).
##
## P1.3 (B aprovado pelo Lukas, padrao): o fundo das 4
## direcoes virou backdrop pre-renderizado (backdrop_
## prototipo.gd, atlas unico) e o estatico que fica 3D
## consolidou em 3 malhas (sombra/opaco/alpha, shader
## unificado por modo no UV) - pior moldura <=16 draws com
## carros/gato/placas/janelas vivos (D0). Pecas substituidas
## (vizinhos, arvores, canteiro, chao/rua pintados, nuvens-
## esfera, placas Label3D) so geram com --backdrop-prototipo
## ou --exterior-a (grupo Exterior_proto_oculto, F10 alterna
## A/B; caminho de volta barato). Colisao, rota/spawn da
## visita, placa do taxi e sombra de dentro intactos
## (caixa so-sombra nos volumes perto, no modulo backdrop).

const BIT_EXTERIOR := 256
const DIRECOES := ["sul", "norte", "oeste", "leste", "sempre"]
## comodo da camera -> direcoes que a moldura dele alcanca
const DIRECOES_COMODO := {
    "sala": ["sul", "oeste", "sempre"],
    "cozinha": ["norte", "oeste", "sempre"],
    "quarto_principal": ["norte", "leste", "sempre"],
    "quarto_2": ["sul", "leste", "sempre"],
    "corredor": [], "banheiro": [],
}
const PARTICULAS_EXTERIOR := 12

# paleta pastel do bairro (F5: quente domina, acento pontua)
const PASTEIS := [
    Color(0.96, 0.85, 0.72), Color(0.94, 0.76, 0.70),
    Color(0.80, 0.88, 0.80), Color(0.76, 0.84, 0.92),
    Color(0.95, 0.88, 0.62), Color(0.88, 0.78, 0.88),
    Color(0.92, 0.80, 0.66), Color(0.82, 0.90, 0.88),
]
const TELHA := Color(0.72, 0.42, 0.32)
const CONCRETO := Color(0.78, 0.76, 0.72)
const ASFALTO := Color(0.32, 0.32, 0.36)
const GRAMA := Color(0.54, 0.72, 0.44)
const VERDE_ESCURO := Color(0.28, 0.52, 0.30)
const BRANCO := Color(0.97, 0.96, 0.93)

var _main
var _rng := RandomNumberGenerator.new()
var _grupos := {}       # direcao -> Node3D
var _construtores := {} # "dir|tipo" -> Mesclador
var _janelas := {}      # direcao -> [[Transform3D, Color]]
var _materiais := {}    # nome -> Material (7 no total)
var _shaders_noite: Array = []  # ShaderMaterial com uniform noite
var _carros: Array = []  # {no, velocidade, x_min, x_max}
var _nuvens: Node3D
var _passaros: Node3D
var _gato_muro: Node3D
var _fechamento: MeshInstance3D
var _particulas: GPUParticles3D
var _noite := 0.0
var _hora := 10.0
var _proto := false       # gerar lado A (flag A/B ou --exterior-a)
var _grupo_proto: Node3D  # pecas substituidas (lado A do A/B)
var _placas: Array = []   # registro p/ placas pintadas (P1.3)
var _tempo_poll := 1.0
var _tempo_passaros := 18.0
var _stats := {}


## Mesclador de geometria com vertex color: caixas, cilindros,
## cones, esferas baixas e quads viram 1 superficie so.
class Mesclador:
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var cores := PackedColorArray()
    var uvs := PackedVector2Array()  # x = modo do shader unif.
    var indices := PackedInt32Array()

    func tris() -> int:
        return indices.size() / 3

    func _v(p: Vector3, n: Vector3, cor: Color) -> void:
        verts.append(p)
        normais.append(n)
        cores.append(cor)
        uvs.append(Vector2.ZERO)  # modo entra na fusao (P1.3)

    func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
            cor: Color, cor_baixo := -1.0) -> void:
        var n := (b - a).cross(d - a).normalized()
        var base := verts.size()
        var pontos := [a, b, c, d]
        for i in 4:
            var cc := cor
            if cor_baixo >= 0.0:
                # AO falso: escurece perto do chao da peca
                var t := clampf((pontos[i].y - cor_baixo) / 1.6,
                    0.0, 1.0)
                var f := lerpf(0.72, 1.0, t)
                cc = Color(cor.r * f, cor.g * f, cor.b * f, cor.a)
            _v(pontos[i], n, cc)
        indices.append_array([base, base + 1, base + 2,
            base, base + 2, base + 3])

    ## Caixa alinhada aos eixos; `ao` escurece a base.
    func caixa(centro: Vector3, tamanho: Vector3, cor: Color,
            ao := true) -> void:
        var h := tamanho * 0.5
        var x0 := centro.x - h.x
        var x1 := centro.x + h.x
        var y0 := centro.y - h.y
        var y1 := centro.y + h.y
        var z0 := centro.z - h.z
        var z1 := centro.z + h.z
        var base_ao := y0 if ao else -1.0
        _quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1),
            Vector3(x1, y1, z1), Vector3(x0, y1, z1), cor, base_ao)
        _quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0),
            Vector3(x0, y1, z0), Vector3(x1, y1, z0), cor, base_ao)
        _quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0),
            Vector3(x1, y1, z0), Vector3(x1, y1, z1), cor, base_ao)
        _quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1),
            Vector3(x0, y1, z1), Vector3(x0, y1, z0), cor, base_ao)
        _quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1),
            Vector3(x1, y1, z0), Vector3(x0, y1, z0), cor)
        _quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0),
            Vector3(x1, y0, z1), Vector3(x0, y0, z1), cor)

    ## Caixa girada no Y (carro, banco, telhado de ponto).
    func caixa_yaw(centro: Vector3, tamanho: Vector3,
            cor: Color, yaw: float) -> void:
        var antes_v := verts.size()
        caixa(Vector3.ZERO, tamanho, cor, false)
        var base := Basis(Vector3.UP, yaw)
        for i in range(antes_v, verts.size()):
            verts[i] = centro + base * verts[i]
            normais[i] = (base * normais[i]).normalized()

    ## Quad solto (varal, placa de papel, poca, vidro).
    func quad(centro: Vector3, direita: Vector3, cima: Vector3,
            cor: Color) -> void:
        _quad(centro - direita - cima, centro + direita - cima,
            centro + direita + cima, centro - direita + cima, cor)

    func disco(centro: Vector3, raio: Vector2, cor: Color,
            segmentos := 14) -> void:
        var centro_cor := cor
        var borda_cor := cor
        borda_cor.a = 0.0
        for i in segmentos:
            var a0 := TAU * float(i) / segmentos
            var a1 := TAU * float(i + 1) / segmentos
            var p0 := centro + Vector3(cos(a0) * raio.x, 0,
                sin(a0) * raio.y)
            var p1 := centro + Vector3(cos(a1) * raio.x, 0,
                sin(a1) * raio.y)
            var base := verts.size()
            _v(centro, Vector3.UP, centro_cor)
            _v(p0, Vector3.UP, borda_cor)
            _v(p1, Vector3.UP, borda_cor)
            indices.append_array([base, base + 2, base + 1])

    func cilindro(centro: Vector3, raio: float, altura: float,
            cor: Color, segmentos := 10) -> void:
        var y0 := centro.y - altura * 0.5
        var y1 := centro.y + altura * 0.5
        for i in segmentos:
            var a0 := TAU * float(i) / segmentos
            var a1 := TAU * float(i + 1) / segmentos
            var p0 := centro + Vector3(cos(a0) * raio, 0,
                sin(a0) * raio)
            var p1 := centro + Vector3(cos(a1) * raio, 0,
                sin(a1) * raio)
            _quad(Vector3(p1.x, y0, p1.z), Vector3(p0.x, y0, p0.z),
                Vector3(p0.x, y1, p0.z), Vector3(p1.x, y1, p1.z),
                cor, y0)
            var base := verts.size()
            _v(Vector3(centro.x, y1, centro.z), Vector3.UP, cor)
            _v(Vector3(p0.x, y1, p0.z), Vector3.UP, cor)
            _v(Vector3(p1.x, y1, p1.z), Vector3.UP, cor)
            indices.append_array([base, base + 2, base + 1])

    func cilindro_z(centro: Vector3, raio: float,
            altura: float, cor: Color, segmentos := 9) -> void:
        for i in segmentos:
            var a0 := TAU * float(i) / segmentos
            var a1 := TAU * float(i + 1) / segmentos
            var p0 := centro + Vector3(cos(a0) * raio,
                sin(a0) * raio, -altura * 0.5)
            var p1 := centro + Vector3(cos(a1) * raio,
                sin(a1) * raio, -altura * 0.5)
            var d := Vector3(0, 0, altura)
            _quad(p0, p1, p1 + d, p0 + d, cor)
            var base := verts.size()
            _v(centro + d * 0.5, Vector3(0, 0, 1), cor)
            _v(p0 + d, Vector3(0, 0, 1), cor)
            _v(p1 + d, Vector3(0, 0, 1), cor)
            indices.append_array([base, base + 1, base + 2])

    func cone(centro: Vector3, raio: float, altura: float,
            cor: Color, segmentos := 8) -> void:
        var y0 := centro.y - altura * 0.5
        var topo := Vector3(centro.x, centro.y + altura * 0.5,
            centro.z)
        for i in segmentos:
            var a0 := TAU * float(i) / segmentos
            var a1 := TAU * float(i + 1) / segmentos
            var p0 := Vector3(centro.x + cos(a0) * raio, y0,
                centro.z + sin(a0) * raio)
            var p1 := Vector3(centro.x + cos(a1) * raio, y0,
                centro.z + sin(a1) * raio)
            var n := (p1 - p0).cross(topo - p0).normalized()
            var base := verts.size()
            _v(p1, n, cor.darkened(0.12))
            _v(p0, n, cor.darkened(0.12))
            _v(topo, n, cor)
            indices.append_array([base, base + 1, base + 2])

    func esfera(centro: Vector3, raio: Vector3, cor: Color,
            peso_vento := 0.0, aneis := 4, setores := 8) -> void:
        for r in aneis:
            var t0 := PI * float(r) / aneis
            var t1 := PI * float(r + 1) / aneis
            for s in setores:
                var a0 := TAU * float(s) / setores
                var a1 := TAU * float(s + 1) / setores
                var pontos: Array = []
                for par in [[t0, a0], [t0, a1], [t1, a1], [t1, a0]]:
                    var dir := Vector3(
                        sin(par[0]) * cos(par[1]), cos(par[0]),
                        sin(par[0]) * sin(par[1]))
                    pontos.append([centro + Vector3(
                        dir.x * raio.x, dir.y * raio.y,
                        dir.z * raio.z), dir])
                var base := verts.size()
                for par in pontos:
                    var cc := cor
                    if peso_vento > 0.0:
                        # alpha = peso do vento (topo balanca)
                        cc.a = clampf(0.5 + par[1].y * 0.5, 0.0, 1.0) \
                            * peso_vento
                    _v(par[0], par[1], cc)
                indices.append_array([base, base + 1, base + 2,
                    base, base + 2, base + 3])

    func malha(material: Material) -> ArrayMesh:
        var arrays: Array = []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = verts
        arrays[Mesh.ARRAY_NORMAL] = normais
        arrays[Mesh.ARRAY_COLOR] = cores
        arrays[Mesh.ARRAY_TEX_UV] = uvs
        arrays[Mesh.ARRAY_INDEX] = indices
        var m := ArrayMesh.new()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        m.surface_set_material(0, material)
        return m


func setup(main) -> void:
    _main = main
    _rng.seed = 20261227  # bairro deterministico (A/B estavel)
    var args := OS.get_cmdline_user_args()
    _proto = args.has("--backdrop-prototipo") \
        or args.has("--exterior-a")
    _criar_materiais()
    for dir in DIRECOES:
        var grupo := Node3D.new()
        grupo.name = "Exterior_" + dir
        add_child(grupo)
        _grupos[dir] = grupo
        _janelas[dir] = []
    if _proto:
        _grupo_proto = Node3D.new()
        _grupo_proto.name = "Exterior_proto_oculto"
        add_child(_grupo_proto)
        _janelas["proto"] = []
    _esconder_exterior_antigo()
    _condominio()
    _rua_sul()
    _camadas_diorama()
    _ceu_vivo()
    _fechar_construtores()
    _criar_janelas()
    _criar_carros_e_gato()
    _criar_fechamento_terreo()
    _criar_particulas()
    # pacote de hora (I1): direcao_luz chama a cada aplicar_hora
    var direcao = main.get("_direcao_luz")
    if direcao and direcao.has_method("registrar_ouvinte_hora"):
        direcao.registrar_ouvinte_hora(aplicar_hora)
        aplicar_hora(float(direcao.hora_atual()), [])
    _atualizar_direcoes(true)
    _medir_stats()
    print("EXTERIOR_I ", JSON.stringify(_stats))


# ---------- materiais ----------

func _shader(codigo: String, nome: String) -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = codigo
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.resource_name = nome
    _shaders_noite.append(mat)
    return mat


func _criar_materiais() -> void:
    var pastel := StandardMaterial3D.new()
    pastel.resource_name = "Exterior_Pastel"
    pastel.vertex_color_use_as_albedo = true
    pastel.roughness = 0.92
    _materiais["pastel"] = pastel
    # P1.3: shader unificado do estatico consolidado. Modo no
    # UV.x: 0 pastel sombreado, 1 folhagem/varal (vento, peso
    # no alpha da cor), 2 emissivo (alpha = modo da luz),
    # 3 janela do terreo (alpha = limiar de acender). Um
    # material so = malha estatica inteira num draw.
    _materiais["unificado"] = _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform float chuva : hint_range(0.0, 1.0) = 0.0;
varying vec4 cor_v;
varying float modo_v;
void vertex() {
    cor_v = COLOR;
    modo_v = UV.x;
    if (modo_v > 0.5 && modo_v < 1.5) {
        vec4 mundo = MODEL_MATRIX * vec4(VERTEX, 1.0);
        float fase = mundo.x * 0.7 + mundo.z * 0.9;
        float balanco = sin(TIME * 1.6 + fase) * 0.05
            + sin(TIME * 3.1 + fase * 1.7) * 0.02;
        VERTEX.x += balanco * COLOR.a;
        VERTEX.z += balanco * 0.6 * COLOR.a;
    }
}
void fragment() {
    if (modo_v < 0.5) {
        ALBEDO = cor_v.rgb;
        ROUGHNESS = 0.92;
    } else if (modo_v < 1.5) {
        ALBEDO = cor_v.rgb * mix(1.0, 0.45, noite)
            * mix(1.0, 0.82, chuva);
        ROUGHNESS = 1.0;
    } else if (modo_v < 2.5) {
        float forca = 0.25;
        if (cor_v.a > 0.9) {
            forca = mix(0.3, 2.2, noite);
        } else if (cor_v.a > 0.62) {
            forca = mix(0.85, 1.6, noite);
        } else if (cor_v.a > 0.38) {
            forca = step(0.55, fract(TIME * 0.45)) * 2.4 + 0.08;
        } else {
            forca = 0.92 * mix(1.0, 0.62, noite);
        }
        ALBEDO = vec3(0.0);
        EMISSION = cor_v.rgb * forca;
        ROUGHNESS = 1.0;
    } else {
        float acesa = step(cor_v.a, noite * 0.85);
        vec3 dia = vec3(0.42, 0.55, 0.68)
            * (0.8 + cor_v.r * 0.35);
        ALBEDO = mix(dia, vec3(0.0), acesa);
        EMISSION = cor_v.rgb * 1.9 * acesa;
        ROUGHNESS = 0.4;
    }
}
""", "Exterior_Unificado")
    # janelas: cor da instancia = tom quente + limiar de acender
    _materiais["janelas"] = _shader("""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
varying vec4 cor_inst;
void vertex() { cor_inst = COLOR; }
void fragment() {
    float acesa = step(cor_inst.a, noite * 0.85);
    vec3 dia = vec3(0.42, 0.55, 0.68) * (0.8 + cor_inst.r * 0.35);
    vec3 luz = cor_inst.rgb * 1.9;
    ALBEDO = mix(dia, luz, acesa);
}
""", "Exterior_Janelas")
    # folhagem e varal: vento no vertice, peso no alpha da cor
    _materiais["folhagem"] = _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
varying vec4 cor_v;
void vertex() {
    cor_v = COLOR;
    vec4 mundo = MODEL_MATRIX * vec4(VERTEX, 1.0);
    float fase = mundo.x * 0.7 + mundo.z * 0.9;
    float balanco = sin(TIME * 1.6 + fase) * 0.05
        + sin(TIME * 3.1 + fase * 1.7) * 0.02;
    VERTEX.x += balanco * COLOR.a;
    VERTEX.z += balanco * 0.6 * COLOR.a;
}
void fragment() {
    ALBEDO = cor_v.rgb * mix(1.0, 0.45, noite);
    ROUGHNESS = 1.0;
}
""", "Exterior_Folhagem")
    _materiais["nuvem"] = _shader("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tinta : source_color = vec3(1.0, 0.98, 0.96);
varying vec4 cor_v;
void vertex() { cor_v = COLOR; }
void fragment() {
    ALBEDO = tinta * cor_v.rgb;
    ALPHA = cor_v.a * mix(0.88, 0.35, noite);
}
""", "Exterior_Nuvem")
    # alpha: poca de luz, vidro da portaria, blob de carro/gato
    _materiais["alpha"] = _shader("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform float chuva : hint_range(0.0, 1.0) = 0.0;
varying vec4 cor_v;
void vertex() { cor_v = COLOR; }
void fragment() {
    ALBEDO = cor_v.rgb;
    // poca de poste acende a noite e na chuva (P1.4)
    ALPHA = cor_v.a * mix(0.4, 1.0, max(noite, chuva * 0.75));
}
""", "Exterior_Alpha")
    # emissivo: alpha da cor = modo (1 poste/farol a noite,
    # 0.5 antena piscando, 0.75 placa sempre acesa)
    _materiais["emissivo"] = _shader("""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
varying vec4 cor_v;
void vertex() { cor_v = COLOR; }
void fragment() {
    float forca = 0.25;
    if (cor_v.a > 0.9) {
        forca = mix(0.3, 2.2, noite);
    } else if (cor_v.a > 0.62) {
        forca = mix(0.85, 1.6, noite);
    } else if (cor_v.a > 0.38) {
        forca = step(0.55, fract(TIME * 0.45)) * 2.4 + 0.08;
    } else {
        forca = 0.92 * mix(1.0, 0.62, noite);
    }
    ALBEDO = cor_v.rgb * forca;
}
""", "Exterior_Emissivo")
    # 7o material: o das placas Label3D (contado no orcamento)
    _materiais["placa"] = null


# ---------- construtores por direcao/tipo ----------

func _c(dir: String, tipo: String) -> Mesclador:
    var chave := dir + "|" + tipo
    if not _construtores.has(chave):
        _construtores[chave] = Mesclador.new()
    return _construtores[chave]


func _sombra(dir: String) -> Mesclador:
    return _c(dir, "sombra")


func _pastel(dir: String) -> Mesclador:
    return _c(dir, "pastel")


## P1.3: peca substituida pelo backdrop so gera no lado A
## (flag); no B padrao vai p/ "descarta" e nem entra na cena.
func _dir_proto(_dir: String) -> String:
    return "proto" if _proto else "descarta"


func _janela(dir: String, pos: Vector3, yaw: float,
        largura := 0.9, altura := 1.1) -> void:
    # rng consumido igual nos dois lados (A/B deterministico);
    # no B a janela e pintada no backdrop + camada UV2
    var tom := Color(_rng.randf_range(0.95, 1.0),
        _rng.randf_range(0.72, 0.85), _rng.randf_range(0.42, 0.58),
        _rng.randf())
    if not _proto:
        return
    var base := Basis(Vector3.UP, yaw).scaled(
        Vector3(largura, altura, 1.0))
    _janelas["proto"].append([Transform3D(base, pos), tom])


## Janela do terreo sem vao (quarto 2 sul, oeste): quad no
## estatico unificado (modo 3), acende com o uniform noite.
func _janela_terreo(pos: Vector3, yaw: float,
        largura: float, altura: float) -> void:
    var tom := Color(_rng.randf_range(0.95, 1.0),
        _rng.randf_range(0.72, 0.85), _rng.randf_range(0.42, 0.58),
        _rng.randf())
    if _proto:
        _janela("proto", pos, yaw, largura, altura)
        return
    var direita := Basis(Vector3.UP, yaw) * Vector3.RIGHT
    _c("sempre", "janela").quad(pos, direita * largura * 0.5,
        Vector3(0, altura * 0.5, 0), tom)


func _placa(dir: String, texto: String, pos: Vector3,
        yaw: float, tamanho := 64) -> void:
    # fonte unica (64) p/ todas as placas: tamanho vira
    # pixel_size. Font_size variado gerava um atlas de fonte
    # por placa (+9,7 MB de textura medidos no A/B da sala);
    # com fonte unica o atlas e compartilhado. Fundo claro
    # mesclado no emissivo (sem draw novo) p/ a placa ler de
    # longe e nao flutuar sobre a parede clara.
    var escala := 0.006 * float(tamanho) / 64.0
    var base := Basis(Vector3.UP, yaw)
    var largura := float(texto.length()) * 64.0 * escala * 0.36
    # P1.3: registro p/ a placa pintada no atlas (backdrop);
    # Label3D + fundo emissivo so no lado A (1 draw por placa)
    _placas.append({"texto": texto, "pos": pos, "yaw": yaw,
        "largura": largura * 2.0, "altura": 64.0 * escala})
    if not _proto:
        return
    _c("proto", "emissivo").quad(
        pos - base * Vector3(0, 0, 0.025),
        base * Vector3(largura, 0, 0),
        Vector3(0, 64.0 * escala * 0.62, 0),
        Color(0.99, 0.95, 0.88, 0.75))
    var rotulo := Label3D.new()
    rotulo.name = "Placa_" + texto.replace(" ", "_")
    rotulo.text = texto
    rotulo.font_size = 64
    rotulo.pixel_size = escala
    rotulo.modulate = Color(0.30, 0.16, 0.12)
    rotulo.outline_size = 10
    rotulo.outline_modulate = Color(0.99, 0.95, 0.88, 0.95)
    rotulo.position = pos
    rotulo.rotation.y = yaw
    rotulo.double_sided = false  # verso nao le espelhado
    rotulo.layers = BIT_EXTERIOR
    rotulo.set_meta("leveza_bits", BIT_EXTERIOR)
    _grupo_proto.add_child(rotulo)


## P1.3: consolida os construtores por direcao/tipo em 3
## malhas estaticas (sombra que projeta / opaco unificado /
## alpha) no grupo "sempre" - a camada exterior ja corta por
## comodo (leveza G5) e tris sao poucos; direcao atras da
## parede nao paga draw nenhum a mais. Lado A (proto) mantem
## as malhas por tipo com os materiais antigos.
func _fechar_construtores() -> void:
    var modo_do_tipo := {"sombra": 0.0, "pastel": 0.0,
        "folhagem": 1.0, "emissivo": 2.0, "janela": 3.0}
    var material_proto := {
        "sombra": "pastel", "pastel": "pastel",
        "folhagem": "folhagem", "emissivo": "emissivo",
        "alpha": "alpha", "janela": "pastel",
    }
    var fundidos := {"sombra": Mesclador.new(),
        "opaco": Mesclador.new(), "alpha": Mesclador.new()}
    for chave in _construtores:
        var partes: PackedStringArray = chave.split("|")
        var dir: String = partes[0]
        var tipo: String = partes[1]
        var construtor: Mesclador = _construtores[chave]
        if construtor.tris() == 0 or dir == "descarta":
            continue
        if dir == "proto":
            var mi := MeshInstance3D.new()
            mi.name = "Diorama_proto_" + tipo
            mi.mesh = construtor.malha(
                _materiais[material_proto[tipo]])
            mi.cast_shadow = GeometryInstance3D \
                .SHADOW_CASTING_SETTING_ON if tipo == "sombra" \
                else GeometryInstance3D \
                .SHADOW_CASTING_SETTING_OFF
            mi.layers = BIT_EXTERIOR
            mi.set_meta("leveza_bits", BIT_EXTERIOR)
            mi.extra_cull_margin = 90.0
            _grupo_proto.add_child(mi)
            continue
        var destino: Mesclador = fundidos["sombra"] \
            if tipo == "sombra" else fundidos["alpha"] \
            if tipo == "alpha" else fundidos["opaco"]
        var base := destino.verts.size()
        destino.verts.append_array(construtor.verts)
        destino.normais.append_array(construtor.normais)
        destino.cores.append_array(construtor.cores)
        var modo: float = modo_do_tipo.get(tipo, 0.0)
        for k in construtor.verts.size():
            destino.uvs.append(Vector2(modo, 0.0))
        for indice in construtor.indices:
            destino.indices.append(base + indice)
    for nome in fundidos:
        var construtor: Mesclador = fundidos[nome]
        if construtor.tris() == 0:
            continue
        var mi := MeshInstance3D.new()
        mi.name = "Estatico_" + nome
        mi.mesh = construtor.malha(_materiais["alpha"] \
            if nome == "alpha" else _materiais["unificado"])
        mi.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_ON if nome == "sombra" \
            else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mi.layers = BIT_EXTERIOR
        mi.set_meta("leveza_bits", BIT_EXTERIOR)
        mi.extra_cull_margin = 90.0
        _grupos["sempre"].add_child(mi)


## Janelas MultiMesh so no lado A; no B sao pintadas no
## backdrop (camada UV2 acendendo com o uniform noite).
func _criar_janelas() -> void:
    if not _proto:
        return
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE
    quad.material = _materiais["janelas"]
    var lista: Array = _janelas["proto"]
    if lista.is_empty():
        return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.mesh = quad
    mm.instance_count = lista.size()
    for i in lista.size():
        mm.set_instance_transform(i, lista[i][0])
        mm.set_instance_color(i, lista[i][1])
    var mmi := MultiMeshInstance3D.new()
    mmi.name = "Janelas_proto"
    mmi.multimesh = mm
    mmi.cast_shadow = GeometryInstance3D \
        .SHADOW_CASTING_SETTING_OFF
    mmi.layers = BIT_EXTERIOR
    mmi.set_meta("leveza_bits", BIT_EXTERIOR)
    mmi.extra_cull_margin = 90.0
    _grupo_proto.add_child(mmi)


## Exterior antigo e cerca oeste/sul somem ANTES da fusao G6
## (main chama setup antes de _criar_fase_g). Colisao do
## quintal vira muro do condominio com portao na portaria;
## leste/norte mantem a cerca viva original.
func _esconder_exterior_antigo() -> void:
    var antigo: Node = _main.get_node_or_null("Exterior")
    if antigo:
        var pilha: Array = [antigo]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            pilha.append_array(no.get_children())
            if no is MeshInstance3D:
                (no as MeshInstance3D).visible = false
    for filho in _main.get_children():
        if filho is MeshInstance3D and "CercaViva" in filho.name:
            var mi := filho as MeshInstance3D
            if mi.position.x < -4.0 or mi.position.z > 3.0:
                # oeste/sul: vira condominio. Remove de verdade:
                # a fusao G6 coleta filhos MeshInstance do main
                # sem checar visible e ressuscitaria a cerca
                _main.remove_child(mi)
                mi.queue_free()
    var limites: Node = _main.get_node_or_null("LimitesQuintal")
    if limites:
        # ordem de criacao no main: oeste, sul, leste, norte
        var formas := limites.get_children()
        for i in [0, 1]:
            if i < formas.size():
                formas[i].queue_free()
        var corpo := limites as StaticBody3D
        # muro oeste com vao do portao (z -1.75..-0.35)
        _colisao(corpo, Vector3(-9.7, 0.9, -4.15),
            Vector3(0.4, 1.8, 4.7))
        _colisao(corpo, Vector3(-9.7, 0.9, 3.15),
            Vector3(0.4, 1.8, 7.3))
        _colisao(corpo, Vector3(-9.7, 2.6, -1.05),
            Vector3(0.4, 1.4, 1.4))  # verga do portao
        # muro sul (rua nao e jogavel; visita vem da portaria)
        _colisao(corpo, Vector3(0.4, 0.9, 6.8),
            Vector3(20.2, 1.8, 0.4))
        # guarita e quadro da area comum (bancos antigos sairam
        # no K9: pracinha tem bancos alinhados com colisao dela)
        _colisao(corpo, Vector3(-8.9, 1.1, 0.55),
            Vector3(1.5, 2.2, 1.5))
        _colisao(corpo, Vector3(-9.45, 1.0, 3.4),
            Vector3(0.25, 2.0, 1.6))


func _colisao(corpo: StaticBody3D, centro: Vector3,
        tamanho: Vector3) -> void:
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = tamanho
    forma.shape = caixa
    forma.position = centro
    corpo.add_child(forma)


# ---------- I5: condominio como moldura ----------

func _condominio() -> void:
    _bloco_da_mae()
    _portaria_e_corredor()
    _area_comum()


## O bloco da mae: terreo e o apartamento jogavel; os dois
## andares de cima sao fachada (janela/varanda/AC), sem
## interior vizinho. Telhado, caixa d'agua e antena no topo.
func _bloco_da_mae() -> void:
    var cor := Color(0.97, 0.87, 0.76)
    var faixa := Color(0.78, 0.45, 0.40)
    # casca externa do terreo: de longe o interior nao desenha
    # (G5) e o bloco nao pode flutuar; vaos da janela da sala
    # e da porta sao reais p/ nao tapar a vista de dentro
    var terreo := Color(0.93, 0.83, 0.70)
    # rodape escuro do terreo: ancora o bloco no chao de longe
    # (sem ele a casca clara lia como predio flutuando)
    _sombra("sul").caixa(Vector3(5.0, 0.22, 0.10),
        Vector3(10.1, 0.44, 0.16), Color(0.55, 0.40, 0.32), false)
    _sombra("oeste").caixa(Vector3(-0.10, 0.22, -3.0),
        Vector3(0.16, 0.44, 6.1), Color(0.52, 0.38, 0.30), false)
    _sombra("sul").caixa(Vector3(0.45, 1.45, 0.06),
        Vector3(0.9, 2.9, 0.12), terreo)
    _sombra("sul").caixa(Vector3(6.75, 1.45, 0.06),
        Vector3(6.5, 2.9, 0.12), terreo)
    _sombra("sul").caixa(Vector3(2.2, 0.37, 0.06),
        Vector3(2.6, 0.75, 0.12), terreo, false)
    _sombra("sul").caixa(Vector3(2.2, 2.67, 0.06),
        Vector3(2.6, 0.45, 0.12), terreo, false)
    _sombra("oeste").caixa(Vector3(-0.06, 1.45, -3.75),
        Vector3(0.12, 2.9, 4.5), terreo.darkened(0.03))
    _sombra("oeste").caixa(Vector3(-0.06, 1.45, -0.3),
        Vector3(0.12, 2.9, 0.6), terreo.darkened(0.03))
    _sombra("oeste").caixa(Vector3(-0.06, 2.55, -1.05),
        Vector3(0.12, 0.7, 0.9), terreo.darkened(0.03), false)
    # janelas do terreo que nao sao vao (quarto 2 sul)
    _janela_terreo(Vector3(7.8, 1.6, 0.13), 0.0, 1.2, 1.2)
    _janela_terreo(Vector3(-0.13, 1.7, -4.6), -PI / 2.0, 1.0, 1.0)
    # fachada sul (janela da sala) e oeste (porta)
    _sombra("sul").caixa(Vector3(5.0, 5.55, 0.10),
        Vector3(10.7, 5.5, 0.45), cor)
    _sombra("oeste").caixa(Vector3(-0.10, 5.55, -3.0),
        Vector3(0.45, 5.5, 6.7), cor.darkened(0.04))
    _pastel("leste").caixa(Vector3(10.10, 5.55, -3.0),
        Vector3(0.45, 5.5, 6.7), cor.darkened(0.08))
    _pastel("norte").caixa(Vector3(5.0, 5.55, -6.10),
        Vector3(10.7, 5.5, 0.45), cor.darkened(0.06))
    for andar in [3.95, 6.65]:
        _sombra("sul").caixa(Vector3(5.0, andar - 1.05, 0.36),
            Vector3(10.7, 0.22, 0.08), faixa, false)
        _sombra("oeste").caixa(Vector3(-0.36, andar - 1.05, -3.0),
            Vector3(0.08, 0.22, 6.7), faixa, false)
        for x in [1.2, 2.9, 4.6, 6.3, 8.0, 9.4]:
            _janela("sul", Vector3(x, andar, 0.34), 0.0, 1.0, 1.25)
            # varanda: laje + guarda-corpo + AC em algumas
            _sombra("sul").caixa(Vector3(x, andar - 0.72, 0.62),
                Vector3(1.5, 0.10, 0.62), CONCRETO, false)
            _sombra("sul").caixa(Vector3(x, andar - 0.28, 0.90),
                Vector3(1.5, 0.06, 0.05), faixa, false)
            if int(x * 10) % 3 == 0:
                _sombra("sul").caixa(
                    Vector3(x + 0.62, andar - 0.95, 0.48),
                    Vector3(0.55, 0.42, 0.30), BRANCO, false)
        for z in [-5.2, -3.6, -2.0, -0.6]:
            _janela("oeste", Vector3(-0.34, andar, z),
                -PI / 2.0, 1.0, 1.25)
            _sombra("oeste").caixa(Vector3(-0.62, andar - 0.72, z),
                Vector3(0.62, 0.10, 1.5), CONCRETO, false)
        for x in [2.0, 4.5, 7.0, 9.0]:
            _janela("norte", Vector3(x, andar, -6.34), PI, 1.0, 1.25)
        for z in [-5.0, -3.0, -1.0]:
            _janela("leste", Vector3(10.34, andar, z),
                PI / 2.0, 1.0, 1.25)
    # varal numa varanda sul (roupa balancando no vento)
    _varal("sul", Vector3(6.3, 5.35, 0.95), 0.0)
    # marquise da entrada + numero da unidade
    _sombra("oeste").caixa(Vector3(-0.75, 2.55, -1.05),
        Vector3(1.5, 0.12, 1.9), faixa, false)
    for z in [-1.85, -0.25]:
        _sombra("oeste").cilindro(Vector3(-1.42, 1.27, z),
            0.055, 2.54, CONCRETO, 8)
    _placa("oeste", "101", Vector3(-0.45, 1.85, 0.08),
        -PI / 2.0, 72)
    # acima da laje do corredor (2,78): em 2,92 a placa lia
    # cortada/espelhada atras da marquise na foto do exterior
    _placa("oeste", "BLOCO A", Vector3(-0.48, 3.55, -1.05), -PI / 2.0, 80)
    # topo: telhado, caixa d'agua, antena piscando
    _sombra("sempre").caixa(Vector3(5.0, 8.45, -3.0),
        Vector3(11.1, 0.35, 7.1), TELHA)
    _sombra("sempre").cilindro(Vector3(2.2, 9.25, -4.6),
        0.95, 1.25, Color(0.35, 0.55, 0.85), 12)
    _sombra("sempre").cone(Vector3(2.2, 10.05, -4.6),
        1.05, 0.4, TELHA, 12)
    _sombra("sempre").cilindro(Vector3(8.6, 9.9, -1.4),
        0.035, 2.6, Color(0.35, 0.35, 0.38), 6)
    for altura in [10.35, 10.75, 11.1]:
        _sombra("sempre").caixa(Vector3(8.6, altura, -1.4),
            Vector3(0.9 - (altura - 10.3), 0.04, 0.04),
            Color(0.35, 0.35, 0.38), false)
    _c("sempre", "emissivo").caixa(Vector3(8.6, 11.28, -1.4),
        Vector3(0.11, 0.11, 0.11),
        Color(1.0, 0.15, 0.12, 0.5), false)


func _varal(dir: String, centro: Vector3, yaw: float) -> void:
    var direita := Basis(Vector3.UP, yaw) * Vector3.RIGHT
    var cores_roupa := [Color(0.98, 0.72, 0.78),
        Color(0.35, 0.90, 1.0), Color(0.99, 0.94, 0.88),
        Color(0.62, 0.35, 0.95), Color(0.72, 0.90, 0.82)]
    _pastel(dir).caixa_yaw(centro + Vector3(0, 0.32, 0),
        Vector3(1.7, 0.025, 0.025), Color(0.4, 0.4, 0.42), yaw)
    for i in 5:
        var desloc := direita * (-0.64 + i * 0.32)
        var cor: Color = cores_roupa[i]
        cor.a = 1.0  # peso maximo do vento na barra
        # roupa: quad com alpha=peso (topo preso, barra solta
        # nao da p/ codificar por vertice no quad do mesclador;
        # peso uniforme pequeno le como tecido balancando)
        cor.a = 0.55
        _c(dir, "folhagem").quad(centro + desloc,
            direita * 0.13, Vector3(0, 0.30, 0), cor)


## Portaria a oeste (spawn/despawn das visitas, I6), corredor
## coberto ate a porta e escada externa minima pros andares.
func _portaria_e_corredor() -> void:
    var muro := Color(0.88, 0.78, 0.66)
    # muro oeste com portao de grade no vao z -1.75..-0.35
    _sombra("oeste").caixa(Vector3(-9.7, 0.85, -4.15),
        Vector3(0.35, 1.7, 4.7), muro)
    _sombra("oeste").caixa(Vector3(-9.7, 0.85, 3.15),
        Vector3(0.35, 1.7, 7.3), muro)
    _sombra("oeste").caixa(Vector3(-9.7, 2.45, -1.05),
        Vector3(0.4, 0.5, 1.75), Color(0.78, 0.45, 0.40))
    for z in [-1.72, -0.38]:
        _sombra("oeste").caixa(Vector3(-9.7, 1.1, z),
            Vector3(0.45, 2.2, 0.45), muro.darkened(0.08))
    # grade do portao com passagem central aberta: a visita
    # nasce fora e entra pelo vao sem atravessar barra
    for z in [-1.62, -1.43, -0.67, -0.48]:
        _pastel("oeste").caixa(Vector3(-9.7, 0.95, z),
            Vector3(0.05, 1.9, 0.05), Color(0.30, 0.32, 0.36),
            false)
    _pastel("oeste").caixa(Vector3(-9.7, 1.88, -1.05),
        Vector3(0.05, 0.06, 1.35), Color(0.30, 0.32, 0.36),
        false)
    _placa("oeste", "PORTARIA", Vector3(-9.95, 2.45, -1.05),
        -PI / 2.0, 72)
    _c("oeste", "emissivo").caixa(Vector3(-9.92, 2.02, -1.05),
        Vector3(0.08, 0.14, 1.2), Color(1.0, 0.80, 0.45, 0.75),
        false)
    # guarita com vidro
    _sombra("oeste").caixa(Vector3(-8.9, 1.05, 0.55),
        Vector3(1.5, 2.1, 1.5), Color(0.93, 0.85, 0.72))
    _sombra("oeste").caixa(Vector3(-8.9, 2.28, 0.55),
        Vector3(1.85, 0.16, 1.85), TELHA)
    _c("oeste", "alpha").quad(Vector3(-9.66, 1.45, 0.55),
        Vector3(0, 0, 0.52), Vector3(0, 0.42, 0),
        Color(0.55, 0.75, 0.90, 0.55))
    _c("oeste", "alpha").quad(Vector3(-8.9, 1.45, -0.21),
        Vector3(0.52, 0, 0), Vector3(0, 0.42, 0),
        Color(0.55, 0.75, 0.90, 0.55))
    _c("oeste", "emissivo").caixa(Vector3(-8.9, 1.95, 0.55),
        Vector3(0.5, 0.08, 0.5), Color(1.0, 0.82, 0.5, 1.0),
        false)
    # corredor coberto: laje + pilares da portaria ate a porta
    _sombra("oeste").caixa(Vector3(-5.0, 2.78, -1.05),
        Vector3(9.6, 0.14, 1.75), Color(0.78, 0.50, 0.42))
    for x in [-9.2, -6.8, -4.4, -2.0]:
        for z in [-1.85, -0.25]:
            _sombra("oeste").cilindro(Vector3(x, 1.39, z),
                0.07, 2.78, CONCRETO, 8)
    # caminho de pedra portaria -> porta
    _pastel(_dir_proto("oeste")).caixa(Vector3(-5.0, 0.015, -1.05),
        Vector3(9.8, 0.03, 1.7), Color(0.82, 0.78, 0.70), false)
    # escada externa minima (so o que a camera alcanca; grade
    # embaixo diz que nao e rota jogavel nem de visita)
    for i in 11:
        _sombra("oeste").caixa(
            Vector3(-0.85, 0.14 + i * 0.255, -3.55 - i * 0.24),
            Vector3(1.0, 0.12, 0.30), CONCRETO, false)
    _sombra("oeste").caixa(Vector3(-0.85, 2.95, -6.35),
        Vector3(1.1, 0.14, 0.9), CONCRETO, false)
    for i in 6:
        _pastel("oeste").caixa(
            Vector3(-1.38, 0.75 + i * 0.42, -3.62 - i * 0.42),
            Vector3(0.05, 0.85, 0.05), Color(0.30, 0.32, 0.36),
            false)
    _pastel("oeste").caixa(Vector3(-0.85, 0.55, -3.32),
        Vector3(1.0, 1.1, 0.05), Color(0.30, 0.32, 0.36), false)


## Area comum pequena a sudoeste: banco, planta, quadro de
## avisos, poste com poca falsa — cenario de passagem (I5/I6).
func _area_comum() -> void:
    _pastel(_dir_proto("sul")).caixa(Vector3(-4.9, 0.012, 3.3),
        Vector3(9.6, 0.025, 6.6), Color(0.84, 0.80, 0.72), false)
    _pastel(_dir_proto("sul")).caixa(Vector3(5.0, 0.012, 3.4),
        Vector3(10.4, 0.025, 6.8), GRAMA.darkened(0.05), false)
    _pastel(_dir_proto("oeste")).caixa(Vector3(-5.0, 0.012, -4.4),
        Vector3(9.4, 0.025, 4.2), GRAMA, false)
    # K9: bancos desalinhados removidos -- a pracinha
    # (pracinha.gd) ocupa a area com bancos alinhados ao sul
    # quadro de avisos com papeis coloridos
    _sombra("oeste").caixa(Vector3(-9.45, 1.15, 3.4),
        Vector3(0.10, 1.25, 1.6), Color(0.45, 0.30, 0.20))
    _placa("oeste", "AVISOS", Vector3(-9.36, 1.95, 3.4),
        PI / 2.0, 64)
    var papeis := [Color(0.99, 0.94, 0.88), Color(0.98, 0.72, 0.78),
        Color(0.72, 0.90, 0.82), Color(0.95, 0.88, 0.62),
        Color(0.76, 0.84, 0.92), Color(0.99, 0.94, 0.88)]
    for i in 6:
        _pastel("oeste").quad(
            Vector3(-9.38, 1.35 - (i / 3) * 0.5,
                2.95 + (i % 3) * 0.45),
            Vector3(0, 0, -0.16), Vector3(0, 0.20, 0), papeis[i])
    for pos in [Vector3(-7.6, 0, 2.2), Vector3(-2.2, 0, 5.6),
            Vector3(3.2, 0, 4.4), Vector3(8.2, 0, 3.0),
            Vector3(-6.4, 0, -4.8)]:
        _arvore("sul" if pos.z > 0 else "oeste", pos, 1.0, true)
    for pos in [Vector3(-1.8, 0, 0.9), Vector3(-8.2, 0, 5.9)]:
        _poste("sul", pos)
    # canteiro florido encostado na parede sul do bloco
    _sombra("sul").caixa(Vector3(5.0, 0.16, 0.55),
        Vector3(9.6, 0.32, 0.7), Color(0.62, 0.40, 0.28))
    for i in 9:
        _c(_dir_proto("sul"), "folhagem").esfera(
            Vector3(0.8 + i * 1.05, 0.48, 0.55),
            Vector3(0.34, 0.30, 0.34),
            VERDE_ESCURO.lightened(0.10 + (i % 3) * 0.07), 0.8)
        _pastel(_dir_proto("sul")).esfera(
            Vector3(1.05 + i * 1.05, 0.62, 0.42),
            Vector3(0.09, 0.09, 0.09),
            [Color(0.98, 0.72, 0.78), Color(0.95, 0.88, 0.62),
             Color(0.98, 0.55, 0.45)][i % 3])
    # vasos com planta perto da porta
    for z in [-1.95, -0.15]:
        _sombra("oeste").cilindro(Vector3(-0.55, 0.22, z),
            0.26, 0.44, Color(0.72, 0.42, 0.32), 9)
        _c(_dir_proto("oeste"), "folhagem").esfera(
            Vector3(-0.55, 0.72, z),
            Vector3(0.34, 0.36, 0.34), VERDE_ESCURO, 0.7)


func _arvore(dir: String, pos: Vector3, escala: float,
        proto := false) -> void:
    var destino := _dir_proto(dir) if proto else dir
    _sombra(destino).cilindro(pos + Vector3(0, 0.85 * escala, 0),
        0.11 * escala, 1.7 * escala, Color(0.42, 0.30, 0.20), 7)
    var verde := VERDE_ESCURO.lightened(_rng.randf_range(0.0, 0.18))
    _c(destino, "folhagem").esfera(
        pos + Vector3(0, 2.15 * escala, 0),
        Vector3(0.95, 0.85, 0.95) * escala, verde, 1.0)
    _c(destino, "folhagem").esfera(
        pos + Vector3(0.55, 1.75, 0.25) * escala,
        Vector3(0.62, 0.55, 0.62) * escala,
        verde.lightened(0.08), 1.0)
    _c(destino, "folhagem").esfera(
        pos + Vector3(-0.5, 1.85, -0.3) * escala,
        Vector3(0.58, 0.52, 0.58) * escala,
        verde.darkened(0.06), 1.0)


func _poste(dir: String, pos: Vector3) -> void:
    _sombra(dir).cilindro(pos + Vector3(0, 2.1, 0), 0.06, 4.2,
        Color(0.36, 0.38, 0.42), 7)
    _sombra(dir).caixa(pos + Vector3(0.35, 4.22, 0),
        Vector3(0.8, 0.07, 0.07), Color(0.36, 0.38, 0.42), false)
    _c(dir, "emissivo").caixa(pos + Vector3(0.72, 4.16, 0),
        Vector3(0.34, 0.10, 0.20), Color(1.0, 0.78, 0.42, 1.0),
        false)
    # poca de luz falsa (nunca omni por poste)
    _c(dir, "alpha").disco(pos + Vector3(0.72, 0.035, 0),
        Vector2(1.45, 1.45), Color(1.0, 0.76, 0.42, 0.38))


# ---------- I4: rua, calcada e chegada (sul) ----------

func _rua_sul() -> void:
    var muro := Color(0.88, 0.78, 0.66)
    _sombra("sul").caixa(Vector3(0.4, 0.85, 6.8),
        Vector3(20.2, 1.7, 0.35), muro)
    _sombra("sul").caixa(Vector3(0.4, 1.78, 6.8),
        Vector3(20.2, 0.16, 0.45), Color(0.78, 0.45, 0.40))
    _pastel(_dir_proto("sul")).caixa(Vector3(0.0, 0.02, 7.25),
        Vector3(64.0, 0.05, 0.9), CONCRETO, false)  # calcada
    _pastel(_dir_proto("sul")).caixa(Vector3(0.0, 0.005, 9.55),
        Vector3(70.0, 0.03, 3.9), ASFALTO, false)  # rua
    _pastel(_dir_proto("sul")).caixa(Vector3(0.0, 0.02, 11.95),
        Vector3(64.0, 0.05, 0.9), CONCRETO, false)
    for i in 16:  # faixa central tracejada
        _pastel(_dir_proto("sul")).caixa(Vector3(-30.0 + i * 4.0, 0.035, 9.55),
            Vector3(1.8, 0.012, 0.16), Color(0.95, 0.88, 0.55),
            false)
    for x in [-14.0, -5.0, 4.0, 13.0]:
        _poste("sul", Vector3(x, 0, 7.45))
    for x in [-11.0, -1.0, 9.0, 18.0]:
        _arvore("sul", Vector3(x, 0, 12.3), 1.15, true)
    # ponto de onibus
    var ponto := Vector3(7.5, 0, 7.35)
    for dx in [-1.5, 1.5]:
        _sombra("sul").cilindro(ponto + Vector3(dx, 1.25, 0.25),
            0.055, 2.5, Color(0.36, 0.38, 0.42), 7)
    _sombra("sul").caixa(ponto + Vector3(0, 2.58, 0),
        Vector3(3.6, 0.10, 1.25), Color(0.35, 0.55, 0.75))
    _sombra("sul").caixa(ponto + Vector3(0, 0.52, 0.28),
        Vector3(3.0, 0.08, 0.45), Color(0.55, 0.38, 0.26))
    _c("sul", "alpha").quad(ponto + Vector3(0, 1.25, 0.42),
        Vector3(1.65, 0, 0), Vector3(0, 0.95, 0),
        Color(0.60, 0.78, 0.90, 0.30))
    _placa("sul", "ÔNIBUS", ponto + Vector3(0, 2.95, -0.2),
        PI, 64)


# ---------- I2: diorama em 3 camadas por direcao ----------

## Bloco pastel com parapeto, base escurecida e janelas na
## face virada pro apartamento. `face` = normal da fachada.
func _bloco(dir: String, centro: Vector3, tamanho: Vector3,
        cor: Color, face: Vector3, perto: bool,
        janelas_x: int, janelas_y: int) -> void:
    var destino := _sombra(dir) if perto else _pastel(dir)
    destino.caixa(centro, tamanho, cor)
    destino.caixa(centro + Vector3(0, tamanho.y * 0.5 + 0.14, 0),
        Vector3(tamanho.x + 0.3, 0.28, tamanho.z + 0.3),
        TELHA.darkened(_rng.randf_range(0.0, 0.15)), false)
    var yaw := atan2(face.x, face.z)
    var direita := Basis(Vector3.UP, yaw) * Vector3.RIGHT
    var largura_face := tamanho.x if absf(face.z) > 0.5 \
        else tamanho.z
    var profundidade := tamanho.z if absf(face.z) > 0.5 \
        else tamanho.x
    for ix in janelas_x:
        for iy in janelas_y:
            var u := (float(ix) + 0.5) / janelas_x - 0.5
            var v := (float(iy) + 0.5) / janelas_y - 0.5
            var pos := centro + face * (profundidade * 0.5 + 0.03) \
                + direita * u * (largura_face - 1.2) \
                + Vector3(0, v * (tamanho.y - 1.6), 0)
            _janela(dir, pos, yaw,
                0.95 if perto else 1.25, 1.2 if perto else 1.5)
    if perto:
        # caixa d'agua, antena, AC e varal: volume da camada
        # perto (8-15 m), unica com sombra pela janela
        destino.cilindro(centro + Vector3(-tamanho.x * 0.28,
            tamanho.y * 0.5 + 0.85, 0), 0.8, 1.15,
            Color(0.35, 0.55, 0.85), 10)
        destino.cilindro(centro + Vector3(tamanho.x * 0.30,
            tamanho.y * 0.5 + 1.5, 0), 0.03, 2.4,
            Color(0.35, 0.35, 0.38), 6)
        _c(dir, "emissivo").caixa(centro + Vector3(
            tamanho.x * 0.30, tamanho.y * 0.5 + 2.75, 0),
            Vector3(0.10, 0.10, 0.10),
            Color(1.0, 0.15, 0.12, 0.5), false)
        for i in 3:
            var u := -0.3 + i * 0.3
            var pos_ac := centro + face * (profundidade * 0.5
                + 0.22) + direita * u * largura_face \
                + Vector3(0, tamanho.y * 0.18, 0)
            destino.caixa_yaw(pos_ac, Vector3(0.62, 0.45, 0.32),
                BRANCO, yaw)
        _varal(dir, centro + face * (profundidade * 0.5 + 0.45)
            + Vector3(0, -tamanho.y * 0.22, 0), yaw)


func _camadas_diorama() -> void:
    # PERTO (8-15 m): vizinhos com volume, sombra na janela
    _bloco(_dir_proto("sul"), Vector3(-4.0, 4.5, 16.5), Vector3(11, 9, 6),
        PASTEIS[1], Vector3(0, 0, -1), true, 5, 3)
    _bloco(_dir_proto("sul"), Vector3(9.5, 3.6, 15.5), Vector3(9, 7.2, 6),
        PASTEIS[2], Vector3(0, 0, -1), true, 4, 3)
    _bloco(_dir_proto("norte"), Vector3(4.0, 4.2, -14.5), Vector3(12, 8.4, 6),
        PASTEIS[3], Vector3(0, 0, 1), true, 5, 3)
    _bloco(_dir_proto("oeste"), Vector3(-16.5, 4.0, -7.5),
        Vector3(6, 8, 10),
        PASTEIS[4], Vector3(1, 0, 0), true, 4, 3)
    _bloco(_dir_proto("oeste"), Vector3(-15.5, 3.2, 7.5),
        Vector3(6, 6.4, 8),
        PASTEIS[5], Vector3(1, 0, 0), true, 4, 2)
    _bloco(_dir_proto("leste"), Vector3(15.5, 4.4, -2.5), Vector3(6, 8.8, 11),
        PASTEIS[6], Vector3(-1, 0, 0), true, 5, 3)
    # MEDIA (20-45 m): blocos pastel, sem sombra
    var media := [
        ["sul", -18, 30, 13, 12], ["sul", -2, 34, 15, 15],
        ["sul", 15, 29, 12, 10], ["sul", 28, 36, 14, 14],
        ["norte", -10, -30, 14, 13], ["norte", 6, -35, 16, 16],
        ["norte", 22, -29, 12, 11],
        ["oeste", -30, -14, 12, 12], ["oeste", -34, 2, 14, 15],
        ["oeste", -28, 18, 12, 10],
        ["leste", 29, -14, 13, 12], ["leste", 33, 4, 14, 15],
        ["leste", 27, 19, 12, 10],
    ]
    for i in media.size():
        var m: Array = media[i]
        var dir: String = m[0]
        var face := Vector3(0, 0, -1) if dir == "sul" else \
            Vector3(0, 0, 1) if dir == "norte" else \
            Vector3(1, 0, 0) if dir == "oeste" else \
            Vector3(-1, 0, 0)
        var largura: float = m[3]
        var altura: float = m[4]
        var tamanho := Vector3(largura, altura, 7.0) \
            if absf(face.z) > 0.5 else Vector3(7.0, altura, largura)
        _bloco(_dir_proto(dir),
            Vector3(m[1], altura * 0.5, m[2]), tamanho,
            PASTEIS[i % PASTEIS.size()], face, false, 4, 3)
    # LONGE (50-90 m): skyline chapado dissolvido no fog
    var longe := [
        ["sul", -34, 66, 22, 26], ["sul", -6, 74, 26, 32],
        ["sul", 24, 64, 20, 24], ["sul", 48, 78, 24, 30],
        ["norte", -26, -68, 24, 28], ["norte", 8, -76, 28, 34],
        ["norte", 40, -66, 22, 25],
        ["oeste", -68, -24, 24, 27], ["oeste", -76, 10, 26, 32],
        ["oeste", -64, 42, 20, 23],
        ["leste", 66, -26, 24, 28], ["leste", 74, 8, 26, 31],
        ["leste", 62, 40, 20, 24],
    ]
    for i in longe.size():
        var m: Array = longe[i]
        var dir: String = m[0]
        var face := Vector3(0, 0, -1) if dir == "sul" else \
            Vector3(0, 0, 1) if dir == "norte" else \
            Vector3(1, 0, 0) if dir == "oeste" else \
            Vector3(-1, 0, 0)
        var largura: float = m[3]
        var altura: float = m[4]
        var tamanho := Vector3(largura, altura, 10.0) \
            if absf(face.z) > 0.5 else Vector3(10.0, altura, largura)
        _bloco(_dir_proto(dir),
            Vector3(m[1], altura * 0.5, m[2]), tamanho,
            PASTEIS[(i + 3) % PASTEIS.size()].lightened(0.08),
            face, false, 3, 3)


# ---------- I3: vida barata (nuvens, passaros, folhas) ----------

func _ceu_vivo() -> void:
    if not _proto:
        # B: nuvens sprite no modulo backdrop (P1.3)
        _criar_passaros()
        return
    var construtor := Mesclador.new()
    for i in 9:
        var centro := Vector3(_rng.randf_range(-55, 55),
            _rng.randf_range(24, 36), _rng.randf_range(-55, 55))
        if centro.length() < 30.0:
            centro = centro.normalized() * 42.0 \
                + Vector3(0, 26, 0)
        for j in 3:
            construtor.esfera(centro + Vector3(
                (j - 1) * 2.6, _rng.randf_range(-0.4, 0.5),
                _rng.randf_range(-1.0, 1.0)),
                Vector3(3.4 - j * 0.5, 1.05, 2.1),
                Color(1, 1, 1, 0.92))
    _nuvens = _no_malha("Nuvens", construtor, "nuvem", "proto")
    _criar_passaros()


func _criar_passaros() -> void:
    # passaros: 2 tris por passaro, bando ocasional
    var bando := Mesclador.new()
    for i in 7:
        var c := Vector3((i % 4) * 1.1 - absf(i - 3) * 0.4,
            absf(i - 3) * 0.22, (i - 3) * 0.85)
        var cor := Color(0.16, 0.15, 0.20)
        bando.quad(c + Vector3(-0.24, 0.05, 0),
            Vector3(0.24, 0.05, 0), Vector3(0, 0, 0.07), cor)
        bando.quad(c + Vector3(0.24, 0.05, 0),
            Vector3(0.24, -0.05, 0), Vector3(0, 0, 0.07), cor)
    _passaros = _no_malha("Passaros", bando, "unificado", "sempre")
    _passaros.position = Vector3(-48, 17, 18)
    _passaros.visible = false


func _no_malha(nome: String, construtor: Mesclador,
        material: String, dir: String) -> Node3D:
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = construtor.malha(_materiais[material])
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = BIT_EXTERIOR
    mi.set_meta("leveza_bits", BIT_EXTERIOR)
    mi.extra_cull_margin = 90.0
    if dir == "proto":
        _grupo_proto.add_child(mi)
    else:
        _grupos[dir].add_child(mi)
    return mi


## Carros caixinha em loop na rua sul (farol emissivo a noite,
## blob falso) e o gato no muro (coube: 2 draw calls).
func _criar_carros_e_gato() -> void:
    var cores := [Color(0.85, 0.30, 0.28), Color(0.30, 0.55, 0.85)]
    for i in 2:
        var construtor := Mesclador.new()
        # blob de contato fundido na malha do carro (modo 0,
        # elipse opaca escura): -1 draw por carro (P1.3)
        construtor.disco(Vector3(0, 0.045, 0),
            Vector2(1.85, 0.92), Color(0.10, 0.09, 0.13))
        var verts_blob := construtor.verts.size()
        var cor: Color = cores[i]
        cor.a = 0.25
        construtor.caixa(Vector3(0, 0.48, 0),
            Vector3(3.6, 0.62, 1.65), cor)
        construtor.caixa(Vector3(-0.15, 1.02, 0),
            Vector3(1.9, 0.55, 1.5), Color(0.25, 0.35, 0.48, 0.25))
        for dx in [-1.25, 1.25]:
            for dz in [-0.82, 0.82]:
                construtor.cilindro_z(Vector3(dx, 0.32, dz),
                    0.32, 0.16, Color(0.12, 0.12, 0.14, 0.25), 6)
        # farois: quad emissivo (modo 2) acende a noite
        for dz in [-0.55, 0.55]:
            construtor.quad(Vector3(1.82, 0.58, dz),
                Vector3(0, 0, 0.17), Vector3(0, 0.09, 0),
                Color(1.0, 0.92, 0.62, 1.0))
            construtor.quad(Vector3(-1.82, 0.58, dz),
                Vector3(0, 0, -0.16), Vector3(0, 0.08, 0),
                Color(1.0, 0.22, 0.18, 1.0))
        for k in range(verts_blob, construtor.verts.size()):
            construtor.uvs[k] = Vector2(2.0, 0.0)
        var carro := _no_malha("Carro_" + str(i), construtor,
            "unificado", "sul")
        var sentido := 1.0 if i == 0 else -1.0
        carro.position = Vector3(-16.0 if i == 0 else 18.0, 0,
            8.65 if i == 0 else 10.45)
        carro.rotation.y = 0.0 if sentido > 0 else PI
        _carros.append({"no": carro,
            "velocidade": sentido * (4.6 + i * 0.9)})
    # gato sentado no muro sul, rabo enrolado (silhueta);
    # esfera baixa (3x6) - silhueta igual, metade dos tris
    var gato := Mesclador.new()
    var pelo := Color(0.16, 0.14, 0.18)
    gato.esfera(Vector3(0, 0.24, 0), Vector3(0.17, 0.26, 0.15),
        pelo, 0.0, 3, 6)
    gato.esfera(Vector3(0, 0.55, 0.03), Vector3(0.14, 0.13, 0.13),
        pelo, 0.0, 3, 6)
    for dx in [-0.08, 0.08]:
        gato.cone(Vector3(dx, 0.70, 0.02), 0.05, 0.11, pelo, 5)
    gato.cilindro(Vector3(0.20, 0.10, -0.05), 0.035, 0.42,
        pelo, 6)
    _gato_muro = _no_malha("GatoNoMuro", gato, "unificado", "sul")
    _gato_muro.position = Vector3(-3.0, 1.86, 6.8)
    _gato_muro.rotation.y = 0.5


## Folhas/polen na area comum: 12 particulas que compartilham
## o teto de 60 com o interior (44 la + 12 aqui = 56).
## Folha da porta + vidro da sala so de longe (quando o
## interior nao desenha); de perto somem p/ a porta real abrir.
func _criar_fechamento_terreo() -> void:
    var c := Mesclador.new()
    c.caixa(Vector3(-0.04, 1.1, -1.05), Vector3(0.08, 2.2, 0.9),
        Color(0.52, 0.34, 0.20), false)
    # vidro escuro com caixilho: o vao da janela le janela de
    # longe, nao buraco pro ceu (interior nao desenha)
    c.quad(Vector3(2.2, 1.6, 0.05), Vector3(1.3, 0, 0),
        Vector3(0, 0.85, 0), Color(0.30, 0.42, 0.55))
    c.caixa(Vector3(2.2, 1.6, 0.07), Vector3(0.07, 1.7, 0.04),
        Color(0.97, 0.95, 0.92), false)
    c.caixa(Vector3(2.2, 1.6, 0.07), Vector3(2.6, 0.07, 0.04),
        Color(0.97, 0.95, 0.92), false)
    _fechamento = MeshInstance3D.new()
    _fechamento.name = "FechamentoTerreo"
    _fechamento.mesh = c.malha(_materiais["unificado"])
    _fechamento.layers = BIT_EXTERIOR
    _fechamento.set_meta("leveza_bits", BIT_EXTERIOR)
    _fechamento.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _fechamento.visible = false
    _grupos["sempre"].add_child(_fechamento)


func _criar_particulas() -> void:
    var p := GPUParticles3D.new()
    p.name = "FolhasAreaComum"
    p.amount = PARTICULAS_EXTERIOR
    p.lifetime = 7.0
    p.visibility_aabb = AABB(Vector3(-7, -1, -7), Vector3(14, 6, 14))
    var pm := ParticleProcessMaterial.new()
    pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    pm.emission_box_extents = Vector3(4.5, 1.6, 3.0)
    pm.direction = Vector3(0.6, -0.25, 0.3)
    pm.spread = 35.0
    pm.initial_velocity_min = 0.18
    pm.initial_velocity_max = 0.42
    pm.gravity = Vector3(0, -0.12, 0)
    pm.scale_min = 0.7
    pm.scale_max = 1.3
    pm.color = Color(0.85, 0.92, 0.62, 1.0)
    p.process_material = pm
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE * 0.055
    # material pastel compartilhado: um material proprio aqui
    # era o 8o do exterior (o check nao contava a particula)
    quad.material = _materiais["pastel"]
    p.draw_pass_1 = quad
    p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.layers = BIT_EXTERIOR
    p.set_meta("leveza_bits", BIT_EXTERIOR)
    p.position = Vector3(-4.5, 2.2, 3.2)
    _grupos["sul"].add_child(p)
    _particulas = p


# ---------- hora (I1): pacote unico via direcao_luz ----------

## Chamado pelo direcao_luz.aplicar_hora a cada aplicacao:
## ceu/sol/ambiente/fog sao dele; janelas, postes, nuvens e
## folhagem entram no mesmo pacote pelo uniform `noite`.
func aplicar_hora(hora: float, _quadro: Array) -> void:
    _hora = hora
    var noite := 0.0
    if hora < 5.5 or hora >= 19.6:
        noite = 1.0
    elif hora < 7.0:
        noite = 1.0 - (hora - 5.5) / 1.5
    elif hora > 17.8:
        noite = (hora - 17.8) / 1.8
    _noite = clampf(noite, 0.0, 1.0)
    # P1.4: chuva do K30 entra no mesmo pacote (leitura do
    # estado, sem editar chuva_lista_tempo): poca acende,
    # folhagem escurece - so uniform, 0 textura/draw novo
    var chuva := 0.0
    var logica = _main.get("_logica") if _main else null
    var onda2 = logica.get("_onda2") if logica else null
    if onda2 and onda2.has_method("intensidade"):
        chuva = float(onda2.intensidade())
    for mat in _shaders_noite:
        (mat as ShaderMaterial).set_shader_parameter(
            "noite", _noite)
        if (mat as ShaderMaterial).resource_name in [
                "Exterior_Unificado", "Exterior_Alpha"]:
            (mat as ShaderMaterial).set_shader_parameter(
                "chuva", chuva)
    if _materiais.has("nuvem"):
        var nuvem := _materiais["nuvem"] as ShaderMaterial
        var tinta := Color(1.0, 0.98, 0.96).lerp(
            Color(0.30, 0.34, 0.52), _noite)
        if hora > 16.8 and hora < 19.2:
            tinta = tinta.lerp(Color(1.0, 0.78, 0.62), 0.55)
        nuvem.set_shader_parameter("tinta", tinta)


func noite_fator() -> float:
    return _noite


# ---------- direcoes visiveis (G5: atras da parede corta) ----------

func _direcoes_da_camera() -> Array:
    var camera: Camera3D = get_viewport().get_camera_3d()
    if camera == null:
        return DIRECOES.duplicate()
    var pos := camera.global_position
    var comodo := ""
    var leveza = _main.get("_leveza")
    if leveza and leveza.has_method("comodo_em"):
        comodo = String(leveza.comodo_em(pos))
    elif pos.x >= 0.0 and pos.x <= 10.0 and pos.z <= 0.0 \
            and pos.z >= -6.0:
        comodo = "sala"
    else:
        comodo = "exterior"
    if comodo != "exterior":
        return DIRECOES_COMODO.get(comodo, []).duplicate()
    # fora: os dois lados do bloco que a camera enxerga
    var dirs := ["sempre"]
    dirs.append("sul" if pos.z > -3.0 else "norte")
    dirs.append("oeste" if pos.x < 5.0 else "leste")
    return dirs


func _atualizar_direcoes(forcar := false) -> void:
    var dirs := _direcoes_da_camera()
    for dir in DIRECOES:
        var grupo := _grupos[dir] as Node3D
        var visivel: bool = dir in dirs
        if grupo.visible != visivel:
            grupo.visible = visivel
    if _fechamento:
        var camera := get_viewport().get_camera_3d()
        var longe := false
        if camera:
            var pos := camera.global_position
            longe = pos.distance_to(Vector3(0.0, pos.y, -1.05)) > 7.0 \
                and pos.x < 5.0 and pos.z > -3.0
        _fechamento.visible = longe


func _process(delta: float) -> void:
    # vida barata: nuvens derivam, carros loopam, bando passa,
    # gato respira; decisao de direcao/efeito a 4 Hz (G2)
    if _nuvens and _grupos["sempre"].visible:
        _nuvens.position.x += delta * 0.35
        if _nuvens.position.x > 70.0:
            _nuvens.position.x = -70.0
    _tempo_passaros -= delta
    if _passaros:
        if _tempo_passaros <= 0.0 and not _passaros.visible:
            _passaros.visible = _noite < 0.6
            _passaros.position = Vector3(-52, 16.5, 20)
        if _passaros.visible:
            _passaros.position += Vector3(6.5, 0.25, -2.2) * delta
            _passaros.scale.y = 1.0 + sin(
                Time.get_ticks_msec() * 0.012) * 0.35
            if _passaros.position.x > 55.0:
                _passaros.visible = false
                _tempo_passaros = _rng.randf_range(40.0, 90.0)
    if _grupos["sul"].visible:
        for carro in _carros:
            var no := carro["no"] as Node3D
            no.position.x += float(carro["velocidade"]) * delta
            if no.position.x > 34.0:
                no.position.x = -34.0
            elif no.position.x < -34.0:
                no.position.x = 34.0
        if _gato_muro:
            _gato_muro.rotation.z = sin(
                Time.get_ticks_msec() * 0.0011) * 0.03
    _tempo_poll += delta
    if _tempo_poll >= 0.25:
        _tempo_poll = 0.0
        _atualizar_direcoes()
        if _particulas:
            var beleza = _main.get("_beleza")
            var ligado := true
            if beleza and beleza.has_method("efeitos_ligados"):
                ligado = bool(beleza.efeitos_ligados())
            _particulas.emitting = ligado \
                and _grupos["sul"].visible


# ---------- orcamento / suite ----------

func _medir_stats() -> void:
    var tris := 0
    var draws := 0
    var materiais := {}
    var janelas := 0
    janelas = (_janelas.get("proto", []) as Array).size()
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no.has_meta("backdrop_proto") or no == _grupo_proto:
            continue  # backdrop mede a parte; proto e o lado A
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
                var mat: Material = mi.mesh.surface_get_material(s)
                if mat:
                    materiais[mat.get_rid()] = true
        elif no is MultiMeshInstance3D:
            var mmi := no as MultiMeshInstance3D
            draws += 1
            tris += mmi.multimesh.instance_count * 2
            materiais[_materiais["janelas"].get_rid()] = true
        elif no is Label3D:
            draws += 1
            materiais["label3d"] = true
        elif no is GPUParticles3D:
            draws += 1
            var quad := (no as GPUParticles3D).draw_pass_1
            if quad and quad.material:
                materiais[quad.material.get_rid()] = true
    _stats = {
        "tris": tris, "draws_total": draws,
        "materiais": materiais.size(), "janelas": janelas,
        "particulas": PARTICULAS_EXTERIOR,
        "luzes_com_sombra": 1,
    }


## Draw calls do exterior com as direcoes dadas visiveis
## (pior moldura = menu sudoeste: sul+oeste+sempre),
## incluindo o redesenho no passe de sombra do sol.
func draws_visiveis(dirs: Array) -> int:
    var draws := 0
    for dir in dirs:
        var pilha: Array = [_grupos[dir]]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no.has_meta("backdrop_proto"):
                continue  # idem _medir_stats (P1.2 a parte)
            pilha.append_array(no.get_children())
            if no is MeshInstance3D:
                draws += 1
                if (no as MeshInstance3D).cast_shadow \
                        == GeometryInstance3D \
                        .SHADOW_CASTING_SETTING_ON:
                    draws += 1  # passe de sombra
            elif no is MultiMeshInstance3D or no is Label3D \
                    or no is GPUParticles3D:
                draws += 1
    return draws


func stats() -> Dictionary:
    return _stats


# ---------- P1.2: API do backdrop prototipo ----------

func grupo_direcao(dir: String) -> Node3D:
    return _grupos[dir]


func grupo_proto() -> Node3D:
    return _grupo_proto


## true = lado B (backdrop): pecas substituidas somem.
## false = lado A: exterior atual de volta. So visual.
func definir_proto_b(ligado_b: bool) -> void:
    if _grupo_proto:
        _grupo_proto.visible = not ligado_b


## Suite I1-I5: orcamento, janelas acendem no pacote de hora,
## direcao atras da parede corta, condominio legivel.
func testar() -> Dictionary:
    var hora_antes := _hora
    aplicar_hora(12.5, [])
    var dia_apagado := _noite < 0.05
    aplicar_hora(21.5, [])
    var noite_acesa := _noite > 0.95
    var uniform: float = float((_materiais["unificado"]
        as ShaderMaterial).get_shader_parameter("noite"))
    aplicar_hora(hora_antes, [])
    var pior_moldura := draws_visiveis(["sul", "oeste", "sempre"])
    var sala := draws_visiveis(DIRECOES_COMODO["sala"])
    return {
        "tris": int(_stats["tris"]),
        "draws_pior_moldura": pior_moldura,
        "draws_sala": sala,
        "materiais": int(_stats["materiais"]),
        "janelas": int(_stats["janelas"]),
        "particulas": int(_stats["particulas"]),
        "dia_apagado": dia_apagado,
        "noite_acesa": noite_acesa and uniform > 0.95,
        "grupos_direcao": _grupos.size() == 5,
        "carros": _carros.size(),
        "portaria": _tem_placa("PORTARIA"),
        "bloco_a": _tem_placa("BLOCO A"),
        "placas": _placas.size(),
        "fechamento": _fechamento != null,
    }


func _tem_placa(texto: String) -> bool:
    for placa in _placas:
        if placa["texto"] == texto:
            return true
    return false


## Registro das placas p/ o backdrop pintar no atlas (P1.3).
func placas() -> Array:
    return _placas


## Lado A gerado? (flag A/B ou --exterior-a)
func proto_gerado() -> bool:
    return _proto
