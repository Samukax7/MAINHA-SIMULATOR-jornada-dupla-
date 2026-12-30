extends Node3D
## Fase I (Lista 2) I7 — diretor de cutscene leve in-engine
## (pesquisa: sem addon, sem video). Abertura do dia (8 s,
## pulavel) e fim de dia com resumo + save (6 s), reusando o
## exterior do condominio atras do letreiro do menu e a
## camera de ancora + Tween.
##
## Receita provada na pesquisa (Godot 4.8): tracks de
## PROPRIEDADE = estado que fica; track de METODO = evento
## descartavel do meio (balao/som). Skip = seek(fim, true,
## true) aplica o estado final SEM disparar o evento do meio,
## depois _finish() idempotente restaura camera/input/
## relogio. Balao de fala pausa a timeline (texto tem tempo
## de leitura variavel): 1o toque completa, 2o avanca.
## Relogio do dia pausa durante a cena (logica.set_process
## (false) — gancho existente da copia, sem API nova).
##
## Ganchos com a copia (snapshot antigo da logica; a logica
## final ja existe no principal — rebase documentado no
## README): sinais dia_comecou/dia_terminou e leitura_texto()
## da logica_dia.gd; save pelo gancho existente
## main.salvar_layout() + resumo em user://save_fim_dia.json.
## Na integracao, _salvar_gancho() e o unico ponto a trocar
## pelo save final (E1) — o resto nao conhece o formato.
##
## Ciclo de vida (2026-12-27, bug "sair e voltar buga a
## cutscene"): setup idempotente (sem conectar sinal 2x),
## cancelar() limpo p/ sair no meio da cena, _exit_tree que
## mata tween/timeline sem tocar em mouse/camera de uma cena
## morrendo, watchdog que fecha cena travada (timeline
## pausada sem balao) pelo mesmo _finish, e fim da abertura
## devolve o mouse capturado mesmo se a cena comecou com ele
## visivel (volta do menu).
##
## Em suite/screenshot/medicao o diretor nasce DESLIGADO
## (senao pausaria a logica no meio dos checks da Fase D);
## --cutscene liga, e testar() liga so durante a prova.

signal cena_comecou(tipo: String)
signal cena_terminou(tipo: String, pulada: bool)

## Tela de comandos (2026-12-28, pedido do Lukas): depois
## da cutscene de abertura do dia 1 e ANTES dela acordar --
## o _finish interpoe a tela e so devolve jogador/relogio/
## mouse no confirmar dela. Uma vez por campanha nova: o
## JOGAR do menu zera a bandeira (TelaComandos.reiniciar_
## visto); CONTINUAR so ve se nunca viu, e manha de dia > 1
## nunca ve. Skip da cutscene tambem cai na tela.
const TelaComandosScript := preload("res://tela_comandos.gd")

const DURACAO := {"abertura": 8.0, "fim_dia": 6.0}
## ancoras de camera [posicao, alvo, peso_s, veu?] por cena
## (dolly por Tween entre ancoras; abertura: exterior ->
## porta -> sala -> corredor -> porta do quarto -> cama;
## fim: o caminho inverso ate o exterior do bloco a noite).
## Correcao 2026-12-28 (Lukas: intro atravessava tudo com
## distorcoes): a rota antiga ia do corredor (4,95; planta
## y 3,0) direto p/ dentro do quarto (6,1; y 3,55), cruzando
## a divisoria x 5,42-5,58 (y 2,0-3,9) e a parede y 3,12-3,28
## -- a porta do quarto principal e o vao x 5,5 / y 3,9-4,7.
## Agora cada trecho passa por um vao real da planta
## (entrada y 0,60-1,50; norte do sofa; abertura do corredor
## x 4,5 / y 2,4-3,6; corredor norte; porta do quarto) e os
## trechos que cruzam folha fechada sao curtos e marcados
## com veu=true: o veu da timeline e calculado dos MESMOS
## pesos (antes o pico era fixo em 0,375 e o cruzamento da
## entrada caia em ~0,419, com a folha visivel atravessando
## a camera). Soma dos pesos = DURACAO da cena.
const ANCORAS := {
    "abertura": [
        [Vector3(-8.8, 3.4, 4.8), Vector3(0.0, 1.4, -1.05), 0.0],
        [Vector3(-4.2, 2.0, -1.05), Vector3(0.5, 1.3, -1.05), 1.6],
        [Vector3(-0.55, 1.7, -1.05), Vector3(2.0, 1.2, -1.6), 1.2],
        [Vector3(0.45, 1.7, -1.05), Vector3(2.2, 1.2, -2.2),
            0.7, true],
        [Vector3(0.55, 1.75, -2.95), Vector3(4.9, 1.2, -3.0), 1.1],
        [Vector3(4.95, 1.7, -3.0), Vector3(5.0, 1.2, -4.3), 1.4],
        [Vector3(5.0, 1.7, -4.3), Vector3(7.0, 1.0, -4.6), 0.8],
        [Vector3(6.0, 1.65, -4.3), Vector3(7.65, 0.7, -4.97),
            0.5, true],
        [Vector3(6.35, 1.55, -4.15), Vector3(7.65, 0.65, -4.97),
            0.7],
    ],
    "fim_dia": [
        [Vector3(6.35, 1.6, -4.15), Vector3(7.65, 0.65, -4.97),
            0.0],
        [Vector3(6.0, 1.65, -4.3), Vector3(5.0, 1.2, -4.3), 0.6],
        [Vector3(5.0, 1.7, -4.3), Vector3(4.95, 1.2, -3.0),
            0.5, true],
        [Vector3(4.95, 1.7, -3.0), Vector3(0.55, 1.2, -2.95), 0.7],
        [Vector3(0.55, 1.75, -2.95), Vector3(0.45, 1.2, -1.05),
            1.1],
        [Vector3(0.45, 1.7, -1.05), Vector3(-0.85, 1.3, -1.05),
            0.9],
        [Vector3(-0.55, 1.7, -1.05), Vector3(-4.2, 1.6, -1.05),
            0.6, true],
        [Vector3(-4.2, 2.2, -1.05), Vector3(2.0, 1.8, -1.5), 0.8],
        [Vector3(-10.5, 5.4, 9.5), Vector3(3.5, 2.8, -2.5), 0.8],
    ],
}

