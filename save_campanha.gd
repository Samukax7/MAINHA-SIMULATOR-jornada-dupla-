extends Node
## Fase E da lista aprovada (E1): save da campanha pela
## ideia do celular (decisao do Lukas, Biblia 11/13).
##
## Como funciona: C abre o celular (mouse solto p/ clicar)
## com botoes Salvar / Carregar / Apagar + linha do autosave,
## ou teclas 7/8/9 com o celular aberto. Dois slots em
## user:// (nunca no projeto): manual
## (save-campanha.json) e autosave da leitura
## (save-campanha-auto.json, gravado ao fechar o dia).
## Apagar pede confirmacao (clicar/apertar de novo) e apaga
## so o manual. O menu ganha CONTINUAR quando ha save.
##
## O que salva: dia, hora, estado (abertura/dia/leitura),
## necessidades mae/filho/gato, saldo, expectativas com
## dono, cobrancas de amanha, divida por comodo, feito do
## dia, trabalho (cartoes/teto/retomada), layout da casa
## reaproveitando o F6/F9 (pecas/portas/luzes), interativos
## e objetos da casa, articulados e utensilios da cozinha,
## rotina de cozinhar em andamento (comida na panela/micro
## com tempo no calor, prato servido, tigela do gato),
## roupa/expressao/posicao da mae, posicao do filho/gato.
##
## Limites honestos (registrados): nao salva no meio de
## visita/telefone tocando/escolha/colo/canal, nem sentada/
## deitada de cochilo/trabalhando/de maos ocupadas no meio
## do dia -- recusa com o motivo no celular, nada muda.
## Na leitura as maos sao guardadas (devolvem pra origem,
## como o proximo_dia ja fazia) e o autosave grava.
## Filho/gato voltam na posicao salva e retomam a ronda
## (a fila de rotina recomeca, nao e o mesmo passo).
## Save corrompido ou de outra versao: recusado com aviso
## ANTES de mexer em qualquer estado.
##
## Carimbo de build (decisao do Lukas, 2026-12-28: cada build
## nova comeca do zero): todo save gravado leva "build_id" =
## application/config/version do project.godot. Save sem
## carimbo (os antigos) ou com carimbo de outra build e
## APAGADO ao ser visto (menu, abertura, cabecalho, carregar)
## junto da bandeira de CONTINUAR do slot descartado -- menu
## sem CONTINUAR velho, campanha do zero. Dentro da mesma
## build, manual/autosave/CONTINUAR funcionam normal.
## Configuracoes (audio.cfg, comandos.cfg, qualidade.cfg,
## efeitos.cfg) nao sao save e nunca sao tocadas aqui.
## ANTES DE CADA EXPORTACAO: bumpar config/version no
## project.godot (unico lugar; ver comentario la e no
## export_presets.cfg). Nao ha fonte automatica confiavel:
## file_version/product_version/version/name dos presets nao
## sao legiveis em runtime em todas as plataformas, e
## mtime/hash do executavel muda numa copia da mesma build e
## nao existe igual no editor/web. Esquecer de bumpar =
## save da build anterior continua (limite honesto).

const VERSAO := 1
const CAMINHO_MANUAL := "user://save-campanha.json"
const CAMINHO_AUTO := "user://save-campanha-auto.json"
const BANDEIRA_CONTINUAR := "user://continuar_campanha.flag"

var caminho_manual := CAMINHO_MANUAL
var caminho_auto := CAMINHO_AUTO
var caminho_bandeira := BANDEIRA_CONTINUAR
var ultimo_motivo := ""


## Identificador da build atual (fonte unica: project.godot).
static func build_id_atual() -> String:
    return String(ProjectSettings.get_setting(
        "application/config/version", "")).strip_edges()


## Carimbo valido so com build atual nao vazia e igual.
## Sem carimbo (save antigo) nunca valida.
static func _carimbo_valido(dados: Dictionary) -> bool:
    var atual := build_id_atual()
    return atual != "" \
        and String(dados.get("build_id", "")) == atual


## Se o arquivo e um save nosso (tipo/versao reconhecidos)
## de outra build, apaga e devolve true. Corrompido, de
## outro tipo ou de outra versao de formato NAO e apagado
## aqui: segue a recusa existente (e save de formato mais
## novo nao e destruido por build velha).
static func descartar_se_outra_build(caminho: String) -> bool:
    if not FileAccess.file_exists(caminho):
        return false
    var json := JSON.new()
    if json.parse(FileAccess.get_file_as_string(caminho)) != OK:
        return false
    var dados: Variant = json.data
    if not (dados is Dictionary) \
            or String(dados.get("tipo", "")) \
                != "mainha-campanha" \
            or int(dados.get("versao", 0)) != VERSAO \
            or _carimbo_valido(dados):
        return false
    DirAccess.remove_absolute(
        ProjectSettings.globalize_path(caminho))
    return true

var _main
var _logica
var _jogador
var _filho
var _gato
var _status: Label
var _botao_carregar: Button
var _botao_apagar: Button
var _botao_auto: Button
var _confirmar_apagar := false


func setup(main) -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _main = main
    _logica = main._logica
    _jogador = main._jogador
    _filho = main._filho
    _gato = main._gato
    # suite nao suja o save de verdade do jogador
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--teste") or a.begins_with("--validar"):
            caminho_manual = "user://teste_save_campanha.json"
            caminho_auto = "user://teste_save_campanha_auto.json"
            caminho_bandeira = \
                "user://teste_continuar_campanha.flag"
    # build nova comeca do zero mesmo entrando direto na cena
    # do jogo (sem passar pelo menu): descarta antes da UI
    _descartar_saves_outra_build()
    _montar_ui()
    atualizar_status()
    if FileAccess.file_exists(caminho_bandeira):
        var slot := FileAccess.get_file_as_string(
            caminho_bandeira).strip_edges()
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(caminho_bandeira))
        call_deferred("_continuar_do_menu", slot)


