extends Node3D
## Lista 4 T6.2 — cutscene do Final 3: espelho a noite
## (IDEIA DEFINIDA do Lukas, 2026-12-28). Domingo a noite,
## depois da conclusao boa da semana (T6.1): casa
## aparentemente NORMAL, sem colapso, sem lente no maximo,
## sem escurecer ate sumir — o contraste com T4/T5 e o
## ponto. Mae diante do espelho, a imagem pisca por alguns
## segundos (piscada_espelho.gd, T2.2b), ela diz exatamente
## "até amanhã filho" (legenda) e a rotina CONTINUA pra
## semana seguinte: este "final" nao encerra o jogo, nao
## encerra o save, nao encerra a tentativa. Ambiguidade
## preservada: nenhuma explicacao, nenhum texto a mais,
## nenhuma causa canonizada.
##
## Reflexo do filho: DESLIGADO por decisao do Lukas (T2.2,
## pedidos_filhas.gd REFLEXO_FILHO_LIGADO=false). Este
## modulo NAO religa, nao cria copia e nao toca em
## pedidos_filhas: quem reflete e so a mae, como na rotina.
## O que pisca e a imagem do espelho (veu da T2.2b), nao
## um personagem novo entrando em cena.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T2.5/T2.8/T4.2): nada dispara sozinho. Quem decide que
## o domingo fechou bem e o supervisor (T6.1/logica_dia),
## que confirma no ctx "gatilho_confirmado" (domingo com
## desempenho ok) — este modulo nao le calendario, conta,
## estresse nem desempenho, e domingo ruim sem evento
## pesado NAO chama esta cena (so carrega escalada, T6.1).
## A/B dev usa "dev_forcar" no ctx (fora do save).
##
## Repeticao semanal: PONTO EM ABERTO do Lukas. Padrao
## deste modulo: repete IGUAL a cada semana concluida
## (roteiro deterministico, sem RNG), no maximo 1x por
## semana (ctx "semana" = semana concluida; redisparar a
## mesma semana e recusado). Variacao entre semanas existe
## so como flag DESLIGADA e documentada
## (VARIACAO_SEMANAL_APROVADA=false): mesmo com
## ctx "variacao"=true, nada varia ate o Lukas decidir o
## que variaria. Nao inventar variacao por conta propria.
##
## Pulavel a qualquer momento (pular() ou input ui_accept/
## ui_cancel/clique apos 1 s, se "aceitar_input_pular"):
## pular aplica O MESMO estado final do fim natural —
## semana seguinte, rotina retomavel, save NAO encerrado,
## fala registrada como dita e legenda visivel ate o
## supervisor chamar encerrar(). cancelar() durante a cena
## devolve a rotina sem marcar a semana como encenada
## (diferente dos finais ruins: aqui nada e irreversivel,
## fechar/cancelar no meio nao pune nem ressuscita nada).
##
## Intensidade de acessibilidade (ctx "intensidade",
## 1.0/0.5/0.0) e a da piscada e e respeitada por
## construcao: intensidade 0 = sem piscada (disparar da
## T2.2b devolve false), mas a cena segue no MESMO relogio
## e a fala/legenda acontecem igual — a cena nao trava
## esperando efeito que nao vem.
##
## Piscada: ctx "piscada" opcional (no da T2.2b ja criado
## pelo supervisor); sem ele, o modulo cria o seu via
## piscada_espelho.criar(self, intensidade) e e dono dele.
## Espelho ctx "espelho": "banheiro" (padrao) ou "quarto";
## qual dos dois encena o Final 3 e decisao/playtest do
## Lukas (T2.2b deixou os dois prontos).
##
## Mae/camera opcionais: sem ctx, e roteiro+legenda+estado
## (check e supervisor encenando por fora). Com "camera" +
## "camera_inicio"/"camera_fim"/"alvo", interpola reto
## (push-in lento); sem posicoes, deriva do espelho.
## "posicionar_mae"=true poe a mae diante do espelho
## (opt-in: encenacao e do supervisor) e encerrar()
## restaura posicao/rotacao/expressao/camera. Expressao:
## "neutra" o tempo todo via set_expressao se houver —
## ela acredita na propria realidade, nada de rosto de
## revelacao aqui.
##
## CONTRATO P/ T6.1/T6.3 (save nao encerra): este modulo
## nao salva nada. estado_para_saida() devolve o registro
## persistivel {final, semana_concluida, semana_seguinte,
## tentativa_encerrada=false, rotina_retomavel=true...}
## p/ o supervisor gravar no terminou (e avancar a semana
## no save dele): se o jogador fechar no meio da cena, ao
## reabrir nao ha tombstone nem frase de ausencia — ou a
## semana ja avancou (registro gravado) ou a cena pode
## reencenar no proximo fechamento de domingo. Nunca
## "mainha não está mais aqui" a partir daqui.
##
## Deterministico e sem depender de FPS perfeito: roteiro
## puro amostra_em(t) (sem RNG); relogio acumula delta
## real (teto 1 s por tick) e cada frame so amostra o t.
## Custo: inativo = 0 draw, 0 _process; ativo = 1 draw
## (legenda, so quando visivel) + veu da piscada (~1,4 s).
##
## Fiacao do supervisor (quando o Lukas aprovar; nenhum
## arquivo deste modulo precisa mudar) — hook exato no
## RELATORIO da T6.2:
##   const Final3 := preload(
##       "res://cutscene_final3_espelho.gd")
##   _final3 = Final3.criar(self)
##   _final3.terminou.connect(_semana_seguinte)  # T6.3
##   # domingo ok confirmado pela T6.1, jogador/relogio/
##   # input congelados pelo diretor, mae diante do espelho:
##   var ok = _final3.disparar({
##       "gatilho_confirmado": true,
##       "final_ativo": outro_final_rodando,
##       "cena_ativa": diretor.rodando(),
##       "semana": semana_concluida,
##       "espelho": "banheiro",
##       "intensidade": intensidade_acessibilidade,
##       "mae": _jogador, "camera": _camera})

