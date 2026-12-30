extends Node3D
## Lista 4 T5.1 — dois policiais na residencia (Final 2).
## Reusa o elenco (policial_m/policial_f, fardas PMSE), o
## grafo do condominio (rota_condominio.gd) e o padrao de
## rota da visita (visita_evento.gd: planejar contornando
## sofa/mesa com margem, walk casado com a velocidade,
## watchdog) — mas com DOIS NPCs simultaneos entrando e
## encenando a prisao, coisa que a visita nao faz (1 por
## vez, policial conversa na porta e nao entra).
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T5.0): nada dispara sozinho; A/B dev via "dev_forcar"
## no ctx ou F12 apos definir_dev(true) do supervisor
## (F2 ja e das escaladas T3.1-T4.2, F3 overlay, F4 gato,
## F5-F11 ocupadas; F12 livre em 2026-12-29). Sem fala
## nova, sem gore, causa nao canonizada: os policiais
## entram, flanqueiam a mae em silencio e, na conducao,
## saem com ela. A unica fala da cena segue sendo a da
## mae na T5.0/T5.2.
##
## ENQUADRAMENTO A/B (decisao do Lukas, nenhum cravado):
## - "A" porta/hall (padrao dev): mae encenada no hall,
##   de frente p/ a porta; os dois cruzam a folha um de
##   cada vez e flanqueiam. Rota curta (~2 m), cabe
##   folgada nos 0-5 s da T5.0; a virada p/ a sala
##   (T5.3) le como "ela se vira p/ dentro".
## - "B" sala/corredor: mae no corredor sofa x mesa de
##   centro (x 2,29), flancos norte/sul do corredor.
##   Rota longa pelo norte do sofa (~5 m): a 0,95 m/s
##   estoura os 5 s da fase — supervisor comeca antes
##   ou aceita a entrada vazando p/ a negacao (medido
##   no check, nao escondido).
## Mae em outro ponto: ctx "mae_pos" (Vector3) +
## "mae_frente" (Vector3); flancos sao calculados,
## empurrados p/ fora dos moveis e varridos (K2). A
## posicao padrao da mae na T5.0 (1,2, -1,4) cai DENTRO
## do sofa real (sonda 2026-12-29) — usar marcas() daqui.
##
## ANTI-TRAVAMENTO (o "pronto" da tarefa):
## - porta serializada: so um cruza a folha por vez; o
##   segundo espera fora, deslocado do eixo, sem empurrar
##   o primeiro nem ficar no batente;
## - separacao: quem esta atras freia/para se o da
##   frente esta a menos de 0,55 m (nunca atravessa o
##   colega); retomada automatica;
## - rota por trecho contorna sofa/mesa de centro/mesa
##   de jantar/rack/caixa de brinquedos com margem
##   (Dijkstra nos cantos expandidos, mesmo algoritmo
##   da visita, reimplementado aqui p/ nao editar
##   visita_evento.gd; obstaculos atuais vem por ctx
##   "obstaculos" no formato da visita — movel arrastado
##   pelo jogador so entra se o supervisor passar);
## - folha fechada: pede abertura (ctx "abrir_porta"),
##   espera ate "porta_aberta" confirmar; timeout
##   sinaliza travou("porta_fechada") e PARA fora —
##   nunca atravessa a folha;
## - watchdog (RotaCondominio.Vigia) por policial: sem
##   progresso replaneja 1x, depois para e sinaliza
##   travou("sem_progresso:<id>") sem teleporte.
##
## FIACAO COM A T5.0 (supervisor, quando aprovar):
##   const Policiais := preload(
##       "res://policiais_final2.gd")
##   _policiais = Policiais.criar(main)
##   _final2.policiais_pedido.connect(func():
##       _policiais.iniciar({
##           "dev_forcar": dev, "formacao": "A",
##           "mae": _jogador,
##           "abrir_porta": func():
##               if not main._portas["entrada"]["aberta"]:
##                   main._alternar_porta("entrada"),
##           "porta_aberta": func():
##               return main._portas["entrada"]["aberta"],
##           "preparar_npc": visita.preparar_npc}))
## NAO passar os nos em ctx "policiais" da T5.0 ao mesmo
## tempo: la eles sao interpolados em linha reta e os
## dois modulos disputariam a posicao. Com este modulo
## dirigindo, "policiais_confirmados" da T5.0 fica false
## (ela so confirma nos passados a ela) — registro
## honesto fica em estado() daqui; supervisor decide se
## a T5.0 ganha hook de confirmacao depois.
## Conducao (24-28 s da T5.0): iniciar_conducao() sai
## com a mae entre os dois ate fora da porta; se o
## supervisor preferir a conducao da propria T5.0, nao
## chamar — um so motorista por vez.
##
## Custo: inativo 0 draw/0 _process. Ativo: 2 corpos do
## elenco (medido em desempenho(): superficies = draws
## estimados, triangulos contados na malha) + aritmetica
## de rota 1x na entrada; por frame so integracao dos
## dois. Bibliotecas de animacao m/f reusadas (padrao
## G7 da visita: extraidas 1x, compartilhadas).