## Apaga manual/autosave de outra build e, se a bandeira de
## CONTINUAR apontava pra um slot descartado, a bandeira
## junto. Configuracoes ficam (outros arquivos, intocados).
func _descartar_saves_outra_build() -> void:
    var descartados: Array[String] = []
    for slot in ["manual", "auto"]:
        if descartar_se_outra_build(_caminho(slot)):
            descartados.append(slot)
    if descartados.is_empty() \
            or not FileAccess.file_exists(caminho_bandeira):
        return
    var slot_bandeira := FileAccess.get_file_as_string(
        caminho_bandeira).strip_edges()
    if slot_bandeira != "auto":
        slot_bandeira = "manual"
    if slot_bandeira in descartados:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(caminho_bandeira))


func _continuar_do_menu(slot: String) -> void:
    if not carregar("auto" if slot == "auto" else "manual"):
        _main._avisar("Save não carregou (%s) — " % ultimo_motivo
            + "começando campanha nova")
        _logica.iniciar_campanha()


# ---------- UI na pausa (D1: save saiu do celular) ----------
func _montar_ui() -> void:
    var rodape: VBoxContainer = _main.caixa_save_pausa()
    if rodape == null:
        return
    var titulo := Label.new()
    titulo.text = "Save da campanha"
    titulo.add_theme_font_size_override("font_size", 18)
    titulo.add_theme_color_override("font_color",
        Color(0.16, 0.18, 0.28))
    titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rodape.add_child(titulo)
    _status = Label.new()
    _status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _status.custom_minimum_size = Vector2(300, 28)
    _status.max_lines_visible = 2
    _status.clip_text = true
    _status.add_theme_font_size_override("font_size", 15)
    _status.add_theme_color_override("font_color",
        Color(0.3, 0.34, 0.46))
    _status.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rodape.add_child(_status)
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 4)
    rodape.add_child(linha)
    var salvar_b := _botao("7 Salvar")
    salvar_b.pressed.connect(func() -> void: salvar("manual"))
    linha.add_child(salvar_b)
    _botao_carregar = _botao("8 Ler")
    _botao_carregar.pressed.connect(
        func() -> void: carregar("manual"))
    linha.add_child(_botao_carregar)
    _botao_apagar = _botao("9 Apagar")
    _botao_apagar.pressed.connect(apagar_manual)
    linha.add_child(_botao_apagar)
    _botao_auto = _botao("Auto (leitura): —")
    _botao_auto.pressed.connect(
        func() -> void: carregar("auto"))
    rodape.add_child(_botao_auto)


func _botao(texto: String) -> Button:
    var b := Button.new()
    b.text = texto
    b.custom_minimum_size = Vector2(0, 46)  # tocavel
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.add_theme_font_size_override("font_size", 17)
    # Enter na leitura avanca o dia; botao focado nao pode
    # disparar junto
    b.focus_mode = Control.FOCUS_NONE
    return b


## JSON sem ERROR no console p/ save corrompido (recusar
## e o comportamento esperado, nao erro do jogo).
func _ler_json(caminho: String) -> Variant:
    var json := JSON.new()
    if json.parse(FileAccess.get_file_as_string(caminho)) != OK:
        return null
    return json.data


func _caminho(slot: String) -> String:
    return caminho_auto if slot == "auto" else caminho_manual


## Cabecalho leve p/ status/menu: {ok, dia, hora_min, estado}
## ou {ok=false, motivo}. Nao aplica nada.
func cabecalho(slot: String) -> Dictionary:
    var caminho := _caminho(slot)
    if not FileAccess.file_exists(caminho):
        return {"ok": false, "motivo": "nenhum save"}
    var dados: Variant = _ler_json(caminho)
    if not (dados is Dictionary):
        return {"ok": false, "motivo": "save corrompido"}
    if descartar_se_outra_build(caminho):
        return {"ok": false,
            "motivo": "save de outra build (descartado)"}
    if int(dados.get("versao", 0)) != VERSAO:
        return {"ok": false, "motivo": "versão %s" % str(
            dados.get("versao", "?"))}
    return {"ok": true, "dia": int(dados.get("dia", 1)),
        "hora_min": float(dados.get("hora_min", 330.0)),
        "estado": String(dados.get("estado", "dia"))}


func _hora_texto(hora_min: float) -> String:
    var total := clampi(int(hora_min), 0, 1439)
    return "%02d:%02d" % [total / 60, total % 60]


func atualizar_status() -> void:
    if _status == null:
        return
    var manual := cabecalho("manual")
    var auto := cabecalho("auto")
    if ultimo_motivo != "":
        _status.text = ultimo_motivo
    elif manual["ok"]:
        _status.text = "Save: Dia %d · %s%s" % [manual["dia"],
            _hora_texto(manual["hora_min"]),
            " (leitura)" if manual["estado"] == "leitura"
            else ""]
    else:
        _status.text = "Save: nenhum ainda (7 salva)"
    _botao_carregar.disabled = not manual["ok"]
    _botao_apagar.disabled = not FileAccess.file_exists(
        caminho_manual)
    _botao_apagar.text = "9 Confirmar?" \
        if _confirmar_apagar else "9 Apagar"
    _botao_auto.disabled = not auto["ok"]
    _botao_auto.text = "Auto: Dia %d · %s (carregar)" % [
        auto["dia"], _hora_texto(auto["hora_min"])] \
        if auto["ok"] else "Auto (leitura): —"


