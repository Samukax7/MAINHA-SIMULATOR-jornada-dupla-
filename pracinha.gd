class_name Pracinha
extends Node3D
## K9 (Lista 3, desenho do Lukas 2026-12-28): pracinha no
## lugar da area comum do taxi (bancos desalinhados, container,
## muro sul, placa). Escorregador, gangorra e balanco pra dois
## com interacao E simples; criancas NPC ambiente p/ o filho
## existir fora de casa com outras criancas; container MOVIDO
## pro canto sudeste da praca (nao apagado -- decisao do
## Lukas); placa do taxi alta na calcada da rua, visivel por
## cima do muro, com baia pintada no asfalto (o taxi ja
## spawnava na rua atras do muro; o ponto e que nao lia).
##
## T2.9 (Lista 4): o conteiner saiu da malha fundida como
## corpo oco + tampa articulada (fechado = mesmo visual,
## posicao e colisao) p/ o modulo marido_conteiner.gd —
## gate de campanha DESLIGADO, inerte, sem modelo residente
## ate o Lukas aprovar o A/B. Sem prompt novo no conteiner.
##
## SEM terror, sem canonizar hipotese nenhuma, sem cabelo
## customizavel (estacionado). Criancas = menino/menina
## Mixamo do Lukas (FBX sem material/UV, ~88-90k tris),
## decimadas p/ 5.200 tris com cor por peca (cabelo/pele/
## olho/camiseta/shorts/tenis) em assets/npcs/crianca_*.glb,
## actions compartilhadas idle/running/run_look_back/
## nervously_look_around/wiping_sweat/climbing_down sem
## root motion (quem move e este modulo/cutscene). Gerador
## reproduzivel em your_files/mainha-criancas-mixamo/.
## 2 criancas ambiente por padrao (3a opcional cabe no teto:
## 3x5.200 tris); com o filho, 3 criancas na praca.
##
## Leveza: estatico inteiro mesclado numa malha so com vertex
## color (1 draw + sombra), pecas moveis mescladas por pivo
## (gangorra 1, assentos do balanco 2), criancas 6 draws
## cada (1 por peca de cor), rotulo TAXI 1. Layers=1 (area
## jogavel, sempre visivel; meta leveza_bits=1 p/ a leveza
## nao reclassificar).
##
## API (integracao = supervisor, ver RELATORIO-A.md do K9):
##   var pracinha := Pracinha.new()
##   pracinha.construir(main, {"main": main,
##       "jogador": main._jogador, "filho": main._filho,
##       "avisar": main._avisar,
##       "fala": func(no, texto): main._fase_a.mostrar_fala(
##           no, texto, 3.5, 1.45)})
##   pracinha.atualizar(delta)   # ou _process proprio (padrao)
##   pracinha.prompt("escorregador") -> String
##   pracinha.interagir("escorregador") -> Dictionary
## Alvos da mira usam meta pedido_id="pracinha:<equip>" (o
## main ja roteia pedido: p/ pedidos_filhas; basta delegar o
## prefixo la) e pedido_id="placa_taxi" na placa da rua (fluxo
## atual do taxi intacto, so nao criar a placa antiga).
signal brincou(equipamento: String)

const MaridoConteiner := preload("res://marido_conteiner.gd")

const CENTRO := Vector3(-4.8, 0.0, 4.0)
const POS_ESCORREGADOR := Vector3(-6.55, 0.0, 3.15)
const POS_GANGORRA := Vector3(-4.55, 0.0, 5.05)
const POS_BALANCO := Vector3(-2.35, 0.0, 3.05)
const POS_CONTAINER_NOVA := Vector3(-1.35, 0.0, 6.0)
const POS_CONTAINER_ANTIGA := Vector3(-6.9, 0.0, 4.5)
const POS_PLACA_TAXI_RUA := Vector3(-3.4, 0.0, 7.15)
const POS_TAXI_RUA := Vector3(-3.4, 0.0, 8.6)  # ja era rua
const EQUIPAMENTOS := ["escorregador", "gangorra", "balanco"]

# paleta pastel do projeto: coral / manteiga / marrom-salmao
const CORAL := Color(0.98, 0.55, 0.45)
const CORAL_CLARO := Color(0.99, 0.72, 0.62)
const MANTEIGA := Color(0.98, 0.88, 0.62)
const SALMAO := Color(0.78, 0.45, 0.40)
const MARROM := Color(0.55, 0.38, 0.26)
const CREME := Color(0.97, 0.90, 0.78)
const VERDE := Color(0.45, 0.72, 0.52)
const AZUL := Color(0.45, 0.65, 0.88)
const ROSA := Color(0.98, 0.72, 0.78)

var _ctx := {}
var _construida := false
var _tempo := 0.0
var _criancas: Array = []  # {no, tocador, estado, alvo, fase,
                           #  escala, variante}
var _criancas_pausadas := false  # cutscene de sabado assume
var _gangorra_pivo: Node3D
var _assentos: Array = []  # pivos dos 2 assentos do balanco
var _brincadeira := ""     # equipamento em uso ("" = livre)
var _brincadeira_t := 0.0
var _cooldown := {}        # equipamento -> tempo restante
var _tris := 0
var _draws := 0
var _material: StandardMaterial3D
var _container_tampa: Node3D  # T2.9: pivo da tampa
var _marido  # marido_conteiner.gd (gate desligado)


