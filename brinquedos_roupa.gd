extends Node3D
## K4 + K25 + K10 (Lista 3, Onda 3): brinquedos, guardar
## com elogio e roupa do filho so se sujar. Modulo proprio,
## acoplamento cirurgico (documentado no README da onda):
## - fase_a_placeholders.setup cria e guarda (como a planta
##   K27 e a TV K13); save entra por
##   fase_a.estado_save()["brinquedos_roupa"].
## - filho_npc.gd: alvo externo com rota pelos pontos da
##   ronda (ir_ate_alvo) + sujeira no shader da roupa
##   (definir_sujeira_roupa, 0 tris novos).
## - logica_dia.gd (minimo): B entrega brinquedo de verdade
##   quando da (senao o objeto generico de antes), elogio
##   (P) avisa ao_elogiar(), T resolvendo a divida
##   "brinquedo" guarda os espalhados, cubo generico some
##   quando o brinquedo real esta na mao dele.
## - pedidos_filhas.gd (minimo): E perto do filho so troca
##   a roupa dele sujo e no quarto (K10); limpo/fora, o
##   prompt some e o aviso ensina o caminho.
## - main.gd: 1 bloco na suite (testar()) + tecla R na ajuda.
##
## K4: kit de 8 brinquedos lowpoly procedurais (<=200 tris
## cada, kit <=2 mil; medidas() prova) + caixa aberta no
## canto oeste da sala. Filho pega (da caixa ou do chao),
## brinca, larga no chao e as vezes pede ("mae,
## brinquedo?"); mae pega/guarda/da com R e entrega com B.
## Espalhados >=2 viram a divida "brinquedo" da sala que ja
## existia (dedupe da logica): guardar baixa, largar sobe.
##
## K25: R perto dele com brinquedo espalhado = pedir ajuda;
## ele guarda um. Elogio (P, K22) durante ou logo depois
## ensina (aprendizagem +1; sem elogio +0,34). Com
## repeticao ele guarda sozinho as vezes: depois de
## brincar e quando a sala enche de brinquedo no chao.
##
## K10: sujeira visivel na roupa (shader, manchas grandes)
## de comer (sinal comeu da rotina), brincar no chao e
## pelo do gato (perto dele um tempo); chuva acelera a do
## brincar (gancho K30). Troca SO no quarto e SO sujo:
## ele nao entra no quarto acordado sozinho, entao o
## caminho e colo ate la (como o jogo ja ensina), R/E
## perto dele. Roupa suja nao some: fica pendente p/ a
## cesta do K33 (signal roupa_suja_para_cesta +
## consumir_roupa_suja_cesta() + contador no save).

signal brinquedo_guardado(id: String, quem: String)
signal filho_pediu_brinquedo
signal roupa_suja_para_cesta(total_pendente: int)
signal sujeira_mudou(nivel: float, fonte: String)

const CAIXA_POS := Vector3(0.62, 0.0, -3.30)  # canto oeste
const CAIXA_FRENTE := Vector3(1.28, 0.0, -3.30)
const ESPALHADOS_DIVIDA := 2   # >=2 no chao = divida sala
const SUJO_LIMIAR := 0.45
const APRENDIZAGEM_MAX := 6.0
const ELOGIO_JANELA := 25.0    # s depois de guardar ajuda
const BRINCAR_MIN := 14.0
const BRINCAR_MAX := 24.0
## Lugares de chao seguros da sala (planta x,y): fora do
## sofa/mesa de centro/rack e das rotas da ronda.
const LUGARES_CHAO := [
    Vector2(2.55, 2.55), Vector2(3.55, 2.35),
    Vector2(2.08, 1.55), Vector2(3.60, 0.60),
    Vector2(1.95, 3.15), Vector2(2.95, 3.28),
    Vector2(3.45, 1.10), Vector2(2.20, 0.75)]
const CORES_SUJEIRA := {
    "comida": Color(0.56, 0.31, 0.12),
    "brincadeira": Color(0.42, 0.30, 0.16),
    "gato": Color(0.45, 0.44, 0.46)}

var _main
var _jogador: CharacterBody3D
var _filho: CharacterBody3D
var _mats := {}
var _brinquedos: Array = []  # {id, rotulo, no, estado, slot}
var _caixa: Node3D
var _prompt: Label
var _prompt_t := 0.0
var _tempo := 0.0
# tarefa do filho (pegar/brincar/guardar)
var _tarefa := {}
var _brincar_cooldown := 18.0  # primeiro pega nao demora
var _pedir_cooldown := 30.0
var _pedido_ativo_t := 0.0
var _sozinho_cooldown := 45.0
var _elogio_janela_t := 0.0
var _aprendizagem := 0.0
var _guardados_ajuda := 0
var _guardados_sozinho := 0
# divida sincronizada com os espalhados
var _divida_id := ""
var _divida_poll_t := 0.0
# sujeira da roupa (K10)
var _sujeira := 0.0
var _sujeira_fonte := ""
var _gato_perto_t := 0.0
var _gato_cooldown := 0.0
var _roupas_sujas_pendentes := 0  # gancho K33 (cesta)
var _trocas_roupa := 0
var _rotina_ligada := false
var _objeto_b_real := false  # B entregou brinquedo (K4)
var _vista_foto := ""


func setup(main) -> void:
    _main = main
    _jogador = main._jogador
    _filho = main._filho
    _criar_caixa()
    _criar_kit()
    _criar_prompt()
    _ligar_rotina()
    # vistas de foto da onda 3 (main captura qualquer
    # --screenshot=<vista> apos 1,2 s; quem encena e aqui)
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot=onda3_"):
            call_deferred("preparar_foto",
                a.trim_prefix("--screenshot="))


func _logica():
    return _main._logica if _main else null


func _dia_rodando() -> bool:
    var logica = _logica()
    return logica != null and logica.ativo \
        and logica.estado == "dia"


func _ligar_rotina() -> void:
    # fase_a nasce antes da rotina: liga no primeiro frame
    if _rotina_ligada or _main == null \
            or _main._rotina == null:
        return
    _main._rotina.comeu.connect(_ao_comer)
    _rotina_ligada = true


func _ao_comer(quem: String) -> void:
    if quem == "filho" and _dia_rodando():
        sujar("comida", 0.5)


# ---------- construcao: caixa + kit (<=200 tris cada) ----------

func _mat(nome: String, cor: Color) -> Material:
    if _mats.has(nome):
        return _mats[nome]
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = 0.85
    _mats[nome] = m
    return m