func _avisar(texto: String) -> void:
    ultimo_motivo = texto
    atualizar_status()
    _main._avisar(texto)


# ---------- salvar ----------
## Por que nao salva agora, ou "". Na leitura quase tudo
## ja foi convertido em cobranca/custo pelo fechar do dia.
func motivo_nao_salvar() -> String:
    if not _logica.ativo:
        return "A campanha ainda não começou"
    if _main._inventario and _main._inventario.visible:
        return "Fecha o inventário pra salvar"
    if _main._casa and _main._casa.menu_pc_aberto():
        return "Fecha o menu do PC pra salvar"
    if _logica.estado == "leitura":
        return ""
    if _main._pedidos and (_main._pedidos.ocupado()
            or _main._pedidos.ui_aberta()
            or _main._pedidos.estado() not in ["casa", "taxi_indo"]):
        return "No meio da ida ao mercado não salva — volta pra casa antes"
    if _main._visita and _main._visita.ativo():
        return "Visita na casa — resolve a visita antes de salvar"
    if not _logica._telefone.is_empty() \
            or not _logica._escolha.is_empty():
        return "Telefone tocando — atende ou deixa cair antes"
    if _logica.no_colo():
        return "Filho no colo — põe ele no chão pra salvar"
    if not _logica._canal.is_empty():
        return "Termina o que ela está fazendo pra salvar"
    if _main._deitada_em != "" \
            and _logica.estado != "abertura":
        return "Deitada não salva — levanta (E) ou espera a leitura"
    if _main._sentado_em != "":
        return "Sentada não salva — levanta (E) pra salvar"
    if _main._casa and _main._casa.usando_vaso():
        return "No vaso não salva, né"
    if _main._casa and _main._casa.trabalhando():
        return "Trabalhando não salva — levanta do PC antes"
    if _main._preparando or _main._telefone_ativo \
            or _main._bocejando_para_cama:
        return "Ela está no meio de uma ação — espera terminar"
    if _main._casa and _main._casa.trocando_roupa():
        return "Ela está escolhendo a roupa — espera"
    if _main._item_na_mao() != "":
        return "Mãos ocupadas com %s — pouse ou devolva (F) pra salvar" \
            % _main._item_na_mao()
    return ""


## Na leitura, guardar as maos e o mesmo que o proximo_dia
## ja fazia (devolve pra origem); o autosave nao pode
## gravar item "na mao" que sumiria ao carregar.
func _guardar_maos() -> void:
    if _main._rotina and _main._rotina.carregando() != "":
        _main._rotina.devolver()
    if _main._cozinha and _main._cozinha.carregando() != "":
        _main._cozinha.devolver()
    if _main._casa and _main._casa.carregando() != "":
        if not _main._casa.devolver():
            _main._casa.soltar_objeto_no_chao(
                Vector3(2.30, 0.50, -2.80))
    if _main._posicionando != "":
        _main._cancelar_posicionamento(false)
    if _main._carregando != "":
        _main._devolver(_main._carregando)


func salvar(slot := "manual") -> bool:
    _confirmar_apagar = false
    var motivo := motivo_nao_salvar()
    if motivo != "":
        _avisar(motivo)
        return false
    if _logica.estado == "leitura":
        _guardar_maos()
    var pivo: Node3D = _jogador.get_node_or_null("PivoCamera")
    var dados := {
        "versao": VERSAO, "tipo": "mainha-campanha",
        "build_id": build_id_atual(),
        "slot": slot,
        "salvo_em": Time.get_datetime_string_from_system(),
        "dia": _logica.dia, "hora_min": _logica.hora_min,
        "estado": _logica.estado,
        "logica": _logica.estado_save(),
        "layout": _main.dados_layout(),
        "casa": _main._casa.estado_save(),
        "cozinha": _main._cozinha.estado_save(),
        "rotina": _main._rotina.estado_save(),
        "fase_a": _main._fase_a.estado_save(),
        "pedidos": _main._pedidos.estado_save()
            if _main._pedidos else {},
        "mae": {
            "pos": [_jogador.global_position.x,
                _jogador.global_position.y,
                _jogador.global_position.z],
            "yaw": _jogador.rotation.y,
            "pitch": pivo.rotation.x if pivo else 0.0,
            "terceira_pessoa": _jogador.terceira_pessoa,
            "roupa_indice": _jogador.roupa_indice(),
            "expressao": String(_jogador.expressao_atual()),
            "exaustao": _jogador.nivel_exaustao},
        "filho": {
            "pos": [_filho.global_position.x,
                _filho.global_position.y,
                _filho.global_position.z],
            "yaw": _filho.rotation.y,
            "expressao": String(_filho.expressao_atual())},
        "gato": {
            "pos": [_gato.global_position.x,
                _gato.global_position.y,
                _gato.global_position.z],
            "yaw": _gato.rotation.y,
            "quer_comer": bool(_gato.quer_comer)}}
    var caminho := _caminho(slot)
    var temporario := caminho + ".tmp"
    var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
    if arquivo == null:
        _avisar("Não consegui escrever o save em user://")
        return false
    arquivo.store_string(JSON.stringify(dados, "  "))
    arquivo.close()
    var erro := DirAccess.rename_absolute(
        ProjectSettings.globalize_path(temporario),
        ProjectSettings.globalize_path(caminho))
    if erro != OK:
        _avisar("Não consegui gravar o save (erro %d)" % erro)
        return false
    ultimo_motivo = ""
    atualizar_status()
    _main._avisar("%s — Dia %d · %s" % [
        "Autosave da leitura" if slot == "auto"
        else "Campanha salva",
        _logica.dia, _logica.hora_texto()])
    return true


