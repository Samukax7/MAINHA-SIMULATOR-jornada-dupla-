extends Node3D
## Lista 4 T5.2 — negacao da mae no Final 2 (fala
## definida pelo Lukas, 2026-12-28). Encenacao da
## janela 5-9 s da cutscene T5.0
## (cutscene_final2_verdade.gd): desespero sem aceitar
## nem entender o que esta sendo revelado. A UNICA
## fala e a exata do Lukas; nenhuma fala extra, nada
## explica plot/causa, sem gore, causa nao canonizada.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T2.8/T4.2/T5.0): nada dispara sozinho. A/B dev usa
## "dev_forcar" no ctx, fora do save. Texto/voz,
## expressao e tempo finais sao aprovacao do Lukas:
## as variantes A/B abaixo sao PROPOSTA, nenhuma
## cravada ("A" e so o padrao dev, por alinhar com o
## tempo que a T5.0 ja tem: fala 5,5-9,0 s).
##
## VARIANTES (so celulas que o atlas da mae ja tem —
## expressao_facial.gd COLUNAS_MAE, 11 celulas; NAO
## ha celula "chorando"/"desespero" na mae, achado do
## T4.2 confirmado: o filho tem "chorando", a mae nao):
## - "A" contida: preocupada 5,0-5,5 (ainda nao
##   entende) -> triste 5,5-9,0; legenda entra em
##   fade curto 5,5 s e sai em fade 8,7-9,0; gesto
##   "negar" (animacao reusavel da mae, player.gd
##   GESTOS) 1x aos 5,5 s; tremor leve.
## - "B" desespero: surpresa 5,0-5,3 (susto) ->
##   preocupada 5,3-6,4 -> triste 6,4-9,0; legenda
##   seca aos 5,3 s, cheia ate o corte dos 9,0;
##   gesto "negar" 2x (5,3 e 6,9 s); tremor maior.
## Celula nova "chorando/desespero" (coluna 11 do
## atlas + regenerar manifesto) e opcao futura do
## Lukas, nao pre-requisito: A/B acima nao depende
## dela e nenhum asset novo entra aqui.
##
## LEGENDA SEMPRE (acessibilidade): a legenda e o
## caminho atual e nao depende de voz. Intensidade
## reduzivel (1,0/0,5/0,0) NUNCA apaga nem encurta a
## fala: 0,0 zera tremor e gesto, legenda entra cheia
## e imediata nas duas variantes e a "surpresa" da B
## vira "preocupada" (menos susto); texto, janela e
## duracao ficam identicos. 0,5 mantem so o 1o gesto.
##
## VOZ = HOOK OPCIONAL, PENDENTE: a Helany dublar e
## negociacao NAO confirmada — este modulo nao grava
## nem gera voz e a cena nao bloqueia sem ela. Se um
## dia houver audio aprovado, o supervisor passa
## ctx "voz_stream" (AudioStream, tocado 1x no
## inicio da fala) e/ou ctx "ao_tocar_voz"
## (Callable(texto) -> bool). Sem hook, o registro
## diz voz_confirmada=false, honestamente.
##
## INTEGRACAO (supervisor, quando o Lukas aprovar):
## a T5.0 ja tem label proprio da fala (5,5-9,0) e
## poe "triste" ate a revelacao. P/ nao duplicar
## legenda nem brigar por expressao, o supervisor
## escolhe UM dono na janela 5-9: ou este modulo
## encena (T5.0 sem label/expressao nessa janela) ou
## a T5.0 encena e este modulo fica como proposta.
## Fiacao sugerida (relogio da T5.0 manda):
##   const Negacao := preload("res://negacao_mae.gd")
##   _negacao = Negacao.criar(self)
##   # no disparo da T5.0:
##   _negacao.disparar({"dev_forcar": dev,
##       "variante": "A", "mae": _jogador,
##       "intensidade": intensidade_acessibilidade})
##   # a cada tick da T5.0 (ou _process proprio):
##   _negacao.sincronizar(_final2.estado()["t"])
##   # pular da T5.0 chama tambem _negacao.pular();
##   # encerrar/reset ao sair p/ menu (T5.5).
## Tremor: amostra_em devolve tremor_y p/ quem move a
## mae aplicar (a T5.0 ja soma o dela); este modulo
## so move a mae se ctx "aplicar_tremor"=true
## (standalone/dev), p/ nao somar tremor em dobro.
##
## Deterministico, sem RNG: roteiro puro amostra_em.
## Custo: inativo 0 draw/0 _process; ativo <= 2 draws
## proprios (fundo + legenda) so na janela da fala.

