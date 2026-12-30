extends CanvasLayer
## Sistema de controles (2026-12-28, pedido do Lukas):
## verbos em vez de teclas, nos tres dispositivos.
##
## Decisao do Lukas que manda aqui: pegar e soltar no MESMO
## botao (X/E/toque). O/F e so recusar/cancelar/fechar
## painel -- nunca pousa objeto nem solta o colo (colo
## solta no quadrado/T de novo, como o prompt ja dizia).
## O F de "devolver ao lugar de origem" continua existindo
## como cancelar a pegada; pousar onde mira e sempre o E.
##
## Estrategia: traducao, nao reescrita. Joypad e touch
## viram a tecla que os handlers atuais ja escutam
## (Input.parse_input_event), entao main/logica/modulos
## nao mudam. Tecla real nunca e traduzida (sem duplicar):
## so o F ganha contexto novo (escolha/painel/posicionar),
## porque recusar hoje mora no Y e fechar painel no Esc.
## Atalhos escondidos antigos (Y B N P M J L G X O H...)
## seguem funcionando fora da superficie.
##
## Instanciado pela hud_nova.gd (setup), sem hook no
## main.gd. Le estado do main por referencia (so leitura
## + _avisar/_atualizar_mira), igual aos outros modulos.

# JoyButton (enum conferido no Godot 4.8): X=0 O=1
# quadrado=2 triangulo=3 Create=4 Options=6 L3=7 R3=8
# L1=9 R1=10 D-pad cima/baixo/esq/dir=11/12/13/14.
# L2/R2 sao eixos (JOY_AXIS_TRIGGER_LEFT/RIGHT = 4/5).
const BTN_X := 0
const BTN_O := 1
const BTN_QUADRADO := 2
const BTN_TRIANGULO := 3
const BTN_CREATE := 4
const BTN_OPTIONS := 6
const BTN_L3 := 7
const BTN_R3 := 8
const BTN_L1 := 9
const BTN_R1 := 10
const BTN_DPAD_CIMA := 11
const BTN_DPAD_BAIXO := 12
const BTN_DPAD_ESQ := 13
const BTN_DPAD_DIR := 14

const DISP_TECLADO := "teclado"
const DISP_CONTROLE := "controle"
const DISP_TOUCH := "touch"

# glifo por verbo em cada dispositivo (touch: sem tecla)
const GLIFOS := {
    "mexer": {"teclado": "E", "controle": "✕", "touch": ""},
    "cuidar": {"teclado": "E", "controle": "✕", "touch": ""},
    "voltar": {"teclado": "F", "controle": "○", "touch": ""},
    "celular": {"teclado": "C", "controle": "△", "touch": ""},
    "inventario": {"teclado": "I", "controle": "L1", "touch": ""},
    "status": {"teclado": "CTRL", "controle": "L2", "touch": ""},
    "roda": {"teclado": "botão direito", "controle": "R1",
        "touch": "segurar"},
    "pessoa": {"teclado": "V", "controle": "R3", "touch": ""},
    "correr": {"teclado": "Shift", "controle": "L3", "touch": ""},
    "pausa": {"teclado": "Esc", "controle": "Options", "touch": ""},
    "chamar": {"teclado": "Y", "controle": "↑", "touch": ""},
    "foto": {"teclado": "X", "controle": "Create", "touch": ""},
}

const TOQUE_LONGO_SEG := 0.45
const TOQUE_MIRA_SEG := 0.12
const TOQUE_ARRASTO_PX := 26.0
const TOQUE_TOLERANCIA_PX := 30.0
# Espelho dos ALCANCE_* do main.gd (2026-12-29, distancia
# de selecao menor a pedido do Lukas): toque = mao 1.6 +
# folga do dedo; arrumar e TV-com-controle sao as mesmas
# excecoes nomeadas do raio exato.
const ALCANCE_TOQUE := 1.75
const ALCANCE_TOQUE_ARRUMAR := 2.75
const ALCANCE_TOQUE_TV := 4.2

var _main
var _hud
var _dispositivo := DISP_TECLADO
# teclas sinteticas a caminho: [keycode, pressed, expira_ms]
# p/ o proprio _input nao confundir injecao com teclado real
var _injetadas: Array = []
var _ultima_tecla_injetada := 0  # leitura p/ check headless
var _historico_injecoes: Array = []

# roda contextual
var _roda_raiz: Control
var _roda_centro: Label
var _roda_itens: Array = []
var _roda_rotulos: Array = []
var _roda_selecionado := -1
var _roda_origem := ""  # "controle" | "mouse"
var _roda_vetor_mouse := Vector2.ZERO
var _roda_selecao_origem := ""  # "analogico"|"dpad"|"mouse"

# folha de acoes (touch longo / reserva)
var _folha_raiz: PanelContainer
var _folha_caixa: VBoxContainer
var _folha_itens: Array = []

# chip do toque (verbo acima do polegar) + botao voltar touch
var _chip_toque: Label
var _btn_voltar_touch: Button

# gestos touch por indice de dedo
var _gestos := {}
var _status_l2 := false
# prompt: instance_id -> [original, ultimo_escrito]
var _prompts_vistos := {}


func setup(main, hud) -> void:
    _main = main
    _hud = hud
    layer = 6
    process_mode = Node.PROCESS_MODE_ALWAYS
    # depois da HUD (100): reescreve prompt ja arbitrado
    process_priority = 110
    _criar_roda()
    _criar_folha()
    _criar_chip_e_voltar()
    # [dev] foto da roda/folha na cena real (Xvfb):
    # --screenshot-controles=<dir> abre, salva e sai
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screenshot-controles="):
            _screenshot_dev(arg.trim_prefix(
                "--screenshot-controles="))


func _screenshot_dev(dir: String) -> void:
    for i in 90:
        await get_tree().process_frame
    if not _em_jogo() or _main._filho == null:
        get_tree().quit(1)
        return
    var filho = _main._filho
    _jogador().ir_para(
        filho.global_position + Vector3(1.3, 0.05, 0.4),
        filho.global_position + Vector3(0, 0.6, 0))
    for i in 30:
        await get_tree().process_frame
    _definir_dispositivo(DISP_CONTROLE)
    _abrir_roda("controle")
    _roda_selecao_origem = "dpad"
    _roda_selecionar_por_vetor(Vector2.RIGHT, 0.5)
    for i in 20:
        await get_tree().process_frame
    get_viewport().get_texture().get_image() \
        .save_png(dir + "/roda-filho.png")
    print("SHOT_CONTROLES roda itens=",
        _roda_itens.size(), " sel=", _roda_selecionado)
    _fechar_roda(false)
    _definir_dispositivo(DISP_TOUCH)
    _abrir_folha(true)
    for i in 20:
        await get_tree().process_frame
    get_viewport().get_texture().get_image() \
        .save_png(dir + "/folha-touch.png")
    print("SHOT_CONTROLES folha=", folha_aberta())
    get_tree().quit(0)


# ---------- dispositivo / rotulos ----------

func dispositivo_atual() -> String:
    return _dispositivo


func glifo(verbo: String) -> String:
    var por_disp: Dictionary = GLIFOS.get(verbo, {})
    return String(por_disp.get(_dispositivo, ""))


## "E — Pegar" / "✕ — Pegar" / "Pegar" (touch sem tecla).
func rotulo_prompt(verbo: String, texto: String) -> String:
    var g := glifo(verbo)
    if g == "":
        return texto
    return "%s — %s" % [g, texto]