func _caixa_malha(pai: Node, pos: Vector3, tamanho: Vector3,
        mat: Material, nome := "Caixa",
        giro := Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    mi.mesh = malha
    mi.position = pos
    mi.rotation = giro
    mi.material_override = mat
    mi.name = nome
    mi.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pai.add_child(mi)
    return mi


func _cilindro(pai: Node, pos: Vector3, raio: float,
        altura: float, mat: Material, nome := "Cilindro",
        giro := Vector3.ZERO, raio_topo := -1.0,
        segmentos := 7) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var malha := CylinderMesh.new()
    malha.top_radius = raio if raio_topo < 0.0 else raio_topo
    malha.bottom_radius = raio
    malha.height = altura
    malha.radial_segments = segmentos
    malha.rings = 1
    mi.mesh = malha
    mi.position = pos
    mi.rotation = giro
    mi.material_override = mat
    mi.name = nome
    mi.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pai.add_child(mi)
    return mi


func _esfera(pai: Node, pos: Vector3, raio: float,
        mat: Material, nome := "Esfera",
        escala := Vector3.ONE) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var malha := SphereMesh.new()
    malha.radius = raio
    malha.height = raio * 2.0
    malha.radial_segments = 6
    malha.rings = 3
    mi.mesh = malha
    mi.position = pos
    mi.scale = escala
    mi.material_override = mat
    mi.name = nome
    mi.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pai.add_child(mi)
    return mi


## Caixa aberta de brinquedos: 5 tabuas + faixa colorida +
## tampa encostada na parede. Sem colisao propria (canto
## fora das rotas; colisao nova e assunto do K2/K12).
func _criar_caixa() -> void:
    _caixa = Node3D.new()
    _caixa.name = "CaixaBrinquedos"
    _caixa.position = CAIXA_POS
    add_child(_caixa)
    var madeira := _mat("caixa_madeira", Color(0.72, 0.52, 0.32))
    var faixa := _mat("caixa_faixa", Color(0.48, 0.30, 0.72))
    _caixa_malha(_caixa, Vector3(0, 0.02, 0),
        Vector3(0.64, 0.04, 0.46), madeira, "Fundo")
    _caixa_malha(_caixa, Vector3(0, 0.19, -0.21),
        Vector3(0.64, 0.34, 0.04), madeira, "ParedeNorte")
    _caixa_malha(_caixa, Vector3(0, 0.19, 0.21),
        Vector3(0.64, 0.34, 0.04), madeira, "ParedeSul")
    _caixa_malha(_caixa, Vector3(-0.30, 0.19, 0),
        Vector3(0.04, 0.34, 0.46), madeira, "ParedeOeste")
    _caixa_malha(_caixa, Vector3(0.30, 0.19, 0),
        Vector3(0.04, 0.34, 0.46), madeira, "ParedeLeste")
    _caixa_malha(_caixa, Vector3(0, 0.30, 0.215),
        Vector3(0.64, 0.07, 0.045), faixa, "FaixaRoxa")
    _caixa_malha(_caixa, Vector3(-0.38, 0.24, 0),
        Vector3(0.04, 0.50, 0.46), madeira, "Tampa",
        Vector3(0, 0, 0.22))


func _slot_caixa(indice: int) -> Vector3:
    var col := indice % 4
    var linha := indice / 4
    return CAIXA_POS + Vector3(-0.21 + col * 0.14,
        0.30 + linha * 0.05, -0.10 + linha * 0.20)


func _registrar(id: String, rotulo: String, no: Node3D,
        estado: String, lugar: int) -> void:
    no.name = "Brinquedo_" + id
    add_child(no)
    var b := {"id": id, "rotulo": rotulo, "no": no,
        "estado": estado, "slot": _brinquedos.size(),
        "yaw": 0.0}
    _brinquedos.append(b)
    if estado == "caixa":
        no.global_position = _slot_caixa(b["slot"])
    else:
        var p: Vector2 = LUGARES_CHAO[lugar]
        no.global_position = Vector3(p.x, 0.0, -p.y)
        b["yaw"] = float(lugar) * 0.7
        no.rotation.y = b["yaw"]


## Kit de 8: bola, blocos, carrinho, robo, foguete, tambor,
## urso e aviao. Nasce com 3 espalhados (a divida do dia 1
## ganha corpo) e 5 na caixa.
func _criar_kit() -> void:
    var vermelho := _mat("br_vermelho", Color(0.85, 0.28, 0.25))
    var azul := _mat("br_azul", Color(0.25, 0.45, 0.85))
    var amarelo := _mat("br_amarelo", Color(0.95, 0.78, 0.25))
    var verde := _mat("br_verde", Color(0.30, 0.68, 0.38))
    var roxo := _mat("br_roxo", Color(0.52, 0.34, 0.80))
    var branco := _mat("br_branco", Color(0.94, 0.92, 0.88))
    var preto := _mat("br_preto", Color(0.16, 0.15, 0.18))
    var marrom := _mat("br_marrom", Color(0.55, 0.38, 0.24))
    var rosa := _mat("br_rosa", Color(0.92, 0.55, 0.68))
    # bola listrada (esfera + faixa)
    var bola := Node3D.new()
    _esfera(bola, Vector3(0, 0.11, 0), 0.11, vermelho, "Bola")
    _cilindro(bola, Vector3(0, 0.11, 0), 0.112, 0.05,
        branco, "Faixa", Vector3(0, 0, PI / 2.0), -1.0, 10)
    _registrar("bola", "a bola", bola, "espalhado", 0)
    # blocos de montar (3 cubos tortos)
    var blocos := Node3D.new()
    _caixa_malha(blocos, Vector3(-0.07, 0.05, 0),
        Vector3(0.10, 0.10, 0.10), azul, "BlocoA",
        Vector3(0, 0.4, 0))
    _caixa_malha(blocos, Vector3(0.06, 0.05, 0.05),
        Vector3(0.10, 0.10, 0.10), amarelo, "BlocoB",
        Vector3(0, -0.3, 0))
    _caixa_malha(blocos, Vector3(0.0, 0.15, 0.01),
        Vector3(0.10, 0.10, 0.10), verde, "BlocoC",
        Vector3(0, 0.15, 0))
    _registrar("blocos", "os blocos", blocos, "espalhado", 1)
    # carrinho (corpo, cabine, 4 rodas)
    var carro := Node3D.new()
    _caixa_malha(carro, Vector3(0, 0.07, 0),
        Vector3(0.30, 0.08, 0.15), vermelho, "Corpo")
    _caixa_malha(carro, Vector3(-0.02, 0.14, 0),
        Vector3(0.15, 0.07, 0.13), azul, "Cabine")
    for sx in [-0.10, 0.10]:
        for sz in [-0.08, 0.08]:
            _cilindro(carro, Vector3(sx, 0.04, sz), 0.04,
                0.03, preto, "Roda", Vector3(PI / 2.0, 0, 0),
                -1.0, 6)
    _registrar("carrinho", "o carrinho", carro,
        "espalhado", 2)
    # robo (corpo, cabeca, antena, bracos)
    var robo := Node3D.new()
    _caixa_malha(robo, Vector3(0, 0.11, 0),
        Vector3(0.15, 0.18, 0.10), azul, "Corpo")
    _caixa_malha(robo, Vector3(0, 0.26, 0),
        Vector3(0.13, 0.11, 0.11), branco, "Cabeca")
    _cilindro(robo, Vector3(0, 0.35, 0), 0.012, 0.07,
        preto, "Antena", Vector3.ZERO, -1.0, 5)
    _esfera(robo, Vector3(0, 0.40, 0), 0.025, vermelho,
        "LuzAntena")
    for sx in [-0.11, 0.11]:
        _caixa_malha(robo, Vector3(sx, 0.12, 0),
            Vector3(0.05, 0.16, 0.05), roxo, "Braco")
    _registrar("robo", "o robô", robo, "caixa", 0)
    # foguete (corpo, ponta, aletas, janela)
    var foguete := Node3D.new()
    _cilindro(foguete, Vector3(0, 0.14, 0), 0.055, 0.24,
        branco, "Corpo", Vector3.ZERO, -1.0, 8)
    _cilindro(foguete, Vector3(0, 0.31, 0), 0.055, 0.10,
        vermelho, "Ponta", Vector3.ZERO, 0.0, 8)
    for i in 3:
        var ang := TAU * float(i) / 3.0
        _caixa_malha(foguete,
            Vector3(sin(ang) * 0.07, 0.05, cos(ang) * 0.07),
            Vector3(0.02, 0.10, 0.07), vermelho, "Aleta",
            Vector3(0, ang, 0))
    _cilindro(foguete, Vector3(0, 0.18, 0.055), 0.028,
        0.02, azul, "Janela", Vector3(PI / 2.0, 0, 0),
        -1.0, 8)
    _registrar("foguete", "o foguete", foguete, "caixa", 0)
    # tambor (cilindro + pele + baquetas)
    var tambor := Node3D.new()
    _cilindro(tambor, Vector3(0, 0.09, 0), 0.11, 0.16,
        roxo, "Corpo", Vector3.ZERO, -1.0, 8)
    _cilindro(tambor, Vector3(0, 0.175, 0), 0.105, 0.015,
        branco, "Pele", Vector3.ZERO, -1.0, 8)
    for sx in [-0.06, 0.06]:
        _cilindro(tambor, Vector3(sx, 0.20, 0.03), 0.012,
            0.16, marrom, "Baqueta",
            Vector3(1.1, 0, sx * 3.0), -1.0, 4)
    _registrar("tambor", "o tambor", tambor, "caixa", 0)
    # urso (corpo, cabeca, orelhas, focinho)
    var urso := Node3D.new()
    _esfera(urso, Vector3(0, 0.10, 0), 0.10, marrom,
        "Corpo", Vector3(1, 1.1, 0.9))
    _esfera(urso, Vector3(0, 0.26, 0), 0.085, marrom,
        "Cabeca")
    for sx in [-0.07, 0.07]:
        _cilindro(urso, Vector3(sx, 0.33, 0), 0.035, 0.05,
            marrom, "Orelha", Vector3.ZERO, 0.01, 5)
    _caixa_malha(urso, Vector3(0, 0.24, 0.07),
        Vector3(0.07, 0.05, 0.05), rosa, "Focinho")
    _registrar("urso", "o urso", urso, "caixa", 0)
    # aviao (fusela, asa, cauda, helice)
    var aviao := Node3D.new()
    _cilindro(aviao, Vector3(0, 0.09, 0), 0.045, 0.30,
        verde, "Fusela", Vector3(0, 0, PI / 2.0), 0.02, 8)
    _caixa_malha(aviao, Vector3(0.0, 0.10, 0),
        Vector3(0.10, 0.015, 0.34), amarelo, "Asa")
    _caixa_malha(aviao, Vector3(-0.14, 0.13, 0),
        Vector3(0.06, 0.09, 0.015), amarelo, "Cauda")
    _caixa_malha(aviao, Vector3(0.16, 0.09, 0),
        Vector3(0.015, 0.20, 0.03), preto, "Helice")
    _registrar("aviao", "o avião", aviao, "caixa", 0)


# ---------- consultas / estados ----------

func brinquedos() -> Array:
    return _brinquedos


func _por_id(id: String) -> Dictionary:
    for b in _brinquedos:
        if b["id"] == id:
            return b
    return {}


func contar_estado(estado: String) -> int:
    var n := 0
    for b in _brinquedos:
        if b["estado"] == estado:
            n += 1
    return n


func espalhados() -> int:
    return contar_estado("espalhado")


## B entregou brinquedo de verdade (logica esconde o cubo
## generico e nao duplica a divida ao expirar o timer).
func objeto_b_real() -> bool:
    return _objeto_b_real


func filho_com_brinquedo() -> bool:
    return contar_estado("filho") > 0


## Pedido de brinquedo em aberto (ele levantou o braco p/
## mae: filho_npc le daqui p/ pose alcancar_alto).
func pedido_brinquedo_ativo() -> bool:
    return _pedido_ativo_t > 0.0


func mae_com_brinquedo() -> String:
    for b in _brinquedos:
        if b["estado"] == "mae":
            return String(b["id"])
    return ""


func aprendizagem() -> float:
    return _aprendizagem


func _primeiro(estado: String) -> Dictionary:
    for b in _brinquedos:
        if b["estado"] == estado:
            return b
    return {}


func _mais_perto(estado: String, pos: Vector3) -> Dictionary:
    var melhor := {}
    var dist := 1e9
    for b in _brinquedos:
        if b["estado"] != estado:
            continue
        var d := pos.distance_to(
            (b["no"] as Node3D).global_position)
        if d < dist:
            dist = d
            melhor = b
    return melhor


func _guardar_na_caixa(b: Dictionary, quem: String) -> void:
    b["estado"] = "caixa"
    var no := b["no"] as Node3D
    no.global_position = _slot_caixa(int(b["slot"]))
    no.rotation = Vector3(0, float(b["slot"]) * 0.5, 0)
    brinquedo_guardado.emit(String(b["id"]), quem)
    _sincronizar_divida()


func _largar_no_chao(b: Dictionary, pos: Vector3) -> void:
    b["estado"] = "espalhado"
    var no := b["no"] as Node3D
    pos.y = 0.0
    # nunca dentro de movel/parede: clamp p/ a sala aberta
    pos.x = clampf(pos.x, 0.45, 4.15)
    pos.z = clampf(pos.z, -3.45, -0.35)
    no.global_position = pos
    no.rotation = Vector3(0, randf_range(0.0, TAU), 0)
    _sincronizar_divida()


# ---------- K4: filho pega, brinca, larga, pede ----------

func _filho_livre() -> bool:
    var logica = _logica()
    return _filho != null and _filho.ativo \
        and not _filho.esta_dormindo() \
        and _filho.sentado_em == "" \
        and not _filho.esperando_mae() \
        and (logica == null or not logica.no_colo())


## Comeca a tarefa de pegar um brinquedo (caixa ou chao) e
## brincar. quem: "sozinho" (rotina dele), "mae" (B/R deu).
func filho_pegar_brinquedo(id := "",
        quem := "sozinho") -> bool:
    if not _tarefa.is_empty() or not _filho_livre() \
            or filho_com_brinquedo():
        return false
    var b := _por_id(id) if id != "" else {}
    if b.is_empty() or b["estado"] not in ["caixa",
            "espalhado"]:
        b = _mais_perto("espalhado", _filho.global_position)
    if b.is_empty():
        b = _primeiro("caixa")
    if b.is_empty():
        return false
    var alvo: Vector3 = CAIXA_FRENTE \
        if b["estado"] == "caixa" \
        else (b["no"] as Node3D).global_position
    if not _filho.ir_ate_alvo(alvo):
        return false
    _tarefa = {"tipo": "brincar", "fase": "indo",
        "id": String(b["id"]), "quem": quem, "timer": 25.0}
    return true


## Mae entregou na mao dele (B ou R): brinca ja, sem andar.
func filho_receber_brinquedo(id: String) -> bool:
    var b := _por_id(id)
    if b.is_empty() or filho_com_brinquedo() \
            or _filho.esta_dormindo():
        return false
    _filho.cancelar_alvo()
    _tarefa = {"tipo": "brincar", "fase": "brincando",
        "id": id, "quem": "mae",
        "timer": randf_range(BRINCAR_MIN, BRINCAR_MAX)}
    b["estado"] = "filho"
    _filho.set_expressao(&"feliz")
    if _pedido_ativo_t > 0.0:
        _pedido_ativo_t = 0.0
        var logica = _logica()
        if logica and logica.ativo:
            logica.filho_nec["tedio"] = clampf(
                float(logica.filho_nec["tedio"]) - 10.0,
                0.0, 100.0)
    _sincronizar_divida()
    return true


func _terminar_brincadeira() -> void:
    if _objeto_b_real:
        _objeto_b_real = false
        var logica = _logica()
        if logica:
            logica._objeto_filho_t = 0.0
    var b := _por_id(String(_tarefa.get("id", "")))
    _tarefa = {}
    _brincar_cooldown = randf_range(40.0, 75.0)
    if b.is_empty() or b["estado"] != "filho":
        return
    # K25: com repeticao elogiada, as vezes guarda sozinho
    # em vez de largar no chao (menos divida futura)
    if _aprendizagem >= 2.0 and _filho_livre() \
            and randf() < minf(0.15 + _aprendizagem * 0.12,
                0.75):
        _tarefa = {"tipo": "guardar", "fase": "indo_caixa",
            "id": String(b["id"]), "quem": "sozinho",
            "timer": 25.0, "elogiado": false}
        if _filho.ir_ate_alvo(CAIXA_FRENTE):
            return
        _tarefa = {}
    _largar_no_chao(b, _filho.global_position
        + Vector3(randf_range(-0.25, 0.25), 0,
            randf_range(-0.25, 0.25)))
    _filho.iniciar_ronda(_filho.rotina)


## K25: mae pediu ajuda (R perto dele). Ele guarda UM
## brinquedo espalhado; elogio no caminho ensina.
func pedir_ajuda_guardar() -> bool:
    if not _tarefa.is_empty() or not _filho_livre() \
            or filho_com_brinquedo():
        return false
    var b := _mais_perto("espalhado", _filho.global_position)
    if b.is_empty():
        return false
    if not _filho.ir_ate_alvo(
            (b["no"] as Node3D).global_position):
        return false
    _tarefa = {"tipo": "guardar", "fase": "indo_brinquedo",
        "id": String(b["id"]), "quem": "ajuda",
        "timer": 30.0, "elogiado": false}
    _filho.set_expressao(&"neutra")
    _main._avisar("Pediu ajuda — ele vai guardar %s. "
        % b["rotulo"] + "Elogia (P) pra ele lembrar")
    return true


func _guardar_sozinho_agora() -> bool:
    if not _tarefa.is_empty() or not _filho_livre() \
            or filho_com_brinquedo() \
            or espalhados() < 3:
        return false
    var b := _mais_perto("espalhado", _filho.global_position)
    if b.is_empty() or not _filho.ir_ate_alvo(
            (b["no"] as Node3D).global_position):
        return false
    _tarefa = {"tipo": "guardar", "fase": "indo_brinquedo",
        "id": String(b["id"]), "quem": "sozinho",
        "timer": 30.0, "elogiado": false}
    return true


## K22+K25: elogio registrado (logica chama). Durante o
## guardar com ajuda ou logo depois, vira aprendizagem.
func ao_elogiar() -> void:
    if String(_tarefa.get("quem", "")) == "ajuda":
        _tarefa["elogiado"] = true
    elif _elogio_janela_t > 0.0:
        _elogio_janela_t = 0.0
        _aprender(1.0)
        _main._avisar("Ele guardou e ouviu o elogio — "
            + "vai lembrar da proxima vez")


func _aprender(quanto: float) -> void:
    _aprendizagem = clampf(_aprendizagem + quanto, 0.0,
        APRENDIZAGEM_MAX)


func _concluir_guardar() -> void:
    var b := _por_id(String(_tarefa.get("id", "")))
    var quem := String(_tarefa.get("quem", ""))
    var elogiado := bool(_tarefa.get("elogiado", false))
    _tarefa = {}
    if not b.is_empty():
        _guardar_na_caixa(b, quem)
    _filho.set_expressao(&"feliz")
    _filho.tocar_animacao(&"gesto_feliz")
    if quem == "ajuda":
        _guardados_ajuda += 1
        if elogiado:
            _aprender(1.0)
            _main._avisar("Guardou com ajuda e elogio — "
                + "aprendendo a guardar sozinho")
        else:
            _aprender(0.34)
            _elogio_janela_t = ELOGIO_JANELA
            _main._avisar("Guardou com ajuda — elogia (P) "
                + "pra ele lembrar")
        var logica = _logica()
        if logica and logica.ativo:
            logica._registrar_feito(
                "filho ajudou a guardar brinquedo")
            logica.mae["estresse"] = clampf(
                float(logica.mae["estresse"]) - 2.0,
                0.0, 100.0)
    elif quem == "sozinho":
        _guardados_sozinho += 1
        _main._avisar("Ele guardou %s sozinho!"
            % (b["rotulo"] if not b.is_empty()
                else "o brinquedo"))
        if _main._fase_a:
            _main._fase_a.mostrar_fala(_filho,
                "guardei, mãe!", 2.5, 1.45)
    _filho.iniciar_ronda(_filho.rotina)


func _abortar_tarefa(motivo: String) -> void:
    if _tarefa.is_empty():
        return
    var b := _por_id(String(_tarefa.get("id", "")))
    var fase := String(_tarefa.get("fase", ""))
    _tarefa = {}
    _filho.cancelar_alvo()
    if not b.is_empty() and b["estado"] == "filho" \
            and fase != "brincando":
        _largar_no_chao(b, _filho.global_position)
    elif not b.is_empty() and b["estado"] == "filho" \
            and motivo == "dormiu":
        _largar_no_chao(b, _filho.global_position)
    _brincar_cooldown = maxf(_brincar_cooldown, 20.0)


func _avancar_tarefa(delta: float) -> void:
    if _tarefa.is_empty():
        return
    var logica = _logica()
    # colo/sentado: pausa sem largar (brinquedo no colo dele)
    if logica and logica.no_colo():
        return
    if _filho.esta_dormindo():
        _abortar_tarefa("dormiu")
        return
    if _filho.sentado_em != "" \
            and String(_tarefa["fase"]) != "brincando":
        _abortar_tarefa("sentou")
        return
    if _filho.esperando_mae():
        _abortar_tarefa("esperando")
        return
    _tarefa["timer"] = float(_tarefa["timer"]) - delta
    var b := _por_id(String(_tarefa.get("id", "")))
    if b.is_empty():
        _tarefa = {}
        return
    match String(_tarefa["fase"]):
        "indo":  # pegar p/ brincar
            if _filho.chegou_ao_alvo():
                if b["estado"] in ["caixa", "espalhado"]:
                    b["estado"] = "filho"
                    _tarefa["fase"] = "brincando"
                    _tarefa["timer"] = randf_range(
                        BRINCAR_MIN, BRINCAR_MAX)
                    _filho.set_expressao(&"feliz")
                    _filho.tocar_animacao(&"gesto_feliz")
                    _sincronizar_divida()
                else:
                    _tarefa = {}
                    _filho.iniciar_ronda(_filho.rotina)
            elif float(_tarefa["timer"]) <= 0.0 \
                    or not _filho.alvo_externo_ativo():
                _abortar_tarefa("timeout")
                _filho.iniciar_ronda(_filho.rotina)
        "brincando":
            if _filho.sentado_em == "":
                _filho.olhar_para_ponto(_jogador.global_position
                    if _pedido_ativo_t > 0.0
                    else _filho.global_position
                        + Vector3(sin(_tempo * 0.4), 0,
                            cos(_tempo * 0.4)))
            # brincar no chao suja a roupa aos poucos (K10);
            # dia de chuva suja mais rapido (gancho K30)
            var fator := 1.5 if _chuva_ativa() else 1.0
            sujar("brincadeira", delta * 0.011 * fator, true)
            if logica and logica.ativo:
                logica.filho_nec["tedio"] = clampf(
                    float(logica.filho_nec["tedio"])
                    - delta * 0.8, 0.0, 100.0)
            if float(_tarefa["timer"]) <= 0.0:
                _terminar_brincadeira()
        "indo_brinquedo":  # guardar: pegar do chao
            if _filho.chegou_ao_alvo():
                if b["estado"] == "espalhado":
                    b["estado"] = "filho"
                    _tarefa["fase"] = "indo_caixa"
                    _tarefa["timer"] = 25.0
                    _sincronizar_divida()
                    if not _filho.ir_ate_alvo(CAIXA_FRENTE):
                        _abortar_tarefa("sem_rota")
                        _filho.iniciar_ronda(_filho.rotina)
                else:
                    _tarefa = {}
                    _filho.iniciar_ronda(_filho.rotina)
            elif float(_tarefa["timer"]) <= 0.0 \
                    or not _filho.alvo_externo_ativo():
                _abortar_tarefa("timeout")
                _filho.iniciar_ronda(_filho.rotina)
        "indo_caixa":
            if _filho.chegou_ao_alvo():
                _concluir_guardar()
            elif float(_tarefa["timer"]) <= 0.0 \
                    or not _filho.alvo_externo_ativo():
                _abortar_tarefa("timeout")
                _filho.iniciar_ronda(_filho.rotina)


func _chuva_ativa() -> bool:
    var logica = _logica()
    if logica and logica.has_method("modulo_onda2"):
        var onda2 = logica.modulo_onda2()
        if onda2 and onda2.has_method("chuva_ativa"):
            return bool(onda2.chuva_ativa())
    return false


## Pedido de brinquedo: tedio alto, mae por perto, ele sem
## brinquedo. Balao placeholder + manhoso; B/R resolve.
func _talvez_pedir(delta: float) -> void:
    _pedido_ativo_t = maxf(0.0, _pedido_ativo_t - delta)
    _pedir_cooldown -= delta
    if _pedir_cooldown > 0.0 or not _tarefa.is_empty() \
            or filho_com_brinquedo() or not _filho_livre():
        return
    var logica = _logica()
    if logica == null or not logica.ativo:
        return
    if float(logica.filho_nec.get("tedio", 0.0)) < 62.0:
        return
    if _jogador.global_position.distance_to(
            _filho.global_position) > 3.5:
        return
    _pedir_cooldown = randf_range(70.0, 110.0)
    _pedido_ativo_t = 25.0
    _filho.set_expressao(&"manhoso")
    _filho.olhar_para_ponto(_jogador.global_position)
    if _main._fase_a:
        _main._fase_a.mostrar_fala(_filho,
            "mãe, brinquedo?", 3.5, 1.45)
    filho_pediu_brinquedo.emit()


# ---------- mae: R (pegar/guardar/dar/pedir/trocar) e B ----------

func _mae_livre() -> bool:
    var logica = _logica()
    return _dia_rodando() and _main._sentado_em == "" \
        and _main._deitada_em == "" \
        and _main._item_na_mao() == "" \
        and (logica == null or not logica.no_colo())


func _dist_mae(pos: Vector3) -> float:
    var d := _jogador.global_position - pos
    d.y = 0.0
    return d.length()


## Acao R atual (prompt e tecla leem a mesma): {tipo, rotulo}
## ou {} quando nao ha nada honesto pra oferecer.
func acao_r() -> Dictionary:
    if not _dia_rodando() or _main._sentado_em != "" \
            or _main._deitada_em != "":
        return {}
    var logica = _logica()
    if logica and logica.no_colo():
        return {}
    # K10 primeiro: sujo + quarto + perto = trocar
    if pode_trocar_roupa():
        return {"tipo": "trocar_roupa",
            "rotulo": "R — trocar a roupa suja dele "
                + "(quarto)"}
    var na_mao := mae_com_brinquedo()
    if na_mao != "":
        var b := _por_id(na_mao)
        if _dist_mae(CAIXA_POS) <= 1.5:
            return {"tipo": "guardar_mae",
                "rotulo": "R — guardar %s na caixa"
                    % b["rotulo"]}
        if _dist_mae(_filho.global_position) <= 1.9 \
                and not _filho.esta_dormindo() \
                and not filho_com_brinquedo():
            return {"tipo": "dar_mae",
                "rotulo": "R — dar %s pra ele" % b["rotulo"]}
        return {"tipo": "info",
            "rotulo": "Com %s na mão — caixa guarda, "
                % b["rotulo"] + "perto dele entrega"}
    if _main._item_na_mao() != "":
        return {}
    var perto := _mais_perto("espalhado",
        _jogador.global_position)
    if not perto.is_empty() and _dist_mae(
            (perto["no"] as Node3D).global_position) <= 1.3:
        return {"tipo": "pegar_mae", "id": perto["id"],
            "rotulo": "R — pegar %s do chão"
                % perto["rotulo"]}
    if _dist_mae(_filho.global_position) <= 2.0 \
            and not _filho.esta_dormindo() \
            and _tarefa.is_empty() \
            and not filho_com_brinquedo():
        if _pedido_ativo_t > 0.0 and (
                contar_estado("caixa") > 0
                or espalhados() > 0):
            return {"tipo": "dar_pedido",
                "rotulo": "R — dar um brinquedo pra ele "
                    + "(ele pediu)"}
        if espalhados() > 0:
            return {"tipo": "pedir_ajuda",
                "rotulo": "R — pedir ajuda pra guardar "
                    + "(%d no chão) · P elogia"
                    % espalhados()}
    if _dist_mae(CAIXA_POS) <= 1.5 \
            and contar_estado("caixa") > 0:
        return {"tipo": "pegar_caixa",
            "rotulo": "R — pegar um brinquedo da caixa"}
    if esta_sujo() and _dist_mae(
            _filho.global_position) <= 2.0 \
            and not _filho.esta_dormindo():
        return {"tipo": "info",
            "rotulo": "Roupa dele suja (%s) — troca só "
                % _sujeira_fonte
                + "no quarto (colo até lá)"}
    return {}


func tecla_r() -> bool:
    var acao := acao_r()
    if acao.is_empty():
        return false
    match String(acao["tipo"]):
        "trocar_roupa":
            return trocar_roupa_filho() != ""
        "guardar_mae":
            var b := _por_id(mae_com_brinquedo())
            _guardar_na_caixa(b, "mae")
            _main._avisar("Guardou %s na caixa" % b["rotulo"])
            return true
        "dar_mae":
            var id := mae_com_brinquedo()
            if filho_receber_brinquedo(id):
                _main._avisar("Deu %s pra ele brincar"
                    % _por_id(id)["rotulo"])
                return true
            return false
        "pegar_mae":
            var b2 := _por_id(String(acao["id"]))
            b2["estado"] = "mae"
            _jogador.tocar_animacao(&"pegar_objetos")
            _sincronizar_divida()
            return true
        "pegar_caixa":
            var b3 := _primeiro("caixa")
            if b3.is_empty():
                return false
            b3["estado"] = "mae"
            _jogador.tocar_animacao(&"pegar_objetos")
            _main._avisar("Pegou %s da caixa" % b3["rotulo"])
            return true
        "dar_pedido":
            return dar_brinquedo_b()
        "pedir_ajuda":
            return pedir_ajuda_guardar()
    return false


## K4+B: dar objeto entrega brinquedo de verdade quando a
## mae esta com um, perto da caixa ou de um espalhado.
## Retorna false = logica usa o objeto generico de antes.
func dar_brinquedo_b() -> bool:
    if filho_com_brinquedo() or _filho.esta_dormindo():
        return false
    var id := mae_com_brinquedo()
    if id == "" and _main._item_na_mao() != "":
        return false  # maos ocupadas: objeto generico
    if id == "" and _dist_mae(CAIXA_POS) <= 2.2:
        var da_caixa := _primeiro("caixa")
        if not da_caixa.is_empty():
            id = String(da_caixa["id"])
    if id == "":
        var perto := _mais_perto("espalhado",
            _jogador.global_position)
        if not perto.is_empty() and _dist_mae(
                (perto["no"] as Node3D).global_position) \
                <= 1.3:
            id = String(perto["id"])
    if id == "":
        return false
    if filho_receber_brinquedo(id):
        _objeto_b_real = true
        _main._avisar("Deu %s pra ele — compra minutos "
            % _por_id(id)["rotulo"]
            + "de brincadeira (depois ele larga no chão)")
        return true
    return false


## T da logica resolvendo a divida "brinquedo": a mae
## arruma os espalhados de verdade (canal ja cobrou tempo).
func guardar_todos_mae() -> int:
    var n := 0
    for b in _brinquedos:
        if b["estado"] == "espalhado":
            _guardar_na_caixa(b, "mae")
            n += 1
    return n


# ---------- divida da sala sincronizada ----------

## Espalhados >=2 = divida "brinquedo" da sala (a mesma do
## dia 1/objeto largado, dedupe da logica). Guardar ate
## sobrar <2 baixa a divida; largar de novo sobe. So mexe
## na divida que criou/adotou (id guardado).
## pode_criar=false (poll): so adota/atualiza/baixa, nunca
## cria — divida limpa/resolvida por fora nao ressuscita
## sozinha a cada 0,5 s; criar e evento de largar/pegar.
func _sincronizar_divida(pode_criar := true) -> void:
    var logica = _logica()
    if logica == null or not logica.ativo:
        return
    var n := espalhados()
    var existente := {}
    for d in logica.dividas:
        if String(d["tipo"]) == "brinquedo":
            existente = d
            break
    if n >= ESPALHADOS_DIVIDA:
        var primeiro := _primeiro("espalhado")
        var pos: Vector3 = (primeiro["no"] as Node3D) \
            .global_position
        pos.y = 0.03
        if existente.is_empty():
            if not pode_criar:
                return
            var nova: Dictionary = logica._criar_divida(
                "brinquedo",
                "brinquedos espalhados (%d)" % n, "sala",
                pos, Color(0.52, 0.34, 0.80),
                Vector3(0.36, 0.05, 0.36))
            if not nova.is_empty():
                _divida_id = String(nova["id"])
        else:
            # adota a do dia 1/objeto: rotulo e lugar reais,
            # tapetinho fino embaixo do brinquedo (sem cubo
            # placeholder duplicando o objeto de verdade)
            _divida_id = String(existente["id"])
            existente["rotulo"] = \
                "brinquedos espalhados (%d)" % n
            existente["pos"] = pos
            var no := existente["no"] as MeshInstance3D
            if no:
                no.position = pos
                no.rotation.y = 0.0
                if no.mesh is BoxMesh:
                    (no.mesh as BoxMesh).size = \
                        Vector3(0.36, 0.05, 0.36)
                # Ajuste 1: divida nao tem Label3D p/ atualizar;
                # o nome vive no prompt/celular.
    elif _divida_id != "":
        for i in logica.dividas.size():
            if String(logica.dividas[i]["id"]) == _divida_id:
                var no2: Node3D = logica.dividas[i]["no"]
                if no2:
                    no2.queue_free()
                logica.dividas.remove_at(i)
                logica.mae["estresse"] = clampf(
                    float(logica.mae["estresse"]) - 2.0,
                    0.0, 100.0)
                break
        _divida_id = ""


# ---------- K10: sujeira e troca so no quarto, so sujo ----------

func sujeira() -> float:
    return _sujeira


func esta_sujo() -> bool:
    return _sujeira >= SUJO_LIMIAR


func sujar(fonte: String, quanto: float,
        silencioso := false) -> void:
    if quanto <= 0.0:
        return
    var era_sujo := esta_sujo()
    _sujeira = clampf(_sujeira + quanto, 0.0, 1.0)
    if fonte != "":
        _sujeira_fonte = fonte
    _filho.definir_sujeira_roupa(_sujeira,
        CORES_SUJEIRA.get(fonte,
            Color(0.42, 0.30, 0.16)))
    sujeira_mudou.emit(_sujeira, fonte)
    if esta_sujo() and not era_sujo and not silencioso:
        _main._avisar("A roupa dele sujou (%s) — troca só "
            % fonte + "no quarto: colo até lá, R perto dele")
    elif esta_sujo() and not era_sujo and silencioso:
        _main._avisar("Brincando no chão, a roupa dele "
            + "sujou — troca só no quarto")


## Banho (K24, outro agente) limpa a sujeira sem trocar
## a roupa: zera nivel/fonte e o shader dele.
func limpar_sujeira() -> void:
    _sujeira = 0.0
    _sujeira_fonte = ""
    _filho.definir_sujeira_roupa(0.0)
    sujeira_mudou.emit(0.0, "")


func _comodo(pos: Vector3) -> String:
    var x := pos.x
    var y := -pos.z
    if x < 0.0 or x > 10.0 or y < 0.0 or y > 6.0:
        return "exterior"
    if x < 4.5:
        return "cozinha" if y > 3.6 else "sala"
    if x < 5.5:
        return "corredor"
    if y < 3.2:
        return "banheiro" if x < 7.5 else "escritório"
    return "quarto"


## "" = pode trocar; senao o motivo (p/ aviso/prompt).
func motivo_nao_trocar() -> String:
    if _filho.esta_dormindo():
        return "dormindo"
    if not esta_sujo():
        return "limpo"
    if _comodo(_jogador.global_position) != "quarto" \
            or _comodo(_filho.global_position) != "quarto":
        return "fora_quarto"
    if _dist_mae(_filho.global_position) > 1.9:
        return "longe"
    return ""


func pode_trocar_roupa() -> bool:
    return motivo_nao_trocar() == ""


## Troca de verdade: variante nova, sujeira zera e a roupa
## suja fica pendente p/ a cesta do K33 (outro agente):
## signal + contador + consumir_roupa_suja_cesta().
func trocar_roupa_filho() -> String:
    var motivo := motivo_nao_trocar()
    if motivo != "":
        match motivo:
            "limpo":
                _main._avisar("A roupa dele está limpa — "
                    + "troca só quando sujar")
            "fora_quarto":
                _main._avisar("Roupa suja troca só no "
                    + "quarto — pega ele no colo e leva")
            "longe":
                _main._avisar("Chega perto dele no quarto "
                    + "pra trocar a roupa")
            "dormindo":
                _main._avisar("Ele está dormindo")
        return ""
    var nome: String = _filho.trocar_roupa_proxima()
    limpar_sujeira()
    _roupas_sujas_pendentes += 1
    _trocas_roupa += 1
    _filho.set_expressao(&"feliz")
    _filho.tocar_animacao(&"gesto_feliz")
    var logica = _logica()
    if logica and logica.ativo:
        logica.filho_nec["higiene"] = 10.0
        logica._registrar_feito("trocou a roupa suja do filho")
    roupa_suja_para_cesta.emit(_roupas_sujas_pendentes)
    _main._avisar("Roupa trocada no quarto: %s. A suja "
        % nome + "espera a cesta (%d)"
        % _roupas_sujas_pendentes)
    return nome


## Gancho K33: a cesta consome as roupas sujas pendentes.
func consumir_roupa_suja_cesta() -> int:
    var n := _roupas_sujas_pendentes
    _roupas_sujas_pendentes = 0
    return n


func roupas_sujas_pendentes() -> int:
    return _roupas_sujas_pendentes


# ---------- processo / prompt / tecla R ----------

func _criar_prompt() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 2
    add_child(camada)
    _prompt = Label.new()
    _prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _prompt.position = Vector2(-340, -238)
    _prompt.size = Vector2(680, 28)
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.add_theme_font_size_override("font_size", 17)
    _prompt.add_theme_color_override("font_color",
        Color(0.85, 0.95, 1.0))
    _prompt.add_theme_color_override("font_shadow_color",
        Color(0, 0, 0, 0.85))
    _prompt.add_theme_constant_override("shadow_offset_x", 2)
    _prompt.add_theme_constant_override("shadow_offset_y", 2)
    _prompt.visible = false
    camada.add_child(_prompt)


func _atualizar_prompt() -> void:
    if _prompt == null:
        return
    if _vista_foto != "":
        _prompt.visible = false
        return
    var acao := acao_r()
    if acao.is_empty():
        _prompt.visible = false
    else:
        _prompt.text = String(acao["rotulo"])
        _prompt.visible = true


func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey and event.pressed
            and not event.echo):
        return
    if (event as InputEventKey).keycode != KEY_R:
        return
    if _main._pausa and _main._pausa.visible:
        return
    if _main._inventario and _main._inventario.visible:
        return
    if _main.get("_celular_interativo"):
        return
    if tecla_r():
        _atualizar_prompt()