signal comecou
signal entraram          # os dois em posicao de flanco
signal conducao_concluida
signal travou(motivo: String)
signal parado

const CAMPANHA_APROVADO := true
const IDS := ["policial_m", "policial_f"]
const ALTURAS := {"policial_m": 1.72, "policial_f": 1.62}
const VELOCIDADE := 0.95          # igual a visita
const WALK_NATURAL := {"m": 1.40, "f": 1.34}
const MARGEM_ROTA := 0.22         # raio NPC + folga
const SEPARACAO_MIN := 0.55       # freia atras do colega
const PORTA_TIMEOUT := 3.0
const DELTA_TETO := 0.25
const ExpressaoFacial := preload("res://expressao_facial.gd")
const RotaCondominio := preload("res://rota_condominio.gd")

## Marcas do grafo (rota_condominio.gd, Godot XZ).
const PORTA_FORA := Vector3(-0.85, 0, -1.05)
const PORTA_DENTRO := Vector3(0.32, 0, -1.05)
const HALL := Vector3(0.32, 0, -1.60)
const CORREDOR_PORTA := Vector3(-2.0, 0, -1.05)

## Obstaculos padrao = layout mobiliado MEDIDO na cena
## real (sonda xvfb 2026-12-29, _cantos_peca do main):
## sofa x 0,888..1,928 z -2,647..-0,307; mesa de centro
## x 2,66..3,22 z -2,24..-0,86; mesa de jantar
## x 1,38..2,82 z -4,58..-3,72; rack x 3,893..4,373
## z -2,27..-0,23; caixa de brinquedos (0,62, -3,30)
## com a meia reduzida da visita. Formato da visita:
## {centro XZ, eixo_u, eixo_v, meia}. Supervisor passa
## os atuais por ctx se o jogador moveu movel.
static func obstaculos_padrao() -> Array:
    return [
        _ret(1.408, -1.477, 0.52, 1.17),    # sofa
        _ret(2.94, -1.55, 0.28, 0.69),      # mesa centro
        _ret(2.10, -4.15, 0.72, 0.43),      # mesa jantar
        _ret(4.133, -1.25, 0.24, 1.02),     # rack tv
        _ret(0.62, -3.30, 0.32, 0.16),      # caixa brinq.
    ]


static func _ret(cx: float, cz: float, mx: float,
        mz: float) -> Dictionary:
    return {"centro": Vector2(cx, cz),
        "eixo_u": Vector2.RIGHT, "eixo_v": Vector2.DOWN,
        "meia": Vector2(mx, mz)}


## Marcas de encenacao A/B (mae + flancos). A: hall,
## mae de frente p/ a porta. B: corredor sofa x mesa,
## mae de frente p/ a porta (oeste), flancos norte/sul.
static func marcas(formacao: String) -> Dictionary:
    if formacao == "B":
        # corredor sofa x mesa tem 0,73 m: a unica linha
        # limpa com margem e x 2,29; mae encostada na mesa
        # (x 2,47) p/ nao bloquear a lane — roca, e o
        # limite honesto do B. M (lider) fica no flanco
        # sul: passa pelo norte antes da F parar la, sem
        # deadlock de separacao no corredor estreito.
        return {"mae": Vector3(2.47, 0, -1.55),
            "mae_frente": Vector3(-1, 0, 0),
            "flancos": [Vector3(2.29, 0, -0.65),
                Vector3(2.29, 0, -2.45)]}
    # mae no hall NORTE: no hall sul ela fica no giro da
    # folha (dobradica planta 0,04/0,60, folha 0,9 m) e
    # _alternar_porta recusa abrir — sonda na cena real
    # 2026-12-29; z -2,20 libera o giro.
    return {"mae": Vector3(0.45, 0, -2.20),
        "mae_frente": Vector3(-0.35, 0, 0.94),
        "flancos": [Vector3(0.62, 0, -1.42),
            Vector3(0.08, 0, -1.55)]}


var _ativo := false
var _manual := false
var _dev := false
var _ctx_dev := {}
var _fase := ""  # entrando|flanqueando|conduzindo|parado
var _formacao := "A"
var _mae: Node3D
var _mae_pos := Vector3.ZERO
var _obstaculos: Array = []
var _abrir_porta: Callable
var _porta_aberta: Callable
var _preparar_npc: Callable
var _policiais: Array = []  # dicts por policial
var _bibliotecas := {}
var _t := 0.0
var _t_entraram := -1.0
var _espera_porta := 0.0
var _pediu_porta := false
var _ultimo_pedido := -9.0
var _travado := ""
var _desempenho := {}


static func criar(pai: Node) -> Node:
    var cena = load("res://policiais_final2.gd").new()
    cena.name = "PoliciaisFinal2"
    pai.add_child(cena)
    return cena


func _ready() -> void:
    # final roda com a arvore pausada pela leitura:
    # relogio da cena nao congela (inativo = sem _process,
    # pausa normal da rotina nao e afetada)
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process(false)
    set_process_unhandled_input(false)


