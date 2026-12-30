extends RefCounted
## Fase I (Lista 2) I6 — grafo de nos do condominio por onde
## as visitas nascem e somem: portaria -> corredor/area comum
## -> porta -> hall -> sala/ronda, e de volta. AStar3D autoral
## (pesquisa: ~2 us/query, sem navmesh nem rebake), aresta da
## porta de entrada desligavel (porta fechada = sem caminho,
## visita espera na porta em vez de atravessar), slots
## reservaveis com expiracao (porta, assento, banco da area
## comum) e watchdog de progresso p/ ninguem travar em movel.
##
## Coordenadas Godot (x leste, z sul). A porta da mae fica em
## x=0, z=-1.05; a portaria em x=-9.7. O grafo e a fonte da
## verdade da rota — visita_evento.gd so executa os pontos.

const NOS := {
    "portaria_fora": Vector3(-11.2, 0, -1.05),
    "portaria": Vector3(-9.7, 0, -1.05),
    "corredor_oeste": Vector3(-7.2, 0, -1.05),
    "area_comum": Vector3(-5.0, 0, 2.6),
    "banco_area": Vector3(-5.2, 0, 2.75),
    "corredor_meio": Vector3(-4.2, 0, -1.05),
    "corredor_porta": Vector3(-2.0, 0, -1.05),
    "porta_fora": Vector3(-0.85, 0, -1.05),
    # bugfix 2026-12-27: porta_dentro/hall/ronda_4 antigos
    # (0,95/1,65, 1,05 e 0,75, 2,85) caiam DENTRO do sofa do
    # layout mobiliado (x 0,61..1,71) -- visita atravessava
    # ele. Agora a oeste/norte dele; o desvio fino por trecho
    # e do planejar_rota() da visita (sofa/mesa de centro).
    "porta_dentro": Vector3(0.32, 0, -1.05),
    "hall": Vector3(0.32, 0, -1.60),
    "sala_centro": Vector3(2.55, 0, -1.75),
    "ronda_1": Vector3(3.55, 0, -0.70),
    "ronda_2": Vector3(3.55, 0, -2.55),
    "ronda_3": Vector3(2.10, 0, -3.05),
    "ronda_4": Vector3(0.70, 0, -3.00),
}
## arestas: [a, b] ou [a, b, "porta"] (so com a porta aberta)
const ARESTAS := [
    ["portaria_fora", "portaria"],
    ["portaria", "corredor_oeste"],
    ["corredor_oeste", "area_comum"],
    ["area_comum", "banco_area"],
    ["area_comum", "corredor_meio"],
    ["corredor_oeste", "corredor_meio"],
    ["corredor_meio", "corredor_porta"],
    ["corredor_porta", "porta_fora"],
    ["porta_fora", "porta_dentro", "porta"],
    ["porta_dentro", "hall"],
    ["hall", "sala_centro"],
    ["hall", "ronda_4"],
    ["sala_centro", "ronda_1"],
    ["ronda_1", "ronda_2"],
    ["ronda_2", "ronda_3"],
    ["ronda_3", "ronda_4"],
    ["ronda_4", "sala_centro"],
]
const RONDA := ["ronda_1", "ronda_2", "ronda_3", "ronda_4"]

var _astar := AStar3D.new()
var _ids := {}          # nome -> id do AStar3D
var _slots := {}        # nome -> {dono, expira_em}
var _porta_aberta := false


func _init() -> void:
    var id := 0
    for nome in NOS:
        _ids[nome] = id
        _astar.add_point(id, NOS[nome])
        id += 1
    for aresta in ARESTAS:
        _astar.connect_points(_ids[aresta[0]], _ids[aresta[1]])
    definir_porta_aberta(false)


## Aresta da porta: fechada desabilita o ponto de dentro, o
## AStar devolve caminho vazio e a visita espera (watchdog
## dela decide desistir) em vez de atravessar a folha.
func definir_porta_aberta(aberta: bool) -> void:
    _porta_aberta = aberta
    _astar.set_point_disabled(_ids["porta_dentro"], not aberta)


func porta_aberta() -> bool:
    return _porta_aberta


func posicao(nome: String) -> Vector3:
    return NOS.get(nome, Vector3.ZERO)


## Caminho entre dois nos (pontos Godot, sem o ponto de
## partida). Vazio = sem rota (ex.: porta fechada).
func caminho(de: String, para: String) -> Array:
    if not _ids.has(de) or not _ids.has(para):
        return []
    var pontos: PackedVector3Array = _astar.get_point_path(
        _ids[de], _ids[para])
    var rota: Array = []
    for i in range(1, pontos.size()):
        rota.append(pontos[i])
    return rota


## Rota de chegada: portaria -> porta. Profissional vem pelo
## corredor coberto; amigo/parente atravessa a area comum
## (vizinho que mora no bloco, I6) antes de tocar a porta.
func rota_chegada(via_area_comum := false) -> Array:
    if not via_area_comum:
        return caminho("portaria_fora", "porta_fora")
    var rota := caminho("portaria_fora", "area_comum")
    rota.append_array(caminho("area_comum", "porta_fora"))
    return rota