var escala_tempo := 1.0  # testes aceleram sem mudar a cena
var habilitado := true
var mostrar_comandos := true  # suite desliga durante a prova

var _main
var _camera: Camera3D
var _tocador: AnimationPlayer
var _camada: CanvasLayer
var _barra_cima: ColorRect
var _barra_baixo: ColorRect
var _veu: ColorRect
var _legenda: Label
var _balao: PanelContainer
var _dica_pular: Label  # N03
var _balao_texto: Label
var _rodando := ""
var _tween_camera: Tween
var _balao_pausado := false
var _balao_completo := ""
var _balao_chars := 0.0
var _eventos_meio := 0       # prova do skip (nao pode subir)
var _estado_final := 0.0     # propriedade da timeline
var _salvou_fim_dia := false
var _resumo_visivel := false
var _resumo_pendente := false  # painel da logica escondido na cena
var _mouse_antes := Input.MOUSE_MODE_CAPTURED
var _tempo_cena := 0.0  # watchdog: tempo real sem balao
var _logica_pausada := false
var _hud_antes := {}  # prompt/ajuda escondidos durante a cena
var _dia_cena := 0
var _tela_comandos  # TelaComandos aberta pos-abertura
var _comandos_pulada := false  # skip guardado p/ o sinal


func setup(main) -> void:
    if _camera != null:
        return  # setup 2x duplicava overlay e conexoes
    _main = main
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--validar") or a.begins_with("--teste") \
                or a.begins_with("--screenshot") \
                or a.begins_with("--medir"):
            habilitado = false
        elif a == "--cutscene":
            habilitado = true
    _camera = Camera3D.new()
    _camera.name = "CameraCutscene"
    _camera.fov = 58.0
    # near default (0,05) com far 160 = precisao de depth
    # pobre e shimmer/distorcao nas superficies sobrepostas
    # da casa; 0,25 mantem a rota (folga > 0,4 m dos vaos)
    _camera.near = 0.25
    _camera.far = 160.0
    _camera.cull_mask = 0xFFFFF  # ve todos os comodos/exterior
    add_child(_camera)
    _tocador = AnimationPlayer.new()
    _tocador.name = "TimelineCutscene"
    add_child(_tocador)
    _montar_overlay()
    var logica = main.get("_logica")
    if logica:
        if logica.has_signal("dia_comecou") and not \
                logica.dia_comecou.is_connected(_ao_dia_comecou):
            logica.dia_comecou.connect(_ao_dia_comecou)
        if logica.has_signal("dia_terminou") and not \
                logica.dia_terminou.is_connected(_ao_dia_terminou):
            logica.dia_terminou.connect(_ao_dia_terminou)