# ---------- gate (puro) ----------

static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("visita_ativa", false)):
        return "visita_ativa"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_iniciar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- ciclo de vida ----------

## Spawna os dois fora da porta (escalonados, fora do
## eixo um do outro) e anda ate os flancos. False sem
## tocar em nada se o gate barrar ou ja estiver ativo.
## ctx: dev_forcar, formacao "A"/"B", mae (Node3D) ou
## mae_pos+mae_frente, obstaculos (formato visita),
## abrir_porta/porta_aberta (Callable), preparar_npc
## (Callable da visita; sem ele extrai a biblioteca
## aqui, mesmo metodo), visita_ativa/cena_ativa.
func iniciar(ctx: Dictionary) -> bool:
    if _ativo or not pode_iniciar(ctx):
        return false
    _formacao = "B" if String(ctx.get("formacao", "A")) \
        == "B" else "A"
    var m := marcas(_formacao)
    _mae = ctx.get("mae") as Node3D
    _mae_pos = ctx.get("mae_pos", m["mae"])
    if _mae and not ctx.has("mae_pos"):
        # mae onde o jogador esta; flancos relativos a ela
        _mae_pos = _mae.global_position
        _mae_pos.y = 0.0
    var frente: Vector3 = ctx.get("mae_frente",
        m["mae_frente"])
    _obstaculos = ctx.get("obstaculos",
        obstaculos_padrao())
    _abrir_porta = ctx.get("abrir_porta", Callable())
    _porta_aberta = ctx.get("porta_aberta", Callable())
    _preparar_npc = ctx.get("preparar_npc", Callable())
    var flancos: Array
    if ctx.has("flancos"):
        flancos = ctx["flancos"]
    elif ctx.has("mae_pos") or _mae:
        flancos = _flancos_relativos(_mae_pos, frente)
    else:
        flancos = m["flancos"]
    _limpar_policiais()
    # escalonamento: M lidera no eixo da porta, F espera
    # atras e deslocada p/ sul, fora do batente
    var partidas := [Vector3(-0.95, 0, -1.05),
        Vector3(-1.40, 0, -0.60)]
    for i in IDS.size():
        var id: String = IDS[i]
        var corpo: Node3D = load(
            "res://assets/npcs/" + id + ".glb") \
            .instantiate()
        corpo.name = "Policial_" + id
        add_child(corpo)
        corpo.global_position = partidas[i]
        var tocador := _preparar(corpo, id)
        var expressao = ExpressaoFacial.new()
        expressao.name = "Expressao"
        expressao.mapa_colunas = {"neutra": 0, "feliz": 1,
            "preocupada": 2, "brava": 3, "piscando": 4}
        var sem_piscar: Array[StringName] = [&"piscando"]
        expressao.sem_piscar = sem_piscar
        expressao.caminho_modelo = NodePath("..")
        corpo.add_child(expressao)
        var vigia = RotaCondominio.Vigia.new()
        _policiais.append({
            "id": id, "no": corpo, "tocador": tocador,
            "expressao": expressao, "vigia": vigia,
            "rota": [], "flanco": flancos[i],
            "chegou": false, "replanejou": false,
            "andando": false, "espera_sep": 0.0})
    _desempenho = _medir_desempenho()
    # rota de cada um: grafo ate a porta + trecho final
    # planejado contornando moveis ate o flanco
    for i in _policiais.size():
        var p: Dictionary = _policiais[i]
        p["rota"] = _rota_entrada(
            (p["no"] as Node3D).global_position,
            p["flanco"])
    _t = 0.0
    _t_entraram = -1.0
    _espera_porta = 0.0
    _pediu_porta = false
    _travado = ""
    _fase = "entrando"
    _ativo = true
    comecou.emit()
    set_process(not _manual)
    return true


## Conducao: os dois saem com a mae entre eles ate fora
## da porta (corredor). Mae por ctx "mae" da entrada ou
## passada aqui; sem no, so os policiais saem em formacao
## ao redor do ponto da mae. False se nao flanqueou.
func iniciar_conducao(mae: Node3D = null) -> bool:
    if not _ativo or _fase != "flanqueando":
        return false
    if mae:
        _mae = mae
    var destino_mae := Vector3(-1.55, 0, -1.05)
    for i in _policiais.size():
        var p: Dictionary = _policiais[i]
        var lado := -0.62 if i == 0 else 0.62
        var destino := destino_mae + Vector3(0, 0, lado)
        p["rota"] = _rota_saida(
            (p["no"] as Node3D).global_position, destino)
        p["chegou"] = false
        p["replanejou"] = false
        (p["vigia"]).reiniciar()
    _mae_rota = _rota_saida(_mae_pos, destino_mae)
    _espera_porta = 0.0
    _pediu_porta = false
    _fase = "conduzindo"
    return true


var _mae_rota: Array = []


## Para tudo e remove os dois corpos (reset dev/teardown
## do supervisor). Nao mexe em mae/porta/casa.
func parar() -> void:
    if not _ativo and _policiais.is_empty():
        return
    _ativo = false
    _fase = "parado"
    set_process(false)
    _limpar_policiais()
    parado.emit()


