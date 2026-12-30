extends Node3D
## K27 (Lista 3, Onda 1): planta termometro da casa.
##
## O vasinho que ja vivia na mesa de centro (casa_interativa,
## objeto pegavel "vaso_sala") vira o termometro: a umidade
## cai com as horas de jogo (logica_dia chama decair(h)) e
## regar (T perto dela, canal de 4 s na logica) compete com
## o resto do dia. Sem HUD nova: o estado le no corpo dela.
##
##   floresce  umidade >= 65: folhas erguidas e vivas,
##             3 flores rosas abertas, terra escura/umida
##   bem       35..65: verde erguida, sem flor
##   murcha    < 35: folhas caidas e amareladas, caule
##             torto, terra clara/seca, sem flor
##
## Adota o no do vasinho (mesmo no, sem copia: continua
## pegavel/pousavel pela casa_interativa) e troca so a
## folhagem decorativa por folhas articuladas leves.
## Orcamento: <= 300 tris no total (medidas() prova).
## A transicao entre estados e um lerp curto no _process,
## so enquanto o visual nao chegou no alvo (custo ~zero).

signal estado_mudou(estado: String)

const UMIDADE_FLORESCE := 65.0
const UMIDADE_MURCHA := 35.0
## Cai ~37/dia de jogo (17 h): esquecida, murcha no 2o dia;
## regar (+55) segura ~1 dia e meio. Numero de playtest.
const DECAIMENTO_POR_HORA := 2.2
const GANHO_REGAR := 55.0
const FOLHAS := 5

var umidade := 70.0  # nasce bem, quase florescendo

var _raiz: Node3D          # no do vasinho (adotado ou proprio)
var _corpo: Node3D         # partes vivas (fora da fusao G)
var _caule: MeshInstance3D
var _terra: MeshInstance3D
var _pivos: Array = []     # pivo de cada folha (gira p/ cair)
var _folhas: Array = []    # malha de cada folha
var _flores: Array = []
var _mats := {}
var _estado := ""
# alvo visual do estado + valor atual (lerp no _process)
var _alvo := {}
var _visual := {"queda": 0.0, "escala": 1.0, "flor": 1.0}


func setup(main) -> void:
    _raiz = _achar_vasinho(main)
    if _raiz == null:
        # sem mesa de centro/vasinho (casa vazia de teste):
        # nasce onde o vasinho nasceria, sem quebrar nada
        _raiz = Node3D.new()
        _raiz.name = "PlantaTermometro"
        _raiz.position = Vector3(2.76, 0.462, -1.45)
        add_child(_raiz)
        _cilindro(_raiz, Vector3(0, 0.05, 0), 0.042, 0.10,
            _mat("vaso", Color(0.88, 0.86, 0.82)), "Vaso")
    else:
        # folhagem decorativa antiga sai; o vaso fica
        for nome in ["Folhagem", "Flor"]:
            var parte := _achar(_raiz, nome)
            if parte:
                parte.visible = false
        var vaso := _achar(_raiz, "Vaso") as MeshInstance3D
        if vaso:
            var cil := CylinderMesh.new()
            cil.top_radius = 0.042
            cil.bottom_radius = 0.042
            cil.height = 0.10
            cil.radial_segments = 7
            cil.rings = 1
            vaso.mesh = cil
    _construir()
    _aplicar_estado(true)


func _achar_vasinho(main) -> Node3D:
    if main == null or main.get("_casa") == null:
        return null
    var objetos: Dictionary = main._casa.get("_objetos")
    if objetos == null or not objetos.has("vaso_sala"):
        return null
    return objetos["vaso_sala"]["no"]