signal comecou
signal fala(quem: String, texto: String)
signal gesto_pedido(nome: String)
signal voz_pedida(texto: String)
signal terminou(pulada: bool)

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar
## texto/voz, expressao e tempo (A/B) e o supervisor
## fiar na T5.0. A/B dev usa "dev_forcar".
const CAMPANHA_APROVADO := true

## Unica fala da cena, texto exato definido pelo
## Lukas. Byte a byte: minusculas, sem pontuacao,
## sem virgula. Nao "corrigir" gramatica aqui.
const FALA_EXATA := "não eu não fiz nada"
## Janela da negacao no relogio da T5.0 (28 s).
const JANELA_INICIO := 5.0
const JANELA_FIM := 9.0
const DURACAO := JANELA_FIM - JANELA_INICIO
## Gesto reusavel da mae (player.gd GESTOS).
const GESTO := "negar"
## Camada da legenda: mesma da cena T5.0 (8), acima
## da lente (2) e da HUD (4), abaixo do preto (9).
const LAYER_LEGENDA := 8
const DELTA_TETO := 1.0

## Tempos por variante (segundos no relogio T5.0).
## Proposta A/B p/ aprovacao do Lukas, nao canon.
const VARIANTES := {
    "A": {"fala_inicio": 5.5, "fala_fim": 9.0,
        "gestos": [5.5], "tremor_amp": 0.006,
        "legenda_fade_in": 0.25, "legenda_fade_out": 0.3},
    "B": {"fala_inicio": 5.3, "fala_fim": 9.0,
        "gestos": [5.3, 6.9], "tremor_amp": 0.010,
        "legenda_fade_in": 0.0, "legenda_fade_out": 0.0},
}

var _ativo := false
var _manual := false
var _ja_terminou := false
var _t := JANELA_INICIO
var _variante := "A"
var _intensidade := 1.0
var _mae: Node
var _aplicar_tremor := false
var _mae_y_base := 0.0
var _expressao_antes := ""
var _expressao_atual := ""
var _expressoes_aplicadas: Array = []
var _piscar_pausado := false
var _fala_emitida := false
var _falas_emitidas := 0
var _gestos_disparados: Array = []
var _gesto_confirmado := false
var _voz_pedida := false
var _voz_confirmada := false
var _hook_voz: Variant = null
var _legenda: Label
var _fundo: ColorRect
var _player_voz: AudioStreamPlayer
var _estado_final := {"pronto": false}


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node) -> Node:
    var cena = load("res://negacao_mae.gd").new()
    cena.name = "NegacaoMae"
    pai.add_child(cena)
    return cena


func _ready() -> void:
    # final roda com a arvore pausada pela leitura:
    # relogio da cena nao congela (inativo = sem _process,
    # pausa normal da rotina nao e afetada)
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process(false)
    var camada := CanvasLayer.new()
    camada.name = "LegendaNegacao"
    camada.layer = LAYER_LEGENDA
    add_child(camada)
    # fundo semitransparente atras da legenda:
    # leitura garantida sobre qualquer enquadramento
    _fundo = ColorRect.new()
    _fundo.name = "FundoLegenda"
    _fundo.color = Color(0, 0, 0, 0.55)
    _fundo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _fundo.position = Vector2(-320, -128)
    _fundo.size = Vector2(640, 68)
    _fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _fundo.visible = false
    camada.add_child(_fundo)
    _legenda = Label.new()
    _legenda.name = "LegendaFala"
    _legenda.text = FALA_EXATA
    _legenda.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _legenda.position = Vector2(-300, -120)
    _legenda.size = Vector2(600, 60)
    _legenda.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _legenda.add_theme_font_size_override("font_size", 36)
    _legenda.add_theme_color_override(
        "font_color", Color(1, 1, 1))
    _legenda.add_theme_color_override(
        "font_shadow_color", Color(0, 0, 0, 0.9))
    _legenda.add_theme_constant_override(
        "shadow_offset_x", 2)
    _legenda.add_theme_constant_override(
        "shadow_offset_y", 2)
    _legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _legenda.visible = false
    camada.add_child(_legenda)
    # voz opcional: player nasce sem stream; sem hook
    # aprovado (Helany pendente) nunca toca nada
    _player_voz = AudioStreamPlayer.new()
    _player_voz.name = "VozNegacao"
    add_child(_player_voz)


# ---------- gate de disparo (puro) ----------