func _definir_dispositivo(novo: String) -> void:
    if novo == _dispositivo:
        return
    _dispositivo = novo
    _prompts_vistos.clear()  # forca retraducao dos prompts
    if _hud:
        if novo == DISP_TOUCH:
            _hud.definir_modo_touch(true)
        elif _hud.modo_touch():
            _hud.definir_modo_touch(false)
        if _hud.has_method("atualizar_indicador_guia"):
            _hud.atualizar_indicador_guia(
                "H" if novo == DISP_TECLADO else
                ("Options" if novo == DISP_CONTROLE else ""))
    if _btn_voltar_touch:
        _btn_voltar_touch.visible = novo == DISP_TOUCH


# ---------- injecao de tecla (mesmo caminho do teclado) ----------

func _apertar(codigo: int) -> void:
    _ultima_tecla_injetada = codigo
    _historico_injecoes.append(codigo)
    for pressionada in [true, false]:
        var evento := InputEventKey.new()
        evento.keycode = codigo as Key
        evento.physical_keycode = codigo as Key
        evento.pressed = pressionada
        evento.set_meta("injetada", true)
        _injetadas.append([codigo, pressionada,
            Time.get_ticks_msec() + 600])
        Input.parse_input_event(evento)


func _eh_injetada(evento: InputEventKey) -> bool:
    var agora := Time.get_ticks_msec()
    for i in range(_injetadas.size() - 1, -1, -1):
        var reg: Array = _injetadas[i]
        if agora > int(reg[2]):
            _injetadas.remove_at(i)
        elif int(reg[0]) == int(evento.keycode) \
                and bool(reg[1]) == evento.pressed:
            _injetadas.remove_at(i)
            return true
    return false


# ---------- estado do jogo (so leitura) ----------

func _jogador():
    return _main._jogador if _main else null


func _logica():
    return _main._logica if _main else null


func _em_jogo() -> bool:
    return _main != null and not bool(_main.get("_modo_menu"))


func _painel_aberto() -> bool:
    if not _em_jogo():
        return false
    if _main.has_method("_painel_hud_aberto"):
        return bool(_main._painel_hud_aberto())
    return false


func _modal_aberto() -> bool:
    return _em_jogo() and bool(_main._modal_aberto())


func _escolha_ativa() -> bool:
    var logica = _logica()
    return logica != null and logica.ativo \
        and not (logica.get("_escolha") as Dictionary).is_empty()


func _canal_ativo() -> bool:
    var logica = _logica()
    return logica != null and logica.ativo \
        and not (logica.get("_canal") as Dictionary).is_empty()


func _no_colo() -> bool:
    var logica = _logica()
    return logica != null and logica.ativo and logica.no_colo()


func _item_na_mao() -> String:
    return String(_main._item_na_mao()) if _em_jogo() else ""


func _posicionando() -> bool:
    return _em_jogo() and String(_main.get("_posicionando")) != ""


func _dist_filho() -> float:
    if not _em_jogo() or _main._filho == null \
            or _jogador() == null:
        return INF
    var d: Vector3 = _jogador().global_position \
        - _main._filho.global_position
    d.y = 0.0
    return d.length()


func _perto_filho() -> bool:
    return _dist_filho() <= 2.6 or _no_colo()


func _avisar(texto: String) -> void:
    if _em_jogo():
        _main._avisar(texto)


# ---------- acao unica (pedido do Lukas 2026-12-29) ----------
## Um botao de acao so nos tres dispositivos: toque no
## alvo, E/clique no PC e X no controle confirmam a acao
## SELECIONADA pela mira/contexto, sem o jogador precisar
## saber se por baixo era E, T ou R. T/R continuam como
## atalho escondido (handlers intactos); a superficie
## (prompt/ajuda) so ensina o botao unico.
## Prioridade = o que a tela ja mostra como selecionado:
## escolha pendente (aceitar) > corpo sentado/deitado/
## carregando (E de sempre) > o que a mira atinge (porta,
## armario, objeto: E abre/fecha/pega/pousa) > acao de
## cuidar do lugar (T: lavar, colo, divida...) > brin-
## quedo/roupa (R) > dancar (M) > E generico (levantar,
## roupa do filho por proximidade...).
func tecla_acao_unica() -> int:
    if not _em_jogo():
        return KEY_E
    if _escolha_ativa():
        return KEY_T  # confirmar = aceitar a escolha
    if _posicionando() or _carregando_algo():
        return KEY_E
    if String(_main.get("_deitada_em")) != "" \
            or String(_main.get("_sentado_em")) != "" \
            or bool(_main.get("_preparando")):
        return KEY_E
    if _main._casa and _main._casa.has_method("usando_vaso") \
            and _main._casa.usando_vaso():
        return KEY_E
    if String(_main.get("_mirada")) != "":
        return KEY_E  # a mira manda: porta/armario/objeto
    var logica = _logica()
    if logica and logica.ativo and not _canal_ativo():
        var acao: Dictionary = logica._acao_contextual()
        if not acao.is_empty() \
                and String(acao.get("tipo", "")) != "info":
            return KEY_T
    if _main._fase_a \
            and _main._fase_a.has_method("brinquedos_roupa"):
        var brinq = _main._fase_a.brinquedos_roupa()
        if brinq and brinq.has_method("acao_r"):
            var acao_r: Dictionary = brinq.acao_r()
            if not acao_r.is_empty() \
                    and String(acao_r.get("tipo", "")) != "info":
                return KEY_R
    if _main._fase_a \
            and _main._fase_a.has_method("tv_danca_desenho"):
        var tv = _main._fase_a.tv_danca_desenho()
        if tv and tv.get("_prompt") \
                and tv._prompt.visible \
                and tv._prompt.text != "":
            return KEY_M
    return KEY_E


## Confirma a acao selecionada; devolve a tecla disparada
## (leitura p/ check). Roda/folha abertas confirmam nelas.
func confirmar_acao() -> int:
    if roda_aberta():
        _fechar_roda(true)
        return KEY_E
    if folha_aberta():
        return 0  # folha e toque nos itens, nao confirmacao
    var tecla := tecla_acao_unica()
    _apertar(tecla)
    return tecla


