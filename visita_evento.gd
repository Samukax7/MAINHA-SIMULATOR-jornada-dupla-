extends Node3D
## Evento aleatorio da campainha (teste, pedido do Lukas
## 2026-12-26): tecla 1 toca a campainha, um NPC aleatorio dos
## 12 do elenco (assets/npcs/) aparece na porta de entrada e o
## aviso vermelho "ATENDA A PORTA" aparece no canto superior
## direito ate a mae atender (abrir a porta e chegar perto).
##
## - Policial, bombeiro e carteiro NAO entram: conversam com a
##   mae na porta (animacao conversa dos dois) e vao embora.
## - Faz-tudo e visitas comuns entram, conversam com a mae,
##   fazem uma ronda pela sala/cozinha, sentam num assento
##   livre (animacao sentar retargetada da mae), levantam e
##   vao embora.
## - Um evento por vez: apertar de novo nao empilha.
## - Paciencia de 25 s esperando na porta; sem atendimento a
##   visita desiste e vai embora (nao trava o jogo).
##
## Fase I (I6): ninguem teleporta mais pra porta. A visita
## nasce na PORTARIA do condominio e vem pelo grafo de nos
## (rota_condominio.gd, AStar3D): profissional pelo corredor
## coberto conversa na porta e volta; faz-tudo idem e so entra
## se o servico pede (tocar_campainha(id, true)); amigo/
## parente atravessa a area comum, entra, ronda, senta e
## volta pra portaria (despawn). Aresta da porta fechada =
## sem rota (espera, nao atravessa), slots reservaveis e
## watchdog anti-travamento no andar. 1 visita por vez e o
## evento da campainha/G7 (NPC sob demanda + biblioteca)
## ficam como estavam; balao e o placeholder existente.

## Correcao 2026-12-27 (Lukas viu a visita atravessando o
## sofa): o ponto de entrada (0,95, 1,05) e o de conversa
## nasciam DENTRO do sofa e a rota ronda->assento cruzava ele
## inteiro. Adaptado ao grafo do condominio (I6): os nos
## porta_dentro/hall/ronda_4 sairam de dentro do sofa (ver
## rota_condominio.gd) e TODO trecho executado -- grafo ou
## direto -- passa por planejar_rota(), que contorna o
## retangulo real do sofa (e da mesa de centro) com margem;
## so o trecho final de sentar entra no sofa, de proposito.
## Outro movel arrastado p/ cima da rota ainda pode ser
## atravessado.

signal visita_chegou(id: String)
signal visita_atendida(id: String)
signal visita_saiu(id: String, motivo: String)

const ELENCO := {
    "policial_m": ["o policial", false, 1.72],
    "policial_f": ["a policial", false, 1.62],
    "bombeiro_m": ["o bombeiro", false, 1.72],
    "bombeiro_f": ["a bombeira", false, 1.62],
    "carteiro_m": ["o carteiro", false, 1.72],
    "carteiro_f": ["a carteira", false, 1.62],
    "faztudo_m": ["o faz-tudo", true, 1.72],
    "faztudo_f": ["a faz-tudo", true, 1.62],
    "visita_m1": ["uma visita", true, 1.72],
    "visita_m2": ["uma visita", true, 1.72],
    "visita_f1": ["uma visita", true, 1.62],
    "visita_f2": ["uma visita", true, 1.62],
}
const ExpressaoFacial := preload("res://expressao_facial.gd")
const RotaCondominio := preload("res://rota_condominio.gd")

# planta (x, y) -> Godot (x, altura, -y), igual ao main.gd
const PORTA_FORA := Vector2(-0.85, 1.05)
## Dentro da porta mas a OESTE do sofa (ele ocupa x 0,61..1,71
## no layout mobiliado): o antigo (0,95, 1,05) era dentro dele.
const PORTA_DENTRO := Vector2(0.32, 1.05)
const SAIDA := Vector2(-3.1, 1.05)
const RONDA := [Vector2(3.55, 0.70), Vector2(3.55, 2.55),
    Vector2(2.10, 3.05), Vector2(0.70, 3.00)]
## Margem ao redor do sofa/mesa de centro na rota (raio do NPC
## + folga p/ nao raspar no braco do sofa).
const MARGEM_ROTA := 0.22
const PACIENCIA := 45.0  # inclui a vinda da portaria (~10 s)
const TEMPO_CONVERSA := 6.0
const TEMPO_SENTADO := 8.0
const VELOCIDADE := 0.95
# velocidade natural do walk do Lukas (medida no apoio do pe):
# masculino 1,03 s/ciclo ~1,40 m/s; feminino 1,0 s ~1,34 m/s.
# O speed_scale casa o ciclo com os 0,95 m/s da ronda, sem
# patinar (0,68 masculino, 0,71 feminino).
const WALK_NATURAL := {"m": 1.40, "f": 1.34}

var escala_tempo := 1.0  # testes aceleram sem mudar o jogo