## "" se pode disparar; senao o motivo. Quem confirma
## que e a janela da T5.0 e o supervisor (dev_forcar
## no A/B); este modulo nao le escalada nem relogio
## de campanha e nunca dispara sozinho.
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("ja_rodando", false)):
        return "ja_rodando"
    if bool(ctx.get("ja_terminou", false)):
        return "ja_terminou_sem_reset"
    if String(ctx.get("variante", "A")) not in VARIANTES:
        return "variante_invalida"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_disparar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- ciclo de vida ----------

## Dispara a encenacao no inicio da janela (t=5,0 no
## relogio da T5.0); false sem tocar em nada se
## bloqueado. Mae e opcional (sem ela e roteiro +
## legenda + estado, p/ check/A/B do supervisor).
## ctx: variante "A"/"B", intensidade 0..1, mae,
## aplicar_tremor, pausar_piscar (padrao true: o
## piscar automatico trocaria o rosto p/ a celula
## "piscando" neutra no meio do desespero),
## voz_stream / ao_tocar_voz (hook opcional).
func disparar(ctx: Dictionary) -> bool:
    var gate := ctx.duplicate()
    gate["ja_rodando"] = _ativo
    gate["ja_terminou"] = _ja_terminou
    if not pode_disparar(gate):
        return false
    _variante = String(ctx.get("variante", "A"))
    _intensidade = clampf(
        float(ctx.get("intensidade", 1.0)), 0.0, 1.0)
    _mae = ctx.get("mae") as Node
    _aplicar_tremor = bool(ctx.get("aplicar_tremor", false))
    _hook_voz = ctx.get("ao_tocar_voz")
    var stream = ctx.get("voz_stream")
    _player_voz.stream = stream if stream is AudioStream \
        else null
    _expressao_antes = ""
    _expressao_atual = ""
    _expressoes_aplicadas.clear()
    _piscar_pausado = false
    if _mae:
        if _mae is Node3D:
            _mae_y_base = (_mae as Node3D).position.y
        if _mae.has_method("expressao_atual"):
            _expressao_antes = String(_mae.expressao_atual())
        if bool(ctx.get("pausar_piscar", true)):
            var expr = _mae.get("expressao")
            if expr is Node and expr.has_method(
                    "definir_piscar_ativo"):
                expr.definir_piscar_ativo(false)
                _piscar_pausado = true
    _t = JANELA_INICIO
    _fala_emitida = false
    _falas_emitidas = 0
    _gestos_disparados.clear()
    _gesto_confirmado = false
    _voz_pedida = false
    _voz_confirmada = false
    _estado_final = {"pronto": false}
    _ativo = true
    comecou.emit()
    _aplicar(amostra_em(_t, _variante, _intensidade))
    set_process(not _manual)
    return true


## Avanca pelo delta real (teto DELTA_TETO), p/
## standalone/dev. Na integracao o relogio e o da
## T5.0: usar sincronizar(t) e nao os dois juntos.
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    sincronizar(_t + clampf(delta, 0.0, DELTA_TETO))


## Sincroniza com o relogio da cutscene T5.0. Antes
## da janela nao faz nada; ao cruzar 9,0 conclui no
## mesmo estado final do fim natural.
func sincronizar(t_cutscene: float) -> void:
    if not _ativo:
        return
    if t_cutscene < JANELA_INICIO:
        return
    _t = minf(t_cutscene, JANELA_FIM)
    if _t >= JANELA_FIM:
        _concluir(false)
        return
    _aplicar(amostra_em(_t, _variante, _intensidade))


## Pula p/ o MESMO estado final (salvo "pulada" e,
## se pular antes da fala, "fala_exibida"/voz/gesto:
## quem pula nao ve, mas o roteiro e o desfecho nao
## mudam — padrao honesto da T5.0).
func pular() -> bool:
    if not _ativo:
        return false
    _concluir(true)
    return true


## Reset limpo (pos-terminou, menu T5.5 ou dev):
## legenda fora, voz parada, expressao/piscar/posicao
## restaurados, permite disparar de novo. NAO chamar
## no meio da cena em campanha: pular e o caminho.
func reset() -> void:
    _ativo = false
    _ja_terminou = false
    _t = JANELA_INICIO
    set_process(false)
    if _legenda:
        _legenda.visible = false
        _legenda.modulate.a = 1.0
    if _fundo:
        _fundo.visible = false
        _fundo.modulate.a = 1.0
    if _player_voz:
        _player_voz.stop()
        _player_voz.stream = null
    _hook_voz = null
    if _mae and is_instance_valid(_mae):
        if _aplicar_tremor and _mae is Node3D:
            (_mae as Node3D).position.y = _mae_y_base
        if _expressao_antes != "" \
                and _mae.has_method("set_expressao"):
            _mae.set_expressao(StringName(_expressao_antes))
        if _piscar_pausado:
            var expr = _mae.get("expressao")
            if expr is Node and expr.has_method(
                    "definir_piscar_ativo"):
                expr.definir_piscar_ativo(true)
    _mae = null
    _expressao_atual = ""
    _expressoes_aplicadas.clear()
    _piscar_pausado = false
    _fala_emitida = false
    _falas_emitidas = 0
    _gestos_disparados.clear()
    _gesto_confirmado = false
    _voz_pedida = false
    _voz_confirmada = false
    _estado_final = {"pronto": false}