## Check headless (--teste-acao-unica): toque na porta
## abre e fecha SEM mouse capturado (condicao do celular),
## resolver prioriza escolha>mira>cuidar e prompt ensina
## um botao so nos tres dispositivos.
func testar_acao_unica() -> void:
    var ok := true
    _definir_dispositivo(DISP_TOUCH)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    await _main._mirar_de(Vector2(-0.9, 1.05),
        Vector2(0.05, 1.05), 1.05)
    var mirada_ok: bool = String(_main.get("_mirada")) \
        == "porta:entrada"
    var antes: bool = _main._portas["entrada"]["aberta"]
    var alvo := {"tipo": "mundo", "id": "porta:entrada",
        "pos3d": Vector3(0.04, 1.05, -1.05)}
    _executar_toque(alvo, true)
    for i in 6:
        await get_tree().process_frame
    var abriu: bool = _main._portas["entrada"]["aberta"] \
        != antes
    _main._atualizar_mira()
    _executar_toque(alvo, true)
    for i in 6:
        await get_tree().process_frame
    var fechou: bool = _main._portas["entrada"]["aberta"] \
        == antes
    print("TESTE_ACAO_UNICA toque_porta mirada=",
        _main.get("_mirada"), " abriu=", abriu,
        " fechou=", fechou, " ",
        "OK" if mirada_ok and abriu and fechou else "FALHOU")
    ok = ok and mirada_ok and abriu and fechou
    # resolver: escolha pendente confirma no cuidar (T
    # por baixo), mira em algo confirma no E
    var logica = _logica()
    var escolha_antes: Dictionary = logica._escolha
    var ativo_antes: bool = logica.ativo
    logica.ativo = true
    logica._escolha = {"tipo": "teste", "rotulo": "x",
        "valor": 1}
    var tecla_escolha := tecla_acao_unica()
    logica._escolha = escolha_antes
    logica.ativo = ativo_antes
    _main._mirada = "porta:entrada"
    var tecla_mira := tecla_acao_unica()
    _main._atualizar_mira()
    print("TESTE_ACAO_UNICA resolver escolha=", tecla_escolha,
        " mira=", tecla_mira, " ",
        "OK" if tecla_escolha == KEY_T \
            and tecla_mira == KEY_E else "FALHOU")
    ok = ok and tecla_escolha == KEY_T and tecla_mira == KEY_E
    # prompt: um botao so nos tres dispositivos
    var prompts_ok := true
    _dispositivo = DISP_TECLADO
    prompts_ok = prompts_ok and _traduzir_prompt(
        "T — lavar pratos").begins_with("E —")
    _dispositivo = DISP_CONTROLE
    prompts_ok = prompts_ok and _traduzir_prompt(
        "R — pegar brinquedo").begins_with("✕ —")
    _dispositivo = DISP_TOUCH
    prompts_ok = prompts_ok and not _traduzir_prompt(
        "T — lavar pratos").contains("T —")
    print("TESTE_ACAO_UNICA prompts ",
        "OK" if prompts_ok else "FALHOU")
    ok = ok and prompts_ok
    print("TESTE_ACAO_UNICA_FIM ",
        "OK" if ok else "FALHOU")
    get_tree().quit(0 if ok else 1)


# ---------- voltar (O/F): recusar/cancelar/fechar ----------

## Nunca pousa objeto nem solta colo. Com escolha ativa
## recusa (Y de hoje); com painel/posicionando fecha/cancela
## (Esc de hoje); senao devolve ao lugar de origem (F de
## hoje = cancelar a pegada; pousar continua no E/X).
func _voltar() -> void:
    if roda_aberta():
        _fechar_roda(false)
        return
    if folha_aberta():
        _fechar_folha()
        return
    if _escolha_ativa():
        _apertar(KEY_Y)  # recusar/adiar: gramatica X aceita, O recusa
        return
    if _painel_aberto() or _posicionando():
        _apertar(KEY_ESCAPE)
        return
    if _no_colo():
        _avisar("Colo solta no %s de novo — %s não solta ele"
            % [rotulo_prompt("cuidar", "pôr no chão"),
                glifo("voltar") if glifo("voltar") != ""
                else "voltar"])
        return
    _apertar(KEY_F)


# ---------- entrada: joypad / teclado / mouse ----------

func _input(event: InputEvent) -> void:
    if _main != null and bool(_main.get("_modo_menu")):
        return  # menu e do menu.gd; aqui so em jogo
    if event is InputEventJoypadButton:
        var botao := event as InputEventJoypadButton
        _definir_dispositivo(DISP_CONTROLE)
        _traduzir_botao(botao.button_index, botao.pressed)
        get_viewport().set_input_as_handled()
        return
    if event is InputEventJoypadMotion:
        var eixo := event as InputEventJoypadMotion
        if absf(eixo.axis_value) > 0.4:
            _definir_dispositivo(DISP_CONTROLE)
        if eixo.axis == JOY_AXIS_TRIGGER_LEFT:
            _status_segurando(eixo.axis_value > 0.5)
        return
    if event is InputEventKey:
        var tecla := event as InputEventKey
        if _eh_injetada(tecla):
            return  # injecao nossa: nao e teclado real
        if tecla.pressed and not tecla.echo:
            _definir_dispositivo(DISP_TECLADO)
            if roda_aberta() or folha_aberta():
                if tecla.keycode in [KEY_ESCAPE, KEY_F]:
                    _voltar()
                    get_viewport().set_input_as_handled()
                elif tecla.keycode == KEY_E and roda_aberta():
                    _fechar_roda(true)
                    get_viewport().set_input_as_handled()
                return
            if tecla.keycode == KEY_E and _em_jogo() \
                    and not _painel_aberto() \
                    and not _modal_aberto() \
                    and not bool(_main.get("_cam_livre")):
                # botao unico no PC: E confirma a acao
                # selecionada (mira > cuidar > brinquedo);
                # se a selecionada e o proprio E, a tecla
                # real segue o caminho de sempre
                var unica := tecla_acao_unica()
                if unica != KEY_E:
                    _apertar(unica)
                    get_viewport().set_input_as_handled()
                return
            if tecla.keycode == KEY_F and _em_jogo() \
                    and (_escolha_ativa() or _painel_aberto()
                        or _no_colo()):
                # F ganha o contexto do O; sem contexto, o F
                # real segue pro handler de devolver de hoje.
                # Posicionando NAO entra: com fantasma na mira
                # o F real devolve a peca ao inventario
                # (K47, prompt "F devolve"); cancelar sem
                # mover continua no Esc e no O do controle.
                _voltar()
                get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseButton:
        var clique := event as InputEventMouseButton
        if clique.button_index == MOUSE_BUTTON_RIGHT:
            if roda_aberta() and _roda_origem == "mouse" \
                    and not clique.pressed:
                _fechar_roda(true)  # soltar confirma
                get_viewport().set_input_as_handled()
                return
            if clique.pressed and _em_jogo() \
                    and not _posicionando() \
                    and not _painel_aberto() \
                    and not _modal_aberto() \
                    and Input.mouse_mode \
                        == Input.MOUSE_MODE_CAPTURED:
                # fora do posicionar (la o direito cancela,
                # como hoje): segurar abre a roda
                _definir_dispositivo(DISP_TECLADO)
                if _abrir_roda("mouse"):
                    get_viewport().set_input_as_handled()
                return
        if clique.pressed:
            _definir_dispositivo(DISP_TECLADO)
        return
    if event is InputEventMouseMotion and roda_aberta() \
            and _roda_origem == "mouse":
        _roda_vetor_mouse += (event as InputEventMouseMotion).relative
        _roda_selecionar_por_vetor(_roda_vetor_mouse, 26.0)
        get_viewport().set_input_as_handled()
        return


func _traduzir_botao(indice: int, pressionado: bool) -> void:
    if indice == BTN_R1:
        if pressionado:
            _abrir_roda("controle")
        elif roda_aberta() and _roda_origem == "controle":
            _fechar_roda(true)  # soltar confirma
        return
    if not pressionado:
        return
    if roda_aberta():
        match indice:
            BTN_O:
                _fechar_roda(false)
            BTN_X:
                _fechar_roda(true)
            BTN_DPAD_CIMA:
                _roda_selecao_origem = "dpad"
                _roda_selecionar_por_vetor(Vector2.UP, 0.5)
            BTN_DPAD_BAIXO:
                _roda_selecao_origem = "dpad"
                _roda_selecionar_por_vetor(Vector2.DOWN, 0.5)
            BTN_DPAD_ESQ:
                _roda_selecao_origem = "dpad"
                _roda_selecionar_por_vetor(Vector2.LEFT, 0.5)
            BTN_DPAD_DIR:
                _roda_selecao_origem = "dpad"
                _roda_selecionar_por_vetor(Vector2.RIGHT, 0.5)
        return
    if folha_aberta() and indice == BTN_O:
        _fechar_folha()
        return
    match indice:
        BTN_X, BTN_QUADRADO:
            # botao unico: X confirma a acao selecionada
            # pela mira/contexto; quadrado espelha o X pra
            # nenhum dos dois ser o "botao errado"
            confirmar_acao()
        BTN_O:
            _voltar()
        BTN_TRIANGULO:
            _apertar(KEY_C)  # celular
        BTN_L1:
            _apertar(KEY_I)  # inventario
        BTN_R3:
            _alternar_pessoa()
        BTN_L3:
            _alternar_correr()
        BTN_OPTIONS:
            _apertar(KEY_ESCAPE)  # pausa / fechar painel
        BTN_DPAD_CIMA:
            # chamar; com escolha ativa o Y recusaria, entao
            # chamar espera a resposta (O recusa, quadrado aceita)
            if not _escolha_ativa() and not _canal_ativo() \
                    and not _modal_aberto():
                _apertar(KEY_Y)
        BTN_CREATE:
            _apertar(KEY_X)  # foto


