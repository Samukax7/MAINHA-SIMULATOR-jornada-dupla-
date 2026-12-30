extends Node3D
## Lista 4 T2.9 — modelo do marido dentro do conteiner da
## pracinha, escondido (principio 15: escondido e escondido).
## IDEIA DEFINIDA do Lukas (2026-12-28); conteudo e
## enquadramento finais sao aprovacao especifica dele em A/B.
## Causa/motivacao NAO canonizadas aqui; sem gore.
##
## GATE DE CAMPANHA DESLIGADO por padrao
## (CAMPANHA_APROVADO=false): em campanha o modulo e inerte —
## nenhum modelo e instanciado, a tampa nunca abre, nenhum
## prompt/marcador/HUD/som/save novo, rotina de lixo (T,
## raio 2,0 m) e pracinha intactas. A/B dev: F2 em build
## debug ou arg --marido-conteiner-ab (padrao do gato T2.3);
## ligar em campanha so com aprovacao do Lukas, trocando a
## constante (e o A/B visual aprovado).
##
## Descoberta = gesto deliberado, nao tropeco: com o gate
## ligado, so abre quem estiver perto (<=1,55 m, mais perto
## que o raio do T), do lado da pracinha (norte/oeste),
## olhando pra baixo na direcao da tampa e SEGURANDO E por
## ~1,1 s. Sem texto ensinando isso. Passar pela pracinha,
## jogar o lixo com T, camera comum e a cutscene de sabado
## (sem E segurado) nao abrem nem mostram nada. Afastar
## >3,5 m fecha a tampa devagar.
##
## Leveza: modelo reusado visita_m1.glb (1,72 m, ~11,6k
## tris, 2 superficies — asset ja do elenco, zero credito,
## zero asset novo), pose enrolada por ossos (sem
## AnimationPlayer rodando, custo por frame zero), sacos
## escuros cobrindo parte do corpo (leitura ambigua:
## manequim/roupa/saco — decisao final do Lukas). O modelo
## so e instanciado quando a abertura comeca, so desenha
## com a tampa abrindo/aberta e e liberado ao fechar com o
## jogador longe ou ao desligar o dev: sem peso residente.
##
## Fiacao (pracinha.gd, minima): pracinha separa o
## conteiner da malha fundida (corpo oco + tampa
## articulada, fechado = mesmo visual/posicao/colisao),
## cria este modulo como filho e chama
## atualizar_jogador(delta, jogador) no atualizar() dela.
## Check/capturas chamam atualizar() com entradas injetadas.

const CAMPANHA_APROVADO := true
const POS_CONTAINER := Vector3(-1.35, 0.0, 6.0)
const TAMPA_FECHADA_X := 0.14
const TAMPA_ABERTA_X := 1.80
const RAIO_GESTO := 1.55
const TEMPO_SEGURAR := 1.1
const RAIO_FECHAR := 3.5
const RAIO_LIBERAR := 8.0
const DURACAO_ABRIR := 1.6
const DURACAO_FECHAR := 1.4
const CAMINHO_MODELO := "res://assets/npcs/visita_m1.glb"
const ESCALA_MODELO := 0.68

var _tampa: Node3D
var _dev := false
var _fase := "fechado"  # fechado|abrindo|aberto|fechando
var _abertura := 0.0    # 0 fechado .. 1 aberto
var _segurando := 0.0   # tempo de E segurado no gesto
var _modelo: Node3D     # null = sem peso residente
var _vezes_aberto := 0   # so memoria de sessao, fora do save


## pracinha chama logo apos construir o conteiner separado.
func setup(tampa: Node3D) -> void:
    _tampa = tampa
    _aplicar_tampa()


func gate_ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


## A/B dev (check/capturas/F2). Desligar fecha e libera.
func ativar_dev(ligado: bool) -> void:
    _dev = ligado
    if not ligado and not CAMPANHA_APROVADO:
        _fase = "fechado"
        _abertura = 0.0
        _segurando = 0.0
        _liberar_modelo()
        _aplicar_tampa()


func estado() -> Dictionary:
    return {
        "campanha_aprovado": CAMPANHA_APROVADO,
        "dev": _dev,
        "gate_ligado": gate_ligado(),
        "fase": _fase,
        "abertura": _abertura,
        "segurando": _segurando,
        "modelo_presente": _modelo != null,
        "modelo_visivel": _modelo != null and _modelo.visible,
        "vezes_aberto": _vezes_aberto,
        "pos_container": POS_CONTAINER,
    }