## Chamado pela logica ao fechar o dia (entrar na leitura).
func autosave_leitura() -> void:
    if _logica.ativo and _logica.estado == "leitura":
        salvar("auto")


# ---------- carregar ----------
## Valida TUDO antes de mexer no mundo: save corrompido ou
## de versao antiga recusa com aviso e o jogo fica intacto.
func _validar(dados: Variant) -> String:
    if not (dados is Dictionary):
        return "Save corrompido — recusado, jogo intacto"
    if String(dados.get("tipo", "")) != "mainha-campanha":
        return "Isso não é um save da campanha — recusado"
    if int(dados.get("versao", 0)) != VERSAO:
        return "Save da versão %s — esta build lê a versão %d; recusado" \
            % [str(dados.get("versao", "?")), VERSAO]
    if not _carimbo_valido(dados):
        return "Save de outra build — descartado, " \
            + "campanha começa do zero"
    for campo in ["logica", "layout", "casa", "cozinha",
            "rotina", "fase_a", "mae", "filho", "gato"]:
        if not (dados.get(campo) is Dictionary):
            return "Save incompleto (sem %s) — recusado" % campo
    var logica: Dictionary = dados["logica"]
    if int(logica.get("dia", 0)) < 1:
        return "Save com dia inválido — recusado"
    # P0.1: cabecalho (menu/celular leem dados.dia) e logica
    # (leitura/contador leem logica.dia) tem que concordar;
    # divergente e save trocado/corrompido -- recusar antes
    # de mexer no mundo, nao mostrar um dia e jogar outro
    if int(dados.get("dia", -1)) != int(logica.get("dia", 0)) \
            or String(dados.get("estado", "")) \
                != String(logica.get("estado", "")):
        return "Save inconsistente (dia/estado do cabeçalho " \
            + "≠ lógica) — recusado, jogo intacto"
    var hora := float(logica.get("hora_min", -1.0))
    if hora < 330.0 or hora > 1410.0:
        return "Save com hora inválida — recusado"
    if String(logica.get("estado", "")) not in [
            "abertura", "dia", "leitura"]:
        return "Save com estado inválido — recusado"
    for nec in ["mae", "filho_nec", "gato_nec"]:
        if not (logica.get(nec) is Dictionary) \
                or (logica[nec] as Dictionary).is_empty():
            return "Save sem necessidades (%s) — recusado" % nec
        for chave in logica[nec]:
            if not (logica[nec][chave] is float
                    or logica[nec][chave] is int):
                return "Save com necessidade inválida — recusado"
    for lista in ["expectativas", "cobrancas_amanha",
            "dividas", "feito_dia"]:
        if not (logica.get(lista) is Array):
            return "Save incompleto (sem %s) — recusado" % lista
    # chave "pedidos" (Fase J) e opcional: save anterior a J
    # carrega com roupa original/estoque extra vazio
    if dados.has("pedidos") \
            and not (dados["pedidos"] is Dictionary):
        return "Save com pedidos inválidos — recusado"
    if not (dados["layout"].get("pecas") is Array):
        return "Save sem layout da casa — recusado"
    if not (dados["mae"].get("pos") is Array) \
            or (dados["mae"]["pos"] as Array).size() != 3:
        return "Save sem posição da mãe — recusado"
    return ""


func carregar(slot := "manual") -> bool:
    _confirmar_apagar = false
    if _main._inventario and _main._inventario.visible:
        _avisar("Fecha o inventário pra carregar")
        return false
    var caminho := _caminho(slot)
    if not FileAccess.file_exists(caminho):
        _avisar("Nenhum save %s ainda (Esc + 7 salva)" % (
            "automático" if slot == "auto" else "manual"))
        return false
    if descartar_se_outra_build(caminho):
        _avisar("Save de outra build — descartado; "
            + "campanha começa do zero")
        return false
    var dados: Variant = _ler_json(caminho)
    var motivo := _validar(dados)
    if motivo != "":
        _avisar(motivo)
        return false
    # limpa o estado preso da sessao atual (visita, colo,
    # sentada, maos...) e aplica na ordem: layout -> casa/
    # cozinha/rotina -> logica -> pessoas
    _logica._soltar_colo(false)
    _main.limpar_estado_para_novo_dia()
    _main.aplicar_dados_layout(dados["layout"], true)
    _main._casa.aplicar_estado_save(dados["casa"])
    _main._cozinha.aplicar_estado_save(dados["cozinha"])
    _main._rotina.aplicar_estado_save(dados["rotina"])
    _main._fase_a.aplicar_estado_save(dados["fase_a"])
    if _main._pedidos:
        _main._pedidos.aplicar_estado_save(
            dados.get("pedidos", {}))
    _logica.aplicar_estado_save(dados["logica"])
    var mae: Dictionary = dados["mae"]
    _jogador.trocar_roupa(int(mae.get("roupa_indice", 0)))
    _jogador.definir_visao(
        bool(mae.get("terceira_pessoa", false)), true)
    _jogador.set_exaustao(float(mae.get("exaustao", 0.0)))
    var pos_mae: Array = mae["pos"]
    _jogador.velocity = Vector3.ZERO
    _jogador.global_position = Vector3(float(pos_mae[0]),
        float(pos_mae[1]), float(pos_mae[2]))
    _jogador.rotation.y = float(mae.get("yaw", 0.0))
    var pivo: Node3D = _jogador.get_node_or_null("PivoCamera")
    if pivo:
        pivo.rotation.x = float(mae.get("pitch", 0.0))
    if String(mae.get("expressao", "")) != "":
        _jogador.set_expressao(
            StringName(mae["expressao"]))
    var filho: Dictionary = dados["filho"]
    var pos_filho: Array = filho.get("pos", [3.4, 0.02, -2.8])
    _filho.encerrar_sentar()
    _filho.sair_da_espera()
    _filho.global_position = Vector3(float(pos_filho[0]),
        float(pos_filho[1]), float(pos_filho[2]))
    _filho.rotation.y = float(filho.get("yaw", 0.0))
    if String(filho.get("expressao", "")) != "":
        _filho.set_expressao(StringName(filho["expressao"]))
    var gato: Dictionary = dados["gato"]
    var pos_gato: Array = gato.get("pos", [2.0, 0.02, -2.0])
    _gato.global_position = Vector3(float(pos_gato[0]),
        float(pos_gato[1]), float(pos_gato[2]))
    _gato.rotation.y = float(gato.get("yaw", 0.0))
    _gato.quer_comer = bool(gato.get("quer_comer", false))
    if _logica.estado in ["abertura", "leitura"]:
        # ela (e o filho) na cama, como o save deixou; a
        # leitura continua leitura, nao vira abertura
        var estado_salvo: String = _logica.estado
        var dorme_ate: float = _logica._filho_dorme_ate_min
        _logica._abertura_cama()
        _logica.estado = estado_salvo
        _logica._filho_dorme_ate_min = dorme_ate
        if estado_salvo == "leitura":
            _logica._leitura_painel.visible = true
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    else:
        _filho.iniciar_ronda(1)
        _gato.iniciar_ronda(1)
        if _gato.quer_comer and _main._fase_a \
                .tigela_gato_cheia():
            _gato.ir_comer(_main._fase_a.item(
                "tigela_gato")["no"].global_position, 6.0)
    _main._fase_a.definir_celular_visivel(false)
    if _main._pausa and _main._pausa.visible:
        _main._pausa.visible = false
    _main._atualizar_congelamento_modal()
    if _logica.estado != "leitura":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _logica._atualizar_sol()
    _logica._atualizar_celular(true)
    ultimo_motivo = ""
    atualizar_status()
    _main._avisar("Save carregado — Dia %d · %s%s" % [
        _logica.dia, _logica.hora_texto(),
        " (leitura do dia)" if _logica.estado == "leitura"
        else ""])
    return true


