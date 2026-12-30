extends Node3D
## Fase G (Lista 2) — leveza estrutural: G1 luzes, G5 nao
## desenhar o invisivel e G6 fusao de estatico/materiais.
##
## Como funciona (sem tocar na logica):
## - Cada malha/rotulo ganha CAMADAS (VisualInstance3D.layers)
##   do(s) comodo(s) que ocupa. A camera so enxerga o comodo
##   atual + adjacentes (porta = portal); o sol so projeta/
##   ilumina esses comodos. `visible` nao e tocado: inventario,
##   fantasma, estados e a suite continuam valendo.
## - Conteudo de movel fechado (geladeira, freezer, armarios,
##   gaveteiro, micro-ondas, forno, guarda-roupa, armario do
##   espelho) mora numa camada propria por porta e so entra na
##   mascara da camera com a porta aberta e o comodo visivel.
##   Item que a rotina tirou do movel volta pra camada do
##   comodo onde esta (reclassificacao periodica do dinamico).
## - Personagens (mae, filho, gato, visita) ficam na camada
##   "sempre": visita andando entre comodos nunca some.
## - G6: estatico da lista branca (estrutura/fixos/exterior,
##   modulos da cozinha fora dos pivos, casa interativa fora
##   dos pivos/efeitos, placas de interruptor, chao externo)
##   e fundido por comodo+material em poucas malhas; pecas,
##   utensilios, objetos e folhas de porta/gaveta sao fundidos
##   DENTRO do proprio no (acompanham mover/girar/abrir).
##   Material compartilhado: cor vai pra vertex color, o resto
##   (rugosidade, emissivo, textura...) vira chave do material
##   canonico. Transparencia alpha, shader e material exotico
##   nao fundem. Original fundido fica visible=false.
## - G1: omni de teto so nos comodos visiveis, luz de janela
##   so no comodo da camera (12 -> no maximo 5 de comodo +
##   TV/luminaria quando ligadas), mascara de luz por comodo,
##   alcance enxuto e fade por distancia. Sombra do sol so
##   de personagem e movel grande (miudeza nao projeta).

const BIT_SEMPRE := 1
const BIT_LETREIRO := 2  # menu.gd: letreiro + luz dele
const BITS := {
    "sala": 4, "cozinha": 8, "corredor": 16, "banheiro": 32,
    "quarto_principal": 64, "quarto_2": 128, "exterior": 256,
}
## Retangulos da planta (x, y) de cada comodo interno.
const RETANGULOS := {
    "sala": Rect2(0.0, 0.0, 4.5, 3.6),
    "cozinha": Rect2(0.0, 3.6, 4.5, 2.4),
    "corredor": Rect2(4.5, 0.0, 1.0, 6.0),
    "banheiro": Rect2(5.5, 0.0, 2.0, 3.2),
    "quarto_2": Rect2(7.5, 0.0, 2.5, 3.2),
    "quarto_principal": Rect2(5.5, 3.2, 4.5, 2.8),
}
## Adjacencia generosa (sem pop-in na rota): abertura sala<->cozinha,
## porta do corredor, janelas pro exterior nos comodos com janela.
const ADJACENTES := {
    "sala": ["cozinha", "corredor", "exterior"],
    "cozinha": ["sala", "corredor", "exterior"],
    "corredor": ["sala", "cozinha", "banheiro",
        "quarto_principal"],
    "banheiro": ["corredor"],
    "quarto_principal": ["corredor", "quarto_2", "exterior"],
    "quarto_2": ["quarto_principal", "exterior"],
    "exterior": ["sala", "cozinha"],
}
## Conteudo fechado: gate -> [bit, comodo do movel]
const GATES := {
    "freezer": [512, "cozinha"],
    "geladeira": [1024, "cozinha"],
    "armario_baixo": [2048, "cozinha"],
    "armario_alto": [4096, "cozinha"],
    "gaveteiro": [8192, "cozinha"],
    "guarda_roupa": [16384, "quarto_principal"],
    "banheiro_fechado": [32768, "banheiro"],
    "microondas": [65536, "cozinha"],
    "forno": [131072, "cozinha"],
}
const RAIZES_FIXAS := ["Estrutura", "SalaFixa", "CozinhaFixa",
    "QuartoPrincipalFixo", "Quarto2Fixo", "Banheiro", "Exterior"]
const SEMPRE_RAIZES := ["Jogador", "Filho", "GatoPreto",
    "VisitaEvento"]

var _main
var _camera_room := ""
var _mascara_atual := -1
var _camera_aplicada_id := 0  # camera que recebeu a mascara
var _tempo_reclassificar := 0.0
var _dinamicos: Array = []  # GeometryInstance3D reclassificaveis
var _fundidos: Array = []   # MeshInstance3D criados pela fusao
var _materiais_canonicos := {}
var _stats := {}


func setup(main) -> void:
    _main = main
    var antes: Dictionary = _medir_cena()
    _fundir_estatico()
    _fundir_pecas_e_objetos()
    _classificar_tudo()
    _configurar_luzes()
    _atualizar_mascara(true)
    var depois: Dictionary = _medir_cena()
    _stats = {"antes": antes, "depois": depois,
        "malhas_fundidas": _fundidos.size(),
        "materiais_canonicos": _materiais_canonicos.size()}
    print("LEVEZA_G ", JSON.stringify(_stats))
    if OS.get_cmdline_user_args().has("--leveza-dump"):
        _dump_mascara(Vector3(0.75, 1.6, -3.2))


