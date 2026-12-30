extends Node3D
## Lista 4 T4.2 — cutscene do Final 1: Colapso (IDEIA
## DEFINIDA do Lukas, 2026-12-28). Mae sozinha, chorando,
## ninguem para salva-la; a casa colapsa de imediato, a
## lente de estresse (T1.4) vai ao maximo, a camera afasta
## devagar, a personagem fica menor e a imagem escurece
## ate desaparecer. Sem explicacao verbal, sem fala, sem
## Game Over, sem estatistica, sem HUD de pistas: a cena
## nao explica o plot nem canoniza causa nenhuma.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T2.5/T2.8): nada dispara sozinho. Quem decide que o
## acumulo de estresse virou colapso e o supervisor (T4.1/
## escalada T3.1), que confirma no ctx "gatilho_confirmado"
## — este modulo nao le estresse, conta nem calendario, e
## final nao vem de data nem de sorteio. A/B dev usa
## "dev_forcar" no ctx (fora do save).
##
## Casa destruida (T4.1, agente A) entra por HOOK OPCIONAL,
## sem depender do arquivo dele existir: ctx
## "ao_colapsar_casa" e um Callable chamado UMA vez, no
## instante do disparo (colapso imediato, nao gradual), e
## o sinal colapso_casa_pedido sai junto. Se o Callable
## devolver bool, ele vira "casa_colapso_confirmado" no
## estado final; sem hook, o pedido fica registrado e o
## supervisor liga depois (ex.: casa_destruida_final1 ou
## casa_colapso_gradual.aplicar_colapso_final quando o
## gate FINAL_APROVADO de la abrir — decisao do Lukas).
##
## Lente (T1.4) no maximo: ctx "lente" opcional (no com
## atualizar(delta, estresse, contexto)/estado()). O modulo
## dirige a lente com estresse 100 e contexto VAZIO (o
## contexto "cutscene" da lente congela a subida — aqui a
## subida e o ponto), em subpassos de 0,25 s p/ nao
## depender de FPS, e no fim avanca a lente ate o teto
## tambem ao pular. Intensidade de acessibilidade e da
## lente e e respeitada por construcao: intensidade 0 =
## sem vinheta/glitch/cinza (0 draw da lente), mas o
## escurecer da cena continua — ele e a cena, nao efeito
## da lente; sem ele o final nao desaparece. Durante a
## cena o supervisor NAO chama o tick proprio da lente
## (este modulo e o dono dela ate o terminou).
##
## Choro aprovado pelo Lukas (variante G, 11 s), copiado p/
## assets/sons/choro_final_g.wav (2026-12-29) e tocado por
## padrao no player proprio do modulo a partir de 0,8 s, com
## volume caindo no escurecer; ctx "choro_stream" troca o
## stream (ou null explicito desliga e so emite choro_pedido).
## Nenhuma voz/texto explica nada: so o choro.
##
## Queda (2026-12-29): animacao "queda_colapso" do mae.glb
## (Golf_Pre-Putt.fbx do Lukas ate o quadro 170: ela desce
## ate ficar curvada/de joelhos e segura a pose, ~4,2 s),
## disparada junto com a cena p/ casar com o choro (entra
## aos 0,8 s, com ela ja descendo; o resto e ela segurada
## no chao solucando ate o preto). Com a animacao tocando,
## o tremor/inclinacao procedurais do corpo saem (a pose ja
## e a queda; somar inclinacao giraria o corpo inteiro) e
## sobra so um tremor vertical minimo de soluco. Sem o
## metodo/animacao no ator, volta o tremor+inclinacao
## antigos. encerrar() para a acao e restaura a mae.
##
## Rosto: o atlas da mae nao tem celula "chorando" (so o
## filho tem); usa "triste" e depois "exausta" via
## set_expressao se o ator tiver o metodo. Celula nova
## de revelacao e decisao de asset (T3.6), nao inventada
## aqui. "Mae sozinha": ctx "ocultar" lista nos (filho,
## gato, NPCs) escondidos no disparo e so restaurados no
## encerrar() — ninguem entra em cena p/ salvar.
##
## Pulavel a qualquer momento (pular() ou input ui_accept/
## ui_cancel/clique apos 1 s, se "aceitar_input_pular"):
## pular aplica O MESMO estado final do fim natural —
## casa colapsada (hook ja disparou no inicio), lente no
## teto, camera afastada, tela preta total, tentativa
## encerrada, rotina NAO retomavel. A tela continua preta
## depois do terminou: quem devolve menu/frase de ausencia
## e a T4.3/T6, que chama encerrar() ao sair (restaura
## camera/expressao/visibilidade e tira o preto).
## cancelar() durante a cena e RECUSADO (final nao se
## cancela nem ressuscita); so encerrar() pos-terminou.
##
## CONTRATO P/ T4.3 (fechar no meio nao ressuscita): este
## modulo nao salva nada. O sinal comecou sai no disparo,
## ANTES de qualquer frame da cena, e estado_para_saida()
## devolve o registro persistivel {final, iniciado,
## tentativa_encerrada, rotina_retomavel=false...}. A T4.3
## grava esse registro ao receber comecou (e de novo no
## terminou): se o jogador fechar o jogo no meio, ao
## reabrir o save ja diz que o Final 1 aconteceu — vai p/
## menu/frase de ausencia, nunca retoma a rotina nem
## repete a cena como se nada fosse. Sem esse registro
## gravado no comecou, fechar no meio ressuscitaria: a
## garantia e do par modulo+T4.3, documentada aqui.
##
## Deterministico e sem depender de FPS perfeito: roteiro
## puro amostra_em(t) (sem RNG); o relogio acumula delta
## real (teto 1 s por tick contra salto de aba) e cada
## frame so amostra o t atual — FPS baixo = menos quadros
## intermediarios, mesma duracao e mesmo estado final.
## Fases/cues cruzados num tick grande sao emitidos todos,
## em ordem. Custo: inativo = 0 draw, 0 _process; ativo =
## 1 draw (quad do escurecer, so quando alpha > 0) +
## aritmetica; lente e casa sao dos modulos donos.
##
## Fiacao do supervisor (quando o Lukas aprovar; nenhum
## arquivo deste modulo precisa mudar):
##   const Final1 := preload(
##       "res://cutscene_final1_colapso.gd")
##   _final1 = Final1.criar(self)
##   _final1.comecou.connect(_gravar_final_no_save) # T4.3
##   _final1.terminou.connect(_saida_final1)        # T4.3
##   # gatilho de colapso confirmado pela escalada, com
##   # jogador/relogio/input congelados pelo diretor:
##   var ok = _final1.disparar({
##       "gatilho_confirmado": true,
##       "final_ativo": outro_final_rodando,
##       "cena_ativa": diretor.rodando(),
##       "mae": _jogador, "camera": _camera,
##       "lente": _lente, "ocultar": [_filho, _gato],
##       "ao_colapsar_casa": _casa_destruida.aplicar,
##       "camera_inicio": ..., "camera_fim": ...,
##       "alvo": _jogador.global_position + Vector3(0,1.3,0)})
## Choro G e queda_colapso sao padrao do modulo (ctx
## "choro_stream" so p/ trocar/desligar).
## Camera sem posicoes no ctx: deriva da mae (frente dela,
## 1,9 m -> 4,0 m subindo). Enquadramento/parede no caminho
## e encenacao do supervisor; o modulo interpola reto.

