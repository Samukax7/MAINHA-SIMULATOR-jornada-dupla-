extends Node3D
## Lista 4 T2.8 — cutscene da pracinha no sabado (~15h):
## criancas olhando e correndo (IDEIA DEFINIDA do Lukas,
## 2026-12-28). Sabado comeca igual (rotina da manha); a
## tarde a mae leva o filho pra brincar, as criancas que ja
## estao la ficam olhando e correm/fogem assustadas, a mae
## brinca sozinha com o filho e volta. Estranho, sem revelar
## nada — pode parecer ate bullying pra quem nao sabe. Este
## modulo NAO explica o plot, nao canoniza causa nenhuma,
## nao expoe o misterio e nao dispara final por si so:
## criancas assustadas, nao crueis (nao falam, nao riem, nao
## apontam); a mae acredita na propria realidade e le tudo
## como coisa comum. Sem HUD de pistas.
##
## PONTO EM ABERTO do Lukas: o evento se repete igual todo
## sabado, varia ao longo das semanas ou so acontece em
## alguns sabados. Por isso o modulo nasce LIGADO EM
## CAMPANHA (CAMPANHA_APROVADO=true desde a conclusao
## Lista 4 2026-12-29; antes inerte, padrao T2.5): nada
## dispara sozinho; A/B dev forca com "dev_forcar" no ctx.
## Ligar em campanha = decisao dele sobre repeticao +
## leitura aprovada em playtest, nao deste modulo.
##
## Reusa o que ja existe: pracinha e as criancas menino/
## menina Mixamo sao do K9 (pracinha.gd, GLB decimado com
## actions compartilhadas). Se o supervisor nao entregar as
## criancas nos atores, o modulo acha as da pracinha pelo
## grupo "criancas_pracinha", pausa o ambiente dela
## (pausar_criancas) durante a cena e retoma no fim — sem
## fiacao nova fora daqui. Animacao por estado: brincando
## idle, olhando/longe nervously_look_around (a outra
## wiping_sweat), fuga run_look_back virada p/ onde corre.
## O disparo/convite das 15h ja e do
## K8 (semana_rotina.gd + _poll_semana na logica_dia): aqui
## so a cena, com o mesmo gate (sabado, 15:00-17:00, 1x/dia)
## conferido de novo na porta, sem tocar em logica_dia.gd,
## pracinha.gd nem diretor_cutscene.gd.
##
## Forma: roteiro deterministico puro (amostra_em, sem RNG)
## + maquina de estados fina que interpola a posicao dos
## atores que o supervisor entregar (mae/filho/criancas).
## Pulavel: pular() aplica o estado final na hora (mae e
## filho em casa, rotina retomavel) e emite terminou(true)
## uma unica vez — mesmo estado final do fim natural.
## cancelar() e outra coisa: sair no meio sem concluir
## (restaura as posicoes de antes, sem sinal, sem estado
## final), p/ menu/troca de cena nao deixar ator largado.
## Custo: inativo = 0 draw call, 0 _process, 0 no criado;
## ativo = so aritmetica por frame nos atores existentes.
##
## Fiacao do supervisor (quando o Lukas aprovar; nenhum
## arquivo deste modulo precisa mudar):
##   const Cena := preload(
##       "res://cutscene_pracinha_sabado.gd")
##   _cena_pracinha = Cena.criar(self)
##   # sabado ~15h, no lugar/complemento do convite K8,
##   # com relogio/input/camera travados pelo diretor:
##   var ok = _cena_pracinha.disparar({
##       "dia": logica.dia, "hora_min": logica.hora_min,
##       "ja_disparou_hoje": ja_foi_hoje,
##       "final_ativo": final_rodando,
##       "cena_ativa": diretor.rodando(),
##       "atores": {"mae": _jogador, "filho": _filho,
##           "criancas": criancas_da_pracinha},
##       "pos_casa_mae": porta_de_casa,
##       "pos_casa_filho": porta_de_casa + Vector3(0.6,0,0)})
##   _cena_pracinha.terminou.connect(_retomar_rotina)
##   _cena_pracinha.fala.connect(_mostrar_balao)  # opcional
## Atencao na integracao: as criancas sao animadas pelo
## atualizar() da pracinha (K9) — durante a cena este
## modulo pausa esse ambiente (senao os dois escrevem a
## posicao delas) e retoma no terminou/cancelar. O modulo
## nao sabe de estresse, conta, desenho nem final: quem
## chama decide quando, e final ativo bloqueia o disparo.