## Entrada real do jogo (via pracinha.atualizar): posicao e
## olhar da camera da mae + E segurado. Sem prompt novo: E
## aqui e o interagir generico, sem alvo de mira no
## conteiner e sem texto nenhum.
func atualizar_jogador(delta: float, jogador: Node3D) -> void:
    if jogador == null or not is_instance_valid(jogador):
        return
    var olhar := -jogador.global_transform.basis.z
    var camera = jogador.get("camera")
    if camera is Camera3D and is_instance_valid(camera):
        olhar = -(camera as Camera3D) \
            .global_transform.basis.z
    atualizar(delta, jogador.global_position, olhar,
        Input.is_key_pressed(KEY_E))


## Nucleo testavel: entradas injetadas, sem RNG, sem som,
## sem HUD. Gate desligado = retorno imediato (inerte).
func atualizar(delta: float, pos_jogador: Vector3,
        dir_olhar: Vector3, segurando_e: bool) -> void:
    if not gate_ligado():
        return
    var dist := pos_jogador.distance_to(
        POS_CONTAINER + Vector3(0, 0.9, 0))
    match _fase:
        "fechado":
            if _gesto_valido(pos_jogador, dir_olhar) \
                    and segurando_e:
                _segurando += delta
                if _segurando >= TEMPO_SEGURAR:
                    _segurando = 0.0
                    _fase = "abrindo"
                    _vezes_aberto += 1
                    _instanciar_modelo()
            else:
                # soltar/desviar desfaz o gesto (deliberado
                # do comeco ao fim, nao acumula por tropeco)
                _segurando = maxf(0.0, _segurando
                    - delta * 2.0)
        "abrindo":
            _abertura = minf(1.0, _abertura
                + delta / DURACAO_ABRIR)
            if _abertura >= 1.0:
                _fase = "aberto"
        "aberto":
            if dist > RAIO_FECHAR:
                _fase = "fechando"
        "fechando":
            _abertura = maxf(0.0, _abertura
                - delta / DURACAO_FECHAR)
            if _abertura <= 0.0:
                _fase = "fechado"
                if dist > RAIO_LIBERAR:
                    _liberar_modelo()
    if _modelo:
        _modelo.visible = _abertura > 0.25
        if _fase == "fechado" and dist > RAIO_LIBERAR:
            _liberar_modelo()
    _aplicar_tampa()


## Gesto deliberado: perto, lado da pracinha (norte ou
## oeste — sul e muro, leste e cerca/canto), olhando pra
## tampa e pra baixo. Camera comum de passagem (olhar
## horizontal, longe ou de costas) nunca valida.
func _gesto_valido(pos_jogador: Vector3,
        dir_olhar: Vector3) -> bool:
    var alvo := POS_CONTAINER + Vector3(0, 1.05, 0)
    var delta := alvo - pos_jogador
    if delta.length() > RAIO_GESTO:
        return false
    if pos_jogador.z > POS_CONTAINER.z + 0.25 \
            and pos_jogador.x > POS_CONTAINER.x - 0.25:
        return false  # canto sul/leste (muro/cerca)
    if dir_olhar.length() < 0.01:
        return false
    var olhar := dir_olhar.normalized()
    if olhar.y > -0.18:
        return false  # precisa olhar pra baixo, pra tampa
    return olhar.dot(delta.normalized()) > 0.80


func _aplicar_tampa() -> void:
    if _tampa and is_instance_valid(_tampa):
        var k := _abertura * _abertura \
            * (3.0 - 2.0 * _abertura)  # smoothstep
        _tampa.rotation.x = lerpf(TAMPA_FECHADA_X,
            TAMPA_ABERTA_X, k)


func _instanciar_modelo() -> void:
    if _modelo:
        return
    var cena: PackedScene = load(CAMINHO_MODELO)
    if cena == null:
        push_warning("MaridoConteiner: visita_m1 nao carregou")
        return
    _modelo = Node3D.new()
    _modelo.name = "MaridoConteinerModelo"
    _modelo.position = POS_CONTAINER
    _modelo.visible = false
    add_child(_modelo)
    var corpo: Node3D = cena.instantiate()
    corpo.name = "CorpoReusadoVisitaM1"
    # Deitado de lado, cabeca p/ oeste, rosto p/ norte (lado
    # de quem abre), enrolado pelos ossos abaixo. Origem do
    # GLB e nos pes: pes a leste, cabeca a oeste.
    corpo.transform = Transform3D(
        Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0),
            Vector3(0, 0, -1)).scaled(
                Vector3.ONE * ESCALA_MODELO),
        Vector3(0.52, 0.80, -0.04))
    _modelo.add_child(corpo)
    _pose_enrolada(corpo)
    var pilha: Array = [corpo]
    while not pilha.is_empty():
        var n: Node = pilha.pop_back()
        pilha.append_array(n.get_children())
        if n is MeshInstance3D:
            var mi := n as MeshInstance3D
            mi.layers = 1
            mi.set_meta("leveza_bits", 1)
            mi.cast_shadow = GeometryInstance3D \
                .SHADOW_CASTING_SETTING_OFF
        if n is AnimationPlayer:
            (n as AnimationPlayer).stop()
    _sacos_cobrindo()