func _montar_overlay() -> void:
    _camada = CanvasLayer.new()
    _camada.layer = 20
    add_child(_camada)
    for nome in ["BarraCima", "BarraBaixo"]:
        var barra := ColorRect.new()
        barra.name = nome
        barra.color = Color(0.05, 0.03, 0.09, 1.0)
        barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
        barra.set_anchors_preset(
            Control.PRESET_TOP_WIDE if nome == "BarraCima"
            else Control.PRESET_BOTTOM_WIDE)
        barra.custom_minimum_size = Vector2(0, 0)
        barra.size = Vector2(1280, 0)
        _camada.add_child(barra)
        if nome == "BarraCima":
            _barra_cima = barra
        else:
            _barra_baixo = barra
    _veu = ColorRect.new()
    _veu.name = "VeuCutscene"
    _veu.color = Color(0.05, 0.03, 0.09, 0.0)
    _veu.set_anchors_preset(Control.PRESET_FULL_RECT)
    _veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _camada.add_child(_veu)
    _legenda = Label.new()
    _legenda.name = "LegendaCutscene"
    _legenda.set_anchors_preset(Control.PRESET_CENTER_TOP)
    _legenda.position = Vector2(-300, 86)
    _legenda.size = Vector2(600, 60)
    _legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _legenda.add_theme_font_size_override("font_size", 44)
    _legenda.add_theme_color_override("font_color",
        Color(0.99, 0.95, 0.88))
    _legenda.add_theme_color_override("font_shadow_color",
        Color(0.10, 0.05, 0.08, 0.9))
    _legenda.add_theme_constant_override("shadow_offset_x", 2)
    _legenda.add_theme_constant_override("shadow_offset_y", 2)
    _legenda.visible = false
    _camada.add_child(_legenda)
    _balao = PanelContainer.new()
    _balao.name = "BalaoCutscene"
    _balao.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _balao.position = Vector2(-320, -190)
    _balao.size = Vector2(640, 96)
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(1.0, 0.99, 0.96, 0.97)
    estilo.border_color = Color(0.42, 0.23, 0.17)
    estilo.set_border_width_all(3)
    estilo.set_corner_radius_all(22)
    _balao.add_theme_stylebox_override("panel", estilo)
    _balao_texto = Label.new()
    _balao_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _balao_texto.add_theme_font_size_override("font_size", 24)
    _balao_texto.add_theme_color_override("font_color",
        Color(0.16, 0.12, 0.10))
    _balao.add_child(_balao_texto)
    _balao.visible = false
    _camada.add_child(_balao)
    # N03: dica discreta de pular/avancar, aparece apos ~1 s
    # de cena (ver _process) e some ao pular/terminar
    _dica_pular = Label.new()
    _dica_pular.name = "DicaPularCutscene"
    _dica_pular.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _dica_pular.position = Vector2(-430, -52)
    _dica_pular.size = Vector2(414, 36)
    _dica_pular.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_RIGHT
    _dica_pular.add_theme_font_size_override("font_size", 18)
    _dica_pular.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.85))
    _dica_pular.add_theme_color_override("font_shadow_color",
        Color(0.05, 0.03, 0.09, 0.9))
    _dica_pular.add_theme_constant_override(
        "shadow_offset_x", 2)
    _dica_pular.add_theme_constant_override(
        "shadow_offset_y", 2)
    _dica_pular.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _dica_pular.visible = false
    _camada.add_child(_dica_pular)


func _painel_leitura():
    var logica = _main.get("_logica")
    if logica:
        return logica.get("_leitura_painel")
    return null


func rodando() -> bool:
    return _rodando != ""


## Devolve a camera do jogo E a mascara de comodos dela: a
## leveza segue a camera atual, entao durante a cena ela
## aplicou a mascara na CameraCutscene; sem reaplicar aqui,
## a camera do jogo ficava com a mascara de antes da cena
## (quarto sumia ate sair e voltar).
func _devolver_camera() -> void:
    var camera_jogo: Camera3D = _main.get("_camera")
    if camera_jogo and is_instance_valid(camera_jogo):
        camera_jogo.current = true
    var leveza = _main.get("_leveza")
    if leveza and is_instance_valid(leveza) \
            and leveza.has_method("reaplicar_mascara"):
        leveza.reaplicar_mascara()


func tipo_atual() -> String:
    return _rodando


func _ao_dia_comecou(dia: int) -> void:
    if habilitado:
        tocar_abertura(dia)


func _ao_dia_terminou(dia: int, _leitura: String) -> void:
    if habilitado:
        tocar_fim_dia(dia)


func tocar_abertura(dia: int) -> bool:
    _dia_cena = dia
    return _tocar("abertura", "DIA %d" % dia)


func tocar_fim_dia(dia: int) -> bool:
    _dia_cena = dia
    return _tocar("fim_dia", "FIM DO DIA %d" % dia)


## Portao da tela de comandos: so abertura do dia 1, so se
## nunca viu nesta campanha (JOGAR zera a bandeira), so com
## o diretor habilitado. Puro p/ a suite provar sem UI.
func deve_mostrar_comandos(tipo: String, dia: int) -> bool:
    return mostrar_comandos and habilitado \
        and tipo == "abertura" and dia == 1 \
        and not TelaComandosScript.ja_viu()