signal terminou(pulada: bool)
signal fase_mudou(fase: String)
signal fala(quem: String, texto: String)

## Gate de campanha: false enquanto repeticao/variacao
## semanal for PONTO EM ABERTO e a leitura nao for aprovada
## em A/B pelo Lukas. A/B dev usa "dev_forcar" no ctx.
const CAMPANHA_APROVADO := true

## Mesmo gate do K8 (semana_rotina PRACINHA_INICIO/FIM):
## sabado, janela 15:00-17:00 em minutos do dia, 1x/dia.
const JANELA_INICIO := 900.0
const JANELA_FIM := 1020.0

## Geometria copiada de pracinha.gd (K9): centro, balanco e
## posicoes iniciais das 2 criancas. Se a
## pracinha mudar la, atualizar aqui — unico acoplamento.
const CENTRO := Vector3(-4.8, 0.0, 4.0)
const POS_BALANCO := Vector3(-2.35, 0.0, 3.05)
const CRIANCAS_INICIO := [Vector3(-5.6, 0.0, 2.5),
    Vector3(-3.2, 0.0, 4.9)]
## Cantos de fuga dentro da cerca (x -8,5..-1,1; z 1,7..6,3),
## longe do balanco: assustadas e longe, nao encurraladas
## nem fora do mundo. O vaio leste da cerca e z 3,5..4,7.
const CRIANCAS_FUGA := [Vector3(-7.9, 0.0, 5.7),
    Vector3(-7.9, 0.0, 2.2)]
## Fim padrao "casa": logo fora do vaio leste da pracinha.
## O supervisor passa a porta de verdade no ctx; o modulo
## nao inventa posicao dentro da casa.
const POS_CASA_PADRAO := Vector3(-0.4, 0.0, 4.1)

## Roteiro (segundos, deterministico): chegada -> olhar ->
## fuga -> brincar sozinha -> volta -> fecho. Total 36 s,
## pulavel a qualquer momento p/ o mesmo estado final.
const DURACAO := 36.0
const FASES := [
    {"id": "chegada", "ini": 0.0, "fim": 6.0},
    {"id": "olhar", "ini": 6.0, "fim": 11.0},
    {"id": "fuga", "ini": 11.0, "fim": 17.0},
    {"id": "brincar_sozinha", "ini": 17.0, "fim": 27.0},
    {"id": "volta", "ini": 27.0, "fim": 33.0},
    {"id": "fecho", "ini": 33.0, "fim": 36.0},
]
## Falas propostas p/ A/B (leitura inocente completa; as
## criancas nao falam — medo nao e crueldade). A pergunta
## do filho e a resposta comum da mae sao o estranho da
## cena, sem nenhuma explicacao do plot.
const FALAS := [
    {"t": 0.5, "quem": "mae",
        "texto": "Vamos brincar um pouquinho?"},
    {"t": 2.5, "quem": "filho",
        "texto": "Balanço, mãe! Balanço!"},
    {"t": 6.5, "quem": "mae",
        "texto": "Oi! A gente pode brincar também?"},
    {"t": 12.0, "quem": "filho",
        "texto": "Por que eles correram, mãe?"},
    {"t": 14.0, "quem": "mae",
        "texto": "Devem ter ido lanchar, filho. "
            + "Vem, eu te empurro."},
    {"t": 19.0, "quem": "mae",
        "texto": "Segura firme! Até o céu!"},
    {"t": 21.5, "quem": "filho", "texto": "Mais alto!"},
    {"t": 27.5, "quem": "mae",
        "texto": "Tá na hora de voltar, filho."},
]
const FALA_DURACAO := 3.5