## Mesclador vertex-color (mesmo espirito do exterior_vivo):
## caixas/cilindros/cones/esferas baixas viram 1 superficie.
class Mesclador:
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var cores := PackedColorArray()
    var indices := PackedInt32Array()

    func tris() -> int:
        return indices.size() / 3

    func _v(p: Vector3, n: Vector3, cor: Color) -> void:
        verts.append(p)
        normais.append(n)
        cores.append(cor)

    func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
            cor: Color) -> void:
        var n := (b - a).cross(d - a).normalized()
        var base := verts.size()
        for p in [a, b, c, d]:
            _v(p, n, cor)
        indices.append_array([base, base + 1, base + 2,
            base, base + 2, base + 3])

    func caixa(centro: Vector3, tamanho: Vector3, cor: Color,
            rot := Basis.IDENTITY) -> void:
        var h := tamanho * 0.5
        var cantos: Array = []
        for sx in [-1.0, 1.0]:
            for sy in [-1.0, 1.0]:
                for sz in [-1.0, 1.0]:
                    cantos.append(centro + rot * Vector3(
                        sx * h.x, sy * h.y, sz * h.z))
        # indices em cantos: x maior = +4, y maior = +2, z = +1
        var faces := [[1, 5, 7, 3], [4, 0, 2, 6], [5, 4, 6, 7],
            [0, 1, 3, 2], [3, 7, 6, 2], [0, 4, 5, 1]]
        for f in faces:
            _quad(cantos[f[0]], cantos[f[1]], cantos[f[2]],
                cantos[f[3]], cor)

    func cilindro(centro: Vector3, raio: float, altura: float,
            cor: Color, lados := 8, raio_topo := -1.0,
            rot := Basis.IDENTITY) -> void:
        var rt := raio if raio_topo < 0.0 else raio_topo
        var hy := altura * 0.5
        for i in lados:
            var a0 := TAU * float(i) / lados
            var a1 := TAU * float(i + 1) / lados
            var p0 := Vector3(cos(a0) * raio, -hy, sin(a0) * raio)
            var p1 := Vector3(cos(a1) * raio, -hy, sin(a1) * raio)
            var p2 := Vector3(cos(a1) * rt, hy, sin(a1) * rt)
            var p3 := Vector3(cos(a0) * rt, hy, sin(a0) * rt)
            _quad(centro + rot * p0, centro + rot * p1,
                centro + rot * p2, centro + rot * p3, cor)
            if rt > 0.001:
                var topo := centro + rot * Vector3(0, hy, 0)
                var n := rot * Vector3.UP
                var base := verts.size()
                _v(topo, n, cor)
                _v(centro + rot * p3, n, cor)
                _v(centro + rot * p2, n, cor)
                indices.append_array([base, base + 1, base + 2])

    func esfera(centro: Vector3, raio: float, cor: Color,
            lados := 8, aneis := 5) -> void:
        for j in aneis:
            var v0 := PI * float(j) / aneis
            var v1 := PI * float(j + 1) / aneis
            for i in lados:
                var a0 := TAU * float(i) / lados
                var a1 := TAU * float(i + 1) / lados
                var pontos: Array = []
                for par in [[a0, v0], [a1, v0], [a1, v1],
                        [a0, v1]]:
                    pontos.append(centro + Vector3(
                        sin(par[1]) * cos(par[0]),
                        cos(par[1]),
                        sin(par[1]) * sin(par[0])) * raio)
                _quad(pontos[0], pontos[1], pontos[2],
                    pontos[3], cor)

    func malha() -> ArrayMesh:
        var arr: Array = []
        arr.resize(Mesh.ARRAY_MAX)
        arr[Mesh.ARRAY_VERTEX] = verts
        arr[Mesh.ARRAY_NORMAL] = normais
        arr[Mesh.ARRAY_COLOR] = cores
        arr[Mesh.ARRAY_INDEX] = indices
        var m := ArrayMesh.new()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
        return m


## Constroi a pracinha sob `pai` (coordenadas de mundo; o no
## fica na origem). contexto (tudo opcional):
##   main/jogador/filho: nos p/ falas e olhar
##   avisar: Callable(texto)  fala: Callable(no, texto)
##   container: bool (padrao true; false se o supervisor so
##       mover o POS_CONTAINER antigo)
##   placa_taxi_rua: bool (padrao true)
##   criancas: int (padrao 2; teto de tris ver cabecalho)
##   process_proprio: bool (padrao true; false = supervisor
##       chama atualizar(delta))
func construir(pai: Node, contexto := {}) -> bool:
    if _construida:
        return false
    _ctx = contexto
    name = "PracinhaK9"
    if get_parent() == null and pai:
        pai.add_child(self)
    _material = StandardMaterial3D.new()
    _material.vertex_color_use_as_albedo = true
    _material.roughness = 0.9
    var m := Mesclador.new()
    _piso_e_cerca(m)
    _escorregador(m)
    _gangorra(m)
    _balanco(m)
    _bancos(m)
    if bool(contexto.get("placa_taxi_rua", true)):
        _placa_taxi_rua(m)
    _no_malha("PracinhaEstatica", m, self, Vector3.ZERO)
    if bool(contexto.get("container", true)):
        _container_separado()
        if bool(contexto.get("marido_conteiner", true)):
            _marido = MaridoConteiner.new()
            _marido.name = "MaridoConteiner"
            add_child(_marido)
            _marido.setup(_container_tampa)
    _colisoes()
    _alvos()
    _criar_criancas(int(contexto.get("criancas", 2)))
    _construida = true
    set_process(bool(contexto.get("process_proprio", true)))
    return true


func _process(delta: float) -> void:
    atualizar(delta)


func prompt(alvo: String) -> String:
    match alvo:
        "escorregador":
            return "E — escorregador (chamar pra descer)"
        "gangorra":
            return "E — gangorra (empurrar de leve)"
        "balanco":
            return "E — balanço pra dois (empurrar)"
    return ""