func apagar_manual() -> void:
    if not FileAccess.file_exists(caminho_manual):
        _avisar("Nenhum save manual pra apagar")
        return
    if not _confirmar_apagar:
        _confirmar_apagar = true
        _avisar("Apagar o save manual? Aperta 9/clica de novo "
            + "pra confirmar (o autosave fica)")
        return
    _confirmar_apagar = false
    DirAccess.remove_absolute(
        ProjectSettings.globalize_path(caminho_manual))
    ultimo_motivo = ""
    atualizar_status()
    _main._avisar("Save manual apagado (autosave da leitura "
        + "continua)")


# ---------- teclas 7/8/9 com a pausa aberta ----------
func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey and event.pressed
            and not event.echo):
        return
    # D1: 7/8/9 so na pausa (livres do trabalho e do celular)
    if not (_main._pausa and _main._pausa.visible):
        return
    if _main._inventario and _main._inventario.visible:
        return
    if _main._casa and _main._casa.menu_pc_aberto():
        return
    if _logica._trabalho_painel \
            and _logica._trabalho_painel.visible:
        return  # 7/8/9 sao os grupos do trabalho
    match (event as InputEventKey).keycode:
        KEY_7, KEY_KP_7:
            salvar("manual")
        KEY_8, KEY_KP_8:
            carregar("manual")
        KEY_9, KEY_KP_9:
            apagar_manual()


# ---------- checks da Fase E ----------
func _preparar_dia_teste() -> void:
    # cascata da suite (como a Fase C): pausa/inventario/
    # menu PC/painel de trabalho/visita vazados invertiam
    # o _alternar_pausa e o 7/8 nunca chegava no save --
    # isolada a Fase E passava, na suite nao. Reset de
    # setup, nenhum check afrouxado.
    if _main._modo_inventario or _main._cam_livre:
        _main._desativar_modo_inventario()
    if _main._inventario:
        _main._inventario.visible = false
    if _main._pausa and _main._pausa.visible:
        _main._fechar_pausa()
    if _main._casa and _main._casa.menu_pc_aberto():
        _main._casa.sair_pc()
    if _logica._trabalho_painel:
        _logica._trabalho_painel.visible = false
    if _main._visita and _main._visita.ativo():
        _main._visita.cancelar()
    _logica._telefone.clear()
    _logica._escolha.clear()
    _logica._canal.clear()
    _main._celular_interativo = false
    if _main._rotina:
        _main._rotina.devolver()
    if _main._casa:
        _main._casa.devolver()
    _main._montar_layout_video()
    _logica.iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _logica.estado = "dia"
    _main._deitada_em = ""
    _main._sentado_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    _jogador.parar_animacao()
    _jogador.ir_para(Vector3(2.30, 0.05, -2.85),
        Vector3(4.30, 0.9, -2.85))
    _main._fase_a.definir_celular_visivel(false)
    _main._atualizar_congelamento_modal()