func comandos_abertos() -> bool:
    return _tela_comandos != null \
        and is_instance_valid(_tela_comandos) \
        and _tela_comandos.aberta()


func _tocar(tipo: String, legenda: String) -> bool:
    if rodando() or not is_inside_tree() \
            or not is_instance_valid(_main):
        return false
    if _main.has_meta("modo_menu") \
            and bool(_main.get_meta("modo_menu")):
        return false  # fundo de menu nao toca cutscene
    _rodando = tipo
    _tempo_cena = 0.0
    _estado_final = 0.0
    _salvou_fim_dia = false
    _resumo_visivel = false
    _resumo_pendente = false
    if tipo == "fim_dia":
        # a logica mostra o painel de leitura ANTES de emitir
        # dia_terminou: sem esconder, o resumo fica por cima
        # da cutscene inteira. Volta no _finish (skip incluso)
        var painel = _painel_leitura()
        if painel and painel.visible:
            painel.visible = false
            _resumo_pendente = true
    _balao_pausado = false
    _balao.visible = false
    # trava cirurgica: input da mae + relogio; nada de
    # get_tree().paused (filho/gato/exterior seguem vivos)
    _mouse_antes = Input.mouse_mode
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    var jogador = _main.get("_jogador")
    if jogador:
        jogador.velocity = Vector3.ZERO
        jogador.set_physics_process(false)
        jogador.set_process_unhandled_input(false)
    var logica = _main.get("_logica")
    if logica and logica.ativo:
        logica.set_process(false)
        _logica_pausada = true
    _hud_antes.clear()
    for nome in ["_prompt", "_ajuda", "_titulo", "_legenda"]:
        var hud = _main.get(nome)
        if hud:
            _hud_antes[nome] = hud.visible
            hud.visible = false
    _legenda.text = legenda
    _legenda.visible = true
    _camera.current = true
    _montar_timeline(tipo)
    _tocador.speed_scale = escala_tempo
    _tocador.play("cena")
    _dolly(tipo)
    cena_comecou.emit(tipo)
    return true


## Timeline: letterbox + veu + legenda sao PROPRIEDADE
## (estado que o skip aplica); o balao do meio e METODO
## (evento descartavel que o skip nao dispara).
func _montar_timeline(tipo: String) -> void:
    var duracao: float = DURACAO[tipo]
    var anim := Animation.new()
    anim.length = duracao
    var t_barra := anim.add_track(Animation.TYPE_VALUE)
    anim.track_set_path(t_barra,
        NodePath(".:_altura_letterbox"))
    anim.track_insert_key(t_barra, 0.0, 0.0)
    anim.track_insert_key(t_barra, 0.7, 74.0)
    anim.track_insert_key(t_barra, duracao - 0.7, 74.0)
    anim.track_insert_key(t_barra, duracao, 0.0)
    var t_veu := anim.add_track(Animation.TYPE_VALUE)
    anim.track_set_path(t_veu, NodePath(".:_alpha_veu"))
    anim.track_insert_key(t_veu, 0.0, 0.85)
    anim.track_insert_key(t_veu, 1.1, 0.0)
    # veu cobre CADA travessia de folha fechada (trechos
    # veu=true das ancoras), com os tempos calculados dos
    # mesmos pesos do dolly: pico no meio do trecho curto,
    # zero nas pontas -- a folha nunca aparece atravessando
    var acumulado := 0.0
    for i in range(1, ANCORAS[tipo].size()):
        var ancora: Array = ANCORAS[tipo][i]
        var peso := float(ancora[2])
        if ancora.size() > 3 and bool(ancora[3]):
            anim.track_insert_key(t_veu, acumulado, 0.0)
            anim.track_insert_key(t_veu,
                acumulado + peso * 0.5, 0.92)
            anim.track_insert_key(t_veu, acumulado + peso, 0.0)
        acumulado += peso
    if tipo == "fim_dia":
        anim.track_insert_key(t_veu, duracao - 1.2, 0.0)
        anim.track_insert_key(t_veu, duracao, 0.55)
    else:
        anim.track_insert_key(t_veu, duracao, 0.0)
    var t_final := anim.add_track(Animation.TYPE_VALUE)
    anim.track_set_path(t_final, NodePath(".:_estado_final"))
    anim.value_track_set_update_mode(t_final,
        Animation.UPDATE_DISCRETE)
    anim.track_insert_key(t_final, 0.0, 0.0)
    anim.track_insert_key(t_final, duracao, 1.0)
    var t_metodo := anim.add_track(Animation.TYPE_METHOD)
    anim.track_set_path(t_metodo, NodePath("."))
    # balao onde a camera esta bonita: abertura ja na sala
    # a caminho do corredor (4,4 s de 8), fim de dia ja no
    # exterior do bloco
    var fator_balao := 0.55 if tipo == "abertura" else 0.88
    anim.track_insert_key(t_metodo, duracao * fator_balao,
        {"method": "_evento_meio", "args": []})
    if _tocador.has_animation_library(""):
        _tocador.remove_animation_library("")
    var biblioteca := AnimationLibrary.new()
    biblioteca.add_animation("cena", anim)
    _tocador.add_animation_library("", biblioteca)
    if not _tocador.animation_finished.is_connected(
            _ao_timeline_fim):
        _tocador.animation_finished.connect(_ao_timeline_fim)