## E num equipamento: criancas brincam nele por ~6 s, fala
## simples da mae (e do filho se ele estiver perto), sem
## mexer em estresse/necessidade (efeito sugerido no retorno
## p/ o supervisor decidir). Cooldown 4 s por equipamento.
func interagir(alvo: String) -> Dictionary:
    if alvo not in EQUIPAMENTOS or not _construida:
        return {"ok": false, "motivo": "alvo desconhecido"}
    if float(_cooldown.get(alvo, 0.0)) > 0.0:
        return {"ok": false, "motivo": "cooldown"}
    _brincadeira = alvo
    _brincadeira_t = 6.0
    _cooldown[alvo] = 10.0
    var falas := {
        "escorregador": ["Vai, desce! Eu seguro aqui embaixo.",
            "Uhuuul! De novo, mãe!"],
        "gangorra": ["Devagarinho... sobe, desce...",
            "Mais alto! Mais alto!"],
        "balanco": ["Um pra você, um do ladinho. Empurro?",
            "Empurra, mãe! Até o céu!"],
    }
    var fala_mae: String = falas[alvo][0]
    var fala_filho := ""
    var filho: Node3D = _ctx.get("filho")
    var pos := _pos_equipamento(alvo)
    if filho and is_instance_valid(filho) and \
            _pos_mundo(filho).distance_to(pos) < 5.0:
        fala_filho = falas[alvo][1]
    var avisar: Callable = _ctx.get("avisar", Callable())
    if avisar.is_valid():
        avisar.call(fala_mae)
    var fala: Callable = _ctx.get("fala", Callable())
    if fala.is_valid() and fala_filho != "":
        fala.call(filho, fala_filho)
    brincou.emit(alvo)
    return {"ok": true, "equipamento": alvo,
        "fala_mae": fala_mae, "fala_filho": fala_filho,
        "efeito_sugerido": {"filho_atencao_alivio": 10.0,
            "filho_tedio_alivio": 10.0}}


func atualizar(delta: float) -> void:
    if not _construida:
        return
    _tempo += delta
    for equip in _cooldown.keys():
        _cooldown[equip] = maxf(0.0,
            float(_cooldown[equip]) - delta)
    if _brincadeira_t > 0.0:
        _brincadeira_t -= delta
        if _brincadeira_t <= 0.0:
            _brincadeira = ""
    _animar_equipamentos(delta)
    # leveza: criancas so existem visualmente com a mae
    # do lado de fora (z sul); dentro de casa nao desenham
    var jog = _ctx.get("jogador")
    # T2.9: modulo inerte com gate desligado (retorno
    # imediato); so o gesto deliberado dev/aprovado abre
    if _marido and jog:
        _marido.atualizar_jogador(delta, jog)
    var fora: bool = jog == null \
        or (jog as Node3D).global_position.z > 0.5
    for c in _criancas:
        (c["no"] as Node3D).visible = fora
    if fora and not _criancas_pausadas:
        _animar_criancas(delta)


func estatisticas() -> Dictionary:
    return {"tris": _tris, "draws_estimados": _draws,
        "equipamentos": EQUIPAMENTOS.duplicate(),
        "criancas": _criancas.size(),
        "container_pos": POS_CONTAINER_NOVA,
        "container_antiga": POS_CONTAINER_ANTIGA,
        "placa_taxi_pos": POS_PLACA_TAXI_RUA,
        "taxi_rua_pos": POS_TAXI_RUA,
        "brincadeira": _brincadeira,
        "container_separado": _container_tampa != null,
        "marido_conteiner": _marido.estado()
            if _marido else {}}


func _pos_equipamento(alvo: String) -> Vector3:
    match alvo:
        "escorregador":
            return POS_ESCORREGADOR
        "gangorra":
            return POS_GANGORRA
        "balanco":
            return POS_BALANCO
    return CENTRO


# ---------- construcao estatica (1 malha mesclada) ----------

func _piso_e_cerca(m: Mesclador) -> void:
    # piso emborrachado xadrez coral claro/manteiga
    var x0 := -8.5
    var z0 := 1.7
    var passo := 0.925
    for ix in 8:
        for iz in 5:
            var cor := CORAL_CLARO if (ix + iz) % 2 == 0 \
                else MANTEIGA
            m.caixa(Vector3(x0 + passo * (ix + 0.5), 0.03,
                z0 + passo * (iz + 0.5)),
                Vector3(passo, 0.06, passo), cor)
    # borda marrom-salmao
    m.caixa(Vector3(-4.8, 0.05, 1.62), Vector3(7.6, 0.1, 0.16),
        SALMAO)
    m.caixa(Vector3(-4.8, 0.05, 6.38), Vector3(7.6, 0.1, 0.16),
        SALMAO)
    m.caixa(Vector3(-8.58, 0.05, 4.0), Vector3(0.16, 0.1, 4.9),
        SALMAO)
    m.caixa(Vector3(-1.02, 0.05, 4.0), Vector3(0.16, 0.1, 4.9),
        SALMAO)
    # cercadinho baixo colorido, vaos norte (entrada) e leste
    # T2.7 (Lista 4): a cerca termina no container, que fecha
    # o canto sudeste -- antes os trilhos sul/leste cruzavam
    # a face verde dele (container x[-1,98;-0,73] z[5,6;6,4]
    # sobre as linhas z=6,3 e x=-1,1). Posicao do container
    # e raio do T nao mudam; folga visual <8 cm, colisao do
    # container tampa o canto (sem fresta jogavel).
    _cerca(m, Vector3(-8.5, 0, 1.7), Vector3(-5.3, 0, 1.7))
    _cerca(m, Vector3(-4.1, 0, 1.7), Vector3(-1.1, 0, 1.7))
    _cerca(m, Vector3(-8.5, 0, 6.3), Vector3(-2.05, 0, 6.3))
    _cerca(m, Vector3(-8.5, 0, 1.7), Vector3(-8.5, 0, 6.3))
    _cerca(m, Vector3(-1.1, 0, 1.7), Vector3(-1.1, 0, 3.5))
    _cerca(m, Vector3(-1.1, 0, 4.7), Vector3(-1.1, 0, 5.55))