signal comecou
signal terminou(pulada: bool)
signal fase_mudou(fase: String)
signal colapso_casa_pedido
signal choro_pedido

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar o A/B e a
## fiacao T4.1/T4.3 existir. A/B dev usa "dev_forcar".
const CAMPANHA_APROVADO := true

## Roteiro (segundos, deterministico): queda (casa colapsa
## ja, lente sobe, choro entra) -> sozinha (camera comeca
## a afastar) -> afastamento -> desaparecendo (preto
## total). Total 16 s: choro G de 11 s entra aos 0,8 s e
## termina antes do preto fechar — o fim e silencio.
const DURACAO := 16.0
const FASES := [
    {"id": "queda", "ini": 0.0, "fim": 3.0},
    {"id": "sozinha", "ini": 3.0, "fim": 8.0},
    {"id": "afastamento", "ini": 8.0, "fim": 12.5},
    {"id": "desaparecendo", "ini": 12.5, "fim": 16.0},
]
const CHORO_INICIO := 0.8
const CHORO_DURACAO := 11.0  # variante G aprovada
const LENTE_RAMPA_FIM := 2.5  # alvo da lente chega a 1
const ESCURECER_INICIO := 7.0
const PULAR_GRACA := 1.0  # input de pular so apos 1 s
const DELTA_TETO := 1.0   # salto de aba nao pula a cena
## Camada do preto: acima da lente (2) e da HUD (4), p/ a
## imagem sumir de verdade; abaixo do fade do diretor
## (10), que ainda pode interpor a saida da T4.3.
const LAYER_PRETO := 9
## Camera padrao derivada da mae (frente dela).
const CAM_DIST_INICIO := 1.9
const CAM_DIST_FIM := 4.0
const CAM_ALT_INICIO := 1.45
const CAM_ALT_FIM := 2.45
const ALVO_ALT_INICIO := 1.32
## Alvo desce com ela: na pose final da queda_colapso a
## cabeca fica a ~0,7 m; 1,02 enquadrava o vazio acima dela.
const ALVO_ALT_FIM := 0.78
## Choro G aprovado + queda do Golf_Pre-Putt (quadro 170).
const CHORO_PADRAO := preload(
    "res://assets/sons/choro_final_g.wav")