var _main
var _aviso: Label
var _npc: Node3D
var _tocador: AnimationPlayer
var _expressao: Node
var _id := ""
var _estado := ""  # "" = nenhum evento
var _timer := 0.0
var _rota: Array = []       # Vector3 restantes
var _proxima_fase := ""
var _assento: Dictionary = {}
var _mae_conversando := false
# Fase G (G7): NPC sob demanda -- so o sorteado carrega, em
# segundo plano durante a campainha; animacoes vem da
# biblioteca compartilhada do sexo (animacoes_m/f.glb, dados
# identicos nos 12 GLBs originais), nao embutidas em cada corpo.
var _carregando := false
var _geracao := 0  # invalida spawn apos cancelar/desistir
var _caminho_npc := ""
var _caminho_biblio := ""
var _bibliotecas := {}  # sexo -> AnimationLibrary extraida
# Fase I (I6): grafo do condominio + watchdog + slots
var _grafo = RotaCondominio.new()
var _vigia = RotaCondominio.Vigia.new()
var _no_atual := "portaria_fora"
var _no_destino := ""
var _chegou_porta := false
var _servico := false  # faz-tudo so entra com servico pedido
var _espera_porta := 0.0  # tempo esperando a folha abrir

func B(x: float, y: float, altura: float = 0.0) -> Vector3:
    return Vector3(x, altura, -y)

func setup(main) -> void:
    _main = main
    var camada := CanvasLayer.new()
    camada.name = "AvisoVisita"
    add_child(camada)
    _aviso = Label.new()
    _aviso.text = "ATENDA A PORTA"
    _aviso.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _aviso.position = Vector2(-336, 14)
    _aviso.size = Vector2(320, 44)
    _aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _aviso.add_theme_font_size_override("font_size", 32)
    _aviso.add_theme_color_override("font_color",
        Color(1.0, 0.16, 0.12))
    _aviso.add_theme_color_override("font_shadow_color",
        Color(0, 0, 0, 0.9))
    _aviso.add_theme_constant_override("shadow_offset_x", 2)
    _aviso.add_theme_constant_override("shadow_offset_y", 2)
    _aviso.visible = false
    camada.add_child(_aviso)

func ativo() -> bool:
    return _estado != ""

func estado() -> String:
    return _estado

func npc_id() -> String:
    return _id

func npc_no() -> Node3D:
    return _npc

func aviso_visivel() -> bool:
    return _aviso != null and _aviso.visible

func entra_na_casa() -> bool:
    if _id == "" or not bool(ELENCO[_id][1]):
        return false
    # faz-tudo atende o condominio; entra so se o servico pede
    if _id.begins_with("faztudo") and not _servico:
        return false
    return true


func chegou_porta() -> bool:
    return _chegou_porta


func no_atual() -> String:
    return _no_atual

## Assento que a visita escolheu/esta usando, ou "".
## Guardas de mover movel, filho e layout leem daqui
## (Correcoes B4/C1: ninguem senta sobreposto).
func assento_reservado() -> String:
    if not ativo() or _assento.is_empty():
        return ""
    return String(_assento.get("id", ""))

## Toca a campainha e spawna a visita (aleatoria, ou forcada
## p/ teste/logica). Retorna false se ja ha evento em curso.
func _sexo() -> String:
    return "f" if _id.ends_with("_f") or _id.ends_with("f1") \
        or _id.ends_with("f2") else "m"


func tocar_campainha(id_forcado := "",
        servico_pedido := false) -> bool:
    if ativo():
        _main._avisar("Já tem visita — atenda a porta primeiro")
        return false
    _id = id_forcado if ELENCO.has(id_forcado) \
        else ELENCO.keys()[randi() % ELENCO.size()]
    _servico = servico_pedido
    _chegou_porta = false
    _dica_porta_dada = false
    _extensoes_porta = 0
    _no_atual = "portaria_fora"
    _vigia.reiniciar()
    _grafo.reservar("porta", _id, PACIENCIA)
    _estado = "esperando"
    _timer = PACIENCIA / escala_tempo
    _aviso.visible = true
    Audio.campainha()  # interfone da portaria; toca de novo na porta
    _main._avisar("Campainha! %s chegou na portaria" % _nome())
    visita_chegou.emit(_id)
    # G7: corpo + biblioteca do sexo em segundo plano; a
    # paciencia ja corre e o atendimento espera o spawn
    _geracao += 1
    _caminho_npc = "res://assets/npcs/" + _id + ".glb"
    _caminho_biblio = "res://assets/npcs/animacoes_" \
        + _sexo() + ".glb"
    _carregando = true
    var erro := ResourceLoader.load_threaded_request(_caminho_npc)
    if not _bibliotecas.has(_sexo()):
        erro = ResourceLoader.load_threaded_request(
            _caminho_biblio) if erro == OK else erro
    if erro != OK:
        _carregar_sincrono(_geracao)
    return true


func _carregar_sincrono(geracao: int) -> void:
    var cena: PackedScene = load(_caminho_npc)
    var biblio: PackedScene = null
    if not _bibliotecas.has(_sexo()):
        biblio = load(_caminho_biblio)
    _spawnar(cena, biblio, geracao)


func _verificar_carga(delta: float) -> void:
    _timer -= delta
    if _timer <= 0.0:
        _aviso.visible = false
        _main._avisar("Ninguém atendeu — %s foi embora" % _nome())
        _encerrar("desistiu")
        return
    var pronto := ResourceLoader.load_threaded_get_status(
        _caminho_npc) == ResourceLoader.THREAD_LOAD_LOADED
    if pronto and not _bibliotecas.has(_sexo()):
        pronto = ResourceLoader.load_threaded_get_status(
            _caminho_biblio) == ResourceLoader.THREAD_LOAD_LOADED
    if not pronto:
        if ResourceLoader.load_threaded_get_status(_caminho_npc) \
                == ResourceLoader.THREAD_LOAD_FAILED \
                or (not _bibliotecas.has(_sexo())
                and ResourceLoader.load_threaded_get_status(
                    _caminho_biblio)
                == ResourceLoader.THREAD_LOAD_FAILED):
            _carregar_sincrono(_geracao)
        return
    var cena: PackedScene = ResourceLoader.load_threaded_get(
        _caminho_npc)
    var biblio: PackedScene = null
    if not _bibliotecas.has(_sexo()):
        biblio = ResourceLoader.load_threaded_get(_caminho_biblio)
    _spawnar(cena, biblio, _geracao)