func _construir() -> void:
    # "Corpo*" e o prefixo que a leveza_estrutural pula na
    # fusao de objetos: sem isso as folhas fundiam numa
    # malha estatica e o estado nao lia mais
    _corpo = Node3D.new()
    _corpo.name = "CorpoPlantaTermometro"
    # 1,3x: vasinho de 0,20 m nao lia o estado de longe
    _corpo.scale = Vector3.ONE * 1.3
    _raiz.add_child(_corpo)
    _terra = _cilindro(_corpo, Vector3(0, 0.098, 0), 0.038,
        0.012, _mat("terra_umida", Color(0.24, 0.16, 0.10)),
        "Terra")
    _caule = _cilindro(_corpo, Vector3(0, 0.145, 0), 0.008,
        0.10, _mat("caule", Color(0.30, 0.48, 0.26)), "Caule")
    for i in FOLHAS:
        var pivo := Node3D.new()
        pivo.name = "PivoFolha%d" % i
        pivo.position = Vector3(0, 0.16 + (i % 3) * 0.022, 0)
        pivo.rotation.y = TAU * float(i) / FOLHAS + 0.35
        _corpo.add_child(pivo)
        _pivos.append(pivo)
        # folha = cone achatado apontando p/ fora e p/ cima;
        # o pivo gira em Z p/ ela cair quando murcha
        var folha := MeshInstance3D.new()
        var cone := CylinderMesh.new()
        cone.top_radius = 0.0
        cone.bottom_radius = 0.030
        cone.height = 0.17
        cone.radial_segments = 4
        cone.rings = 1
        folha.mesh = cone
        folha.name = "Folha"
        folha.position = Vector3(0.055, 0.045, 0)
        folha.rotation.z = -0.85
        folha.scale = Vector3(1.0, 1.0, 0.45)
        folha.material_override = _mat("folha_bem",
            Color(0.26, 0.58, 0.30))
        folha.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pivo.add_child(folha)
        _folhas.append(folha)
    # 3 flores no topo (so aparecem florescendo)
    var posicoes := [Vector3(0.0, 0.265, 0.0),
        Vector3(0.045, 0.235, 0.02),
        Vector3(-0.04, 0.24, -0.025)]
    for pos in posicoes:
        var flor := MeshInstance3D.new()
        var esfera := SphereMesh.new()
        esfera.radius = 0.026
        esfera.height = 0.052
        esfera.radial_segments = 5
        esfera.rings = 2
        flor.mesh = esfera
        flor.name = "FlorTermometro"
        flor.position = pos
        flor.scale = Vector3(1.0, 0.8, 1.0)
        flor.material_override = _mat("flor",
            Color(0.92, 0.30, 0.52))
        flor.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _corpo.add_child(flor)
        _flores.append(flor)


# ---------- estado / umidade ----------

func estado() -> String:
    if umidade >= UMIDADE_FLORESCE:
        return "floresce"
    if umidade < UMIDADE_MURCHA:
        return "murcha"
    return "bem"


func rotulo_estado() -> String:
    match estado():
        "floresce":
            return "florescendo"
        "murcha":
            return "murcha — esquecida"
    return "bem"


## Horas de jogo passam (logica_dia._decair). Sem relogio
## proprio: pausar o dia pausa a planta, como o resto.
func decair(horas: float) -> void:
    if horas <= 0.0:
        return
    umidade = clampf(umidade
        - DECAIMENTO_POR_HORA * horas, 0.0, 100.0)
    _aplicar_estado()


func regar() -> String:
    umidade = clampf(umidade + GANHO_REGAR, 0.0, 100.0)
    _aplicar_estado()
    return estado()


## API p/ teste/screenshot: forca a umidade (0..100).
func definir_umidade(valor: float, imediato := false) -> void:
    umidade = clampf(valor, 0.0, 100.0)
    _aplicar_estado(imediato)


func posicao() -> Vector3:
    return _raiz.global_position if _raiz else global_position


func _aplicar_estado(imediato := false) -> void:
    var novo := estado()
    match novo:
        "floresce":
            _alvo = {"queda": 0.0, "escala": 1.12, "flor": 1.0}
            _trocar_materiais("folha_viva",
                Color(0.20, 0.66, 0.30), "terra_umida",
                Color(0.24, 0.16, 0.10))
        "murcha":
            _alvo = {"queda": 1.0, "escala": 0.82, "flor": 0.0}
            _trocar_materiais("folha_murcha",
                Color(0.78, 0.52, 0.18), "terra_seca",
                Color(0.62, 0.50, 0.36))
        _:
            _alvo = {"queda": 0.25, "escala": 1.0, "flor": 0.0}
            _trocar_materiais("folha_bem",
                Color(0.26, 0.58, 0.30), "terra_bem",
                Color(0.38, 0.27, 0.17))
    if imediato:
        _visual = _alvo.duplicate()
        _desenhar()
    if novo != _estado:
        _estado = novo
        estado_mudou.emit(novo)