func reset() -> void:
    parar()
    _t = 0.0
    _t_entraram = -1.0
    _travado = ""
    _fase = ""


func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)


## A/B dev: supervisor liga e passa o ctx (mae, porta);
## F12 alterna iniciar/parar, so em build debug. Fora
## do save, campanha segue inerte.
func definir_dev(ligado: bool, ctx_dev := {}) -> void:
    _dev = ligado
    _ctx_dev = ctx_dev.duplicate()
    set_process_unhandled_input(_dev)


func _unhandled_input(event: InputEvent) -> void:
    if not _dev or not preload("res://modo_dev.gd").explicito():
        return
    if event is InputEventKey and event.pressed \
            and not event.echo \
            and (event as InputEventKey).keycode == KEY_F12:
        if _ativo:
            parar()
        else:
            var ctx := _ctx_dev.duplicate()
            ctx["dev_forcar"] = true
            iniciar(ctx)


func rodando() -> bool:
    return _ativo


func nos() -> Array:
    var lista: Array = []
    for p in _policiais:
        lista.append(p["no"])
    return lista


func estado() -> Dictionary:
    var posicoes: Array = []
    for p in _policiais:
        posicoes.append((p["no"] as Node3D)
            .global_position)
    return {
        "ativo": _ativo, "fase": _fase,
        "formacao": _formacao, "t": _t,
        "t_entraram": _t_entraram,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "ids": IDS.duplicate(),
        "posicoes": posicoes,
        "flancos": _policiais.map(
            func(p): return p["flanco"]),
        "chegaram": _policiais.map(
            func(p): return p["chegou"]),
        "travado": _travado,
        "desempenho": _desempenho.duplicate(),
    }


## Medido no spawn: superficies (draws estimados),
## triangulos e malhas dos DOIS corpos juntos.
func desempenho() -> Dictionary:
    return _desempenho.duplicate()


# ---------- rotas ----------

## Entrada: partida -> porta_fora -> porta_dentro ->
## hall -> flanco, cada trecho expandido pelo desvio de
## moveis. Pontos do grafo reusados (rota_condominio).
func _rota_entrada(de: Vector3, flanco: Vector3) -> Array:
    # flanco sul do hall nao precisa subir ate o hall e
    # voltar (era +1,1 m e estourava os 5 s da T5.0)
    var marcos := [PORTA_FORA, PORTA_DENTRO, HALL, flanco]
    if flanco.z > -1.3 and flanco.x < 0.9:
        marcos = [PORTA_FORA, PORTA_DENTRO, flanco]
    return _expandir(de, marcos)


func _rota_saida(de: Vector3, destino: Vector3) -> Array:
    var marcos := [HALL, PORTA_DENTRO, PORTA_FORA, destino]
    if de.x < 0.9:
        marcos = [PORTA_DENTRO, PORTA_FORA, destino]
    # quem ja esta fora nao volta p/ dentro
    if de.x < 0.0:
        marcos = [destino]
    return _expandir(de, marcos)


func _expandir(de: Vector3, marcos: Array) -> Array:
    var rota: Array = []
    var atual := Vector2(de.x, -de.z)
    for marco in marcos:
        var para := Vector2((marco as Vector3).x,
            -(marco as Vector3).z)
        for q in planejar_rota(atual, para, _obstaculos):
            rota.append(Vector3(q.x, 0, -q.y))
        atual = para
    # remove duplicados consecutivos
    var limpa: Array = []
    for ponto in rota:
        if limpa.is_empty() or (limpa[limpa.size() - 1]
                as Vector3).distance_to(ponto) > 0.02:
            limpa.append(ponto)
    return limpa


## Flancos relativos a mae: a frente dela, um de cada
## lado, empurrados p/ fora dos moveis (portal) e
## clampados p/ dentro da casa/corredor.
func _flancos_relativos(mae_pos: Vector3,
        frente: Vector3) -> Array:
    var f := Vector3(frente.x, 0, frente.z)
    if f.length() < 0.01:
        f = Vector3(-1, 0, 0)
    f = f.normalized()
    var perp := Vector3(-f.z, 0, f.x)
    var flancos: Array = []
    for lado in [-1.0, 1.0]:
        var ponto: Vector3 = mae_pos + f * 0.55 \
            + perp * float(lado) * 0.80
        ponto.x = clampf(ponto.x, -0.6, 4.2)
        ponto.z = clampf(ponto.z, -5.6, -0.15)
        ponto.y = 0.0
        flancos.append(_fora_dos_moveis(ponto))
    return flancos


func _fora_dos_moveis(ponto: Vector3) -> Vector3:
    var p_xz := Vector2(ponto.x, ponto.z)
    for r in _obstaculos:
        if _dentro(r, p_xz, MARGEM_ROTA):
            p_xz = _portal(r, p_xz)
    return Vector3(p_xz.x, 0, p_xz.y)


# ---------- andar (dois simultaneos) ----------