func _cerca(m: Mesclador, a: Vector3, b: Vector3) -> void:
    var cores := [CORAL, MANTEIGA, VERDE, AZUL]
    var dist := a.distance_to(b)
    var n := maxi(2, int(dist / 0.62) + 1)
    for i in n:
        var p := a.lerp(b, float(i) / float(n - 1))
        m.cilindro(p + Vector3(0, 0.30, 0), 0.035, 0.60,
            cores[i % 4], 6)
        m.esfera(p + Vector3(0, 0.63, 0), 0.055, cores[i % 4], 5,
            3)
    var meio := (a + b) * 0.5
    var yaw := atan2(b.x - a.x, b.z - a.z)
    var rot := Basis(Vector3.UP, yaw)
    for y in [0.22, 0.48]:
        m.caixa(meio + Vector3(0, y, 0),
            Vector3(0.045, 0.06, dist), CREME, rot)


func _escorregador(m: Mesclador) -> void:
    var p := POS_ESCORREGADOR
    # plataforma oeste (topo y=1,1) + pernas + guarda-corpo
    m.caixa(p + Vector3(-0.85, 1.06, 0), Vector3(0.9, 0.09, 0.9),
        AZUL)
    for dx in [-1.22, -0.48]:
        for dz in [-0.38, 0.38]:
            m.cilindro(p + Vector3(dx, 0.53, dz), 0.045, 1.06,
                SALMAO, 7)
    for dz in [-0.42, 0.42]:
        m.caixa(p + Vector3(-0.85, 1.48, dz),
            Vector3(0.9, 0.06, 0.05), MANTEIGA)
        for dx in [-1.25, -0.45]:
            m.cilindro(p + Vector3(dx, 1.28, dz), 0.03, 0.42,
                MANTEIGA, 6)
    m.caixa(p + Vector3(-1.28, 1.48, 0), Vector3(0.05, 0.06, 0.9),
        MANTEIGA)
    # telhadinho coral sobre a plataforma (com postes)
    for dz in [-0.42, 0.42]:
        m.cilindro(p + Vector3(-1.22, 1.55, dz), 0.03, 0.95,
            SALMAO, 6)
    m.caixa(p + Vector3(-0.85, 1.98, 0), Vector3(1.15, 0.07, 1.15),
        CORAL, Basis(Vector3.RIGHT, 0.16))
    # escada norte (degraus subindo p/ sul)
    for i in 4:
        m.caixa(p + Vector3(-0.85, 0.22 + i * 0.24,
            -1.05 + i * 0.22), Vector3(0.7, 0.07, 0.26),
            MANTEIGA if i % 2 == 0 else CORAL_CLARO)
    # rampa descendo p/ leste + laterais
    var inclinacao := atan2(0.95, 1.9)
    var rot := Basis(Vector3.BACK, -inclinacao)
    var centro_rampa := p + Vector3(0.55, 0.58, 0)
    m.caixa(centro_rampa, Vector3(2.15, 0.07, 0.62), CORAL, rot)
    for dz in [-0.34, 0.34]:
        m.caixa(centro_rampa + Vector3(0, 0.10, dz),
            Vector3(2.15, 0.16, 0.05), MANTEIGA, rot)
    m.cilindro(p + Vector3(1.35, 0.16, -0.28), 0.04, 0.32,
        SALMAO, 7)
    m.cilindro(p + Vector3(1.35, 0.16, 0.28), 0.04, 0.32,
        SALMAO, 7)


func _gangorra(m: Mesclador) -> void:
    var p := POS_GANGORRA
    # fulcro fixo; prancha e pivo movel separado
    m.cilindro(p + Vector3(0, 0.28, 0), 0.30, 0.56, SALMAO, 9,
        0.16)
    m.cilindro(p + Vector3(0, 0.58, 0), 0.05, 0.55, MARROM, 7,
        -1.0, Basis(Vector3.RIGHT, PI / 2.0))
    var pm := Mesclador.new()
    pm.caixa(Vector3.ZERO, Vector3(2.7, 0.08, 0.34), VERDE)
    for dx in [-1.12, 1.12]:
        pm.caixa(Vector3(dx, 0.09, 0), Vector3(0.42, 0.07, 0.40),
            MANTEIGA)
        var sinal := 1.0 if dx > 0.0 else -1.0
        pm.cilindro(Vector3(dx - sinal * 0.38, 0.22, 0), 0.028,
            0.34, MARROM, 6)
        pm.cilindro(Vector3(dx - sinal * 0.38, 0.40, 0), 0.028,
            0.40, CORAL, 6, -1.0,
            Basis(Vector3.RIGHT, PI / 2.0))
    _gangorra_pivo = _no_malha("GangorraPrancha", pm, self,
        p + Vector3(0, 0.62, 0))


