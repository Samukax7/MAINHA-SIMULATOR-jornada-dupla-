extends Node3D
## Lista 6 C4 (2026-12-29) — livro de receitas fisico no
## escritorio, ao lado do armario de livros K19 (parede
## oeste, prateleirinha ao sul do armario), com as 42
## receitas de C3.1-C3.14: pagina por receita, desenho do
## prato, ingredientes icone+nome, utensilio/destino e
## passo a passo visual (quadros icone+seta reusando o
## que ja existe). Filho de livros_armario.gd (quem o
## logica_dia ja instancia): nenhum hook novo no main/
## logica pra nascer; ganchos de prompt/F estao no
## relatorio da Lista 6 (agente B).
##
## Consulta, nao requisito: cozinhar sem abrir continua
## valendo, mistura da casa idem (C4.5). Preferida do
## filho e panelada de domingo ganham marcador desenhado
## na pagina; receita gated (sem caminho jogavel ainda)
## diz isso na pagina, sem prometer.
##
## Orcamento C4.4: atlas unico 512x512 gerado por codigo
## (assets/livro_receitas/gerar_atlas.py.txt, icones K6
## reaproveitados), carregado so ao abrir e solto ao
## fechar; pagina aberta e UI 2D; fechado, 0 draw da
## pagina (so o livro fisico, 4 caixas + rotulo).
##
## Pausa: decisao aberta do Lukas (livro aberto pausa o
## dia ou o relogio segue?). Proposta reversivel seguindo
## o padrao dos outros paineis de leitura (inventario/
## pausa/leitura do dia congelam o mundo): PAUSA_AO_ABRIR
## = true congela relogio e mundo enquanto le; virar pra
## false deixa o dia seguir (celular/status nao pausam).
##
## Controles no padrao existente: E/✕ abre e folheia pra
## frente, F/○/Esc fecha sem residual, setas/A/D e
## D-pad folheiam, touch toca no livro e nos botoes.

const Rotina := preload("res://cozinha_rotina.gd")
const ATLAS_CAMINHO := \
    "res://assets/livro_receitas/atlas.png"
const POS_LIVRO := Vector3(7.62, 1.08, -0.82)
const PAUSA_AO_ABRIR := true  # L6-7 aprovado: pausa o dia
## Ordem dos icones 32x32 no atlas (grade 16x4 em
## y=384); espelha ICONES do gerar_atlas.py.txt.
const ICONES := [
    "proteina", "legume", "ovo", "verdura", "queijo",
    "manteiga", "molho", "tempero_porta", "leite",
    "fruta", "iogurte", "sorvete", "sobra", "arroz",
    "feijao", "pao_frances", "farinha_trigo",
    "farinha_mandioca", "chocolate_po", "fermento",
    "acucar", "cafe", "suco", "panela", "forma",
    "tigela", "xicara", "prato", "fogao", "forno",
    "microondas", "nenhum", "pegar", "por", "esperar",
    "servir", "misturar"]
const NOME_UTENSILIO := {
    "panela": "panela", "forma": "forma de forno",
    "tigela": "tigela", "xicara": "xícara"}
const NOME_DESTINO_LIVRO := {
    "fogao": "fogão", "forno": "forno",
    "microondas": "micro-ondas", "nenhum": "sem fogo"}

var _main
var _aberto := false
var _pagina := 0
var _atlas: Texture2D
# UI (criada uma vez, invisivel = 0 draw da pagina)
var _camada: CanvasLayer
var _raiz_ui: Control
var _coluna_esq: VBoxContainer
var _coluna_dir: VBoxContainer
var _rotulo_pagina: Label
var _btn_anterior: Button
var _btn_proxima: Button
var _btn_fechar: Button


func setup(main) -> void:
    _main = main
    process_mode = Node.PROCESS_MODE_ALWAYS
    _construir_livro_fisico()
    _criar_ui()
    for a in OS.get_cmdline_user_args():
        if a == "--teste-receitas-livro":
            call_deferred("_rodar_check")
        elif a.begins_with("--screenshot-livro-receitas="):
            call_deferred("_rodar_screenshots",
                a.trim_prefix(
                    "--screenshot-livro-receitas="))


# ---------- livro fisico ----------

func _mat(cor: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = 0.85
    return m


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3,
        mat: Material) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    no.mesh = malha
    no.material_override = mat
    no.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    pai.add_child(no)
    return no


