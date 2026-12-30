extends Node3D
## Cozinha interativa leve (assets antigos do Lukas ajustados):
## portas de armario/geladeira/forno/micro-ondas, gavetas, pia com
## cuba escavada e utensilios pegaveis com colisao. Os GLBs vivem
## em assets/cozinha_interativa/ (biblioteca.json mede tris/KB);
## geladeira e micro-ondas articulados substituem as pecas do
## inventario mantendo dimensoes/origem. O main.gd so liga mira,
## prompt e input neste componente.

signal articulado_alternado(id: String, aberto: bool)
signal utensilio_pego(id: String)
signal utensilio_colocado(id: String, superficie: String)
signal bloqueado(rotulo: String)

const DIR := "res://assets/cozinha_interativa/"
## Modulos fixos na bancada norte: [arquivo, planta x, planta y,
## altura da base]. Frente local +Z (sul, p/ dentro da cozinha).
const MODULOS := [
    ["gaveteiro", 0.42, 5.55, 0.0],
    ["fogao_forno", 1.05, 5.55, 0.0],
    ["pia_bancada", 2.00, 5.55, 0.0],
    ["armario_baixo", 3.25, 5.55, 0.0],
    ["armario_alto", 3.35, 5.72, 1.48],
]
## Pivos por modulo: [pivo, rotulo, tipo]. Tipo porta_esq/porta_dir
## gira em Y, forno gira em X (dobradica inferior), gaveta desliza.
const PIVOS_MODULO := {
    "gaveteiro": [
        ["Pivo_Gaveta_1", "gaveta de cima", "gaveta"],
        ["Pivo_Gaveta_2", "gaveta do meio", "gaveta"],
        ["Pivo_Gaveta_3", "gaveta de baixo", "gaveta"],
    ],
    "fogao_forno": [["Pivo_Porta_Forno", "porta do forno", "forno"]],
    "pia_bancada": [
        ["Pivo_Porta_Esquerda", "porta do armário da pia", "porta_esq"],
        ["Pivo_Porta_Direita", "porta do armário da pia", "porta_dir"],
    ],
    "armario_baixo": [
        ["Pivo_Porta_Esquerda", "porta do armário baixo", "porta_esq"],
        ["Pivo_Porta_Direita", "porta do armário baixo", "porta_dir"],
    ],
    "armario_alto": [
        ["Pivo_Porta_Esquerda", "porta do armário alto", "porta_esq"],
        ["Pivo_Porta_Direita", "porta do armário alto", "porta_dir"],
    ],
}
## Lukas (2026-12-27): a mesa de jantar nasce VAZIA -- os
## utensilios que ja nasciam postos (4 pratos, tigela, 2 copos,
## xicara, talheres na mesa + panela no fogao) sairam, pra
## fazer sentido pegar a louca do armario (rotina, Fase C),
## por na mesa, usar, lavar na pia e guardar de volta. A mesa
## e os itens que a rotina coloca dinamicamente ficam. A lista
## segue existindo (vazia) p/ save/foto/testes antigos nao
## quebrarem: ids que nao existem sao ignorados nas consultas.
const UTENSILIOS := []
## Ajuste 2 (2026-12-27): a folha direita do armario baixo
## atravessava a perna leste da bancada em L (FIXOS x>=3,77,
## planta y<=5,26). A dobradica original (x 3,844, y 5,282)
## nasce a leste do plano da perna e a 2,2 cm ao norte da
## face dela: qualquer abertura corta o canto, entao so
## limitar o angulo nao resolve, e deslocar o modulo p/
## oeste sobrepoe a folha esquerda na folha direita da pia
## (5,8 cm, medido nos GLBs). Solucao de canto de cozinha
## real: folha direita mais estreita (0,584 -> 0,461 m,
## dobradica local x 0,594 -> 0,470, mundo x 3,72) + faixa
## fixa de enchimento turquesa de 0,124 m no canto leste,
## no mesmo plano/material da folha, e teto de 90 graus.
## Aberta, o ponto mais a leste e o puxador (x 3,762):
## 8 mm livres da perna (3,77) em todo o arco. O modulo,
## o conteudo (panela/forma/oleo) e os vizinhos nao mexem;
## a forma (x local 0,03-0,41) e o oleo (0,17-0,39) seguem
## atras do vao da folha (0,008-0,470).
const BAIXO_DIR_PIVO_X := 0.470
const BAIXO_DIR_ESCALA_X := 0.79
## Angulo de abertura por articulado (graus); padrao 105.
const ANGULOS_ABERTURA := {
    "armario_baixo:Pivo_Porta_Direita": 90.0,
}

var _main
var _jogador: CharacterBody3D
var _camera: Camera3D
var _articulados := {}  # id -> {pivo, rotulo, tipo, aberto, ...}
var _utensilios := {}   # id -> {no, forma, rotulo, raio, ...}
var _carregando := ""
var _fantasma_valido := false
var _fantasma_superficie := ""
var _yaw_utensilio := 0.0
var _mat_ok: StandardMaterial3D
var _mat_ruim: StandardMaterial3D
var _mat_destaque: StandardMaterial3D