func _spawnar(cena: PackedScene, biblio: PackedScene,
        geracao: int) -> void:
    if geracao != _geracao or not ativo():
        return  # cancelou/desistiu durante a carga
    _carregando = false
    if cena == null:
        _encerrar("erro")
        return
    if biblio != null and not _bibliotecas.has(_sexo()):
        _extrair_biblioteca(biblio, _sexo())
    _npc = cena.instantiate()
    _npc.name = "Visita_" + _id
    add_child(_npc)
    # nasce na portaria e vem pelo grafo (I6); amigo/parente
    # atravessa a area comum, profissional vem pelo corredor
    _npc.global_position = _grafo.posicao("portaria_fora")
    _encarar(_grafo.posicao("portaria"))
    _tocador = preparar_npc(_npc, _id)
    var via_area: bool = _id.begins_with("visita")
    _ir_para_rota(_grafo.rota_chegada(via_area),
        "chegou_porta", "porta_fora")
    _estado = "esperando"  # paciencia corre durante a vinda
    _expressao = ExpressaoFacial.new()
    _expressao.name = "Expressao"
    _expressao.mapa_colunas = {"neutra": 0, "feliz": 1,
        "preocupada": 2, "brava": 3, "piscando": 4}
    var sem_piscar: Array[StringName] = [&"piscando"]
    _expressao.sem_piscar = sem_piscar
    _expressao.caminho_modelo = NodePath("..")
    _npc.add_child(_expressao)


## Extrai a biblioteca de animacoes do GLB do sexo reescrevendo
## os caminhos das trilhas. A biblioteca nao tem malha com skin,
## entao a Godot importa os ossos como Node3D em hierarquia e as
## trilhas nascem "Rig_Mixamo_Lukas/mixamorig_Hips/..." -- nos
## corpos (Skeleton3D) esse caminho nao resolve e o NPC congela
## na pose de descanso. A trilha certa pro corpo e
## "Rig_Mixamo_Lukas/Skeleton3D:mixamorig_Hips" (ultimo nome do
## caminho = osso); os valores sao os mesmos TRS locais.
func _extrair_biblioteca(biblio: PackedScene, sexo: String) -> void:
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
        var animacao: Animation = origem.get_animation(nome) \
            .duplicate()
        for t in animacao.get_track_count():
            var caminho: NodePath = animacao.track_get_path(t)
            var osso: String = String(
                caminho.get_name(caminho.get_name_count() - 1))
            animacao.track_set_path(t, NodePath(
                "Rig_Mixamo_Lukas/Skeleton3D:" + osso))
        biblioteca.add_animation(nome, animacao)
    _bibliotecas[sexo] = biblioteca
    instancia.free()


## G7: anexa a biblioteca compartilhada do sexo a um corpo de
## NPC instanciado (carrega sincrono se ainda nao extraida).
## Usado no spawn e pela suite (12 validados). Devolve o tocador.
func preparar_npc(npc: Node, id: String) -> AnimationPlayer:
    var sexo := "f" if id.ends_with("_f") or id.ends_with("f1") \
        or id.ends_with("f2") else "m"
    if not _bibliotecas.has(sexo):
        var biblio: PackedScene = load(
            "res://assets/npcs/animacoes_" + sexo + ".glb")
        if biblio:
            _extrair_biblioteca(biblio, sexo)
    var tocador := _achar_tocador(npc)
    if tocador == null:
        tocador = AnimationPlayer.new()
        tocador.name = "AnimationPlayer"
        npc.add_child(tocador)
    if _bibliotecas.has(sexo):
        if tocador.has_animation_library(""):
            tocador.remove_animation_library("")
        tocador.add_animation_library("", _bibliotecas[sexo])
    return tocador


func _nome() -> String:
    return String(ELENCO[_id][0])

func _achar_tocador(raiz: Node) -> AnimationPlayer:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            return no
        pilha.append_array(no.get_children())
    return null

func _tocar(nome: StringName) -> bool:
    if _tocador == null or not _tocador.has_animation(nome):
        return false
    _tocador.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
    if nome == &"walk":
        var sexo := "f" if _id.ends_with("_f") \
            or _id.ends_with("f1") or _id.ends_with("f2") else "m"
        _tocador.speed_scale = VELOCIDADE * escala_tempo \
            / float(WALK_NATURAL[sexo])
    else:
        _tocador.speed_scale = 1.0
    _tocador.play(nome, 0.25)
    return true

func _encarar(alvo: Vector3) -> void:
    if _npc == null:
        return
    var d := alvo - _npc.global_position
    d.y = 0.0
    if d.length() > 0.01:
        # modelo do NPC encara +Z local (GLB do elenco)
        _npc.rotation.y = atan2(d.x, d.z)

func _porta_aberta() -> bool:
    return bool(_main._portas["entrada"]["aberta"])