# ---------- medicao interna (superficies/materiais visiveis) ----------

func _medir_cena() -> Dictionary:
    var superficies := 0
    var materiais := {}
    var malhas := 0
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no == self:
            continue
        pilha.append_array(no.get_children())
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh == null or not mi.is_visible_in_tree():
                continue
            malhas += 1
            superficies += mi.mesh.get_surface_count()
            for s in mi.mesh.get_surface_count():
                var mat: Material = _material_da_superficie(mi, s)
                if mat:
                    materiais[mat.get_rid()] = true
    # fundidos moram neste modulo: contam como cena
    for mi in _fundidos:
        var fundido := mi as MeshInstance3D
        if fundido.mesh == null:
            continue
        malhas += 1
        superficies += fundido.mesh.get_surface_count()
        for s in fundido.mesh.get_surface_count():
            var mat2: Material = \
                fundido.mesh.surface_get_material(s)
            if mat2:
                materiais[mat2.get_rid()] = true
    return {"malhas": malhas, "superficies": superficies,
        "materiais": materiais.size()}


# ---------- comodos ----------

func comodo_em(ponto: Vector3) -> String:
    var planta := Vector2(ponto.x, -ponto.z)
    if planta.x < 0.0 or planta.x > 10.0 \
            or planta.y < 0.0 or planta.y > 6.0:
        return "exterior"
    for comodo in RETANGULOS:
        if (RETANGULOS[comodo] as Rect2).has_point(planta):
            return comodo
    return "corredor"


## Bits dos comodos que a caixa (AABB global) encosta.
func _bits_da_caixa(caixa: AABB) -> int:
    var planta := Rect2(caixa.position.x,
        -(caixa.position.z + caixa.size.z),
        caixa.size.x, caixa.size.z)
    var bits := 0
    for comodo in RETANGULOS:
        if planta.intersects(RETANGULOS[comodo]):
            bits |= int(BITS[comodo])
    if bits == 0:
        bits = int(BITS["exterior"])
    return bits


func _caixa_global(gi: GeometryInstance3D) -> AABB:
    if gi is MeshInstance3D:
        var mi := gi as MeshInstance3D
        if mi.mesh:
            return mi.global_transform * mi.get_aabb()
    return AABB(gi.global_position - Vector3.ONE * 0.1,
        Vector3.ONE * 0.2)


## Comodos visiveis a partir de um ponto de camera.
func comodos_visiveis(ponto: Vector3) -> Array:
    var atual: String = comodo_em(ponto)
    var lista: Array = [atual]
    lista.append_array(ADJACENTES[atual])
    if atual == "exterior":
        # Fase I: longe da porta (area comum/menu do
        # condominio), interior atras da fachada nao desenha;
        # perto da porta/janela os adjacentes voltam (sem
        # pop-in na aproximacao, limiar a 7 m da entrada)
        if ponto.distance_to(Vector3(0.0, ponto.y, -1.05)) > 7.0 \
                and ponto.x < 5.0 and ponto.z > -3.0:
            return ["exterior"]
        # andando em volta da casa, o lado onde a camera esta
        # mostra os comodos daquele lado (janela nao esvazia)
        var planta := Vector2(ponto.x, -ponto.z)
        if planta.x > 10.0:
            lista.append_array(["quarto_principal", "quarto_2",
                "banheiro", "corredor"])
        if planta.y < 0.0:
            lista.append_array(["quarto_2", "banheiro"])
        if planta.y > 6.0:
            lista.append_array(["quarto_principal"])
    return lista


func _gate_aberto(gate: String) -> bool:
    var cozinha = _main.get("_cozinha")
    var casa = _main.get("_casa")
    match gate:
        "freezer":
            return cozinha != null and cozinha.esta_aberto(
                "geladeira:Pivo_Porta_Freezer")
        "geladeira":
            return cozinha != null and cozinha.esta_aberto(
                "geladeira:Pivo_Porta_Geladeira")
        "armario_baixo":
            return cozinha != null and (cozinha.esta_aberto(
                "armario_baixo:Pivo_Porta_Esquerda")
                or cozinha.esta_aberto(
                    "armario_baixo:Pivo_Porta_Direita"))
        "armario_alto":
            return cozinha != null and (cozinha.esta_aberto(
                "armario_alto:Pivo_Porta_Esquerda")
                or cozinha.esta_aberto(
                    "armario_alto:Pivo_Porta_Direita"))
        "gaveteiro":
            if cozinha == null:
                return false
            for i in range(1, 4):
                if cozinha.esta_aberto(
                        "gaveteiro:Pivo_Gaveta_%d" % i):
                    return true
            return false
        "microondas":
            return cozinha != null and cozinha.esta_aberto(
                "microondas:Pivo_Porta_Microondas")
        "forno":
            return cozinha != null and cozinha.esta_aberto(
                "fogao_forno:Pivo_Porta_Forno")
        "guarda_roupa":
            return casa != null and (casa.esta_ligado(
                "guarda_roupa_porta_norte")
                or casa.esta_ligado("guarda_roupa_porta_sul"))
        "banheiro_fechado":
            return casa != null and casa.esta_ligado(
                "banheiro_espelho")
    return false