var _altura_letterbox := 0.0:
    set(valor):
        _altura_letterbox = valor
        if _barra_cima:
            _barra_cima.offset_top = 0.0
            _barra_cima.offset_bottom = valor
            _barra_baixo.offset_top = -valor
            _barra_baixo.offset_bottom = 0.0

var _alpha_veu := 0.0:
    set(valor):
        _alpha_veu = valor
        if _veu:
            var c := _veu.color
            c.a = valor
            _veu.color = c


func _dolly(tipo: String) -> void:
    var ancoras: Array = ANCORAS[tipo]
    var primeira: Array = ancoras[0]
    _camera.global_position = primeira[0]
    _camera.look_at(primeira[1], Vector3.UP)
    if _tween_camera:
        _tween_camera.kill()
    _tween_camera = create_tween()
    for i in range(1, ancoras.size()):
        var pos: Vector3 = ancoras[i][0]
        var alvo: Vector3 = ancoras[i][1]
        var trecho := float(ancoras[i][2]) / escala_tempo
        # captura o inicio do trecho por callback, nao por
        # t == 0: o tween_method nem sempre chama com t
        # exatamente 0 e o _cam_de velho (origem do trecho
        # anterior, ou ZERO na 1a cena) fazia a camera pular
        # e atravessar a casa de volta -- parte da distorcao
        _tween_camera.tween_callback(_iniciar_trecho)
        _tween_camera.tween_method(
            _mover_camera.bind(pos, alvo),
            0.0, 1.0, trecho).set_trans(Tween.TRANS_SINE) \
            .set_ease(Tween.EASE_IN_OUT)


var _cam_de := Vector3.ZERO
var _cam_alvo_de := Vector3.ZERO


func _iniciar_trecho() -> void:
    _cam_de = _camera.global_position
    _cam_alvo_de = _cam_de - _camera.global_transform.basis.z


func _mover_camera(t: float, pos: Vector3, alvo: Vector3) -> void:
    _camera.global_position = _cam_de.lerp(pos, t)
    var olhar := _cam_alvo_de.lerp(alvo, t)
    if _camera.global_position.distance_to(olhar) > 0.05:
        _camera.look_at(olhar, Vector3.UP)


## Evento do meio (descartavel): balao placeholder que pausa
## a cena. Sem dialogo definitivo (decisao aberta) — texto
## generico de ritual, trocavel sem tocar no diretor.
func _evento_meio() -> void:
    if not rodando():
        return  # method track deferred apos skip/cancelar
    _eventos_meio += 1
    var texto := "…mais um dia." if _rodando == "abertura" \
        else "…o dia terminou."
    dizer(texto)


## Balao que pausa a cena: timeline e dolly congelam ate o
## jogador avancar (1o toque completa o typewriter).
func dizer(texto: String) -> void:
    if not rodando():
        return
    _balao_completo = texto
    _balao_chars = 0.0
    _balao_texto.text = ""
    _balao.visible = true
    _balao_pausado = true
    _tocador.pause()
    if _tween_camera:
        _tween_camera.pause()


## N03: texto da dica na lingua do dispositivo; com balao
## aberto ela ensina a continuar, sem balao ensina a pular.
func _texto_dica_pular() -> String:
    var disp: String = TelaComandosScript.dispositivo_atual()
    if _balao_pausado:
        match disp:
            "controle":
                return "✕ — continuar"
            "touch":
                return "toque — continuar"
            _:
                return "E — continuar"
    match disp:
        "controle":
            return "✕ — pular"
        "touch":
            return "toque — pular"
        _:
            return "clique ou aperte E para pular"


func _avancar_balao() -> void:
    if _balao_chars < _balao_completo.length():
        _balao_chars = _balao_completo.length()
        _balao_texto.text = _balao_completo
        return
    _balao.visible = false
    _balao_pausado = false
    _tocador.play()
    if _tween_camera:
        _tween_camera.play()