func _process(delta: float) -> void:
    _tempo += delta
    _ligar_rotina()
    # brinquedo carregado le na frente de quem carrega
    for b in _brinquedos:
        var no := b["no"] as Node3D
        if b["estado"] == "filho":
            no.global_position = _filho.posicao_frente() \
                + Vector3(0, sin(_tempo * 3.2) * 0.02, 0)
            no.rotation.y = _filho.rotation.y
        elif b["estado"] == "mae":
            var frente: Vector3 = \
                -_jogador.global_transform.basis.z
            frente.y = 0.0
            # casa com segurar_uma_mao (mao direita a
            # (-0,17, 0,94, z 0,25), base do brinquedo na
            # palma): antes 0,45/0,85 flutuava longe da mao
            no.global_position = _jogador.global_position \
                + frente.normalized() * 0.28 \
                + Vector3(0, 0.86, 0)
            no.rotation.y = _jogador.rotation.y
    _prompt_t -= delta
    if _prompt_t <= 0.0:
        _prompt_t = 0.25
        _atualizar_prompt()
    if _vista_foto != "":
        return  # cena de foto: so o carregado acompanha
    var logica_leitura = _logica()
    if logica_leitura and logica_leitura.ativo \
            and logica_leitura.estado == "leitura" \
            and String(_tarefa.get("fase", "")) == "brincando":
        _terminar_brincadeira()  # nao dorme com o brinquedo
    if not _dia_rodando():
        return
    _elogio_janela_t = maxf(0.0, _elogio_janela_t - delta)
    _avancar_tarefa(delta)
    _talvez_pedir(delta)
    # rotina dele: pegar brinquedo sozinho de tempos em
    # tempos (tedio alto encurta a espera)
    _brincar_cooldown -= delta
    if _brincar_cooldown <= 0.0 and _tarefa.is_empty() \
            and _filho_livre() and not filho_com_brinquedo():
        var logica = _logica()
        var tedio := float(logica.filho_nec.get("tedio", 0.0))
        if tedio > 30.0 or randf() < 0.5:
            if not filho_pegar_brinquedo():
                _brincar_cooldown = 20.0
        else:
            _brincar_cooldown = randf_range(25.0, 45.0)
    # K25: sala cheia + aprendizagem = guarda sozinho as vezes
    _sozinho_cooldown -= delta
    if _sozinho_cooldown <= 0.0:
        _sozinho_cooldown = randf_range(40.0, 70.0)
        if _aprendizagem >= 2.0 and espalhados() >= 3 \
                and randf() < minf(
                    0.2 + _aprendizagem * 0.12, 0.8):
            _guardar_sozinho_agora()
    # pelo do gato: perto dele um tempo suja a roupa
    _gato_cooldown = maxf(0.0, _gato_cooldown - delta)
    var gato = _main._gato
    if gato and _gato_cooldown <= 0.0 \
            and not _filho.esta_dormindo() \
            and _filho.global_position.distance_to(
                gato.global_position) < 0.95:
        _gato_perto_t += delta
        if _gato_perto_t >= 6.0:
            _gato_perto_t = 0.0
            _gato_cooldown = 120.0
            sujar("gato", 0.35)
    else:
        _gato_perto_t = maxf(0.0, _gato_perto_t - delta)
    # sujo cobra higiene aos poucos (demanda existente)
    var logica2 = _logica()
    if esta_sujo() and logica2 and logica2.ativo:
        logica2.filho_nec["higiene"] = clampf(
            float(logica2.filho_nec["higiene"])
            + delta * 0.12, 0.0, 100.0)
    _divida_poll_t -= delta
    if _divida_poll_t <= 0.0:
        _divida_poll_t = 0.5
        _sincronizar_divida(false)