# ---------- classificacao (G5) ----------

## Gate de um no pela origem registrada na Fase A / local da
## rotina; "" se nao e conteudo fechado.
func _gate_do_no(no: Node) -> String:
    var atual: Node = no
    while atual != null and atual != _main:
        if atual.has_meta("fase_a_origem"):
            var origem: String = \
                String(atual.get_meta("fase_a_origem"))
            if origem.begins_with("freezer"):
                return "freezer"
            if origem.begins_with("geladeira"):
                return "geladeira"
            if origem.begins_with("armario_baixo"):
                return "armario_baixo"
            if origem.begins_with("armario_alto"):
                return "armario_alto"
            if origem.begins_with("gaveteiro"):
                return "gaveteiro"
            return ""
        if atual.name == "RoupasPenduradas" \
                or atual.name == "RoupaDobrada":
            return "guarda_roupa"
        if atual.name == "ArmarioEspelhoInterior":
            return "banheiro_fechado"
        atual = atual.get_parent()
    return ""


## Local atual de um item da rotina ("" se nao e item dela).
## Item fora do movel (mao/mesa/bancada...) nao e gate.
func _local_rotina(no: Node) -> String:
    var rotina = _main.get("_rotina")
    if rotina == null:
        return ""
    var itens: Dictionary = rotina.get("_itens")
    if itens == null:
        return ""
    var atual: Node = no
    while atual != null and atual != _main:
        for id in itens:
            if itens[id]["no"] == atual:
                return String(itens[id]["local"])
        atual = atual.get_parent()
    return ""


func _eh_sempre(no: Node) -> bool:
    var atual: Node = no
    while atual != null and atual != _main:
        if atual.name in SEMPRE_RAIZES \
                or atual.name == "BalaoFala":
            return true
        atual = atual.get_parent()
    return false


func _classificar(gi: GeometryInstance3D) -> void:
    if gi.has_meta("leveza_bits"):
        gi.layers = int(gi.get_meta("leveza_bits"))
        return
    if _eh_sempre(gi):
        gi.layers = BIT_SEMPRE
        return
    var local: String = _local_rotina(gi)
    if local != "":
        if GATES.has(local):
            gi.layers = int(GATES[local][0])
        else:
            gi.layers = _bits_da_caixa(_caixa_global(gi))
        return
    var gate: String = _gate_do_no(gi)
    if gate != "":
        gi.layers = int(GATES[gate][0])
        return
    if _sob_raiz(gi, "Exterior"):
        gi.layers = int(BITS["exterior"])
        return
    gi.layers = _bits_da_caixa(_caixa_global(gi))


func _sob_raiz(no: Node, nome: String) -> bool:
    var atual: Node = no
    while atual != null and atual != _main:
        if atual.name == nome:
            return true
        atual = atual.get_parent()
    return false


func _classificar_tudo() -> void:
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no == self:
            continue
        pilha.append_array(no.get_children())
        if no is GeometryInstance3D:
            var gi := no as GeometryInstance3D
            _classificar(gi)
            # sombra so de personagem e movel grande (G1)
            if gi is MeshInstance3D and not _eh_sempre(gi):
                var caixa: AABB = _caixa_global(gi)
                var maior: float = maxf(caixa.size.x,
                    maxf(caixa.size.y, caixa.size.z))
                if maior < 0.38:
                    gi.cast_shadow = GeometryInstance3D \
                        .SHADOW_CASTING_SETTING_OFF
            if _eh_dinamico(gi):
                _dinamicos.append(gi)
    for mi in _fundidos:
        _classificar(mi as GeometryInstance3D)


## Dinamico = pode mudar de comodo/gate: pecas, itens, objetos,
## utensilios, conteudo fechado e fundidos dentro de peca.
func _eh_dinamico(gi: GeometryInstance3D) -> bool:
    if _eh_sempre(gi):
        return false
    var atual: Node = gi
    while atual != null and atual != _main:
        var nome: String = atual.name
        if nome.begins_with("Peca_") \
                or nome.begins_with("Utensilio_") \
                or nome.begins_with("Objeto_") \
                or nome.begins_with("FaseA_") \
                or nome.begins_with("Rotina_") \
                or nome.begins_with("Pivo") \
                or atual.has_meta("fase_a_origem"):
            return true
        atual = atual.get_parent()
    return _gate_do_no(gi) != "" or _local_rotina(gi) != ""


## Material efetivo de uma superficie (override por superficie,
## override geral, material da malha, material da primitiva).
func _material_da_superficie(mi: MeshInstance3D,
        s: int) -> Material:
    var mat: Material = mi.get_surface_override_material(s)
    if mat == null:
        mat = mi.material_override
    if mat == null and mi.mesh:
        mat = mi.mesh.surface_get_material(s)
    if mat == null and mi.mesh is PrimitiveMesh:
        mat = (mi.mesh as PrimitiveMesh).material
    return mat


