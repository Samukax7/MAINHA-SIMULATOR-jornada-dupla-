extends Node3D
## PROTOTIPO P1.2 (lista de otimizacao) — UMA vista em plano
## + textura com relevo: a fachada do Mercadao.
##
## Pedido do Lukas (2026-12-27): substituir o que puder por
## imagem plana + textura com relevo (normal/bump), sem deixar
## feio, quanto mais leve e bonito melhor; A/B aprovado por ele
## antes de espalhar. Este modulo e SO o prototipo de uma
## vista: nao apaga nem altera o atual e nao espalha pra
## condominio/carros/produtos.
##
## Como alternar (A/B na mesma sessao, na frente do mercado):
## - padrao: DESLIGADO — vale a fachada GLB atual, intacta;
## - tecla F9: alterna plano <-> GLB (so com o mercado
##   construido; o no so existe durante a ida ao mercado);
## - flag de lancamento `--backdrop-plano`: ja nasce ligado.
##
## O que o plano e: 4 draw calls / 34 tris contra 7 primitivas
## / 112 tris da fachada GLB (medido no GLB, ver
## PROTOTIPO_BACKDROP_PLANO.md). Camadas com profundidade real
## minima pra nao achatar de lado: fachada texturada com
## normal map derivado da propria pintura (relevo sob o sol),
## placa do nome avancada, cornija/faixa, retornos laterais,
## vidro da porta e calcada — solidos mesclados num mesh so
## com vertex color. Colisao, alvo da porta e teleporte NAO
## mudam: ja eram caixas em codigo (pedidos_filhas.gd).
##
## Limites honestos: o ganho absoluto e pequeno porque a
## fachada atual ja era quase plana+textura; o prototipo prova
## a receita (plano+normal, A/B reversivel, numeros) antes de
## aplicar onde ha mais geometria (interior do mercado
## 3.468 tris/22 primitivas, produtos 2.688 tris). O normal e
## derivado da pintura, nao assado de modelo 3D: relevo e
## sugestao de borda, nao volume de verdade — o olho do Lukas
## no A/B decide se le bonito ou sujo.

const TEX_FACHADA := \
    "res://assets/mercado/mercado-fachada_fachada.png"
const TEX_NOME := \
    "res://assets/mercado/mercado-fachada_nome_loja.png"
const TEX_NORMAL := \
    "res://assets/mercado/prototipo-fachada-normal.png"

var _fachada_glb: Node3D
var _ativo := false
var _construido := false


## Chamado por pedidos_filhas._construir_mercado logo apos a
## fachada GLB entrar em cena. Nao constroi nada ainda: as
## texturas do plano so carregam no primeiro ligar, pra VRAM
## do padrao (desligado) ficar identica a de hoje.
func setup(fachada_glb: Node3D) -> void:
    _fachada_glb = fachada_glb
    visible = false
    if OS.get_cmdline_user_args().has("--backdrop-plano"):
        definir_ativo(true)


func ativo() -> bool:
    return _ativo


func definir_ativo(ligar: bool) -> void:
    if ligar and not _construido:
        _construir()
    _ativo = ligar
    visible = ligar
    if _fachada_glb and is_instance_valid(_fachada_glb):
        _fachada_glb.visible = not ligar
    print("BACKDROP_PLANO ", "ligado" if ligar else "desligado",
        " ", JSON.stringify(stats()))


func alternar() -> void:
    definir_ativo(not _ativo)


func _unhandled_input(evento: InputEvent) -> void:
    if evento is InputEventKey and evento.pressed \
            and not evento.echo \
            and (evento as InputEventKey).keycode == KEY_F9 \
            and preload("res://modo_dev.gd").explicito():
        alternar()
        get_viewport().set_input_as_handled()


## Tris/draws do plano (0 antes de construir). Draw = mesh
## instance (1 superficie cada); sombra desligada nos planos
## (a fachada GLB projetava: no A/B o plano nao paga passe de
## sombra, mas tambem nao projeta — conferir no olho).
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
    return {"tris": tris, "draws": draws, "ativo": _ativo}