func _process(delta: float) -> void:
    atualizar(delta)


func atualizar(delta: float) -> void:
    if not _ativo:
        return
    var dt := clampf(delta, 0.0, DELTA_TETO)
    _t += dt
    if _fase == "entrando" or _fase == "conduzindo":
        _andar_todos(dt)
    if _fase == "entrando" and _todos_chegaram():
        _fase = "flanqueando"
        _t_entraram = _t
        for p in _policiais:
            _encarar(p, _mae_pos)
            _tocar(p, &"idle_visita")
        entraram.emit()
    elif _fase == "conduzindo" and _todos_chegaram() \
            and _mae_rota.is_empty():
        _fase = "flanqueando"
        conducao_concluida.emit()


func _todos_chegaram() -> bool:
    for p in _policiais:
        if not bool(p["chegou"]):
            return false
    return not _policiais.is_empty()


func _andar_todos(dt: float) -> void:
    # quem cruza a folha agora (serializacao da porta):
    # o primeiro da fila cujo proximo trecho cruza x=0
    var cruzando := -1
    for i in _policiais.size():
        if _trecho_cruza_porta(_policiais[i]):
            cruzando = i
            break
    var porta_livre := _porta_esta_aberta()
    if cruzando >= 0 and not porta_livre:
        _espera_porta += dt
        if _abrir_porta.is_valid() and (
                not _pediu_porta
                or _espera_porta - _ultimo_pedido > 0.8):
            _abrir_porta.call()
            _pediu_porta = true
            _ultimo_pedido = _espera_porta
        if _espera_porta > PORTA_TIMEOUT \
                and _travado == "":
            _travado = "porta_fechada"
            travou.emit(_travado)
    else:
        _espera_porta = 0.0
        _pediu_porta = false
        _ultimo_pedido = -9.0
    for i in _policiais.size():
        var p: Dictionary = _policiais[i]
        if bool(p["chegou"]):
            continue
        var espera := false
        if _trecho_cruza_porta(p):
            # so o primeiro cruza; e so com a folha aberta
            espera = i != cruzando or not porta_livre
        if not espera:
            var bloqueador := _colega_na_frente(i)
            espera = bloqueador >= 0
            if espera:
                p["espera_sep"] = float(p["espera_sep"]) + dt
                # colega parado em posicao nao trava pra
                # sempre: apos 1,2 s espreme e passa. Colega
                # ainda andando/esperando a porta NAO e
                # espremido (senao os dois se sobrepoem no
                # batente — visto na captura da cena real).
                if float(p["espera_sep"]) > 1.2 and bool(
                        _policiais[bloqueador]["chegou"]):
                    espera = false
            else:
                p["espera_sep"] = 0.0
        if espera:
            if bool(p["andando"]):
                p["andando"] = false
                _tocar(p, &"idle_visita")
            (p["vigia"]).vigiar(
                (p["no"] as Node3D).global_position,
                dt, false)
            continue
        _andar_um(p, dt)
    if _fase == "conduzindo":
        _andar_mae(dt)


func _trecho_cruza_porta(p: Dictionary) -> bool:
    var rota: Array = p["rota"]
    if rota.is_empty():
        return false
    var pos: Vector3 = (p["no"] as Node3D).global_position
    var alvo: Vector3 = rota[0]
    return (pos.x < 0.0) != (alvo.x < 0.0) \
        and absf(alvo.z + 1.05) < 0.65


func _porta_esta_aberta() -> bool:
    # sem Callable do supervisor, assume aberta (check/
    # encenacao isolada); com ele, a folha manda
    if not _porta_aberta.is_valid():
        return true
    return bool(_porta_aberta.call())


## Colega parado/andando logo a frente no mesmo sentido:
## freia em vez de atravessar ou empurrar.
## Indice do colega bloqueando a frente, ou -1.
func _colega_na_frente(i: int) -> int:
    var p: Dictionary = _policiais[i]
    var rota: Array = p["rota"]
    if rota.is_empty():
        return -1
    var pos: Vector3 = (p["no"] as Node3D).global_position
    var dir: Vector3 = (rota[0] as Vector3) - pos
    dir.y = 0.0
    if dir.length() < 0.01:
        return -1
    dir = dir.normalized()
    for j in _policiais.size():
        if j == i:
            continue
        var outro: Vector3 = (_policiais[j]["no"]
            as Node3D).global_position
        var d := outro - pos
        d.y = 0.0
        # colega ja em posicao nao vira parede: so bloqueia
        # em sobreposicao real, senao espreme e passa
        # (senao o flanco do lider trava a entrada do
        # segundo no hall — visto no check T5.1)
        var limite := 0.38 if bool(
            _policiais[j]["chegou"]) else SEPARACAO_MIN
        if d.length() < limite \
                and d.normalized().dot(dir) > 0.5:
            return j
    return -1