# ---------- fusao (G6) ----------

func _material_canonico(mat: Material) -> Array:
    ## [chave, material, assar_cor_no_vertice] ou [] se nao funde.
    if mat == null or not (mat is BaseMaterial3D):
        return []
    var m := mat as BaseMaterial3D
    if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA \
            or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX \
            or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
            or m.proximity_fade_enabled \
            or m.distance_fade_mode \
                != BaseMaterial3D.DISTANCE_FADE_DISABLED \
            or m.particles_anim_h_frames > 1:
        return []
    # recursos exoticos (rim/clearcoat/ao/altura/sss/refracao/
    # detalhe/backlight): indices do enum Feature, 0=emissao e
    # 1=normal ficam (entram na chave)
    for recurso in range(2, 11):
        if m.get_feature(recurso):
            return []
    var texturizado: bool = m.albedo_texture != null
    # cor vai pro vertice: sem textura, ou quando o material ja
    # usa vertex color como albedo (vertice carrega albedo*cor)
    var assar: bool = not texturizado \
        or m.vertex_color_use_as_albedo
    var chave: String = "|".join([
        str(m.shading_mode), str(m.diffuse_mode),
        str(m.specular_mode), str(m.cull_mode),
        snappedf(m.roughness, 0.05), snappedf(m.metallic, 0.05),
        snappedf(m.metallic_specular, 0.05),
        str(m.emission_enabled),
        m.emission.to_html() if m.emission_enabled else "",
        snappedf(m.emission_energy_multiplier, 0.01) \
            if m.emission_enabled else "",
        str(m.emission_operator),
        str(m.albedo_texture.get_rid()) if texturizado else "",
        m.albedo_color.to_html() if texturizado \
            and not m.vertex_color_use_as_albedo else "",
        str(m.texture_filter), str(m.texture_repeat),
        str(m.uv1_scale), str(m.uv1_offset),
        str(m.vertex_color_use_as_albedo),
        str(m.transparency),
        snappedf(m.alpha_scissor_threshold, 0.01),
        str(m.get_feature(1)),
        str(m.normal_texture.get_rid()) \
            if m.normal_texture else "",
        snappedf(m.normal_scale, 0.01),
        str(m.roughness_texture.get_rid()) \
            if m.roughness_texture else "",
        str(m.metallic_texture.get_rid()) \
            if m.metallic_texture else "",
        str(m.emission_texture.get_rid()) \
            if m.emission_enabled and m.emission_texture else "",
        str(m.vertex_color_is_srgb),
    ])
    if _materiais_canonicos.has(chave):
        return [chave, _materiais_canonicos[chave], assar]
    var novo := m.duplicate() as BaseMaterial3D
    novo.roughness = snappedf(m.roughness, 0.05)
    novo.metallic = snappedf(m.metallic, 0.05)
    novo.metallic_specular = snappedf(m.metallic_specular, 0.05)
    if assar:
        novo.albedo_color = Color.WHITE
        novo.vertex_color_use_as_albedo = true
    _materiais_canonicos[chave] = novo
    return [chave, novo, assar]