## Alias de teardown pos-cena (padrao T5.0 encerrar).
func encerrar() -> void:
    reset()


func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)


func _process(delta: float) -> void:
    atualizar(delta)


func rodando() -> bool:
    return _ativo


func estado() -> Dictionary:
    var amostra := amostra_em(_t, _variante, _intensidade) \
        if _ativo else {}
    return {
        "ativo": _ativo, "t": _t,
        "janela": [JANELA_INICIO, JANELA_FIM],
        "variante": _variante,
        "intensidade": _intensidade,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "fase": amostra.get("fase", ""),
        "fala_exibida": _fala_emitida,
        "falas_emitidas": _falas_emitidas,
        "legenda_visivel": _legenda.visible
            if _legenda else false,
        "legenda_texto": _legenda.text if _legenda else "",
        "expressao_atual": _expressao_atual,
        "expressoes_aplicadas":
            _expressoes_aplicadas.duplicate(),
        "gestos_disparados": _gestos_disparados.duplicate(),
        "voz_pedida": _voz_pedida,
        "voz_confirmada": _voz_confirmada,
        "draw_calls": _draws(),
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


## So depois do terminou (natural ou pulado).
func estado_final() -> Dictionary:
    return _estado_final.duplicate()


func _draws() -> int:
    var n := 0
    if _fundo and _fundo.visible:
        n += 1
    if _legenda and _legenda.visible:
        n += 1
    return n


func _concluir(pulada: bool) -> void:
    _t = JANELA_FIM
    _aplicar(amostra_em(JANELA_FIM, _variante, _intensidade))
    _ativo = false
    _ja_terminou = true
    set_process(false)
    if _legenda:
        _legenda.visible = false
    if _fundo:
        _fundo.visible = false
    if _aplicar_tremor and _mae and is_instance_valid(_mae) \
            and _mae is Node3D:
        (_mae as Node3D).position.y = _mae_y_base
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "variante": _variante,
        "intensidade": _intensidade,
        "janela": [JANELA_INICIO, JANELA_FIM],
        "fala_texto": FALA_EXATA,
        "unica_fala": true,
        "fala_exibida": _fala_emitida,
        "falas_emitidas": _falas_emitidas,
        "fala_explicativa_extra": false,
        "causa_canonizada": false,
        "legenda_sempre": true,
        "legenda_encerrada": true,
        "expressao_final": "triste",
        "expressoes_aplicadas":
            _expressoes_aplicadas.duplicate(),
        "gesto": GESTO,
        "gestos_disparados": _gestos_disparados.duplicate(),
        "gesto_confirmado": _gesto_confirmado,
        "voz_pedida": _voz_pedida,
        "voz_confirmada": _voz_confirmada,
        "voz_pendente_helany": not _voz_confirmada,
    }
    terminou.emit(pulada)


func _aplicar(amostra: Dictionary) -> void:
    # fala: uma vez so, texto exato, no inicio da fala
    # da variante; legenda e voz nascem juntas aqui
    if not _fala_emitida and bool(amostra["fala_visivel"]):
        _fala_emitida = true
        _falas_emitidas += 1
        fala.emit("mae", FALA_EXATA)
        _pedir_voz()
    # gestos cruzados num tick grande: todos, em ordem
    for cue in amostra["gestos_cues"]:
        var instante := float(cue)
        if _t >= instante \
                and instante not in _gestos_disparados:
            _gestos_disparados.append(instante)
            gesto_pedido.emit(GESTO)
            if _mae and is_instance_valid(_mae) \
                    and _mae.has_method("tocar_animacao"):
                if _mae.tocar_animacao(StringName(GESTO)):
                    _gesto_confirmado = true
    # expressao da amostra (celula existente do atlas)
    var expressao := String(amostra["expressao"])
    if expressao != "" and expressao != _expressao_atual:
        var ok := true
        if _mae and is_instance_valid(_mae) \
                and _mae.has_method("set_expressao"):
            ok = bool(_mae.set_expressao(
                StringName(expressao)))
        if ok:
            _expressao_atual = expressao
            _expressoes_aplicadas.append(expressao)
    # legenda: texto nunca muda, so visibilidade/alpha
    var visivel := bool(amostra["fala_visivel"])
    var alpha := float(amostra["legenda_alpha"])
    if _legenda:
        _legenda.visible = visivel
        _legenda.modulate.a = alpha
    if _fundo:
        _fundo.visible = visivel
        _fundo.modulate.a = alpha
    if _aplicar_tremor and _mae \
            and is_instance_valid(_mae) and _mae is Node3D:
        (_mae as Node3D).position.y = _mae_y_base \
            + float(amostra["tremor_y"])