signal comecou
signal terminou(pulada: bool)
signal fase_mudou(fase: String)
signal fala(quem: String, texto: String)
signal piscada_pedida

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar o A/B, o
## espelho que encena e a fiacao T6.1/T6.3 existir.
const CAMPANHA_APROVADO := true
## Variacao semanal: PONTO EM ABERTO. False = repete
## igual; ligar exige decisao do Lukas sobre o que varia.
const VARIACAO_SEMANAL_APROVADA := false

## A fala exata da cena (T6.2). Nenhum outro texto.
const FALA := "até amanhã filho"
const QUEM_FALA := "mae"

## Roteiro (segundos, deterministico): chegada (mae diante
## do espelho, casa normal) -> piscada (2,4 s da T2.2b) ->
## silencio curto -> fala (legenda entra e fica) -> fecho
## (camera assenta, rotina pronta p/ retomar). Total 11 s.
const DURACAO := 11.0
const FASES := [
    {"id": "chegada", "ini": 0.0, "fim": 2.5},
    {"id": "piscada", "ini": 2.5, "fim": 4.9},
    {"id": "silencio", "ini": 4.9, "fim": 6.2},
    {"id": "fala", "ini": 6.2, "fim": 9.0},
    {"id": "fecho", "ini": 9.0, "fim": 11.0},
]
const PISCADA_INICIO := 2.5
const PISCADA_DURACAO := 2.4  # DURACAO_PADRAO da T2.2b
const FALA_INICIO := 6.2
const LEGENDA_FADE := 0.6
const PULAR_GRACA := 1.0  # input de pular so apos 1 s
const DELTA_TETO := 1.0   # salto de aba nao pula a cena
## Camada da legenda: acima da HUD (4), abaixo do fade do
## diretor (10) e do preto do Final 1 (9) — aqui nada
## escurece, so a legenda precisa ler.
const LAYER_LEGENDA := 8
## Geometria dos espelhos copiada da T2.2b (que copiou de
## pedidos_filhas J2): centro e lado do comodo. So p/
## derivar camera/mae quando o ctx nao traz posicoes.
const ESPELHOS := {
    # A2 (2026-12-30): camera DENTRO do comodo, tres
    # quartos a leste dela. A derivacao antiga
    # (centro + (-0,85, lado*1,70)) punha a camera em
    # x=5,25: corredor, atras da parede/porta do
    # banheiro (x>=5,5) -- espelho verde sem reflexo.
    "banheiro": {"centro": Vector3(6.10, 1.50, -0.21),
        "lado": -1.0,
        "camera_inicio": Vector3(6.95, 1.62, -1.78),
        "camera_fim": Vector3(6.80, 1.58, -1.55)},
    "quarto": {"centro": Vector3(6.05, 1.35, -5.90),
        "lado": 1.0,
        "camera_inicio": Vector3(6.92, 1.55, -4.42),
        "camera_fim": Vector3(6.76, 1.50, -4.64)},
}
const MAE_DIST_ESPELHO := 0.55
const CAM_DIST_INICIO := 1.70
const CAM_DIST_FIM := 1.45
const CAM_LADO := -0.85  # camera de tres quartos, nao
# atras da cabeca: reflexo dela e espelho no mesmo quadro