# ---------- medidas / save ----------

func _tris_no(raiz: Node) -> int:
    var tris := 0
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var arr := mi.mesh.surface_get_arrays(s)
                    var idx: PackedInt32Array = \
                        arr[Mesh.ARRAY_INDEX]
                    var verts: PackedVector3Array = \
                        arr[Mesh.ARRAY_VERTEX]
                    tris += (idx.size() if idx.size() > 0
                        else verts.size()) / 3
        pilha.append_array(no.get_children())
    return tris


func medidas() -> Dictionary:
    var por_brinquedo := {}
    var kit := 0
    var maior := 0
    for b in _brinquedos:
        var t := _tris_no(b["no"])
        por_brinquedo[b["id"]] = t
        kit += t
        maior = maxi(maior, t)
    return {"kit": _brinquedos.size(),
        "triangulos_kit": kit, "maior_brinquedo": maior,
        "triangulos_caixa": _tris_no(_caixa),
        "por_brinquedo": por_brinquedo,
        "espalhados": espalhados(),
        "na_caixa": contar_estado("caixa"),
        "aprendizagem": _aprendizagem,
        "sujeira": _sujeira}


func estado_save() -> Dictionary:
    var estados := {}
    for b in _brinquedos:
        var no := b["no"] as Node3D
        # na mao de alguem ao salvar: volta espalhado/caixa
        var estado := String(b["estado"])
        if estado in ["filho", "mae"]:
            estado = "espalhado"
        estados[b["id"]] = {"estado": estado,
            "pos": [no.global_position.x,
                no.global_position.z]}
    return {"brinquedos": estados,
        "aprendizagem": _aprendizagem,
        "guardados_ajuda": _guardados_ajuda,
        "guardados_sozinho": _guardados_sozinho,
        "sujeira": _sujeira, "sujeira_fonte": _sujeira_fonte,
        "roupas_sujas_pendentes": _roupas_sujas_pendentes,
        "trocas_roupa": _trocas_roupa}