func _balanco(m: Mesclador) -> void:
    var p := POS_BALANCO
    # estrutura: barra no eixo z, pernas em A nas pontas
    m.cilindro(p + Vector3(0, 2.05, 0), 0.045, 2.3, SALMAO, 8,
        -1.0, Basis(Vector3.RIGHT, PI / 2.0))
    for dz in [-1.08, 1.08]:
        for dx in [-0.62, 0.62]:
            var pe := p + Vector3(dx, 0, dz)
            var topo := p + Vector3(0, 2.05, dz)
            var meio := (pe + topo) * 0.5
            var dir := (topo - pe).normalized()
            var eixo := Vector3.UP.cross(dir).normalized()
            var ang := acos(clampf(Vector3.UP.dot(dir), -1, 1))
            m.cilindro(meio, 0.04, pe.distance_to(topo), CORAL, 7,
                -1.0, Basis(eixo, ang))
        m.esfera(p + Vector3(0, 2.10, dz), 0.09, MANTEIGA, 7, 5)
    # dois assentos lado a lado (pra dois), pivos na barra
    for i in 2:
        var dz := -0.48 if i == 0 else 0.48
        var pm := Mesclador.new()
        for cz in [-0.20, 0.20]:
            for cx in [-0.16, 0.16]:
                pm.cilindro(Vector3(cx, -0.72, cz), 0.016, 1.44,
                    MARROM, 5)
        pm.caixa(Vector3(0, -1.48, 0), Vector3(0.46, 0.06, 0.48),
            AZUL if i == 0 else ROSA)
        pm.caixa(Vector3(-0.22, -1.28, 0), Vector3(0.05, 0.42,
            0.48), AZUL.darkened(0.12) if i == 0
            else ROSA.darkened(0.12))
        var pivo := _no_malha("BalancoAssento%d" % (i + 1), pm,
            self, p + Vector3(0, 2.05, dz))
        _assentos.append(pivo)


func _bancos(m: Mesclador) -> void:
    # bancos alinhados na borda sul, virados p/ pracinha
    for bx in [-6.4, -4.6]:
        var p := Vector3(bx, 0, 5.92)
        m.caixa(p + Vector3(0, 0.45, 0), Vector3(1.8, 0.09, 0.55),
            MARROM)
        m.caixa(p + Vector3(0, 0.80, 0.30),
            Vector3(1.8, 0.48, 0.07), MARROM)
        for dx in [-0.75, 0.75]:
            m.caixa(p + Vector3(dx, 0.22, 0),
                Vector3(0.09, 0.45, 0.5), SALMAO)


## T2.9: conteiner separado da malha fundida — corpo OCO
## (paredes/fundo) + tampa articulada no pivo sul, fechado
## com a mesma leitura de antes (corpo verde 1,25x1,05x0,80,
## tampa entreaberta no mesmo angulo/centro, faixa creme,
## rodas, saco espiando). Interior escuro so aparece se a
## tampa abrir (marido_conteiner.gd, gate desligado).
## Custo: +2 draws (corpo+tampa) no lugar de fundido.
func _container_separado() -> void:
    var verde := Color(0.20, 0.45, 0.30)
    var verde_tampa := Color(0.16, 0.36, 0.24)
    var dentro := Color(0.10, 0.19, 0.13)
    var corpo := Mesclador.new()
    # fundo e paredes (espessura 0,05; vao interno
    # 1,15x0,70, topo aberto em y=1,075 como antes)
    corpo.caixa(Vector3(0, 0.05, 0), Vector3(1.25, 0.10, 0.80),
        verde)
    corpo.caixa(Vector3(0, 0.55, -0.375),
        Vector3(1.25, 1.05, 0.05), verde)  # norte
    corpo.caixa(Vector3(0, 0.55, 0.375),
        Vector3(1.25, 1.05, 0.05), verde)  # sul
    corpo.caixa(Vector3(-0.60, 0.55, 0),
        Vector3(0.05, 1.05, 0.70), verde)  # oeste
    corpo.caixa(Vector3(0.60, 0.55, 0),
        Vector3(0.05, 1.05, 0.70), verde)  # leste
    # forro interno escuro (so le com a tampa aberta)
    corpo.caixa(Vector3(0, 0.11, 0), Vector3(1.14, 0.02, 0.69),
        dentro)
    corpo.caixa(Vector3(0, 0.58, -0.345),
        Vector3(1.14, 0.95, 0.01), dentro)
    corpo.caixa(Vector3(0, 0.58, 0.345),
        Vector3(1.14, 0.95, 0.01), dentro)
    corpo.caixa(Vector3(-0.57, 0.58, 0),
        Vector3(0.01, 0.95, 0.69), dentro)
    corpo.caixa(Vector3(0.57, 0.58, 0),
        Vector3(0.01, 0.95, 0.69), dentro)
    # labio da boca: estreita a fresta sob a tampa fechada
    # (sem ele o oco lia como buraco preto de longe)
    corpo.caixa(Vector3(0, 1.03, -0.33),
        Vector3(1.20, 0.07, 0.10), verde_tampa)
    corpo.caixa(Vector3(0, 1.03, 0.33),
        Vector3(1.20, 0.07, 0.10), verde_tampa)
    corpo.caixa(Vector3(-0.56, 1.03, 0),
        Vector3(0.10, 0.07, 0.58), verde_tampa)
    corpo.caixa(Vector3(0.56, 1.03, 0),
        Vector3(0.10, 0.07, 0.58), verde_tampa)
    corpo.caixa(Vector3(0, 0.92, -0.415),
        Vector3(1.10, 0.10, 0.03), Color(0.92, 0.88, 0.70))
    for dx in [-0.45, 0.45]:
        corpo.cilindro(Vector3(dx, 0.11, -0.28), 0.11, 0.07,
            Color(0.12, 0.12, 0.14), 9, -1.0,
            Basis(Vector3.RIGHT, PI / 2.0))
    corpo.esfera(Vector3(-0.35, 1.02, -0.12), 0.20,
        Color(0.10, 0.10, 0.12), 8, 5)
    _no_malha("ConteinerCorpo", corpo, self, POS_CONTAINER_NOVA)
    # tampa: pivo na borda sul do topo; fechada reproduz o
    # centro/angulo antigos (centro y=1,13 z=+0,10 rot 0,14)
    _container_tampa = Node3D.new()
    _container_tampa.name = "ConteinerTampa"
    _container_tampa.position = POS_CONTAINER_NOVA \
        + Vector3(0, 1.10, 0.42)
    _container_tampa.rotation.x = MaridoConteiner \
        .TAMPA_FECHADA_X
    add_child(_container_tampa)
    var tampa := Mesclador.new()
    tampa.caixa(Vector3(0, 0.03, -0.32),
        Vector3(1.30, 0.09, 0.85), verde_tampa)
    tampa.caixa(Vector3(0, -0.02, -0.32),
        Vector3(1.16, 0.02, 0.72), dentro)
    _no_malha("ConteinerTampaMalha", tampa, _container_tampa,
        Vector3.ZERO)