## Funde as superficies de `malhas` em grupos por (camadas,
## material, sombra) sob `pai`, com vertices no espaco de `pai`.
## Devolve quantos originais foram escondidos.
func _fundir(malhas: Array, pai: Node3D,
        prefixo: String) -> int:
    var grupos := {}
    var escondidos := 0
    var inversa_pai: Transform3D = \
        pai.global_transform.affine_inverse()
    for item in malhas:
        var mi := item as MeshInstance3D
        if mi == null or mi.mesh == null or mi.skin != null:
            continue
        if not _todas_superficies_fundem(mi):
            continue
        var rel: Transform3D = inversa_pai * mi.global_transform
        var matriz_normal: Basis = rel.basis.inverse().transposed()
        var caixa: AABB = _caixa_global(mi)
        var maior: float = maxf(caixa.size.x,
            maxf(caixa.size.y, caixa.size.z))
        var projeta: bool = maior >= 0.38 and mi.cast_shadow \
            != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        for s in mi.mesh.get_surface_count():
            var mat: Material = _material_da_superficie(mi, s)
            var canonico: Array = _material_canonico(mat)
            if canonico.is_empty():
                continue
            var arrays: Array = mi.mesh.surface_get_arrays(s)
            var ossos = arrays[Mesh.ARRAY_BONES]
            if ossos != null and ossos.size() > 0:
                continue
            var bits_chave: int = _bits_da_caixa(caixa) \
                if pai == self else 0
            var chave: String = prefixo + "|" \
                + str(bits_chave) + "|" \
                + String(canonico[0]) + "|" + str(projeta)
            if not grupos.has(chave):
                grupos[chave] = {
                    "material": canonico[1], "assar": canonico[2],
                    "cor": (mat as BaseMaterial3D).albedo_color,
                    "vertices": PackedVector3Array(),
                    "normais": PackedVector3Array(),
                    "uvs": PackedVector2Array(),
                    "cores": PackedColorArray(),
                    "indices": PackedInt32Array(),
                    "projeta": projeta, "origens": {},
                }
            var g: Dictionary = grupos[chave]
            # cor assada e por superficie: se o grupo mistura
            # cores, cada vertice carrega a sua (g["cor"] muda)
            var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var normais = arrays[Mesh.ARRAY_NORMAL]
            var uvs = arrays[Mesh.ARRAY_TEX_UV]
            var cores = arrays[Mesh.ARRAY_COLOR]
            var indices = arrays[Mesh.ARRAY_INDEX]
            var base: int = (g["vertices"] as PackedVector3Array).size()
            var cor_superficie: Color = \
                (mat as BaseMaterial3D).albedo_color
            for i in verts.size():
                g["vertices"].append(rel * verts[i])
                var n: Vector3 = normais[i] if normais != null \
                    else Vector3.UP
                g["normais"].append(
                    (matriz_normal * n).normalized())
                g["uvs"].append(uvs[i] if uvs != null
                    else Vector2.ZERO)
                var cor: Color = cor_superficie
                if cores != null and (mat as BaseMaterial3D) \
                        .vertex_color_use_as_albedo:
                    cor = cor_superficie * cores[i]
                elif cores != null and not bool(g["assar"]):
                    cor = cores[i]
                g["cores"].append(cor)
            if indices != null and indices.size() > 0:
                var ordem: Array = []
                for idx in indices:
                    ordem.append(base + int(idx))
                if rel.basis.determinant() < 0.0:
                    for t in range(0, ordem.size(), 3):
                        var tmp: int = ordem[t + 1]
                        ordem[t + 1] = ordem[t + 2]
                        ordem[t + 2] = tmp
                for idx in ordem:
                    g["indices"].append(idx)
            else:
                for i in verts.size():
                    g["indices"].append(base + i)
            g["origens"][mi.get_instance_id()] = mi
    for chave in grupos:
        var g: Dictionary = grupos[chave]
        if (g["vertices"] as PackedVector3Array).is_empty():
            continue
        var malha := ArrayMesh.new()
        var arrays: Array = []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = g["vertices"]
        arrays[Mesh.ARRAY_NORMAL] = g["normais"]
        arrays[Mesh.ARRAY_TEX_UV] = g["uvs"]
        if bool(g["assar"]) or (g["material"] as BaseMaterial3D) \
                .vertex_color_use_as_albedo:
            arrays[Mesh.ARRAY_COLOR] = g["cores"]
        arrays[Mesh.ARRAY_INDEX] = g["indices"]
        malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
            arrays)
        malha.surface_set_material(0, g["material"])
        var mi := MeshInstance3D.new()
        mi.name = "Fundido_" + prefixo
        mi.mesh = malha
        var projeta: bool = bool(g["projeta"])
        if pai == self and projeta:
            # sol: so estrutura e exterior projetam no estatico
            # (parede/janela desenham a mancha de sol; decoracao
            # fixa nao precisa redesenhar no passe de sombra)
            projeta = false
            for origem in g["origens"].values():
                if _sob_raiz(origem, "Estrutura") \
                        or _sob_raiz(origem, "Exterior"):
                    projeta = true
                    break
        mi.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_ON if projeta \
            else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pai.add_child(mi)
        if pai == self:
            mi.set_meta("leveza_bits",
                int(chave.split("|")[1]))
            _fundidos.append(mi)
        elif _eh_dinamico(mi):
            _dinamicos.append(mi)
        for id in g["origens"]:
            var origem := g["origens"][id] as MeshInstance3D
            origem.visible = false
            escondidos += 1
    return escondidos


func _todas_superficies_fundem(mi: MeshInstance3D) -> bool:
    if mi.mesh == null:
        return false
    for s in mi.mesh.get_surface_count():
        var mat: Material = _material_da_superficie(mi, s)
        if _material_canonico(mat).is_empty():
            return false
        var arrays: Array = mi.mesh.surface_get_arrays(s)
        var ossos = arrays[Mesh.ARRAY_BONES]
        if ossos != null and ossos.size() > 0:
            return false
    return true


## Malhas descendentes de `raiz` fora de subarvores excluidas.
func _coletar(raiz: Node, excluir_prefixos: Array,
        so_com_owner: bool) -> Array:
    var lista: Array = []
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        var excluido := false
        for prefixo in excluir_prefixos:
            if no != raiz and no.name.begins_with(prefixo):
                excluido = true
                break
        if excluido:
            continue
        pilha.append_array(no.get_children())
        if no is MeshInstance3D and no != raiz:
            var mi := no as MeshInstance3D
            if not mi.visible:
                continue  # oculto no GLB nao ressuscita na fusao
            if mi.name.contains("Lampada"):
                continue  # bulbo acompanha interruptor (main)
            if _sem(String(mi.name)):
                continue
            if so_com_owner and mi.owner == null:
                continue
            lista.append(mi)
    return lista