func aplicar_estado_save(dados: Dictionary) -> void:
    _abortar_tarefa("save")
    var estados: Dictionary = dados.get("brinquedos", {})
    for b in _brinquedos:
        var salvo: Dictionary = estados.get(b["id"], {})
        if salvo.is_empty():
            continue
        var estado := String(salvo.get("estado", "caixa"))
        if estado == "caixa":
            _guardar_na_caixa(b, "save")
        else:
            var pos: Array = salvo.get("pos", [2.55, -2.55])
            _largar_no_chao(b, Vector3(float(pos[0]), 0,
                float(pos[1])))
    _aprendizagem = clampf(
        float(dados.get("aprendizagem", 0.0)), 0.0,
        APRENDIZAGEM_MAX)
    _guardados_ajuda = int(dados.get("guardados_ajuda", 0))
    _guardados_sozinho = int(
        dados.get("guardados_sozinho", 0))
    _sujeira = clampf(float(dados.get("sujeira", 0.0)),
        0.0, 1.0)
    _sujeira_fonte = String(dados.get("sujeira_fonte", ""))
    _filho.definir_sujeira_roupa(_sujeira,
        CORES_SUJEIRA.get(_sujeira_fonte,
            Color(0.42, 0.30, 0.16)))
    _roupas_sujas_pendentes = int(
        dados.get("roupas_sujas_pendentes", 0))
    _trocas_roupa = int(dados.get("trocas_roupa", 0))
    _sincronizar_divida()