func _construir_livro_fisico() -> void:
    var madeira := _mat(Color(0.78, 0.58, 0.42))
    var capa := _mat(Color(0.92, 0.45, 0.38))  # coral
    var paginas := _mat(Color(0.97, 0.94, 0.86))
    var faixa := _mat(Color(0.95, 0.75, 0.30))
    var raiz := Node3D.new()
    raiz.name = "LivroReceitasC4"
    raiz.position = POS_LIVRO
    add_child(raiz)
    # prateleirinha na parede + mao francesa
    _caixa(raiz, Vector3(-0.02, -0.20, 0.0),
        Vector3(0.26, 0.03, 0.38), madeira)
    _caixa(raiz, Vector3(-0.10, -0.28, 0.0),
        Vector3(0.04, 0.14, 0.30), madeira)
    # livro em pe, capa pra leste (frente de quem le):
    # mesmo desenho de caixa do K19, capa propria pintada
    _caixa(raiz, Vector3(0.0, 0.0, 0.0),
        Vector3(0.055, 0.36, 0.27), capa)
    _caixa(raiz, Vector3(0.012, 0.0, 0.0),
        Vector3(0.045, 0.335, 0.245), paginas)
    _caixa(raiz, Vector3(0.038, 0.10, 0.0),
        Vector3(0.006, 0.07, 0.20), faixa)
    # mira do main le fixo: prompt "E — abrir o livro de
    # receitas" (sem rotulo flutuante, regra das filhas)
    var corpo := StaticBody3D.new()
    corpo.name = "ColisaoLivroReceitas"
    corpo.set_meta("fixo_nome", "Livro de receitas")
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = Vector3(0.28, 0.46, 0.40)
    forma.shape = caixa
    corpo.add_child(forma)
    raiz.add_child(corpo)


func _perto_do_livro() -> bool:
    if _main == null or _main._jogador == null:
        return false
    var pos: Vector3 = _main._jogador.global_position
    if pos.x < POS_LIVRO.x + 0.05:
        return false  # da parede nao abre atraves dela
    var d := pos - POS_LIVRO
    d.y = 0.0
    return d.length() <= 1.55


## E so abre mirando o livro (prompt do main le a mesma
## mirada): proximidade sozinha sequestrava o E de quem
## estava sentada no PC do escritorio (K43) ou usando
## outra coisa perto da prateleira.
func _mirando_livro() -> bool:
    return _main != null and String(
        _main.get("_mirada")) == "fixo:Livro de receitas"


func _maos_livres() -> bool:
    if _main._rotina and _main._rotina.carregando() != "":
        return false
    if _main.has_method("_item_na_mao") \
            and _main._item_na_mao() != "":
        return false
    return true


# ---------- UI da pagina ----------

func _criar_ui() -> void:
    _camada = CanvasLayer.new()
    _camada.name = "LivroReceitasUI"
    _camada.layer = 18
    _camada.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(_camada)
    _raiz_ui = Control.new()
    _raiz_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
    _raiz_ui.visible = false
    _camada.add_child(_raiz_ui)
    var fundo := ColorRect.new()
    fundo.color = Color(0.05, 0.03, 0.08, 0.55)
    fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
    _raiz_ui.add_child(fundo)
    var painel := PanelContainer.new()
    painel.set_anchors_preset(Control.PRESET_CENTER)
    painel.position = Vector2(-450, -295)
    painel.size = Vector2(900, 590)
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.99, 0.96, 0.88, 0.98)
    estilo.border_color = Color(0.62, 0.35, 0.25)
    estilo.set_border_width_all(3)
    estilo.set_corner_radius_all(14)
    estilo.set_content_margin_all(22)
    painel.add_theme_stylebox_override("panel", estilo)
    _raiz_ui.add_child(painel)
    var coluna := VBoxContainer.new()
    coluna.add_theme_constant_override("separation", 10)
    painel.add_child(coluna)
    var paginas := HBoxContainer.new()
    paginas.add_theme_constant_override("separation", 26)
    paginas.size_flags_vertical = \
        Control.SIZE_EXPAND_FILL
    coluna.add_child(paginas)
    _coluna_esq = VBoxContainer.new()
    _coluna_esq.custom_minimum_size = Vector2(360, 0)
    _coluna_esq.add_theme_constant_override(
        "separation", 8)
    paginas.add_child(_coluna_esq)
    var lombada := VSeparator.new()
    paginas.add_child(lombada)
    _coluna_dir = VBoxContainer.new()
    _coluna_dir.size_flags_horizontal = \
        Control.SIZE_EXPAND_FILL
    _coluna_dir.add_theme_constant_override(
        "separation", 8)
    paginas.add_child(_coluna_dir)
    var linha := HBoxContainer.new()
    linha.alignment = BoxContainer.ALIGNMENT_CENTER
    linha.add_theme_constant_override("separation", 16)
    coluna.add_child(linha)
    _btn_anterior = _botao("◀ anterior", linha)
    _btn_anterior.pressed.connect(
        func() -> void: folhear(-1))
    _rotulo_pagina = _rotulo("", 20, linha, true)
    _btn_proxima = _botao("próxima ▶", linha)
    _btn_proxima.pressed.connect(
        func() -> void: folhear(1))
    _btn_fechar = _botao("✕ fechar (F)", linha)
    _btn_fechar.pressed.connect(fechar)