## Confirmacao do atendimento (2026-12-28, Lukas: as vezes
## o jogo nao identificava a porta aberta). Antes era so
## aberta + retangulo fixo x(-1,2..1,9)/y(0,15..1,95): mae
## que abria e ficava em x >= 1,9, fora da faixa ou do lado
## de fora nunca confirmava, e dentro do retangulo de
## costas confirmava falso. Agora o NPC confere: porta
## aberta E mae perto DELE (distancia) E de frente pra ele
## (angulo), e ele de frente pra ela. Colada nele (< 1,1 m)
## a frente nao importa. Funcao pura p/ check isolado.
const DIST_CONFIRMA := 2.6
const DIST_COLADA := 1.1
const COS_FRENTE_MAE := 0.35  # ~69 graus do eixo da visita
const COS_FRENTE_NPC := 0.2

static func confirma_atendimento(porta_aberta: bool,
        npc_pos: Vector3, npc_frente: Vector3,
        mae_pos: Vector3, mae_frente: Vector3) -> bool:
    if not porta_aberta:
        return false
    var d := mae_pos - npc_pos
    d.y = 0.0
    var dist := d.length()
    if dist > DIST_CONFIRMA:
        return false
    if dist < DIST_COLADA:
        return true
    var dir := d / dist
    var frente_mae := Vector3(mae_frente.x, 0.0, mae_frente.z)
    var frente_npc := Vector3(npc_frente.x, 0.0, npc_frente.z)
    if frente_mae.length() < 0.01 or frente_npc.length() < 0.01:
        return false
    return frente_mae.normalized().dot(-dir) > COS_FRENTE_MAE \
        and frente_npc.normalized().dot(dir) > COS_FRENTE_NPC

func _mae_confirmou() -> bool:
    if _npc == null:
        return false
    var jogador = _main._jogador
    # modelo do NPC encara +Z local; a mae, -Z (camera/corpo)
    var frente_npc := Vector3(sin(_npc.rotation.y), 0.0,
        cos(_npc.rotation.y))
    var frente_mae: Vector3 = \
        -jogador.global_transform.basis.z
    return confirma_atendimento(_porta_aberta(),
        _npc.global_position, frente_npc,
        jogador.global_position, frente_mae)

## Quase la: porta aberta e mae perto, mas sem confirmar
## (de costas/longe do eixo) -- dica 1x + folego curto e
## limitado na paciencia, sem esperar pra sempre.
var _dica_porta_dada := false
var _extensoes_porta := 0

func _quase_atendendo() -> bool:
    if _npc == null or not _porta_aberta():
        return false
    var d: Vector3 = _main._jogador.global_position \
        - _npc.global_position
    d.y = 0.0
    return d.length() < 3.5

var _tempo_espera := 1.0  # G2: decisao na porta 10x/s


func _process(delta: float) -> void:
    if not ativo():
        return
    if _carregando:
        _verificar_carga(delta)
        return
    if _npc == null:
        return
    match _estado:
        "esperando":
            if not _chegou_porta:
                _andar(delta)  # vindo da portaria pelo grafo
            else:
                _tempo_espera += delta
                if _tempo_espera >= 0.1:
                    _tempo_espera = 0.0
                    if _mae_confirmou():
                        _atender()
                        return
                    if _quase_atendendo():
                        if not _dica_porta_dada:
                            _dica_porta_dada = true
                            _main._avisar("A visita está aí — "
                                + "chegue perto e fique de "
                                + "frente pra ela")
                        # folego suave, no maximo 2x: quem
                        # abriu e esta perto nao perde a visita
                        # por angulo, mas ninguem espera pra
                        # sempre (paciencia continua o teto)
                        if _timer < 8.0 \
                                and _extensoes_porta < 2:
                            _extensoes_porta += 1
                            _timer = 8.0
            _timer -= delta
            if _timer <= 0.0 and _estado == "esperando":
                _aviso.visible = false
                _main._avisar("Ninguém atendeu — %s foi embora"
                    % _nome())
                if _expressao:
                    _expressao.set_expressao(&"preocupada")
                _voltar_portaria("desistiu")
        "levantando":
            pass  # tween de levantar chama a saida
        "conversa_porta", "conversa_dentro", "sentado", \
                "espera_assento":
            _timer -= delta
            if _timer <= 0.0:
                _avancar()
        _:
            _andar(delta)

func _atender() -> void:
    _aviso.visible = false
    visita_atendida.emit(_id)
    if _expressao:
        _expressao.set_expressao(
            &"feliz" if entra_na_casa() else &"neutra")
    if entra_na_casa():
        _main._avisar("%s entrou" % _nome().capitalize())
        _grafo.definir_porta_aberta(_porta_aberta())
        var rota := _grafo.caminho("porta_fora", "hall")
        var destino := _ponto_conversa()
        rota.append(B(destino.x, destino.y))
        _ir_para_rota(rota, "conversa_dentro", "hall")
    else:
        _main._avisar("%s conversa na porta e já vai"
            % _nome().capitalize())
        _comecar_conversa("conversa_porta")

func _ponto_conversa() -> Vector2:
    var p: Vector3 = _main._jogador.global_position
    var planta := Vector2(p.x, -p.z)
    # mae na sala/cozinha: visita para a ~1 m dela; mae longe
    # (quartos/banheiro): conversa no hall de entrada
    if planta.x > 0.2 and planta.x < 4.4 and planta.y > 0.2 \
            and planta.y < 5.8:
        var ponto := planta + Vector2(-0.95, 0.0)
        ponto.x = clampf(ponto.x, 0.55, 4.1)
        ponto.y = clampf(ponto.y, 0.45, 5.5)
        # mae perto da porta: o ponto caia dentro do sofa;
        # conversa e na sala, na frente dele (lado da TV)
        return _fora_do_sofa(ponto)
    return _fora_do_sofa(Vector2(1.65, 1.05))