func _fundir_estatico() -> void:
    if _sem("estatico"):
        return
    var malhas: Array = []
    var sem: Array = []
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--leveza-sem="):
            sem = a.trim_prefix("--leveza-sem=").split(",")
    for nome in RAIZES_FIXAS:
        if nome in sem:
            continue
        var raiz: Node = _main.get_node_or_null(nome)
        if raiz:
            malhas.append_array(_coletar(raiz, [], false))
    # modulos fixos da cozinha (fora das portas/gavetas)
    var cozinha = _main.get("_cozinha")
    if cozinha and not ("CozinhaInterativa" in sem):
        for filho in cozinha.get_children():
            if filho.name.begins_with("Modulo_"):
                malhas.append_array(
                    _coletar(filho, ["Pivo_", "FaseA_", "Rotina_"], false))
    # casa interativa estatica (banheiro, guarda-roupa casca,
    # livros): fora de pivos, roupas, interior do espelho, agua
    var casa = _main.get("_casa")
    if casa and not ("CasaInterativa" in sem):
        malhas.append_array(_coletar(casa,
            ["Pivo", "RoupasPenduradas", "RoupaDobrada",
             "ArmarioEspelhoInterior", "Agua", "ConeChuveiro"],
            false))
    # placas de interruptor + chao externo do main
    var teclas: Dictionary = _main.get("_teclas")
    for corpo in get_tree().get_nodes_in_group("interruptores"):
        for filho in corpo.get_children():
            if filho is MeshInstance3D and (teclas == null
                    or filho not in teclas.values()):
                malhas.append(filho)
    for filho in _main.get_children():
        if filho is MeshInstance3D:
            malhas.append(filho)
    _fundir(malhas, self, "estatico")


func _sem(nome: String) -> bool:
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--leveza-sem=") and nome in \
                a.trim_prefix("--leveza-sem=").split(","):
            return true
    return false


func _fundir_pecas_e_objetos() -> void:
    # pecas do inventario: funde o GLB dentro da peca (pivos e
    # acrescimos de outros modulos ficam de fora)
    var pecas: Dictionary = _main.get("_pecas")
    if pecas and not _sem("pecas"):
        for id in pecas:
            var no: Node3D = pecas[id]["no"]
            var malhas: Array = _coletar(no,
                ["Pivo_", "FaseA_", "Objeto_", "Utensilio_",
                 "Ancora", "Corpo", "Cobertor", "TelaTV",
                 "TelaPC", "LuminariaMesa", "BarrasTrabalho",
                 "CartoesTrabalho", "Rotina_", "ConteudoRotina"],
                false)
            if malhas.size() > 1:
                _fundir(malhas, no, "peca_" + id)
    # utensilios e objetos pegaveis: funde dentro do raiz
    var cozinha = _main.get("_cozinha")
    if cozinha and not _sem("utensilios"):
        var utensilios: Dictionary = cozinha.get("_utensilios")
        if utensilios:
            for id in utensilios:
                var no2: Node3D = utensilios[id]["no"]
                var malhas2: Array = _coletar(no2, ["Corpo", "ConteudoRotina"], false)
                if malhas2.size() > 1:
                    _fundir(malhas2, no2, "utensilio_" + id)
    var casa = _main.get("_casa")
    if casa and not _sem("objetos"):
        var objetos: Dictionary = casa.get("_objetos")
        if objetos:
            for id in objetos:
                var no3: Node3D = objetos[id]["no"]
                var malhas3: Array = _coletar(no3, ["Corpo"], false)
                if malhas3.size() > 1:
                    _fundir(malhas3, no3, "objeto_" + id)
    var papel: Node3D = _main.get("_papel_raiz")
    if papel:
        var malhas_papel: Array = _coletar(papel, ["Corpo"], false)
        if malhas_papel.size() > 1:
            _fundir(malhas_papel, papel, "papel")
    # folhas de porta/gaveta: funde dentro do pivo
    var portas: Dictionary = _main.get("_portas")
    if portas and not _sem("portas"):
        for id in portas:
            var pivo: Node3D = portas[id]["pivo"]
            var malhas4: Array = _coletar(pivo, ["Corpo"], false)
            if malhas4.size() > 1:
                _fundir(malhas4, pivo, "porta_" + id)
    if cozinha and not _sem("articulados"):
        var articulados: Dictionary = cozinha.get("_articulados")
        if articulados:
            for id in articulados:
                var pivo2: Node3D = articulados[id]["pivo"]
                var malhas5: Array = _coletar(pivo2,
                    ["Corpo", "FaseA_", "Rotina_"], false)
                if malhas5.size() > 1:
                    _fundir(malhas5, pivo2, "articulado")
    if casa and not _sem("casa_pivos"):
        var interativos: Dictionary = casa.get("_interativos")
        if interativos:
            for id in interativos:
                var pivo3: Node3D = interativos[id]["pivo"]
                if pivo3 == null or not (pivo3 is Node3D):
                    continue
                var malhas6: Array = _coletar(pivo3, ["Corpo"],
                    false)
                if malhas6.size() > 1:
                    _fundir(malhas6, pivo3, "casa_" + id)


# ---------- luzes (G1) ----------