func _botao(texto: String, pai: Control) -> Button:
    var botao := Button.new()
    botao.text = texto
    botao.custom_minimum_size = Vector2(150, 48)
    botao.add_theme_font_size_override("font_size", 20)
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.92, 0.45, 0.38)
    estilo.set_corner_radius_all(10)
    estilo.set_content_margin_all(10)
    botao.add_theme_stylebox_override("normal", estilo)
    botao.add_theme_color_override("font_color",
        Color(1, 1, 1))
    pai.add_child(botao)
    return botao


func _rotulo(texto: String, tamanho: int, pai: Control,
        centro := false,
        cor := Color(0.30, 0.18, 0.12)) -> Label:
    var rotulo := Label.new()
    rotulo.text = texto
    rotulo.add_theme_font_size_override(
        "font_size", tamanho)
    rotulo.add_theme_color_override("font_color", cor)
    # sem autowrap: em HBox ele colapsa a largura do
    # rotulo (visto na screenshot); quem precisa quebrar
    # pede largura minima + autowrap na mao
    if centro:
        rotulo.horizontal_alignment = \
            HORIZONTAL_ALIGNMENT_CENTER
    pai.add_child(rotulo)
    return rotulo


func _regiao_prato(indice: int) -> Rect2:
    return Rect2((indice % 8) * 64, (indice / 8) * 64,
        64, 64)


func _regiao_icone(nome: String) -> Rect2:
    var indice := ICONES.find(nome)
    if indice < 0:
        indice = ICONES.find("prato")
    return Rect2((indice % 16) * 32,
        384 + (indice / 16) * 32, 32, 32)


func _imagem(regiao: Rect2, tamanho: Vector2) -> TextureRect:
    var atlas := AtlasTexture.new()
    atlas.atlas = _atlas
    atlas.region = regiao
    var imagem := TextureRect.new()
    imagem.texture = atlas
    imagem.custom_minimum_size = tamanho
    imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    imagem.stretch_mode = \
        TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    imagem.texture_filter = \
        CanvasItem.TEXTURE_FILTER_NEAREST
    return imagem


func _limpar(coluna: VBoxContainer) -> void:
    for filho in coluna.get_children():
        coluna.remove_child(filho)
        filho.queue_free()


## Passos visuais 3-5 quadros (icone+seta, sem cena nova):
## pegar -> por no utensilio -> misturar (se cabe) ->
## destino/esperar -> servir.
func _passos(receita: Dictionary) -> Array:
    var utensilio: String = receita["utensilio"]
    var destino: String = receita["destino"]
    var passos: Array = [
        ["pegar", "pegar"],
        [utensilio, "pôr na %s" % NOME_UTENSILIO[utensilio]]]
    if receita["ingredientes"].size() >= 3:
        passos.append(["misturar", "misturar"])
    if destino == "nenhum":
        passos.append(["nenhum", "sem fogo"])
    else:
        # destino+espera num quadro so: 5 quadros no
        # maximo sem perder o servir/beber do fim
        passos.append([destino, "%s, esperar" \
            % NOME_DESTINO_LIVRO[destino]])
    passos.append(["servir", "beber" \
        if utensilio == "xicara" else "servir"])
    return passos.slice(0, 5)