# ---------- checks da suite (--teste-interacao) ----------

## Checks K4/K25/K10 sem depender do estado da suite:
## anda o alvo de verdade (teleporta entre trechos p/ nao
## gastar 10 s de suite) e restaura brinquedos, posicoes,
## roupa, logica e dividas no fim. Retorna {nome: bool}.
func testar() -> Dictionary:
    var checks := {}
    var logica = _logica()
    var salvo := estado_save()
    var pos_mae := _jogador.global_position
    var pos_filho := _filho.global_position
    var roupa_antes = _filho.roupa_indice()
    var ativo_antes := false
    var estado_antes := ""
    var dividas_antes: Array = []
    if logica:
        ativo_antes = logica.ativo
        estado_antes = logica.estado
        for d in logica.dividas:
            dividas_antes.append(String(d["id"]))
        logica.ativo = true
        logica.estado = "dia"
        if logica.mae.is_empty():
            logica.mae = {"estresse": 20.0}
        if logica.filho_nec.is_empty():
            logica.filho_nec = {"tedio": 50.0,
                "higiene": 25.0, "atencao": 35.0}
    _abortar_tarefa("teste")
    _aprendizagem = 0.0
    _filho.definir_ativo(true)
    _filho.esperando_mae()  # leitura; estado real abaixo
    _filho.sair_da_espera()
    if _filho.esta_dormindo():
        _filho.acordar()
    # K4: kit leve
    var med := medidas()
    checks["k4_kit_leve"] = int(med["kit"]) >= 6 \
        and int(med["kit"]) <= 10 \
        and int(med["maior_brinquedo"]) <= 200 \
        and int(med["triangulos_kit"]) <= 2000
    # K4: recebe, brinca, larga no chao; divida sobe e desce
    _jogador.global_position = Vector3(2.3, 0.05, -2.8)
    _filho.global_position = Vector3(2.6, 0.02, -2.8)
    var recebeu := filho_receber_brinquedo("bola")
    _terminar_brincadeira()
    var largou = _por_id("bola")["estado"] == "espalhado"
    _largar_no_chao(_por_id("blocos"),
        Vector3(3.0, 0, -2.4))
    _largar_no_chao(_por_id("carrinho"),
        Vector3(2.1, 0, -1.6))
    _sincronizar_divida()
    var divida_subiu := false
    if logica:
        for d in logica.dividas:
            if String(d["tipo"]) == "brinquedo":
                divida_subiu = true
    var guardados := guardar_todos_mae()
    _sincronizar_divida()
    var divida_desceu := true
    if logica:
        for d in logica.dividas:
            if String(d["id"]) == _divida_id \
                    and _divida_id != "":
                divida_desceu = false
    checks["k4_pega_larga_divida"] = recebeu and largou \
        and divida_subiu and guardados >= 2 \
        and espalhados() == 0 and divida_desceu
    # K4+B: mae perto da caixa entrega brinquedo de verdade
    _jogador.global_position = CAIXA_FRENTE \
        + Vector3(0.4, 0.05, 0.3)
    _filho.global_position = Vector3(2.0, 0.02, -3.0)
    var deu_b := dar_brinquedo_b()
    checks["k4_dar_objeto_b"] = deu_b \
        and filho_com_brinquedo()
    _terminar_brincadeira()
    guardar_todos_mae()
    # K25: pedir ajuda + elogio ensina e guarda
    _largar_no_chao(_por_id("robo"), Vector3(2.55, 0, -2.55))
    _filho.global_position = Vector3(2.3, 0.02, -2.85)
    _jogador.global_position = Vector3(1.9, 0.05, -2.85)
    var aprendizagem_antes := _aprendizagem
    var pediu := pedir_ajuda_guardar()
    ao_elogiar()
    await _chegar_teste()
    _avancar_tarefa(0.05)  # pegou, agora vai pra caixa
    await _chegar_teste()
    _avancar_tarefa(0.05)  # guardou
    checks["k25_ajuda_elogio"] = pediu \
        and _por_id("robo")["estado"] == "caixa" \
        and _aprendizagem >= aprendizagem_antes + 1.0
    # K25: repeticao -> guarda sozinho as vezes
    _aprendizagem = APRENDIZAGEM_MAX
    for id in ["bola", "blocos", "urso"]:
        _largar_no_chao(_por_id(id), Vector3(2.5, 0, -2.5))
    _filho.global_position = Vector3(2.3, 0.02, -2.85)
    var sozinho_antes := _guardados_sozinho
    var foi_sozinho := _guardar_sozinho_agora()
    await _chegar_teste()
    _avancar_tarefa(0.05)
    await _chegar_teste()
    _avancar_tarefa(0.05)
    checks["k25_guarda_sozinho"] = foi_sozinho \
        and _guardados_sozinho == sozinho_antes + 1 \
        and espalhados() == 2
    guardar_todos_mae()
    # K10: suja comendo, fora do quarto nao troca, no
    # quarto troca e a suja fica pendente p/ cesta (K33)
    _sujeira = 0.0
    _filho.definir_sujeira_roupa(0.0)
    var pendentes_antes := _roupas_sujas_pendentes
    sujar("comida", 0.5, true)
    var sujo_ok = esta_sujo() \
        and _filho.sujeira_roupa() >= SUJO_LIMIAR
    _jogador.global_position = Vector3(2.3, 0.05, -2.8)
    _filho.global_position = Vector3(2.6, 0.02, -2.8)
    var fora_ok := motivo_nao_trocar() == "fora_quarto" \
        and trocar_roupa_filho() == ""
    _jogador.global_position = Vector3(6.45, 0.05, -3.75)
    _filho.global_position = Vector3(6.45, 0.02, -4.55)
    var nome_troca := trocar_roupa_filho()
    checks["k10_sujo_troca_quarto"] = sujo_ok and fora_ok \
        and nome_troca != "" and not esta_sujo() \
        and _roupas_sujas_pendentes == pendentes_antes + 1
    checks["k10_limpo_nao_troca"] = \
        motivo_nao_trocar() == "limpo" \
        and trocar_roupa_filho() == ""
    # save: aprendizagem/sujeira/pendentes persistem
    sujar("gato", 0.6, true)
    var salvo2 := estado_save()
    _aprendizagem = 0.0
    _sujeira = 0.0
    aplicar_estado_save(salvo2)
    checks["save"] = _aprendizagem >= APRENDIZAGEM_MAX - 0.01 \
        and esta_sujo() \
        and _roupas_sujas_pendentes == pendentes_antes + 1
    # restaura o mundo
    _abortar_tarefa("teste_fim")
    if logica:
        logica.ativo = ativo_antes
        logica.estado = estado_antes
        for i in range(logica.dividas.size() - 1, -1, -1):
            if String(logica.dividas[i]["id"]) \
                    not in dividas_antes:
                var no: Node3D = logica.dividas[i]["no"]
                if no:
                    no.queue_free()
                logica.dividas.remove_at(i)
    _divida_id = ""
    aplicar_estado_save(salvo)
    _filho.trocar_roupa(roupa_antes)
    _jogador.global_position = pos_mae
    _filho.global_position = pos_filho
    _filho.definir_ativo(false)
    _filho.parar_animacao()
    _brincar_cooldown = 60.0
    _pedir_cooldown = 60.0
    return checks