var _ativo := false
var _manual := false  # harness/check avancam na mao
var _t := 0.0
var _fase := ""
var _semana := 0
var _ultima_semana_encenada := 0
var _espelho := "banheiro"
var _intensidade := 1.0
var _mae: Node3D
var _camera: Camera3D
var _piscada: Node
var _piscada_propria := false
var _posicionar_mae := false
var _cam_inicio := Vector3.ZERO
var _cam_fim := Vector3.ZERO
var _alvo := Vector3.ZERO
var _mae_pos_antes := Vector3.ZERO
var _mae_rot_antes := Vector3.ZERO
var _mae_pos_cena := Vector3.ZERO
var _mae_rot_cena := Vector3.ZERO
var _cam_transform_antes := Transform3D.IDENTITY
var _cam_fov_antes := 70.0
var _expressao_antes := ""
var _aceitar_input := true
var _piscada_pedida := false
var _piscada_disparada := false
var _fala_emitida := false
var _legenda: CanvasLayer
var _legenda_label: Label
var _estado_final := {"pronto": false}
var _concluindo := false  # aplicar final nao dispara cue


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node) -> Node:
    var cena = load(
        "res://cutscene_final3_espelho.gd").new()
    cena.name = "CutsceneFinal3Espelho"
    pai.add_child(cena)
    return cena


func _ready() -> void:
    # final roda com a arvore pausada pela leitura:
    # relogio da cena nao congela (inativo = sem _process,
    # pausa normal da rotina nao e afetada)
    process_mode = Node.PROCESS_MODE_ALWAYS
    # A1 (2026-12-30): a camera da cena e a MESMA do
    # player, e o player (process_priority 40) reescreve
    # posicao/FOV dela todo frame DEPOIS de uma cutscene
    # em prioridade 0 -- Final 1 mostrava sala vazia e
    # Final 3 parede. 120 = depois de player(40),
    # pose_bracos(100) e props/controles(110): a ultima
    # escrita do frame e da cena.
    process_priority = 120
    set_process(false)  # custo zero ate o disparo
    set_process_unhandled_input(false)
    _legenda = CanvasLayer.new()
    _legenda.name = "LegendaFinal3"
    _legenda.layer = LAYER_LEGENDA
    _legenda_label = Label.new()
    _legenda_label.name = "Fala"
    _legenda_label.text = FALA
    _legenda_label.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _legenda_label.add_theme_font_size_override(
        "font_size", 34)
    _legenda_label.add_theme_color_override(
        "font_color", Color(1, 1, 1, 1))
    _legenda_label.add_theme_color_override(
        "font_shadow_color", Color(0, 0, 0, 0.85))
    _legenda_label.add_theme_constant_override(
        "shadow_offset_x", 2)
    _legenda_label.add_theme_constant_override(
        "shadow_offset_y", 2)
    _legenda_label.set_anchors_preset(
        Control.PRESET_BOTTOM_WIDE)
    # acima da barra da HUD (captura T6.2: -110 caia nela)
    _legenda_label.offset_top = -175.0
    _legenda_label.offset_bottom = -125.0
    _legenda_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _legenda_label.visible = false
    _legenda.add_child(_legenda_label)
    add_child(_legenda)