func _mostrar_pagina() -> void:
    var receitas: Array = Rotina.RECEITAS
    _pagina = clampi(_pagina, 0, receitas.size() - 1)
    var receita: Dictionary = receitas[_pagina]
    _limpar(_coluna_esq)
    _limpar(_coluna_dir)
    # esquerda: desenho, nome, nota, marcador
    var moldura := CenterContainer.new()
    _coluna_esq.add_child(moldura)
    moldura.add_child(_imagem(_regiao_prato(_pagina),
        Vector2(205, 205)))
    var nome: String = receita["nome"]
    _rotulo(nome.substr(0, 1).to_upper() + nome.substr(1),
        30, _coluna_esq, true)
    var nota := _rotulo("%s · %s" % [receita["grupo"],
        receita.get("nota", "")], 18, _coluna_esq, true,
        Color(0.45, 0.32, 0.22))
    nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    nota.custom_minimum_size = Vector2(340, 0)
    if bool(receita.get("preferida", false)):
        _rotulo("♥ a preferida dele", 20, _coluna_esq,
            true, Color(0.85, 0.30, 0.45))
    if bool(receita.get("domingo", false)):
        _rotulo("☀ janta de domingo", 20, _coluna_esq,
            true, Color(0.85, 0.55, 0.15))
    # direita: ingredientes, utensilio, passos, gated
    _rotulo("Ingredientes", 24, _coluna_dir)
    var linhas: Array = []
    for id in receita["ingredientes"]:
        linhas.append([id, ""])
    for id in receita.get("extras", []):
        var sufixo := " (se tiver)"
        if id == "fermento":
            sufixo = " (sem ele, sola)"
        linhas.append([id, sufixo])
    for linha_dados in linhas:
        var linha := HBoxContainer.new()
        linha.add_theme_constant_override("separation", 10)
        _coluna_dir.add_child(linha)
        linha.add_child(_imagem(
            _regiao_icone(String(linha_dados[0])),
            Vector2(36, 36)))
        _rotulo("%s%s" % [
            Rotina.ROTULO_INGREDIENTE.get(
                linha_dados[0], linha_dados[0]),
            linha_dados[1]], 20, linha)
    var linha_utensilio := HBoxContainer.new()
    linha_utensilio.add_theme_constant_override(
        "separation", 10)
    _coluna_dir.add_child(linha_utensilio)
    linha_utensilio.add_child(_imagem(
        _regiao_icone(String(receita["utensilio"])),
        Vector2(36, 36)))
    _rotulo("%s · %s" % [
        NOME_UTENSILIO[receita["utensilio"]],
        NOME_DESTINO_LIVRO[receita["destino"]]], 20,
        linha_utensilio)
    _rotulo("Passo a passo", 24, _coluna_dir)
    var linha_passos := HBoxContainer.new()
    linha_passos.add_theme_constant_override(
        "separation", 6)
    _coluna_dir.add_child(linha_passos)
    var passos := _passos(receita)
    for i in passos.size():
        if i > 0:
            _rotulo("→", 24, linha_passos, true)
        var quadro := VBoxContainer.new()
        linha_passos.add_child(quadro)
        var centro := CenterContainer.new()
        quadro.add_child(centro)
        centro.add_child(_imagem(
            _regiao_icone(String(passos[i][0])),
            Vector2(52, 52)))
        _rotulo(String(passos[i][1]), 15, quadro, true)
    var gated := String(receita.get("gated", ""))
    if gated != "":
        var aviso := _rotulo(
            "✎ pra descobrir depois: %s. Por enquanto "
                + "ela mora só aqui no livro — a cozinha "
                + "ainda não faz essa." % gated,
            17, _coluna_dir, false,
            Color(0.55, 0.38, 0.20))
        aviso.autowrap_mode = \
            TextServer.AUTOWRAP_WORD_SMART
        aviso.custom_minimum_size = Vector2(430, 0)
    _rotulo_pagina.text = "página %d de %d" % [
        _pagina + 1, receitas.size()]
    _btn_anterior.disabled = _pagina <= 0
    _btn_proxima.disabled = _pagina >= receitas.size() - 1


# ---------- abrir / folhear / fechar ----------

func aberto() -> bool:
    return _aberto


func pagina() -> int:
    return _pagina