func _configurar_luzes() -> void:
    var luzes: Dictionary = _main.get("_luzes")
    if luzes:
        for comodo in luzes:
            var lista: Array = luzes[comodo]
            for i in lista.size():
                var luz := lista[i] as OmniLight3D
                # teto quente enxuto; janela fria mais curta
                luz.omni_range = minf(luz.omni_range,
                    5.5 if i == 0 else 4.0)
                luz.distance_fade_enabled = true
                luz.distance_fade_begin = 10.0
                luz.distance_fade_length = 3.0
                # debug 2026-12-27: mascara com adjacentes fazia
                # a omni (sem sombra) atravessar a parede e
                # acender o comodo vizinho — objeto mudava de
                # luz conforme o comodo da camera. So o proprio
                # comodo + personagens (sempre); o vizinho visto
                # pela porta ja tem a omni de teto dele ligada
                # (comodos visiveis em _atualizar_luzes). De
                # quebra, menos luz por objeto.
                luz.light_cull_mask = BIT_SEMPRE \
                    | int(BITS[comodo])
    # TV e luminaria: emissivo + luz so ligadas (casa alterna
    # o visible); aqui mascara/alcance/fade
    for nome in ["LuzTV", "LuzLuminaria"]:
        var luz2: OmniLight3D = _achar_luz(nome)
        if luz2:
            luz2.omni_range = minf(luz2.omni_range, 3.0)
            luz2.distance_fade_enabled = true
            luz2.distance_fade_begin = 8.0
            luz2.distance_fade_length = 2.0
    var sol := _main.get_node_or_null("Sol") \
        as DirectionalLight3D
    if sol:
        sol.directional_shadow_max_distance = 18.0


func _achar_luz(nome: String) -> OmniLight3D:
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no == self:
            continue
        pilha.append_array(no.get_children())
        if no is OmniLight3D and no.name == nome:
            return no as OmniLight3D
    return null


func _bits_adjacentes(comodo: String) -> int:
    var bits := 0
    for vizinho in ADJACENTES.get(comodo, []):
        bits |= int(BITS[vizinho])
    return bits


## Luzes de comodo ativas p/ uma camera: teto nos visiveis,
## janela so no comodo da camera. Respeita o interruptor.
func _atualizar_luzes(comodo_camera: String,
        visiveis: Array, com_tv := false) -> void:
    var luzes: Dictionary = _main.get("_luzes")
    var acesa: Dictionary = _main.get("_luz_acesa")
    if luzes == null:
        return
    for comodo in luzes:
        var ligada: bool = acesa == null \
            or bool(acesa.get(comodo, true))
        var lista: Array = luzes[comodo]
        for i in lista.size():
            var luz := lista[i] as OmniLight3D
            var ativa: bool = ligada and comodo in visiveis \
                and (i == 0 or comodo == comodo_camera)
            if luz.visible != ativa:
                luz.visible = ativa
    if not com_tv:
        return
    # TV/luminaria acompanham o comodo onde a peca esta
    for nome in ["LuzTV", "LuzLuminaria"]:
        var luz2: OmniLight3D = _achar_luz(nome)
        if luz2:
            var comodo2: String = comodo_em(luz2.global_position)
            luz2.light_cull_mask = BIT_SEMPRE \
                | int(BITS[comodo2])


func luzes_ativas() -> int:
    var n := 0
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no == self:
            continue
        pilha.append_array(no.get_children())
        if no is OmniLight3D and (no as OmniLight3D).visible \
                and (no as OmniLight3D).is_visible_in_tree():
            n += 1
    return n


# ---------- mascara da camera / sol ----------

func _ponto_camera() -> Vector3:
    var camera: Camera3D = get_viewport().get_camera_3d()
    return camera.global_position if camera else Vector3.ZERO


func _atualizar_mascara(forcar := false) -> void:
    var camera: Camera3D = get_viewport().get_camera_3d()
    if camera == null:
        return
    var ponto: Vector3 = camera.global_position
    var comodo: String = comodo_em(ponto)
    var visiveis: Array = comodos_visiveis(ponto)
    # cutscene (2026-12-28): a camera do diretor atravessa a
    # casa inteira em 8 s olhando pro comodo SEGUINTE; a
    # mascara por comodo da jogadora cortava quarto/banheiro
    # ate a camera entrar no corredor (pop/distorcao na
    # intro). So durante a cena ela ve tudo (o diretor ja
    # pedia 0xFFFFF, mas este _process sobrescrevia); ao
    # devolver, o id da camera muda e a mascara normal volta.
    if camera.name == "CameraCutscene":
        visiveis = BITS.keys()
        _mascara_atual = 0xFFFFF
        _camera_room = comodo
        _camera_aplicada_id = camera.get_instance_id()
        camera.cull_mask = 0xFFFFF
        var sol_cena := _main.get_node_or_null("Sol") \
            as DirectionalLight3D
        if sol_cena:
            sol_cena.light_cull_mask = 0xFFFFF
        _atualizar_luzes(comodo, visiveis, true)
        return
    var mascara: int = BIT_SEMPRE | BIT_LETREIRO
    for v in visiveis:
        mascara |= int(BITS[v])
    for gate in GATES:
        if GATES[gate][1] in visiveis and _gate_aberto(gate):
            mascara |= int(GATES[gate][0])
    # cache vale so p/ a MESMA camera: na troca cutscene ->
    # jogadora (mesmo comodo/mascara), sem isto o retorno
    # antecipado deixava a camera do jogo com a mascara velha
    # (exterior) e o quarto nao renderizava ate sair e voltar
    if not forcar and mascara == _mascara_atual \
            and comodo == _camera_room \
            and camera.get_instance_id() == _camera_aplicada_id:
        return
    _mascara_atual = mascara
    _camera_room = comodo
    _camera_aplicada_id = camera.get_instance_id()
    camera.cull_mask = mascara
    var sol := _main.get_node_or_null("Sol") \
        as DirectionalLight3D
    if sol:
        sol.light_cull_mask = mascara
    _atualizar_luzes(comodo, visiveis, true)