## Teleporta o filho p/ o fim da fila do alvo e espera o
## _decidir real marcar chegada (suite nao anda 3 m).
func _chegar_teste() -> void:
    if _filho.alvo_externo_ativo():
        var fila: Array = _filho._alvo_fila
        var destino: Vector3 = fila[fila.size() - 1]
        _filho._alvo_fila = [destino]
        _filho.global_position = destino
    for i in 12:
        await get_tree().physics_frame
        if _filho.chegou_ao_alvo() \
                or not _filho.alvo_externo_ativo():
            break


# ---------- fotos onda 3 (encenacao, sem editar main) ----------

func _comecar_foto() -> void:
    var logica = _logica()
    if logica:
        logica.dia = 1
        logica.saldo = logica.SALDO_INICIAL \
            - logica.DESPESAS_MES
        logica._comecar_dia(false)
        logica.hora_min = 600.0
        logica.expectativas.clear()
        logica._limpar_dividas_teste()
        if logica._divida_raiz:
            logica._divida_raiz.visible = false
    _main._deitada_em = ""
    _main._jogador.definir_deitada(false)
    (_main._jogador.get_node("Colisao")
        as CollisionShape3D).disabled = false
    if _main._filho.esta_dormindo():
        _main._filho.acordar()
    _main._fase_a.definir_celular_visivel(false)