func _andar_um(p: Dictionary, dt: float) -> void:
    var no := p["no"] as Node3D
    var rota: Array = p["rota"]
    if rota.is_empty():
        p["chegou"] = true
        p["andando"] = false
        _tocar(p, &"idle_visita")
        return
    var veredito: String = (p["vigia"]).vigiar(
        no.global_position, dt, true)
    if veredito == "replanejar" and not p["replanejou"]:
        p["replanejou"] = true
        var destino: Vector3 = rota[rota.size() - 1]
        p["rota"] = _expandir(no.global_position, [destino])
        return
    if veredito == "desistir" and _travado == "":
        _travado = "sem_progresso:" + String(p["id"])
        travou.emit(_travado)
        p["chegou"] = true  # para onde esta, sem teleporte
        p["andando"] = false
        _tocar(p, &"idle_visita")
        return
    if not bool(p["andando"]):
        p["andando"] = true
        _tocar(p, &"walk")
    var alvo: Vector3 = rota[0]
    var d := alvo - no.global_position
    d.y = 0.0
    var passo := VELOCIDADE * dt
    if d.length() <= maxf(passo, 0.03):
        no.global_position.x = alvo.x
        no.global_position.z = alvo.z
        rota.pop_front()
        if rota.is_empty():
            p["chegou"] = true
            p["andando"] = false
            _tocar(p, &"idle_visita")
        return
    var dir := d.normalized()
    no.global_position += dir * passo
    var yaw_alvo := atan2(dir.x, dir.z)
    no.rotation.y = lerp_angle(no.rotation.y, yaw_alvo,
        minf(1.0, dt * 7.0))


func _andar_mae(dt: float) -> void:
    if _mae_rota.is_empty():
        return
    # mae anda no meio: nao passa dos policiais
    var frente_x := -999.0
    for p in _policiais:
        frente_x = maxf(frente_x,
            (p["no"] as Node3D).global_position.x)
    if _mae_pos.x < frente_x - 0.9:
        return
    # nao atravessa policial parado na lane (corredor B)
    var alvo0: Vector3 = _mae_rota[0]
    var dir0 := alvo0 - _mae_pos
    dir0.y = 0.0
    if dir0.length() > 0.01:
        dir0 = dir0.normalized()
        for p in _policiais:
            var dpol: Vector3 = (p["no"] as Node3D) \
                .global_position - _mae_pos
            dpol.y = 0.0
            if dpol.length() < 0.5 \
                    and dpol.normalized().dot(dir0) > 0.5:
                return
    var alvo: Vector3 = _mae_rota[0]
    var d := alvo - _mae_pos
    d.y = 0.0
    var passo := VELOCIDADE * 0.92 * dt
    if d.length() <= maxf(passo, 0.03):
        _mae_pos.x = alvo.x
        _mae_pos.z = alvo.z
        _mae_rota.pop_front()
    else:
        _mae_pos += d.normalized() * passo
    if _mae and is_instance_valid(_mae):
        _mae.global_position.x = _mae_pos.x
        _mae.global_position.z = _mae_pos.z


func _encarar(p: Dictionary, alvo: Vector3) -> void:
    var no := p["no"] as Node3D
    var d := alvo - no.global_position
    d.y = 0.0
    if d.length() > 0.01:
        # modelo do elenco encara +Z local (igual visita)
        no.rotation.y = atan2(d.x, d.z)


func _tocar(p: Dictionary, nome: StringName) -> void:
    var tocador := p["tocador"] as AnimationPlayer
    if tocador == null or not tocador.has_animation(nome):
        return
    tocador.get_animation(nome).loop_mode = \
        Animation.LOOP_LINEAR
    if nome == &"walk":
        var sexo := "f" if String(p["id"]).ends_with("_f") \
            else "m"
        tocador.speed_scale = VELOCIDADE \
            / float(WALK_NATURAL[sexo])
    else:
        tocador.speed_scale = 1.0
    tocador.play(nome, 0.25)


func _limpar_policiais() -> void:
    for p in _policiais:
        var no := p["no"] as Node3D
        if is_instance_valid(no):
            no.queue_free()
    _policiais.clear()
    _mae_rota.clear()


# ---------- spawn/biblioteca (padrao G7 da visita) ----------

func _preparar(corpo: Node3D, id: String) -> AnimationPlayer:
    if _preparar_npc.is_valid():
        var tocador = _preparar_npc.call(corpo, id)
        if tocador is AnimationPlayer:
            return tocador
    var sexo := "f" if id.ends_with("_f") else "m"
    if not _bibliotecas.has(sexo):
        var biblio: PackedScene = load(
            "res://assets/npcs/animacoes_" + sexo + ".glb")
        if biblio:
            _extrair_biblioteca(biblio, sexo)
    var tocador := _achar_tocador(corpo)
    if tocador == null:
        tocador = AnimationPlayer.new()
        tocador.name = "AnimationPlayer"
        corpo.add_child(tocador)
    if _bibliotecas.has(sexo):
        if tocador.has_animation_library(""):
            tocador.remove_animation_library("")
        tocador.add_animation_library("",
            _bibliotecas[sexo])
    return tocador