func _comecar_conversa(estado_conversa: String) -> void:
    _estado = estado_conversa
    _timer = TEMPO_CONVERSA / escala_tempo
    _encarar(_main._jogador.global_position)
    # balao placeholder existente (a logica sobrescreve com o
    # dela quando o dia esta ativo; sem dialogo definitivo)
    var fase_a = _main.get("_fase_a")
    if fase_a and fase_a.has_method("mostrar_fala"):
        fase_a.mostrar_fala(_npc, "…", TEMPO_CONVERSA, 1.95)
    Conversa.tocar(_npc)
    _mae_conversando = _main._mae_livre_para_acao() \
        and Conversa.tocar(_main._jogador)

func _parar_conversa() -> void:
    Conversa.parar(_npc)
    if _mae_conversando:
        Conversa.parar(_main._jogador)
        _mae_conversando = false

func _ir_para(pontos: Array, proxima_fase: String,
        destino_no_sofa := false) -> void:
    _rota.clear()
    var de := Vector2(_npc.global_position.x,
        -_npc.global_position.z)
    for i in pontos.size():
        var para: Vector2 = pontos[i]
        var ultimo := i == pontos.size() - 1
        for p in planejar_rota(de, para,
                destino_no_sofa and ultimo):
            _rota.append(B(p.x, p.y))
        de = para
    _proxima_fase = proxima_fase
    _estado = "andando"
    _tocar(&"walk")


## Rota atual planejada (planta), p/ teste de regressao.
func rota_planejada_atual() -> Array:
    var pontos: Array = []
    for p in _rota:
        pontos.append(Vector2(p.x, -p.z))
    return pontos


# ---------- desvio do sofa (e da mesa de centro) ----------

## Retangulos-obstaculo em coordenadas Godot XZ (Vector2(x,z)):
## {centro, eixo_u, eixo_v, meia} da peca colocada, ou {}.
func _retangulo_peca(id: String) -> Dictionary:
    if _main == null or not _main._pecas.has(id) \
            or not _main._pecas[id]["colocada"]:
        return {}
    var no: Node3D = _main._pecas[id]["no"]
    var cantos: Array = _main._cantos_peca(id,
        no.global_position, float(_main._pecas[id]["yaw"]))
    var centro := Vector2.ZERO
    for c in cantos:
        centro += c
    centro /= cantos.size()
    var aresta_u: Vector2 = cantos[1] - cantos[0]
    var aresta_v: Vector2 = cantos[3] - cantos[0]
    return {"centro": centro,
        "eixo_u": aresta_u.normalized(),
        "eixo_v": aresta_v.normalized(),
        "meia": Vector2(aresta_u.length() * 0.5,
            aresta_v.length() * 0.5)}


var _caixa_brinquedos: Node3D

func _obstaculos_rota() -> Array:
    var lista: Array = []
    # mesa de jantar tambem: sem ela a rota p/ a cadeira (ou
    # vinda da cozinha) cortava pelo tampo; o teste do bugfix
    # ja cobrava isso, o planejador e que nao sabia
    for id in ["sofa", "mesa_centro", "mesa_jantar"]:
        var r := _retangulo_peca(id)
        if not r.is_empty():
            lista.append(r)
    # caixa de brinquedos (Onda 3, canto oeste da sala, planta
    # 0,62/3,30): fora de _pecas, mas bem no caminho porta ->
    # ponta norte do sofa -> cadeira; sem ela a visita passava
    # por dentro da caixa. Meia menor que o visual (sem as
    # abas): o vao entre a ponta do sofa e a caixa e de 0,42 e
    # com a margem cheia o corredor selava e a rota caia no
    # direto atravessando o sofa
    if _caixa_brinquedos == null and _main != null:
        _caixa_brinquedos = _main.find_child(
            "CaixaBrinquedos", true, false) as Node3D
    if _caixa_brinquedos != null:
        var c := _caixa_brinquedos.global_position
        lista.append({"centro": Vector2(c.x, c.z),
            "eixo_u": Vector2.RIGHT, "eixo_v": Vector2.DOWN,
            "meia": Vector2(0.32, 0.16)})
    return lista


func _local_retangulo(r: Dictionary, p_xz: Vector2) -> Vector2:
    var d: Vector2 = p_xz - r["centro"]
    return Vector2(d.dot(r["eixo_u"]), d.dot(r["eixo_v"]))


func _dentro_retangulo(r: Dictionary, p_xz: Vector2,
        margem: float) -> bool:
    var local := _local_retangulo(r, p_xz)
    var meia: Vector2 = r["meia"] + Vector2(margem, margem)
    return absf(local.x) < meia.x and absf(local.y) < meia.y