const ANIMACAO_QUEDA := &"queda_colapso"
## S4 (Lukas 2026-12-30): chiado de TV na tela durante
## o Final 1 -- estatica visual (shader de ruido,
## camada abaixo do preto) + som de estatica em loop
## (chiado_tv.ogg gerado), entrando junto do choro G
## e morrendo no escurecer. ctx "chiado_stream" troca
## ou desliga (null), igual ao choro.
const CHIADO_PADRAO := preload(
    "res://assets/sons/chiado_tv.ogg")
const LAYER_CHIADO := 8  # abaixo do preto (9)
const CHIADO_SHADER := """
shader_type canvas_item;
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7)))
        * 43758.5453);
}
void fragment() {
    vec2 grade = floor(UV * vec2(320.0, 180.0));
    float n = hash(grade + floor(TIME * 24.0) * 17.0);
    float linhas = 0.85 + 0.15
        * sin(UV.y * 720.0 + TIME * 40.0);
    float faixa = smoothstep(0.08, 0.0,
        abs(fract(UV.y - TIME * 0.07) - 0.5) - 0.42);
    float v = n * linhas + faixa * 0.35;
    COLOR = vec4(vec3(v), intensidade
        * (0.25 + 0.75 * n));
}
"""

var _ativo := false
var _manual := false  # harness/check avancam na mao
var _t := 0.0
var _fase := ""
var _mae: Node3D
var _camera: Camera3D
var _lente: Node
var _ocultar: Array = []
var _visibilidade_antes := {}
var _cam_inicio := Vector3.ZERO
var _cam_fim := Vector3.ZERO
var _alvo := Vector3.ZERO
var _mae_pos_antes := Vector3.ZERO
var _mae_rot_antes := Vector3.ZERO
var _cam_transform_antes := Transform3D.IDENTITY
var _cam_fov_antes := 70.0
var _expressao_antes := ""
var _expressao_atual := ""
var _aceitar_input := true
var _casa_pedido := false
var _casa_confirmado := false
var _queda_tocando := false
var _choro_tocado := false
var _choro_player: AudioStreamPlayer
var _chiado_player: AudioStreamPlayer
var _chiado_rect: ColorRect
var _chiado_mat: ShaderMaterial
var _preto: CanvasLayer
var _quad_preto: ColorRect
var _estado_final := {"pronto": false}
var _concluindo := false  # aplicar final nao dispara cue


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node) -> Node:
    var cena = load(
        "res://cutscene_final1_colapso.gd").new()
    cena.name = "CutsceneFinal1Colapso"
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
    _preto = CanvasLayer.new()
    _preto.name = "PretoFinal1"
    _preto.layer = LAYER_PRETO
    _quad_preto = ColorRect.new()
    _quad_preto.name = "QuadPreto"
    _quad_preto.color = Color(0, 0, 0, 0)
    _quad_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
    _quad_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _quad_preto.visible = false
    _preto.add_child(_quad_preto)
    add_child(_preto)
    # S4: estatica de TV (1 quad com shader, custo ~0)
    var camada_chiado := CanvasLayer.new()
    camada_chiado.name = "ChiadoFinal1"
    camada_chiado.layer = LAYER_CHIADO
    _chiado_rect = ColorRect.new()
    _chiado_rect.name = "EstaticaTV"
    _chiado_rect.set_anchors_preset(
        Control.PRESET_FULL_RECT)
    _chiado_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shader := Shader.new()
    shader.code = CHIADO_SHADER
    _chiado_mat = ShaderMaterial.new()
    _chiado_mat.shader = shader
    _chiado_mat.set_shader_parameter("intensidade", 0.0)
    _chiado_rect.material = _chiado_mat
    _chiado_rect.visible = false
    camada_chiado.add_child(_chiado_rect)
    add_child(camada_chiado)