## T2.9: acesso p/ modulo/check (tampa e posicao).
func container_tampa() -> Node3D:
    return _container_tampa


func container_pos() -> Vector3:
    return POS_CONTAINER_NOVA


func _placa_taxi_rua(m: Mesclador) -> void:
    var p := POS_PLACA_TAXI_RUA
    # poste alto: placa y~2,15 le por cima do muro sul (1,7)
    m.cilindro(p + Vector3(0, 1.05, 0), 0.04, 2.1,
        Color(0.35, 0.35, 0.38), 7)
    m.caixa(p + Vector3(0, 2.15, 0), Vector3(0.85, 0.48, 0.06),
        Color(0.98, 0.80, 0.15))
    m.caixa(p + Vector3(0, 2.15, 0.045), Vector3(0.92, 0.55,
        0.02), SALMAO)
    # baia pintada no asfalto onde o taxi para (rua z=8,6)
    var baia := Vector3(POS_TAXI_RUA.x, 0.045, POS_TAXI_RUA.z)
    var amarelo := Color(0.95, 0.80, 0.25)
    m.caixa(baia + Vector3(0, 0, -1.05), Vector3(4.8, 0.02, 0.14),
        amarelo)
    m.caixa(baia + Vector3(0, 0, 1.05), Vector3(4.8, 0.02, 0.14),
        amarelo)
    m.caixa(baia + Vector3(-2.4, 0, 0), Vector3(0.14, 0.02, 2.1),
        amarelo)
    m.caixa(baia + Vector3(2.4, 0, 0), Vector3(0.14, 0.02, 2.1),
        amarelo)
    var rotulo := Label3D.new()
    rotulo.name = "PlacaTaxi"
    rotulo.text = "TÁXI"
    rotulo.font_size = 64
    rotulo.pixel_size = 0.0042
    rotulo.modulate = Color(0.08, 0.06, 0.05)
    rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    rotulo.position = p + Vector3(0, 2.15, -0.09)
    rotulo.layers = 1
    rotulo.set_meta("leveza_bits", 1)
    add_child(rotulo)
    _draws += 1


func _no_malha(nome: String, m: Mesclador, pai: Node,
        pos: Vector3) -> Node3D:
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = m.malha()
    mi.material_override = _material
    mi.position = pos
    mi.layers = 1
    mi.set_meta("leveza_bits", 1)
    pai.add_child(mi)
    _tris += m.tris()
    _draws += 1
    return mi


func _colisoes() -> void:
    var corpo := StaticBody3D.new()
    corpo.name = "PracinhaColisoes"
    corpo.collision_layer = 1
    corpo.collision_mask = 0
    add_child(corpo)
    var caixas := [
        # escorregador: plataforma + rampa (bloco unico)
        [POS_ESCORREGADOR + Vector3(-0.1, 0.55, 0),
            Vector3(2.9, 1.1, 0.95)],
        [POS_GANGORRA + Vector3(0, 0.35, 0),
            Vector3(0.8, 0.7, 0.8)],
        # balanco: so as pernas em A, meio livre p/ balancar
        [POS_BALANCO + Vector3(0, 0.9, -1.08),
            Vector3(1.35, 1.8, 0.22)],
        [POS_BALANCO + Vector3(0, 0.9, 1.08),
            Vector3(1.35, 1.8, 0.22)],
        [Vector3(-6.4, 0.4, 5.92), Vector3(1.8, 0.8, 0.65)],
        [Vector3(-4.6, 0.4, 5.92), Vector3(1.8, 0.8, 0.65)],
        [POS_CONTAINER_NOVA + Vector3(0, 0.55, 0),
            Vector3(1.3, 1.1, 0.85)],
        # cerca (vaos norte x[-5,3;-4,1] e leste z[3,5;4,7];
        # T2.7: sul/leste terminam no container, que fecha o
        # canto SE -- frestas de 5/2,5 cm, capsula r=0,22 nao
        # passa; container acima tampa o canto)
        [Vector3(-6.9, 0.35, 1.7), Vector3(3.2, 0.7, 0.12)],
        [Vector3(-2.6, 0.35, 1.7), Vector3(3.0, 0.7, 0.12)],
        [Vector3(-5.275, 0.35, 6.3), Vector3(6.45, 0.7, 0.12)],
        [Vector3(-8.5, 0.35, 4.0), Vector3(0.12, 0.7, 4.6)],
        [Vector3(-1.1, 0.35, 2.6), Vector3(0.12, 0.7, 1.8)],
        [Vector3(-1.1, 0.35, 5.125), Vector3(0.12, 0.7, 0.85)],
    ]
    for par in caixas:
        var forma := CollisionShape3D.new()
        var caixa := BoxShape3D.new()
        caixa.size = par[1]
        forma.shape = caixa
        forma.position = par[0]
        corpo.add_child(forma)


