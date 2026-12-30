extends Node3D
## Casa interativa leve (refino 2026-12-26, pedido do Lukas):
## banheiro (espelho/armario, gaveta, vaso completo -- tampa abre,
## mae senta alguns segundos, levanta, descarga e tampa fecha --,
## chuveiro com
## agua simples + som derivado da chuva do Lukas filtrada
## (chuveiro.ogg em loop baixo; o barulho gerado alto foi
## removido e ele trouxe os sons dele),
## guarda-roupa do quarto
## (portas, interior com cabides/roupas e troca de cor/padrao da
## mae), escritorio (PC e luminaria ligando), sala (TV ligando SO
## com o controle remoto na mao, Fase B2, e pecas da mesa de
## centro pegaveis com colisao). Tudo procedural
## com caixas/cilindros de poucos triangulos; o main.gd so liga
## mira, prompt e input neste componente (igual a cozinha).
##
## Vassoura + sujeira (2026-12-28, Lukas: "esquecemos a
## vassoura que estava no projeto"): vassoura pastel encostada
## no final (norte) do corredor, perto do quarto da mae
## (K8, 2026-12-28: Lukas viu ela "dentro da geladeira" no
## canto leste da cozinha e pediu o fim do corredor), pegar
## com E pelo mesmo dispatch objeto: dos objetos da sala, mas
## FORA de _objetos (a suite crava 4 objetos da mesa de centro
## e a auditoria espacial espera todos a 0,462). Manchas no
## chao surgem da rotina (comeu/serviu/gato comeu, sinais da
## cozinha_rotina, teto de 4 e cooldown por fonte; 1 inicial
## em frente ao fogao), disco plano barato sem HUD/texto.
## Com a vassoura na mao, E perto da mancha varre (pose varrer
## + cabeca no chao via props_mao, mancha encolhe e some);
## E longe encosta a vassoura no chao mirado; F guarda no
## canto do corredor. Organizacao: sem API publica de divida na
## logica_dia (so _criar_divida privado, resolvido com T --
## conflitaria), entao contador local + peso_organizacao()
## no molde do gato_lixo_quebra p/ a logica somar quando ligar.

signal interativo_alternado(id: String, ligado: bool)
signal objeto_pego(id: String)
signal objeto_colocado(id: String, superficie: String)
signal bloqueado(rotulo: String)

var _main
var _jogador: CharacterBody3D
var _camera: Camera3D
var _interativos := {}  # id -> {...}
var _objetos := {}      # id -> {...} pecas da mesa de centro
var _carregando := ""
var _fantasma_valido := false
var _fantasma_superficie := ""
var _yaw_objeto := 0.0
var _trocando_roupa := false  # pensando no guarda-roupa
var _roupa_trocada := false   # ja trocou nesta sequencia
var _pensando_geracao := 0    # invalida timer de troca antiga
var _usando_vaso := false     # sequencia do vaso em andamento
var _fase_vaso := ""          # abrindo/sentando/sentada/levantando/descarga
var _vaso_geracao := 0        # invalida timers da sequencia antiga
var _pos_antes_vaso := Vector3.ZERO
var _vaso_tween: Tween
var _agua_descarga: Node3D
var _segurar_vaso_ate := 0    # screenshot/teste: segura sentada
var _pc_tela_mat: StandardMaterial3D
var _pc_barras_trabalho: Node3D
var _pc_menu: PanelContainer
var _pc_menu_aberto := false
var _trabalhando := false     # estado honesto, sem logica ainda
var _mat_ok: StandardMaterial3D
var _mat_ruim: StandardMaterial3D
var _mat_destaque: StandardMaterial3D
var _mats := {}
var _definindo_instantaneo := false  # p/ ao_alternar sem tween
var _paineis_box: Array = []  # [{no, fechado, aberto}] do box
var _box_tween: Tween
var _forma_mira_box_ampla: CollisionShape3D
var _vassoura := {}     # {no, forma, rotulo, superficie}
var _sujeiras: Array = []  # [{no, pos, comodo, escala}]
var _sujeira_cooldown := {}  # fonte -> s restantes
var _sujeiras_varridas := 0
var _varrendo_mancha := {}
var _varrendo_t := -1.0
var _fantasma_pos := Vector3.ZERO  # chao mirado (vassoura)
var _rotina_ligada := false  # sinais da rotina conectados?
var _sujeira_tick_t := 60.0  # K5: 1o tick de vida da casa
var _sujeira_tick_seq := 0
var _sujeira_mm := {}  # comodo -> MultiMeshInstance3D (K5)
var _sujeira_malha: ArrayMesh  # disco+respingo, 1 so (K5)
var _sujeira_mat: Material  # material unico (K5)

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
    if _jogador.has_signal("animacao_cancelada"):
        _jogador.animacao_cancelada.connect(
            _ao_animacao_cancelada)
    _criar_banheiro()
    _criar_espelho_quarto()
    _criar_guarda_roupa()
    _criar_escritorio()
    _criar_sala()
    _criar_objetos_mesa_centro()
    # deferido de proposito: a leveza_estrutural funde o
    # estatico da casa no setup dela (depois deste) e esconde
    # as origens -- vassoura/manchas criadas aqui virariam
    # copia fundida parada no canto e malha real invisivel
    # na mao. Criadas depois, ficam visiveis com layers
    # manuais (vassoura sempre, mancha no bit do comodo).
    call_deferred("_criar_vassoura_sujeira")

# ---------- materiais / primitivas leves ----------