func _alternar_pessoa() -> void:
    var jogador = _jogador()
    if jogador == null or _modal_aberto() \
            or jogador.inventario_aberto:
        return
    # mesmo metodo que o V chama; direto porque o handler
    # do V exige mouse capturado e controle nao tem mouse
    jogador.alternar_visao()
    _historico_injecoes.append(KEY_V)
    _ultima_tecla_injetada = KEY_V


func _alternar_correr() -> void:
    var jogador = _jogador()
    if jogador == null:
        return
    jogador.correr_travado = not jogador.correr_travado
    _avisar("Correndo — L3 de novo volta a andar"
        if jogador.correr_travado else "Andando")


func _status_segurando(segurando: bool) -> void:
    if segurando == _status_l2:
        return
    _status_l2 = segurando
    # mesmo destino do poll de CTRL do main (hud), sem
    # depender de tecla sintetica segurada
    if _hud:
        _hud.definir_status_ctrl(segurando)


# ---------- roda contextual ----------

func roda_aberta() -> bool:
    return _roda_raiz != null and _roda_raiz.visible


func folha_aberta() -> bool:
    return _folha_raiz != null and _folha_raiz.visible


func itens_roda_atual() -> Array:
    return _roda_itens


func _item(id: String, rotulo: String, tecla: int,
        disponivel := true, motivo := "") -> Dictionary:
    return {"id": id, "rotulo": rotulo, "tecla": tecla,
        "disponivel": disponivel, "motivo": motivo}


## Conteudo da roda/folha pelo contexto. Reaproveita as
## teclas de hoje (Y B P N M / J L G X); indisponivel vem
## apagado com o motivo quando o estado ja diz o porque.
func _montar_itens(contexto_filho: bool) -> Array:
    var itens: Array = []
    var logica = _logica()
    var filho_dormindo: bool = _em_jogo() \
        and _main._filho != null \
        and _main._filho.esta_dormindo()
    if contexto_filho:
        var motivo_chamar := ""
        if _no_colo():
            motivo_chamar = "ele já está no colo"
        elif filho_dormindo:
            motivo_chamar = "ele está dormindo"
        elif _escolha_ativa() or _canal_ativo():
            motivo_chamar = "responda o que está pendente"
        itens.append(_item("chamar", "Chamar", KEY_Y,
            motivo_chamar == "", motivo_chamar))
        var motivo_dar := ""
        if _no_colo():
            motivo_dar = "ele já está no colo"
        elif filho_dormindo:
            motivo_dar = "ele está dormindo"
        elif _dist_filho() > 1.9:
            motivo_dar = "chegue mais perto dele"
        itens.append(_item("dar", "Dar objeto", KEY_B,
            motivo_dar == "", motivo_dar))
        itens.append(_item("elogiar", "Elogiar", KEY_P,
            not filho_dormindo and not _no_colo(),
            "ele está dormindo" if filho_dormindo
            else ("ele já está no colo" if _no_colo() else "")))
        itens.append(_item("repreender", "Repreender", KEY_N,
            not filho_dormindo and not _no_colo(),
            "ele está dormindo" if filho_dormindo
            else ("ele já está no colo" if _no_colo() else "")))
        var pode_dancar := false
        if _em_jogo() and _main._fase_a \
                and _main._fase_a.has_method("tv_danca_desenho"):
            var tv = _main._fase_a.tv_danca_desenho()
            if tv and tv.has_method("_pode_dancar"):
                pode_dancar = bool(tv._pode_dancar())
        itens.append(_item("dancar", "Dançar junto", KEY_M,
            pode_dancar,
            "" if pode_dancar
            else "precisa da TV ligada e ele por perto"))
        var motivo_roupa := "roupa limpa ou ele longe"
        var pode_roupa := false
        if _em_jogo() and _main._pedidos:
            var prompt: String = _main._pedidos.prompt_proximidade()
            if prompt.begins_with("E — trocar"):
                pode_roupa = true
                motivo_roupa = ""
            elif prompt.contains("só no quarto"):
                motivo_roupa = "troca só no quarto (colo até lá)"
        if not pode_roupa and _em_jogo() and _main._fase_a \
                and _main._fase_a.has_method("brinquedos_roupa"):
            var brinq = _main._fase_a.brinquedos_roupa()
            if brinq and brinq.has_method("acao_r"):
                var acao_r: Dictionary = brinq.acao_r()
                if String(acao_r.get("tipo", "")) \
                        == "trocar_roupa":
                    pode_roupa = true
                    motivo_roupa = ""
        itens.append(_item("roupa", "Trocar roupa", 0,
            pode_roupa, motivo_roupa))
    else:
        var motivo_comer := "sem porção dela servida na mesa"
        var pode_comer := false
        if _em_jogo() and _main._rotina:
            var avaliacao: Dictionary = ComandoComer.avaliar(
                ComandoComer.estado_de(_main._rotina, _main))
            pode_comer = bool(avaliacao.get("pode", false))
            motivo_comer = String(avaliacao.get("motivo", ""))
        itens.append(_item("comer", "Comer", KEY_J,
            pode_comer, "" if pode_comer else motivo_comer))
        itens.append(_item("luz", "Luz do cômodo", KEY_L))
        var deitada: bool = _jogador() != null \
            and bool(_jogador().deitada)
        itens.append(_item("gesto", "Gesto", KEY_G,
            not deitada,
            "deitada o gesto não sai" if deitada else ""))
        itens.append(_item("foto", "Foto", KEY_X))
        if _item_na_mao() != "" and not _no_colo():
            itens.append(_item("devolver", "Devolver", KEY_F))
    return itens


func _executar_item(item: Dictionary) -> void:
    if not bool(item.get("disponivel", true)):
        _avisar(String(item.get("motivo", "Agora não dá")))
        return
    if String(item.get("id", "")) == "roupa":
        # mesmo caminho do E/R de hoje, sem tecla nova
        if _em_jogo() and _main._fase_a \
                and _main._fase_a.has_method("brinquedos_roupa"):
            var brinq = _main._fase_a.brinquedos_roupa()
            if brinq and brinq.has_method("acao_r") \
                    and String(brinq.acao_r().get("tipo", "")) \
                        == "trocar_roupa":
                _apertar(KEY_R)
                return
        if _em_jogo() and _main._pedidos:
            _main._pedidos.trocar_roupa_filho()
            _main._atualizar_prompt()
        return
    var tecla := int(item.get("tecla", 0))
    if tecla != 0:
        _apertar(tecla)