## Cancelar limpo (sair pro menu no meio da cena, ou quem
## chamou desistiu): restaura input/relogio/HUD e mouse
## visivel, SEM salvar nem mostrar resumo de fim de dia.
## Depois dele, tocar de novo funciona do zero.
func cancelar() -> bool:
    if comandos_abertos():
        # sair pro menu com a tela de comandos aberta: fecha
        # sem marcar visto (a proxima campanha nova mostra
        # de novo) e devolve tudo com o mouse visivel
        _tela_comandos.fechar_sem_marcar()
        _tela_comandos = null
        _restaurar_apos_cena("abertura", true, true)
        return true
    if not rodando():
        return false
    var tipo := _rodando
    _rodando = ""
    _tempo_cena = 0.0
    if _tween_camera:
        _tween_camera.kill()
        _tween_camera = null
    if _tocador:
        _tocador.stop(true)
    _altura_letterbox = 0.0
    _alpha_veu = 0.0
    _legenda.visible = false
    _balao.visible = false
    _balao_pausado = false
    if _dica_pular:
        _dica_pular.visible = false
    if is_instance_valid(_main):
        for nome in _hud_antes:
            var hud = _main.get(nome)
            if hud and is_instance_valid(hud):
                hud.visible = bool(_hud_antes[nome])
        _devolver_camera()
        var jogador = _main.get("_jogador")
        if jogador and is_instance_valid(jogador):
            jogador.set_physics_process(true)
            jogador.set_process_unhandled_input(true)
        var logica = _main.get("_logica")
        if logica and is_instance_valid(logica) \
                and _logica_pausada:
            logica.set_process(true)
        if _resumo_pendente:
            var painel = _painel_leitura()
            if painel and is_instance_valid(painel):
                painel.visible = true
            _resumo_pendente = false
    _hud_antes.clear()
    _logica_pausada = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    cena_terminou.emit(tipo, true)
    return true


## Cena trocada no meio da cutscene (menu principal): mata
## tween/timeline e solta o estado, sem restaurar mouse/
## camera numa arvore que esta morrendo -- a proxima cena
## nasce com diretor novo e estado limpo.
func _exit_tree() -> void:
    if _tween_camera:
        _tween_camera.kill()
        _tween_camera = null
    if _tocador:
        _tocador.stop(true)
    _rodando = ""
    _balao_pausado = false
    _logica_pausada = false
    _hud_antes.clear()
    _tela_comandos = null


## Skip: aplica o estado final sem evento do meio (receita
## seek provada) e fecha pelo mesmo _finish do fim natural.
func pular() -> bool:
    if not rodando():
        return false
    _tocador.seek(float(DURACAO[_rodando]), true, true)
    _finish(true)
    return true


func _ao_timeline_fim(_nome: StringName) -> void:
    _finish(false)


## Unico caminho de saida, idempotente: fim natural, skip e
## timeout de seguranca passam aqui. Fim de dia salva e
## mostra o resumo (painel de leitura da logica) aqui —
## inclusive no skip, sem disparar o balao do meio.
func _finish(pulada: bool) -> void:
    if not rodando():
        return
    var tipo := _rodando
    _rodando = ""
    if _tween_camera:
        _tween_camera.kill()
        _tween_camera = null
    _tocador.stop(true)  # keep_state: stop() reverteria o final
    _altura_letterbox = 0.0
    _alpha_veu = 0.0
    _legenda.visible = false
    _balao.visible = false
    _balao_pausado = false
    if _dica_pular:
        _dica_pular.visible = false
    if deve_mostrar_comandos(tipo, _dia_cena):
        # pos-cutscene, pre-despertar: camera ja e a do jogo
        # (ela deitada atras do veu), mas jogador/relogio/HUD
        # seguem travados ate o Entendi da tela de comandos
        _comandos_pulada = pulada
        _devolver_camera()
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _tela_comandos = TelaComandosScript.new()
        _tela_comandos.name = "TelaComandos"
        add_child(_tela_comandos)
        _tela_comandos.confirmado.connect(
            _ao_confirmar_comandos)
        _tela_comandos.mostrar()
        return
    _restaurar_apos_cena(tipo, pulada)


func _ao_confirmar_comandos() -> void:
    _tela_comandos = null  # a tela se libera no confirmar
    _restaurar_apos_cena("abertura", _comandos_pulada)