## Ponto de conversa fora do sofa: se caiu dentro, empurra p/
## frente dele (eixo_u +, lado da TV) com folga p/ conversar.
func _fora_do_sofa(ponto_planta: Vector2) -> Vector2:
    var r := _retangulo_peca("sofa")
    if r.is_empty():
        return ponto_planta
    var p_xz := Vector2(ponto_planta.x, -ponto_planta.y)
    if not _dentro_retangulo(r, p_xz, 0.05):
        return ponto_planta
    var local := _local_retangulo(r, p_xz)
    var meia: Vector2 = r["meia"]
    local.x = meia.x + 0.42
    local.y = clampf(local.y, -meia.y, meia.y)
    var fora: Vector2 = r["centro"] + r["eixo_u"] * local.x \
        + r["eixo_v"] * local.y
    return Vector2(clampf(fora.x, 0.35, 4.1),
        clampf(-fora.y, 0.45, 5.5))


## O segmento cruza o interior do retangulo expandido?
## Encostar na borda (contornar pelo canto) nao conta.
func _segmento_cruza(r: Dictionary, a_xz: Vector2,
        b_xz: Vector2) -> bool:
    var meia: Vector2 = r["meia"] \
        + Vector2(MARGEM_ROTA, MARGEM_ROTA) \
        - Vector2(0.01, 0.01)
    var a := _local_retangulo(r, a_xz)
    var b := _local_retangulo(r, b_xz)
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


func _segmento_livre(a_xz: Vector2, b_xz: Vector2,
        obstaculos: Array) -> bool:
    for r in obstaculos:
        if _segmento_cruza(r, a_xz, b_xz):
            return false
    return true


## Portal de saida/entrada da margem: projecao do ponto na
## borda mais perto do retangulo expandido.
func _portal(r: Dictionary, p_xz: Vector2) -> Vector2:
    var local := _local_retangulo(r, p_xz)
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


## Planeja de->para (planta) contornando sofa/mesa de centro:
## grafo pequeno (origem, destino e cantos expandidos dos
## obstaculos) com Dijkstra; aresta so se nao cruza interior.
## destino_no_sofa: trecho final direto (sentar no sofa).
func planejar_rota(de_planta: Vector2, para_planta: Vector2,
        destino_no_sofa := false) -> Array:
    var obstaculos := _obstaculos_rota()
    if obstaculos.is_empty() or destino_no_sofa:
        return [para_planta]
    var de := Vector2(de_planta.x, -de_planta.y)
    var para := Vector2(para_planta.x, -para_planta.y)
    var prefixo: Array = []  # portais de saida da margem
    var sufixo: Array = []
    for r in obstaculos:
        if _dentro_retangulo(r, de, MARGEM_ROTA) \
                and not _dentro_retangulo(r, de, 0.0):
            de = _portal(r, de)
            prefixo.append(de)
        if _dentro_retangulo(r, para, MARGEM_ROTA) \
                and not _dentro_retangulo(r, para, 0.0):
            sufixo.append(para)
            para = _portal(r, para)
    if _segmento_livre(de, para, obstaculos):
        var direta: Array = []
        for p in prefixo + [para] + sufixo:
            direta.append(Vector2(p.x, -p.y))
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
                # canto fora da area andavel (ex.: espremido
                # entre o sofa e a parede sul) nao vira rota
                var planta := Vector2(canto.x, -canto.y)
                if planta.x > -3.2 and planta.x < 0.0:
                    pass  # exterior, caminho da porta
                elif planta.x < 0.25 or planta.y < 0.25 \
                        or planta.x > 4.45 or planta.y > 5.9:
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
            if not _segmento_livre(nos[u], nos[v], obstaculos):
                continue
            var nd: float = dist[u] \
                + (nos[u] as Vector2).distance_to(nos[v])
            if nd < dist[v]:
                dist[v] = nd
                anterior[v] = u
    if anterior[1] == -1:
        return [para_planta]  # sem desvio possivel: nao trava
    var caminho_xz: Array = []
    var atual := 1
    while atual != -1:
        caminho_xz.push_front(nos[atual])
        atual = anterior[atual]
    caminho_xz.pop_front()  # origem ja e onde ela esta
    var rota: Array = []
    for p in prefixo + caminho_xz + sufixo:
        rota.append(Vector2(p.x, -p.y))
    if rota.is_empty() \
            or (rota[rota.size() - 1] as Vector2) \
                .distance_to(para_planta) > 0.01:
        rota.append(para_planta)
    return rota

## Anda por pontos do grafo (Vector3) ate a proxima fase.
## Expande pontos Vector3 (grafo I6) trecho a trecho pelo
## desvio do sofa/mesa de centro: fora de casa o segmento e
## livre e passa direto; dentro, contorna (2026-12-27).
func _expandir_rota(pontos: Array) -> Array:
    var expandida: Array = []
    if _npc == null:
        return pontos.duplicate()
    var de := Vector2(_npc.global_position.x,
        -_npc.global_position.z)
    for alvo in pontos:
        var para := Vector2((alvo as Vector3).x,
            -(alvo as Vector3).z)
        for q in planejar_rota(de, para):
            expandida.append(B(q.x, q.y))
        de = para
    return expandida


func _ir_para_rota(pontos: Array, proxima_fase: String,
        no_destino := "") -> void:
    _rota = _expandir_rota(pontos)
    _proxima_fase = proxima_fase
    _no_destino = no_destino
    _estado = "andando"
    _vigia.reiniciar()
    _tocar(&"walk")