# ---------- gate de disparo (puro, conferido na porta) ----

## "" se pode disparar; senao o motivo, na ordem de leitura
## do supervisor: outro final/cena em curso primeiro, ja
## encerrado, gatilho nao confirmado, gate de campanha.
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("final_ativo", false)):
        return "final_ativo"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    if bool(ctx.get("ja_terminou", false)):
        return "ja_terminou"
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
## nada se bloqueado ou ja rodando. No disparo: comecou
## (T4.3 grava o registro JA), hook da casa uma vez,
## ocultar some, lente comeca a subir. Mae/camera/lente/
## choro sao opcionais (sem eles e roteiro+estado, p/
## check e p/ o supervisor encenar via amostra_em).
func disparar(ctx: Dictionary) -> bool:
    if _ativo or not pode_disparar(ctx):
        return false
    _mae = ctx.get("mae") as Node3D
    _camera = ctx.get("camera") as Camera3D
    _lente = ctx.get("lente") as Node
    _ocultar = ctx.get("ocultar", [])
    _aceitar_input = bool(ctx.get("aceitar_input_pular", true))
    var mae_pos := _mae.global_position if _mae else Vector3.ZERO
    _alvo = ctx.get("alvo",
        mae_pos + Vector3(0, ALVO_ALT_INICIO, 0))
    if ctx.has("camera_inicio") and ctx.has("camera_fim"):
        _cam_inicio = ctx["camera_inicio"]
        _cam_fim = ctx["camera_fim"]
    else:
        var frente := Vector3(0, 0, 1)
        if _mae:
            frente = -_mae.global_transform.basis.z
            frente.y = 0.0
            frente = frente.normalized() \
                if frente.length() > 0.01 else Vector3(0, 0, 1)
        _cam_inicio = mae_pos + frente * CAM_DIST_INICIO \
            + Vector3(0, CAM_ALT_INICIO, 0)
        _cam_fim = mae_pos + frente * CAM_DIST_FIM \
            + Vector3(0, CAM_ALT_FIM, 0)
    if _mae:
        _mae_pos_antes = _mae.position
        _mae_rot_antes = _mae.rotation
        if _mae.has_method("expressao_atual"):
            _expressao_antes = String(_mae.expressao_atual())
    if _camera:
        _cam_transform_antes = _camera.global_transform
        _cam_fov_antes = _camera.fov
        _camera.current = true
    _visibilidade_antes.clear()
    for no in _ocultar:
        if no is Node3D:
            _visibilidade_antes[no] = (no as Node3D).visible
            (no as Node3D).visible = false
    # choro G e o padrao; ctx so troca (stream) ou desliga
    # (null explicito, ai so o sinal choro_pedido sai)
    var stream = ctx["choro_stream"] if ctx.has("choro_stream") \
        else CHORO_PADRAO
    if stream is AudioStream:
        if _choro_player == null:
            _choro_player = AudioStreamPlayer.new()
            _choro_player.name = "ChoroFinal1"
            add_child(_choro_player)
        _choro_player.stream = stream
        _choro_player.bus = String(ctx.get("choro_bus", "Master"))
        _choro_player.volume_db = 0.0
    var chiado_stream = ctx["chiado_stream"] \
        if ctx.has("chiado_stream") else CHIADO_PADRAO
    if chiado_stream is AudioStream:
        if _chiado_player == null:
            _chiado_player = AudioStreamPlayer.new()
            _chiado_player.name = "ChiadoFinal1"
            add_child(_chiado_player)
        var cs := (chiado_stream as AudioStream).duplicate()
        if cs is AudioStreamOggVorbis:
            (cs as AudioStreamOggVorbis).loop = true
        _chiado_player.stream = cs
        _chiado_player.bus = String(
            ctx.get("chiado_bus", "Master"))
        _chiado_player.volume_db = -60.0
    elif _chiado_player:
        _chiado_player.stream = null
    _t = 0.0
    _fase = ""
    _casa_pedido = false
    _casa_confirmado = false
    _queda_tocando = false
    _choro_tocado = false
    _expressao_atual = ""
    _estado_final = {"pronto": false}
    _ativo = true
    comecou.emit()  # T4.3 grava o registro antes do 1o frame
    # colapso imediato da casa: hook opcional, uma vez, ja
    _casa_pedido = true
    var hook = ctx.get("ao_colapsar_casa")
    if hook is Callable and (hook as Callable).is_valid():
        var retorno = (hook as Callable).call()
        _casa_confirmado = retorno is bool and bool(retorno)
    colapso_casa_pedido.emit()
    # queda junto com o disparo: ela desce nos primeiros
    # ~4,2 s (choro entra aos 0,8 s) e segura a pose final
    if _mae and _mae.has_method("tocar_animacao"):
        _queda_tocando = bool(
            _mae.tocar_animacao(ANIMACAO_QUEDA))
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