var _ativo := false
var _manual := false  # harness/check avancam na mao
var _t := 0.0
var _fase := ""
var _atores := {}
var _pos_casa_mae := POS_CASA_PADRAO
var _pos_casa_filho := POS_CASA_PADRAO + Vector3(0.6, 0, 0)
var _pos_iniciais := {}  # ator -> posicao antes da cena
var _rot_iniciais := {}  # crianca -> rotacao y antes da cena
var _pracinha_dona: Node = null  # p/ pausar/retomar ambiente
var _falas_emitidas := {}
var _estado_final := {"pronto": false}


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node) -> Node:
    var cena = load(
        "res://cutscene_pracinha_sabado.gd").new()
    cena.name = "CutscenePracinhaSabado"
    pai.add_child(cena)
    return cena


func _ready() -> void:
    # pausa normal (menu) congela a cena; finais sao
    # ALWAYS, pracinha nao e final
    process_mode = Node.PROCESS_MODE_PAUSABLE
    set_process(false)  # custo zero ate o primeiro disparo
    set_process_unhandled_input(false)


# ---------- gate de disparo (puro, conferido na porta) ----

## Dia 1 = segunda (K8): sabado e indice 5. Derivado do
## dia salvo, igual a SemanaRotina.eh_sabado, sem depender
## de instancia nenhuma.
static func eh_sabado(dia: int) -> bool:
    return (maxi(dia, 1) - 1) % 7 == 5


## "" se pode disparar; senao o motivo, na ordem em que o
## supervisor deve ler: final/cena em curso primeiro (nunca
## empilhar nem interromper final), depois calendario,
## janela, repeticao do dia e por ultimo o gate de campanha.
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("final_ativo", false)):
        return "final_ativo"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    if not eh_sabado(int(ctx.get("dia", 0))):
        return "nao_sabado"
    var hora := float(ctx.get("hora_min", -1.0))
    if hora < JANELA_INICIO or hora > JANELA_FIM:
        return "fora_janela_15h"
    if bool(ctx.get("ja_disparou_hoje", false)):
        return "ja_disparou_hoje"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_repeticao_em_aberto"
    return ""


static func pode_disparar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- ciclo de vida ----------

## Dispara se o gate deixar; devolve false sem tocar em
## nada se bloqueado ou se ja estiver rodando. Atores sao
## opcionais (sem eles a cena e so roteiro/estado, p/ check
## e p/ o supervisor encenar do jeito dele via amostra_em).
func disparar(ctx: Dictionary) -> bool:
    if _ativo or not pode_disparar(ctx):
        return false
    _atores = (ctx.get("atores", {}) as Dictionary).duplicate()
    if (_atores.get("criancas", []) as Array).is_empty() \
            and is_inside_tree():
        # supervisor nao entregou: usa as criancas da
        # pracinha (grupo do K9), na ordem dos nomes
        var achadas := get_tree().get_nodes_in_group(
            "criancas_pracinha")
        achadas.sort_custom(func(a, b):
            return String(a.name) < String(b.name))
        if not achadas.is_empty():
            _atores["criancas"] = achadas
    var criancas_ator: Array = _atores.get("criancas", [])
    _pracinha_dona = null
    if not criancas_ator.is_empty() \
            and criancas_ator[0] is Node:
        var pai = (criancas_ator[0] as Node).get_parent()
        if pai and pai.has_method("pausar_criancas"):
            _pracinha_dona = pai
            pai.pausar_criancas(true)
    _pos_casa_mae = ctx.get("pos_casa_mae", POS_CASA_PADRAO)
    _pos_casa_filho = ctx.get("pos_casa_filho",
        _pos_casa_mae + Vector3(0.6, 0, 0))
    _pos_iniciais.clear()
    for chave in ["mae", "filho"]:
        var no = _atores.get(chave)
        if no is Node3D:
            _pos_iniciais[chave] = (no as Node3D).position
    var criancas: Array = _atores.get("criancas", [])
    _rot_iniciais.clear()
    for i in criancas.size():
        if criancas[i] is Node3D:
            _pos_iniciais["crianca_%d" % i] = \
                (criancas[i] as Node3D).position
            _rot_iniciais["crianca_%d" % i] = \
                (criancas[i] as Node3D).rotation.y
    _t = 0.0
    _fase = ""
    _falas_emitidas.clear()
    _estado_final = {"pronto": false}
    _ativo = true
    _aplicar(amostra_em(0.0, _pos_casa_mae, _pos_casa_filho))
    set_process(not _manual)
    set_process_unhandled_input(not _manual)
    return true