## Devolve HUD/camera/jogador/relogio/mouse e emite o fim.
## Separado do _finish porque a tela de comandos segura
## esta devolucao ate o jogador confirmar.
func _restaurar_apos_cena(tipo: String, pulada: bool,
        mouse_visivel := false) -> void:
    for nome in _hud_antes:
        var hud = _main.get(nome)
        if hud and is_instance_valid(hud):
            hud.visible = bool(_hud_antes[nome])
    _hud_antes.clear()
    if tipo == "fim_dia":
        _salvar_gancho()
        _resumo_visivel = true
        if _resumo_pendente:
            var painel = _painel_leitura()
            if painel:
                painel.visible = true
            _resumo_pendente = false
    _devolver_camera()
    var jogador = _main.get("_jogador")
    if jogador and is_instance_valid(jogador):
        jogador.set_physics_process(true)
        jogador.set_process_unhandled_input(true)
    var logica = _main.get("_logica")
    if logica and is_instance_valid(logica) and _logica_pausada:
        logica.set_process(true)
    _logica_pausada = false
    _tempo_cena = 0.0
    # abertura devolve o mouse capturado mesmo se a cena
    # comecou com ele visivel (ex.: logo apos voltar do menu,
    # sem clique ainda); fim de dia com resumo pede visivel
    if mouse_visivel \
            or (tipo == "fim_dia" and _resumo_visivel):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif tipo == "abertura":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    else:
        Input.mouse_mode = _mouse_antes
    cena_terminou.emit(tipo, pulada)


## Gancho de save existente na copia: layout (F6) + resumo
## do dia em JSON. Integracao: trocar SO este corpo pelo
## save final (E1 do principal); diretor nao conhece formato.
func _salvar_gancho() -> bool:
    if _salvou_fim_dia:
        return true
    var logica = _main.get("_logica")
    var dados := {
        "dia": int(logica.dia) if logica else 0,
        "hora_min": float(logica.hora_min) if logica else 0.0,
        "leitura": String(logica.leitura_texto())
            if logica and logica.has_method("leitura_texto")
            else "",
        "origem": "diretor_cutscene I7 (gancho da copia)",
    }
    var arquivo := FileAccess.open("user://save_fim_dia.json",
        FileAccess.WRITE)
    if arquivo == null:
        return false
    arquivo.store_string(JSON.stringify(dados, "  "))
    arquivo.close()
    if _main.has_method("salvar_layout"):
        _main.salvar_layout("user://save_fim_dia_layout.json")
    _salvou_fim_dia = true
    return true


func _input(event: InputEvent) -> void:
    if not rodando():
        return
    var avancou: bool = event.is_action_pressed("ui_accept") \
        or event.is_action_pressed("interagir") \
        or event.is_action_pressed("ui_cancel") \
        or (event is InputEventMouseButton
            and (event as InputEventMouseButton).pressed)
    if not avancou:
        return
    get_viewport().set_input_as_handled()
    if _balao_pausado:
        _avancar_balao()
    else:
        pular()


func _process(delta: float) -> void:
    if rodando():
        # N03: dica entra depois de ~1 s (tempo de cena sem
        # balao + balao aberto tambem ensina a continuar)
        var mostrar_dica := _tempo_cena >= 1.0 \
            or _balao_pausado
        if _dica_pular:
            _dica_pular.visible = mostrar_dica
            if mostrar_dica:
                _dica_pular.text = _texto_dica_pular()
    elif _dica_pular:
        _dica_pular.visible = false
    if rodando() and not _balao_pausado:
        _tempo_cena += delta
        # watchdog: timeline travada (pausa da arvore, tween
        # morto) nao deixa a cena pendurada pra sempre
        if _tempo_cena > float(DURACAO[_rodando]) \
                / maxf(escala_tempo, 0.01) + 15.0:
            _finish(true)
            return
    if _balao_pausado and _balao.visible:
        _balao_chars = minf(_balao_chars + delta * 42.0,
            float(_balao_completo.length()))
        _balao_texto.text = _balao_completo.substr(
            0, int(_balao_chars))