func B(x: float, y: float, altura: float = 0.0) -> Vector3:
    return Vector3(x, altura, -y)

func setup(main, jogador: CharacterBody3D,
        camera: Camera3D) -> void:
    _main = main
    _jogador = jogador
    _camera = camera
    _mat_ok = _material_brilho(Color(0.3, 1.0, 0.45, 0.45),
        Color(0.15, 0.8, 0.3))
    _mat_ruim = _material_brilho(Color(1.0, 0.3, 0.3, 0.45),
        Color(0.85, 0.15, 0.15))
    _mat_destaque = _material_brilho(Color(0.35, 0.9, 1.0, 0.28),
        Color(0.2, 0.75, 0.9))
    _criar_modulos_fixos()
    _registrar_peca_articulada("geladeira", [
        ["Pivo_Porta_Freezer", "porta do freezer", "auto"],
        ["Pivo_Porta_Geladeira", "porta da geladeira", "auto"],
    ])
    _registrar_peca_articulada("microondas", [
        ["Pivo_Porta_Microondas", "porta do micro-ondas", "auto"],
    ])
    _criar_utensilios()

func _material_brilho(cor: Color, emissao: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = cor
    m.emission_enabled = true
    m.emission = emissao
    m.emission_energy_multiplier = 0.7
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return m

# ---------- construcao ----------

func _criar_modulos_fixos() -> void:
    for dados in MODULOS:
        var arquivo: String = dados[0]
        var cena: PackedScene = load(DIR + arquivo + ".glb")
        if cena == null:
            push_warning("Cozinha interativa: falta " + arquivo)
            continue
        var no: Node3D = cena.instantiate()
        no.name = "Modulo_" + arquivo
        no.position = B(float(dados[1]), float(dados[2]),
            float(dados[3]))
        add_child(no)
        if arquivo == "armario_baixo":
            _ajustar_folha_direita_baixo(no)
        for pivo_dados in PIVOS_MODULO.get(arquivo, []):
            _registrar_articulado(arquivo + ":" + pivo_dados[0],
                no, pivo_dados[0], pivo_dados[1], pivo_dados[2], "")

## Ajuste 2: estreita a folha direita do armario baixo e
## fecha o canto leste com enchimento fixo (ver consts no
## topo). Roda antes de registrar os articulados p/ a
## colisao da folha nascer ja na medida nova.
func _ajustar_folha_direita_baixo(modulo: Node3D) -> void:
    var pivo := _achar(modulo, "Pivo_Porta_Direita")
    if pivo == null:
        return
    var material: Material = null
    for filho in pivo.get_children():
        if not (filho is Node3D):
            continue
        var parte := filho as Node3D
        parte.position.x *= BAIXO_DIR_ESCALA_X
        parte.scale.x *= BAIXO_DIR_ESCALA_X
        if material == null and parte is MeshInstance3D \
                and String(parte.name).contains("Porta_Direita") \
                and not String(parte.name).contains("Puxador") \
                and not String(parte.name).contains("Relevo"):
            var mi := parte as MeshInstance3D
            material = mi.get_surface_override_material(0)
            if material == null and mi.mesh:
                material = mi.mesh.surface_get_material(0)
    pivo.position.x = BAIXO_DIR_PIVO_X
    # enchimento de canto: mesma altura/plano da folha
    # (centro local y 0,472, z 0,268), relevo inset igual
    # ao das folhas; sem corpo de mira (nao e porta: mirar
    # nele nao promete abrir, e atras dele nao ha item)
    for dados in [["EnchimentoCanto_BaixoDireita",
            Vector3(0.124, 0.746, 0.024),
            Vector3(0.538, 0.472, 0.268)],
            ["EnchimentoCanto_Relevo",
            Vector3(0.070, 0.616, 0.006),
            Vector3(0.538, 0.472, 0.282)]]:
        var caixa := MeshInstance3D.new()
        caixa.name = dados[0]
        var mesh := BoxMesh.new()
        mesh.size = dados[1]
        caixa.mesh = mesh
        caixa.position = dados[2]
        if material:
            caixa.material_override = material
        modulo.add_child(caixa)

## Geladeira/micro-ondas sao pecas do inventario: os pivos moram
## dentro do GLB da peca e acompanham mover/girar/devolver.
func _registrar_peca_articulada(peca_id: String,
        pivos: Array) -> void:
    if not _main._pecas.has(peca_id):
        return
    var no: Node3D = _main._pecas[peca_id]["no"]
    for pivo_dados in pivos:
        _registrar_articulado(peca_id + ":" + pivo_dados[0], no,
            pivo_dados[0], pivo_dados[1], pivo_dados[2], peca_id)

func _achar(no: Node, nome: String) -> Node3D:
    if no.name == nome and no is Node3D:
        return no
    for filho in no.get_children():
        var achado := _achar(filho, nome)
        if achado:
            return achado
    return null

func _registrar_articulado(id: String, raiz: Node3D,
        nome_pivo: String, rotulo: String, tipo: String,
        peca_id: String) -> void:
    var pivo := _achar(raiz, nome_pivo)
    if pivo == null:
        push_warning("Cozinha interativa: sem pivo " + nome_pivo)
        return
    if tipo == "auto":
        # dobradica a esquerda do centro = folha estende p/ +X local
        var centro_local := _centro_local(raiz, pivo)
        tipo = "porta_esq" if centro_local.x < 0.0 else "porta_dir"
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 4  # camada 3: interativo (mira + corpo)
    corpo.collision_mask = 0
    corpo.name = "CorpoArticulado"
    corpo.set_meta("cozinha_id", id)
    pivo.add_child(corpo)
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    var aabb := _aabb_no_pivo(pivo)
    caixa.size = aabb.size
    forma.shape = caixa
    forma.position = aabb.get_center()
    corpo.add_child(forma)
    _articulados[id] = {
        "pivo": pivo, "rotulo": rotulo, "tipo": tipo,
        "aberto": false, "peca_id": peca_id, "forma": forma,
        "corpo": corpo,
        "pos_fechado": pivo.position, "rot_fechado": pivo.rotation,
        "angulo": float(ANGULOS_ABERTURA.get(id, 105.0)),
        "tween": null,
    }

func _centro_local(raiz: Node3D, pivo: Node3D) -> Vector3:
    return raiz.global_transform.affine_inverse() \
        * pivo.global_position

## AABB da geometria da folha/gaveta no espaco do pivo (colisao
## fiel sem caixa desenhada a mao por peca).
func _aabb_no_pivo(pivo: Node3D) -> AABB:
    var minimo := Vector3.INF
    var maximo := -Vector3.INF
    var pilha: Array = [pivo]
    var inversa := pivo.global_transform.affine_inverse()
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            var aabb := mi.get_aabb()
            for i in 8:
                var canto := aabb.position + Vector3(
                    aabb.size.x if i & 1 else 0.0,
                    aabb.size.y if i & 2 else 0.0,
                    aabb.size.z if i & 4 else 0.0)
                var local: Vector3 = inversa \
                    * (mi.global_transform * canto)
                minimo = minimo.min(local)
                maximo = maximo.max(local)
        pilha.append_array(no.get_children())
    if minimo == Vector3.INF:
        return AABB(Vector3(-0.1, 0.0, -0.02),
            Vector3(0.2, 0.2, 0.04))
    # espessura minima p/ o raio da mira nao atravessar a folha
    var tamanho := (maximo - minimo).max(Vector3(0.04, 0.04, 0.04))
    return AABB((minimo + maximo) * 0.5 - tamanho * 0.5, tamanho)

func _criar_utensilios() -> void:
    var mesa: Node3D = null
    if _main._pecas.has("mesa_jantar"):
        mesa = _main._pecas["mesa_jantar"]["no"]
    for dados in UTENSILIOS:
        var cena: PackedScene = load(DIR + dados[1] + ".glb")
        if cena == null:
            push_warning("Cozinha interativa: falta " + dados[1])
            continue
        var no: Node3D = cena.instantiate()
        no.name = "Utensilio_" + dados[0]
        var corpo := StaticBody3D.new()
        corpo.collision_layer = 4
        corpo.collision_mask = 0
        corpo.name = "CorpoUtensilio"
        corpo.set_meta("utensilio_id", dados[0])
        no.add_child(corpo)
        var forma := CollisionShape3D.new()
        var cilindro := CylinderShape3D.new()
        cilindro.radius = float(dados[3])
        cilindro.height = float(dados[4])
        forma.shape = cilindro
        forma.position = Vector3(0.0, float(dados[4]) * 0.5, 0.0)
        corpo.add_child(forma)
        # nasce sobre a mesa (filho dela: acompanha mover a mesa);
        # sem mesa colocada, nasce na bancada norte
        var superficie := "bancada"
        if mesa and _main._pecas["mesa_jantar"]["colocada"]:
            mesa.add_child(no)
            no.position = Vector3(float(dados[5]), 0.79,
                float(dados[6]))
            superficie = "mesa"
        else:
            add_child(no)
            no.global_position = Vector3(2.9 + float(dados[5]) * 0.5,
                0.97, -5.60 + float(dados[6]) * 0.5)
        if dados[0] == "panela":
            # panela nasce no fogao (centro da mesa tem a fruteira)
            if no.get_parent() != self:
                no.get_parent().remove_child(no)
                add_child(no)
            no.global_position = Vector3(0.92, 0.92, -5.66)
            no.rotation = Vector3.ZERO
            superficie = "fogao"
        _utensilios[dados[0]] = {
            "no": no, "forma": forma, "rotulo": dados[2],
            "raio": float(dados[3]), "altura": float(dados[4]),
            "superficie": superficie,
            "pos_mesa": Vector3(float(dados[5]), 0.79,
                float(dados[6])),
        }

# ---------- articulados: abrir/fechar ----------

var _tempo_process := 1.0  # G2: varredura 10x/s basta
var _assinatura_process := ""


func _process(delta: float) -> void:
    # G2: 10x/s, mas na hora se carregar/posicionar/colocada
    # mudar (forma de colisao nao pode atrasar a mira)
    _tempo_process += delta
    var assinatura: String = _main._carregando + "|" \
        + _main._posicionando
    for id in _articulados:
        var peca_id: String = _articulados[id]["peca_id"]
        if peca_id != "":
            assinatura += peca_id + str(
                _main._pecas[peca_id]["colocada"])
    if assinatura == _assinatura_process \
            and _tempo_process < 0.1:
        return
    _assinatura_process = assinatura
    _tempo_process = 0.0
    _process_corpo()


func _process_corpo() -> void:
    # porta de peca fora da casa (inventario/carregando) nao colide
    # nem fica aberta esperando: fecha e desliga a forma
    for id in _articulados:
        var a: Dictionary = _articulados[id]
        if a["peca_id"] == "":
            continue
        var peca: Dictionary = _main._pecas[a["peca_id"]]
        var ativa: bool = peca["colocada"] \
            and _main._carregando != a["peca_id"] \
            and _main._posicionando != a["peca_id"]
        (a["forma"] as CollisionShape3D).disabled = not ativa
        if not ativa and a["aberto"]:
            _definir_aberto(id, false, true)

func prompt_articulado(id: String) -> String:
    var a: Dictionary = _articulados[id]
    return "E — %s %s" % ["fechar" if a["aberto"] else "abrir",
        a["rotulo"]]

## RIDs das folhas de uma peca (fantasma de posicionar a
## propria geladeira/micro nao pode bloquear a si mesmo).
func rids_articulados(peca_id: String) -> Array:
    var rids: Array = []
    for id in _articulados:
        if _articulados[id]["peca_id"] == peca_id:
            rids.append(
                (_articulados[id]["corpo"] as StaticBody3D)
                .get_rid())
    return rids


## Fecha todas as folhas na hora (reset de teste/suite).
func fechar_tudo() -> void:
    for id in _articulados:
        if _articulados[id]["aberto"]:
            _definir_aberto(id, false, true)
    if carregando() != "":
        devolver()


func esta_aberto(id: String) -> bool:
    return _articulados.has(id) and bool(_articulados[id]["aberto"])

## Angulo de abertura (graus) da folha; 105 no geral, 90 na
## direita do armario baixo (Ajuste 2, canto da bancada em L).
func angulo_abertura(id: String) -> float:
    return float(_articulados[id]["angulo"]) \
        if _articulados.has(id) else 0.0

## Folha ainda no tween de abrir/fechar? Durante a
## animacao ela varre o raio da mira e a selecao flipava
## entre folha e item atras (prompt/E instaveis); a folha
## so vence a mira parada (Ajuste 2, main._atualizar_mira).
func folha_animando(id: String) -> bool:
    if not _articulados.has(id):
        return false
    var tween: Tween = _articulados[id]["tween"]
    return tween != null and tween.is_running()

func ids_articulados() -> Array:
    return _articulados.keys()

func alternar(id: String, instantaneo := false) -> bool:
    if not _articulados.has(id):
        return false
    if not _articulados[id]["aberto"] and not instantaneo \
            and (_jogador_no_caminho(_articulados[id])
                or _movel_no_caminho(_articulados[id]) != ""):
        bloqueado.emit(_articulados[id]["rotulo"])
        return false
    # abrir porta de armario/geladeira/freezer/micro com o
    # gesto Opening do Lukas; forno (puxa p/ baixo) e gaveta
    # ficam fora, fechar/instantaneo/rotina nao animam e maos
    # ocupadas recusam sem travar a interacao
    if not _articulados[id]["aberto"] and not instantaneo \
            and _articulados[id]["tipo"] in ["porta_esq",
                "porta_dir"] \
            and _jogador.has_method("tocar_abrir_coisas"):
        _jogador.tocar_abrir_coisas()
    _definir_aberto(id, not _articulados[id]["aberto"],
        instantaneo)
    Audio.efeito("selecionar_moveis", -2.0, true)
    return true

## A mae esta no arco/retangulo que a folha/gaveta vai varrer?
## (refino 2026-12-26: porta/gaveta nao abre atraves dela)
func _jogador_no_caminho(a: Dictionary) -> bool:
    var pivo: Node3D = a["pivo"]
    var jogador := Vector2(_jogador.global_position.x,
        _jogador.global_position.z)
    var forma: CollisionShape3D = a["forma"]
    var tamanho: Vector3 = (forma.shape as BoxShape3D).size
    if a["tipo"] == "gaveta":
        var centro := pivo.global_position + forma.position
        var de := Vector2(centro.x, centro.z)
        var frente := (pivo.global_transform.basis.z).normalized()
        var para := de + Vector2(frente.x, frente.z) * 0.38
        var ab := para - de
        var t := clampf((jogador - de).dot(ab)
            / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
        return jogador.distance_to(de + ab * t) < 0.45
    if a["tipo"] == "forno":
        var centro2 := pivo.global_position + Vector3(0.0, 0.0, 0.35)
        return jogador.distance_to(
            Vector2(centro2.x, centro2.z)) < 0.55
    var comprimento := maxf(tamanho.x, tamanho.z)
    var dir_fechada := Vector2(forma.position.x,
        forma.position.z).normalized()
    var base_yaw := pivo.global_rotation.y
    var sinal := -1.0 if a["tipo"] == "porta_esq" else 1.0
    var alvo_yaw := base_yaw + sinal \
        * deg_to_rad(float(a["angulo"]))
    var dobradica := Vector2(pivo.global_position.x,
        pivo.global_position.z)
    for i in range(1, 9):
        var yaw := lerpf(base_yaw, alvo_yaw, float(i) / 8.0)
        var dir := dir_fechada.rotated(-yaw)
        var ponta := dobradica + dir * comprimento
        var ab := ponta - dobradica
        var t := clampf((jogador - dobradica).dot(ab)
            / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
        if jogador.distance_to(dobradica + ab * t) < 0.34:
            return true
    return false

func _movel_no_caminho(a: Dictionary) -> String:
    if not _main.has_method("arco_bloqueado"):
        return ""
    var pivo: Node3D = a["pivo"]
    var forma: CollisionShape3D = a["forma"]
    var tamanho: Vector3 = (forma.shape as BoxShape3D).size
    var centro_y := pivo.global_position.y + forma.position.y
    if a["tipo"] in ["gaveta", "forno"]:
        var centro := pivo.global_position + forma.position
        var frente := pivo.global_transform.basis.z.normalized()
        var alcance := 0.38 if a["tipo"] == "gaveta" else 0.62
        var dir := Vector2(frente.x, frente.z)
        return _main.segmento_bloqueado(
            Vector2(centro.x, centro.z),
            Vector2(centro.x, centro.z) + dir * alcance,
            maxf(tamanho.x, tamanho.z) * 0.5,
            centro_y - tamanho.y * 0.5,
            centro_y + tamanho.y * 0.5, a["peca_id"])
    var comprimento := maxf(tamanho.x, tamanho.z)
    var dir2 := Vector2(forma.position.x,
        forma.position.z).normalized()
    var sinal := -1.0 if a["tipo"] == "porta_esq" else 1.0
    return _main.arco_bloqueado(pivo.global_position, dir2,
        comprimento, sinal * deg_to_rad(float(a["angulo"])),
        centro_y - tamanho.y * 0.5, centro_y + tamanho.y * 0.5,
        a["peca_id"], pivo.global_rotation.y)

func _definir_aberto(id: String, aberto: bool,
        instantaneo: bool) -> void:
    var a: Dictionary = _articulados[id]
    a["aberto"] = aberto
    var pivo: Node3D = a["pivo"]
    if a["tween"]:
        (a["tween"] as Tween).kill()
        a["tween"] = null
    var pos_alvo: Vector3 = a["pos_fechado"]
    var rot_alvo: Vector3 = a["rot_fechado"]
    if aberto:
        match a["tipo"]:
            "porta_esq":
                rot_alvo.y -= deg_to_rad(float(a["angulo"]))
            "porta_dir":
                rot_alvo.y += deg_to_rad(float(a["angulo"]))
            "forno":
                rot_alvo.x += deg_to_rad(82.0)
            "gaveta":
                pos_alvo += Vector3(0.0, 0.0, 0.38)
    if instantaneo:
        pivo.position = pos_alvo
        pivo.rotation = rot_alvo
    else:
        var tween := create_tween()
        tween.set_parallel(true)
        tween.tween_property(pivo, "position", pos_alvo, 0.55) \
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        tween.tween_property(pivo, "rotation", rot_alvo, 0.55) \
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        a["tween"] = tween
    articulado_alternado.emit(id, aberto)

## K46: estado 0 = ciano, 1 = verde (E abre/fecha),
## 2 = vermelho. Mesmo overlay do fantasma.
func destacar(id: String, ligado: bool,
        estado: int = 0) -> void:
    if not _articulados.has(id):
        return
    var mat: Material = _mat_destaque
    if estado == 1:
        mat = _mat_ok
    elif estado == 2:
        mat = _mat_ruim
    _overlay(_articulados[id]["pivo"],
        mat if ligado else null)


## K46: utensilio mirado tambem destaca (antes so prompt).
func destacar_utensilio(id: String, ligado: bool,
        estado: int = 1) -> void:
    if not _utensilios.has(id):
        return
    var mat: Material = _mat_ok if estado == 1 else \
        (_mat_ruim if estado == 2 else _mat_destaque)
    _overlay(_utensilios[id]["no"],
        mat if ligado else null)


func fantasma_valido() -> bool:
    return _fantasma_valido


## K46: candidatos do snap de mira (pegar utensilio).
func alvos_snap() -> Array:
    var lista: Array = []
    for id in _utensilios:
        var u: Dictionary = _utensilios[id]
        var no: Node3D = u["no"]
        if id == _carregando \
                or not no.is_visible_in_tree():
            continue
        lista.append({"mirada": "utensilio:" + id,
            "no": no, "raio": float(u["raio"]),
            "altura": float(u["altura"])})
    return lista

func _overlay(raiz: Node, mat: Material) -> void:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            (no as MeshInstance3D).material_overlay = mat
        pilha.append_array(no.get_children())

# ---------- utensilios: pegar / fantasma / colocar ----------

func rotulo_utensilio(id: String) -> String:
    return String(_utensilios[id]["rotulo"]) \
        if _utensilios.has(id) else id

func prompt_utensilio(id: String) -> String:
    return "E — pegar %s" % _utensilios[id]["rotulo"]

func prompt_carregando() -> String:
    if _carregando == "":
        return ""
    var onde := {"mesa": "na mesa", "pia": "na pia",
        "bancada": "na bancada", "fogao": "no fogão"}
    return "Carregando: %s · %s · R/Q gira · E coloca · F devolve %s" % [
        _utensilios[_carregando]["rotulo"],
        ("verde = cabe " + onde.get(_fantasma_superficie, ""))
            if _fantasma_valido else "vermelho = não cabe",
        "pra mesa" if _main._pecas["mesa_jantar"]["colocada"]
        else "pra bancada (mesa fora da sala)"]

func carregando() -> String:
    return _carregando

func ids_utensilios() -> Array:
    return _utensilios.keys()

func superficie_utensilio(id: String) -> String:
    return _utensilios[id]["superficie"]


## Correcao Fase D (lavar pratos): utensilio lavado sai da
## pia p/ a bancada/escorredor -- a contagem de sujos na pia
## cai de verdade, inclusive prato/copo/tigela/talheres.
func marcar_utensilio_lavado(id: String) -> bool:
    if not _utensilios.has(id) or _carregando == id:
        return false
    var u: Dictionary = _utensilios[id]
    if u["superficie"] != "pia":
        return false
    var no: Node3D = u["no"]
    var global := no.global_transform
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
    # escorredor ao lado da cuba, empilhando por id p/ nao
    # sobrepor tudo no mesmo ponto
    var indice := ids_utensilios().find(id)
    no.global_position = Vector3(2.18 + (indice % 3) * 0.16,
        0.97, -5.62 + (indice / 3) * 0.14)
    no.rotation = Vector3.ZERO
    u["superficie"] = "bancada"
    (u["forma"] as CollisionShape3D).disabled = false
    _overlay(no, null)
    return true

func pegar(id: String) -> bool:
    if _carregando != "" or not _utensilios.has(id):
        return false
    if _main.has_method("_item_na_mao") \
            and _main._item_na_mao() != "":
        return false  # maos ocupadas com outra coisa (B1)
    var u: Dictionary = _utensilios[id]
    var no: Node3D = u["no"]
    var global := no.global_transform
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
        no.global_transform = global
    _carregando = id
    _yaw_utensilio = no.rotation.y
    (u["forma"] as CollisionShape3D).disabled = true
    Audio.efeito("selecionar_moveis", -3.0, true)
    utensilio_pego.emit(id)
    atualizar_fantasma()
    return true

func girar(delta_yaw: float) -> void:
    _yaw_utensilio += delta_yaw

## Superficies de apoio: retangulos orientados [id, centro, direita,
## frente, meia-largura, meia-profundidade]. Mesa acompanha a peca.
func _superficies() -> Array:
    var lista := [
        # cuba deslocada a esquerda do modulo (escorredor a direita):
        # centro local x=-0,25 medido no GLB da pia
        ["pia", Vector3(1.75, 0.80, -5.55), Vector3.RIGHT,
            Vector3.BACK, 0.28, 0.20],
        ["fogao", Vector3(1.05, 0.92, -5.60), Vector3.RIGHT,
            Vector3.BACK, 0.27, 0.25],
        ["bancada", Vector3(2.25, 0.97, -5.60), Vector3.RIGHT,
            Vector3.BACK, 2.05, 0.27],
        ["bancada", Vector3(4.10, 0.97, -4.90), Vector3.RIGHT,
            Vector3.BACK, 0.27, 0.31],
    ]
    if _main._pecas.has("mesa_jantar") \
            and _main._pecas["mesa_jantar"]["colocada"]:
        var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
        var direita := mesa.global_transform.basis.x.normalized()
        var frente := mesa.global_transform.basis.z.normalized()
        lista.insert(0, ["mesa",
            mesa.global_position + Vector3(0.0, 0.79, 0.0),
            direita, frente, 0.68, 0.39])
    return lista

func atualizar_fantasma() -> void:
    if _carregando == "":
        return
    var u: Dictionary = _utensilios[_carregando]
    var no: Node3D = u["no"]
    var origem := _camera.global_position
    var direcao := -_camera.global_transform.basis.z
    var melhor := {}
    var melhor_dist := 1e9
    for sup in _superficies():
        if absf(direcao.y) < 0.02:
            continue
        var t := (float(sup[1].y) - origem.y) / direcao.y
        if t < 0.3 or t > 4.2:
            continue
        var ponto := origem + direcao * t
        var delta: Vector3 = ponto - sup[1]
        var lx := delta.dot(sup[2])
        var lz := delta.dot(sup[3])
        var raio := float(u["raio"])
        if absf(lx) > float(sup[4]) + raio \
                or absf(lz) > float(sup[5]) + raio:
            continue
        if t < melhor_dist:
            melhor_dist = t
            melhor = {"superficie": sup[0], "sup": sup,
                "lx": lx, "lz": lz}
    if melhor.is_empty():
        # fora de qualquer superficie: flutua na mira, vermelho
        no.global_position = origem + direcao * 1.5 \
            + Vector3(0.0, -0.25, 0.0)
        no.rotation.y = _yaw_utensilio
        _fantasma_valido = false
        _fantasma_superficie = ""
        _overlay(no, _mat_ruim)
        return
    var sup: Array = melhor["sup"]
    var raio := float(u["raio"])
    var lx := clampf(float(melhor["lx"]),
        -float(sup[4]) + raio, float(sup[4]) - raio)
    var lz := clampf(float(melhor["lz"]),
        -float(sup[5]) + raio, float(sup[5]) - raio)
    var alvo: Vector3 = sup[1] + sup[2] * lx + sup[3] * lz
    # K46: ima suave pro centro da pia/fogao (ponto natural)
    if melhor["superficie"] in ["pia", "fogao"]:
        var centro: Vector3 = sup[1]
        if Vector2(alvo.x - centro.x,
                alvo.z - centro.z).length() < 0.14:
            alvo.x = centro.x
            alvo.z = centro.z
    alvo.y = float(sup[1].y) + _altura_pilha(melhor["superficie"])
    no.global_position = alvo
    no.rotation.y = _yaw_utensilio
    _fantasma_superficie = melhor["superficie"]
    _fantasma_valido = _sem_sobreposicao(alvo,
        melhor["superficie"])
    _overlay(no, _mat_ok if _fantasma_valido else _mat_ruim)

## Pratos empilham na cuba: cada prato ja na pia sobe a pilha.
func _altura_pilha(superficie: String) -> float:
    if superficie != "pia" or not _carregando.begins_with("prato"):
        return 0.0
    var n := 0
    for id in _utensilios:
        if id != _carregando and id.begins_with("prato") \
                and _utensilios[id]["superficie"] == "pia":
            n += 1
    return n * 0.022

func _sem_sobreposicao(alvo: Vector3, superficie: String) -> bool:
    var raio := float(_utensilios[_carregando]["raio"])
    for id in _utensilios:
        if id == _carregando:
            continue
        var outro: Dictionary = _utensilios[id]
        # pilha de pratos na pia pode sobrepor (sobe em _altura_pilha)
        if superficie == "pia" and _carregando.begins_with("prato") \
                and id.begins_with("prato") \
                and outro["superficie"] == "pia":
            continue
        var pos: Vector3 = (outro["no"] as Node3D).global_position
        if absf(pos.y - alvo.y) > 0.14:
            continue
        var d := Vector2(pos.x - alvo.x, pos.z - alvo.z).length()
        if d < (raio + float(outro["raio"])) * 0.72:
            return false
    return true

func colocar() -> bool:
    if _carregando == "":
        return false
    if not _fantasma_valido:
        return false
    var id := _carregando
    var u: Dictionary = _utensilios[id]
    var no: Node3D = u["no"]
    _overlay(no, null)
    (u["forma"] as CollisionShape3D).disabled = false
    u["superficie"] = _fantasma_superficie
    if _fantasma_superficie == "mesa" \
            and _main._pecas.has("mesa_jantar"):
        var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
        var global := no.global_transform
        remove_child(no)
        mesa.add_child(no)
        no.global_transform = global
    _carregando = ""
    Audio.efeito("confirme", -5.0, true)
    utensilio_colocado.emit(id, u["superficie"])
    return true

## F com utensilio na mao: volta pro lugar inicial na mesa.
func devolver() -> bool:
    if _carregando == "":
        return false
    var id := _carregando
    var u: Dictionary = _utensilios[id]
    var no: Node3D = u["no"]
    _overlay(no, null)
    (u["forma"] as CollisionShape3D).disabled = false
    if _main._pecas.has("mesa_jantar") \
            and _main._pecas["mesa_jantar"]["colocada"]:
        var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
        if no.get_parent() != mesa:
            remove_child(no)
            mesa.add_child(no)
        no.position = u["pos_mesa"]
        no.rotation = Vector3.ZERO
        u["superficie"] = "mesa"
    else:
        no.global_position = Vector3(2.9, 0.97, -5.60)
        u["superficie"] = "bancada"
    _carregando = ""
    Audio.efeito("selecionar_moveis", -3.0, true)
    return true

## Coloca direto numa superficie (testes, foto, logica depois).
func colocar_em(id: String, superficie: String,
        posicao: Vector3) -> bool:
    if not _utensilios.has(id):
        return false
    if _carregando != id and not pegar(id):
        return false
    var u: Dictionary = _utensilios[id]
    var no: Node3D = u["no"]
    no.global_position = posicao
    _fantasma_superficie = superficie
    _fantasma_valido = true
    return colocar()

## Cena da foto: abre o que fotografa bem (mesa nasce vazia).
func preparar_foto() -> void:
    for id in ["gaveteiro:Pivo_Gaveta_1",
            "armario_baixo:Pivo_Porta_Esquerda",
            "armario_alto:Pivo_Porta_Direita",
            "pia_bancada:Pivo_Porta_Direita",
            "fogao_forno:Pivo_Porta_Forno",
            "geladeira:Pivo_Porta_Geladeira",
            "microondas:Pivo_Porta_Microondas"]:
        if _articulados.has(id):
            _definir_aberto(id, true, true)
    # mesa/fogao nascem vazios (2026-12-27): foto so abre as
    # portas; louca na pia quem poe e a rotina do armario

## Medidas p/ teste: articulados, utensilios e triangulos visiveis
## dos modulos fixos + utensilios (geladeira/micro contam na peca).
func medidas() -> Dictionary:
    var tris := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D and (no as MeshInstance3D).mesh:
            var mi := no as MeshInstance3D
            for s in mi.mesh.get_surface_count():
                var arr := mi.mesh.surface_get_arrays(s)
                var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
                var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
                tris += (idx.size() if idx.size() > 0
                    else verts.size()) / 3
        pilha.append_array(no.get_children())
    return {"articulados": _articulados.size(),
        "utensilios": _utensilios.size(), "triangulos": tris}

# ---------- Fase E: estado p/ save da campanha ----------
## Articulados abertos (gavetas, portas de armario/forno,
## geladeira, micro-ondas) e utensilios (superficie+posicao).
func estado_save() -> Dictionary:
    var articulados := {}
    for id in _articulados:
        articulados[id] = bool(_articulados[id]["aberto"])
    var utensilios := {}
    for id in _utensilios:
        var u: Dictionary = _utensilios[id]
        var no: Node3D = u["no"]
        utensilios[id] = {
            "superficie": String(u["superficie"]),
            "pos": [no.global_position.x, no.global_position.y,
                no.global_position.z],
            "yaw": no.global_rotation.y,
            "visivel": no.visible}
    return {"articulados": articulados,
        "utensilios": utensilios}


func aplicar_estado_save(dados: Dictionary) -> void:
    _carregando = ""
    _fantasma_valido = false
    for id in dados.get("articulados", {}):
        if _articulados.has(id):
            _definir_aberto(id,
                bool(dados["articulados"][id]), true)
    for id in dados.get("utensilios", {}):
        if not _utensilios.has(id):
            continue
        var salvo: Dictionary = dados["utensilios"][id]
        var u: Dictionary = _utensilios[id]
        var no: Node3D = u["no"]
        var superficie := String(salvo.get("superficie",
            "bancada"))
        var pai: Node = self
        if superficie == "mesa" \
                and _main._pecas.has("mesa_jantar"):
            pai = _main._pecas["mesa_jantar"]["no"]
        if no.get_parent() != pai:
            no.get_parent().remove_child(no)
            pai.add_child(no)
        var pos: Array = salvo.get("pos", [0.0, 0.0, 0.0])
        no.global_position = Vector3(float(pos[0]),
            float(pos[1]), float(pos[2]))
        no.global_rotation = Vector3(0.0,
            float(salvo.get("yaw", 0.0)), 0.0)
        no.visible = bool(salvo.get("visivel", true))
        (u["forma"] as CollisionShape3D).disabled = false
        u["superficie"] = superficie
        _overlay(no, null)