func _alvos() -> void:
    _alvo("pracinha:escorregador",
        POS_ESCORREGADOR + Vector3(0.3, 0.9, 0),
        Vector3(2.6, 1.5, 1.1))
    _alvo("pracinha:gangorra", POS_GANGORRA + Vector3(0, 0.8, 0),
        Vector3(2.7, 1.2, 0.9))
    _alvo("pracinha:balanco", POS_BALANCO + Vector3(0, 1.1, 0),
        Vector3(1.3, 1.9, 2.2))
    if bool(_ctx.get("placa_taxi_rua", true)):
        # mesmo id do fluxo atual: prompt/E do pedidos_filhas
        # seguem valendo; mira atravessa o muro (sem meta)
        _alvo("placa_taxi", POS_PLACA_TAXI_RUA
            + Vector3(0, 1.95, 0), Vector3(0.9, 1.2, 0.35))


func _alvo(id: String, centro: Vector3, tamanho: Vector3) -> void:
    var corpo := StaticBody3D.new()
    corpo.name = "Alvo_" + id.replace(":", "_")
    corpo.collision_layer = 4
    corpo.collision_mask = 0
    corpo.set_meta("pedido_id", id)
    corpo.position = centro
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = tamanho
    forma.shape = caixa
    corpo.add_child(forma)
    add_child(corpo)


# ---------- criancas NPC ambiente (Mixamo) ----------

## Nos das criancas p/ a cutscene de sabado (grupo tambem:
## "criancas_pracinha", p/ ela achar sem fiacao nova).
func criancas_nos() -> Array:
    var nos: Array = []
    for c in _criancas:
        nos.append(c["no"])
    return nos


## Cutscene assume posicao/animacao das criancas: pausa o
## ambiente daqui (senao os dois escrevem a posicao delas).
func pausar_criancas(pausar: bool) -> void:
    _criancas_pausadas = pausar


func _criar_criancas(quantidade: int) -> void:
    if quantidade <= 0:
        return
    var variantes := [
        {"variante": "menina", "escala": 1.0,
            "pos": Vector3(-5.6, 0, 2.5)},
        {"variante": "menino", "escala": 1.0,
            "pos": Vector3(-3.2, 0, 4.9)},
        {"variante": "menina", "escala": 0.9,
            "pos": Vector3(-6.9, 0, 5.3)},
    ]
    for i in mini(quantidade, variantes.size()):
        var cfg: Dictionary = variantes[i]
        var caminho := "res://assets/npcs/crianca_%s.glb" \
            % String(cfg["variante"])
        var cena: PackedScene = load(caminho)
        if cena == null:
            push_warning("Pracinha: %s nao carregou" % caminho)
            continue
        var no: Node3D = cena.instantiate()
        no.name = "CriancaPracinha%d" % (i + 1)
        no.position = cfg["pos"]
        var escala := float(cfg["escala"])
        no.scale = Vector3.ONE * escala
        # nascem invisiveis: atualizar() mostra com a mae fora
        no.visible = false
        no.add_to_group("criancas_pracinha")
        add_child(no)
        var tris_crianca := 0
        var tocador: AnimationPlayer = null
        var pilha: Array = [no]
        while not pilha.is_empty():
            var n: Node = pilha.pop_back()
            pilha.append_array(n.get_children())
            if n is MeshInstance3D:
                var mi := n as MeshInstance3D
                mi.layers = 1
                mi.set_meta("leveza_bits", 1)
                if mi.mesh:
                    _draws += mi.mesh.get_surface_count()
                    for sf in mi.mesh.get_surface_count():
                        var arr := mi.mesh.surface_get_arrays(sf)
                        var idx: PackedInt32Array = \
                            arr[Mesh.ARRAY_INDEX]
                        tris_crianca += idx.size() / 3 if \
                            idx.size() > 0 else \
                            (arr[Mesh.ARRAY_VERTEX]
                            as PackedVector3Array).size() / 3
            if n is AnimationPlayer:
                tocador = n
        _tris += tris_crianca
        if tocador:
            # ambiente em loop (inclusive as de gesto: voltam
            # sozinhas p/ idle quando o estado muda)
            for anim in tocador.get_animation_list():
                tocador.get_animation(anim).loop_mode = \
                    Animation.LOOP_LINEAR
        _criancas.append({"no": no, "tocador": tocador,
            "estado": "correr" if i == 0 else "olhar",
            "alvo": Vector3.ZERO, "fase": randf() * TAU,
            "escala": escala, "variante": cfg["variante"],
            "espera": randf_range(1.0, 3.0)})
        _tocar(_criancas[_criancas.size() - 1], "idle")


func _tocar(crianca: Dictionary, anim: String) -> void:
    var tocador: AnimationPlayer = crianca.get("tocador")
    if tocador and tocador.has_animation(anim) and \
            tocador.current_animation != anim:
        tocador.play(anim, 0.25)


func _animar_equipamentos(delta: float) -> void:
    var gangorra_ativa := _brincadeira == "gangorra"
    var balanco_ativo := _brincadeira == "balanco"
    if _gangorra_pivo:
        var alvo_rot := sin(_tempo * 2.2) * 0.20 \
            if gangorra_ativa else sin(_tempo * 0.7) * 0.03
        _gangorra_pivo.rotation.z = lerpf(
            _gangorra_pivo.rotation.z, alvo_rot,
            clampf(delta * 6.0, 0.0, 1.0))
    for i in _assentos.size():
        var amp := 0.42 if balanco_ativo else 0.10
        if i == 1:
            amp *= 0.55  # assento do lado espera o par
        var alvo_rot := sin(_tempo * 1.9 + float(i) * 0.35) * amp
        var pivo: Node3D = _assentos[i]
        pivo.rotation.z = lerpf(pivo.rotation.z, alvo_rot,
            clampf(delta * 4.0, 0.0, 1.0))