## Final nao se cancela: durante a cena devolve false e
## nao muda nada (nem ressuscita rotina). Sair e via
## pular/fim natural -> T4.3 -> encerrar().
func cancelar() -> bool:
    return false


## Teardown pos-terminou (T4.3 ao ir p/ menu, ou reset
## dev): tira o preto, restaura camera/expressao/
## visibilidade/posicao da mae e para o choro (a T4.3 le
## estado_final/estado_para_saida ANTES de encerrar). Nao se
## libera: dono do queue_free e quem chamou criar().
## Chamado com a cena rodando, nao faz nada.
func encerrar() -> void:
    if _ativo:
        return
    if _choro_player:
        _choro_player.stop()
    if _chiado_player:
        _chiado_player.stop()
    if _chiado_rect:
        _chiado_rect.visible = false
    if _quad_preto:
        _quad_preto.color = Color(0, 0, 0, 0)
        _quad_preto.visible = false
    for no in _visibilidade_antes:
        if is_instance_valid(no):
            (no as Node3D).visible = _visibilidade_antes[no]
    _visibilidade_antes.clear()
    if _mae and is_instance_valid(_mae):
        if _queda_tocando \
                and _mae.has_method("encerrar_acao_imediato"):
            _mae.encerrar_acao_imediato()
        elif _queda_tocando and _mae.has_method("parar_animacao"):
            _mae.parar_animacao(false)
        _queda_tocando = false
        _mae.position = _mae_pos_antes
        _mae.rotation = _mae_rot_antes
        if _expressao_antes != "" \
                and _mae.has_method("set_expressao"):
            _mae.set_expressao(StringName(_expressao_antes))
    if _camera and is_instance_valid(_camera):
        _camera.global_transform = _cam_transform_antes
        _camera.fov = _cam_fov_antes
    _estado_final = {"pronto": false}


## Harness de captura/check: avancar na mao via atualizar().
func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)
    set_process_unhandled_input(
        _ativo and _aceitar_input and not _manual)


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
## no fim aplica o estado final e emite terminou(false)
## uma unica vez. Lente dirigida em subpassos de 0,25 s.
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    var dt := clampf(delta, 0.0, DELTA_TETO)
    _dirigir_lente(dt)
    _t += dt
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
        "escurecimento": amostra.get("escurecimento", 0.0),
        "campanha_aprovado": CAMPANHA_APROVADO,
        "casa_colapso_pedido": _casa_pedido,
        "casa_colapso_confirmado": _casa_confirmado,
        "queda_animacao": _queda_tocando,
        "choro_tocado": _choro_tocado,
        "chiado_tocando": _chiado_player != null
            and _chiado_player.playing,
        "chiado_visivel": _chiado_rect != null
            and _chiado_rect.visible,
        "draw_calls": 1 if (_quad_preto != null
            and _quad_preto.visible) else 0,
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


## So vale depois do terminou (natural ou pulado, mesmo
## conteudo salvo "pulada"): tela preta, lente no teto,
## casa colapsada, mae sozinha, tentativa encerrada e
## rotina NAO retomavel. Sem game over/estatistica/fala.
func estado_final() -> Dictionary:
    return _estado_final.duplicate()