func preparar_foto(vista: String) -> void:
    _vista_foto = vista
    var jogador = _main._jogador
    for hud in [_main._ajuda, _main._legenda, _main._titulo,
            _main._prompt]:
        if hud:
            hud.visible = false
    _main._montar_layout_video()
    _comecar_foto()
    _abortar_tarefa("foto")
    if _main._fase_a:
        _main._fase_a.esconder_fala()
    match vista:
        "onda3_brinquedos_espalhados":
            var lugares := {"bola": Vector2(2.55, 2.50),
                "blocos": Vector2(3.20, 2.95),
                "carrinho": Vector2(2.00, 2.10),
                "robo": Vector2(3.55, 2.10),
                "foguete": Vector2(1.80, 3.05)}
            for id in lugares:
                var p: Vector2 = lugares[id]
                _largar_no_chao(_por_id(id),
                    Vector3(p.x, 0, -p.y))
            for id in ["tambor", "urso", "aviao"]:
                _guardar_na_caixa(_por_id(id), "foto")
            _filho.ir_para_ponto(Vector2(2.35, 2.70),
                Vector2(3.70, 3.10))
            _filho.set_expressao(&"feliz")
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(3.70, 0.05, -3.10),
                Vector3(0.70, 0.55, -3.05))
        "onda3_guardando":
            _largar_no_chao(_por_id("bola"),
                Vector3(2.55, 0, -2.55))
            _largar_no_chao(_por_id("blocos"),
                Vector3(3.05, 0, -3.05))
            var carro := _por_id("carrinho")
            carro["estado"] = "filho"
            _tarefa = {"tipo": "guardar",
                "fase": "indo_caixa", "id": "carrinho",
                "quem": "ajuda", "timer": 30.0,
                "elogiado": true}
            _filho.ir_para_ponto(Vector2(1.55, 3.30),
                Vector2(0.62, 3.30))
            _filho.set_expressao(&"feliz")
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(2.55, 0.05, -2.55),
                Vector3(0.80, 0.55, -3.30))
        "onda3_filho_sujo", "onda3_filho_limpo":
            if not _main._portas["quarto_principal"]["aberta"]:
                _main._alternar_porta("quarto_principal")
            _main._casa.preparar_foto("quarto")
            _filho.ir_para_ponto(Vector2(6.45, 4.60),
                Vector2(6.45, 3.70))
            if vista == "onda3_filho_sujo":
                _filho.trocar_roupa(0)
                _sujeira = 0.0
                sujar("comida", 0.9, true)
                _filho.set_expressao(&"manhoso")
            else:
                _filho.trocar_roupa(1)  # azul liso, limpo
                _sujeira = 0.0
                _sujeira_fonte = ""
                _filho.definir_sujeira_roupa(0.0)
                _filho.set_expressao(&"feliz")
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(6.45, 0.05, -3.62),
                Vector3(6.50, 0.72, -4.65))
    if _prompt:
        _prompt.visible = false