# ---------- gate de disparo (puro, conferido na porta) ----

## "" se pode disparar; senao o motivo, na ordem de leitura
## do supervisor: outro final/cena em curso primeiro,
## semana ja encenada, gatilho nao confirmado, gate de
## campanha. ctx "ultima_semana_encenada" permite ao
## supervisor conferir sem instancia (save da T6.3).
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("final_ativo", false)):
        return "final_ativo"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    var semana := int(ctx.get("semana", 0))
    var ultima := int(ctx.get("ultima_semana_encenada", 0))
    # dev_forcar fura so o gate de campanha, nao esta
    # trava: A/B reencena com outra semana no ctx
    if semana > 0 and semana == ultima:
        return "ja_encenada_nesta_semana"
    if not bool(ctx.get("gatilho_confirmado", false)):
        return "gatilho_nao_confirmado"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_disparar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- ciclo de vida ----------

## Dispara se o gate deixar; devolve false sem tocar em
## nada se bloqueado ou ja rodando. Mae/camera/piscada
## sao opcionais (sem eles e roteiro+legenda+estado).
func disparar(ctx: Dictionary) -> bool:
    if _ativo:
        return false
    var ctx_gate := ctx.duplicate()
    if not ctx_gate.has("ultima_semana_encenada"):
        ctx_gate["ultima_semana_encenada"] = \
            _ultima_semana_encenada
    if not pode_disparar(ctx_gate):
        return false
    _semana = int(ctx.get("semana", 0))
    _espelho = String(ctx.get("espelho", "banheiro"))
    if not ESPELHOS.has(_espelho):
        _espelho = "banheiro"
    _intensidade = clampf(
        float(ctx.get("intensidade", 1.0)), 0.0, 1.0)
    _mae = ctx.get("mae") as Node3D
    _camera = ctx.get("camera") as Camera3D
    _posicionar_mae = bool(ctx.get("posicionar_mae", false))
    _aceitar_input = bool(ctx.get("aceitar_input_pular", true))
    var cfg: Dictionary = ESPELHOS[_espelho]
    var centro: Vector3 = cfg["centro"]
    var lado := float(cfg["lado"])
    _alvo = ctx.get("alvo", centro + Vector3(0, -0.08, 0))
    if ctx.has("camera_inicio") and ctx.has("camera_fim"):
        _cam_inicio = ctx["camera_inicio"]
        _cam_fim = ctx["camera_fim"]
    else:
        # A2: enquadramento por espelho, dentro do
        # comodo (fallback antigo so se a tabela mudar)
        _cam_inicio = cfg.get("camera_inicio",
            centro + Vector3(CAM_LADO, 0.12,
                lado * CAM_DIST_INICIO))
        _cam_fim = cfg.get("camera_fim",
            centro + Vector3(CAM_LADO * 0.82, 0.08,
                lado * CAM_DIST_FIM))
    if _mae:
        _mae_pos_antes = _mae.position
        _mae_rot_antes = _mae.rotation
        if _mae.has_method("expressao_atual"):
            _expressao_antes = String(_mae.expressao_atual())
        if _posicionar_mae:
            _mae_pos_cena = centro + Vector3(0,
                -centro.y, lado * MAE_DIST_ESPELHO)
            # A2: de frente p/ o espelho. O modelo le
            # -Z com rotation.y=0 (GLB +Z virado por PI
            # no player): banheiro (espelho ao sul, +Z
            # dela) pede PI; quarto (espelho ao norte)
            # pede 0. Estava invertido: ela encarava a
            # parede oposta e o reflexo nao lia.
            _mae_rot_cena = Vector3(0,
                PI if lado < 0.0 else 0.0, 0)
            _mae.global_position = _mae_pos_cena
            _mae.global_rotation = _mae_rot_cena
        if _mae.has_method("set_expressao"):
            _mae.set_expressao(&"neutra")
    if _camera:
        _cam_transform_antes = _camera.global_transform
        _cam_fov_antes = _camera.fov
        _camera.current = true
    _piscada = ctx.get("piscada") as Node
    _piscada_propria = false
    if _piscada == null:
        var Piscada = load("res://piscada_espelho.gd")
        _piscada = Piscada.criar(self, _intensidade)
        _piscada_propria = true
    elif _piscada.has_method("definir_intensidade"):
        _piscada.definir_intensidade(_intensidade)
    if _manual and _piscada.has_method("definir_manual"):
        _piscada.definir_manual(true)
    _t = 0.0
    _fase = ""
    _piscada_pedida = false
    _piscada_disparada = false
    _fala_emitida = false
    _estado_final = {"pronto": false}
    _ativo = true
    comecou.emit()
    _aplicar(amostra_em(0.0, _cam_inicio, _cam_fim, _alvo))
    set_process(not _manual)
    set_process_unhandled_input(_aceitar_input and not _manual)
    return true