## Troca de camera (fim/cancelar da cutscene): reaplica ja,
## sem esperar o proximo _process renderizar 1 frame errado.
func reaplicar_mascara() -> void:
    _atualizar_mascara(true)


func _process(delta: float) -> void:
    _atualizar_mascara()
    if _camera_room != "":
        _atualizar_luzes(_camera_room,
            comodos_visiveis(_ponto_camera()))
    _tempo_reclassificar += delta
    if _tempo_reclassificar >= 0.25:
        _tempo_reclassificar = 0.0
        for gi in _dinamicos:
            if is_instance_valid(gi):
                _classificar(gi as GeometryInstance3D)


## Prova p/ suite: mascara por comodo, gate fechado fora,
## teto de luzes, fusao reduziu superficies/materiais.
func testar() -> Dictionary:
    var visiveis_sala: Array = comodos_visiveis(
        Vector3(2.0, 1.5, -1.5))
    var mascara_sala: int = BIT_SEMPRE
    for v in visiveis_sala:
        mascara_sala |= int(BITS[v])
    var max_luzes := 0
    var luzes: Dictionary = _main.get("_luzes")
    for comodo in BITS:
        var ponto := Vector3(2.0, 1.5, -1.5)
        match comodo:
            "cozinha":
                ponto = Vector3(2.0, 1.5, -5.0)
            "corredor":
                ponto = Vector3(5.0, 1.5, -3.0)
            "banheiro":
                ponto = Vector3(6.5, 1.5, -1.5)
            "quarto_principal":
                ponto = Vector3(7.5, 1.5, -4.5)
            "quarto_2":
                ponto = Vector3(8.5, 1.5, -1.5)
            "exterior":
                ponto = Vector3(-2.0, 1.5, -1.0)
        var vis: Array = comodos_visiveis(ponto)
        var n := 0
        if luzes:
            for c in luzes:
                if c in vis:
                    n += 1  # teto
                    if c == comodo and luzes[c].size() > 1:
                        n += 1  # janela
        max_luzes = maxi(max_luzes, n)
    return {
        "sala_sem_banheiro": not ("banheiro" in visiveis_sala)
            and not ("quarto_principal" in visiveis_sala),
        "sala_com_adjacentes": "cozinha" in visiveis_sala
            and "corredor" in visiveis_sala
            and "exterior" in visiveis_sala,
        "gate_fechado_fora": (mascara_sala
            & int(GATES["geladeira"][0])) == 0,
        "max_luzes_comodo": max_luzes,
        "superficies_antes": _stats["antes"]["superficies"],
        "superficies_depois": _stats["depois"]["superficies"],
        "materiais_antes": _stats["antes"]["materiais"],
        "materiais_depois": _stats["depois"]["materiais"],
        "fundidas": _fundidos.size(),
    }


## Debug: superficies que a mascara de um ponto desenharia,
## por raiz, + projetores de sombra do sol.
func _dump_mascara(ponto: Vector3) -> void:
    var visiveis: Array = comodos_visiveis(ponto)
    var mascara: int = BIT_SEMPRE | BIT_LETREIRO
    for v in visiveis:
        mascara |= int(BITS[v])
    var cont := {}
    var sombra := 0
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh == null or not mi.is_visible_in_tree():
                continue
            if mi.layers & mascara == 0:
                continue
            var caminho: NodePath = _main.get_path_to(mi)
            var topo: String = String(caminho.get_name(0)) \
                if caminho.get_name_count() > 0 else "?"
            if topo.begins_with("Peca_") \
                    or caminho.get_name_count() > 1:
                topo += "/" + String(caminho.get_name(1)) \
                    if caminho.get_name_count() > 1 else ""
            cont[topo] = int(cont.get(topo, 0)) \
                + mi.mesh.get_surface_count()
            if mi.cast_shadow != GeometryInstance3D \
                    .SHADOW_CASTING_SETTING_OFF:
                sombra += mi.mesh.get_surface_count()
        elif no is Label3D:
            var rotulo := no as Label3D
            if rotulo.is_visible_in_tree() \
                    and rotulo.layers & mascara != 0:
                cont["Label3D"] = int(cont.get("Label3D", 0)) + 1
    var chaves: Array = cont.keys()
    chaves.sort_custom(
        func(a, b): return int(cont[a]) > int(cont[b]))
    var total := 0
    for c in chaves:
        total += int(cont[c])
        print("LEVEZA_DUMP ", c, " superficies=", cont[c])
    print("LEVEZA_DUMP_TOTAL superficies=", total,
        " sombra_superficies=", sombra,
        " comodos=", visiveis)