## Volta pra portaria pelo grafo de onde estiver (desistiu,
## conversa na porta acabou, visita saindo de casa). Planeja
## com a aresta da porta aberta; o _andar espera a folha
## abrir de verdade antes de cruzar.
func _voltar_portaria(proxima_fase: String) -> void:
    _grafo.definir_porta_aberta(true)
    var rota: Array = []
    if _npc and _npc.global_position.distance_to(
            _grafo.posicao(_no_atual)) > 0.35:
        rota.append(_grafo.posicao(_no_atual))
    rota.append_array(_grafo.rota_saida(_no_atual))
    if rota.is_empty():
        _encerrar(proxima_fase)
        return
    _ir_para_rota(rota, proxima_fase, "portaria_fora")


func _andar(delta: float) -> void:
    if _rota.is_empty():
        _avancar()
        return
    var alvo: Vector3 = _rota[0]
    # nao atravessa a porta de entrada fechada: espera (com
    # aviso) ate a mae abrir, entrando ou saindo
    var cruzando := (_npc.global_position.x < 0.0) != (alvo.x < 0.0) \
        and absf(alvo.z + 1.05) < 0.6
    if cruzando and not _porta_aberta():
        _aviso.visible = true
        _tocar(&"idle_visita")
        _vigia.vigiar(_npc.global_position, delta, false)
        # sem travar pra sempre na folha fechada: entrando,
        # desiste e volta pra portaria; saindo, abre a porta
        # ela mesma (visita indo embora abre a porta)
        _espera_porta += delta * escala_tempo
        if _espera_porta > 15.0:
            _espera_porta = 0.0
            if _npc.global_position.x > 0.0:
                _main._alternar_porta("entrada")
            else:
                _main._avisar(
                    "%s desistiu na porta" % _nome())
                _voltar_portaria("desistiu")
        return
    _espera_porta = 0.0
    # watchdog: sem progresso replaneja 1x, depois desiste
    # gracioso (volta pra portaria / encerra fora de casa)
    var veredito: String = _vigia.vigiar(
        _npc.global_position, delta * escala_tempo, true)
    if veredito == "replanejar" and _no_destino != "":
        _grafo.definir_porta_aberta(true)
        var nova := _grafo.caminho(_no_atual, _no_destino)
        if not nova.is_empty():
            _rota = _expandir_rota(nova)
            return
    elif veredito == "desistir":
        if _npc.global_position.x > 0.0:
            _voltar_portaria("fim")
        else:
            _encerrar("desistiu")
        return
    if _aviso.visible and _estado == "andando":
        _aviso.visible = false
        _tocar(&"walk")
    var d := alvo - _npc.global_position
    d.y = 0.0
    var passo := VELOCIDADE * escala_tempo * delta
    if d.length() <= maxf(passo, 0.03):
        _npc.global_position.x = alvo.x
        _npc.global_position.z = alvo.z
        _rota.pop_front()
        for nome in _grafo.NOS:
            if alvo.distance_to(_grafo.NOS[nome]) < 0.05:
                _no_atual = nome
                break
        if _rota.is_empty():
            _avancar()
        return
    var dir := d.normalized()
    _npc.global_position += dir * passo
    var yaw_alvo := atan2(dir.x, dir.z)
    _npc.rotation.y = lerp_angle(_npc.rotation.y, yaw_alvo,
        minf(1.0, delta * 7.0))

## Fim de uma fase: decide a proxima pelo estado/fase guardada.
func _avancar() -> void:
    if OS.get_cmdline_user_args().has("--debug-visita"):
        print("VISITA_DEBUG avancar estado=", _estado,
            " proxima=", _proxima_fase, " pos=",
            _npc.global_position if _npc else Vector3.ZERO)
    match _proxima_fase:
        "chegou_porta":
            _chegou_porta = true
            _no_atual = "porta_fora"
            _estado = "esperando"
            _encarar(B(1.0, 1.05))
            _tocar(&"idle_visita")
            Audio.campainha()  # agora sim, na porta da mae
            _main._avisar("%s está na porta" % _nome().capitalize())
        "conversa_dentro":
            _comecar_conversa("conversa_dentro")
            _proxima_fase = "ronda"
        "ronda":
            _parar_conversa()
            _ir_para_rota(_grafo.rota_ronda(), "sentar",
                "ronda_4")
        "sentar":
            _tentar_sentar()
        "sentado":
            _sentar_agora()
        "levantar":
            _levantar_e_sair()
        "sair":
            if _no_atual in ["porta_fora", "corredor_porta",
                    "corredor_meio", "corredor_oeste", "portaria",
                    "portaria_fora", "area_comum", "banco_area"]:
                _voltar_portaria("fim")
            else:
                _no_atual = "sala_centro"
                _voltar_portaria("fim")
        "desistiu", "fim":
            _encerrar(_proxima_fase)
        _:
            # conversa_porta terminou (timer) ou sentado terminou
            if _estado == "conversa_porta":
                _parar_conversa()
                _voltar_portaria("fim")
            elif _estado == "sentado":
                _proxima_fase = "levantar"
                _avancar()
            elif _estado == "espera_assento":
                _proxima_fase = "sair"
                _avancar()