## Pula p/ o MESMO estado final do fim natural e emite
## terminou(true) uma vez. Sem cena rodando, false.
func pular() -> bool:
    if not _ativo:
        return false
    _concluir(true)
    return true


## Cancela sem marcar a semana e sem emitir terminou:
## restaura mae/camera, apaga legenda e piscada. Aqui
## pode (nada irreversivel aconteceu); o supervisor pode
## reencenar no proximo fechamento de domingo.
func cancelar() -> bool:
    if not _ativo:
        return false
    _ativo = false
    set_process(false)
    set_process_unhandled_input(false)
    if _piscada and _piscada.has_method("cancelar"):
        _piscada.cancelar()
    _restaurar()
    _estado_final = {"pronto": false}
    return true


## Teardown pos-terminou (supervisor ao retomar a rotina
## da semana seguinte): apaga a legenda, restaura camera/
## expressao/posicao da mae. Nao se libera: dono do
## queue_free e quem chamou criar(). Com a cena rodando,
## nao faz nada (pular/cancelar antes).
func encerrar() -> void:
    if _ativo:
        return
    if _piscada and _piscada.has_method("cancelar"):
        _piscada.cancelar()
    _restaurar()
    _estado_final = {"pronto": false}


func _restaurar() -> void:
    if _legenda_label:
        _legenda_label.visible = false
        _legenda_label.modulate.a = 1.0
    if _mae and is_instance_valid(_mae):
        _mae.position = _mae_pos_antes
        _mae.rotation = _mae_rot_antes
        if _expressao_antes != "" \
                and _mae.has_method("set_expressao"):
            _mae.set_expressao(StringName(_expressao_antes))
    if _camera and is_instance_valid(_camera):
        _camera.global_transform = _cam_transform_antes
        _camera.fov = _cam_fov_antes


## Harness de captura/check: avancar na mao via atualizar().
func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)
    set_process_unhandled_input(
        _ativo and _aceitar_input and not _manual)
    if _piscada and _piscada.has_method("definir_manual"):
        _piscada.definir_manual(manual)


func _process(delta: float) -> void:
    atualizar(delta)


func _unhandled_input(event: InputEvent) -> void:
    if not _ativo or _t < PULAR_GRACA:
        return
    if event.is_action_pressed("ui_accept") \
            or event.is_action_pressed("ui_cancel") \
            or (event is InputEventMouseButton
                and (event as InputEventMouseButton).pressed):
        pular()