## Rota de saida de qualquer no ate despawnar na portaria.
## De dentro de casa exige a porta aberta (senao vazio).
func rota_saida(de: String) -> Array:
    return caminho(de, "portaria_fora")


## Ronda da visita comum dentro de casa, em pontos.
func rota_ronda() -> Array:
    var rota: Array = []
    for nome in RONDA:
        rota.append(NOS[nome])
    return rota


# ---------- slots reservaveis com expiracao ----------

## Reserva um slot (porta/assento/banco) p/ um dono por
## `segundos`. False se outro dono segura e nao expirou.
func reservar(slot: String, dono: String,
        segundos := 30.0) -> bool:
    var agora := Time.get_ticks_msec() / 1000.0
    if _slots.has(slot):
        var atual: Dictionary = _slots[slot]
        if String(atual["dono"]) != dono \
                and float(atual["expira_em"]) > agora:
            return false
    _slots[slot] = {"dono": dono, "expira_em": agora + segundos}
    return true


func liberar(slot: String, dono: String) -> void:
    if _slots.has(slot) \
            and String(_slots[slot]["dono"]) == dono:
        _slots.erase(slot)


func slot_livre(slot: String) -> bool:
    if not _slots.has(slot):
        return true
    return float(_slots[slot]["expira_em"]) \
        <= Time.get_ticks_msec() / 1000.0


# ---------- watchdog anti-travamento ----------

## Estado do watchdog de um andar: chame `vigiar` a cada
## frame com a posicao; devolve "ok", "replanejar" (1a vez
## sem progresso) ou "desistir" (2a vez). Quem executa
## decide o destino gracioso (esperar na porta, ir embora).
class Vigia:
    var _ultima_pos := Vector3.INF
    var _sem_progresso := 0.0
    var _replanejos := 0
    var limite := 2.5  # segundos sem andar 5 cm

    func reiniciar() -> void:
        _ultima_pos = Vector3.INF
        _sem_progresso = 0.0
        _replanejos = 0

    func vigiar(pos: Vector3, delta: float,
            andando: bool) -> String:
        if not andando:
            _sem_progresso = 0.0
            _ultima_pos = pos
            return "ok"
        if _ultima_pos == Vector3.INF \
                or pos.distance_to(_ultima_pos) > 0.05:
            _ultima_pos = pos
            _sem_progresso = 0.0
            return "ok"
        _sem_progresso += delta
        if _sem_progresso < limite:
            return "ok"
        _sem_progresso = 0.0
        _ultima_pos = pos
        _replanejos += 1
        return "replanejar" if _replanejos == 1 else "desistir"


## Suite I6 (parte do grafo): chegada/saida sem atravessar a
## porta fechada, ronda fechada, slot expira, watchdog dispara.
func testar() -> Dictionary:
    definir_porta_aberta(false)
    var chegada := rota_chegada()
    var sem_porta := caminho("porta_fora", "hall").is_empty()
    definir_porta_aberta(true)
    var com_porta := not caminho("porta_fora", "hall").is_empty()
    var saida := rota_saida("sala_centro")
    definir_porta_aberta(false)
    var slot_ok := reservar("assento", "visita_teste", 30.0) \
        and not reservar("assento", "outro", 30.0)
    liberar("assento", "visita_teste")
    slot_ok = slot_ok and slot_livre("assento") \
        and reservar("assento", "outro", 0.01)
    # amigo/parente atravessa a area comum; profissional nao
    var chegada_amigo := rota_chegada(true)
    var amigo_via_area := false
    for ponto in chegada_amigo:
        if (ponto as Vector3).distance_to(
                NOS["area_comum"]) < 0.01:
            amigo_via_area = true
    var profissional_sem_area := true
    for ponto in chegada:
        if (ponto as Vector3).distance_to(
                NOS["area_comum"]) < 0.01:
            profissional_sem_area = false
    var vigia := Vigia.new()
    vigia.limite = 0.5
    var veredito := "ok"
    for i in 40:
        veredito = vigia.vigiar(Vector3.ZERO, 0.1, true)
        if veredito != "ok":
            break
    return {
        "nos": NOS.size(), "arestas": ARESTAS.size(),
        "chegada_pontos": chegada.size(),
        "chegada_termina_na_porta": not chegada.is_empty()
            and (chegada[chegada.size() - 1] as Vector3)
                .distance_to(NOS["porta_fora"]) < 0.01,
        "porta_fechada_sem_rota": sem_porta,
        "porta_aberta_com_rota": com_porta,
        "saida_termina_na_portaria": not saida.is_empty()
            and (saida[saida.size() - 1] as Vector3)
                .distance_to(NOS["portaria_fora"]) < 0.01,
        "ronda_pontos": rota_ronda().size(),
        "amigo_via_area_comum": amigo_via_area
            and not chegada_amigo.is_empty()
            and (chegada_amigo[chegada_amigo.size() - 1]
                as Vector3).distance_to(
                NOS["porta_fora"]) < 0.01,
        "profissional_sem_area": profissional_sem_area,
        "slot": slot_ok,
        "watchdog": veredito == "replanejar",
    }