func _tentar_sentar() -> void:
    if OS.get_cmdline_user_args().has("--debug-visita"):
        print("VISITA_DEBUG assentos=",
            _main.assentos_para_filho().map(
                func(a): return a["id"]),
            " filho_sentado=", _main._filho.sentado_em,
            " gato=", _main._gato.global_position,
            " mae_sentada=", _main._sentado_em,
            " mae=", _main._jogador.global_position,
            " colocadas=", _main._contar_colocadas(),
            " sofa=", _main._pecas["sofa"]["colocada"],
            (_main._pecas["sofa"]["no"] as Node3D).global_position)
    _assento = {}
    # assentos_para_filho ja exclui cadeira do filho com
    # prato servido/chamado e assento do filho em uso/a
    # caminho (Correcao C1)
    for a in _main.assentos_para_filho():
        if _main._filho.sentado_em != a["id"]:
            _assento = a
            break
    if _assento.is_empty() and _main._pecas.has("sofa") \
            and _main._pecas["sofa"]["colocada"] \
            and _main._sentado_em != "sofa" \
            and _main._filho.sentado_em != "sofa" \
            and not (_main._filho.has_method("assento_alvo")
                and _main._filho.assento_alvo() == "sofa"):
        # fallback: sofa livre mesmo com a mae perto da
        # aproximacao (a lista do filho exclui nesse caso)
        var centro: Vector3 = (_main._pecas["sofa"]["no"]
            as Node3D).global_position
        var frente: Vector3 = Basis(Vector3.UP,
            float(_main._pecas["sofa"]["yaw"])) * Vector3.RIGHT
        var posicao_sofa := centro + frente * 0.08
        _assento = {"id": "sofa", "nome": "Sofá",
            "posicao": posicao_sofa,
            "frente": frente, "altura_assento": 0.505,
            "aproximacao": posicao_sofa + frente * 0.62}
    if _assento.is_empty():
        # nenhum assento livre: espera em pe um pouco e vai
        _estado = "espera_assento"
        _proxima_fase = "sair"
        _timer = 4.0 / escala_tempo
        _tocar(&"idle_visita")
        _main._avisar("%s não achou lugar pra sentar" % _nome())
        return
    _grafo.reservar("assento:" + String(_assento["id"]), _id,
        TEMPO_SENTADO + 20.0)
    var posicao: Vector3 = _assento["posicao"]
    var frente: Vector3 = _assento["frente"]
    # aproximacao do assento (assentos_para_filho): cadeira de
    # jantar chega por TRAS (frente e a mesa) -- recalcular
    # posicao+frente punha a visita dentro da mesa de jantar
    var aproximacao: Vector3 = _assento.get("aproximacao",
        posicao + frente * 0.62)
    # aproximacao contorna o sofa; so o passo final senta nele
    _ir_para([Vector2(aproximacao.x, -aproximacao.z),
        Vector2(posicao.x, -posicao.z)], "sentado",
        _assento["id"] == "sofa")
    if OS.get_cmdline_user_args().has("--debug-visita"):
        print("VISITA_DEBUG sentar assento=", _assento["id"],
            " de=", Vector2(_npc.global_position.x,
                -_npc.global_position.z),
            " aproximacao=", Vector2(aproximacao.x,
                -aproximacao.z),
            " posicao=", Vector2(posicao.x, -posicao.z),
            " rota=", rota_planejada_atual(),
            " obstaculos=", _obstaculos_rota())
    _proxima_fase = "sentado"

func _sentar_agora() -> void:
    var frente: Vector3 = _assento["frente"]
    _encarar(_npc.global_position + frente)
    var altura := float(_assento["altura_assento"])
    var contato := 0.285 * float(ELENCO[_id][2]) / 1.60
    _tocar(&"sentar")
    var tween := create_tween()
    tween.tween_property(_npc, "global_position:y",
        maxf(altura - contato, 0.0), 0.9 / escala_tempo) \
        .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _estado = "sentado"
    _proxima_fase = "levantar"
    _timer = TEMPO_SENTADO / escala_tempo
    _main._avisar("%s sentou no %s" % [_nome().capitalize(),
        String(_assento["nome"]).to_lower()])

func _levantar_e_sair() -> void:
    if not _assento.is_empty():
        _grafo.liberar("assento:" + String(_assento["id"]), _id)
    _estado = "levantando"
    _proxima_fase = "sair"
    var frente: Vector3 = _assento.get("frente", Vector3.RIGHT)
    var posicao: Vector3 = _assento.get("posicao",
        _npc.global_position)
    # mesma aproximacao da chegada (cadeira: sai por tras,
    # nao atravessa a mesa de jantar)
    var aproximacao: Vector3 = _assento.get("aproximacao",
        posicao + frente * 0.62)
    _tocar(&"idle_visita")
    var tween := create_tween()
    tween.tween_property(_npc, "global_position:y", 0.0,
        0.6 / escala_tempo)
    tween.tween_callback(func() -> void:
        _ir_para([Vector2(aproximacao.x, -aproximacao.z)],
            "sair"))

func _encerrar(motivo: String) -> void:
    var id := _id
    _geracao += 1  # carga em fundo nao spawna depois
    _carregando = false
    _parar_conversa()
    if _npc:
        _npc.queue_free()
    _npc = null
    _tocador = null
    _expressao = null
    _grafo.liberar("porta", id)
    if not _assento.is_empty():
        _grafo.liberar("assento:" + String(_assento["id"]), id)
    _id = ""
    _estado = ""
    _rota.clear()
    _assento = {}
    _chegou_porta = false
    _servico = false
    _espera_porta = 0.0
    _no_atual = "portaria_fora"
    _no_destino = ""
    _aviso.visible = false
    visita_saiu.emit(id, motivo)

## Segura a fase atual por mais tempo (screenshot/prova).
func segurar(segundos: float) -> void:
    _timer = maxf(_timer, segundos)

## Cancela o evento na hora (testes/limpeza). Sem aviso.
func cancelar() -> void:
    if ativo():
        _encerrar("cancelado")