func _trocar_materiais(folha_nome: String, folha_cor: Color,
        terra_nome: String, terra_cor: Color) -> void:
    var mat_folha := _mat(folha_nome, folha_cor)
    for folha in _folhas:
        var mi := folha as MeshInstance3D
        mi.material_override = mat_folha
        # a leveza canoniza com override de superficie, que
        # vence o material_override: troca os dois
        mi.set_surface_override_material(0, mat_folha)
    if _terra:
        var mat_terra := _mat(terra_nome, terra_cor)
        _terra.material_override = mat_terra
        _terra.set_surface_override_material(0, mat_terra)


func _process(delta: float) -> void:
    if _alvo.is_empty():
        return
    var mudou := false
    for chave in _alvo:
        var atual := float(_visual[chave])
        var alvo := float(_alvo[chave])
        if absf(atual - alvo) > 0.002:
            _visual[chave] = move_toward(atual, alvo,
                delta * 0.45)
            mudou = true
    if mudou:
        _desenhar()


func _desenhar() -> void:
    var queda := float(_visual["queda"])
    var escala := float(_visual["escala"])
    for i in _pivos.size():
        var pivo := _pivos[i] as Node3D
        # cada folha cai um pouco diferente (leitura organica)
        pivo.rotation.z = -queda * (0.75 + 0.12 * (i % 3))
        pivo.scale = Vector3.ONE * escala
    if _caule:
        _caule.rotation.z = queda * 0.28
        _caule.scale = Vector3(1.0, escala, 1.0)
    var flor_escala := float(_visual["flor"])
    for flor in _flores:
        var f := flor as MeshInstance3D
        f.visible = flor_escala > 0.03
        f.scale = Vector3(1.0, 0.8, 1.0) * maxf(flor_escala, 0.01)


# ---------- medidas / save ----------

func medidas() -> Dictionary:
    var tris := 0
    var meshes := 0
    if _raiz:
        var pilha: Array = [_raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D:
                var mi := no as MeshInstance3D
                if mi.visible and mi.mesh:
                    meshes += 1
                    for s in mi.mesh.get_surface_count():
                        var arr := mi.mesh.surface_get_arrays(s)
                        var idx: PackedInt32Array = \
                            arr[Mesh.ARRAY_INDEX]
                        var verts: PackedVector3Array = \
                            arr[Mesh.ARRAY_VERTEX]
                        tris += (idx.size() if idx.size() > 0
                            else verts.size()) / 3
            pilha.append_array(no.get_children())
    return {"triangulos": tris, "meshes": meshes,
        "estado": estado(), "umidade": umidade}


func estado_save() -> Dictionary:
    return {"umidade": umidade}


func aplicar_estado_save(dados: Dictionary) -> void:
    definir_umidade(float(dados.get("umidade", 70.0)), true)


# ---------- primitivas leves (molde da Fase A) ----------

func _mat(nome: String, cor: Color) -> Material:
    if _mats.has(nome):
        return _mats[nome]
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = 0.85
    _mats[nome] = m
    return m


func _cilindro(pai: Node, pos: Vector3, raio: float,
        altura: float, mat: Material,
        nome := "Cilindro") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cil := CylinderMesh.new()
    cil.top_radius = raio
    cil.bottom_radius = raio
    cil.height = altura
    cil.radial_segments = 5
    cil.rings = 1
    mi.mesh = cil
    mi.position = pos
    mi.material_override = mat
    mi.name = nome
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pai.add_child(mi)
    return mi


func _achar(raiz: Node, nome: String) -> Node3D:
    if raiz == null:
        return null
    if raiz.name == nome and raiz is Node3D:
        return raiz
    for filho in raiz.get_children():
        var achado := _achar(filho, nome)
        if achado:
            return achado
    return null