func _abrir_roda(origem: String) -> bool:
    if roda_aberta() or folha_aberta():
        return false
    if _em_jogo() and (_modal_aberto() or _painel_aberto()
            or _posicionando() or _canal_ativo()
            or bool(_main.get("_cam_livre"))):
        return false
    _roda_itens = _montar_itens(_perto_filho())
    _roda_origem = origem
    _roda_selecionado = -1
    _roda_vetor_mouse = Vector2.ZERO
    _desenhar_roda()
    _roda_raiz.visible = true
    var jogador = _jogador()
    if jogador:
        jogador.roda_aberta = true  # analogico direito escolhe
    return true


func _fechar_roda(confirmar: bool) -> void:
    if not roda_aberta():
        return
    _roda_raiz.visible = false
    var jogador = _jogador()
    if jogador:
        jogador.roda_aberta = false
    if confirmar and _roda_selecionado >= 0 \
            and _roda_selecionado < _roda_itens.size():
        _executar_item(_roda_itens[_roda_selecionado])
    _roda_selecionado = -1


func _roda_selecionar_por_vetor(vetor: Vector2,
        minimo: float) -> void:
    if vetor.length() < minimo or _roda_itens.is_empty():
        _roda_selecionado = -1
    else:
        var angulo := atan2(vetor.x, -vetor.y)  # 0 = cima
        var passo := TAU / float(_roda_itens.size())
        var indice := int(round(angulo / passo)) \
            % _roda_itens.size()
        _roda_selecionado = indice
    _desenhar_roda()


func _criar_roda() -> void:
    _roda_raiz = Control.new()
    _roda_raiz.name = "RodaContextual"
    _roda_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
    _roda_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _roda_raiz.visible = false
    add_child(_roda_raiz)
    var fundo := ColorRect.new()
    fundo.color = Color(0.05, 0.04, 0.10, 0.45)
    fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _roda_raiz.add_child(fundo)
    _roda_centro = Label.new()
    _roda_centro.set_anchors_preset(Control.PRESET_CENTER)
    _roda_centro.offset_left = -220
    _roda_centro.offset_right = 220
    _roda_centro.offset_top = -30
    _roda_centro.offset_bottom = 30
    _roda_centro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _roda_centro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _roda_centro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _roda_centro.add_theme_font_size_override("font_size", 24)
    _roda_centro.add_theme_color_override("font_color",
        Color(1, 1, 1))
    _roda_centro.add_theme_color_override("font_shadow_color",
        Color(0, 0, 0, 0.9))
    _roda_centro.add_theme_constant_override("shadow_offset_x", 2)
    _roda_centro.add_theme_constant_override("shadow_offset_y", 2)
    _roda_centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _roda_raiz.add_child(_roda_centro)


func _desenhar_roda() -> void:
    for rotulo in _roda_rotulos:
        (rotulo as Node).queue_free()
    _roda_rotulos.clear()
    var tamanho := get_viewport().get_visible_rect().size
    var centro := tamanho / 2.0
    var raio := minf(tamanho.x, tamanho.y) * 0.32
    var total := maxi(1, _roda_itens.size())
    for i in _roda_itens.size():
        var item: Dictionary = _roda_itens[i]
        var angulo := TAU * float(i) / float(total)
        var pos := centro + Vector2(sin(angulo),
            -cos(angulo)) * raio
        var rotulo := Label.new()
        rotulo.text = String(item["rotulo"])
        rotulo.position = pos - Vector2(90, 22)
        rotulo.size = Vector2(180, 44)
        rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        var disponivel := bool(item["disponivel"])
        var fonte := 26 if i == _roda_selecionado else 20
        rotulo.add_theme_font_size_override("font_size", fonte)
        var cor := Color(1, 1, 1)
        if not disponivel:
            cor = Color(1, 1, 1, 0.35)
        elif i == _roda_selecionado:
            cor = Color(0.85, 0.65, 1.0)  # roxo neon da HUD
        rotulo.add_theme_color_override("font_color", cor)
        rotulo.add_theme_color_override("font_shadow_color",
            Color(0, 0, 0, 0.9))
        rotulo.add_theme_constant_override("shadow_offset_x", 2)
        rotulo.add_theme_constant_override("shadow_offset_y", 2)
        rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _roda_raiz.add_child(rotulo)
        _roda_rotulos.append(rotulo)
    if _roda_selecionado >= 0 \
            and _roda_selecionado < _roda_itens.size():
        var item: Dictionary = _roda_itens[_roda_selecionado]
        _roda_centro.text = String(item["rotulo"]) \
            if bool(item["disponivel"]) else \
            "%s\n%s" % [item["rotulo"], item["motivo"]]
    else:
        _roda_centro.text = "escolha · solte confirma · %s cancela" \
            % (glifo("voltar") if glifo("voltar") != "" else "voltar")


# ---------- folha de acoes (toque longo) ----------

func _criar_folha() -> void:
    _folha_raiz = PanelContainer.new()
    _folha_raiz.name = "FolhaAcoes"
    _folha_raiz.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _folha_raiz.offset_left = -230
    _folha_raiz.offset_right = 230
    _folha_raiz.offset_top = -580
    _folha_raiz.offset_bottom = -130
    _folha_raiz.visible = false
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.98, 0.96, 0.94, 0.96)
    estilo.corner_radius_top_left = 22
    estilo.corner_radius_top_right = 22
    estilo.corner_radius_bottom_left = 22
    estilo.corner_radius_bottom_right = 22
    estilo.content_margin_left = 18
    estilo.content_margin_right = 18
    estilo.content_margin_top = 14
    estilo.content_margin_bottom = 14
    _folha_raiz.add_theme_stylebox_override("panel", estilo)
    add_child(_folha_raiz)
    _folha_caixa = VBoxContainer.new()
    _folha_caixa.add_theme_constant_override("separation", 8)
    _folha_raiz.add_child(_folha_caixa)


func _abrir_folha(contexto_filho: bool) -> void:
    if _modal_aberto() or _painel_aberto():
        return
    _folha_itens = _montar_itens(contexto_filho)
    for filho in _folha_caixa.get_children():
        filho.queue_free()
    var titulo := Label.new()
    titulo.text = "Filho" if contexto_filho else "Ela / a casa"
    titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    titulo.add_theme_font_size_override("font_size", 22)
    titulo.add_theme_color_override("font_color",
        Color(0.16, 0.18, 0.28))
    _folha_caixa.add_child(titulo)
    for item in _folha_itens:
        var botao := Button.new()
        botao.custom_minimum_size = Vector2(0, 52)
        botao.focus_mode = Control.FOCUS_NONE
        botao.add_theme_font_size_override("font_size", 20)
        _estilo_botao_folha(botao)
        var disponivel := bool(item["disponivel"])
        botao.text = String(item["rotulo"]) if disponivel else \
            "%s — %s" % [item["rotulo"], item["motivo"]]
        botao.disabled = not disponivel
        var item_copia: Dictionary = item
        botao.pressed.connect(func() -> void:
            _fechar_folha()
            _executar_item(item_copia))
        _folha_caixa.add_child(botao)
    var fechar := Button.new()
    fechar.text = "Voltar"
    fechar.custom_minimum_size = Vector2(0, 52)
    fechar.focus_mode = Control.FOCUS_NONE
    fechar.add_theme_font_size_override("font_size", 20)
    _estilo_botao_folha(fechar)
    fechar.pressed.connect(_fechar_folha)
    _folha_caixa.add_child(fechar)
    _folha_raiz.visible = true