func abrir(pagina_inicial := -1) -> bool:
    if _aberto:
        return false
    if pagina_inicial >= 0:
        _pagina = pagina_inicial
    if _atlas == null:
        _atlas = load(ATLAS_CAMINHO)
    _aberto = true
    _raiz_ui.visible = true
    _mostrar_pagina()
    if PAUSA_AO_ABRIR:
        # padrao inventario/pausa/leitura: mundo e relogio
        # param (logica respeita get_tree().paused)
        get_tree().paused = true
        if _main._jogador:
            _main._jogador.congelado_modal = true
            _main._jogador.velocity = Vector3.ZERO
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _btn_proxima.grab_focus()
    return true


func fechar() -> bool:
    if not _aberto:
        return false
    _aberto = false
    _raiz_ui.visible = false
    _limpar(_coluna_esq)
    _limpar(_coluna_dir)
    _atlas = null  # solta a VRAM do atlas (padrao mercado)
    # sem residual: despausa so se nenhum modal do main
    # estiver aberto por baixo/por cima
    var modal_main: bool = _main.has_method(
        "_modal_aberto") and _main._modal_aberto()
    if PAUSA_AO_ABRIR and not modal_main:
        get_tree().paused = false
        if _main._jogador:
            _main._jogador.congelado_modal = false
    var touch: bool = _main._hud_nova \
        and _main._hud_nova.modo_touch()
    if not modal_main and not touch:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if _main.has_method("_atualizar_mira"):
        _main._atualizar_mira()
    return true


func folhear(delta: int) -> void:
    if not _aberto:
        return
    var nova := clampi(_pagina + delta, 0,
        Rotina.RECEITAS.size() - 1)
    if nova != _pagina:
        _pagina = nova
        _mostrar_pagina()
        Audio.efeito("selecionar_moveis", -6.0, true)


func _input(event: InputEvent) -> void:
    if _main == null or bool(_main.get("_modo_menu")):
        return
    if _aberto:
        if event is InputEventKey and event.pressed \
                and not event.echo:
            var tecla := (event as InputEventKey).keycode
            if tecla in [KEY_F, KEY_ESCAPE]:
                fechar()
                get_viewport().set_input_as_handled()
            elif tecla in [KEY_E, KEY_RIGHT, KEY_D]:
                folhear(1)
                get_viewport().set_input_as_handled()
            elif tecla in [KEY_LEFT, KEY_A]:
                folhear(-1)
                get_viewport().set_input_as_handled()
        elif event is InputEventJoypadButton \
                and event.pressed:
            # D-pad nao traduzido fora da roda (controles);
            # ✕/○ ja chegam como E/F pela traducao
            if event.button_index == JOY_BUTTON_DPAD_RIGHT:
                folhear(1)
                get_viewport().set_input_as_handled()
            elif event.button_index == JOY_BUTTON_DPAD_LEFT:
                folhear(-1)
                get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and event.pressed \
            and not event.echo \
            and (event as InputEventKey).keycode == KEY_E \
            and _perto_do_livro() and _mirando_livro() \
            and _maos_livres() \
            and not get_tree().paused:
        abrir()
        get_viewport().set_input_as_handled()
    elif event is InputEventScreenTouch and event.pressed \
            and _perto_do_livro() and _maos_livres() \
            and not get_tree().paused:
        # touch toca no livro: toque perto da projecao dele
        var camera: Camera3D = _main._camera
        if camera and not camera.is_position_behind(
                POS_LIVRO):
            var tela := camera.unproject_position(POS_LIVRO)
            if tela.distance_to(event.position) <= 110.0:
                abrir()
                get_viewport().set_input_as_handled()


func medidas() -> Dictionary:
    var tris := 0
    var draws := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            tris += 12
            draws += 1
        pilha.append_array(no.get_children())
    return {"tris_fisico": tris, "draws_fisico": draws,
        "atlas_px": 512, "paginas": Rotina.RECEITAS.size(),
        "aberto": _aberto}


# ---------- check isolado --teste-receitas-livro ----------

func _rodar_check() -> void:
    for i in 5:
        await get_tree().process_frame
    var r := testar()
    var ok := true
    for chave in r:
        ok = ok and bool(r[chave])
    print("TESTE_RECEITAS_LIVRO ", r, " ",
        "OK" if ok else "FALHOU")
    get_tree().quit(0 if ok else 1)