func _animar_criancas(delta: float) -> void:
    for i in _criancas.size():
        var c: Dictionary = _criancas[i]
        var no: Node3D = c["no"]
        if _brincadeira != "":
            _crianca_brincando(c, i, delta)
            continue
        c["espera"] = float(c["espera"]) - delta
        if String(c["estado"]) == "correr":
            var alvo: Vector3 = c["alvo"]
            if alvo == Vector3.ZERO or \
                    no.position.distance_to(alvo) < 0.25:
                c["alvo"] = _ponto_circuito()
                alvo = c["alvo"]
            _mover_crianca(c, alvo, 1.15, delta)
            _tocar(c, "running")
            if float(c["espera"]) <= 0.0:
                c["estado"] = "olhar"
                c["espera"] = randf_range(2.5, 5.0)
        else:
            _tocar(c, "idle")
            var olhar := _alvo_olhar(no)
            if olhar != Vector3.ZERO:
                _virar_para(no, olhar, delta)
            if float(c["espera"]) <= 0.0:
                c["estado"] = "correr"
                c["alvo"] = _ponto_circuito()
                c["espera"] = randf_range(4.0, 8.0)


func _crianca_brincando(c: Dictionary, indice: int,
        delta: float) -> void:
    var no: Node3D = c["no"]
    match _brincadeira:
        "escorregador":
            if indice == 0:
                # sobe na plataforma e desce a rampa em loop
                var t := fmod(_tempo * 0.28 + float(c["fase"]),
                    1.0)
                var topo := POS_ESCORREGADOR \
                    + Vector3(-0.85, 1.11, 0)
                var pe := POS_ESCORREGADOR \
                    + Vector3(1.55, 0.05, 0)
                if t < 0.75:
                    var k := t / 0.75
                    no.position = topo.lerp(pe, k)
                    no.position.y = lerpf(topo.y, pe.y,
                        k * k * (3.0 - 2.0 * k))
                    no.rotation.y = PI / 2.0
                    _tocar(c, "climbing_down")
                else:
                    no.position = pe
                    _tocar(c, "wiping_sweat")
            else:
                _mover_crianca(c, POS_ESCORREGADOR
                    + Vector3(1.9, 0, 0.8), 0.9, delta)
                _tocar(c, "idle")
        "gangorra":
            var lado := -1.12 if indice == 0 else 1.12
            var altura := 0.72 + sin(_tempo * 2.2) * 0.20 \
                * (1.0 if indice == 0 else -1.0)
            no.position = POS_GANGORRA + Vector3(lado,
                altura - 0.5, 0)
            no.rotation.y = PI / 2.0 if indice == 0 else -PI / 2.0
            _tocar(c, "idle")
        "balanco":
            if indice == 0 and _assentos.size() > 0:
                var pivo: Node3D = _assentos[0]
                var assento := (pivo.global_transform
                    if pivo.is_inside_tree()
                    else pivo.transform) \
                    * Vector3(0, -1.45, 0)
                no.position = assento + Vector3(0, -0.45, 0)
                no.rotation.y = PI / 2.0
                _tocar(c, "idle")
            else:
                _mover_crianca(c, POS_BALANCO
                    + Vector3(1.15, 0, 0.5), 0.9, delta)
                _tocar(c, "idle")


func _ponto_circuito() -> Vector3:
    var pontos := [Vector3(-7.9, 0, 2.3), Vector3(-5.2, 0, 2.2),
        Vector3(-1.7, 0, 2.1), Vector3(-1.7, 0, 4.1),
        Vector3(-3.4, 0, 5.9), Vector3(-7.9, 0, 5.7),
        Vector3(-7.9, 0, 4.1), Vector3(-4.8, 0, 3.6)]
    return pontos[randi() % pontos.size()]


func _pos_mundo(no: Node3D) -> Vector3:
    return no.global_position if no.is_inside_tree() \
        else no.position


func _alvo_olhar(no: Node3D) -> Vector3:
    var filho: Node3D = _ctx.get("filho")
    if filho and is_instance_valid(filho) and \
            _pos_mundo(filho).distance_to(
                _pos_mundo(no)) < 6.0:
        return _pos_mundo(filho)
    var jogador: Node3D = _ctx.get("jogador")
    if jogador and is_instance_valid(jogador) and \
            _pos_mundo(jogador).distance_to(
                _pos_mundo(no)) < 6.0:
        return _pos_mundo(jogador)
    return CENTRO


func _mover_crianca(c: Dictionary, alvo: Vector3,
        velocidade: float, delta: float) -> void:
    var no: Node3D = c["no"]
    var dir := alvo - no.position
    dir.y = 0.0
    if dir.length() < 0.05:
        return
    var passo := dir.normalized() * velocidade * delta
    if passo.length() > dir.length():
        passo = dir
    no.position += passo
    no.position.y = lerpf(no.position.y, 0.0,
        clampf(delta * 8.0, 0.0, 1.0))
    _virar_para(no, alvo, delta)


func _virar_para(no: Node3D, alvo: Vector3, delta: float) -> void:
    var dir := alvo - no.position
    if dir.length() < 0.05:
        return
    # modelo Mixamo encara +Z no Godot (conferido em foto
    # idle dos dois; run_look_back vira o corpo sozinho)
    var yaw := atan2(dir.x, dir.z)
    no.rotation.y = lerp_angle(no.rotation.y, yaw,
        clampf(delta * 5.0, 0.0, 1.0))