## Registro persistivel p/ a T4.3 gravar no comecou e no
## terminou (ver contrato no cabecalho). So tipos simples.
func estado_para_saida() -> Dictionary:
    return {
        "final": "colapso",
        "iniciado": _ativo or bool(_estado_final.get(
            "pronto", false)),
        "concluido": bool(_estado_final.get("pronto", false)),
        "tentativa_encerrada": true,
        "rotina_retomavel": false,
        "ressuscitar": false,
        "repetir_cena_ao_reabrir": false,
    }


func _concluir(pulada: bool) -> void:
    _t = DURACAO
    _concluindo = true
    _aplicar(amostra_em(DURACAO, _cam_inicio, _cam_fim, _alvo))
    _concluindo = false
    _levar_lente_ao_teto()
    if _choro_player:
        _choro_player.stop()
    if _chiado_player:
        _chiado_player.stop()
    _ativo = false
    set_process(false)
    set_process_unhandled_input(false)
    var lente_max := false
    var lente_intensidade := -1.0
    if _lente and _lente.has_method("estado"):
        var est: Dictionary = _lente.estado()
        lente_max = float(est.get("forca", 0.0)) >= 0.99
        lente_intensidade = float(est.get("intensidade", -1.0))
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "final": "colapso",
        "mae_sozinha": true, "ninguem_salva": true,
        "casa_colapso_pedido": _casa_pedido,
        "casa_colapso_confirmado": _casa_confirmado,
        "lente_no_maximo": lente_max,
        "lente_intensidade": lente_intensidade,
        "tela_preta": true, "escurecimento": 1.0,
        "camera_pos_final": _cam_fim,
        "camera_distancia_final":
            _cam_fim.distance_to(_alvo),
        "queda_animacao": _queda_tocando,
        "choro_tocado": _choro_tocado,
        "tentativa_encerrada": true,
        "rotina_retomavel": false,
        "game_over_exibido": false,
        "estatistica_exibida": false,
        "fala_explicativa": false,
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
    if _camera and is_instance_valid(_camera):
        # A1: reafirma current/FOV (player reescreve os
        # dois todo frame; prioridade 120 escreve depois)
        _camera.current = true
        _camera.fov = _cam_fov_antes
        _camera.global_position = amostra["camera_pos"]
        var alvo_pos: Vector3 = amostra["alvo_pos"]
        if _camera.global_position.distance_to(alvo_pos) > 0.01:
            _camera.look_at(alvo_pos, Vector3.UP)
    if _mae and is_instance_valid(_mae):
        # A3: modelo nao some na cena (braco encurtado/
        # 1a pessoa ocultam no player; aqui ela e o foco)
        var modelo = _mae.get("modelo")
        if modelo is Node3D:
            (modelo as Node3D).visible = true
        # com a queda animada, so o tremor minimo de soluco;
        # inclinacao procedural giraria o corpo ja curvado
        _mae.position = _mae_pos_antes + Vector3(0,
            float(amostra["mae_tremor_y"])
            * (0.4 if _queda_tocando else 1.0), 0)
        _mae.rotation = _mae_rot_antes if _queda_tocando \
            else _mae_rot_antes + Vector3(
                float(amostra["mae_inclinacao"]), 0, 0)
        var expressao := String(amostra["mae_expressao"])
        if expressao != _expressao_atual \
                and _mae.has_method("set_expressao"):
            if _mae.set_expressao(StringName(expressao)):
                _expressao_atual = expressao
    var escuro := float(amostra["escurecimento"])
    # S4: estatica visual + som pelo roteiro
    var chiado := float(amostra.get(
        "chiado_intensidade", 0.0))
    if _chiado_rect:
        _chiado_rect.visible = chiado > 0.001
        if _chiado_mat:
            _chiado_mat.set_shader_parameter(
                "intensidade", chiado)
    if _chiado_player and _chiado_player.stream:
        if chiado > 0.001 and not _concluindo:
            if not _chiado_player.playing:
                _chiado_player.play()
            _chiado_player.volume_db = float(
                amostra.get("chiado_volume_db", -60.0))
        elif _chiado_player.playing:
            _chiado_player.stop()
    if _quad_preto:
        _quad_preto.color = Color(0, 0, 0, escuro)
        _quad_preto.visible = escuro > 0.001
    if not _concluindo and not _choro_tocado \
            and _t >= CHORO_INICIO:
        _choro_tocado = true
        choro_pedido.emit()
        if _choro_player and _choro_player.stream:
            _choro_player.volume_db = \
                float(amostra["choro_volume_db"])
            _choro_player.play()
    elif _choro_player and _choro_player.playing:
        _choro_player.volume_db = \
            float(amostra["choro_volume_db"])