## Avanca o roteiro pelo delta real (teto DELTA_TETO);
## cues cruzados num tick grande saem todos, em ordem
## (piscada antes da fala). No fim aplica o estado final
## e emite terminou(false) uma unica vez.
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    var dt := clampf(delta, 0.0, DELTA_TETO)
    _t += dt
    _disparar_cues()
    if _manual and _piscada_propria \
            and _piscada.has_method("atualizar"):
        _piscada.atualizar(dt)
    if _t >= DURACAO:
        _concluir(false)
        return
    _aplicar(amostra_em(_t, _cam_inicio, _cam_fim, _alvo))


func rodando() -> bool:
    return _ativo


func estado() -> Dictionary:
    var amostra := amostra_em(_t, _cam_inicio, _cam_fim,
        _alvo) if _ativo else {}
    return {
        "ativo": _ativo, "t": _t, "duracao": DURACAO,
        "fase": amostra.get("fase", _fase),
        "semana": _semana, "espelho": _espelho,
        "intensidade": _intensidade,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "variacao_semanal_aprovada":
            VARIACAO_SEMANAL_APROVADA,
        "piscada_pedida": _piscada_pedida,
        "piscada_disparada": _piscada_disparada,
        "fala_emitida": _fala_emitida,
        "legenda_visivel": _legenda_label != null
            and _legenda_label.visible,
        "legenda_texto": _legenda_label.text
            if _legenda_label else "",
        "draw_calls": 1 if (_legenda_label != null
            and _legenda_label.visible) else 0,
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


## So vale depois do terminou (natural ou pulado, mesmo
## conteudo salvo "pulada"): semana seguinte, rotina
## retomavel, save e tentativa NAO encerrados, casa
## aparentemente normal, fala exata dita, sem explicacao.
func estado_final() -> Dictionary:
    return _estado_final.duplicate()


## Registro persistivel p/ a T6.1/T6.3 gravar no terminou
## e avancar a semana (ver contrato no cabecalho). So
## tipos simples; nenhum tombstone, nenhuma frase.
func estado_para_saida() -> Dictionary:
    var pronto := bool(_estado_final.get("pronto", false))
    return {
        "final": "espelho_noite",
        "iniciado": _ativo or pronto,
        "concluido": pronto,
        "semana_concluida": _semana,
        "semana_seguinte": _semana + 1 if _semana > 0 else 0,
        "tentativa_encerrada": false,
        "save_encerra": false,
        "rotina_retomavel": true,
        "frase_ausencia": false,
        "repetir_na_mesma_semana": false,
    }


func _disparar_cues() -> void:
    if not _piscada_pedida and _t >= PISCADA_INICIO:
        _piscada_pedida = true
        piscada_pedida.emit()
        if _piscada and _piscada.has_method("disparar"):
            # intensidade 0: devolve false, cena segue igual
            _piscada_disparada = bool(_piscada.disparar(
                _espelho, PISCADA_DURACAO))
    if not _fala_emitida and _t >= FALA_INICIO:
        _fala_emitida = true
        fala.emit(QUEM_FALA, FALA)


func _concluir(pulada: bool) -> void:
    _t = DURACAO
    _concluindo = true
    # pular nao pula o estado: cues pendentes sao
    # registrados como acontecidos, sem encenar o efeito
    if not _piscada_pedida:
        _piscada_pedida = true
        _piscada_disparada = _intensidade > 0.0
    if not _fala_emitida:
        _fala_emitida = true
        fala.emit(QUEM_FALA, FALA)
    if _piscada and _piscada.has_method("cancelar"):
        _piscada.cancelar()
    _aplicar(amostra_em(DURACAO, _cam_inicio, _cam_fim, _alvo))
    _concluindo = false
    _ativo = false
    set_process(false)
    set_process_unhandled_input(false)
    if _semana > 0:
        _ultima_semana_encenada = _semana
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "final": "espelho_noite",
        "semana_concluida": _semana,
        "semana_seguinte": _semana + 1 if _semana > 0 else 0,
        "rotina_retomavel": true,
        "tentativa_encerrada": false,
        "save_encerra": false,
        "casa_colapsada": false,
        "casa_aparentemente_normal": true,
        "espelho": _espelho,
        "piscada_disparada": _piscada_disparada,
        "piscada_omitida_intensidade":
            not _piscada_disparada,
        "fala": FALA, "fala_dita": true,
        "legenda_visivel": true,
        "reflexo_filho_religado": false,
        "explicacao": false,
        "game_over_exibido": false,
        "frase_ausencia": false,
        "variacao_aplicada": false,
    }
    terminou.emit(pulada)