func testar() -> Dictionary:
    var antes := _ativo
    definir_ativo(true)
    var ligado_ok := _ativo and visible \
        and _fachada_glb != null \
        and not _fachada_glb.visible
    var s := stats()
    definir_ativo(false)
    var desligado_ok := not _ativo and not visible \
        and _fachada_glb != null and _fachada_glb.visible
    if antes:
        definir_ativo(true)
    return {
        "liga": ligado_ok, "desliga": desligado_ok,
        "tris": int(s["tris"]), "draws": int(s["draws"]),
    }


# ---------- construcao (preguicosa, so no primeiro ligar) ----

func _construir() -> void:
    _construido = true
    # camada 1: fachada pintada + relevo (normal da pintura)
    var mat_fachada := StandardMaterial3D.new()
    mat_fachada.resource_name = "Prototipo_FachadaNormal"
    mat_fachada.albedo_texture = load(TEX_FACHADA)
    mat_fachada.normal_enabled = true
    mat_fachada.normal_texture = load(TEX_NORMAL)
    mat_fachada.normal_scale = 0.55
    mat_fachada.roughness = 0.88
    _quad("PlanoFachada", Vector3(-7.0, 0.0, 0.02),
        Vector3(7.0, 0.0, 0.02), Vector3(7.0, 5.6, 0.02),
        Vector3(-7.0, 5.6, 0.02), mat_fachada)
    # camada 2: placa do nome avancada (mesma posicao do GLB)
    var mat_nome := StandardMaterial3D.new()
    mat_nome.resource_name = "Prototipo_Nome"
    mat_nome.albedo_texture = load(TEX_NOME)
    mat_nome.roughness = 0.7
    _quad("PlanoNome", Vector3(-4.95, 5.775, 0.44),
        Vector3(2.55, 5.775, 0.44), Vector3(2.55, 6.925, 0.44),
        Vector3(-4.95, 6.925, 0.44), mat_nome)
    # camada 3: vidro da porta (transparente, sem sombra)
    var mat_vidro := StandardMaterial3D.new()
    mat_vidro.resource_name = "Prototipo_Vidro"
    mat_vidro.transparency = \
        BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_vidro.albedo_color = Color(0.55, 0.75, 0.90, 0.42)
    mat_vidro.roughness = 0.25
    mat_vidro.metallic = 0.1
    _quad("PlanoVidroPorta", Vector3(-1.65, 0.0, 0.10),
        Vector3(1.65, 0.0, 0.10), Vector3(1.65, 3.1, 0.10),
        Vector3(-1.65, 3.1, 0.10), mat_vidro)
    # camada 4: solidos mesclados (vertex color, 1 draw):
    # cornija, faixa, fundo da placa, retornos laterais,
    # caixilho da porta e calcada — a profundidade minima
    # pra vista de lado nao virar papel.
    var solidos := _Solidos.new()
    var vermelho := Color(0.78, 0.25, 0.22)
    var amarelo := Color(0.98, 0.80, 0.20)
    var creme := Color(0.95, 0.88, 0.74)
    var escuro := Color(0.25, 0.25, 0.28)
    solidos.quad_frente(-7.25, 7.25, 5.60, 5.96, 0.30, vermelho)
    solidos.quad_frente(-7.25, 7.25, 5.47, 5.60, 0.32, amarelo)
    solidos.quad_frente(-5.10, 2.70, 5.70, 7.00, 0.40, creme)
    solidos.quad_frente(-7.25, -6.95, 0.0, 5.60, 0.30, vermelho)
    solidos.quad_frente(6.95, 7.25, 0.0, 5.60, 0.30, vermelho)
    # retornos laterais (normal p/ fora, creme escurecido)
    solidos.quad_lateral(-7.25, -1.30, 0.30, 0.0, 5.96,
        creme.darkened(0.12), -1.0)
    solidos.quad_lateral(7.25, 0.30, -1.30, 0.0, 5.96,
        creme.darkened(0.18), 1.0)
    # caixilho da porta de vidro
    solidos.quad_frente(-1.72, -1.60, 0.0, 3.16, 0.13, escuro)
    solidos.quad_frente(1.60, 1.72, 0.0, 3.16, 0.13, escuro)
    solidos.quad_frente(-0.06, 0.06, 0.0, 3.10, 0.13, escuro)
    solidos.quad_frente(-1.72, 1.72, 3.04, 3.16, 0.13, escuro)
    solidos.quad_frente(-1.72, 1.72, 1.02, 1.10, 0.13, escuro)
    # calcada da frente (topo, normal p/ cima)
    solidos.quad_topo(-7.5, 7.5, 0.30, 2.70, 0.14,
        Color(0.78, 0.76, 0.72))
    solidos.quad_frente(-7.5, 7.5, 0.0, 0.14, 2.70,
        Color(0.62, 0.60, 0.58))
    var mat_solidos := StandardMaterial3D.new()
    mat_solidos.resource_name = "Prototipo_Solidos"
    mat_solidos.vertex_color_use_as_albedo = true
    mat_solidos.roughness = 0.9
    var mi := MeshInstance3D.new()
    mi.name = "PlanoSolidos"
    mi.mesh = solidos.malha(mat_solidos)
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = 1
    add_child(mi)