func _dirigir_lente(dt: float) -> void:
    if _lente == null or not _lente.has_method("atualizar"):
        return
    var restante := dt
    var passos := 0
    while restante > 0.0 and passos < 8:
        var passo := minf(restante, 0.25)
        _lente.atualizar(passo, 100.0, {})
        restante -= passo
        passos += 1


func _levar_lente_ao_teto() -> void:
    if _lente == null or not _lente.has_method("atualizar"):
        return
    # pular nao deixa a lente a meio caminho: avanca o
    # relogio dela (deterministico) ate o teto, respeitando
    # a intensidade dela (0 continua invisivel la dentro)
    for i in 48:
        if _lente.has_method("estado") and float(
                _lente.estado().get("forca", 0.0)) >= 0.995:
            break
        _lente.atualizar(0.25, 100.0, {})


# ---------- roteiro puro e deterministico ----------

static func fase_em(t: float) -> String:
    for fase in FASES:
        if t < float(fase["fim"]):
            return String(fase["id"])
    return "desaparecendo"


## Amostra do roteiro em t: camera afastando (suave, sem
## parar de vez ate o fim), alvo descendo, escurecimento
## 0 -> 1, alvo da lente, expressao/tremor/inclinacao da
## mae e choro. Mesma entrada, mesma saida, sem RNG.
static func amostra_em(t: float,
        camera_inicio := Vector3(0, CAM_ALT_INICIO,
            CAM_DIST_INICIO),
        camera_fim := Vector3(0, CAM_ALT_FIM, CAM_DIST_FIM),
        alvo := Vector3(0, ALVO_ALT_INICIO, 0)) -> Dictionary:
    var tc := clampf(t, 0.0, DURACAO)
    # afastamento comeca devagar ja na queda e so para no
    # preto: smoothstep sobre a cena inteira, sem degrau
    var u_cam := _suave(tc / DURACAO)
    var camera_pos := camera_inicio.lerp(camera_fim, u_cam)
    var alvo_pos := alvo + Vector3(0,
        lerpf(0.0, ALVO_ALT_FIM - ALVO_ALT_INICIO, u_cam), 0)
    var escurecimento := _suave(
        (tc - ESCURECER_INICIO)
        / (DURACAO - ESCURECER_INICIO))
    var lente_alvo := _suave(tc / LENTE_RAMPA_FIM)
    # soluco: tremor vertical ~1,7 Hz, envelope sobe com o
    # choro, sustenta e morre no escurecer; inclinacao p/
    # frente cresce devagar (ombros caindo, sem cair no chao)
    var envelope := _suave((tc - CHORO_INICIO) / 1.2) \
        * (1.0 - _suave((tc - 12.0) / 3.5))
    var tremor := sin(tc * TAU * 1.7) * 0.011 * envelope
    var inclinacao := 0.055 * _suave(tc / 10.0)
    var choro_ativo := tc >= CHORO_INICIO \
        and tc < CHORO_INICIO + CHORO_DURACAO
    var choro_db := lerpf(0.0, -18.0,
        _suave((tc - 10.0) / 5.0))
    # S4: chiado nasce com o choro (0,8 s), cresce ate
    # ~0,55 e some conforme o preto fecha (nunca tampa
    # a queda nem compete com o choro: teto -16 dB)
    var chiado_i := 0.55 * _suave(
        (tc - CHORO_INICIO) / 2.5) * (1.0 - escurecimento)
    var chiado_db := lerpf(-30.0, -16.0,
        clampf(chiado_i / 0.55, 0.0, 1.0))
    return {
        "t": tc, "fase": fase_em(tc),
        "camera_pos": camera_pos, "alvo_pos": alvo_pos,
        "camera_distancia": camera_pos.distance_to(alvo_pos),
        "escurecimento": escurecimento,
        "lente_alvo": lente_alvo,
        "mae_expressao": "triste" if tc < 8.0 else "exausta",
        "mae_tremor_y": tremor,
        "mae_inclinacao": inclinacao,
        "mae_sozinha": true,
        "choro_ativo": choro_ativo,
        "choro_volume_db": choro_db,
        "chiado_intensidade": chiado_i,
        "chiado_volume_db": chiado_db,
    }


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)