func _estilo_botao_folha(botao: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.93, 0.89, 0.86)
    normal.set_corner_radius_all(14)
    var apagado := StyleBoxFlat.new()
    apagado.bg_color = Color(0.90, 0.88, 0.86, 0.55)
    apagado.set_corner_radius_all(14)
    botao.add_theme_stylebox_override("normal", normal)
    botao.add_theme_stylebox_override("hover", normal)
    botao.add_theme_stylebox_override("pressed", normal)
    botao.add_theme_stylebox_override("disabled", apagado)
    botao.add_theme_color_override("font_color",
        Color(0.16, 0.18, 0.28))
    botao.add_theme_color_override("font_hover_color",
        Color(0.16, 0.18, 0.28))
    botao.add_theme_color_override("font_disabled_color",
        Color(0.45, 0.42, 0.40))


func _fechar_folha() -> void:
    if _folha_raiz:
        _folha_raiz.visible = false


# ---------- chip do toque + botao voltar ----------

func _criar_chip_e_voltar() -> void:
    _chip_toque = Label.new()
    _chip_toque.name = "ChipVerboToque"
    _chip_toque.size = Vector2(320, 44)
    _chip_toque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _chip_toque.add_theme_font_size_override("font_size", 24)
    _chip_toque.add_theme_color_override("font_color",
        Color(1, 1, 1))
    _chip_toque.add_theme_color_override("font_shadow_color",
        Color(0, 0, 0, 0.95))
    _chip_toque.add_theme_constant_override("shadow_offset_x", 2)
    _chip_toque.add_theme_constant_override("shadow_offset_y", 2)
    _chip_toque.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _chip_toque.visible = false
    add_child(_chip_toque)
    _btn_voltar_touch = Button.new()
    _btn_voltar_touch.name = "BotaoVoltarTouch"
    _btn_voltar_touch.text = "Voltar"
    _btn_voltar_touch.set_anchors_preset(
        Control.PRESET_BOTTOM_RIGHT)
    _btn_voltar_touch.offset_left = -248
    _btn_voltar_touch.offset_right = -140
    _btn_voltar_touch.offset_top = -232
    _btn_voltar_touch.offset_bottom = -164
    _btn_voltar_touch.focus_mode = Control.FOCUS_NONE
    _btn_voltar_touch.add_theme_font_size_override("font_size", 20)
    _btn_voltar_touch.visible = false
    _btn_voltar_touch.pressed.connect(func() -> void:
        _definir_dispositivo(DISP_TOUCH)
        _voltar())
    add_child(_btn_voltar_touch)


func _mostrar_chip(pos_tela: Vector2, texto: String) -> void:
    if texto == "":
        _chip_toque.visible = false
        return
    _chip_toque.text = texto
    # acima do polegar, nunca atras dele
    _chip_toque.position = pos_tela + Vector2(-160, -96)
    _chip_toque.visible = true


# ---------- touch direto no mundo ----------