func _aplicar(amostra: Dictionary) -> void:
    # fases cruzadas num tick grande saem todas, em ordem
    var fase_alvo := String(amostra["fase"])
    if fase_alvo != _fase:
        var emitindo := _fase == ""
        for fase in FASES:
            var id := String(fase["id"])
            if emitindo:
                fase_mudou.emit(id)
            if id == _fase:
                emitindo = true
            if id == fase_alvo:
                break
        _fase = fase_alvo
    if _mae and is_instance_valid(_mae):
        # A3: modelo visivel (braco/1a pessoa ocultam
        # perto de parede; na cena ela e o foco) e
        # posicao/rotacao reafirmadas (o _process do
        # player reescreve rotation.y=_yaw todo frame)
        var modelo = _mae.get("modelo")
        if modelo is Node3D:
            (modelo as Node3D).visible = true
        if _posicionar_mae:
            _mae.global_position = _mae_pos_cena
            _mae.global_rotation = _mae_rot_cena
    if _camera and is_instance_valid(_camera):
        # A1: current/FOV reafirmados (prioridade 120)
        _camera.current = true
        _camera.fov = _cam_fov_antes
        _camera.global_position = amostra["camera_pos"]
        var alvo_pos: Vector3 = amostra["alvo_pos"]
        if _camera.global_position.distance_to(alvo_pos) > 0.01:
            _camera.look_at(alvo_pos, Vector3.UP)
    if _legenda_label:
        var alfa := float(amostra["legenda_alfa"])
        _legenda_label.visible = alfa > 0.001
        _legenda_label.modulate.a = alfa


# ---------- roteiro puro e deterministico ----------

static func fase_em(t: float) -> String:
    for fase in FASES:
        if t < float(fase["fim"]):
            return String(fase["id"])
    return "fecho"


## Amostra do roteiro em t: push-in lento da camera,
## legenda (0 antes da fala, fade-in, fica ate encerrar),
## janelas da piscada/fala e a casa normal o tempo todo.
## Mesma entrada, mesma saida, sem RNG, sem variacao
## semanal (flag desligada: semana nao entra na conta).
static func amostra_em(t: float,
        camera_inicio := Vector3(CAM_LADO, 1.62,
            -CAM_DIST_INICIO),
        camera_fim := Vector3(CAM_LADO * 0.82, 1.58,
            -CAM_DIST_FIM),
        alvo := Vector3(0, 1.42, 0)) -> Dictionary:
    var tc := clampf(t, 0.0, DURACAO)
    var u_cam := _suave(tc / DURACAO)
    var camera_pos := camera_inicio.lerp(camera_fim, u_cam)
    var legenda_alfa := _suave(
        (tc - FALA_INICIO) / LEGENDA_FADE)
    return {
        "t": tc, "fase": fase_em(tc),
        "camera_pos": camera_pos, "alvo_pos": alvo,
        "camera_distancia": camera_pos.distance_to(alvo),
        "piscada_ativa": tc >= PISCADA_INICIO
            and tc < PISCADA_INICIO + PISCADA_DURACAO,
        "fala_ativa": tc >= FALA_INICIO,
        "legenda_texto": FALA if tc >= FALA_INICIO else "",
        "legenda_alfa": legenda_alfa,
        "casa_aparentemente_normal": true,
        "escurecimento": 0.0,
        "variacao_aplicada": false,
    }


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)