## Pula p/ o estado final correto (mae e filho em casa,
## rotina retomavel) e emite terminou(true) uma vez.
## Sem cena rodando, devolve false e nao emite nada.
func pular() -> bool:
    if not _ativo:
        return false
    _concluir(true)
    return true


## Sai no meio SEM concluir: restaura as posicoes de antes
## da cena, sem sinal e sem estado final (menu/troca de
## cena). Nao e pular: quem cancela nao "foi a pracinha".
func cancelar() -> void:
    if not _ativo:
        return
    _ativo = false
    set_process(false)
    set_process_unhandled_input(false)
    for chave in ["mae", "filho"]:
        var no = _atores.get(chave)
        if no is Node3D and _pos_iniciais.has(chave):
            (no as Node3D).position = _pos_iniciais[chave]
    var criancas: Array = _atores.get("criancas", [])
    for i in criancas.size():
        var chave := "crianca_%d" % i
        if criancas[i] is Node3D \
                and _pos_iniciais.has(chave):
            (criancas[i] as Node3D).position = \
                _pos_iniciais[chave]
            (criancas[i] as Node3D).rotation.y = \
                float(_rot_iniciais.get(chave, 0.0))
            _tocar_crianca(criancas[i], "idle")
    _retomar_pracinha()
    _estado_final = {"pronto": false}


## Limpa p/ campanha nova/CONTINUAR sem se liberar:
## iniciar_campanha() chama encerrar() e o modulo TEM
## que sobreviver p/ o sabado da campanha nova (bug
## auditoria 2026-12-29: queue_free aqui matava a cena
## em campanha nova). Dono do queue_free e quem criou.
func encerrar() -> void:
    cancelar()
    _t = 0.0
    _fase = ""
    _atores.clear()
    _pos_iniciais.clear()
    _rot_iniciais.clear()
    _falas_emitidas.clear()
    _estado_final = {"pronto": false}


## Harness de captura/check: avancar na mao via atualizar().
func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)
    set_process_unhandled_input(_ativo and not _manual)


## Skip do jogador (apos 1 s, p/ nao pular no clique que
## disparou): mesmo estado final do fim natural.
func _unhandled_input(event: InputEvent) -> void:
    if not _ativo or _t < 1.0:
        return
    if event.is_action_pressed("ui_accept") \
            or event.is_action_pressed("ui_cancel") \
            or (event is InputEventMouseButton
                and (event as InputEventMouseButton).pressed):
        pular()


func _process(delta: float) -> void:
    atualizar(delta)


## Avanca o roteiro; no fim aplica o estado final, desliga
## o _process e emite terminou(false) uma unica vez.
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    _t += maxf(delta, 0.0)
    if _t >= DURACAO:
        _concluir(false)
        return
    _aplicar(amostra_em(_t, _pos_casa_mae, _pos_casa_filho))


func rodando() -> bool:
    return _ativo


func estado() -> Dictionary:
    var amostra := amostra_em(_t, _pos_casa_mae,
        _pos_casa_filho) if _ativo else {}
    return {
        "ativo": _ativo, "t": _t, "duracao": DURACAO,
        "fase": amostra.get("fase", _fase),
        "criancas_estado":
            amostra.get("criancas_estado", ""),
        "campanha_aprovado": CAMPANHA_APROVADO,
        "draw_calls": 0,  # modulo nao desenha nada proprio
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


## So vale depois do terminou (natural ou pulado): mae e
## filho em casa, criancas longe na pracinha, rotina
## retomavel, nenhum final disparado pela cena.
func estado_final() -> Dictionary:
    return _estado_final.duplicate()


func _retomar_pracinha() -> void:
    if _pracinha_dona and is_instance_valid(_pracinha_dona):
        _pracinha_dona.pausar_criancas(false)
    _pracinha_dona = null


func _concluir(pulada: bool) -> void:
    _t = DURACAO
    _aplicar(amostra_em(DURACAO, _pos_casa_mae,
        _pos_casa_filho))
    _ativo = false
    set_process(false)
    set_process_unhandled_input(false)
    _retomar_pracinha()
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "mae_em_casa": true, "filho_em_casa": true,
        "pos_mae": _pos_casa_mae,
        "pos_filho": _pos_casa_filho,
        "criancas_longe": true,
        "rotina_retomavel": true,
        "disparou_final": false,
    }
    terminou.emit(pulada)