func _extrair_biblioteca(biblio: PackedScene,
        sexo: String) -> void:
    var instancia: Node = biblio.instantiate()
    var tocador_biblio := _achar_tocador(instancia)
    if tocador_biblio == null \
            or not tocador_biblio.has_animation_library(""):
        instancia.free()
        return
    var origem: AnimationLibrary = tocador_biblio \
        .get_animation_library("")
    var biblioteca := AnimationLibrary.new()
    for nome in origem.get_animation_list():
        var animacao: Animation = origem \
            .get_animation(nome).duplicate()
        for t in animacao.get_track_count():
            var caminho: NodePath = \
                animacao.track_get_path(t)
            var osso: String = String(caminho.get_name(
                caminho.get_name_count() - 1))
            animacao.track_set_path(t, NodePath(
                "Rig_Mixamo_Lukas/Skeleton3D:" + osso))
        biblioteca.add_animation(nome, animacao)
    _bibliotecas[sexo] = biblioteca
    instancia.free()


func _achar_tocador(raiz: Node) -> AnimationPlayer:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            return no
        pilha.append_array(no.get_children())
    return null


func _medir_desempenho() -> Dictionary:
    var malhas := 0
    var superficies := 0
    var triangulos := 0
    var por_id := {}
    for p in _policiais:
        var m := 0
        var s := 0
        var t := 0
        var pilha: Array = [p["no"]]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            pilha.append_array(no.get_children())
            if no is MeshInstance3D:
                var malha := (no as MeshInstance3D).mesh
                if malha:
                    m += 1
                    for sup in malha.get_surface_count():
                        s += 1
                        var arrays := malha \
                            .surface_get_arrays(sup)
                        var indices: PackedInt32Array = \
                            arrays[Mesh.ARRAY_INDEX]
                        if indices.size() > 0:
                            t += indices.size() / 3
                        else:
                            var verts: PackedVector3Array = \
                                arrays[Mesh.ARRAY_VERTEX]
                            t += verts.size() / 3
        por_id[p["id"]] = {"malhas": m, "superficies": s,
            "triangulos": t}
        malhas += m
        superficies += s
        triangulos += t
    return {"malhas": malhas, "superficies": superficies,
        "draws_estimados": superficies,
        "triangulos": triangulos, "por_id": por_id}


# ---------- planejar rota + varredura K2 (puros) ----------
## Mesmo algoritmo da visita (Dijkstra nos cantos
## expandidos dos retangulos, aresta so se nao cruza o
## interior com margem), reimplementado aqui porque
## visita_evento.gd nao e editavel nesta tarefa.
## Coordenadas de planta (x, y=-z) como na visita.

static func planejar_rota(de_planta: Vector2,
        para_planta: Vector2, obstaculos: Array) -> Array:
    if obstaculos.is_empty():
        return [para_planta]
    var de := Vector2(de_planta.x, -de_planta.y)
    var para := Vector2(para_planta.x, -para_planta.y)
    var prefixo: Array = []
    var sufixo: Array = []
    for r in obstaculos:
        if _dentro(r, de, MARGEM_ROTA) \
                and not _dentro(r, de, 0.0):
            de = _portal(r, de)
            prefixo.append(de)
        if _dentro(r, para, MARGEM_ROTA) \
                and not _dentro(r, para, 0.0):
            sufixo.append(para)
            para = _portal(r, para)
    if _segmento_livre(de, para, obstaculos):
        var direta: Array = []
        for ponto in prefixo + [para] + sufixo:
            direta.append(Vector2(ponto.x, -ponto.y))
        return direta
    var nos: Array = [de, para]
    for r in obstaculos:
        var meia: Vector2 = r["meia"] \
            + Vector2(MARGEM_ROTA, MARGEM_ROTA)
        for sx in [-1.0, 1.0]:
            for sy in [-1.0, 1.0]:
                var canto: Vector2 = r["centro"] \
                    + r["eixo_u"] * (sx * meia.x) \
                    + r["eixo_v"] * (sy * meia.y)
                var planta := Vector2(canto.x, -canto.y)
                if planta.x > -3.2 and planta.x < 0.0:
                    pass  # exterior, caminho da porta
                elif planta.x < 0.25 or planta.y < 0.25 \
                        or planta.x > 4.45 \
                        or planta.y > 5.9:
                    continue
                nos.append(canto)
    var dist: Array = []
    var anterior: Array = []
    var fechado: Array = []
    for i in nos.size():
        dist.append(1e9)
        anterior.append(-1)
        fechado.append(false)
    dist[0] = 0.0
    for _passo in nos.size():
        var u := -1
        var melhor := 1e9
        for i in nos.size():
            if not fechado[i] and dist[i] < melhor:
                melhor = dist[i]
                u = i
        if u == -1:
            break
        fechado[u] = true
        if u == 1:
            break
        for v in nos.size():
            if v == u or fechado[v]:
                continue
            if not _segmento_livre(nos[u], nos[v],
                    obstaculos):
                continue
            var nd: float = dist[u] \
                + (nos[u] as Vector2).distance_to(nos[v])
            if nd < dist[v]:
                dist[v] = nd
                anterior[v] = u
    if anterior[1] == -1:
        return [para_planta]  # sem desvio: nao trava
    var caminho: Array = []
    var atual := 1
    while atual != -1:
        caminho.push_front(nos[atual])
        atual = anterior[atual]
    caminho.pop_front()
    var rota: Array = []
    for ponto in prefixo + caminho + sufixo:
        rota.append(Vector2(ponto.x, -ponto.y))
    if rota.is_empty() \
            or (rota[rota.size() - 1] as Vector2) \
                .distance_to(para_planta) > 0.01:
        rota.append(para_planta)
    return rota