## Voz opcional: stream aprovado e/ou hook do
## supervisor. Sem nenhum dos dois, so registra o
## pedido — a legenda ja esta na tela de qualquer
## jeito e a cena segue sem bloquear.
func _pedir_voz() -> void:
    if _voz_pedida:
        return
    _voz_pedida = true
    voz_pedida.emit(FALA_EXATA)
    if _player_voz and _player_voz.stream:
        _player_voz.play()
        _voz_confirmada = true
    if _hook_voz is Callable \
            and (_hook_voz as Callable).is_valid():
        var retorno = (_hook_voz as Callable).call(FALA_EXATA)
        if retorno is bool and bool(retorno):
            _voz_confirmada = true


# ---------- roteiro puro e deterministico ----------

## Amostra no relogio da T5.0. Fora da janela 5-9:
## fase "fora", sem fala/legenda/gesto. Intensidade
## escala tremor/gesto e suaviza susto/fade, nunca
## texto, janela nem duracao da fala.
static func amostra_em(t: float, variante := "A",
        intensidade := 1.0) -> Dictionary:
    var v: Dictionary = VARIANTES.get(variante, VARIANTES["A"])
    var inten := clampf(intensidade, 0.0, 1.0)
    var fala_ini := float(v["fala_inicio"])
    var fala_fim := float(v["fala_fim"])
    if t < JANELA_INICIO or t >= JANELA_FIM:
        return {
            "t": t, "variante": variante,
            "intensidade": inten, "fase": "fora",
            "fala_visivel": false, "fala_texto": "",
            "legenda_alpha": 0.0, "expressao": "",
            "gestos_cues": [], "tremor_y": 0.0,
        }
    var fala_visivel := t >= fala_ini and t < fala_fim
    # legenda: fade so com intensidade cheia; reduzida
    # entra cheia e imediata (acessibilidade)
    var alpha := 0.0
    if fala_visivel:
        alpha = 1.0
        if inten >= 0.99:
            var fade_in := float(v["legenda_fade_in"])
            var fade_out := float(v["legenda_fade_out"])
            if fade_in > 0.0:
                alpha = minf(alpha, (t - fala_ini) / fade_in)
            if fade_out > 0.0:
                alpha = minf(alpha,
                    (fala_fim - t) / fade_out)
            alpha = clampf(alpha, 0.0, 1.0)
    # expressao: so celulas existentes do atlas da mae
    var expressao: String
    if variante == "B":
        if t < fala_ini:
            # susto; intensidade 0 suaviza p/ preocupada
            expressao = "surpresa" if inten > 0.01 \
                else "preocupada"
        elif t < 6.4:
            expressao = "preocupada"
        else:
            expressao = "triste"
    else:
        expressao = "preocupada" if t < fala_ini else "triste"
    # gestos: intensidade 0 nenhum, 0,5 so o primeiro
    var cues: Array = []
    if inten > 0.01:
        var todos: Array = v["gestos"]
        var quantos := todos.size() if inten >= 0.99 else 1
        for i in mini(quantos, todos.size()):
            cues.append(float(todos[i]))
    # tremor de desespero: envelope na fala, morre no
    # fim da janela; quem move a mae aplica tremor_y
    var envelope := _suave((t - fala_ini) / 0.8) \
        * (1.0 - _suave((t - (JANELA_FIM - 0.6)) / 0.6))
    var tremor := sin(t * TAU * 2.3) \
        * float(v["tremor_amp"]) * inten * envelope
    return {
        "t": t, "variante": variante,
        "intensidade": inten,
        "fase": "fala" if fala_visivel else "entrada",
        "fala_visivel": fala_visivel,
        "fala_texto": FALA_EXATA if fala_visivel else "",
        "legenda_alpha": alpha,
        "expressao": expressao,
        "gestos_cues": cues,
        "tremor_y": tremor,
    }


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)