func _aplicar(amostra: Dictionary) -> void:
    var fase := String(amostra["fase"])
    if fase != _fase:
        _fase = fase
        fase_mudou.emit(fase)
    for chave in ["mae", "filho"]:
        var no = _atores.get(chave)
        if no is Node3D:
            (no as Node3D).position = amostra[chave + "_pos"]
    var criancas: Array = _atores.get("criancas", [])
    var pos_criancas: Array = amostra["criancas_pos"]
    var estado_criancas := String(amostra["criancas_estado"])
    for i in mini(criancas.size(), pos_criancas.size()):
        if criancas[i] is Node3D:
            var no := criancas[i] as Node3D
            no.position = pos_criancas[i]
            no.visible = true
            _encenar_crianca(no, i, estado_criancas,
                amostra["criancas_olham_para"])
    # fala entra uma vez, quando o relogio cruza o t dela
    for i in FALAS.size():
        if _t >= float(FALAS[i]["t"]) \
                and not _falas_emitidas.has(i):
            _falas_emitidas[i] = true
            fala.emit(String(FALAS[i]["quem"]),
                String(FALAS[i]["texto"]))


# ---------- encenacao das criancas (animacao/olhar) ----

## Estado do roteiro -> action Mixamo + p/ onde encara.
## Assustadas, nao crueis: olham nervosas, fogem olhando
## p/ tras, de longe uma enxuga o suor. Sem fala nenhuma.
func _encenar_crianca(no: Node3D, indice: int,
        estado_criancas: String, olham_para: Vector3) -> void:
    var anim := "idle"
    var alvo := olham_para
    match estado_criancas:
        "brincando":
            anim = "idle"
            alvo = CENTRO
        "olhando":
            anim = "nervously_look_around"
        "correndo_assustada":
            anim = "run_look_back"
            var ini: Vector3 = CRIANCAS_INICIO[
                mini(indice, CRIANCAS_INICIO.size() - 1)]
            var fuga: Vector3 = CRIANCAS_FUGA[
                mini(indice, CRIANCAS_FUGA.size() - 1)]
            alvo = no.position + (fuga - ini)
        "longe_olhando":
            anim = "nervously_look_around" if indice == 0 \
                else "wiping_sweat"
        "retomando":
            anim = "idle"
            alvo = CENTRO
    _tocar_crianca(no, anim)
    var dir := alvo - no.position
    dir.y = 0.0
    if dir.length() > 0.05:
        # modelo Mixamo encara +Z no Godot (conferido em
        # foto idle, mesmo yaw da pracinha); giro suave
        var yaw := atan2(dir.x, dir.z)
        no.rotation.y = lerp_angle(no.rotation.y, yaw, 0.35)


func _tocar_crianca(no: Node, anim: String) -> void:
    var pilha: Array = [no]
    while not pilha.is_empty():
        var n: Node = pilha.pop_back()
        pilha.append_array(n.get_children())
        if n is AnimationPlayer:
            var tocador := n as AnimationPlayer
            if tocador.has_animation(anim):
                var a := tocador.get_animation(anim)
                a.loop_mode = Animation.LOOP_LINEAR
                if tocador.current_animation != anim:
                    tocador.play(anim, 0.25)
            return


# ---------- roteiro puro e deterministico ----------

static func fase_em(t: float) -> String:
    for fase in FASES:
        if t < float(fase["fim"]):
            return String(fase["id"])
    return "fecho"