## Varredura K2 de uma rota (pontos Godot Vector3):
## nenhum trecho cruza interior de movel com margem,
## nenhum ponto nasce dentro de movel, folga minima do
## caminho aos retangulos e comprimento total. E o
## relatorio que o check cobra das rotas A e B.
static func varredura_k2(pontos: Array,
        obstaculos: Array) -> Dictionary:
    var violacoes: Array = []
    var folga_min := 999.0
    var comprimento := 0.0
    for i in pontos.size():
        var p: Vector3 = pontos[i]
        var p_xz := Vector2(p.x, p.z)
        for r in obstaculos:
            if _dentro(r, p_xz, 0.0):
                violacoes.append(
                    "ponto %d dentro de movel" % i)
            folga_min = minf(folga_min,
                _folga_ponto(r, p_xz))
        if i > 0:
            var a: Vector3 = pontos[i - 1]
            comprimento += Vector2(a.x, a.z) \
                .distance_to(p_xz)
            for r in obstaculos:
                if _segmento_cruza(r, Vector2(a.x, a.z),
                        p_xz):
                    violacoes.append(
                        "trecho %d cruza movel" % i)
            # folga amostrada ao longo do trecho (5 cm)
            var passos := maxi(1, int(Vector2(a.x, a.z)
                .distance_to(p_xz) / 0.05))
            for s in passos + 1:
                var q := Vector2(a.x, a.z).lerp(p_xz,
                    float(s) / float(passos))
                for r in obstaculos:
                    folga_min = minf(folga_min,
                        _folga_ponto(r, q))
    return {"ok": violacoes.is_empty(),
        "violacoes": violacoes,
        "folga_min": folga_min,
        "comprimento": comprimento,
        "pontos": pontos.size()}


static func _folga_ponto(r: Dictionary,
        p_xz: Vector2) -> float:
    var local := _local(r, p_xz)
    var meia: Vector2 = r["meia"]
    var dx := absf(local.x) - meia.x
    var dy := absf(local.y) - meia.y
    if dx <= 0.0 and dy <= 0.0:
        return maxf(dx, dy)  # dentro: negativo
    return Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()


static func _local(r: Dictionary,
        p_xz: Vector2) -> Vector2:
    var d: Vector2 = p_xz - r["centro"]
    return Vector2(d.dot(r["eixo_u"]), d.dot(r["eixo_v"]))


static func _dentro(r: Dictionary, p_xz: Vector2,
        margem: float) -> bool:
    var local := _local(r, p_xz)
    var meia: Vector2 = r["meia"] + Vector2(margem, margem)
    return absf(local.x) < meia.x \
        and absf(local.y) < meia.y


static func _portal(r: Dictionary,
        p_xz: Vector2) -> Vector2:
    var local := _local(r, p_xz)
    var meia: Vector2 = r["meia"] \
        + Vector2(MARGEM_ROTA, MARGEM_ROTA)
    var folga := Vector2(meia.x - absf(local.x),
        meia.y - absf(local.y))
    if folga.x < folga.y:
        local.x = meia.x if local.x >= 0.0 else -meia.x
    else:
        local.y = meia.y if local.y >= 0.0 else -meia.y
    return r["centro"] + r["eixo_u"] * local.x \
        + r["eixo_v"] * local.y


static func _segmento_cruza(r: Dictionary,
        a_xz: Vector2, b_xz: Vector2) -> bool:
    var meia: Vector2 = r["meia"] \
        + Vector2(MARGEM_ROTA, MARGEM_ROTA) \
        - Vector2(0.01, 0.01)
    var a := _local(r, a_xz)
    var b := _local(r, b_xz)
    var d := b - a
    var t0 := 0.0
    var t1 := 1.0
    for eixo in 2:
        var limite: float = meia[eixo]
        if absf(d[eixo]) < 0.0001:
            if absf(a[eixo]) > limite:
                return false
        else:
            var ta := (-limite - a[eixo]) / d[eixo]
            var tb := (limite - a[eixo]) / d[eixo]
            t0 = maxf(t0, minf(ta, tb))
            t1 = minf(t1, maxf(ta, tb))
            if t0 > t1:
                return false
    return (t1 - t0) * d.length() > 0.02


static func _segmento_livre(a_xz: Vector2, b_xz: Vector2,
        obstaculos: Array) -> bool:
    for r in obstaculos:
        if _segmento_cruza(r, a_xz, b_xz):
            return false
    return true