func testar_fase_e() -> void:
    for caminho in [caminho_manual, caminho_auto]:
        if FileAccess.file_exists(caminho):
            DirAccess.remove_absolute(
                ProjectSettings.globalize_path(caminho))
    # 1) salvar no meio do dia (C + 7 de verdade), mutar
    # tudo, carregar (C + 8) e conferir os campos-chave
    _preparar_dia_teste()
    _logica.dia = 2
    _logica.hora_min = 500.0
    _logica.saldo = 1234
    _logica.mae["energia"] = 41.0
    _logica.mae["estresse"] = 63.0
    _logica.filho_nec["atencao"] = 72.0
    _logica.gato_nec["caixa"] = 81.0
    _logica._registrar_cobranca("telefone",
        "Pagar a cobrança do telefone (50)", "cobrança",
        "telefone", 50)
    for e in _logica.expectativas:
        if e["id"] == "cafe_filho":
            e["estado"] = "cumprida"
    _jogador.trocar_roupa(2)
    if not _main._portas["entrada"]["aberta"]:
        _main._alternar_porta("entrada")
    _main._definir_luz("sala", false)
    if not _main._casa.esta_ligado("sala_tv"):
        _main._casa.alternar("sala_tv", true)
    _main._cozinha._definir_aberto(
        "geladeira:Pivo_Porta_Geladeira", true, true)
    _main._fase_a.definir_tigela_gato(false)
    var rotina = _main._rotina
    var panela: Dictionary = rotina.item("panela_guardada")
    var comida: Dictionary = rotina.item("proteina")
    var panela_no: Node3D = panela["no"]
    if panela_no.get_parent() != rotina:
        panela_no.get_parent().remove_child(panela_no)
        rotina.add_child(panela_no)
    panela_no.global_position = Vector3(0.92, 0.92, -5.66)
    panela_no.visible = true
    panela["local"] = "fogao"
    panela["comida_id"] = "proteina"
    panela["suja"] = false
    var comida_no: Node3D = comida["no"]
    if comida_no.get_parent() != panela_no:
        comida_no.get_parent().remove_child(comida_no)
        panela_no.add_child(comida_no)
    comida_no.position = Vector3(0.0, 0.045, 0.0)
    comida_no.scale = Vector3.ONE * 0.55
    comida_no.visible = false
    (comida["forma"] as CollisionShape3D).disabled = true
    comida["local"] = "panela"
    comida["estado"] = "cozinhando"
    comida["tempo"] = 12.0
    rotina._atualizar_conteudo_panela()
    var dividas_antes: int = _logica.dividas.size()
    var itens_antes: int = rotina._itens.size()
    # HUD nova: C abre so tarefas (7 nao salva sem pausa);
    # save e Esc + 7 na pausa
    await _main._apertar_tecla(KEY_C)
    var e1: bool = _main._fase_a.celular_visivel()
    await _main._apertar_tecla(KEY_7)
    e1 = e1 and not FileAccess.file_exists(caminho_manual)
    await _main._apertar_tecla(KEY_C)
    _main._alternar_pausa()
    await _main._apertar_tecla(KEY_7)
    e1 = e1 and FileAccess.file_exists(caminho_manual) \
        and cabecalho("manual")["dia"] == 2
    _main._fechar_pausa()
    # muta o mundo inteiro
    _logica.dia = 5
    _logica.hora_min = 400.0
    _logica.saldo = 1
    _logica.mae["energia"] = 99.0
    _logica.mae["estresse"] = 1.0
    _logica.filho_nec["atencao"] = 1.0
    _logica.gato_nec["caixa"] = 1.0
    _logica.cobrancas_amanha.clear()
    for d in _logica.dividas:
        (d["no"] as Node3D).free()
    _logica.dividas.clear()
    _jogador.trocar_roupa(0)
    _main._alternar_porta("entrada")
    _main._definir_luz("sala", true)
    _main._casa.alternar("sala_tv", true)
    _main._cozinha._definir_aberto(
        "geladeira:Pivo_Porta_Geladeira", false, true)
    _main._fase_a.definir_tigela_gato(true)
    comida["estado"] = "crua"
    comida["tempo"] = 0.0
    panela["local"] = "armario_baixo"
    panela["comida_id"] = ""
    _jogador.ir_para(Vector3(1.60, 0.05, -4.60),
        Vector3(1.60, 0.9, -5.60))
    _main._alternar_pausa()
    await _main._apertar_tecla(KEY_8)
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    var cafe_cumprida := false
    for e in _logica.expectativas:
        if e["id"] == "cafe_filho":
            cafe_cumprida = e["estado"] == "cumprida"
    e1 = e1 and _logica.dia == 2 \
        and absf(_logica.hora_min - 500.0) < 3.0 \
        and _logica.saldo == 1234 \
        and absf(float(_logica.mae["energia"]) - 41.0) < 2.0 \
        and absf(float(_logica.mae["estresse"]) - 63.0) < 2.0 \
        and absf(float(_logica.filho_nec["atencao"]) - 72.0) < 3.0 \
        and absf(float(_logica.gato_nec["caixa"]) - 81.0) < 2.0 \
        and _logica.dividas.size() == dividas_antes \
        and _logica.cobrancas_amanha.size() == 1 \
        and cafe_cumprida \
        and _jogador.roupa_indice() == 2 \
        and _main._portas["entrada"]["aberta"] \
        and not _main._luz_acesa["sala"] \
        and _main._casa.esta_ligado("sala_tv") \
        and _main._cozinha.esta_aberto(
            "geladeira:Pivo_Porta_Geladeira") \
        and not _main._fase_a.tigela_gato_cheia() \
        and rotina._itens.size() == itens_antes \
        and String(rotina.item("panela_guardada")["local"]) \
            == "fogao" \
        and String(rotina.item("proteina")["estado"]) \
            == "cozinhando" \
        and absf(float(rotina.item("proteina")["tempo"])
            - 12.0) < 2.0 \
        and _jogador.global_position.distance_to(
            Vector3(2.30, 0.05, -2.85)) < 0.35 \
        and not _main._fase_a.celular_visivel() \
        and not _main._pausa.visible
    if not e1:
        print("FASE_E_DEBUG e1 motivo=", ultimo_motivo,
            " pausa=", _main._pausa.visible,
            " inventario=", _main._inventario.visible
                if _main._inventario else "?",
            " menu_pc=", _main._casa.menu_pc_aberto(),
            " trabalho_painel=",
            _logica._trabalho_painel.visible,
            " cabecalho=", cabecalho("manual"))
    print("TESTE_FASE_E_SAVE_MEIO_DIA campos_chave=", e1,
        " dia=", _logica.dia, " saldo=", _logica.saldo,
        " dividas=", _logica.dividas.size(), " ",
        "OK" if e1 else "FALHOU")

    # 2) leitura: autosave + resumo exportado + save manual
    # na leitura; carregar volta pra leitura e o Enter
    # comeca o dia seguinte com a divida atravessando
    _preparar_dia_teste()
    _logica.dia = 3
    _logica.hora_min = 1290.0
    _logica.saldo = 777
    _logica._registrar_feito("teste da leitura")
    var dividas_leitura: int = _logica.dividas.size()
    _logica._fechar_dia(false)
    var resumo := "user://resumo-dia-3.txt"
    var e2: bool = _logica.estado == "leitura" \
        and cabecalho("auto")["ok"] \
        and cabecalho("auto")["dia"] == 3 \
        and FileAccess.file_exists(resumo) \
        and FileAccess.get_file_as_string(resumo) \
            .contains("Saldo: R$ 777")
    # leitura: pausa por cima + 7 salva (save na leitura)
    _main._alternar_pausa()
    e2 = e2 and _main._pausa.visible
    await _main._apertar_tecla(KEY_7)
    e2 = e2 and cabecalho("manual")["dia"] == 3 \
        and cabecalho("manual")["estado"] == "leitura"
    _main._fechar_pausa()
    _logica.dia = 9
    _logica.saldo = 1
    e2 = e2 and carregar("manual") and _logica.dia == 3 \
        and _logica.saldo == 777 \
        and _logica.estado == "leitura" \
        and _logica.leitura_texto().contains("Saldo: R$ 777") \
        and _logica.leitura_texto().contains(
            "dormir e começar o dia 4")
    await _main._apertar_tecla(KEY_ENTER)
    await get_tree().create_timer(0.3).timeout
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    e2 = e2 and _logica.dia == 4 \
        and _logica.estado == "abertura" \
        and _logica.dividas.size() >= dividas_leitura
    if not e2:
        print("FASE_E_DEBUG e2 motivo=", ultimo_motivo,
            " estado=", _logica.estado,
            " cabecalho_auto=", cabecalho("auto"),
            " cabecalho_manual=", cabecalho("manual"))
    print("TESTE_FASE_E_LEITURA_AUTOSAVE leitura_auto_resumo=",
        e2, " dia=", _logica.dia, " ",
        "OK" if e2 else "FALHOU")

    # 3) save invalido/versao antiga recusado sem quebrar;
    # apagar pede confirmacao e so apaga o manual
    _preparar_dia_teste()
    _logica.dia = 2
    _logica.saldo = 555
    var arquivo := FileAccess.open(caminho_manual,
        FileAccess.WRITE)
    arquivo.store_string("{isso nao e json")
    arquivo.close()
    var e3: bool = not carregar("manual") \
        and _logica.dia == 2 and _logica.saldo == 555 \
        and ultimo_motivo.contains("corrompido")
    arquivo = FileAccess.open(caminho_manual, FileAccess.WRITE)
    arquivo.store_string(JSON.stringify({
        "versao": 99, "tipo": "mainha-campanha"}))
    arquivo.close()
    e3 = e3 and not carregar("manual") \
        and _logica.saldo == 555 \
        and ultimo_motivo.contains("versão 99")
    # P0.1: cabecalho dia 99 com logica dia 2 = save trocado;
    # recusa sem mexer no contador (menu nao mostra um dia
    # e a leitura outro)
    e3 = e3 and salvar("manual")
    var dados_trocados: Dictionary = _ler_json(caminho_manual)
    dados_trocados["dia"] = 99
    arquivo = FileAccess.open(caminho_manual, FileAccess.WRITE)
    arquivo.store_string(JSON.stringify(dados_trocados, "  "))
    arquivo.close()
    e3 = e3 and not carregar("manual") \
        and _logica.dia == 2 and _logica.saldo == 555 \
        and ultimo_motivo.contains("inconsistente")
    e3 = e3 and salvar("manual")
    apagar_manual()
    e3 = e3 and FileAccess.file_exists(caminho_manual)
    apagar_manual()
    e3 = e3 and not FileAccess.file_exists(caminho_manual) \
        and FileAccess.file_exists(caminho_auto) \
        and not carregar("manual")
    print("TESTE_FASE_E_INVALIDO recusado_intacto_apagar=", e3,
        " motivo=", ultimo_motivo, " ",
        "OK" if e3 else "FALHOU")

    # 4) recusas honestas no meio do dia: sentada, visita,
    # telefone tocando, deitada de cochilo, maos ocupadas
    _preparar_dia_teste()
    _main._sentado_em = "sofa"
    var e4: bool = not salvar("manual") \
        and ultimo_motivo.contains("Sentada")
    _main._sentado_em = ""
    _logica._telefone = {"tipo": "cobranca"}
    e4 = e4 and not salvar("manual") \
        and ultimo_motivo.contains("Telefone")
    _logica._telefone.clear()
    _main._deitada_em = "cama_casal"
    e4 = e4 and not salvar("manual") \
        and ultimo_motivo.contains("Deitada")
    _main._deitada_em = ""
    e4 = e4 and _main._visita.tocar_campainha("carteiro_f")
    e4 = e4 and not salvar("manual") \
        and ultimo_motivo.contains("Visita")
    _main._visita.cancelar()
    e4 = e4 and rotina.pegar("leite")
    e4 = e4 and not salvar("manual") \
        and ultimo_motivo.contains("Mãos ocupadas")
    rotina.devolver()
    e4 = e4 and salvar("manual")
    print("TESTE_FASE_E_RECUSAS motivos=", e4, " ",
        "OK" if e4 else "FALHOU")

    # 5) UI: botoes/status na pausa, C abre so tarefas e
    # solta o mouse, Esc guarda sem abrir pausa, 7 sem
    # pausa nao age
    _preparar_dia_teste()
    var e5: bool = _status != null and _botao_carregar != null \
        and _botao_auto != null
    atualizar_status()
    e5 = e5 and _status.text.contains("Save:")
    if FileAccess.file_exists(caminho_manual):
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(caminho_manual))
    await _main._apertar_tecla(KEY_7)
    e5 = e5 and not FileAccess.file_exists(caminho_manual)
    await _main._apertar_tecla(KEY_C)
    e5 = e5 and _main._fase_a.celular_visivel() \
        and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
    await _main._apertar_tecla(KEY_ESCAPE)
    # headless nao captura mouse de verdade; o que da pra
    # provar aqui e fechar sem abrir a pausa
    e5 = e5 and not _main._fase_a.celular_visivel() \
        and not (_main._pausa and _main._pausa.visible)
    print("TESTE_FASE_E_CELULAR_UI botoes_teclas_mouse=", e5,
        " ", "OK" if e5 else "FALHOU")

    # 6) carimbo de build: save sem carimbo ou com carimbo
    # velho e recusado E apagado (manual+auto+bandeira do
    # slot), configuracao sentinela fica, e save da build
    # atual salva/carrega normal (manual e auto)
    _preparar_dia_teste()
    _logica.dia = 2
    _logica.saldo = 555
    var e6: bool = build_id_atual() != "" \
        and salvar("manual") \
        and String(_ler_json(caminho_manual).get(
            "build_id", "")) == build_id_atual() \
        and cabecalho("manual")["ok"]
    # manual com carimbo velho + auto sem carimbo (save
    # antigo) + bandeira apontando pro manual + sentinela
    var dados_velhos: Dictionary = _ler_json(caminho_manual)
    dados_velhos["build_id"] = "build-velha-0.0.0"
    arquivo = FileAccess.open(caminho_manual, FileAccess.WRITE)
    arquivo.store_string(JSON.stringify(dados_velhos, "  "))
    arquivo.close()
    var dados_sem_carimbo: Dictionary = \
        _ler_json(caminho_manual)
    dados_sem_carimbo.erase("build_id")
    dados_sem_carimbo["slot"] = "auto"
    arquivo = FileAccess.open(caminho_auto, FileAccess.WRITE)
    arquivo.store_string(
        JSON.stringify(dados_sem_carimbo, "  "))
    arquivo.close()
    arquivo = FileAccess.open(caminho_bandeira,
        FileAccess.WRITE)
    arquivo.store_string("manual")
    arquivo.close()
    var sentinela := "user://teste_config_sentinela.cfg"
    arquivo = FileAccess.open(sentinela, FileAccess.WRITE)
    arquivo.store_string("[config]\nfica=1\n")
    arquivo.close()
    _descartar_saves_outra_build()
    e6 = e6 and not FileAccess.file_exists(caminho_manual) \
        and not FileAccess.file_exists(caminho_auto) \
        and not FileAccess.file_exists(caminho_bandeira) \
        and FileAccess.file_exists(sentinela) \
        and not cabecalho("manual")["ok"] \
        and not carregar("auto") \
        and _logica.dia == 2 and _logica.saldo == 555
    # recusa tambem pelo carregar direto (sem passar pelo
    # descarte da abertura): replanta o velho e carrega
    arquivo = FileAccess.open(caminho_manual, FileAccess.WRITE)
    arquivo.store_string(JSON.stringify(dados_velhos, "  "))
    arquivo.close()
    e6 = e6 and not carregar("manual") \
        and not FileAccess.file_exists(caminho_manual) \
        and ultimo_motivo.contains("outra build") \
        and _logica.dia == 2 and _logica.saldo == 555
    # mesma build: manual e auto salvam e carregam
    e6 = e6 and salvar("manual") and salvar("auto") \
        and cabecalho("manual")["ok"] \
        and cabecalho("auto")["ok"]
    _logica.dia = 9
    _logica.saldo = 1
    e6 = e6 and carregar("manual") and _logica.dia == 2 \
        and _logica.saldo == 555
    DirAccess.remove_absolute(
        ProjectSettings.globalize_path(sentinela))
    print("TESTE_FASE_E_BUILD velho_descartado_atual_carrega=",
        e6, " build_id=", build_id_atual(), " ",
        "OK" if e6 else "FALHOU")

    # restaura o mundo e limpa os arquivos de teste
    _logica.desativar()
    _main._deitada_em = ""
    _main._sentado_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    _jogador.parar_animacao()
    _jogador.trocar_roupa(0)
    _jogador.ir_para(Vector3(2.30, 0.05, -2.85),
        Vector3(4.30, 0.9, -2.85))
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _main._fase_a.definir_celular_visivel(false)
    _main._montar_layout_video()
    for caminho in [caminho_manual, caminho_auto]:
        if FileAccess.file_exists(caminho):
            DirAccess.remove_absolute(
                ProjectSettings.globalize_path(caminho))
    get_tree().paused = false