## Amostra do roteiro em t (segundos): posicoes absolutas
## da pracinha, estado das criancas, fala ativa e acao da
## mae. Mesma entrada, mesma saida, sem RNG nem estado —
## repetir igual ou variar entre semanas e PONTO EM ABERTO
## do Lukas; hoje e uma versao so, p/ A/B.
static func amostra_em(t: float,
        pos_casa_mae := POS_CASA_PADRAO,
        pos_casa_filho := POS_CASA_PADRAO
            + Vector3(0.6, 0, 0)) -> Dictionary:
    var tc := clampf(t, 0.0, DURACAO)
    var fase := fase_em(tc)
    # pontos de encenacao (balanco e o equipamento da cena:
    # filho no assento, mae atras empurrando)
    var mae_balanco := POS_BALANCO + Vector3(0.0, 0.0, -0.85)
    var filho_balanco := POS_BALANCO + Vector3(-0.45, 0.0, 0.0)
    var mae_pos := pos_casa_mae
    var filho_pos := pos_casa_filho
    var mae_acao := "parada"
    var criancas_estado := "brincando"
    var u := 0.0
    match fase:
        "chegada":
            u = _suave(tc / 6.0)
            mae_pos = pos_casa_mae.lerp(mae_balanco, u)
            filho_pos = pos_casa_filho.lerp(filho_balanco, u)
            mae_acao = "andando_com_filho"
            # criancas ja estavam la brincando; param e
            # olham quando mae e filho entram (fim da fase)
            criancas_estado = "brincando" if tc < 4.5 \
                else "olhando"
        "olhar":
            mae_pos = mae_balanco
            filho_pos = filho_balanco
            mae_acao = "acenando"
            criancas_estado = "olhando"
        "fuga":
            mae_pos = mae_balanco
            filho_pos = filho_balanco
            mae_acao = "parada_olhando"
            criancas_estado = "correndo_assustada"
        "brincar_sozinha":
            mae_pos = mae_balanco
            # balanco oscila de leve, deterministico
            var osc := sin((tc - 17.0) * 2.2) * 0.28
            filho_pos = filho_balanco + Vector3(0.0, 0.0, osc)
            mae_acao = "empurrando_balanco"
            criancas_estado = "longe_olhando"
        "volta":
            u = _suave((tc - 27.0) / 6.0)
            mae_pos = mae_balanco.lerp(pos_casa_mae, u)
            filho_pos = filho_balanco.lerp(pos_casa_filho, u)
            mae_acao = "andando_com_filho"
            criancas_estado = "longe_olhando"
        "fecho":
            mae_pos = pos_casa_mae
            filho_pos = pos_casa_filho
            mae_acao = "em_casa"
            # so depois que mae e filho saem e que as
            # criancas voltam a se mexer: o detalhe estranho
            criancas_estado = "retomando"
    var criancas_pos: Array = []
    for i in CRIANCAS_INICIO.size():
        var ini: Vector3 = CRIANCAS_INICIO[i]
        var fuga: Vector3 = CRIANCAS_FUGA[i]
        if tc < 11.0:
            criancas_pos.append(ini)
        elif tc < 17.0:
            # correm assustadas p/ longe (rapido no comeco,
            # sem atravessar equipamento: cantos livres)
            criancas_pos.append(ini.lerp(fuga,
                _suave((tc - 11.0) / 6.0)))
        else:
            criancas_pos.append(fuga)
    var fala_mae := ""
    var fala_filho := ""
    for f in FALAS:
        if tc >= float(f["t"]) \
                and tc < float(f["t"]) + FALA_DURACAO:
            if String(f["quem"]) == "mae":
                fala_mae = String(f["texto"])
            else:
                fala_filho = String(f["texto"])
    return {
        "t": tc, "fase": fase,
        "mae_pos": mae_pos, "filho_pos": filho_pos,
        "mae_acao": mae_acao,
        "criancas_pos": criancas_pos,
        "criancas_estado": criancas_estado,
        "criancas_olham_para": mae_pos,
        "fala_mae": fala_mae, "fala_filho": fala_filho,
    }


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)