## HUD encaminha todo toque pra ca; botoes/paineis da HUD
## continuam recebendo o deles (aqui so gesto de mundo).
func tratar_touch(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var toque := event as InputEventScreenTouch
        _definir_dispositivo(DISP_TOUCH)
        if toque.pressed:
            _toque_desceu(toque.index, toque.position)
        else:
            _toque_subiu(toque.index, toque.position)
    elif event is InputEventScreenDrag:
        var arrasto := event as InputEventScreenDrag
        _toque_arrastou(arrasto.index, arrasto.position,
            arrasto.relative)


func _sobre_ui(pos: Vector2) -> bool:
    var tamanho := get_viewport().get_visible_rect().size
    if pos.y >= tamanho.y - 140.0:
        return true  # barra inferior da HUD
    if _btn_voltar_touch and _btn_voltar_touch.visible \
            and _btn_voltar_touch.get_global_rect().has_point(pos):
        return true
    if _hud:
        var botao = _hud.get("_botao_acao")
        if botao and botao.visible \
                and (botao as Control).get_global_rect() \
                    .has_point(pos):
            return true
    return false


func _toque_desceu(indice: int, pos: Vector2) -> void:
    if folha_aberta():
        if not _folha_raiz.get_global_rect().has_point(pos):
            _fechar_folha()
        return
    if roda_aberta() or _painel_aberto() or _modal_aberto() \
            or get_tree().paused or _sobre_ui(pos):
        return
    var alvo := _alvo_no_ponto(pos)
    _gestos[indice] = {
        "pos0": pos, "pos": pos,
        "t0": Time.get_ticks_msec() / 1000.0,
        "estado": "candidato", "alvo": alvo, "mirou": false}
    _mostrar_chip(pos, String(alvo.get("chip", "")))


func _toque_arrastou(indice: int, pos: Vector2,
        relativo: Vector2) -> void:
    if not _gestos.has(indice):
        return
    var gesto: Dictionary = _gestos[indice]
    gesto["pos"] = pos
    match String(gesto["estado"]):
        "candidato":
            if pos.distance_to(gesto["pos0"]) \
                    > TOQUE_ARRASTO_PX:
                # arrastou de verdade: vira joystick (esquerda)
                # ou camera (direita) e a acao e cancelada
                _mostrar_chip(pos, "")
                var tamanho := get_viewport() \
                    .get_visible_rect().size
                var quer_joystick: bool = \
                    (gesto["pos0"] as Vector2).x \
                        < tamanho.x * 0.45 \
                    and _hud and not _hud.joystick_ativo()
                if quer_joystick:
                    gesto["estado"] = "joystick"
                    _hud.iniciar_joystick(indice, gesto["pos0"])
                    _hud.mover_joystick(pos)
                else:
                    gesto["estado"] = "camera"
                    if _hud:
                        _hud.arrastar_camera(relativo)
        "joystick":
            if _hud:
                _hud.mover_joystick(pos)
        "camera":
            if _hud:
                _hud.arrastar_camera(relativo)
    _gestos[indice] = gesto


func _toque_subiu(indice: int, pos: Vector2) -> void:
    if not _gestos.has(indice):
        return
    var gesto: Dictionary = _gestos[indice]
    _gestos.erase(indice)
    _mostrar_chip(pos, "")
    match String(gesto["estado"]):
        "joystick":
            if _hud:
                _hud.fim_joystick(indice)
        "candidato":
            _executar_toque(gesto["alvo"], bool(gesto["mirou"]))
        # camera/folha: soltar nao executa nada


## Alvo tocado: filho/mae por projecao na tela, mundo por
## raio do ponto tocado com tolerancia em px (5 raios).
## Alcance/parede continuam mandando: longe so marca
## "chegue perto", nunca pega atraves da casa. Nada de
## contorno novo: o destaque e o do K46 (mirar acende).
func _alvo_no_ponto(pos: Vector2) -> Dictionary:
    var fundo := {"tipo": "fundo", "chip": ""}
    if not _em_jogo() or _jogador() == null:
        return fundo
    var camera: Camera3D = _main._camera
    if camera == null:
        return fundo
    # filho / mae: corpo na tela, tolerancia generosa
    var melhor_pessoa := {}
    var melhor_dist_tela := INF
    if _main._filho:
        var pf := _ponto_na_tela(camera,
            _main._filho.global_position + Vector3(0, 0.65, 0))
        if pf != Vector2.INF:
            var df := pos.distance_to(pf)
            if df < 110.0:
                melhor_pessoa = {"tipo": "filho"}
                melhor_dist_tela = df
    if _jogador().terceira_pessoa:
        var pm := _ponto_na_tela(camera,
            _jogador().global_position + Vector3(0, 0.95, 0))
        if pm != Vector2.INF:
            var dm := pos.distance_to(pm)
            if dm < 90.0 and dm < melhor_dist_tela:
                melhor_pessoa = {"tipo": "mae"}
                melhor_dist_tela = dm
    if not melhor_pessoa.is_empty():
        if String(melhor_pessoa["tipo"]) == "filho":
            melhor_pessoa["chip"] = _chip_filho()
        else:
            melhor_pessoa["chip"] = "Ela — segure pras ações"
        return melhor_pessoa
    # mundo: raio do dedo + vizinhos (dedo maior que xicara)
    var peito: Vector3 = _jogador().global_position \
        + Vector3(0, 1.2, 0)
    var melhor := {}
    var melhor_chave := INF
    var deslocamentos := [Vector2.ZERO,
        Vector2(TOQUE_TOLERANCIA_PX, 0),
        Vector2(-TOQUE_TOLERANCIA_PX, 0),
        Vector2(0, TOQUE_TOLERANCIA_PX),
        Vector2(0, -TOQUE_TOLERANCIA_PX)]
    for desloc in deslocamentos:
        var ponto: Vector2 = pos + desloc
        var origem := camera.project_ray_origin(ponto)
        var direcao := camera.project_ray_normal(ponto)
        var consulta := PhysicsRayQueryParameters3D.create(
            origem, origem + direcao * 30.0)
        consulta.collision_mask = 5
        consulta.exclude = [_jogador().get_rid()]
        var hit: Dictionary = get_viewport().get_world_3d() \
            .direct_space_state.intersect_ray(consulta)
        if hit.is_empty():
            continue
        var id := _id_do_corpo(hit["collider"])
        if id == "":
            continue  # parede/chao sem meta: bloqueia esse raio
        var dist: float = peito.distance_to(hit["position"])
        var chave: float = desloc.length() * 10.0 + dist
        if chave < melhor_chave:
            melhor_chave = chave
            melhor = {"tipo": "mundo", "id": id,
                "pos3d": hit["position"], "dist": dist}
    if melhor.is_empty():
        return fundo
    var limite_toque := ALCANCE_TOQUE
    if bool(_main.get("_modo_inventario")) \
            or bool(_main.get("_cam_livre")):
        limite_toque = ALCANCE_TOQUE_ARRUMAR
    if String(melhor["id"]) == "casa:sala_tv" \
            and _main._casa \
            and _main._casa.carregando() == "controle_sala":
        limite_toque = ALCANCE_TOQUE_TV
    if float(melhor["dist"]) > limite_toque:
        melhor["tipo"] = "longe"
        melhor["chip"] = "Chegue perto"
        return melhor
    melhor["chip"] = _verbo_do_alvo(String(melhor["id"]))
    return melhor


func _ponto_na_tela(camera: Camera3D, pos3d: Vector3) -> Vector2:
    if camera.is_position_behind(pos3d):
        return Vector2.INF
    return camera.unproject_position(pos3d)


func _id_do_corpo(corpo: Object) -> String:
    if corpo.has_meta("rotina_id"):
        return "rotina:" + String(corpo.get_meta("rotina_id"))
    if corpo.has_meta("cozinha_id"):
        return "cozinha:" + String(corpo.get_meta("cozinha_id"))
    if corpo.has_meta("utensilio_id"):
        return "utensilio:" + String(corpo.get_meta("utensilio_id"))
    if corpo.has_meta("casa_id"):
        return "casa:" + String(corpo.get_meta("casa_id"))
    if corpo.has_meta("objeto_id"):
        return "objeto:" + String(corpo.get_meta("objeto_id"))
    if corpo.has_meta("porta_id"):
        return "porta:" + String(corpo.get_meta("porta_id"))
    if corpo.has_meta("interruptor_comodo"):
        return "interruptor:" \
            + String(corpo.get_meta("interruptor_comodo"))
    if corpo.has_meta("peca_id"):
        return "peca:" + String(corpo.get_meta("peca_id"))
    if corpo.has_meta("pedido_id"):
        return "pedido:" + String(corpo.get_meta("pedido_id"))
    if corpo.has_meta("papel"):
        return "papel"
    return ""


func _chip_filho() -> String:
    if _no_colo():
        return "Pôr o filho no chão"
    if _dist_filho() > 1.9:
        return "Chegue perto dele"
    if _item_na_mao() != "":
        return "Dar objeto pra ele"
    return "Colo"


func _verbo_do_alvo(id: String) -> String:
    if _posicionando() or _carregando_algo():
        return "Pousar aqui"
    if id.begins_with("rotina:") or id.begins_with("objeto:") \
            or id.begins_with("utensilio:"):
        return "Pegar"
    if id.begins_with("porta:"):
        return "Porta"
    if id.begins_with("interruptor:"):
        return "Luz"
    if id == "papel":
        return "Inventário"
    return "Usar"


func _carregando_algo() -> bool:
    if not _em_jogo():
        return false
    return (_main._rotina and _main._rotina.carregando() != "") \
        or (_main._cozinha and _main._cozinha.carregando() != "") \
        or (_main._casa and _main._casa.carregando() != "") \
        or String(_main.get("_carregando")) != ""


## Encostar mira (destaque K46 acende e o prompt diz o
## verbo exato); soltar executa pelo E/T de sempre.
func _mirar_em(pos3d: Vector3) -> void:
    var jogador = _jogador()
    if jogador == null:
        return
    var peito: Vector3 = jogador.global_position \
        + Vector3(0, 1.45, 0)
    var d := pos3d - peito
    jogador._yaw = atan2(-d.x, -d.z)
    jogador._pitch = clampf(
        atan2(d.y, Vector2(d.x, d.z).length()),
        deg_to_rad(-75.0), deg_to_rad(75.0))
    jogador.rotation.y = jogador._yaw
    jogador.pivo.rotation.x = jogador._pitch
    if _em_jogo():
        _main._atualizar_mira()


func _executar_toque(alvo: Dictionary, ja_mirou: bool) -> void:
    match String(alvo.get("tipo", "fundo")):
        "filho":
            if _no_colo():
                _apertar(KEY_T)  # por no chao: mesmo botao do colo
            elif _dist_filho() > 1.9:
                _avisar("Chegue perto dele — segure nele "
                    + "pra chamar/elogiar")
            elif _item_na_mao() != "":
                _apertar(KEY_B)
            else:
                _apertar(KEY_T)  # colo
        "mae":
            _abrir_folha(false)
        "longe":
            _avisar("Chegue perto pra mexer nisso")
        "mundo":
            if not ja_mirou:
                _mirar_em(alvo["pos3d"])
            var mirada := String(_main.get("_mirada")) \
                if _em_jogo() else ""
            if mirada == String(alvo["id"]) \
                    or _carregando_algo() or _posicionando():
                # tocar confirma o que a mira atinge:
                # porta/armario abre e fecha no mesmo toque
                confirmar_acao()
            elif mirada == "":
                _avisar("Não alcança daqui — chegue perto")
            else:
                _avisar("Mirei no que está na frente — "
                    + "toque de novo pra agir")
        "fundo":
            # toque no vazio confirma a acao selecionada
            # sem mira (cuidar/brinquedo/escolha); com mira
            # em algo, tocar fora nao dispara esse algo
            if _em_jogo() \
                    and String(_main.get("_mirada")) == "" \
                    and tecla_acao_unica() != KEY_E:
                confirmar_acao()


# ---------- prompt ciente do dispositivo ----------

func _traduzir_prompt(texto: String) -> String:
    if texto == "":
        return texto
    var t := texto
    if _dispositivo == DISP_TECLADO:
        # superficie de botao unico: cuidar/brinquedo/
        # dancar tambem confirmam no E (T/R/M escondidos)
        var trocas_teclado := [
            ["Enter/T — ", "E — "], ["T — ", "E — "],
            ["R — ", "E — "], ["M — ", "E — "],
            ["(M para)", "(E para)"],
        ]
        for troca in trocas_teclado:
            t = t.replace(troca[0], troca[1])
        return t
    if _dispositivo == DISP_CONTROLE:
        var trocas := [
            ["Enter/T", "✕"], ["E —", "✕ —"], ["T —", "✕ —"],
            ["R —", "✕ —"], ["M —", "✕ —"],
            ["F —", "○ —"], ["Y — adiar", "○ — adiar"],
            ["Y chama, B dá objeto", "↑ chama, R1 dá objeto"],
            ["Y —", "↑ —"], ["B —", "R1 —"], ["N —", "R1 —"],
            ["P —", "R1 —"],
            ["(M para)", "(✕ para)"],
            ["aperte I", "aperte L1"], ["I sai", "L1 sai"],
            ["— I (", "— L1 ("],
            ["(I)", "(L1)"], ["C/Esc", "△/○"], ["Esc", "Options"],
            ["CTRL", "L2"], ["V volta", "R3 volta"],
            ["V vai", "R3 vai"], ["(E)", "(✕)"], ["(F)", "(○)"],
            ["E levanta", "✕ levanta"], ["E pega", "✕ pega"],
            ["E no PC", "✕ no PC"], ["E mirando", "✕ mirando"],
            ["E só", "✕ só"], ["E bebe", "✕ bebe"],
            ["mover/E", "mover/✕"], ["fecha (E)", "fecha (✕)"],
            ["Enter", "✕"],
        ]
        for troca in trocas:
            t = t.replace(troca[0], troca[1])
        return t
    # touch: verbo sem tecla de teclado
    var trocas_touch := [
        ["Enter/T — ", ""], ["E — ", ""], ["T — ", ""],
        [" · F — devolver", ""],
        ["F — devolver", "Devolver (segure nela: ações)"],
        [" · Y — adiar", " · recusar no botão Voltar"],
        ["Y chama, B dá objeto",
            "segure nele: chamar/dar objeto"],
        [" · B — objeto · N — não (na frente dele) "
            + "· P — incentivar",
            " · segure nele: dar objeto/não/incentivar"],
        ["M — dançar junto", "dançar junto"],
        ["(M para)", "(toque para)"],
        ["R — ", ""], ["M — ", ""],
        ["aperte I (modo inventário)", "toque no inventário"],
        ["— I (modo inventário) para pegar/mover",
            "— toque no inventário para pegar/mover"],
        ["I sai do modo", "inventário sai do modo"],
        ["C/Esc guarda", "toque fora guarda"],
        ["CTRL", "segurar status"],
        ["E levanta", "toque nela levanta"],
        ["(E)", ""], ["(F)", ""],
    ]
    for troca in trocas_touch:
        t = t.replace(troca[0], troca[1])
    return t


func _rotulos_prompt() -> Array:
    var rotulos: Array = []
    if not _em_jogo():
        return rotulos
    if _main.get("_prompt"):
        rotulos.append(_main._prompt)
    var logica = _logica()
    if logica and logica.get("_prompt_logica"):
        rotulos.append(logica._prompt_logica)
    if _main._fase_a:
        if _main._fase_a.has_method("brinquedos_roupa"):
            var brinq = _main._fase_a.brinquedos_roupa()
            if brinq and brinq.get("_prompt"):
                rotulos.append(brinq._prompt)
        if _main._fase_a.has_method("tv_danca_desenho"):
            var tv = _main._fase_a.tv_danca_desenho()
            if tv and tv.get("_prompt"):
                rotulos.append(tv._prompt)
    return rotulos


func _atualizar_prompts() -> void:
    for rotulo in _rotulos_prompt():
        var id: int = (rotulo as Object).get_instance_id()
        var atual: String = rotulo.text
        var visto: Array = _prompts_vistos.get(id, ["", ""])
        if atual != String(visto[1]):
            visto = [atual, atual]  # texto novo do jogo
        var traduzido := _traduzir_prompt(String(visto[0]))
        if atual != traduzido:
            rotulo.text = traduzido
        visto[1] = traduzido
        _prompts_vistos[id] = visto
    # botao redondo reserva mostra o verbo, nao icone generico
    if _dispositivo == DISP_TOUCH and _hud \
            and _hud.has_method("definir_rotulo_acao_touch"):
        var verbo := ""
        if _em_jogo() and _main._prompt \
                and _main._prompt.visible:
            verbo = _main._prompt.text.split("·")[0].strip_edges()
            if verbo.length() > 34:
                verbo = verbo.left(33) + "…"
        _hud.definir_rotulo_acao_touch(verbo)
    if _btn_voltar_touch and _dispositivo == DISP_TOUCH:
        _btn_voltar_touch.text = "Agora não" if _escolha_ativa() \
            else "Voltar"


# ---------- processo ----------

func _process(_delta: float) -> void:
    if roda_aberta() and _roda_origem == "controle":
        var vetor := Vector2.ZERO
        for joy in Input.get_connected_joypads():
            var v := Vector2(
                Input.get_joy_axis(joy, JOY_AXIS_RIGHT_X),
                Input.get_joy_axis(joy, JOY_AXIS_RIGHT_Y))
            if v.length() > vetor.length():
                vetor = v
        # analogico manda quando inclinado; parado, nao
        # apaga selecao feita no D-pad
        if vetor.length() >= 0.35:
            _roda_selecao_origem = "analogico"
            _roda_selecionar_por_vetor(vetor, 0.35)
        elif _roda_selecao_origem == "analogico" \
                and vetor.length() < 0.2:
            _roda_selecionar_por_vetor(Vector2.ZERO, 0.35)
    # gestos touch: encostar mira, segurar abre a folha
    if not _gestos.is_empty():
        var agora := Time.get_ticks_msec() / 1000.0
        for indice in _gestos.keys():
            var gesto: Dictionary = _gestos[indice]
            if String(gesto["estado"]) != "candidato":
                continue
            var idade: float = agora - float(gesto["t0"])
            var alvo: Dictionary = gesto["alvo"]
            if idade >= TOQUE_LONGO_SEG:
                gesto["estado"] = "folha"
                _mostrar_chip(gesto["pos"], "")
                _abrir_folha(
                    String(alvo.get("tipo", "")) == "filho"
                    or _perto_filho())
            elif idade >= TOQUE_MIRA_SEG \
                    and not bool(gesto["mirou"]) \
                    and String(alvo.get("tipo", "")) == "mundo":
                gesto["mirou"] = true
                _mirar_em(alvo["pos3d"])
                if _em_jogo() and _main._prompt \
                        and _main._prompt.text != "":
                    _mostrar_chip(gesto["pos"],
                        _traduzir_prompt(_main._prompt.text))
            _gestos[indice] = gesto
    # controle: mouse capturado pros handlers de hoje
    # passarem no gate (painel aberto devolve o cursor)
    if _dispositivo == DISP_CONTROLE and _em_jogo() \
            and not _painel_aberto() and not _modal_aberto() \
            and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _atualizar_prompts()