## Checks C3+C4 sem a suite completa: 42 receitas em
## receita_de (contexto utensilio/variante), mistura da
## casa intacta, bolo solado, forma armario->bancada->
## forno->servir, tigela sem fogo, despensa/mercado,
## livro abre/folheia/fecha sem residual. Restaura a
## rotina ao estado inicial no fim.
func testar() -> Dictionary:
    var checks := {}
    var rotina = _main._rotina
    var pedidos = _main._pedidos
    if _main._filho:
        _main._filho.definir_ativo(false)
    if _main._gato:
        _main._gato.definir_ativo(false)
    rotina.resetar_estado_inicial()
    # 42 receitas: cada uma le pelo conjunto + contexto
    var receitas: Array = Rotina.RECEITAS
    var lidas := 0
    var gated := 0
    for receita in receitas:
        var ctx := {"utensilio": receita["utensilio"]}
        if String(receita.get("variante", "")) != "":
            ctx["variante"] = receita["variante"]
        var conjunto: Array = receita["ingredientes"] \
            .duplicate()
        if "fermento" in receita.get("extras", []):
            conjunto.append("fermento")
        var lida: Dictionary = rotina.receita_de(
            conjunto, ctx)
        if String(lida.get("id", "")) == String(
                receita["id"]):
            lidas += 1
        if String(receita.get("gated", "")) != "":
            gated += 1
    checks["receitas_42"] = receitas.size() == 42 \
        and lidas == 42 and gated == 10
    # mistura da casa + bolo solado (falha suave)
    checks["mistura_e_solado"] = rotina.receita_de(
            ["ovo", "molho"]).is_empty() \
        and rotina.nome_prato_de(["ovo", "molho"]) \
            == "mistura da casa" \
        and String(rotina.receita_de(
            ["farinha_trigo", "ovo", "leite", "acucar"],
            {"utensilio": "forma"}).get("id", "")) \
            == "bolo_simples_solado" \
        and String(rotina.receita_de(
            ["farinha_trigo", "ovo", "leite", "acucar",
            "fermento"], {"utensilio": "forma"}).get(
            "id", "")) == "bolo_simples"
    # mercado + despensa: 4 novos no catalogo e na casa
    var catalogo_ok := pedidos != null
    if catalogo_ok:
        for id in ["farinha_trigo", "farinha_mandioca",
                "chocolate_po", "fermento"]:
            catalogo_ok = catalogo_ok \
                and pedidos.preco(id) > 0.0 \
                and pedidos.estoque_quantidade(id) >= 1 \
                and rotina.tem_item(id)
    checks["mercado_despensa"] = catalogo_ok
    # forma: armario baixo -> bancada -> bolo -> forno
    # (porta fechada) -> pronta -> servir -> suja -> pia
    var forma_ok: bool = rotina.tem_item("forma_guardada") \
        and rotina.local_item("forma_guardada") \
            == "armario_baixo"
    forma_ok = forma_ok and rotina.colocar_em(
        "forma_guardada", "bancada",
        Vector3(2.55, 0.97, -5.58))
    for ingrediente in ["farinha_trigo", "ovo", "leite",
            "pote_acucar", "fermento"]:
        forma_ok = forma_ok and rotina.pegar(ingrediente) \
            and rotina._colocar_no_recipiente(
                ingrediente, "forma_guardada")
        if rotina.carregando() != "":
            rotina.devolver()  # pote de acucar volta
    forma_ok = forma_ok and String(rotina.receita_de(
        rotina._conteudos_de("forma_guardada"),
        {"utensilio": "forma"}).get("id", "")) \
        == "bolo_simples"
    _main._cozinha.alternar(
        "fogao_forno:Pivo_Porta_Forno", true)
    forma_ok = forma_ok and rotina.colocar_em(
        "forma_guardada", "forno", rotina.GRADE_FORNO)
    _main._cozinha.alternar(
        "fogao_forno:Pivo_Porta_Forno", false)
    rotina.avancar_tempo(rotina.TEMPOS["forno"][0] + 1.0)
    forma_ok = forma_ok and rotina.estado_item(
        "forma_guardada") == "pronta"
    var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
    for prato_id in ["prato_mae", "prato_filho"]:
        rotina.item(prato_id)["estado"] = "limpo"
        rotina.colocar_em(prato_id, "mesa",
            mesa.global_transform * rotina.LUGARES[prato_id])
    forma_ok = forma_ok and rotina.pegar("forma_guardada") \
        and rotina._servir("prato_mae") \
        and String(rotina.item("prato_mae").get(
            "receita", "")) == "bolo_simples" \
        and rotina._servir("prato_filho") \
        and bool(rotina.item("forma_guardada")["suja"])
    if rotina.carregando() == "forma_guardada":
        rotina.colocar_em("forma_guardada", "pia",
            Vector3(1.75, 0.80, -5.55))
    checks["forma_fluxo"] = forma_ok
    # tigela sem fogo: salada de fruta monta e serve
    rotina.resetar_estado_inicial()
    var tigela_ok: bool = rotina.tem_item(
            "tigela_guardada") \
        and rotina.local_item("tigela_guardada") \
            == "armario_alto" \
        and rotina.colocar_em("tigela_guardada", "bancada",
            Vector3(2.55, 0.97, -5.58))
    for ingrediente in ["fruta", "iogurte"]:
        tigela_ok = tigela_ok \
            and rotina.pegar(ingrediente) \
            and rotina._colocar_no_recipiente(
                ingrediente, "tigela_guardada")
    tigela_ok = tigela_ok and rotina.estado_item(
            "tigela_guardada") == "pronta" \
        and String(rotina.receita_de(
            rotina._conteudos_de("tigela_guardada"),
            {"utensilio": "tigela"}).get("id", "")) \
            == "salada_fruta_iogurte"
    rotina.item("prato_mae")["estado"] = "limpo"
    rotina.colocar_em("prato_mae", "mesa",
        mesa.global_transform * rotina.LUGARES["prato_mae"])
    tigela_ok = tigela_ok and rotina.pegar(
            "tigela_guardada") \
        and rotina._servir("prato_mae") \
        and String(rotina.item("prato_mae").get(
            "receita", "")) == "salada_fruta_iogurte"
    checks["tigela_fluxo"] = tigela_ok
    rotina.resetar_estado_inicial()
    # livro: abre (pausa proposta), folheia 42, fecha limpo
    var pausado_antes := get_tree().paused
    var livro_ok: bool = abrir(0) and _aberto \
        and _raiz_ui.visible and _atlas != null \
        and get_tree().paused == PAUSA_AO_ABRIR
    folhear(1)
    livro_ok = livro_ok and _pagina == 1
    folhear(100)
    livro_ok = livro_ok and _pagina == 41
    folhear(-100)
    livro_ok = livro_ok and _pagina == 0
    livro_ok = livro_ok and fechar() and not _aberto \
        and not _raiz_ui.visible and _atlas == null \
        and get_tree().paused == pausado_antes
    checks["livro_abre_fecha"] = livro_ok
    return checks