## Suite I7: skip aplica estado final sem evento do meio,
## balao pausa a timeline, fim de dia salva pelo gancho,
## relogio/input restaurados. Liga so durante a prova.
func testar() -> Dictionary:
    var habilitado_antes := habilitado
    habilitado = true
    # a prova nao abre a tela de comandos no meio dos checks
    # (ela seguraria jogador/relogio); o portao e provado a
    # parte, com cfg temporario, no fim
    var comandos_antes := mostrar_comandos
    mostrar_comandos = false
    escala_tempo = 20.0
    var eventos_antes := _eventos_meio
    var abriu := tocar_abertura(1)
    var relogio_pausado: bool = _logica_pausada \
        or not (_main.get("_logica") and _main._logica.ativo)
    # relogio pausado sem congelar o mundo: arvore nao pausa
    var mundo_vivo: bool = abriu and not get_tree().paused
    var pulou := pular()
    var skip_sem_meio: bool = abriu and pulou \
        and _eventos_meio == eventos_antes \
        and _estado_final == 1.0 and not rodando()
    # balao pausa: cena nova, dizer congela a timeline
    tocar_abertura(1)
    dizer("teste")
    var pos_pausada := _tocador.current_animation_position
    var balao_pausa: bool = _balao_pausado \
        and not _tocador.is_playing()
    _avancar_balao()  # completa typewriter
    _avancar_balao()  # avanca e retoma
    balao_pausa = balao_pausa and not _balao_pausado \
        and _tocador.is_playing() \
        and _tocador.current_animation_position >= pos_pausada
    pular()
    # skip com o balao aberto tambem fecha limpo
    tocar_abertura(1)
    dizer("teste")
    var skip_balao: bool = pular() and not rodando() \
        and not _balao.visible and not _balao_pausado
    # fim de dia: skip salva e marca resumo, sem evento do
    # meio; painel da logica some na cena e volta no fim
    var painel = _painel_leitura()
    var painel_antes: bool = painel.visible if painel else false
    if painel:
        painel.visible = true
    var eventos_antes_fim := _eventos_meio
    tocar_fim_dia(1)
    var painel_escondido: bool = painel == null \
        or not painel.visible
    pular()
    var painel_voltou: bool = painel == null or painel.visible
    if painel:
        painel.visible = painel_antes
    # save gancho escreve E le de volta com dia/leitura
    var save_lido := false
    var arquivo := FileAccess.open("user://save_fim_dia.json",
        FileAccess.READ)
    if arquivo:
        var dados = JSON.parse_string(arquivo.get_as_text())
        save_lido = dados is Dictionary \
            and dados.has("dia") and dados.has("leitura")
    var fim_ok: bool = _salvou_fim_dia and _resumo_visivel \
        and _eventos_meio == eventos_antes_fim \
        and painel_escondido and painel_voltou and save_lido
    # cancelar no meio (sair pro menu) e tocar de novo:
    # estado limpo, sem resumo/save, reentrada funciona
    tocar_abertura(1)
    var cancelou: bool = cancelar() and not rodando() \
        and not _logica_pausada and not _balao.visible
    var reentrou: bool = tocar_abertura(1) and pular() \
        and not rodando()
    escala_tempo = 1.0
    habilitado = habilitado_antes
    mostrar_comandos = comandos_antes
    # tela de comandos: portao (dia 1 + nunca viu) e
    # montagem/confirmacao nos 3 dispositivos, cfg
    # temporario p/ nao sujar a preferencia real
    var arquivo_antes: String = \
        TelaComandosScript.arquivo_prefs
    TelaComandosScript.arquivo_prefs = \
        "user://comandos_teste.cfg"
    TelaComandosScript.reiniciar_visto()
    habilitado = true
    mostrar_comandos = true
    var portao_ok: bool = deve_mostrar_comandos("abertura", 1) \
        and not deve_mostrar_comandos("abertura", 2) \
        and not deve_mostrar_comandos("fim_dia", 1)
    TelaComandosScript.marcar_visto()
    portao_ok = portao_ok \
        and not deve_mostrar_comandos("abertura", 1)
    var tela_ok := true
    for d in ["controle", "teclado", "touch"]:
        var tela = TelaComandosScript.new()
        tela.persistir_visto = false
        add_child(tela)
        tela.mostrar(d)
        tela_ok = tela_ok and tela.aberta() \
            and tela.dispositivo_mostrado() == d
        tela.confirmar()
        tela_ok = tela_ok and not tela.aberta()
    habilitado = habilitado_antes
    mostrar_comandos = comandos_antes
    TelaComandosScript.arquivo_prefs = arquivo_antes
    DirAccess.remove_absolute(ProjectSettings.globalize_path(
        "user://comandos_teste.cfg"))
    # regressao 2026-12-27: fim da cena devolve a mascara de
    # comodos na camera do jogo (cache da leveza == mascara
    # aplicada nela; antes ficava a mascara de exterior e o
    # quarto nao renderizava ate sair e voltar)
    var leveza = _main.get("_leveza")
    var camera_jogo: Camera3D = _main.get("_camera")
    var mascara_restaurada: bool = leveza == null \
        or camera_jogo == null \
        or camera_jogo.cull_mask \
            == int(leveza.get("_mascara_atual"))
    return {
        "cancelar_limpo": cancelou,
        "reentrada_apos_cancelar": reentrou,
        "skip_sem_evento_meio": skip_sem_meio and skip_balao,
        "balao_pausa_cena": balao_pausa,
        "fim_dia_salva_resumo": fim_ok,
        "relogio_pausado_na_cena": relogio_pausado,
        "mundo_vivo": mundo_vivo,
        "restaurado": not rodando() and not _logica_pausada
            and mascara_restaurada,
        "tela_comandos_portao_e_3_dispositivos":
            portao_ok and tela_ok,
    }