func _quad(nome: String, a: Vector3, b: Vector3, c: Vector3,
        d: Vector3, material: Material) -> void:
    var solidos := _Solidos.new()
    solidos.quad_uv(a, b, c, d)
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = solidos.malha(material)
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = 1
    add_child(mi)


## Mesclador minimo de quads (posicao/normal/cor/uv).
class _Solidos:
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var cores := PackedColorArray()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()

    func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
            cor: Color, com_uv := false) -> void:
        var n := (b - a).cross(d - a).normalized()
        var base := verts.size()
        var pontos := [a, b, c, d]
        var uv_pontos := [Vector2(0, 1), Vector2(1, 1),
            Vector2(1, 0), Vector2(0, 0)]
        for i in 4:
            verts.append(pontos[i])
            normais.append(n)
            cores.append(cor)
            uvs.append(uv_pontos[i] if com_uv else Vector2.ZERO)
        indices.append_array([base, base + 1, base + 2,
            base, base + 2, base + 3])

    func quad_uv(a: Vector3, b: Vector3, c: Vector3,
            d: Vector3) -> void:
        _quad(a, b, c, d, Color.WHITE, true)

    func quad_frente(x0: float, x1: float, y0: float,
            y1: float, z: float, cor: Color) -> void:
        _quad(Vector3(x0, y0, z), Vector3(x1, y0, z),
            Vector3(x1, y1, z), Vector3(x0, y1, z), cor)

    func quad_lateral(x: float, z0: float, z1: float,
            y0: float, y1: float, cor: Color,
            _lado: float) -> void:
        _quad(Vector3(x, y0, z0), Vector3(x, y0, z1),
            Vector3(x, y1, z1), Vector3(x, y1, z0), cor)

    func quad_topo(x0: float, x1: float, z0: float,
            z1: float, y: float, cor: Color) -> void:
        _quad(Vector3(x0, y, z1), Vector3(x1, y, z1),
            Vector3(x1, y, z0), Vector3(x0, y, z0), cor)

    func malha(material: Material) -> ArrayMesh:
        var arrays: Array = []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = verts
        arrays[Mesh.ARRAY_NORMAL] = normais
        arrays[Mesh.ARRAY_COLOR] = cores
        arrays[Mesh.ARRAY_TEX_UV] = uvs
        arrays[Mesh.ARRAY_INDEX] = indices
        var m := ArrayMesh.new()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
            arrays)
        m.surface_set_material(0, material)
        return m