# ---------- screenshots do agente B ----------

func _rodar_screenshots(dir: String) -> void:
    for i in 30:
        await get_tree().process_frame
    if _main._filho:
        _main._filho.definir_ativo(false)
    if _main._gato:
        _main._gato.definir_ativo(false)
    _main._montar_layout_video()
    _main._alternar_porta("quarto_2")
    _main._jogador.definir_visao(false, true)
    _main._jogador.ir_para(Vector3(8.85, 0.05, -0.82),
        POS_LIVRO + Vector3(0.0, 0.05, 0.0))
    for i in 20:
        await get_tree().process_frame
    _salvar_foto(dir + "/livro-fisico-escritorio.png")
    # paginas: omelete (preferida), bolo, chocolate quente
    for dados in [[3, "livro-pagina-omelete.png"],
            [27, "livro-pagina-bolo.png"],
            [31, "livro-pagina-chocolate-quente.png"]]:
        abrir(int(dados[0]))
        for i in 15:
            await get_tree().process_frame
        _salvar_foto(dir + "/" + String(dados[1]))
        fechar()
        for i in 5:
            await get_tree().process_frame
    # forma com bolo na bancada + despensa no canto
    var rotina = _main._rotina
    rotina.resetar_estado_inicial()
    rotina.preparar_foto("c3_forma_bolo")
    _main._jogador.ir_para(Vector3(2.55, 0.05, -4.55),
        Vector3(2.85, 0.85, -5.75))
    for i in 20:
        await get_tree().process_frame
    _salvar_foto(dir + "/forma-bolo-bancada.png")
    print("SHOT_LIVRO_RECEITAS ok dir=", dir)
    get_tree().quit(0)


func _salvar_foto(caminho: String) -> void:
    get_viewport().get_texture().get_image() \
        .save_png(caminho)