func _material_brilho(cor: Color, emissao: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = cor
    m.emission_enabled = true
    m.emission = emissao
    m.emission_energy_multiplier = 0.7
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return m

func _mat(nome: String, cor: Color, rugosidade := 0.8,
        metalico := 0.0) -> StandardMaterial3D:
    if _mats.has(nome):
        return _mats[nome]
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = rugosidade
    m.metallic = metalico
    _mats[nome] = m
    return m

func _caixa(pai: Node, pos: Vector3, tamanho: Vector3,
        mat: Material, nome := "Caixa") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var caixa := BoxMesh.new()
    caixa.size = tamanho
    mi.mesh = caixa
    mi.position = pos
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return mi

func _cilindro(pai: Node, pos: Vector3, raio: float, altura: float,
        mat: Material, nome := "Cilindro",
        rotacao := Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cil := CylinderMesh.new()
    cil.top_radius = raio
    cil.bottom_radius = raio
    cil.height = altura
    cil.radial_segments = 14
    mi.mesh = cil
    mi.position = pos
    mi.rotation = rotacao
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return mi

func _esfera(pai: Node, pos: Vector3, raio: float, mat: Material,
        nome := "Esfera", escala := Vector3.ONE) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var esfera := SphereMesh.new()
    esfera.radius = raio
    esfera.height = raio * 2.0
    esfera.radial_segments = 12
    esfera.rings = 8
    mi.mesh = esfera
    mi.position = pos
    mi.scale = escala
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return mi

## Corpo de mira (camada interativa) com caixa no pai dado.
func _corpo_mira(pai: Node, meta: String, id: String, pos: Vector3,
        tamanho: Vector3) -> CollisionShape3D:
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 4
    corpo.collision_mask = 0
    corpo.name = "CorpoMira"
    corpo.set_meta(meta, id)
    pai.add_child(corpo)
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = tamanho
    forma.shape = caixa
    forma.position = pos
    corpo.add_child(forma)
    return forma

## Registra um interativo. tipo: porta (gira Y no pivo), gaveta
## (desliza p/ pos_aberto), tampa (gira X), liga (agua/tela/luz:
## mostra/esconde nos de "efeito" e chama "ao_alternar"), roupa.
func _registrar(id: String, rotulo: String, tipo: String,
        pivo: Node3D, forma: CollisionShape3D,
        pos_aberto := Vector3.ZERO, rot_aberto := Vector3.ZERO,
        peca_id := "", efeito: Array = [],
        ao_alternar := Callable()) -> void:
    _interativos[id] = {
        "rotulo": rotulo, "tipo": tipo, "pivo": pivo,
        "forma": forma, "ligado": false, "peca_id": peca_id,
        "pos_fechado": pivo.position, "rot_fechado": pivo.rotation,
        "pos_aberto": pos_aberto if pos_aberto != Vector3.ZERO
            else pivo.position,
        "rot_aberto": rot_aberto, "efeito": efeito,
        "ao_alternar": ao_alternar, "tween": null,
    }

func ids_interativos() -> Array:
    return _interativos.keys()

func esta_ligado(id: String) -> bool:
    return _interativos.has(id) and bool(_interativos[id]["ligado"])

func prompt_interativo(id: String) -> String:
    var a: Dictionary = _interativos[id]
    if a["tipo"] == "roupa":
        if _trocando_roupa:
            return "Ela está pensando na roupa…"
        return "E — trocar roupa da mãe (agora: %s)" % \
            _jogador.roupa_atual()
    if a["tipo"] == "vaso":
        if _usando_vaso:
            return "Ela está usando o vaso… (E levanta e dá descarga)"
        if not _porta_banheiro_fechada():
            # Lista 7 B1.4: privacidade e mecanica; o
            # pensamento dela avisa, sem prompt de erro
            return "💭 preciso fechar a porta primeiro"
        return "E — usar o vaso (abre, senta, descarga)"
    if a["tipo"] == "pc":
        if _trabalhando:
            return "Trabalhando… (E levanta)"
        if a["ligado"]:
            return "E — menu do PC (Trabalhar / Sair)"
        return "E — ligar o PC"
    if id == "sala_tv":
        # Fase B2: sem controle na mao nao liga, so a dica
        if _carregando != "controle_sala":
            return "TV — pegue o controle remoto " \
                + "(mesa de centro) para ligar/desligar"
        return "E — %s a TV (controle na mão)" % \
            ("desligar" if a["ligado"] else "ligar")
    var verbo := "fechar" if a["ligado"] else "abrir"
    if a["tipo"] == "liga":
        verbo = "desligar" if a["ligado"] else "ligar"
    return "E — %s %s" % [verbo, a["rotulo"]]

## K46: estado 0 = ciano, 1 = verde (E faz/pega),
## 2 = vermelho. Mesmo overlay do fantasma.
func _mat_estado(estado: int) -> Material:
    if estado == 1:
        return _mat_ok
    if estado == 2:
        return _mat_ruim
    return _mat_destaque

func destacar(id: String, ligado: bool,
        estado: int = 0) -> void:
    if _interativos.has(id):
        _overlay(_interativos[id]["pivo"],
            _mat_estado(estado) if ligado else null)

func destacar_objeto(id: String, ligado: bool,
        estado: int = 0) -> void:
    if id == "vassoura" and not _vassoura.is_empty():
        _overlay(_vassoura["no"],
            _mat_estado(estado) if ligado else null)
    elif _objetos.has(id):
        _overlay(_objetos[id]["no"],
            _mat_estado(estado) if ligado else null)


func fantasma_valido() -> bool:
    return _fantasma_valido


## K46: candidatos do snap de mira (pegar objeto/vassoura).
func alvos_snap() -> Array:
    var lista: Array = []
    for id in _objetos:
        var o: Dictionary = _objetos[id]
        var no: Node3D = o["no"]
        if id == _carregando \
                or not no.is_visible_in_tree():
            continue
        lista.append({"mirada": "objeto:" + id, "no": no,
            "raio": float(o["raio"]),
            "altura": float(o["altura"])})
    if not _vassoura.is_empty() \
            and _carregando != "vassoura":
        var no_v: Node3D = _vassoura["no"]
        if no_v.is_visible_in_tree():
            lista.append({"mirada": "objeto:vassoura",
                "no": no_v, "raio": 0.16, "altura": 1.25})
    return lista

func _overlay(raiz: Node, mat: Material) -> void:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            (no as MeshInstance3D).material_overlay = mat
        pilha.append_array(no.get_children())

## Alguem (mae, filho, gato ou visita) esta no arco/retangulo
## que a folha vai varrer? K12: ninguem atravessa nem trava --
## a folha nao abre NEM fecha em cima de ninguem (antes so a
## abertura checava, e so a mae: fechar prendia a mae dentro
## do box e a folha varria filho/gato/visita no caminho).
func _alguem_no_caminho(a: Dictionary) -> bool:
    var pessoas: Array = [[_jogador, 0.24]]
    var filho = _main.get("_filho")
    if filho is Node3D:
        pessoas.append([filho, 0.19])
    var gato = _main.get("_gato")
    if gato is Node3D:
        pessoas.append([gato, 0.12])
    var visita = _main.get("_visita")
    if visita and visita.has_method("ativo") \
            and visita.ativo() and visita.has_method("npc_no"):
        var npc = visita.npc_no()
        if npc is Node3D:
            pessoas.append([npc, 0.24])
    for pessoa in pessoas:
        var no: Node3D = pessoa[0]
        var pos := Vector2(no.global_position.x,
            no.global_position.z)
        if _pessoa_no_caminho(a, pos, float(pessoa[1])):
            return true
    return false

func _pessoa_no_caminho(a: Dictionary, pessoa: Vector2,
        raio: float) -> bool:
    var pivo: Node3D = a["pivo"]
    if a["tipo"] == "deslizante":
        # porta do box: paineis deslizam no plano da face sul
        # (x 5,61-6,49, z -2,15..-2,10 com os trilhos). So
        # bloqueia quem esta literalmente no plano dos paineis
        # (atravessando o vao): dentro do box ou em frente a
        # porta fechada, encostada nela, abre e fecha sempre
        # -- e o conserto da armadilha do box (a folha que
        # girava p/ dentro recusava reabrir de qualquer ponto
        # de dentro, porque o box inteiro esta no arco dela).
        var perto := Vector2(clampf(pessoa.x, 5.61, 6.49),
            clampf(pessoa.y, -2.15, -2.10))
        return pessoa.distance_to(perto) < raio - 0.04
    if a["tipo"] == "gaveta":
        # retangulo varrido pela frente que desliza x capsula
        # (mae raio 0,22): so bloqueia se a peca realmente
        # alcancaria o corpo. Antes era distancia ao segmento
        # do pivo < 0,42 e a gaveta do banheiro recusava abrir
        # da posicao natural em frente a pia.
        var forma_gaveta: CollisionShape3D = a["forma"]
        var tamanho_gaveta: Vector3 = \
            (forma_gaveta.shape as BoxShape3D).size
        var centro0 := Vector2(
            pivo.global_position.x + forma_gaveta.position.x,
            pivo.global_position.z + forma_gaveta.position.z)
        var centro1 := centro0 + Vector2(
            (a["pos_aberto"] as Vector3).x
                - (a["pos_fechado"] as Vector3).x,
            (a["pos_aberto"] as Vector3).z
                - (a["pos_fechado"] as Vector3).z)
        var metade := Vector2(tamanho_gaveta.x,
            tamanho_gaveta.z) * 0.5
        var minimo := Vector2(minf(centro0.x, centro1.x),
            minf(centro0.y, centro1.y)) - metade
        var maximo := Vector2(maxf(centro0.x, centro1.x),
            maxf(centro0.y, centro1.y)) + metade
        var perto2 := Vector2(clampf(pessoa.x, minimo.x, maximo.x),
            clampf(pessoa.y, minimo.y, maximo.y))
        return pessoa.distance_to(perto2) < raio - 0.01
    if a["tipo"] != "porta":
        return false
    var forma: CollisionShape3D = a["forma"]
    var tamanho: Vector3 = (forma.shape as BoxShape3D).size
    var comprimento := maxf(tamanho.x, tamanho.z)
    var centro_local := forma.position
    var dir_fechada := Vector2(centro_local.x,
        centro_local.z).normalized()
    # arco INTEIRO entre fechado e aberto, nos dois sentidos:
    # fechar varre o mesmo arco que abrir
    var yaw_fechado := (a["rot_fechado"] as Vector3).y
    var yaw_aberto := (a["rot_aberto"] as Vector3).y
    var dobradica := Vector2(pivo.global_position.x,
        pivo.global_position.z)
    for i in range(0, 9):
        var yaw := lerpf(yaw_fechado, yaw_aberto,
            float(i) / 8.0)
        var dir := dir_fechada.rotated(-yaw)
        var ponta := dobradica + dir * comprimento
        var ab := ponta - dobradica
        var t := clampf((pessoa - dobradica).dot(ab)
            / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
        if pessoa.distance_to(dobradica + ab * t) < raio:
            return true
    return false

func _movel_no_caminho(a: Dictionary) -> String:
    if a["tipo"] != "porta" or not _main.has_method("arco_bloqueado"):
        return ""
    var pivo: Node3D = a["pivo"]
    var forma: CollisionShape3D = a["forma"]
    var tamanho: Vector3 = (forma.shape as BoxShape3D).size
    var comprimento := maxf(tamanho.x, tamanho.z)
    var dir := Vector2(forma.position.x, forma.position.z).normalized()
    var delta_yaw: float = (a["rot_aberto"] as Vector3).y \
        - (a["rot_fechado"] as Vector3).y
    var centro_y := pivo.global_position.y + forma.position.y
    return _main.arco_bloqueado(pivo.global_position, dir,
        comprimento, delta_yaw, centro_y - tamanho.y * 0.5,
        centro_y + tamanho.y * 0.5, a["peca_id"],
        pivo.global_rotation.y)

func alternar(id: String, instantaneo := false) -> bool:
    if not _interativos.has(id):
        return false
    if id == "sala_tv" and not instantaneo \
            and _carregando != "controle_sala":
        # Fase B2: TV so com o controle na mao (instantaneo e o
        # caminho de foto/teste/logica, nao o E do jogador)
        return false
    var a: Dictionary = _interativos[id]
    if a["tipo"] == "roupa":
        return _alternar_roupa(id, instantaneo)
    if a["tipo"] == "vaso" and not instantaneo:
        return _alternar_vaso(id)
    if a["tipo"] == "pc" and not instantaneo:
        return _alternar_pc(id)
    var ligar: bool = not a["ligado"]
    # K12: porta/deslizante nao abre nem fecha em cima de
    # ninguem (mae/filho/gato/visita); gaveta so checa abrindo
    # (fechando ela se afasta de quem esta em frente -- checar
    # o retangulo varrido recusaria fechar a gaveta da pia da
    # posicao natural). Movel no arco so importa abrindo.
    var checar_gente: bool = a["tipo"] in ["porta",
        "deslizante"] or (ligar and a["tipo"] == "gaveta")
    if not instantaneo and ((checar_gente
            and _alguem_no_caminho(a))
            or (ligar and _movel_no_caminho(a) != "")):
        bloqueado.emit(a["rotulo"])
        return false
    return _definir_ligado(id, ligar, instantaneo)

## Liga/desliga um interativo (tween de porta/gaveta/tampa,
## efeito visivel, som, sinal). A sequencia do vaso usa direto.
func _definir_ligado(id: String, ligar: bool,
        instantaneo := false, silencioso := false) -> bool:
    var a: Dictionary = _interativos[id]
    # abrir porta (guarda-roupa) com o gesto Opening do Lukas;
    # fechar/instantaneo/save nao animam, maos ocupadas idem
    # (tocar_abrir_coisas recusa sem travar a interacao)
    if ligar and not instantaneo and a["tipo"] == "porta" \
            and _jogador.has_method("tocar_abrir_coisas"):
        _jogador.tocar_abrir_coisas()
    a["ligado"] = ligar
    var pivo: Node3D = a["pivo"]
    if a["tween"]:
        (a["tween"] as Tween).kill()
        a["tween"] = null
    var pos_alvo: Vector3 = a["pos_aberto"] if ligar \
        else a["pos_fechado"]
    var rot_alvo: Vector3 = a["rot_aberto"] if ligar \
        else a["rot_fechado"]
    if instantaneo:
        pivo.position = pos_alvo
        pivo.rotation = rot_alvo
    elif a["tipo"] in ["porta", "gaveta", "tampa", "vaso"]:
        var tween := create_tween()
        tween.set_parallel(true)
        tween.tween_property(pivo, "position", pos_alvo, 0.55) \
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        tween.tween_property(pivo, "rotation", rot_alvo, 0.55) \
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        a["tween"] = tween
    for no in a["efeito"]:
        (no as Node3D).visible = ligar
    if (a["ao_alternar"] as Callable).is_valid():
        _definindo_instantaneo = instantaneo
        (a["ao_alternar"] as Callable).call(ligar)
        _definindo_instantaneo = false
    if not silencioso:
        # TV: clique do controle (select); resto: selecionar.
        # Chuveiro e tampa do vaso sem clique generico: o som
        # deles e o do Lukas (chuveiro.ogg/descarga.wav), nao
        # clique de UI -- o sinal continua.
        if id not in ["banheiro_chuveiro",
                "banheiro_tampa_vaso"]:
            Audio.efeito("select" if id == "sala_tv"
                else "selecionar_moveis", -2.0, true)
        interativo_alternado.emit(id, ligar)
    return true

## Troca de roupa com Thinking (pedido do Lukas): ela pensa
## diante do guarda-roupa, escolhe e a roupa troca no meio da
## animacao. Mover cancela o pensamento e a troca nao acontece.
## instantaneo (testes/logica) troca na hora, sem animacao.
func _alternar_roupa(id: String, instantaneo: bool) -> bool:
    if instantaneo:
        _pensando_geracao += 1
        _trocando_roupa = false
        _confirmar_troca_roupa(id)
        return true
    if _trocando_roupa:
        return false
    if not _jogador.tocar_animacao(&"pensando"):
        _confirmar_troca_roupa(id)
        return true
    _trocando_roupa = true
    _roupa_trocada = false
    _pensando_geracao += 1
    _agendar_troca_roupa(id, _pensando_geracao)
    return true

func trocando_roupa() -> bool:
    return _trocando_roupa

func _agendar_troca_roupa(id: String, geracao: int) -> void:
    await get_tree().create_timer(1.9, false).timeout
    if geracao != _pensando_geracao or not _trocando_roupa:
        return
    if _jogador.animacao_atual() == &"pensando":
        _roupa_trocada = true
        _confirmar_troca_roupa(id)
    await get_tree().create_timer(1.6, false).timeout
    if geracao == _pensando_geracao:
        _trocando_roupa = false

func _confirmar_troca_roupa(id: String) -> void:
    _jogador.trocar_roupa_proxima()
    Audio.efeito("selecionar_moveis", -2.0, true)
    interativo_alternado.emit(id, true)

## ---------- vaso sanitario completo (pedido do Lukas) ----------
## E perto do vaso: tampa abre, mae senta alguns segundos
## (sentar com contato medido: tampo do assento a 0,46 m menos
## 0,285 m do bumbum na animacao = origem a 0,175 m, sem
## afundar), levanta, da descarga (agua descendo + som gerado
## baixo) e a tampa fecha. E de novo ou mover levanta na hora
## (com descarga do mesmo jeito). instantaneo (teste/foto) so
## alterna a tampa, como antes.
const VASO_POS := Vector3(7.02, 0.0, -0.54)  # centro da cuba
const VASO_ALTURA_ASSENTO := 0.46
const VASO_CONTATO_MAE := 0.285  # mesmo contato dos assentos
const VASO_TEMPO_SENTADA := 4.0

func usando_vaso() -> bool:
    return _usando_vaso

func fase_vaso() -> String:
    return _fase_vaso

## Screenshot/teste: segura ela sentada por mais tempo.
func segurar_vaso(segundos: float) -> void:
    _segurar_vaso_ate = Time.get_ticks_msec() \
        + int(segundos * 1000.0)

## Lista 7 B1.4/B2.2: porta do banheiro fechada e condicao
## pro vaso (e pro banho dela, no banheiro_rotina). Le o
## estado da porta no main; sem main/porta, nao bloqueia.
func _porta_banheiro_fechada() -> bool:
    if _main == null or not ("_portas" in _main):
        return true
    var portas: Dictionary = _main.get("_portas")
    if not portas.has("banheiro"):
        return true
    return not bool(portas["banheiro"]["aberta"])


func _alternar_vaso(id: String) -> bool:
    if not _usando_vaso and not _porta_banheiro_fechada():
        _main._avisar("💭 preciso fechar a porta primeiro")
        return false
    if _usando_vaso:
        if _fase_vaso in ["sentando", "sentada"]:
            _levantar_do_vaso(false)
            return true
        return false  # abrindo/levantando/descarga: espera
    if _main._sentado_em != "" or _main._deitada_em != "" \
            or _jogador.animacao_atual() in [&"sentar",
            &"sentar_transicao", &"deitar", &"deitar_transicao",
            &"levantar_transicao"]:
        return false
    _usando_vaso = true
    _fase_vaso = "abrindo"
    _vaso_geracao += 1
    _sequencia_vaso(id, _vaso_geracao)
    return true

func _sequencia_vaso(id: String, geracao: int) -> void:
    _definir_ligado(id, true)  # tampa abre
    await get_tree().create_timer(0.65, false).timeout
    if geracao != _vaso_geracao or not _usando_vaso:
        return
    _fase_vaso = "sentando"
    _pos_antes_vaso = _jogador.global_position
    # senta encarando o norte da planta (costas p/ a caixa, sul)
    _jogador.ir_para(VASO_POS,
        VASO_POS + Vector3(0.0, 0.9, -2.0))
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = true
    _jogador.tocar_animacao(&"sentar")
    if _vaso_tween:
        _vaso_tween.kill()
    _vaso_tween = create_tween()
    _vaso_tween.tween_interval(0.55)
    _vaso_tween.tween_property(_jogador, "global_position:y",
        VASO_ALTURA_ASSENTO - VASO_CONTATO_MAE, 1.65) \
        .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    await get_tree().create_timer(2.3, false).timeout
    if geracao != _vaso_geracao or not _usando_vaso:
        return
    _fase_vaso = "sentada"
    _jogador.set_expressao(&"aliviada")
    var espera := VASO_TEMPO_SENTADA
    while espera > 0.0:
        await get_tree().create_timer(0.25, false).timeout
        if geracao != _vaso_geracao or not _usando_vaso \
                or _fase_vaso != "sentada":
            return
        if Time.get_ticks_msec() >= _segurar_vaso_ate:
            espera -= 0.25
    _levantar_do_vaso(false)

## Levanta (fim do tempo, E de novo ou mover), restaura posicao
## e colisao, da descarga e fecha a tampa. cancelado = mover:
## restaura na hora, sem tween de descida.
func _levantar_do_vaso(cancelado: bool) -> void:
    if not _usando_vaso or _fase_vaso in ["levantando",
            "descarga"]:
        return
    _vaso_geracao += 1
    var geracao := _vaso_geracao
    _fase_vaso = "levantando"
    if _vaso_tween:
        _vaso_tween.kill()
        _vaso_tween = null
    _jogador.set_expressao_por_exaustao(_jogador.nivel_exaustao)
    if cancelado:
        _restaurar_apos_vaso()
        _descarga_e_fecha(geracao)
        return
    _vaso_tween = create_tween()
    _vaso_tween.tween_property(_jogador, "global_position:y",
        _pos_antes_vaso.y, 0.45).set_trans(Tween.TRANS_SINE) \
        .set_ease(Tween.EASE_IN_OUT)
    _vaso_tween.tween_callback(func() -> void:
        if geracao == _vaso_geracao:
            _restaurar_apos_vaso()
            _descarga_e_fecha(geracao))

func _restaurar_apos_vaso() -> void:
    _jogador.parar_animacao(false)
    _jogador.global_position = _pos_antes_vaso
    _jogador.velocity = Vector3.ZERO
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false

func _descarga_e_fecha(geracao: int) -> void:
    _fase_vaso = "descarga"
    Audio.descarga()
    if _agua_descarga:
        _agua_descarga.visible = true
        _agua_descarga.position = Vector3.ZERO
        _agua_descarga.scale = Vector3.ONE
        _agua_descarga.rotation = Vector3.ZERO
        var tw := create_tween()
        tw.set_parallel(true)
        tw.tween_property(_agua_descarga, "position:y",
            -0.10, 1.5).set_trans(Tween.TRANS_QUAD) \
            .set_ease(Tween.EASE_IN)
        tw.tween_property(_agua_descarga, "scale",
            Vector3(0.55, 1.0, 0.55), 1.5)
        tw.tween_property(_agua_descarga, "rotation:y",
            TAU * 1.5, 1.5)
        tw.chain().tween_callback(
            func() -> void: _agua_descarga.visible = false)
    await get_tree().create_timer(1.5, false).timeout
    if geracao != _vaso_geracao:
        return
    _definir_ligado("banheiro_tampa_vaso", false)  # tampa fecha
    await get_tree().create_timer(0.6, false).timeout
    if geracao != _vaso_geracao:
        return
    _usando_vaso = false
    _fase_vaso = ""

## Correcao Fase D: limpeza de estado p/ o proximo dia.
## Cancela a sequencia do vaso sem descarga pendurada e
## restaura posicao/colisao; tampa fecha na hora.
func cancelar_vaso() -> void:
    _vaso_geracao += 1
    if _vaso_tween:
        _vaso_tween.kill()
        _vaso_tween = null
    if _usando_vaso and _pos_antes_vaso != Vector3.ZERO:
        _jogador.global_position = _pos_antes_vaso
    _usando_vaso = false
    _fase_vaso = ""
    _segurar_vaso_ate = 0
    if _agua_descarga:
        _agua_descarga.visible = false
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    if _interativos.has("banheiro_tampa_vaso") \
            and esta_ligado("banheiro_tampa_vaso"):
        _definir_ligado("banheiro_tampa_vaso", false, true)


func cancelar_troca_roupa() -> void:
    _pensando_geracao += 1
    _trocando_roupa = false
    _roupa_trocada = false


## Objeto da sala na mao sem mesa de centro p/ devolver:
## pousa no chao da sala (nunca some nem fica preso na mao).
func soltar_objeto_no_chao(pos: Vector3) -> bool:
    if _carregando == "":
        return false
    if _carregando == "vassoura":
        _cancelar_varrer()
        var no_v: Node3D = _vassoura["no"]
        _overlay(no_v, null)
        (_vassoura["forma"] as CollisionShape3D) \
            .disabled = false
        if no_v.get_parent() != self:
            no_v.get_parent().remove_child(no_v)
            add_child(no_v)
        no_v.global_transform = Transform3D(
            _base_encostada(Vector3(0, 0, -1)),
            Vector3(pos.x, 0.0, pos.z))
        _vassoura["superficie"] = "chao"
        _carregando = ""
        return true
    var id := _carregando
    var o: Dictionary = _objetos[id]
    var no: Node3D = o["no"]
    _overlay(no, null)
    (o["forma"] as CollisionShape3D).disabled = false
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
    no.global_position = pos
    no.rotation = Vector3.ZERO
    _objeto_solido(no)  # K14: previa do controle volta solida
    o["superficie"] = "chao"
    _carregando = ""
    return true


func _ao_animacao_cancelada(nome: StringName) -> void:
    if nome == &"pensando" and _trocando_roupa \
            and not _roupa_trocada:
        _pensando_geracao += 1
        _trocando_roupa = false
    # mover sentada no vaso: levanta na hora, com descarga
    if nome in [&"sentar", &"sentar_transicao"] \
            and _usando_vaso and _fase_vaso in ["sentando",
            "sentada"]:
        _levantar_do_vaso(true)

var _tempo_process := 1.0  # G2: varredura 10x/s basta
var _assinatura_process := ""


## Mira ampla do box (ver _criar_banheiro): ligada com a
## porta aberta, desligada enquanto mae/filho se movem rumo
## ao plano do vao (atravessando nao vira parede). Parada
## no vao, liga e a depenetration empurra de leve p/ fora
## do plano -- prompt de fechar alcancavel de onde ela
## parou ao sair, sem prender ninguem. Todo frame: o gate
## de 10x/s do _process_corpo atrasaria o prompt.
func _atualizar_mira_box_ampla() -> void:
    if not _forma_mira_box_ampla:
        return
    var atravessando := false
    var corpos: Array = [_jogador]
    var filho = _main.get("_filho")
    if filho is CharacterBody3D:
        corpos.append(filho)
    for corpo in corpos:
        var pos: Vector3 = corpo.global_position
        if pos.x < 5.65 or pos.x > 6.75:
            continue
        var dist_plano := absf(pos.z + 2.13)
        var vel: Vector3 = corpo.velocity
        var rumo_ao_plano: bool = \
            (pos.z > -2.13 and vel.z < -0.1) \
            or (pos.z < -2.13 and vel.z > 0.1)
        if dist_plano < 0.85 and rumo_ao_plano:
            atravessando = true
    _forma_mira_box_ampla.disabled = \
        not esta_ligado("banheiro_porta_box") or atravessando


func _process(delta: float) -> void:
    _atualizar_mira_box_ampla()
    _process_vassoura(delta)  # varrer/cooldown: todo frame
    # G2: 10x/s, mas na hora se carregar/posicionar/colocada
    # mudar (forma de colisao nao pode atrasar a mira)
    _tempo_process += delta
    var assinatura: String = _main._carregando + "|" \
        + _main._posicionando
    for id in _interativos:
        var peca_id: String = _interativos[id]["peca_id"]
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
    # interativo de peca fora da casa: sem colisao e desligado
    for id in _interativos:
        var a: Dictionary = _interativos[id]
        if a["peca_id"] == "":
            continue
        var peca: Dictionary = _main._pecas[a["peca_id"]]
        var ativa: bool = peca["colocada"] \
            and _main._carregando != a["peca_id"] \
            and _main._posicionando != a["peca_id"]
        (a["forma"] as CollisionShape3D).disabled = not ativa
        if not ativa and a["ligado"]:
            alternar(id, true)
    for id in _objetos:
        var o: Dictionary = _objetos[id]
        if _carregando == id:
            continue
        var superficie: String = o["superficie"]
        var ativa := true
        if _main._pecas.has(superficie):
            ativa = _main._pecas[superficie]["colocada"] \
                and _main._carregando != superficie
        (o["forma"] as CollisionShape3D).disabled = not ativa

# ---------- banheiro ----------
## Bancada x 5,65-6,55 / planta y 0,10-0,60, tampo 0,88; espelho
## na parede sul (planta y 0,10-0,13, altura 1,05-1,95); vaso a
## leste (x ~7,02); box x 5,58-6,51, planta y 2,19-3,12.
func _criar_banheiro() -> void:
    var madeira := _mat("banheiro_madeira", Color(0.62, 0.45, 0.30))
    var espelho_mat := _mat("espelho", Color(0.75, 0.85, 0.92),
        0.12, 0.85)
    var cromo := _mat("cromo", Color(0.80, 0.82, 0.85), 0.25, 0.9)
    var louca := _mat("louca", Color(0.96, 0.97, 0.98), 0.35)
    var agua_mat := _material_brilho(Color(0.45, 0.75, 1.0, 0.35),
        Color(0.25, 0.55, 0.95))
    # armario do espelho: interior raso na frente do espelho fixo,
    # porta-espelho abrindo p/ oeste; prateleiras + frascos dentro
    var interior := Node3D.new()
    interior.name = "ArmarioEspelhoInterior"
    add_child(interior)
    _caixa(interior, Vector3(6.10, 1.50, -0.145),
        Vector3(0.86, 0.86, 0.02),
        _mat("armario_fundo", Color(0.88, 0.85, 0.80)),
        "FundoArmarioEspelho")
    # caixa do armario: laterais/topo/base de madeira em volta do
    # interior, p/ nao ler como placa flutuando (banheiro estranho)
    for lado in [-0.445, 0.445]:
        _caixa(interior, Vector3(6.10 + lado, 1.50, -0.175),
            Vector3(0.03, 0.92, 0.09), madeira, "LateralArmario")
    for altura in [1.035, 1.965]:
        _caixa(interior, Vector3(6.10, altura, -0.175),
            Vector3(0.92, 0.03, 0.09), madeira, "TopoBaseArmario")
    for altura in [1.28, 1.56]:
        _caixa(interior, Vector3(6.10, altura, -0.175),
            Vector3(0.82, 0.02, 0.07), madeira, "PrateleiraEspelho")
    var cores_frasco := [Color(0.25, 0.55, 0.85),
        Color(0.90, 0.45, 0.55), Color(0.35, 0.75, 0.45),
        Color(0.95, 0.80, 0.35)]
    for i in 4:
        _cilindro(interior,
            Vector3(5.82 + i * 0.18, 1.36, -0.165), 0.028, 0.14,
            _mat("frasco_%d" % i, cores_frasco[i], 0.4), "Frasco")
        _cilindro(interior,
            Vector3(5.90 + i * 0.17, 1.63, -0.165), 0.022, 0.11,
            _mat("frasco_b_%d" % i, cores_frasco[3 - i], 0.4),
            "Frasco")
    var pivo_espelho := Node3D.new()
    pivo_espelho.name = "PivoEspelho"
    pivo_espelho.position = Vector3(5.66, 1.05, -0.19)
    add_child(pivo_espelho)
    _caixa(pivo_espelho, Vector3(0.44, 0.45, 0.012),
        Vector3(0.92, 0.94, 0.02), madeira, "MolduraEspelho")
    _caixa(pivo_espelho, Vector3(0.44, 0.45, 0.0),
        Vector3(0.88, 0.90, 0.025), espelho_mat, "PortaEspelho")
    _caixa(pivo_espelho, Vector3(0.44, 0.45, -0.016),
        Vector3(0.80, 0.82, 0.006),
        _mat("espelho_face", Color(0.82, 0.90, 0.97), 0.08, 0.9),
        "FaceEspelho")
    _cilindro(pivo_espelho, Vector3(0.82, 0.45, -0.045), 0.012,
        0.16, cromo, "PuxadorEspelho")
    var forma_espelho := _corpo_mira(pivo_espelho, "casa_id",
        "banheiro_espelho", Vector3(0.44, 0.45, 0.0),
        Vector3(0.88, 0.90, 0.06))
    # espelho DESLIZANTE (trilho acima): a folha que girava
    # varria o lugar natural em frente a pia e recusava abrir
    # com a mae ali (acesso real, print do Lukas 2026-12-26)
    _caixa(interior, Vector3(6.51, 2.00, -0.24),
        Vector3(1.75, 0.03, 0.03), cromo, "TrilhoEspelho")
    _registrar("banheiro_espelho", "o armário do espelho", "gaveta",
        pivo_espelho, forma_espelho,
        pivo_espelho.position + Vector3(0.82, 0.0, -0.07))
    # gaveta da bancada (frente norte, desliza p/ dentro do banheiro)
    var pivo_gaveta := Node3D.new()
    pivo_gaveta.name = "PivoGavetaBanheiro"
    pivo_gaveta.position = Vector3(6.10, 0.0, -0.615)
    add_child(pivo_gaveta)
    _caixa(pivo_gaveta, Vector3(0.0, 0.64, 0.0),
        Vector3(0.78, 0.26, 0.025), madeira, "FrenteGavetaBanheiro")
    _caixa(pivo_gaveta, Vector3(0.0, 0.52, 0.16),
        Vector3(0.72, 0.02, 0.32),
        _mat("gaveta_fundo", Color(0.85, 0.78, 0.66)),
        "FundoGavetaBanheiro")
    for lado in [-0.36, 0.36]:
        _caixa(pivo_gaveta, Vector3(lado, 0.60, 0.16),
            Vector3(0.02, 0.18, 0.32), madeira, "LateralGaveta")
    _caixa(pivo_gaveta, Vector3(0.0, 0.60, 0.315),
        Vector3(0.72, 0.18, 0.02), madeira, "TrasGaveta")
    _cilindro(pivo_gaveta, Vector3(0.0, 0.68, -0.035), 0.011, 0.22,
        cromo, "PuxadorGavetaBanheiro", Vector3(0.0, 0.0, PI / 2.0))
    var forma_gaveta := _corpo_mira(pivo_gaveta, "casa_id",
        "banheiro_gaveta", Vector3(0.0, 0.62, 0.0),
        Vector3(0.80, 0.34, 0.06))
    # desliza 0,20 m: com 0,30 a frente alcancava a barriga da
    # mae em frente a pia e a gaveta recusava abrir dali
    _registrar("banheiro_gaveta", "a gaveta da bancada", "gaveta",
        pivo_gaveta, forma_gaveta,
        pivo_gaveta.position + Vector3(0.0, 0.0, -0.20))
    # tampa do vaso: dobradica junto a caixa (sul), abre p/ tras
    var pivo_tampa := Node3D.new()
    pivo_tampa.name = "PivoTampaVaso"
    pivo_tampa.position = Vector3(7.02, 0.46, -0.30)
    add_child(pivo_tampa)
    var tampa := _cilindro(pivo_tampa, Vector3(0.0, 0.0, -0.24),
        0.20, 0.03, louca, "TampaVaso")
    tampa.scale = Vector3(1.0, 1.0, 1.35)
    # mira do vaso GENEROSA e fixa, saindo p/ frente da caixa
    # fixa do vaso (CAIXAS: x 6,79-7,25, planta y 0,08-0,84,
    # altura 0,85). Antes a mira era so a tampa (0,42x0,08x0,56
    # a 0,46 m), inteira DENTRO da caixa fixa: o raio de
    # interacao batia na caixa fixa primeiro e o prompt nunca
    # aparecia (print do Lukas 2026-12-26). Agora mirar o vaso
    # de frente, de cima ou da caixa pega a interacao.
    var forma_tampa := _corpo_mira(self, "casa_id",
        "banheiro_tampa_vaso", Vector3(7.02, 0.55, -0.72),
        Vector3(0.52, 0.95, 0.62))
    _registrar("banheiro_tampa_vaso", "o vaso", "vaso",
        pivo_tampa, forma_tampa, Vector3.ZERO,
        Vector3(deg_to_rad(102.0), 0.0, 0.0))
    # agua da descarga: disco na cuba que desce/gira + fio da
    # caixa, escondidos ate a descarga (geometria simples)
    _agua_descarga = Node3D.new()
    _agua_descarga.name = "AguaDescarga"
    _agua_descarga.visible = false
    add_child(_agua_descarga)
    var disco := _cilindro(_agua_descarga,
        Vector3(7.02, 0.40, -0.54), 0.155, 0.02, agua_mat,
        "AguaCuba")
    disco.scale = Vector3(1.0, 1.0, 1.35)
    _cilindro(_agua_descarga, Vector3(7.02, 0.52, -0.33),
        0.018, 0.26, agua_mat, "FioDescarga",
        Vector3(deg_to_rad(35.0), 0.0, 0.0))
    # torneira da pia: alavanca + fio de agua ate a cuba
    var agua_pia := _cilindro(self, Vector3(6.10, 0.97, -0.36),
        0.011, 0.20, agua_mat, "AguaTorneira")
    agua_pia.visible = false
    var pivo_torneira := Node3D.new()
    pivo_torneira.name = "TorneiraBanheiro"
    pivo_torneira.position = Vector3(6.10, 1.02, -0.20)
    add_child(pivo_torneira)
    _cilindro(pivo_torneira, Vector3(0.0, 0.0, 0.0), 0.022, 0.14,
        cromo, "CorpoTorneira")
    _cilindro(pivo_torneira, Vector3(0.0, 0.075, -0.08), 0.016,
        0.17, cromo, "BicaTorneira", Vector3(PI / 2.0, 0.0, 0.0))
    _caixa(pivo_torneira, Vector3(0.07, 0.09, 0.0),
        Vector3(0.10, 0.015, 0.03), cromo, "AlavancaTorneira")
    var forma_torneira := _corpo_mira(pivo_torneira, "casa_id",
        "banheiro_torneira", Vector3(0.0, 0.04, -0.06),
        Vector3(0.20, 0.22, 0.26))
    _registrar("banheiro_torneira", "a torneira da pia", "liga",
        pivo_torneira, forma_torneira, Vector3.ZERO, Vector3.ZERO,
        "", [agua_pia], Callable(self, "_ao_mudar_agua"))
    # porta do box DESLIZANTE telescopica (K12, bug do Lukas
    # 2026-12-27: "entra no box, fecha a porta e fica presa").
    # A folha de vidro girava p/ DENTRO e a abertura recusava
    # com a mae no arco -- e o box inteiro (0,93 m de fundo)
    # esta dentro do arco de uma folha de 0,60 m + capsula:
    # reabrir de dentro era impossivel de qualquer ponto
    # (reproduzido headless: false nos 4 cantos e no meio).
    # Girar p/ fora trocaria a armadilha de lado (quem abre
    # de fora esta sempre no arco). Deslizando nao ha arco:
    # dois paineis de 0,29 m correm p/ oeste e empilham sobre
    # o painel fixo oeste (trilhos em z -2,14/-2,11, em frente
    # a face dele), liberando o vao x 5,90-6,49 inteiro.
    # Mesmo remedio do espelho deslizante da pia. Puxadores
    # dos dois lados do painel leste; mira/colisao fisica em
    # cada painel (camada interativa, como as outras folhas).
    var vidro_mat := StandardMaterial3D.new()
    vidro_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    vidro_mat.albedo_color = Color(0.70, 0.85, 0.94, 0.18)
    vidro_mat.roughness = 0.12
    vidro_mat.metallic = 0.1
    var pivo_box := Node3D.new()
    pivo_box.name = "PivoPortaBox"
    pivo_box.position = Vector3(5.90, 0.0, -2.20)
    add_child(pivo_box)
    # trilho superior sobre o vao + painel fixo (x 5,60-6,50)
    _caixa(pivo_box, Vector3(0.15, 2.14, 0.075),
        Vector3(0.92, 0.035, 0.09), cromo, "TrilhoPortaBox")
    _caixa(pivo_box, Vector3(0.15, 0.015, 0.075),
        Vector3(0.92, 0.03, 0.09), cromo, "GuiaPortaBox")
    # [centro fechado local, trilho z local]: painel oeste e
    # leste; abertos, os dois empilham em x local -0,145
    var forma_box: CollisionShape3D
    for dados_painel in [[0.155, 0.06], [0.445, 0.09]]:
        # nome "Corpo..." fora da fusao estatica da leveza
        # (G6 funde o pivo inteiro num mesh so e os paineis
        # precisam deslizar separados)
        var painel := Node3D.new()
        painel.name = "CorpoPainelBox"
        painel.position = Vector3(dados_painel[0], 0.0,
            dados_painel[1])
        pivo_box.add_child(painel)
        _caixa(painel, Vector3(0.0, 1.06, 0.0),
            Vector3(0.29, 2.08, 0.02), vidro_mat,
            "PainelBoxVidro")
        _caixa(painel, Vector3(0.0, 2.11, 0.0),
            Vector3(0.31, 0.04, 0.035), cromo, "PainelBoxTopo")
        _caixa(painel, Vector3(0.0, 0.03, 0.0),
            Vector3(0.31, 0.04, 0.035), cromo, "PainelBoxBase")
        for lado in [-0.135, 0.135]:
            _caixa(painel, Vector3(lado, 1.06, 0.0),
                Vector3(0.025, 2.08, 0.035), cromo,
                "PainelBoxMontante")
        forma_box = _corpo_mira(painel, "casa_id",
            "banheiro_porta_box", Vector3(0.0, 1.06, 0.0),
            Vector3(0.29, 2.08, 0.07))
        _paineis_box.append({"no": painel,
            "fechado": painel.position,
            "aberto": Vector3(-0.145, 0.0, dados_painel[1])})
    # puxadores dos dois lados, no montante leste do painel
    # leste (o que a mao alcanca de dentro e de fora)
    var painel_leste: Node3D = _paineis_box[1]["no"]
    _cilindro(painel_leste, Vector3(0.10, 1.10, 0.045), 0.012,
        0.42, cromo, "PuxadorPortaBoxFora")
    _cilindro(painel_leste, Vector3(0.10, 1.10, -0.045), 0.012,
        0.42, cromo, "PuxadorPortaBoxDentro")
    _registrar("banheiro_porta_box", "a porta do box",
        "deslizante", pivo_box, forma_box, Vector3.ZERO,
        Vector3.ZERO, "", [],
        Callable(self, "_ao_mudar_porta_box"))
    # mira ampla do vao (K12 prompt alcancavel): aberta, os
    # paineis empilham a oeste e mirar o vao/trilho nao dava
    # prompt de fechar. Corpo de mira sobre o vao inteiro,
    # ligado so com a porta aberta e ninguem atravessando
    # (_process_corpo desliga com mae/filho em movimento p/
    # o plano ou dentro do vao: mira nao vira parede).
    _forma_mira_box_ampla = _corpo_mira(pivo_box, "casa_id",
        "banheiro_porta_box", Vector3(0.30, 1.06, 0.07),
        Vector3(0.60, 2.08, 0.02))
    _forma_mira_box_ampla.disabled = true
    # chuveiro: cabeca, cone de agua translucido + gotas simples
    var agua_chuveiro := Node3D.new()
    agua_chuveiro.name = "AguaChuveiro"
    agua_chuveiro.visible = false
    add_child(agua_chuveiro)
    var agua_cone_mat := _material_brilho(
        Color(0.45, 0.75, 1.0, 0.13), Color(0.25, 0.55, 0.95))
    var cone := MeshInstance3D.new()
    var cone_mesh := CylinderMesh.new()
    cone_mesh.top_radius = 0.085
    cone_mesh.bottom_radius = 0.20
    cone_mesh.height = 1.86
    cone_mesh.radial_segments = 16
    cone.mesh = cone_mesh
    cone.position = Vector3(6.05, 1.08, -2.78)
    cone.material_override = agua_cone_mat
    cone.name = "ConeChuveiro"
    agua_chuveiro.add_child(cone)
    for i in 12:
        var ang := TAU * float(i) / 12.0
        _cilindro(agua_chuveiro,
            Vector3(6.05 + cos(ang) * 0.11, 1.08,
                -2.78 + sin(ang) * 0.11),
            0.006, 1.80, agua_mat, "FioChuveiro")
    var pivo_chuveiro := Node3D.new()
    pivo_chuveiro.name = "Chuveiro"
    pivo_chuveiro.position = Vector3(6.05, 2.02, -2.95)
    add_child(pivo_chuveiro)
    _cilindro(pivo_chuveiro, Vector3(0.0, 0.10, -0.08), 0.018, 0.28,
        cromo, "CanoChuveiro", Vector3(PI / 2.0, 0.0, 0.0))
    # sem cabeca nova: a do GLB fixo ja existe (duplicava na foto)
    _cilindro(self, Vector3(6.05, 1.12, -3.06), 0.035, 0.05, cromo,
        "RegistroChuveiro", Vector3(PI / 2.0, 0.0, 0.0))
    # mira do chuveiro no registro, junto a parede norte: a
    # antiga (0,55x1,35x0,55 no meio do box) era caixa fisica
    # invisivel bloqueando a mae de entrar/ficar no box
    var forma_chuveiro := _corpo_mira(self, "casa_id",
        "banheiro_chuveiro", Vector3(6.05, 1.25, -3.00),
        Vector3(0.50, 0.80, 0.20))
    var ancora_chuveiro := Node3D.new()
    ancora_chuveiro.name = "AncoraChuveiro"
    ancora_chuveiro.position = Vector3(6.05, 1.25, -3.00)
    add_child(ancora_chuveiro)
    _registrar("banheiro_chuveiro", "o chuveiro", "liga",
        ancora_chuveiro, forma_chuveiro, Vector3.ZERO,
        Vector3.ZERO, "", [agua_chuveiro],
        Callable(self, "_ao_mudar_agua"))

## Desliza os paineis do box (tween igual ao das folhas;
## instantaneo = foto/teste/save, pousa na hora).
func _ao_mudar_porta_box(aberto: bool) -> void:
    if _box_tween:
        _box_tween.kill()
        _box_tween = null
    if _definindo_instantaneo:
        for painel in _paineis_box:
            (painel["no"] as Node3D).position = \
                painel["aberto"] if aberto else painel["fechado"]
        return
    _box_tween = create_tween()
    _box_tween.set_parallel(true)
    for painel in _paineis_box:
        var alvo: Vector3 = painel["aberto"] if aberto \
            else painel["fechado"]
        _box_tween.tween_property(painel["no"], "position",
            alvo, 0.55).set_trans(Tween.TRANS_QUAD) \
            .set_ease(Tween.EASE_OUT)

## Espelho do quarto principal (bug do Lukas: so o do
## banheiro refletia). O espelho do GLB fixo
## (QuartoPrincipalFixo_Espelho, x 5,70-6,40, altura
## 0,50-2,20, plano z -5,90 na parede norte) e so material
## metalico: some aqui ANTES da fusao da leveza (G6 pula
## invisivel) e ganha face propria igual a do banheiro --
## pedidos_filhas troca a face por vidro translucido e poe
## a copia espelhada atras (J2, sem render target). A
## moldura de madeira do GLB fica. Container "Pivo..." fora
## da fusao estatica; a classificacao G5 poe a face na
## camada do quarto pelo AABB.
func _criar_espelho_quarto() -> void:
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no.name == "QuartoPrincipalFixo_Espelho" \
                and no is Node3D:
            (no as Node3D).visible = false
        pilha.append_array(no.get_children())
    var pivo := Node3D.new()
    pivo.name = "PivoEspelhoQuarto"
    pivo.position = Vector3(6.05, 1.35, -5.90)
    add_child(pivo)
    _caixa(pivo, Vector3(0.0, 0.0, 0.02),
        Vector3(0.70, 1.70, 0.006),
        _mat("espelho_face", Color(0.82, 0.90, 0.97), 0.08, 0.9),
        "FaceEspelhoQuarto")

func _ao_mudar_agua(_ligado: bool) -> void:
    # chuveiro: chuveiro.ogg (chuva do Lukas filtrada, loop
    # baixo); pia: torneira.ogg dele a -15 dB (fio fino; o
    # barulho alto era o som gerado removido). Players
    # separados: os dois ligados somam os dois loops, cada
    # um desliga com fade sem derrubar o outro.
    Audio.chuveiro(esta_ligado("banheiro_chuveiro"))
    Audio.agua(esta_ligado("banheiro_torneira"), -15.0)

# ---------- guarda-roupa do quarto principal ----------
## Vao x 9,31-9,93, planta y 3,40-5,80, altura 2,40 (a casca
## estatica saiu do GLB fixo). Portas na face oeste (x ~9,28),
## interior com prateleiras, cabideiro e roupas simples; mirar
## nas roupas troca cor/padrao da mae (player.gd).
func _criar_guarda_roupa() -> void:
    var corpo_mat := _mat("guarda_roupa_corpo",
        Color(0.94, 0.92, 0.88), 0.55)
    var porta_mat := _mat("guarda_roupa_porta",
        Color(0.78, 0.64, 0.46), 0.6)
    var interior_mat := _mat("guarda_roupa_interior",
        Color(0.88, 0.84, 0.76), 0.8)
    var cromo := _mat("cromo", Color(0.80, 0.82, 0.85), 0.25, 0.9)
    var raiz := Node3D.new()
    raiz.name = "GuardaRoupa"
    add_child(raiz)
    # casca oca: fundo, laterais, topo, base, divisoria
    _caixa(raiz, Vector3(9.90, 1.20, -4.60),
        Vector3(0.04, 2.40, 2.40), corpo_mat, "FundoGuardaRoupa")
    _caixa(raiz, Vector3(9.61, 1.20, -5.78),
        Vector3(0.62, 2.40, 0.04), corpo_mat, "LateralNorte")
    _caixa(raiz, Vector3(9.61, 1.20, -3.42),
        Vector3(0.62, 2.40, 0.04), corpo_mat, "LateralSul")
    _caixa(raiz, Vector3(9.61, 2.38, -4.60),
        Vector3(0.62, 0.04, 2.40), corpo_mat, "TopoGuardaRoupa")
    _caixa(raiz, Vector3(9.61, 0.04, -4.60),
        Vector3(0.62, 0.08, 2.40), corpo_mat, "BaseGuardaRoupa")
    _caixa(raiz, Vector3(9.61, 1.20, -4.60),
        Vector3(0.56, 2.28, 0.03), interior_mat, "Divisoria")
    # prateleiras no lado sul + caixas/roupas dobradas
    for altura in [0.55, 1.05, 1.55, 2.05]:
        _caixa(raiz, Vector3(9.61, altura, -4.02),
            Vector3(0.54, 0.03, 1.10), interior_mat, "Prateleira")
    var cores_dobradas := [Color(0.55, 0.35, 0.75),
        Color(0.85, 0.45, 0.35), Color(0.35, 0.60, 0.80),
        Color(0.45, 0.75, 0.50)]
    for i in 4:
        _caixa(raiz, Vector3(9.61, 0.68 + i * 0.50, -4.02),
            Vector3(0.40, 0.20, 0.62),
            _mat("roupa_dobrada_%d" % i, cores_dobradas[i], 0.9),
            "RoupaDobrada")
    # cabideiro no lado norte + roupas penduradas (troca de roupa)
    _cilindro(raiz, Vector3(9.61, 2.02, -5.18), 0.014, 1.05, cromo,
        "Cabideiro", Vector3(PI / 2.0, 0.0, 0.0))
    var cores_penduradas := [Color(0.85, 0.62, 0.20),
        Color(0.48, 0.30, 0.72), Color(0.78, 0.25, 0.28),
        Color(0.25, 0.45, 0.80), Color(0.92, 0.55, 0.65),
        Color(0.30, 0.62, 0.42)]
    var roupas := Node3D.new()
    roupas.name = "RoupasPenduradas"
    raiz.add_child(roupas)
    for i in 6:
        var z := -5.58 + i * 0.16
        _cilindro(roupas, Vector3(9.61, 1.96, z), 0.006, 0.10,
            cromo, "Cabide")
        _caixa(roupas, Vector3(9.61, 1.48, z),
            Vector3(0.34, 0.88, 0.07),
            _mat("roupa_pendurada_%d" % i, cores_penduradas[i], 0.9),
            "RoupaPendurada")
    var forma_roupa := _corpo_mira(raiz, "casa_id",
        "guarda_roupa_roupas", Vector3(9.55, 1.45, -5.18),
        Vector3(0.45, 1.15, 1.05))
    var ancora_roupa := Node3D.new()
    ancora_roupa.name = "AncoraRoupas"
    ancora_roupa.position = Vector3(9.55, 1.45, -5.18)
    raiz.add_child(ancora_roupa)
    _registrar("guarda_roupa_roupas", "as roupas", "roupa",
        ancora_roupa, forma_roupa)
    # duas portas, dobradicas nas laterais, abrindo p/ o quarto
    # porta norte abre so 52 graus: a cama/mesa de cabeceira
    # ficam no arco de abertura total (auditoria espacial)
    for dados in [["guarda_roupa_porta_norte", -5.72, 1.0, 52.0],
            ["guarda_roupa_porta_sul", -3.48, -1.0, 108.0]]:
        var pivo := Node3D.new()
        pivo.name = "Pivo_" + dados[0]
        pivo.position = Vector3(9.285, 0.08, dados[1])
        raiz.add_child(pivo)
        var sinal: float = dados[2]
        _caixa(pivo, Vector3(0.0, 1.12, sinal * 0.56),
            Vector3(0.03, 2.24, 1.12), porta_mat, "PortaGuardaRoupa")
        _caixa(pivo, Vector3(-0.02, 1.12, sinal * 0.56),
            Vector3(0.008, 2.02, 0.92),
            _mat("guarda_roupa_relevo", Color(0.72, 0.58, 0.41),
                0.65), "RelevoPorta")
        _cilindro(pivo, Vector3(-0.045, 1.05, sinal * 1.02), 0.011,
            0.34, cromo, "PuxadorGuardaRoupa")
        var forma := _corpo_mira(pivo, "casa_id", dados[0],
            Vector3(0.0, 1.12, sinal * 0.56),
            Vector3(0.07, 2.24, 1.12))
        # sinal NEGATIVO: com +sinal a folha girava p/ dentro
        # do guarda-roupa (centro aberto x 9,73/9,82, a sul
        # atravessando a parede leste -- K12). Abrindo p/ o
        # quarto, a norte para a 52 graus antes da cama/mesa
        # de cabeceira e a sul abre 108 graus livre (arco
        # conferido com arco_bloqueado: sem bloqueador).
        _registrar(dados[0], "a porta do guarda-roupa", "porta",
            pivo, forma, Vector3.ZERO,
            Vector3(0.0, -sinal * deg_to_rad(float(dados[3])),
                0.0))

# ---------- escritorio (segundo quarto) ----------
## Escrivaninha/cadeira/planta entram no layout inicial (main.gd);
## aqui: tela do PC ligando, luminaria de mesa com luz, livros na
## prateleira fixa e teclado. PC/luminaria sao filhos da peca:
## acompanham mover a escrivaninha e desligam fora da casa.
func _criar_escritorio() -> void:
    if not _main._pecas.has("escrivaninha"):
        return
    var mesa: Node3D = _main._pecas["escrivaninha"]["no"]
    _pc_tela_mat = StandardMaterial3D.new()
    _pc_tela_mat.albedo_color = Color(0.10, 0.16, 0.28)
    _pc_tela_mat.emission_enabled = true
    _pc_tela_mat.emission = Color(0.35, 0.65, 1.0)
    _pc_tela_mat.emission_energy_multiplier = 0.0
    _pc_tela_mat.roughness = 0.35
    # UMA tela so, na face norte do monitor (p/ a cadeira). A
    # tela do GLB (virada p/ a parede sul) foi removida do
    # escrivaninha.glb -- eram duas telas duplicadas (Lukas)
    # painel do monitor no GLB: x -0,09..0,49, y 0,90..1,26,
    # z 0,10..0,14; a tela fica na face norte dele (z 0,092)
    _caixa(mesa, Vector3(0.20, 1.08, 0.092),
        Vector3(0.54, 0.32, 0.015), _pc_tela_mat, "TelaPC")
    # barras de "trabalho" na tela, so no estado trabalhando
    _pc_barras_trabalho = Node3D.new()
    _pc_barras_trabalho.name = "BarrasTrabalho"
    _pc_barras_trabalho.visible = false
    mesa.add_child(_pc_barras_trabalho)
    var barra_mat := _material_brilho(Color(0.9, 0.97, 1.0, 0.9),
        Color(0.8, 0.92, 1.0))
    for i in 4:
        _caixa(_pc_barras_trabalho,
            Vector3(0.20 - 0.05 + (i % 2) * 0.06,
                1.17 - i * 0.06, 0.082),
            Vector3(0.34 - (i % 3) * 0.07, 0.022, 0.004),
            barra_mat, "LinhaTrabalho")
    # teclado com fileiras de teclas + mouse no mousepad
    _caixa(mesa, Vector3(0.20, 0.775, -0.21),
        Vector3(0.44, 0.018, 0.15),
        _mat("teclado", Color(0.16, 0.16, 0.20), 0.6), "Teclado")
    for i in 3:
        _caixa(mesa, Vector3(0.20, 0.786, -0.255 + i * 0.045),
            Vector3(0.40, 0.006, 0.028),
            _mat("teclas", Color(0.32, 0.32, 0.38), 0.6),
            "FileiraTeclas")
    _caixa(mesa, Vector3(-0.14, 0.768, -0.20),
        Vector3(0.14, 0.004, 0.18),
        _mat("mousepad", Color(0.20, 0.22, 0.34), 0.9),
        "Mousepad")
    _esfera(mesa, Vector3(-0.14, 0.782, -0.20),
        0.032, _mat("mouse", Color(0.16, 0.16, 0.20), 0.45),
        "Mouse", Vector3(0.85, 0.55, 1.35))
    _caixa(mesa, Vector3(-0.14, 0.798, -0.225),
        Vector3(0.008, 0.008, 0.022),
        _mat("rodinha_mouse", Color(0.55, 0.55, 0.62), 0.5),
        "RodinhaMouse")
    var forma_pc := _corpo_mira(mesa, "casa_id", "escritorio_pc",
        Vector3(0.20, 1.02, -0.10), Vector3(0.62, 0.55, 0.30))
    var ancora_pc := Node3D.new()
    ancora_pc.name = "AncoraPC"
    ancora_pc.position = Vector3(0.20, 1.02, -0.10)
    mesa.add_child(ancora_pc)
    _registrar("escritorio_pc", "o PC", "pc", ancora_pc,
        forma_pc, Vector3.ZERO, Vector3.ZERO, "escrivaninha", [],
        Callable(self, "_ao_mudar_pc"))
    _criar_menu_pc()
    # luminaria de mesa
    var lampada_mat := StandardMaterial3D.new()
    lampada_mat.albedo_color = Color(0.95, 0.85, 0.60)
    lampada_mat.emission_enabled = true
    lampada_mat.emission = Color(1.0, 0.82, 0.50)
    lampada_mat.emission_energy_multiplier = 0.0
    var luminaria := Node3D.new()
    luminaria.name = "LuminariaMesa"
    luminaria.position = Vector3(0.58, 0.765, 0.10)
    mesa.add_child(luminaria)
    _cilindro(luminaria, Vector3(0.0, 0.015, 0.0), 0.075, 0.03,
        _mat("luminaria_base", Color(0.20, 0.20, 0.24), 0.5),
        "BaseLuminaria")
    _cilindro(luminaria, Vector3(0.0, 0.20, 0.0), 0.012, 0.38,
        _mat("cromo", Color(0.80, 0.82, 0.85), 0.25, 0.9),
        "HasteLuminaria")
    var cupula := _cilindro(luminaria, Vector3(0.0, 0.42, 0.0),
        0.085, 0.13, lampada_mat, "CupulaLuminaria")
    cupula.scale = Vector3(1.0, 1.0, 1.0)
    var luz := OmniLight3D.new()
    luz.name = "LuzLuminaria"
    luz.position = Vector3(0.0, 0.40, 0.0)
    luz.light_color = Color(1.0, 0.85, 0.60)
    luz.light_energy = 0.55
    luz.omni_range = 2.6
    luz.visible = false
    luminaria.add_child(luz)
    var forma_lamp := _corpo_mira(mesa, "casa_id",
        "escritorio_luminaria", Vector3(0.58, 1.05, 0.10),
        Vector3(0.24, 0.62, 0.24))
    _registrar("escritorio_luminaria", "a luminária", "liga",
        luminaria, forma_lamp, Vector3.ZERO, Vector3.ZERO,
        "escrivaninha", [luz],
        func(ligado: bool) -> void:
            lampada_mat.emission_energy_multiplier = \
                0.9 if ligado else 0.0)
    # livros na prateleira fixa do escritorio
    var cores_livro := [Color(0.70, 0.30, 0.30),
        Color(0.30, 0.50, 0.75), Color(0.35, 0.65, 0.40),
        Color(0.85, 0.65, 0.25), Color(0.55, 0.40, 0.70)]
    for i in 5:
        _caixa(self, Vector3(9.75, 1.70, -2.85 + i * 0.09),
            Vector3(0.24, 0.30, 0.055),
            _mat("livro_escritorio_%d" % i, cores_livro[i], 0.85),
            "LivroPrateleira")

## ---------- PC do escritorio: menu Trabalhar / Sair ----------
## Ligar o PC (E) abre menu simples. Trabalhar ainda nao tem
## logica (pedido do Lukas): estado honesto -- ela senta na
## cadeira do escritorio, tela mostra linhas de trabalho e o
## prompt diz "Trabalhando"; E/mover levanta e encerra. Sair
## fecha o menu e desliga o PC.
func _ao_mudar_pc(ligado: bool) -> void:
    if _pc_tela_mat:
        _pc_tela_mat.emission_energy_multiplier = \
            1.15 if ligado else 0.0
        _pc_tela_mat.albedo_color = Color(0.35, 0.60, 0.95) \
            if ligado else Color(0.10, 0.16, 0.28)
    if not ligado:
        if _trabalhando:
            Audio.efeito("pc_desligar")  # trabalho cortado no PC
        _trabalhando = false
        if _pc_barras_trabalho:
            _pc_barras_trabalho.visible = false
        if _jogador.has_method("atualizar_animacao_sentada"):
            _jogador.atualizar_animacao_sentada()
        _fechar_menu_pc()

func _alternar_pc(id: String) -> bool:
    if _trabalhando:
        return false  # E/mover levanta (main cuida do sentar)
    if not esta_ligado(id):
        _definir_ligado(id, true)
    _abrir_menu_pc()
    return true

func trabalhando() -> bool:
    return _trabalhando

func menu_pc_aberto() -> bool:
    return _pc_menu_aberto

func _criar_menu_pc() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 5
    add_child(camada)
    _pc_menu = PanelContainer.new()
    _pc_menu.name = "MenuPC"
    _pc_menu.set_anchors_preset(Control.PRESET_CENTER)
    _pc_menu.position = Vector2(-130, -95)
    _pc_menu.size = Vector2(260, 190)
    _pc_menu.visible = false
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.99, 0.95, 0.92, 0.97)
    estilo.border_color = Color(0.42, 0.23, 0.17)
    estilo.set_border_width_all(4)
    estilo.set_corner_radius_all(24)
    _pc_menu.add_theme_stylebox_override("panel", estilo)
    camada.add_child(_pc_menu)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 12)
    _pc_menu.add_child(caixa)
    var titulo := Label.new()
    titulo.text = "PC do escritório"
    titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    titulo.add_theme_font_size_override("font_size", 24)
    titulo.add_theme_color_override("font_color",
        Color(0.30, 0.18, 0.12))
    caixa.add_child(titulo)
    for dados in [["Trabalhar", "_ao_trabalhar"],
            ["Sair", "_ao_sair_pc"]]:
        var botao := Button.new()
        botao.text = dados[0]
        botao.custom_minimum_size = Vector2(200, 48)
        botao.add_theme_font_size_override("font_size", 22)
        botao.pressed.connect(Callable(self, dados[1]))
        caixa.add_child(botao)

func _abrir_menu_pc() -> void:
    _pc_menu_aberto = true
    if _pc_menu:
        _pc_menu.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    Audio.efeito("select", 0.0, true)

func _fechar_menu_pc() -> void:
    if not _pc_menu_aberto:
        return
    _pc_menu_aberto = false
    if _pc_menu:
        _pc_menu.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Botao Trabalhar (e API p/ teste/logica depois).
func trabalhar() -> bool:
    if _trabalhando or not esta_ligado("escritorio_pc"):
        return false
    # Ressalva Fase D: evento chamando trabalhar() sobre estado
    # incompatível recusa (deitada, sentada em outro lugar,
    # vaso, preparando, telefone, bocejo, roupa, mãos ocupadas)
    if _main._deitada_em != "" or _usando_vaso \
            or _main._preparando or _main._telefone_ativo \
            or _main._bocejando_para_cama or _trocando_roupa:
        return false
    if _main._sentado_em != "" \
            and _main._sentado_em != "cadeira_escritorio":
        return false
    if _main.has_method("_item_na_mao") \
            and _main._item_na_mao() != "":
        return false
    # Correcao Fase D: cadeira do escritorio colocada mas
    # ocupada (filho/visita) nao vira trabalho em pe
    # silencioso -- recusa com aviso e o menu continua aberto.
    # Sem cadeira na casa, em pe e o estado honesto ja avisado
    # pela logica (G/mover encerra).
    if _main._sentado_em == "" \
            and _main._pecas.has("cadeira_escritorio") \
            and _main._pecas["cadeira_escritorio"]["colocada"]:
        var ocupada: bool = _main._filho.sentado_em \
                == "cadeira_escritorio" \
            or (_main._filho.has_method("assento_alvo") \
                and _main._filho.assento_alvo() \
                == "cadeira_escritorio") \
            or (_main._visita != null \
                and _main._visita.has_method(
                    "assento_reservado") \
                and _main._visita.assento_reservado() \
                == "cadeira_escritorio")
        if ocupada:
            _main._avisar("A cadeira do escritório está "
                + "ocupada — trabalho espera ela liberar")
            return false
    _fechar_menu_pc()
    _trabalhando = true
    if _pc_barras_trabalho:
        _pc_barras_trabalho.visible = true
    Audio.efeito("pc_ligar")  # comecou a trabalhar (agrupar cores)
    # senta na cadeira do escritorio se ela estiver na casa;
    # sem cadeira, fica em pe diante do PC (estado honesto)
    if _main._pecas.has("cadeira_escritorio") \
            and _main._pecas["cadeira_escritorio"]["colocada"] \
            and _main._sentado_em == "":
        _main._sentar("cadeira_escritorio")
    # clip digitar (FBX do Lukas) se ela ja estava sentada;
    # se sentou agora, o player ja escolheu pelo contexto
    if _jogador.has_method("atualizar_animacao_sentada"):
        _jogador.atualizar_animacao_sentada()
    interativo_alternado.emit("escritorio_pc", true)
    return true

func _ao_trabalhar() -> void:
    trabalhar()

## Botao Sair: fecha o menu e desliga o PC.
func sair_pc() -> void:
    _fechar_menu_pc()
    if esta_ligado("escritorio_pc"):
        _definir_ligado("escritorio_pc", false)

func _ao_sair_pc() -> void:
    sair_pc()

## Fim do trabalho (levantou da cadeira / moveu): tela volta
## ao estado ligado simples; E no PC reabre o menu.
func encerrar_trabalho() -> void:
    if not _trabalhando:
        return
    _trabalhando = false
    Audio.efeito("pc_desligar")  # terminou o trabalho no PC
    if _pc_barras_trabalho:
        _pc_barras_trabalho.visible = false
    # continua sentada sem operacao: clip volta p/ sentado_idle
    if _jogador.has_method("atualizar_animacao_sentada"):
        _jogador.atualizar_animacao_sentada()

# ---------- sala: TV ligando ----------
func _criar_sala() -> void:
    if not _main._pecas.has("rack_tv"):
        return
    var rack: Node3D = _main._pecas["rack_tv"]["no"]
    var tela_mat := StandardMaterial3D.new()
    tela_mat.albedo_color = Color(0.06, 0.08, 0.14)
    tela_mat.emission_enabled = true
    tela_mat.emission = Color(0.45, 0.70, 1.0)
    tela_mat.emission_energy_multiplier = 0.0
    tela_mat.roughness = 0.3
    # tela do GLB: x local 0,133-0,151, altura 0,73-1,59; a face
    # visivel (oeste, p/ o sofa) ganha o painel que acende
    var tela := _caixa(rack, Vector3(0.128, 1.16, 0.0),
        Vector3(0.012, 0.84, 1.50), tela_mat, "TelaTV")
    var luz := OmniLight3D.new()
    luz.name = "LuzTV"
    luz.position = Vector3(-0.35, 1.15, 0.0)
    luz.light_color = Color(0.55, 0.75, 1.0)
    luz.light_energy = 0.45
    luz.omni_range = 3.2
    luz.visible = false
    rack.add_child(luz)
    # mira sai p/ frente do rack (oeste, lado do sofa): dentro da
    # caixa da peca ela nunca ganhava o raio e a TV nao era
    # miravel (mesmo conserto da mira generosa do vaso)
    var forma := _corpo_mira(rack, "casa_id", "sala_tv",
        Vector3(-0.26, 1.16, 0.0), Vector3(0.08, 0.92, 1.58))
    var ancora := Node3D.new()
    ancora.name = "AncoraTV"
    ancora.position = Vector3(0.10, 1.16, 0.0)
    rack.add_child(ancora)
    _registrar("sala_tv", "a TV", "liga", ancora, forma,
        Vector3.ZERO, Vector3.ZERO, "rack_tv", [luz],
        func(ligado: bool) -> void:
            tela_mat.emission_energy_multiplier = \
                1.25 if ligado else 0.0
            tela_mat.albedo_color = Color(0.40, 0.65, 1.0) \
                if ligado else Color(0.06, 0.08, 0.14))

# ---------- objetos da mesa de centro (pegaveis) ----------
## A decoracao fundida saiu do GLB; livro, xicara de cafe,
## controle e vasinho nascem como objetos com colisao sobre a
## mesa de centro (tampo local 0,462) e podem ir p/ o rack ou
## p/ a mesa de jantar. F devolve p/ a mesa de centro.
const OBJETOS := [
    ["livro_sala", "livro", 0.14, 0.05, 0.02, 0.38],
    ["xicara_sala", "xícara de café", 0.055, 0.08, -0.16, 0.15],
    ["controle_sala", "controle remoto", 0.09, 0.03, 0.13, -0.42],
    ["vaso_sala", "vasinho", 0.07, 0.20, -0.18, -0.10],
]

func _criar_objetos_mesa_centro() -> void:
    if not _main._pecas.has("mesa_centro"):
        return
    var mesa: Node3D = _main._pecas["mesa_centro"]["no"]
    for dados in OBJETOS:
        var no := Node3D.new()
        no.name = "Objeto_" + dados[0]
        mesa.add_child(no)
        no.position = Vector3(dados[4], 0.462, dados[5])
        _construir_objeto(no, dados[0])
        var corpo := StaticBody3D.new()
        corpo.collision_layer = 4
        corpo.collision_mask = 0
        corpo.name = "CorpoObjeto"
        corpo.set_meta("objeto_id", dados[0])
        no.add_child(corpo)
        var forma := CollisionShape3D.new()
        var cilindro := CylinderShape3D.new()
        cilindro.radius = float(dados[2])
        # mira minima de 0,10 m: o controle (0,03) ficava inteiro
        # dentro da caixa da mesa de centro (topo 0,50) e nunca
        # era miravel p/ pegar (Fase B2 precisa dele na mao)
        cilindro.height = maxf(float(dados[3]), 0.10)
        forma.shape = cilindro
        forma.position = Vector3(0.0, cilindro.height * 0.5, 0.0)
        corpo.add_child(forma)
        _objetos[dados[0]] = {
            "no": no, "forma": forma, "rotulo": dados[1],
            "raio": float(dados[2]), "altura": float(dados[3]),
            "superficie": "mesa_centro",
            "pos_mesa": Vector3(dados[4], 0.462, dados[5]),
        }

func _construir_objeto(no: Node3D, id: String) -> void:
    match id:
        "livro_sala":
            _caixa(no, Vector3(0.0, 0.018, 0.0),
                Vector3(0.22, 0.036, 0.30),
                _mat("livro_capa", Color(0.30, 0.55, 0.45), 0.8),
                "CapaLivro")
            _caixa(no, Vector3(0.008, 0.020, 0.0),
                Vector3(0.20, 0.028, 0.28),
                _mat("livro_paginas", Color(0.96, 0.94, 0.88), 0.9),
                "PaginasLivro")
            _caixa(no, Vector3(-0.01, 0.048, 0.02),
                Vector3(0.19, 0.028, 0.26),
                _mat("livro_capa2", Color(0.85, 0.60, 0.30), 0.8),
                "CapaLivro2")
        "xicara_sala":
            _cilindro(no, Vector3(0.0, 0.035, 0.0), 0.042, 0.07,
                _mat("xicara_azul", Color(0.30, 0.50, 0.80), 0.35),
                "Xicara")
            _cilindro(no, Vector3(0.0, 0.068, 0.0), 0.036, 0.006,
                _mat("cafe", Color(0.25, 0.14, 0.08), 0.4), "Cafe")
            var alca := MeshInstance3D.new()
            var toro := TorusMesh.new()
            toro.inner_radius = 0.016
            toro.outer_radius = 0.026
            toro.rings = 10
            toro.ring_segments = 6
            alca.mesh = toro
            alca.position = Vector3(0.048, 0.035, 0.0)
            alca.material_override = _mat("xicara_azul",
                Color(0.30, 0.50, 0.80), 0.35)
            alca.name = "AlcaXicara"
            no.add_child(alca)
        "controle_sala":
            _caixa(no, Vector3(0.0, 0.014, 0.0),
                Vector3(0.055, 0.028, 0.16),
                _mat("controle", Color(0.10, 0.10, 0.12), 0.5),
                "Controle")
            for i in 6:
                _cilindro(no,
                    Vector3(-0.014 + (i % 2) * 0.028, 0.030,
                        -0.05 + (i / 2) * 0.035),
                    0.007, 0.006,
                    _mat("botao_controle", Color(0.55, 0.58, 0.62),
                        0.5), "BotaoControle")
            _cilindro(no, Vector3(0.0, 0.030, -0.068), 0.008, 0.006,
                _mat("botao_vermelho", Color(0.85, 0.20, 0.20), 0.5),
                "BotaoPower")
        "vaso_sala":
            _cilindro(no, Vector3(0.0, 0.05, 0.0), 0.042, 0.10,
                _mat("vaso", Color(0.88, 0.86, 0.82), 0.4), "Vaso")
            _esfera(no, Vector3(0.0, 0.15, 0.0), 0.055,
                _mat("folha_vaso", Color(0.30, 0.60, 0.35), 0.9),
                "Folhagem", Vector3(1.0, 1.25, 1.0))
            _esfera(no, Vector3(0.035, 0.20, 0.02), 0.024,
                _mat("flor_vaso", Color(0.92, 0.55, 0.65), 0.8),
                "Flor")

func ids_objetos() -> Array:
    return _objetos.keys()

func prompt_objeto(id: String) -> String:
    if id == "vassoura":
        if _sujeiras.is_empty():
            return "E — pegar a vassoura"
        return "E — pegar a vassoura (%s)" \
            % sujeira_resumo()
    if id == "controle_sala":
        return "E — pegar controle remoto (liga/desliga a TV)"
    return "E — pegar %s" % _objetos[id]["rotulo"]

func rotulo_objeto(id: String) -> String:
    if id == "vassoura":
        return "vassoura"
    return String(_objetos[id]["rotulo"]) \
        if _objetos.has(id) else id

## No do objeto (props_mao posiciona a vassoura na mao).
func objeto_no(id: String) -> Node3D:
    if id == "vassoura":
        return _vassoura.get("no")
    return _objetos[id]["no"] if _objetos.has(id) else null

## Correcao B3: objeto da sala pousado sobre esta peca
## (rotulo), ou "". Devolver/mover a peca com objeto em
## cima faria o objeto sumir junto (controle com a mesa).
func objeto_sobre_peca(peca_id: String) -> String:
    for id in _objetos:
        if id != _carregando \
                and _objetos[id]["superficie"] == peca_id:
            return String(_objetos[id]["rotulo"])
    return ""

func prompt_carregando() -> String:
    if _carregando == "":
        return ""
    if _carregando == "vassoura":
        if _varrendo_t >= 0.0:
            return "Varrendo a sujeira…"
        if not _mancha_perto(_jogador.global_position,
                1.15).is_empty():
            return "Carregando: vassoura · E varre a " \
                + "sujeira · F guarda no canto do corredor"
        if _sujeiras.is_empty():
            return "Carregando: vassoura · chão limpo · " \
                + "E encosta aqui · F guarda no corredor"
        return "Carregando: vassoura · %s" \
            % sujeira_resumo() \
            + " · E encosta aqui · F guarda no corredor"
    var onde := {"mesa_centro": "na mesa de centro",
        "rack_tv": "no rack", "mesa_jantar": "na mesa de jantar"}
    var devolver := "F devolve" \
        if _main._pecas["mesa_centro"]["colocada"] else \
        "mesa de centro fora da sala: F não devolve"
    return "Carregando: %s · %s · R/Q gira · E coloca · %s" % [
        _objetos[_carregando]["rotulo"],
        ("verde = cabe " + onde.get(_fantasma_superficie, ""))
            if _fantasma_valido else "vermelho = não cabe",
        devolver]

func carregando() -> String:
    return _carregando

func superficie_objeto(id: String) -> String:
    return _objetos[id]["superficie"]

func pegar(id: String) -> bool:
    if id == "vassoura":
        if _carregando != "" or _vassoura.is_empty():
            return false
        if _main.has_method("_item_na_mao") \
                and _main._item_na_mao() != "":
            return false  # maos ocupadas (B1, igual objetos)
        var no_v: Node3D = _vassoura["no"]
        var global_v := no_v.global_transform
        if no_v.get_parent() != self:
            no_v.get_parent().remove_child(no_v)
            add_child(no_v)
            no_v.global_transform = global_v
        _carregando = "vassoura"
        (_vassoura["forma"] as CollisionShape3D) \
            .disabled = true
        Audio.efeito("selecionar_moveis", -3.0, true)
        objeto_pego.emit(id)
        atualizar_fantasma()
        return true
    if _carregando != "" or not _objetos.has(id):
        return false
    if _main.has_method("_item_na_mao") \
            and _main._item_na_mao() != "":
        return false  # maos ocupadas com outra coisa (B1)
    var o: Dictionary = _objetos[id]
    var no: Node3D = o["no"]
    var global := no.global_transform
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
        no.global_transform = global
    _carregando = id
    _yaw_objeto = no.rotation.y
    (o["forma"] as CollisionShape3D).disabled = true
    Audio.efeito("selecionar_moveis", -3.0, true)
    objeto_pego.emit(id)
    atualizar_fantasma()
    return true

func girar(delta_yaw: float) -> void:
    _yaw_objeto += delta_yaw

## Superficies: [id, centro mundo, direita, frente, meia-larg,
## meia-prof] acompanhando a peca (mesa de centro/rack/jantar).
func _superficies() -> Array:
    var lista: Array = []
    var dados := {
        "mesa_centro": [0.462, 0.24, 0.62, Vector3.ZERO],
        "rack_tv": [0.613, 0.18, 0.82, Vector3(-0.02, 0.0, 0.0)],
        "mesa_jantar": [0.79, 0.62, 0.32, Vector3.ZERO],
    }
    for id in dados:
        if not _main._pecas.has(id) \
                or not _main._pecas[id]["colocada"]:
            continue
        var peca: Node3D = _main._pecas[id]["no"]
        var centro: Vector3 = peca.global_transform \
            * (dados[id][3] as Vector3)
        centro.y = peca.global_position.y + float(dados[id][0])
        lista.append([id, centro,
            peca.global_transform.basis.x.normalized(),
            peca.global_transform.basis.z.normalized(),
            float(dados[id][1]), float(dados[id][2])])
    return lista

## K14 (props_mao.gd): carregando o controle, ele esta na mao
## esquerda dela; este no vira so a previa translucida de
## posicionamento sobre superficie (verde/vermelho como
## antes) e some mirando a TV/no ar -- sem dois controles
## solidos. Outros objetos seguem o fantasma de sempre.
func _previa_controle(no: Node3D, mostrar: bool) -> void:
    no.visible = mostrar
    var pilha: Array = [no]
    while not pilha.is_empty():
        var filho: Node = pilha.pop_back()
        if filho is MeshInstance3D:
            (filho as MeshInstance3D).transparency = 0.55
        pilha.append_array(filho.get_children())

## Pousou/devolveu/soltou: objeto solido e visivel de novo.
func _objeto_solido(no: Node3D) -> void:
    no.visible = true
    var pilha: Array = [no]
    while not pilha.is_empty():
        var filho: Node = pilha.pop_back()
        if filho is MeshInstance3D:
            (filho as MeshInstance3D).transparency = 0.0
        pilha.append_array(filho.get_children())

func atualizar_fantasma() -> void:
    if _carregando == "":
        return
    if _carregando == "vassoura":
        # sem fantasma de mesa: a vassoura esta na mao (props)
        # e o E decide pelo chao mirado / mancha perto dela
        _overlay(_vassoura["no"], null)
        var origem_v := _camera.global_position
        var direcao_v := -_camera.global_transform.basis.z
        var ponto := _jogador.global_position \
            - _jogador.global_transform.basis.z * 0.85
        if direcao_v.y < -0.08:
            var t := -origem_v.y / direcao_v.y
            if t > 0.3 and t < 3.2:
                ponto = origem_v + direcao_v * t
        ponto.y = 0.0
        # encosta perto dela, dentro da casa (nunca na parede
        # nem do outro lado do comodo)
        var delta_p := ponto - _jogador.global_position
        delta_p.y = 0.0
        if delta_p.length() > 1.25:
            ponto = _jogador.global_position \
                + delta_p.normalized() * 1.25
            ponto.y = 0.0
        _fantasma_pos = ponto
        _fantasma_valido = ponto.x > 0.15 and ponto.x < 9.85 \
            and ponto.z > -5.85 and ponto.z < -0.15
        _fantasma_superficie = "chao"
        return
    var o: Dictionary = _objetos[_carregando]
    var no: Node3D = o["no"]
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
        var raio := float(o["raio"])
        if absf(lx) > float(sup[4]) + raio \
                or absf(lz) > float(sup[5]) + raio:
            continue
        if t < melhor_dist:
            melhor_dist = t
            melhor = {"superficie": sup[0], "sup": sup,
                "lx": lx, "lz": lz}
    if melhor.is_empty():
        no.global_position = origem + direcao * 1.5 \
            + Vector3(0.0, -0.25, 0.0)
        no.rotation.y = _yaw_objeto
        _fantasma_valido = false
        _fantasma_superficie = ""
        _overlay(no, _mat_ruim)
        if _carregando == "controle_sala":
            _previa_controle(no, false)  # K14: esta na mao dela
        return
    var sup: Array = melhor["sup"]
    var raio := float(o["raio"])
    var lx := clampf(float(melhor["lx"]),
        -float(sup[4]) + raio, float(sup[4]) - raio)
    var lz := clampf(float(melhor["lz"]),
        -float(sup[5]) + raio, float(sup[5]) - raio)
    var alvo: Vector3 = sup[1] + sup[2] * lx + sup[3] * lz
    alvo.y = float(sup[1].y)
    # K46: ima suave pro lugar natural do objeto na mesa
    # de centro (controle/livro voltam pro ponto deles sem
    # cacar o pixel); longe do ponto, pousa onde mirar.
    if sup[0] == "mesa_centro" and o.has("pos_mesa") \
            and _main._pecas.has("mesa_centro"):
        var mesa: Node3D = _main._pecas["mesa_centro"]["no"]
        var lugar: Vector3 = mesa.global_transform \
            * (o["pos_mesa"] as Vector3)
        lugar.y = alvo.y
        if alvo.distance_to(lugar) < 0.16:
            alvo = lugar
    no.global_position = alvo
    no.rotation.y = _yaw_objeto
    _fantasma_superficie = melhor["superficie"]
    _fantasma_valido = _sem_sobreposicao(alvo)
    _overlay(no, _mat_ok if _fantasma_valido else _mat_ruim)
    if _carregando == "controle_sala":
        _previa_controle(no, true)  # K14: previa sobre a mesa

func _sem_sobreposicao(alvo: Vector3) -> bool:
    var raio := float(_objetos[_carregando]["raio"])
    for id in _objetos:
        if id == _carregando:
            continue
        var outro: Dictionary = _objetos[id]
        var pos: Vector3 = (outro["no"] as Node3D).global_position
        if absf(pos.y - alvo.y) > 0.14:
            continue
        var d := Vector2(pos.x - alvo.x, pos.z - alvo.z).length()
        if d < (raio + float(outro["raio"])) * 0.72:
            return false
    return true

func colocar() -> bool:
    if _carregando == "vassoura":
        # E com a vassoura: mancha perto = varre (continua na
        # mao); longe = encosta no chao mirado
        if _varrendo_t >= 0.0:
            return true  # ja varrendo, E nao interrompe
        var mancha := _mancha_perto(
            _jogador.global_position, 1.15)
        if not mancha.is_empty():
            _varrendo_mancha = mancha
            _varrendo_t = 0.0
            return true
        if not _fantasma_valido:
            return false
        var no_v: Node3D = _vassoura["no"]
        _overlay(no_v, null)
        (_vassoura["forma"] as CollisionShape3D) \
            .disabled = false
        if no_v.get_parent() != self:
            no_v.get_parent().remove_child(no_v)
            add_child(no_v)
        var frente := -_jogador.global_transform.basis.z
        frente.y = 0.0
        no_v.global_transform = Transform3D(
            _base_encostada(frente.normalized()
                if frente.length() > 0.01
                else Vector3(0, 0, -1)),
            _fantasma_pos)
        _vassoura["superficie"] = "chao"
        _carregando = ""
        Audio.efeito("confirme", -5.0, true)
        objeto_colocado.emit("vassoura", "chao")
        return true
    if _carregando == "" or not _fantasma_valido:
        return false
    var id := _carregando
    var o: Dictionary = _objetos[id]
    var no: Node3D = o["no"]
    _overlay(no, null)
    (o["forma"] as CollisionShape3D).disabled = false
    o["superficie"] = _fantasma_superficie
    _objeto_solido(no)  # K14: previa do controle volta solida
    if _main._pecas.has(_fantasma_superficie):
        var peca: Node3D = _main._pecas[_fantasma_superficie]["no"]
        var global := no.global_transform
        remove_child(no)
        peca.add_child(no)
        no.global_transform = global
    _carregando = ""
    Audio.efeito("confirme", -5.0, true)
    objeto_colocado.emit(id, o["superficie"])
    return true

## F com objeto na mao: volta p/ o lugar inicial da mesa de
## centro. Correcao B3: sem a mesa colocada, recusa e o
## objeto fica na mao (antes ele sumia dentro da mesa
## devolvida, inmiravel).
func devolver() -> bool:
    if _carregando == "":
        return false
    if _carregando == "vassoura":
        # F guarda a vassoura no canto dela (nao depende da
        # mesa de centro colocada, diferente dos objetos)
        _cancelar_varrer()
        var no_v: Node3D = _vassoura["no"]
        _overlay(no_v, null)
        (_vassoura["forma"] as CollisionShape3D) \
            .disabled = false
        if no_v.get_parent() != self:
            no_v.get_parent().remove_child(no_v)
            add_child(no_v)
        no_v.global_transform = _transform_canto_vassoura()
        _vassoura["superficie"] = "canto_corredor"
        _carregando = ""
        Audio.efeito("selecionar_moveis", -3.0, true)
        return true
    if not _main._pecas["mesa_centro"]["colocada"]:
        return false
    var id := _carregando
    var o: Dictionary = _objetos[id]
    var no: Node3D = o["no"]
    _overlay(no, null)
    (o["forma"] as CollisionShape3D).disabled = false
    var mesa: Node3D = _main._pecas["mesa_centro"]["no"]
    if no.get_parent() != mesa:
        no.get_parent().remove_child(no)
        mesa.add_child(no)
    no.position = o["pos_mesa"]
    no.rotation = Vector3.ZERO
    _objeto_solido(no)  # K14: previa do controle volta solida
    o["superficie"] = "mesa_centro"
    _carregando = ""
    Audio.efeito("selecionar_moveis", -3.0, true)
    return true

func colocar_em(id: String, superficie: String,
        posicao: Vector3) -> bool:
    if not _objetos.has(id):
        return false
    if _carregando != id and not pegar(id):
        return false
    (_objetos[id]["no"] as Node3D).global_position = posicao
    _fantasma_superficie = superficie
    _fantasma_valido = true
    return colocar()

## Cena de foto por comodo: abre/liga o que fotografa bem.
func preparar_foto(comodo: String) -> void:
    var ids: Array = []
    match comodo:
        "banheiro":
            ids = ["banheiro_espelho", "banheiro_gaveta",
                "banheiro_tampa_vaso", "banheiro_torneira",
                "banheiro_porta_box", "banheiro_chuveiro"]
        "quarto":
            ids = ["guarda_roupa_porta_norte",
                "guarda_roupa_porta_sul"]
        "escritorio":
            ids = ["escritorio_pc", "escritorio_luminaria"]
        "sala":
            ids = ["sala_tv"]
    for id in ids:
        if _interativos.has(id) and not esta_ligado(id):
            alternar(id, true)

## Medidas p/ teste: interativos, objetos e triangulos visiveis
## do componente (TV/PC/luminaria contam aqui, nao na peca).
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
    # TV/PC/luminaria moram nas pecas: soma a parte deles tambem
    for id in ["sala_tv", "escritorio_pc", "escritorio_luminaria"]:
        if _interativos.has(id):
            var raiz: Node = _interativos[id]["pivo"]
            var sub: Array = [raiz]
            while not sub.is_empty():
                var no2: Node = sub.pop_back()
                if no2 is MeshInstance3D \
                        and (no2 as MeshInstance3D).mesh:
                    var mi2 := no2 as MeshInstance3D
                    for s in mi2.mesh.get_surface_count():
                        var arr2 := mi2.mesh.surface_get_arrays(s)
                        var idx2: PackedInt32Array = \
                            arr2[Mesh.ARRAY_INDEX]
                        var verts2: PackedVector3Array = \
                            arr2[Mesh.ARRAY_VERTEX]
                        tris += (idx2.size() if idx2.size() > 0
                            else verts2.size()) / 3
                sub.append_array(no2.get_children())
    return {"interativos": _interativos.size(),
        "objetos": _objetos.size(), "triangulos": tris}

# ---------- vassoura + sujeira do chao ----------
## Canto da vassoura (K8, 2026-12-28, pedido do Lukas):
## final norte do corredor, canto NE encostada na parede
## norte (planta x 5,24 / y 5,70; mundo z -5,70), perto do
## quarto da mae. Antes era a parede leste da cozinha, na
## face sul da geladeira (x 4,30 / z -3,80) -- ele viu ela
## "dentro da geladeira" numa build e pediu o fim do
## corredor. Historico K2 preservado: antes disso ela ja
## selou o funil sala->corredor (era 4,18/-3,40 com cilindro
## de colisao r=0,15, junto da planta_1 e da geladeira:
## ninguem passava, capsula da mae 0,22, com ou sem colo;
## sonda 2026-12-28) e o K2 a encostou na divisoria com
## cilindro fino (r=0,05, mantido).
## Planta real: faces internas do corredor x 4,58-5,42
## (0,84 m livres), parede norte face y 5,92, vao da porta
## do quarto y 3,9-4,7 na parede leste (dobradica norte,
## folha abre p/ dentro do quarto, giro fora do corredor).
## A base em y 5,70 fica ~0,97 m ao norte do batente norte
## da porta, no beco final sem movel: a rota corredor->
## quarto e a largura util ate a porta ficam intactas
## (0,84 m >= 0,7 p/ mae+colo; nada estrangula o corredor
## nem o arco da porta). Cabeca 0,30 no eixo X (5,09-5,40,
## sem clipar a face leste 5,42) de frente p/ sul, p/ quem
## vem pelo corredor; topo inclinado p/ norte encosta na
## parede norte (topo y~5,89, face 5,92). Origem do no =
## centro da cabeca no chao, +Y = cabo (1,34 m).
const VASSOURA_CANTO := Vector3(5.24, 0.0, -5.70)
## K5 completo: sujeira = relogio da divida. Acumula da
## rotina (filho/gato onde estao, cozinhar/comer, chuva na
## entrada) num tick lento da vida da casa; fonte repetida
## perto ENGROSSA a mancha (nivel 1..3: maior, mais escura,
## pesa mais, varrer tira 1 nivel por vez) em vez de
## empilhar manchas. Teto por comodo + total: sem spam.
const SUJEIRA_MAX := 12
const SUJEIRA_MAX_POR_COMODO := {
    "sala": 3, "cozinha": 3, "corredor": 2, "banheiro": 2,
    "quarto_principal": 2, "quarto_2": 2,
}
const SUJEIRA_COOLDOWN := 45.0  # por fonte, s reais
const SUJEIRA_TICK_S := 90.0  # 1 fonte por tick, dia=45min
const SUJEIRA_NIVEL_MAX := 3
const VARRER_DUR := 1.1
## Decalque do Agente B integrado pelo supervisor: atlas
## 2x2 (A comida, B gato, C chuva, D respingo leve) num
## quad alpha compartilhado; variante por fonte via
## instance custom data + shader (1 draw call por comodo).
const SUJEIRA_TEXTURA_CAMINHO := "res://assets/sujeira_atlas.png"
const SUJEIRA_VARIANTES := {
    "fogao": Vector2(0.008, 0.008),
    "mesa": Vector2(0.008, 0.008),
    "filho": Vector2(0.008, 0.008),
    "gato": Vector2(0.508, 0.008),
    "chuva": Vector2(0.008, 0.508),
}
const SUJEIRA_VARIANTE_LEVE := Vector2(0.508, 0.508)
## Bits de layer por comodo (leveza_estrutural.BITS).
const SUJEIRA_BITS := {
    "sala": 4, "cozinha": 8, "corredor": 16, "banheiro": 32,
    "quarto_principal": 64, "quarto_2": 128,
}
const SUJEIRA_ROTULOS := {
    "sala": "sala", "cozinha": "cozinha",
    "corredor": "corredor", "banheiro": "banheiro",
    "quarto_principal": "quarto", "quarto_2": "quarto 2",
}
## Tint leve por fonte sobre o decalque (a textura ja tem
## o marrom): comida quente, gato neutro, chuva fria.
## Alpha (intensidade) vem do nivel.
const SUJEIRA_CORES := {
    "fogao": Color(1.0, 0.92, 0.82),
    "mesa": Color(1.05, 0.97, 0.85),
    "filho": Color(1.05, 1.0, 0.88),
    "gato": Color(0.95, 0.92, 0.90),
    "chuva": Color(0.82, 0.90, 1.05),
}
## Pontos fixos da rotina: [pos, comodo]
const SUJEIRA_PONTOS := {
    "fogao": [Vector3(1.05, 0.0, -4.92), "cozinha"],
    "mesa": [Vector3(3.08, 0.0, -4.30), "cozinha"],
    "gato": [Vector3(4.58, 0.0, -0.98), "corredor"],
    "chuva": [Vector3(0.75, 0.0, -1.15), "sala"],
}

## Encostada na parede norte do corredor (K8): topo
## inclinado p/ norte (-Z mundo = +y da planta, mesma
## inclinacao de antes, so girada da parede leste da
## cozinha p/ a norte), largura da cabeca no X mundo de
## frente p/ sul (quem vem pelo corredor le a cabeca
## inteira, nao de perfil).
func _transform_canto_vassoura() -> Transform3D:
    var eixo_y := Vector3(0.0, 1.0, -0.14).normalized()
    var eixo_x := Vector3(1.0, 0.0, 0.0)
    var eixo_z := eixo_x.cross(eixo_y).normalized()
    eixo_x = eixo_y.cross(eixo_z).normalized()
    return Transform3D(Basis(eixo_x, eixo_y, eixo_z),
        VASSOURA_CANTO)


## Base da vassoura encostada: topo inclinado p/ tras dela
## (-frente), cabeca larga de frente p/ ela.
func _base_encostada(frente: Vector3) -> Basis:
    var eixo_y := (Vector3.UP - frente * 0.18).normalized()
    var eixo_x := Vector3(-frente.z, 0.0, frente.x)
    var eixo_z := eixo_x.cross(eixo_y).normalized()
    eixo_x = eixo_y.cross(eixo_z).normalized()
    return Basis(eixo_x, eixo_y, eixo_z)


func _criar_vassoura_sujeira() -> void:
    var no := Node3D.new()
    no.name = "Vassoura"
    add_child(no)
    no.global_transform = _transform_canto_vassoura()
    # cabo de madeira clara, bloco roxo pastel, faixa rosa e
    # cerdas palha: 7 pecas, ~124 tris, estilo da casa
    _cilindro(no, Vector3(0.0, 0.73, 0.0), 0.016, 1.22,
        _mat("vassoura_cabo", Color(0.72, 0.50, 0.30), 0.7),
        "CaboVassoura")
    _caixa(no, Vector3(0.0, 1.36, 0.0),
        Vector3(0.045, 0.045, 0.045),
        _mat("vassoura_roxo", Color(0.55, 0.42, 0.78), 0.6),
        "TopoVassoura")
    _caixa(no, Vector3(0.0, 0.115, 0.0),
        Vector3(0.30, 0.055, 0.06),
        _mat("vassoura_roxo", Color(0.55, 0.42, 0.78), 0.6),
        "BlocoVassoura")
    _caixa(no, Vector3(0.0, 0.082, 0.0),
        Vector3(0.31, 0.02, 0.065),
        _mat("vassoura_rosa", Color(0.92, 0.62, 0.72), 0.6),
        "FaixaVassoura")
    for i in 3:
        _caixa(no, Vector3(-0.10 + i * 0.10, 0.038, 0.0),
            Vector3(0.09, 0.076, 0.05),
            _mat("vassoura_cerda", Color(0.92, 0.78, 0.42),
                0.9), "CerdaVassoura")
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 4  # camada 3: interativo (mira)
    corpo.collision_mask = 0
    corpo.name = "CorpoVassoura"
    corpo.set_meta("objeto_id", "vassoura")
    no.add_child(corpo)
    var forma := CollisionShape3D.new()
    var cilindro := CylinderShape3D.new()
    # fino como o cabo (era 0,15: selava a passagem, acima);
    # a mira no centro da vassoura continua pegando
    cilindro.radius = 0.05
    cilindro.height = 1.25
    forma.shape = cilindro
    forma.position = Vector3(0.0, 0.62, 0.0)
    corpo.add_child(forma)
    # layers sempre (bit 1 da leveza): a vassoura anda entre
    # comodos na mao e nao pode sumir na mascara da camera;
    # sombra desligada igual miudeza na regra G1
    for filho in no.get_children():
        if filho is MeshInstance3D:
            var mi := filho as MeshInstance3D
            mi.layers = 1
            mi.cast_shadow = GeometryInstance3D \
                .SHADOW_CASTING_SETTING_OFF
    _vassoura = {"no": no, "forma": forma,
        "rotulo": "vassoura", "superficie": "canto_corredor"}
    # 1 mancha inicial em frente ao fogao: a casa nao nasce
    # impecavel e a vassoura tem uso visivel no 1o dia
    _criar_mancha("fogao")


## Comodo real da posicao (planta da leveza_estrutural).
func _comodo_da_posicao(pos: Vector3) -> String:
    var x := pos.x
    var y := -pos.z
    if x < 0.0 or x > 10.0 or y < 0.0 or y > 6.0:
        return "exterior"
    if x < 4.5:
        return "cozinha" if y > 3.6 else "sala"
    if x < 5.5:
        return "corredor"
    if y < 3.2:
        return "banheiro" if x < 7.5 else "quarto_2"
    return "quarto_principal"


## Malha unica compartilhada: quad alpha 0,80x0,80 (2 tris)
## com o decalque do Agente B (conteudo util ~0,48-0,55 m,
## mesma leitura do disco antigo), instanciada por
## MultiMesh (1 draw call por comodo). Variante do atlas
## vai no instance custom data; tint/alpha no instance
## color. Shader iluminado: escurece junto com o piso.
func _malha_sujeira() -> ArrayMesh:
    if _sujeira_malha:
        return _sujeira_malha
    var h := 0.40
    var verts := PackedVector3Array([
        Vector3(-h, 0.0, -h), Vector3(h, 0.0, -h),
        Vector3(h, 0.0, h), Vector3(-h, 0.0, h)])
    var normais := PackedVector3Array([
        Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
    var uvs := PackedVector2Array([
        Vector2(0, 0), Vector2(1, 0),
        Vector2(1, 1), Vector2(0, 1)])
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = normais
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(
        [0, 2, 1, 0, 3, 2])
    _sujeira_malha = ArrayMesh.new()
    _sujeira_malha.add_surface_from_arrays(
        Mesh.PRIMITIVE_TRIANGLES, arrays)
    if SUJEIRA_TEXTURA_CAMINHO != "" and ResourceLoader \
            .exists(SUJEIRA_TEXTURA_CAMINHO):
        var shader := Shader.new()
        shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never,
    cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
varying vec4 tint;
varying vec2 uv_off;
void vertex() {
    tint = COLOR;
    uv_off = INSTANCE_CUSTOM.xy;
}
void fragment() {
    vec4 t = texture(atlas, UV * 0.484 + uv_off);
    ALBEDO = t.rgb * tint.rgb;
    ALPHA = t.a * tint.a;
    ROUGHNESS = 1.0;
}
"""
        var sm := ShaderMaterial.new()
        sm.shader = shader
        sm.set_shader_parameter("atlas",
            load(SUJEIRA_TEXTURA_CAMINHO))
        sm.render_priority = 1
        _sujeira_mat = sm
    else:
        var bm := StandardMaterial3D.new()
        bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        bm.vertex_color_use_as_albedo = true
        bm.roughness = 1.0
        _sujeira_mat = bm
    return _sujeira_malha


## Reconstroi as instancias (<=12, barato; so quando muda).
## encolhe_varrendo < 1 anima a mancha sendo varrida.
func _reconstruir_sujeira(encolhe_varrendo := 1.0) -> void:
    for comodo in SUJEIRA_BITS:
        var mmi: MultiMeshInstance3D = _sujeira_mm.get(comodo)
        if mmi == null:
            mmi = MultiMeshInstance3D.new()
            mmi.name = "SujeiraMM_" + comodo
            mmi.layers = int(SUJEIRA_BITS[comodo])
            mmi.cast_shadow = GeometryInstance3D \
                .SHADOW_CASTING_SETTING_OFF
            # instancias espalhadas no comodo: sem culling
            # pela AABB da malha unitaria
            mmi.custom_aabb = AABB(
                Vector3(-1.0, -1.0, -7.0),
                Vector3(12.0, 2.0, 8.0))
            var mm := MultiMesh.new()
            mm.transform_format = \
                MultiMesh.TRANSFORM_3D
            mm.use_colors = true
            mm.use_custom_data = true
            mm.mesh = _malha_sujeira()
            mmi.multimesh = mm
            mmi.material_override = _sujeira_mat
            add_child(mmi)
            _sujeira_mm[comodo] = mmi
        var do_comodo: Array = []
        for mancha in _sujeiras:
            if mancha["comodo"] == comodo:
                do_comodo.append(mancha)
        mmi.visible = not do_comodo.is_empty()
        mmi.multimesh.instance_count = do_comodo.size()
        for i in do_comodo.size():
            var mancha: Dictionary = do_comodo[i]
            var nivel := int(mancha["nivel"])
            var escala: float = mancha["escala"] \
                * (0.85 + 0.25 * float(nivel))
            if is_same(mancha, _varrendo_mancha):
                escala *= encolhe_varrendo
            var base := Basis(Vector3.UP,
                float(mancha["yaw"])).scaled(
                Vector3(escala, 1.0, escala))
            # 4,5 cm: disco baixo some no piso fundido
            mmi.multimesh.set_instance_transform(i,
                Transform3D(base, (mancha["pos"]
                    as Vector3) + Vector3(0.0, 0.045, 0.0)))
            var fonte := String(mancha["fonte"])
            var cor: Color = SUJEIRA_CORES.get(fonte,
                Color(1.0, 0.95, 0.88))
            cor.a = 0.55 + 0.15 * float(nivel)
            mmi.multimesh.set_instance_color(i, cor)
            var variante: Vector2 = SUJEIRA_VARIANTES.get(
                fonte, Vector2(0.008, 0.008))
            if nivel == 1 and fonte == "filho":
                variante = SUJEIRA_VARIANTE_LEVE
            mmi.multimesh.set_instance_custom_data(i,
                Color(variante.x, variante.y, 0.0, 0.0))


## Suja onde a vida acontece: posicao real (filho/gato) ou
## ponto fixo. Perto de mancha existente ela engrossa
## (nivel+1) em vez de empilhar; tetos por comodo/total.
func _sujar_em(pos: Vector3, fonte: String) -> bool:
    var comodo := _comodo_da_posicao(pos)
    if comodo == "exterior":
        return false
    for mancha in _sujeiras:
        var outra: Vector3 = mancha["pos"]
        if Vector2(pos.x - outra.x, pos.z - outra.z) \
                .length() < 0.75:
            if int(mancha["nivel"]) >= SUJEIRA_NIVEL_MAX:
                return false
            mancha["nivel"] = int(mancha["nivel"]) + 1
            _reconstruir_sujeira()
            return true
    if _sujeiras.size() >= SUJEIRA_MAX:
        return false
    if int(sujeira_por_comodo().get(comodo, 0)) \
            >= int(SUJEIRA_MAX_POR_COMODO.get(comodo, 2)):
        return false
    _sujeiras.append({"pos": Vector3(pos.x, 0.0, pos.z),
        "comodo": comodo, "fonte": fonte, "nivel": 1,
        "escala": randf_range(0.85, 1.20),
        "yaw": randf_range(0.0, TAU)})
    _reconstruir_sujeira()
    return true


func _criar_mancha(fonte: String) -> bool:
    if not SUJEIRA_PONTOS.has(fonte):
        return false
    var pos: Vector3 = SUJEIRA_PONTOS[fonte][0]
    pos += Vector3(randf_range(-0.14, 0.14), 0.0,
        randf_range(-0.12, 0.12))
    return _sujar_em(pos, fonte)


## Fonte com cooldown (sem spam): pos real ou ponto fixo.
func _surgir_sujeira(fonte: String,
        pos := Vector3(999.0, 0.0, 999.0)) -> bool:
    if float(_sujeira_cooldown.get(fonte, 0.0)) > 0.0:
        return false
    var ok := _sujar_em(pos, fonte) if pos.x < 100.0 \
        else _criar_mancha(fonte)
    if ok:
        _sujeira_cooldown[fonte] = SUJEIRA_COOLDOWN
    return ok


## Teste/screenshot: forca ignorando cooldown (tetos e
## engrossar continuam valendo).
func forcar_sujeira(fonte: String) -> bool:
    return _criar_mancha(fonte)


func forcar_sujeira_em(pos: Vector3, fonte: String) -> bool:
    return _sujar_em(pos, fonte)


## Limpa todas (teste/fechamento): sem nos por mancha.
func limpar_sujeiras() -> void:
    _cancelar_varrer()
    _sujeiras.clear()
    _reconstruir_sujeira()


func sujeiras_ativas() -> int:
    return _sujeiras.size()


func sujeiras_varridas() -> int:
    return _sujeiras_varridas


## Peso p/ organizacao() da logica_dia somar: nivel 1=4
## (como antes), 2=6, 3=8. Teto teorico 12x8=96, tetos
## por comodo seguram o real bem abaixo.
func peso_organizacao() -> float:
    var peso := 0.0
    for mancha in _sujeiras:
        peso += 2.0 + 2.0 * float(mancha["nivel"])
    return peso


func sujeira_por_comodo() -> Dictionary:
    var conta := {}
    for mancha in _sujeiras:
        var comodo: String = mancha["comodo"]
        conta[comodo] = int(conta.get(comodo, 0)) + 1
    return conta


## Leitura sem HUD nova: "3 mancha(s): cozinha 2 · sala 1"
## (+ "1 forte" se alguma nivel>=2). Prompt da vassoura.
func sujeira_resumo() -> String:
    if _sujeiras.is_empty():
        return "chão limpo"
    var conta := sujeira_por_comodo()
    var partes: Array = []
    for comodo in SUJEIRA_BITS:
        if conta.has(comodo):
            partes.append("%s %d" % [
                SUJEIRA_ROTULOS[comodo], conta[comodo]])
    var fortes := 0
    for mancha in _sujeiras:
        if int(mancha["nivel"]) >= 2:
            fortes += 1
    var texto := "%d mancha(s) no chão: %s" % [
        _sujeiras.size(), " · ".join(partes)]
    if fortes > 0:
        texto += " (%d forte(s), varrer 2x)" % fortes
    return texto


## Medicao leveza K5: draw calls = MultiMesh visiveis
## (<=1/comodo), nao 2/mancha como no disco antigo.
func sujeira_medidas() -> Dictionary:
    var draws := 0
    for comodo in _sujeira_mm:
        var mmi: MultiMeshInstance3D = _sujeira_mm[comodo]
        if mmi.visible and mmi.multimesh.instance_count > 0:
            draws += 1
    return {"manchas": _sujeiras.size(),
        "draw_calls": draws,
        "triangulos": _sujeiras.size() * 2,  # quad decalque
        "peso": peso_organizacao()}


## Progresso da varrida (0..1) ou -1 parada; props_mao le
## p/ pose varrer + cabeca no chao.
func varrendo() -> float:
    return clampf(_varrendo_t / VARRER_DUR, 0.0, 1.0) \
        if _varrendo_t >= 0.0 else -1.0


func _mancha_perto(pos: Vector3, raio: float) -> Dictionary:
    var melhor := {}
    var melhor_dist := raio
    for mancha in _sujeiras:
        var alvo: Vector3 = mancha["pos"]
        var d := Vector2(pos.x - alvo.x, pos.z - alvo.z) \
            .length()
        if d < melhor_dist:
            melhor_dist = d
            melhor = mancha
    return melhor


func _cancelar_varrer() -> void:
    if _varrendo_t >= 0.0:
        _varrendo_t = -1.0
        _varrendo_mancha = {}
        _reconstruir_sujeira()


## Varrida completa: tira 1 nivel (some no 0) e avisa a
## divida que baixou -- leitura no aviso/prompt, sem HUD.
func _concluir_varrer() -> void:
    var mancha := _varrendo_mancha
    _varrendo_t = -1.0
    _varrendo_mancha = {}
    if mancha.is_empty() or mancha not in _sujeiras:
        _reconstruir_sujeira()
        return
    var comodo: String = mancha["comodo"]
    mancha["nivel"] = int(mancha["nivel"]) - 1
    var sumiu := int(mancha["nivel"]) <= 0
    if sumiu:
        _sujeiras.erase(mancha)
        _sujeiras_varridas += 1
    _reconstruir_sujeira()
    Audio.efeito("confirme", -6.0, true)
    if _main and _main.has_method("_avisar"):
        var resto := "chão limpo" if _sujeiras.is_empty() \
            else sujeira_resumo()
        _main._avisar("Varreu a sujeira (%s)%s — %s" % [
            SUJEIRA_ROTULOS.get(comodo, comodo),
            "" if sumiu else ", ainda resta um pouco",
            resto])


## Tick da vida da casa: 1 fonte por vez, onde filho/gato
## vivem; chuva suja a entrada (alem da divida T molhado
## do K30). So com o dia rodando; cooldowns anti-spam.
func _tick_sujeira() -> void:
    _sujeira_tick_seq += 1
    var logica = _main.get("_logica") if _main else null
    var onda2 = logica.get("_onda2") if logica else null
    if onda2 and onda2.has_method("chuva_ativa") \
            and onda2.chuva_ativa() \
            and _sujeira_tick_seq % 2 == 0:
        if _surgir_sujeira("chuva"):
            return
    var fontes := ["filho", "gato", "cozinha"]
    for tentativa in fontes.size():
        var fonte: String = fontes[
            (_sujeira_tick_seq + tentativa) % fontes.size()]
        if fonte == "filho":
            var filho = _main.get("_filho") if _main else null
            if filho and not (filho.has_method(
                    "esta_dormindo")
                    and filho.esta_dormindo()):
                if _surgir_sujeira("filho",
                        filho.global_position):
                    return
        elif fonte == "gato":
            var gato = _main.get("_gato") if _main else null
            if gato and not (gato.has_method(
                    "esta_dormindo")
                    and gato.esta_dormindo()):
                if _surgir_sujeira("gato",
                        gato.global_position):
                    return
        elif _surgir_sujeira(
                "fogao" if _sujeira_tick_seq % 2 == 0
                else "mesa"):
            return


func _process_vassoura(delta: float) -> void:
    for fonte in _sujeira_cooldown:
        _sujeira_cooldown[fonte] = maxf(0.0,
            float(_sujeira_cooldown[fonte]) - delta)
    if not _rotina_ligada:
        # rotina/filho nascem depois da casa no _ready do
        # main: conecta quando existirem (sinais, sem
        # editar la). Filho suja onde esta; gato onde come.
        var rotina = _main.get("_rotina") if _main else null
        var filho = _main.get("_filho") if _main else null
        if rotina:
            _rotina_ligada = true
            if rotina.has_signal("comeu"):
                rotina.comeu.connect(
                    func(quem: String) -> void:
                        if quem == "filho" and filho:
                            _surgir_sujeira("filho",
                                filho.global_position)
                        else:
                            _surgir_sujeira("mesa"))
            if rotina.has_signal("serviu"):
                rotina.serviu.connect(
                    func(_prato: String, _estado: String) \
                            -> void:
                        _surgir_sujeira("fogao"))
            if rotina.has_signal("gato_comeu"):
                rotina.gato_comeu.connect(
                    func() -> void:
                        var gato = _main.get("_gato")
                        if gato:
                            _surgir_sujeira("gato",
                                gato.global_position)
                        else:
                            _surgir_sujeira("gato"))
            if rotina.has_signal("suco_bebido"):
                rotina.suco_bebido.connect(
                    func(_quem: String) -> void:
                        _surgir_sujeira("mesa"))
            if filho and filho.has_signal("baguncou"):
                filho.baguncou.connect(
                    func(_motivo: String) -> void:
                        _surgir_sujeira("filho",
                            filho.global_position))
    # relogio da divida: tick so com o dia rodando
    var logica = _main.get("_logica") if _main else null
    if logica and logica.ativo and logica.estado == "dia":
        _sujeira_tick_t -= delta
        if _sujeira_tick_t <= 0.0:
            _sujeira_tick_t = SUJEIRA_TICK_S
            _tick_sujeira()
    if _varrendo_t < 0.0:
        return
    if _carregando != "vassoura":
        _cancelar_varrer()
        return
    _varrendo_t += delta
    var progresso := clampf(_varrendo_t / VARRER_DUR, 0.0, 1.0)
    var encolhe := 1.0 - 0.88 \
        * smoothstep(0.30, 1.0, progresso)
    _reconstruir_sujeira(encolhe)
    if progresso >= 1.0:
        _concluir_varrer()


## Check K5 da suite canonica: acumular onde filho/gato
## vivem + engrossar, teto por comodo, varrer baixa peso,
## save/load + migracao de save antigo, draw calls
## agrupados. Restaura o estado no fim.
func testar_k5() -> bool:
    var salvo := estado_save()
    var ok := true
    _cancelar_varrer()
    _sujeiras.clear()
    _sujeira_cooldown.clear()
    _reconstruir_sujeira()
    # acumula onde vive: filho na sala, gato no corredor
    ok = ok and forcar_sujeira_em(
        Vector3(2.25, 0.0, -1.80), "filho")
    ok = ok and forcar_sujeira_em(
        Vector3(5.00, 0.0, -1.60), "gato")
    ok = ok and sujeira_por_comodo().get("sala", 0) == 1 \
        and sujeira_por_comodo().get("corredor", 0) == 1
    # fonte repetida perto engrossa (nao empilha)
    ok = ok and forcar_sujeira_em(
        Vector3(2.35, 0.0, -1.75), "filho")
    ok = ok and _sujeiras.size() == 2 \
        and int(_sujeiras[0]["nivel"]) == 2
    # exterior nao suja
    ok = ok and not forcar_sujeira_em(
        Vector3(-2.0, 0.0, -1.0), "filho")
    # teto por comodo: cozinha para em 3
    for pos in [Vector3(0.6, 0.0, -4.0),
            Vector3(1.8, 0.0, -4.0),
            Vector3(3.0, 0.0, -4.0),
            Vector3(4.0, 0.0, -4.0),
            Vector3(0.6, 0.0, -5.5)]:
        forcar_sujeira_em(pos, "fogao")
    ok = ok and int(sujeira_por_comodo()
        .get("cozinha", 0)) == 3
    # varrer: nivel 2 -> 1 (peso cai), depois some
    var peso_antes := peso_organizacao()
    _varrendo_mancha = _sujeiras[0]
    _varrendo_t = 0.0
    _concluir_varrer()
    ok = ok and int(_sujeiras[0]["nivel"]) == 1 \
        and peso_organizacao() < peso_antes
    var varridas_antes := _sujeiras_varridas
    _varrendo_mancha = _sujeiras[0]
    _varrendo_t = 0.0
    _concluir_varrer()
    ok = ok and _sujeiras_varridas == varridas_antes + 1 \
        and int(sujeira_por_comodo().get("sala", 0)) == 0
    # save/load: nivel/fonte/comodo persistem
    var estado := estado_save()
    var total := _sujeiras.size()
    var peso := peso_organizacao()
    _sujeiras.clear()
    _reconstruir_sujeira()
    aplicar_estado_save(estado)
    ok = ok and _sujeiras.size() == total \
        and is_equal_approx(peso_organizacao(), peso)
    # save antigo (so pos/comodo, sem nivel/fonte): migra
    aplicar_estado_save({"sujeiras": [
        {"pos": [1.05, 0.0, -4.92], "comodo": "cozinha"},
        {"pos": [4.58, 0.0, -0.98], "comodo": "corredor"}],
        "sujeiras_varridas": 7})
    ok = ok and _sujeiras.size() == 2 \
        and int(_sujeiras[0]["nivel"]) == 1 \
        and _sujeiras_varridas == 7
    # leveza: 2 comodos sujos = 2 draw calls (nao 4)
    var med := sujeira_medidas()
    ok = ok and int(med["draw_calls"]) == 2 \
        and int(med["triangulos"]) == 4
    print("TESTE_K5_MEDIDAS ", med, " resumo=",
        sujeira_resumo())
    aplicar_estado_save(salvo)
    _sujeira_cooldown.clear()
    _sujeira_tick_t = SUJEIRA_TICK_S
    return ok


# ---------- Fase E: estado p/ save da campanha ----------
## Interativos ligados/abertos (TV, PC, luminaria, chuveiro,
## torneira, portas/gavetas/espelho/tampa) e objetos da mesa
## de centro (superficie + posicao). Roupa vai pelo player;
## vaso/troca em andamento nao salvam (save recusa antes).
func estado_save() -> Dictionary:
    var interativos := {}
    for id in _interativos:
        if _interativos[id]["tipo"] == "roupa":
            continue
        interativos[id] = bool(_interativos[id]["ligado"])
    var objetos := {}
    for id in _objetos:
        var o: Dictionary = _objetos[id]
        var no: Node3D = o["no"]
        objetos[id] = {"superficie": String(o["superficie"]),
            "pos": [no.global_position.x, no.global_position.y,
                no.global_position.z],
            "yaw": no.global_rotation.y,
            "visivel": no.visible}
    # vassoura: na mao salva no canto (nunca flutuando na mao
    # ao carregar); manchas ativas salvam posicao/comodo
    var vassoura := {}
    if not _vassoura.is_empty():
        var no_v: Node3D = _vassoura["no"]
        var trans := _transform_canto_vassoura() \
            if _carregando == "vassoura" \
            else no_v.global_transform
        vassoura = {
            "superficie": "canto_corredor"
                if _carregando == "vassoura"
                else String(_vassoura["superficie"]),
            "pos": [trans.origin.x, trans.origin.y,
                trans.origin.z],
            "base_x": [trans.basis.x.x, trans.basis.x.y,
                trans.basis.x.z],
            "base_y": [trans.basis.y.x, trans.basis.y.y,
                trans.basis.y.z],
            "base_z": [trans.basis.z.x, trans.basis.z.y,
                trans.basis.z.z],
        }
    var sujeiras: Array = []
    for mancha in _sujeiras:
        var pos_m: Vector3 = mancha["pos"]
        sujeiras.append({"pos": [pos_m.x, pos_m.y, pos_m.z],
            "comodo": mancha["comodo"],
            "fonte": mancha["fonte"],
            "nivel": int(mancha["nivel"]),
            "escala": float(mancha["escala"]),
            "yaw": float(mancha["yaw"])})
    return {"interativos": interativos, "objetos": objetos,
        "vassoura": vassoura, "sujeiras": sujeiras,
        "sujeiras_varridas": _sujeiras_varridas}


func aplicar_estado_save(dados: Dictionary) -> void:
    cancelar_vaso()
    cancelar_troca_roupa()
    _fechar_menu_pc()
    _trabalhando = false
    if _pc_barras_trabalho:
        _pc_barras_trabalho.visible = false
    _carregando = ""
    _fantasma_valido = false
    for id in dados.get("interativos", {}):
        if _interativos.has(id) \
                and _interativos[id]["tipo"] != "roupa":
            _definir_ligado(id,
                bool(dados["interativos"][id]), true, true)
    for id in dados.get("objetos", {}):
        if not _objetos.has(id):
            continue
        var salvo: Dictionary = dados["objetos"][id]
        var o: Dictionary = _objetos[id]
        var no: Node3D = o["no"]
        var superficie := String(salvo.get("superficie",
            "mesa_centro"))
        var pai: Node = self
        if _main._pecas.has(superficie):
            pai = _main._pecas[superficie]["no"]
        if no.get_parent() != pai:
            no.get_parent().remove_child(no)
            pai.add_child(no)
        var pos: Array = salvo.get("pos", [0.0, 0.0, 0.0])
        no.global_position = Vector3(float(pos[0]),
            float(pos[1]), float(pos[2]))
        no.global_rotation = Vector3(0.0,
            float(salvo.get("yaw", 0.0)), 0.0)
        # K14: save feito com o controle na mao gravava a
        # previa escondida; carregado, ele esta pousado
        no.visible = bool(salvo.get("visivel", true)) \
            or id == "controle_sala"
        (o["forma"] as CollisionShape3D).disabled = false
        o["superficie"] = superficie
        _overlay(no, null)
        if id == "controle_sala":
            _objeto_solido(no)  # K14: sem previa translucida
    # vassoura + sujeira (save antigo sem as chaves: vassoura
    # volta pro canto e fica a mancha inicial, sem quebrar)
    _cancelar_varrer()
    if not _vassoura.is_empty():
        var salvo_v: Dictionary = dados.get("vassoura", {})
        var no_v: Node3D = _vassoura["no"]
        if no_v.get_parent() != self:
            no_v.get_parent().remove_child(no_v)
            add_child(no_v)
        # K8 migracao: save antigo com superficie
        # "canto_cozinha" (pos na cozinha/geladeira) carrega
        # a vassoura NO NOVO CANTO do corredor, ignorando a
        # pos/base salvas; sem pos idem, e sem superficie
        # tambem (o default antigo era o canto). Pousada no
        # chao ("chao") ou no canto novo, respeita a pos.
        var superficie_salva := String(
            salvo_v.get("superficie", "canto_cozinha"))
        if superficie_salva == "canto_cozinha" \
                or not salvo_v.has("pos"):
            no_v.global_transform = \
                _transform_canto_vassoura()
            _vassoura["superficie"] = "canto_corredor"
        else:
            var pos_v: Array = salvo_v["pos"]
            var bx: Array = salvo_v.get("base_x", [1, 0, 0])
            var by: Array = salvo_v.get("base_y", [0, 1, 0])
            var bz: Array = salvo_v.get("base_z", [0, 0, 1])
            no_v.global_transform = Transform3D(Basis(
                Vector3(float(bx[0]), float(bx[1]),
                    float(bx[2])),
                Vector3(float(by[0]), float(by[1]),
                    float(by[2])),
                Vector3(float(bz[0]), float(bz[1]),
                    float(bz[2]))),
                Vector3(float(pos_v[0]), float(pos_v[1]),
                    float(pos_v[2])))
            _vassoura["superficie"] = superficie_salva
        no_v.visible = true
        (_vassoura["forma"] as CollisionShape3D) \
            .disabled = false
        _overlay(no_v, null)
    if dados.has("sujeiras"):
        # K5: recria validando tetos/comodo real; save
        # antigo (so pos/comodo) migra nivel 1 fonte fogao
        _sujeiras.clear()
        for salva in dados["sujeiras"]:
            if not (salva is Dictionary):
                continue
            var pos_s: Array = salva.get("pos", [0, 0, 0])
            if pos_s.size() < 3:
                continue
            var pos := Vector3(float(pos_s[0]), 0.0,
                float(pos_s[2]))
            var antes := _sujeiras.size()
            if _sujar_em(pos, String(
                    salva.get("fonte", "fogao"))):
                # se engrossou uma existente, nao sobrescreve
                if _sujeiras.size() > antes:
                    var nova: Dictionary = _sujeiras[-1]
                    nova["nivel"] = clampi(int(
                        salva.get("nivel", 1)), 1,
                        SUJEIRA_NIVEL_MAX)
                    nova["escala"] = clampf(float(
                        salva.get("escala", 1.0)), 0.5, 1.6)
                    nova["yaw"] = float(salva.get("yaw", 0.0))
        _reconstruir_sujeira()
        _sujeiras_varridas = int(
            dados.get("sujeiras_varridas", 0))
        _sujeira_tick_t = SUJEIRA_TICK_S