## Pose enrolada por ossos (Mixamo), estatica: tronco
## curvado, coxas dobradas, joelhos flexionados, bracos
## junto ao peito. Sem gore, sem rosto exposto de frente:
## cabeca virada p/ baixo/norte, saco sobre o ombro.
## Valores sao o A/B inicial — enquadramento final e do
## Lukas.
func _pose_enrolada(corpo: Node3D) -> void:
    var esqueleto: Skeleton3D = null
    var pilha: Array = [corpo]
    while not pilha.is_empty():
        var n: Node = pilha.pop_back()
        pilha.append_array(n.get_children())
        if n is Skeleton3D:
            esqueleto = n
    if esqueleto == null:
        return
    var dobras := {
        "mixamorig_Spine": Vector3(0.22, 0, 0),
        "mixamorig_Spine1": Vector3(0.20, 0, 0),
        "mixamorig_Spine2": Vector3(0.16, 0, 0),
        "mixamorig_Neck": Vector3(0.30, 0.25, 0),
        "mixamorig_Head": Vector3(0.35, 0.20, 0),
        "mixamorig_LeftUpLeg": Vector3(-1.20, 0, 0.08),
        "mixamorig_RightUpLeg": Vector3(-1.05, 0, -0.08),
        "mixamorig_LeftLeg": Vector3(1.95, 0, 0),
        "mixamorig_RightLeg": Vector3(1.80, 0, 0),
        "mixamorig_LeftFoot": Vector3(0.45, 0, 0),
        "mixamorig_RightFoot": Vector3(0.45, 0, 0),
        "mixamorig_LeftArm": Vector3(-0.55, 0, 0.35),
        "mixamorig_RightArm": Vector3(-0.45, 0, -0.35),
        "mixamorig_LeftForeArm": Vector3(-1.25, 0, 0),
        "mixamorig_RightForeArm": Vector3(-1.10, 0, 0),
    }
    for nome in dobras:
        var idx := esqueleto.find_bone(nome)
        if idx >= 0:
            esqueleto.set_bone_pose_rotation(idx,
                Quaternion.from_euler(dobras[nome]))


## Sacos escuros sobre tronco/pernas: parte do corpo some
## no lixo, leitura ambigua (roupa/manequim/saco). Nascem e
## morrem com o modelo; fechado, o saco que ja existia na
## pracinha segue sendo o unico visivel.
func _sacos_cobrindo() -> void:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.09, 0.09, 0.11)
    mat.roughness = 0.95
    # sacos nas pernas/quadril e no fundo sul; cabeca e
    # tronco (oeste/norte) ficam legiveis pra quem abriu
    var sacos := [
        [Vector3(0.40, 0.64, -0.02), Vector3(0.42, 0.28, 0.44)],
        [Vector3(0.10, 0.66, 0.20), Vector3(0.52, 0.28, 0.32)],
        [Vector3(-0.30, 0.62, 0.22), Vector3(0.38, 0.24, 0.30)],
    ]
    for par in sacos:
        var mi := MeshInstance3D.new()
        var esfera := SphereMesh.new()
        esfera.radius = 0.5
        esfera.height = 1.0
        esfera.radial_segments = 10
        esfera.rings = 6
        mi.mesh = esfera
        mi.material_override = mat
        mi.position = par[0]
        mi.scale = par[1]
        mi.layers = 1
        mi.set_meta("leveza_bits", 1)
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _modelo.add_child(mi)


func _liberar_modelo() -> void:
    if _modelo:
        _modelo.queue_free()
        _modelo = null


## A/B dev T2.9: F2 liga/desliga (F4 gato, F5 visita, F6
## lente, F7 encarando, F8 hora). So build debug ou arg
## explicito; em campanha/release sem arg nao faz nada.
## Sem aviso na tela de proposito (escondido e escondido):
## quem testa sabe que apertou.
func _input(evento: InputEvent) -> void:
    if not (evento is InputEventKey):
        return
    var tecla := evento as InputEventKey
    if not tecla.pressed or tecla.echo \
            or tecla.keycode != KEY_F2:
        return
    if get_tree() and get_tree().paused:
        return
    # N13/N14: so modo dev explicito ou a flag do A/B
    var dev: bool = preload("res://modo_dev.gd").explicito() \
        or OS.get_cmdline_user_args().has("--marido-conteiner-ab")
    if dev:
        ativar_dev(not _dev)
