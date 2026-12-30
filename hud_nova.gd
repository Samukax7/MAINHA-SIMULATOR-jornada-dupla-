extends CanvasLayer
## HUD nova (pedido do Lukas, referencia de vidro/gel):
## tela limpa - barra inferior de vidro com 4 botoes
## (Inventario/Celular/Status/Pausa) + relogio em pilula;
## paineis retrateis sobem da barra com tween:
## - Inventario estilo Sims: abrir PAUSA o jogo (main trata
##   via _modal_aberto); abas/filtros/slots da referencia,
##   filtros com dado real (TODOS/NO INVENTARIO/COLOCADAS).
## - Celular SO lista do que fazer (trabalho + casa/tarefas
##   com checkboxes); sem barras, sem save (save foi p/ pausa).
##   K32: botao de pagar a conta acima do saldo, so com
##   conta ativa (logica manda via conta_estado()).
## - Status: as 9 barras REAIS do jogo em painel retratil +
##   badge de barra critica no botao fechado (D3).
## - Ajuda de teclas fora da tela: overlay H / botao na pausa.
##   K7 (acabamento final): HUD le por icone/cor/gesto, sem
##   texto explicativo de teste. Barra so com icones (nome
##   vira tooltip), unico lembrete e o "H" translucido no
##   canto inferior direito; linha [dev] da ajuda so com
##   flag dev (espelha main._dev_habilitado). Roxo neon
##   (identidade do Lukas) entra como acento sutil: badge
##   critico, botao/aba/filtro ativos e o "H" -- o pastel
##   coral/manteiga do jogo continua mandando.
## - Touch de verdade: botoes >=72px, joystick virtual que
##   nasce onde o polegar pousa, arrastar a direita gira a
##   camera, botao de acao contextual. Teclado/mouse intactos.
## Atlas unico assets/hud/hud_atlas.png (VRAM Compressed);
## texto sempre Label, nada assado no PNG.

const ATLAS := "res://assets/hud/hud_atlas.png"
# regioes espelham assets/hud/hud_atlas.json (frente visual)
const REGIOES := {
    "aba_ativa": Rect2(764, 756, 128, 44),
    "aba_inativa": Rect2(668, 380, 128, 44),
    "barra_conforto": Rect2(660, 824, 160, 20),
    "barra_diversao": Rect2(168, 824, 160, 20),
    "barra_energia": Rect2(4, 824, 160, 20),
    "barra_fome": Rect2(808, 444, 160, 20),
    "barra_higiene": Rect2(496, 824, 160, 20),
    "barra_inferior": Rect2(4, 488, 392, 104),
    "barra_longa": Rect2(440, 756, 320, 48),
    "barra_social": Rect2(332, 824, 160, 20),
    "barra_trilho": Rect2(644, 444, 160, 20),
    "btn_circulo_normal": Rect2(768, 280, 96, 96),
    "btn_circulo_pressed": Rect2(400, 488, 96, 96),
    "btn_pilula_normal": Rect2(684, 216, 160, 56),
    "celular_moldura": Rect2(4, 4, 240, 480),
    "checkbox_marcado": Rect2(968, 280, 40, 40),
    "checkbox_vazio": Rect2(968, 324, 40, 40),
    "icone_banheiro": Rect2(612, 680, 72, 72),
    "icone_celular": Rect2(844, 596, 72, 72),
    "icone_config": Rect2(920, 596, 72, 72),
    "icone_cozinha": Rect2(536, 680, 72, 72),
    "icone_decor": Rect2(688, 680, 72, 72),
    "icone_fechar": Rect2(308, 680, 72, 72),
    "icone_ferramenta": Rect2(4, 680, 72, 72),
    "icone_inventario": Rect2(616, 596, 72, 72),
    "icone_pausa": Rect2(156, 680, 72, 72),
    "icone_quarto": Rect2(460, 680, 72, 72),
    "icone_sala": Rect2(384, 680, 72, 72),
    "icone_status": Rect2(80, 680, 72, 72),
    "inventario_base": Rect2(248, 4, 432, 272),
    "movel_cadeira": Rect2(916, 680, 64, 64),
    "movel_luminaria": Rect2(140, 756, 64, 64),
    "movel_mesa": Rect2(72, 756, 64, 64),
    "movel_planta": Rect2(208, 756, 64, 64),
    "movel_sofa": Rect2(4, 756, 64, 64),
    "painel_fosco": Rect2(472, 280, 192, 144),
    "painel_vidro": Rect2(276, 280, 192, 144),
    "pilula_azul": Rect2(248, 444, 128, 40),
    "pilula_laranja": Rect2(380, 444, 128, 40),
    "pilula_verde": Rect2(512, 444, 128, 40),
    "slot_preenchido": Rect2(448, 596, 80, 80),
    "slot_selecionado": Rect2(532, 596, 80, 80),
    "slot_vazio": Rect2(900, 488, 80, 80),
    "status_base": Rect2(684, 4, 320, 208),
}
const BARRAS := [
    ["Energia", "barra_energia", Color.WHITE],
    ["Fome", "barra_fome", Color.WHITE],
    ["Sede", "barra_diversao", Color.WHITE],
    ["Higiene", "barra_higiene", Color.WHITE],
    ["Banheiro", "barra_diversao", Color(0.75, 0.9, 1.15)],
    ["Beleza", "barra_social", Color.WHITE],
    ["Estresse", "barra_fome", Color(1.15, 0.55, 0.5)],
    ["Filho", "barra_conforto", Color.WHITE],
    ["Gato", "barra_social", Color(0.85, 0.7, 1.2)],
]
const CATEGORIAS := {
    "sala": ["sofa", "poltrona", "mesa_centro", "mesa_jantar",
        "cadeira_jantar_1", "cadeira_jantar_2",
        "cadeira_jantar_3", "cadeira_jantar_4", "banqueta_1",
        "banqueta_2", "banqueta_3", "rack_tv",
        "luminaria_chao", "estante", "planta_1"],
    "quarto": ["cama_casal", "mesa_cabeceira_1",
        "mesa_cabeceira_2", "cama_solteiro", "escrivaninha",
        "cadeira_escritorio", "planta_q2"],
    "cozinha": ["geladeira", "microondas"],
    "banheiro": [],
    "decor": ["planta_1", "planta_2", "planta_q2",
        "luminaria_chao", "estante"],
}
const COR_TEXTO := Color(0.16, 0.18, 0.28)
# K7: acento roxo neon (identidade do Lukas) so em foco/
# selecao/badge critico; nunca fundo nem texto corrido.
const COR_NEON := Color(0.72, 0.32, 1.0)
const TOM_ATIVO_NEON := Color(1.02, 0.84, 1.30)

var _main
var _atlas: Texture2D
var _barra: Control
var _relogio: Label
var _badge: Control
var _btn_inventario: TextureButton
var _btn_status: TextureButton
# K47: status rapido -- segurar CTRL/botao mostra e soltar
# esconde; fixo so com a lista do inventario aberta.
var _status_ctrl := false
var _status_segurando := false
var _status_fixo_inv := false
var _status_direto := false  # API legada (testes/fotos)
var _status_suprimido := false  # Esc/X com CTRL segurado
var _status_press_ms := 0
var _painel_inv: Control
var _painel_status: Control
var _painel_celular: Control
var _painel_ajuda: Control
var _texto_ajuda: Label
var _indicador_guia: Button  # N09: ajuda tocavel
var _slots := {}          # id -> {botao, rotulo, fundo, icone}
var _grade_slots: Control
var _aba_atual := "sala"
var _filtro_atual := "todos"
var _botoes_aba := {}
var _botoes_filtro := {}
var _barras_ui := {}      # nome -> {preench, valor, regiao}
var _celular_cabecalho: Label
var _celular_lista: VBoxContainer
var _celular_saldo: Label
var _celular_botao_conta: Button
var _conta_pagando := false
var _conta_estilo_atual := ""
var _tarefas_assinatura := ""
var _hora_texto := "05:30"
var _modo_touch := false
var _botao_acao: TextureButton
var _rotulo_acao_touch: Label
# Controles (2026-12-28): verbos nos 3 dispositivos,
# roda contextual, touch direto e prompt ciente do
# dispositivo moram em controles_sistema.gd; a HUD
# instancia e empresta joystick/camera/botao reserva.
const ControlesSistema := preload("res://controles_sistema.gd")
const ModoDev := preload("res://modo_dev.gd")  # N13/N14
var _controles
var _joy_base: TextureRect
var _joy_thumb: TextureRect
var _joy_indice := -1
var _joy_origem := Vector2.ZERO
var _cam_indice := -1
var _tween: Tween
var _dev := false  # K7: ver _dev_habilitado()
var _rotulos_temporarios := {}  # N09: id -> Label sob o icone


func setup(main) -> void:
    _main = main
    _dev = _dev_habilitado()
    layer = 4
    process_mode = Node.PROCESS_MODE_ALWAYS
    _atlas = load(ATLAS)
    _criar_barra_inferior()
    _criar_relogio()
    _criar_painel_inventario()
    _criar_painel_status()
    _criar_painel_celular()
    _criar_painel_ajuda()
    _criar_touch()
    _criar_indicador_guia()
    _controles = ControlesSistema.new()
    _controles.name = "ControlesSistema"
    # filho do main (CanvasLayer dentro de CanvasLayer
    # herdaria transform da HUD); sem hook novo no main.gd
    if main is Node:
        (main as Node).add_child(_controles)
    else:
        add_child(_controles)
    _controles.setup(main, self)
    # arbitragem de prompts roda DEPOIS dos modulos
    # (prioridade alta) p/ nenhum prompt vazar atras de
    # painel nem empilhar na mesma fileira no mesmo frame
    process_priority = 100
    get_viewport().size_changed.connect(_reposicionar)
    _reposicionar()


## N13/N14: [dev] so com modo dev explicito (--dev/teste);
## build debug sozinha nao libera bastidor.
func _dev_habilitado() -> bool:
    return ModoDev.explicito()


func dev_ativo() -> bool:
    return _dev


func _tex(nome: String) -> AtlasTexture:
    var t := AtlasTexture.new()
    t.atlas = _atlas
    t.region = REGIOES[nome]
    t.filter_clip = true
    return t


func _estilo(nome: String, margem: Vector4,
        alfa := 1.0) -> StyleBoxTexture:
    var s := StyleBoxTexture.new()
    s.texture = _tex(nome)
    # K7: vidro menos opaco/branco (ressalva antiga)
    s.modulate_color = Color(1.0, 0.99, 0.97, alfa)
    s.texture_margin_left = margem.x
    s.texture_margin_top = margem.y
    s.texture_margin_right = margem.z
    s.texture_margin_bottom = margem.w
    s.content_margin_left = 18
    s.content_margin_right = 18
    s.content_margin_top = 14
    s.content_margin_bottom = 14
    return s


func _rotulo(pai: Control, texto: String, fonte: int,
        cor := COR_TEXTO,
        alinhamento := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
    var r := Label.new()
    r.text = texto
    r.horizontal_alignment = alinhamento
    r.add_theme_font_size_override("font_size", fonte)
    r.add_theme_color_override("font_color", cor)
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pai.add_child(r)
    return r


## N09: icone com nome temporario embaixo (sem depender de
## hover -- toque nao tem hover). O nome some depois do
## primeiro uso daquele icone e nao volta (persistido).
func _botao_icone(pai: Control, icone: String, texto: String,
        tamanho: float, acao: Callable) -> TextureButton:
    var b := TextureButton.new()
    b.texture_normal = _tex(icone)
    b.custom_minimum_size = Vector2(tamanho, tamanho)
    b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    b.focus_mode = Control.FOCUS_NONE
    b.tooltip_text = texto
    var id := icone
    b.pressed.connect(func() -> void:
        _marcar_rotulo_usado(id)
        acao.call())
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 0)
    caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caixa.add_child(b)
    var nome_curto := texto.split(" (")[0]
    var rotulo := Label.new()
    rotulo.name = "RotuloTemporario_" + id
    rotulo.text = nome_curto
    rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rotulo.add_theme_font_size_override("font_size", 14)
    rotulo.add_theme_color_override("font_color", COR_TEXTO)
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.visible = not _rotulo_ja_usado(id)
    caixa.add_child(rotulo)
    _rotulos_temporarios[id] = rotulo
    pai.add_child(caixa)
    return b


func _rotulo_ja_usado(id: String) -> bool:
    var cfg := ConfigFile.new()
    cfg.load("user://hud.cfg")
    return bool(cfg.get_value("rotulos_usados", id, false))


func _marcar_rotulo_usado(id: String) -> void:
    if _rotulos_temporarios.has(id):
        (_rotulos_temporarios[id] as Label).visible = false
    var cfg := ConfigFile.new()
    cfg.load("user://hud.cfg")
    cfg.set_value("rotulos_usados", id, true)
    cfg.save("user://hud.cfg")


func _criar_barra_inferior() -> void:
    _barra = Control.new()
    _barra.name = "BarraInferior"
    _barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _barra.offset_left = -230
    _barra.offset_right = 230
    _barra.offset_top = -122
    _barra.offset_bottom = -6
    _barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_barra)
    var fundo := TextureRect.new()
    fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    fundo.texture = _tex("barra_inferior")
    fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
    fundo.stretch_mode = TextureRect.STRETCH_SCALE
    fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fundo.modulate = Color(1.0, 0.99, 0.97, 0.90)
    _barra.add_child(fundo)
    var linha := HBoxContainer.new()
    linha.set_anchors_preset(Control.PRESET_FULL_RECT)
    linha.alignment = BoxContainer.ALIGNMENT_CENTER
    linha.add_theme_constant_override("separation", 18)
    linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _barra.add_child(linha)
    # K7: icones ocupam o lugar dos rotulos (84px, alvo
    # touch maior); geometria da barra intacta p/ os
    # paineis retrateis continuarem subindo do mesmo lugar.
    _btn_inventario = _botao_icone(linha, "icone_inventario",
        "Inventário", 84, func() -> void:
            _main._alternar_inventario_hud())
    _botao_icone(linha, "icone_celular", "Celular", 84,
        func() -> void: _main._alternar_celular_hud())
    var btn_status := _botao_icone(linha, "icone_status",
        "Status (segure) · fixo só no inventário", 84,
        func() -> void: alternar_status())
    _btn_status = btn_status
    # K47 touch/mouse: segurar mostra, soltar esconde
    btn_status.button_down.connect(func() -> void:
        _status_press_ms = Time.get_ticks_msec()
        _status_segurando = true
        _atualizar_status_visivel())
    btn_status.button_up.connect(func() -> void:
        _status_segurando = false
        _status_suprimido = false
        _atualizar_status_visivel()
        if not _painel_inv.visible \
                and Time.get_ticks_msec() \
                    - _status_press_ms < 350 \
                and _main and _main.has_method("_avisar"):
            _main._avisar("Status rápido: segure CTRL ou "
                + "segure o botão · fixo só no inventário"))
    _botao_icone(linha, "icone_pausa", "Pausa", 84,
        func() -> void: _main._alternar_pausa())
    # badge de barra critica no botao fechado (D3)
    _badge = Control.new()
    _badge.size = Vector2(30, 30)
    _badge.position = Vector2(58, -4)
    _badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _badge.visible = false
    btn_status.add_child(_badge)
    var circulo := TextureRect.new()
    circulo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    circulo.texture = _tex("btn_circulo_normal")
    circulo.set_anchors_preset(Control.PRESET_FULL_RECT)
    circulo.stretch_mode = TextureRect.STRETCH_SCALE
    circulo.modulate = COR_NEON  # K7: badge critico neon
    circulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _badge.add_child(circulo)
    var excl := _rotulo(_badge, "!", 20, Color.WHITE,
        HORIZONTAL_ALIGNMENT_CENTER)
    excl.set_anchors_preset(Control.PRESET_FULL_RECT)


func _criar_relogio() -> void:
    var pilula := PanelContainer.new()
    pilula.name = "RelogioPilula"
    pilula.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    pilula.offset_left = -252
    pilula.offset_right = -12
    pilula.offset_top = 12
    pilula.offset_bottom = 64
    pilula.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pilula.add_theme_stylebox_override("panel",
        _estilo("barra_longa", Vector4(28, 10, 28, 10), 0.92))
    add_child(pilula)
    _relogio = _rotulo(pilula, "05:30", 22, COR_TEXTO,
        HORIZONTAL_ALIGNMENT_CENTER)


func _painel_base(nome: String, estilo: String,
        largura: float, altura: float) -> PanelContainer:
    var p := PanelContainer.new()
    p.name = nome
    p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    p.offset_left = -largura / 2.0
    p.offset_right = largura / 2.0
    p.offset_top = -altura - 128
    p.offset_bottom = -128
    p.visible = false
    p.add_theme_stylebox_override("panel",
        _estilo(estilo, Vector4(24, 24, 24, 24), 0.96))
    add_child(p)
    return p


func _cabecalho_painel(pai: Control, titulo: String,
        fechar: Callable) -> HBoxContainer:
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 10)
    pai.add_child(linha)
    var t := _rotulo(linha, titulo, 26)
    t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var b := TextureButton.new()
    b.texture_normal = _tex("icone_fechar")
    b.custom_minimum_size = Vector2(48, 48)
    b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(fechar)
    linha.add_child(b)
    return linha


func _criar_painel_inventario() -> void:
    _painel_inv = _painel_base("Inventario", "inventario_base",
        940, 452)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 8)
    _painel_inv.add_child(caixa)
    var cab := _cabecalho_painel(caixa, "INVENTÁRIO DE MÓVEIS",
        func() -> void: _main._fechar_inventario())
    var selo := _rotulo(cab, "⏸ PAUSADO", 20,
        Color(0.85, 0.45, 0.15))
    cab.move_child(selo, 1)
    var area_abas := Control.new()
    area_abas.custom_minimum_size = Vector2(842, 52)
    area_abas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caixa.add_child(area_abas)
    var camadas_aba := _camadas(area_abas)
    var lista_abas := [["sala", "Sala", "icone_sala"],
        ["quarto", "Quarto", "icone_quarto"],
        ["cozinha", "Cozinha", "icone_cozinha"],
        ["banheiro", "Banheiro", "icone_banheiro"],
        ["decor", "Decor", "icone_decor"]]
    for i in lista_abas.size():
        var aba: Array = lista_abas[i]
        var pos := Vector2(i * 166.0, 0)
        var fundo := TextureRect.new()
        fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        fundo.position = pos
        fundo.size = Vector2(160, 52)
        fundo.stretch_mode = TextureRect.STRETCH_SCALE
        fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        camadas_aba["fundos"].add_child(fundo)
        var icone := TextureRect.new()
        icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icone.texture = _tex(aba[2])
        icone.position = pos + Vector2(8, 6)
        icone.size = Vector2(40, 40)
        icone.stretch_mode = \
            TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
        camadas_aba["icones"].add_child(icone)
        var rotulo := _rotulo(camadas_aba["rotulos"], aba[1],
            18)
        rotulo.position = pos + Vector2(52, 13)
        var b := _botao_transparente(camadas_aba["botoes"],
            pos, Vector2(160, 52))
        var id_aba: String = aba[0]
        b.pressed.connect(func() -> void:
            _aba_atual = id_aba
            _atualizar_inventario_ui())
        _botoes_aba[id_aba] = {"fundo": fundo, "rotulo": rotulo,
            "icone": icone}
    # filtros com dado real (nada de Favoritos/Recentes falsos)
    var area_filtros := Control.new()
    area_filtros.custom_minimum_size = Vector2(842, 46)
    area_filtros.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caixa.add_child(area_filtros)
    var camadas_filtro := _camadas(area_filtros)
    var lista_filtros := [["todos", "TODOS", "pilula_azul"],
        ["inventario", "NO INVENTÁRIO", "pilula_laranja"],
        ["colocadas", "COLOCADAS", "pilula_verde"]]
    for i in lista_filtros.size():
        var filtro: Array = lista_filtros[i]
        var pos := Vector2(i * 214.0, 0)
        var fundo := TextureRect.new()
        fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        fundo.texture = _tex(filtro[2])
        fundo.position = pos
        fundo.size = Vector2(206, 46)
        fundo.stretch_mode = TextureRect.STRETCH_SCALE
        fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        camadas_filtro["fundos"].add_child(fundo)
        var rotulo := _rotulo(camadas_filtro["rotulos"],
            filtro[1], 17, Color.WHITE,
            HORIZONTAL_ALIGNMENT_CENTER)
        rotulo.position = pos + Vector2(0, 10)
        rotulo.size = Vector2(206, 26)
        var b := _botao_transparente(camadas_filtro["botoes"],
            pos, Vector2(206, 46))
        var id_filtro: String = filtro[0]
        b.pressed.connect(func() -> void:
            _filtro_atual = id_filtro
            _atualizar_inventario_ui())
        _botoes_filtro[id_filtro] = {"fundo": fundo,
            "rotulo": rotulo}
    var rolagem := ScrollContainer.new()
    rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
    rolagem.horizontal_scroll_mode = \
        ScrollContainer.SCROLL_MODE_DISABLED
    caixa.add_child(rolagem)
    _grade_slots = Control.new()
    _grade_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rolagem.add_child(_grade_slots)
    # camadas p/ batch de canvas (teto de draws do painel):
    # fundos, icones, rotulos, botoes transparentes
    var camadas := _camadas(_grade_slots)
    for id in _main._ordem_pecas:
        var id_peca: String = id
        var fundo := TextureRect.new()
        fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        fundo.stretch_mode = TextureRect.STRETCH_SCALE
        fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        camadas["fundos"].add_child(fundo)
        var icone := TextureRect.new()
        icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icone.texture = _tex(_icone_peca(id_peca))
        icone.size = Vector2(64, 64)
        icone.stretch_mode = \
            TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
        camadas["icones"].add_child(icone)
        var rotulo := _rotulo(camadas["rotulos"], "", 14,
            COR_TEXTO, HORIZONTAL_ALIGNMENT_CENTER)
        rotulo.size = Vector2(128, 44)
        rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        var slot := Button.new()
        slot.focus_mode = Control.FOCUS_NONE
        var vazio := StyleBoxEmpty.new()
        for estado in ["normal", "hover", "pressed", "disabled",
                "focus"]:
            slot.add_theme_stylebox_override(estado, vazio)
        slot.pressed.connect(func() -> void:
            _main._escolher_do_inventario(id_peca))
        camadas["botoes"].add_child(slot)
        _slots[id_peca] = {"botao": slot, "rotulo": rotulo,
            "fundo": fundo, "icone": icone}
    _atualizar_inventario_ui()


func _camadas(area: Control) -> Dictionary:
    var camadas := {}
    for nome_camada in ["fundos", "icones", "rotulos", "botoes"]:
        var camada := Control.new()
        camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
        area.add_child(camada)
        camadas[nome_camada] = camada
    return camadas


func _botao_transparente(pai: Control, pos: Vector2,
        tamanho: Vector2) -> Button:
    var b := Button.new()
    b.position = pos
    b.size = tamanho
    b.focus_mode = Control.FOCUS_NONE
    var vazio := StyleBoxEmpty.new()
    for estado in ["normal", "hover", "pressed", "disabled",
            "focus"]:
        b.add_theme_stylebox_override(estado, vazio)
    pai.add_child(b)
    return b


func _icone_peca(id: String) -> String:
    if id.begins_with("planta"):
        return "movel_planta"
    if id.begins_with("luminaria"):
        return "movel_luminaria"
    if id.begins_with("cadeira"):
        return "movel_cadeira"
    if id in ["sofa", "poltrona"] or id.begins_with("cama"):
        return "movel_sofa"
    return "movel_mesa"


func _atualizar_inventario_ui() -> void:
    for id_aba in _botoes_aba:
        var ui: Dictionary = _botoes_aba[id_aba]
        (ui["fundo"] as TextureRect).texture = _tex(
            "aba_ativa" if id_aba == _aba_atual
            else "aba_inativa")
        var tom := Color(1.03, 0.95, 1.14) \
            if id_aba == _aba_atual \
            else Color(0.82, 0.84, 0.9)
        (ui["fundo"] as Control).modulate = tom
        (ui["icone"] as Control).modulate = tom
        (ui["rotulo"] as Control).modulate = tom
    for id_filtro in _botoes_filtro:
        var ui: Dictionary = _botoes_filtro[id_filtro]
        var tom := Color(1.04, 0.96, 1.16) \
            if id_filtro == _filtro_atual \
            else Color(0.75, 0.78, 0.85, 0.85)
        (ui["fundo"] as Control).modulate = tom
        (ui["rotulo"] as Control).modulate = tom
    var na_aba: Array = CATEGORIAS.get(_aba_atual, [])
    var indice := 0
    for id in _main._ordem_pecas:
        var slot: Dictionary = _slots[id]
        var p: Dictionary = _main._pecas[id]
        var mostrar: bool = id in na_aba
        if _filtro_atual == "inventario" and p["colocada"]:
            mostrar = false
        if _filtro_atual == "colocadas" and not p["colocada"]:
            mostrar = false
        for chave in ["botao", "rotulo", "fundo", "icone"]:
            (slot[chave] as Control).visible = mostrar
        if not mostrar:
            continue
        var pos := Vector2((indice % 6) * 142.0,
            (indice / 6) * 128.0)
        (slot["fundo"] as Control).position = pos
        (slot["fundo"] as Control).size = Vector2(132, 118)
        (slot["icone"] as Control).position = \
            pos + Vector2(34, 6)
        (slot["rotulo"] as Control).position = \
            pos + Vector2(2, 72)
        (slot["botao"] as Control).position = pos
        (slot["botao"] as Control).size = Vector2(132, 118)
        indice += 1
    var linhas := int(ceil(float(maxi(indice, 1)) / 6.0))
    _grade_slots.custom_minimum_size = Vector2(842,
        linhas * 128.0)
    atualizar_slots()


## Nome/estado de cada slot (main chama ao mudar colocacao).
func atualizar_slots() -> void:
    for id in _slots:
        var slot: Dictionary = _slots[id]
        var p: Dictionary = _main._pecas[id]
        var botao: Button = slot["botao"]
        (slot["fundo"] as TextureRect).texture = _tex(
            "slot_vazio" if p["colocada"] else "slot_preenchido")
        botao.disabled = bool(p["colocada"])
        (slot["rotulo"] as Label).text = "%s%s\n%s" % [
            p["nome"], " (pesada)" if p["pesada"] else "",
            "colocada" if p["colocada"] else "x1"]


func _criar_painel_status() -> void:
    # camadas manuais p/ batch: rotulos (fonte) juntos,
    # trilhos+preenchimentos (atlas) juntos
    _painel_status = _painel_base("Status", "status_base",
        640, 384)
    # K7: status ancorado embaixo a esquerda, colado na
    # barra (antes flutuava no centro da tela). Largura
    # responsiva continua em _reposicionar().
    _painel_status.anchor_left = 0.0
    _painel_status.anchor_right = 0.0
    _painel_status.offset_left = 16
    _painel_status.offset_right = 656
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 6)
    _painel_status.add_child(caixa)
    _cabecalho_painel(caixa, "STATUS",
        func() -> void: definir_status_visivel(false))
    var area := Control.new()
    area.custom_minimum_size = Vector2(584, 290)
    area.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caixa.add_child(area)
    var camada_rotulos := Control.new()
    camada_rotulos.mouse_filter = Control.MOUSE_FILTER_IGNORE
    area.add_child(camada_rotulos)
    var camada_barras := Control.new()
    camada_barras.mouse_filter = Control.MOUSE_FILTER_IGNORE
    area.add_child(camada_barras)
    for i in BARRAS.size():
        var dados: Array = BARRAS[i]
        var nome: String = dados[0]
        var pos := Vector2((i % 2) * 300.0, (i / 2) * 58.0)
        var rotulo := _rotulo(camada_rotulos, nome, 18)
        rotulo.position = pos
        var valor := _rotulo(camada_rotulos, "--", 18, COR_TEXTO,
            HORIZONTAL_ALIGNMENT_RIGHT)
        valor.position = pos + Vector2(212, 0)
        valor.size = Vector2(60, 24)
        var trilho := TextureRect.new()
        trilho.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        trilho.texture = _tex("barra_trilho")
        trilho.position = pos + Vector2(0, 26)
        trilho.size = Vector2(272, 24)
        trilho.stretch_mode = TextureRect.STRETCH_SCALE
        trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
        camada_barras.add_child(trilho)
        var preench := TextureRect.new()
        preench.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        preench.position = pos + Vector2(0, 26)
        preench.stretch_mode = TextureRect.STRETCH_SCALE
        preench.mouse_filter = Control.MOUSE_FILTER_IGNORE
        preench.modulate = dados[2]
        camada_barras.add_child(preench)
        _barras_ui[nome] = {"preench": preench, "valor": valor,
            "regiao": dados[1]}


func _criar_painel_celular() -> void:
    _painel_celular = Control.new()
    _painel_celular.name = "Celular"
    _painel_celular.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _painel_celular.offset_left = -316
    _painel_celular.offset_right = -16
    _painel_celular.offset_top = -728
    _painel_celular.offset_bottom = -128
    _painel_celular.visible = false
    add_child(_painel_celular)
    # miolo da tela (celular_moldura 240x480, tela 14,46,212,376;
    # aqui escala 1.25) com fundo fosco por baixo da moldura
    var tela := PanelContainer.new()
    tela.position = Vector2(18, 58)
    tela.size = Vector2(264, 470)
    var estilo_tela := StyleBoxFlat.new()
    estilo_tela.bg_color = Color(1.0, 0.99, 0.97, 0.90)
    estilo_tela.set_corner_radius_all(14)
    estilo_tela.set_content_margin_all(14)
    tela.add_theme_stylebox_override("panel", estilo_tela)
    _painel_celular.add_child(tela)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 6)
    tela.add_child(caixa)
    _celular_cabecalho = _rotulo(caixa, "", 15,
        Color(0.4, 0.44, 0.58), HORIZONTAL_ALIGNMENT_CENTER)
    _celular_cabecalho.autowrap_mode = \
        TextServer.AUTOWRAP_WORD_SMART
    _rotulo(caixa, "TAREFAS", 26, COR_TEXTO,
        HORIZONTAL_ALIGNMENT_CENTER)
    var rolagem := ScrollContainer.new()
    rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
    rolagem.horizontal_scroll_mode = \
        ScrollContainer.SCROLL_MODE_DISABLED
    caixa.add_child(rolagem)
    _celular_lista = VBoxContainer.new()
    _celular_lista.add_theme_constant_override("separation", 8)
    _celular_lista.size_flags_horizontal = \
        Control.SIZE_EXPAND_FILL
    rolagem.add_child(_celular_lista)
    # K32: pagar conta pelo celular, acima do saldo; nasce
    # invisivel e so aparece com conta ativa (definir_dados
    # consulta a logica). Sem barra, alvo touch generoso.
    _celular_botao_conta = Button.new()
    _celular_botao_conta.name = "BotaoPagarConta"
    _celular_botao_conta.custom_minimum_size = Vector2(0, 52)
    _celular_botao_conta.focus_mode = Control.FOCUS_NONE
    _celular_botao_conta.autowrap_mode = \
        TextServer.AUTOWRAP_WORD_SMART
    _celular_botao_conta.add_theme_font_size_override(
        "font_size", 16)
    _celular_botao_conta.visible = false
    _celular_botao_conta.pressed.connect(
        _ao_apertar_pagar_conta)
    caixa.add_child(_celular_botao_conta)
    _aplicar_estilo_conta("normal")
    _celular_saldo = _rotulo(caixa, "", 15,
        Color(0.25, 0.55, 0.3))
    var moldura := TextureRect.new()
    moldura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    moldura.texture = _tex("celular_moldura")
    moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
    moldura.stretch_mode = TextureRect.STRETCH_SCALE
    moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _painel_celular.add_child(moldura)
    var fechar := TextureButton.new()
    fechar.texture_normal = _tex("icone_fechar")
    fechar.position = Vector2(244, 8)
    fechar.size = Vector2(48, 48)
    fechar.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    fechar.focus_mode = Control.FOCUS_NONE
    fechar.pressed.connect(func() -> void:
        _main._fechar_celular())
    _painel_celular.add_child(fechar)


func _criar_painel_ajuda() -> void:
    _painel_ajuda = PanelContainer.new()
    _painel_ajuda.name = "Ajuda"
    _painel_ajuda.set_anchors_preset(Control.PRESET_CENTER)
    _painel_ajuda.offset_left = -390
    _painel_ajuda.offset_right = 390
    _painel_ajuda.offset_top = -270
    _painel_ajuda.offset_bottom = 270
    _painel_ajuda.visible = false
    _painel_ajuda.add_theme_stylebox_override("panel",
        _estilo("painel_fosco", Vector4(24, 24, 24, 24), 0.96))
    add_child(_painel_ajuda)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 8)
    _painel_ajuda.add_child(caixa)
    _cabecalho_painel(caixa, "AJUDA — COMO JOGA",
        func() -> void: definir_ajuda_visivel(false))
    var texto := _rotulo(caixa, "", 19)
    _texto_ajuda = texto
    texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    # Controles (2026-12-28): superficie simplificada --
    # verbos, nao a lista de teclas. Pegar e soltar no
    # mesmo botao (E); F so recusa/cancela/fecha. Atalhos
    # antigos de quem ja jogava seguem valendo, fora daqui.
    texto.text = "Teclado: WASD anda · mouse olha · " \
        + "Shift corre · V visão · E ou clique confirma " \
        + "a ação que a mira mostra (abrir/pegar/cuidar/" \
        + "soltar, um botão só) · F volta (recusar/" \
        + "cancelar/fechar) · C celular · I inventário · " \
        + "segurar CTRL = status rápido · segurar o botão " \
        + "direito = roda de ações (perto do filho: " \
        + "chamar/dar/elogiar/repreender/dançar; longe: " \
        + "comer/luz/gesto/foto) · Esc pausa\n" \
        + "Controle: analógico esquerdo anda, direito olha · " \
        + "✕ confirma a ação da mira · ○ volta · △ celular · " \
        + "L1 inventário · segurar L2 = status · segurar " \
        + "R1 = roda de ações · R3 visão · L3 correr · " \
        + "↑ chamar o filho · Create foto · Options pausa\n" \
        + "Toque: tocar confirma o que a mira/prompt mostra (panela pega, " \
        + "filho perto é colo), segure pra folha de ações, " \
        + "arraste pra andar/olhar; longe só marca " \
        + "\"chegue perto\". Botão redondo é reserva com o " \
        + "verbo do prompt; Voltar recusa/fecha.\n" \
        + "Café: xícara limpa do armário alto na bancada → " \
        + "caixa de café nela → pote de açúcar idem → pegue " \
        + "a xícara → micro-ondas (fecha a porta) → pronto " \
        + "sozinho. Comer: prato dela servido na mesa, " \
        + "toque/E nele ou roda → Comer." \
        + ("\n[dev] 1 campainha · 2 telefone · 3/0 coração · " \
            + "4 exaustão · F8 +1h" if _dev else "")


func _criar_touch() -> void:
    _botao_acao = TextureButton.new()
    _botao_acao.name = "BotaoAcaoTouch"
    _botao_acao.texture_normal = _tex("btn_circulo_normal")
    _botao_acao.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _botao_acao.offset_left = -128
    _botao_acao.offset_right = -24
    _botao_acao.offset_top = -268
    _botao_acao.offset_bottom = -164
    _botao_acao.stretch_mode = \
        TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    _botao_acao.focus_mode = Control.FOCUS_NONE
    _botao_acao.visible = false
    _botao_acao.pressed.connect(func() -> void:
        _main._acao_touch())
    add_child(_botao_acao)
    var icone := TextureRect.new()
    icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icone.texture = _tex("icone_ferramenta")
    icone.position = Vector2(26, 8)
    icone.size = Vector2(52, 52)
    icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _botao_acao.add_child(icone)
    # Controles (2026-12-28): botao redondo vira reserva
    # opcional COM o verbo do prompt (tocar no mundo e a
    # regra); sem verbo, so o icone.
    _rotulo_acao_touch = Label.new()
    _rotulo_acao_touch.position = Vector2(-38, 62)
    _rotulo_acao_touch.size = Vector2(180, 40)
    _rotulo_acao_touch.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _rotulo_acao_touch.autowrap_mode = \
        TextServer.AUTOWRAP_WORD_SMART
    _rotulo_acao_touch.add_theme_font_size_override(
        "font_size", 16)
    _rotulo_acao_touch.add_theme_color_override(
        "font_color", Color(1, 1, 1))
    _rotulo_acao_touch.add_theme_color_override(
        "font_shadow_color", Color(0, 0, 0, 0.95))
    _rotulo_acao_touch.add_theme_constant_override(
        "shadow_offset_x", 2)
    _rotulo_acao_touch.add_theme_constant_override(
        "shadow_offset_y", 2)
    _rotulo_acao_touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _botao_acao.add_child(_rotulo_acao_touch)
    _joy_base = TextureRect.new()
    _joy_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _joy_base.texture = _tex("btn_circulo_normal")
    _joy_base.size = Vector2(132, 132)
    _joy_base.modulate = Color(1, 1, 1, 0.45)
    _joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _joy_base.visible = false
    add_child(_joy_base)
    _joy_thumb = TextureRect.new()
    _joy_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _joy_thumb.texture = _tex("btn_circulo_pressed")
    _joy_thumb.size = Vector2(60, 60)
    _joy_thumb.modulate = Color(1, 1, 1, 0.75)
    _joy_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _joy_thumb.visible = false
    add_child(_joy_thumb)


## N09: ajuda tocavel (antes era so um "H" pequeno sem
## toque). Botao no canto inferior direito abre o guia em
## qualquer dispositivo; o rotulo ensina a tecla quando ha.
func _criar_indicador_guia() -> void:
    _indicador_guia = Button.new()
    _indicador_guia.name = "BotaoAjudaGuia"
    _indicador_guia.text = "H · ajuda"
    _indicador_guia.set_anchors_preset(
        Control.PRESET_BOTTOM_RIGHT)
    _indicador_guia.offset_left = -118
    _indicador_guia.offset_right = -12
    _indicador_guia.offset_top = -48
    _indicador_guia.offset_bottom = -10
    _indicador_guia.focus_mode = Control.FOCUS_NONE
    _indicador_guia.add_theme_font_size_override(
        "font_size", 16)
    _indicador_guia.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14, 0.85))
    _indicador_guia.add_theme_color_override(
        "font_hover_color", Color(0.30, 0.14, 0.12))
    for estado in ["normal", "hover", "pressed"]:
        var estilo := StyleBoxFlat.new()
        estilo.bg_color = Color(1.0, 0.98, 0.95, 0.78) \
            if estado == "normal" \
            else Color(0.72, 0.90, 0.82, 0.95)
        estilo.border_color = Color(0.42, 0.23, 0.17)
        estilo.set_border_width_all(3)
        estilo.set_corner_radius_all(18)
        _indicador_guia.add_theme_stylebox_override(
            estado, estilo)
    _indicador_guia.pressed.connect(func() -> void:
        definir_ajuda_visivel(not ajuda_visivel()))
    add_child(_indicador_guia)


func indicador_guia() -> Button:
    return _indicador_guia


## Rotulo do botao de ajuda na lingua do dispositivo.
## Touch (texto "") tambem mostra: e justamente onde o
## toque precisa dele.
func atualizar_indicador_guia(texto: String) -> void:
    if _indicador_guia:
        _indicador_guia.text = "? ajuda" if texto == "" \
            else texto + " · ajuda"
        _indicador_guia.visible = true


## Verbo atual no botao redondo reserva (touch).
func definir_rotulo_acao_touch(texto: String) -> void:
    if _rotulo_acao_touch \
            and _rotulo_acao_touch.text != texto:
        _rotulo_acao_touch.text = texto


func texto_ajuda() -> String:
    return _texto_ajuda.text if _texto_ajuda else ""


## Todo frame, depois dos modulos: main decide qual prompt
## contextual fica (um secundario por vez, nada atras de
## painel). Barato: so le flags de visibilidade.
func _process(_delta: float) -> void:
    if _main and _main.has_method("_arbitrar_prompts"):
        _main._arbitrar_prompts()


func _reposicionar() -> void:
    # paineis cabem na largura da janela (mobile retrato incl.)
    var tamanho := get_viewport().get_visible_rect().size
    var largura := tamanho.x
    # retrato: stretch encolhe a HUD; barra/celular crescem
    # p/ alvo de toque >=72px fisicos
    var retrato := tamanho.y > tamanho.x
    _barra.pivot_offset = Vector2(230, 116)
    _barra.scale = Vector2(1.5, 1.5) if retrato else Vector2.ONE
    _painel_celular.pivot_offset = Vector2(300, 600)
    _painel_celular.scale = Vector2(1.35, 1.35) if retrato \
        else Vector2.ONE
    var w_inv := minf(940.0, largura - 20.0)
    _painel_inv.offset_left = -w_inv / 2.0
    _painel_inv.offset_right = w_inv / 2.0
    var w_status := minf(640.0, largura - 32.0)
    _painel_status.offset_left = 16
    _painel_status.offset_right = 16 + w_status


func _animar_subida(painel: Control) -> void:
    var destino_top := painel.offset_top
    var destino_bottom := painel.offset_bottom
    painel.offset_top = destino_top + 90.0
    painel.offset_bottom = destino_bottom + 90.0
    painel.modulate.a = 0.0
    if _tween:
        _tween.kill()
    _tween = create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.set_parallel(true)
    _tween.tween_property(painel, "offset_top", destino_top,
        0.28).set_trans(Tween.TRANS_CUBIC) \
        .set_ease(Tween.EASE_OUT)
    _tween.tween_property(painel, "offset_bottom",
        destino_bottom, 0.28).set_trans(Tween.TRANS_CUBIC) \
        .set_ease(Tween.EASE_OUT)
    _tween.tween_property(painel, "modulate:a", 1.0, 0.22)


# ---------- API p/ main/logica/fase_a ----------

func definir_visivel(visivel: bool) -> void:
    visible = visivel


func painel_inventario() -> Control:
    return _painel_inv


func mostrar_inventario() -> void:
    definir_status_visivel(false)
    _atualizar_inventario_ui()
    _painel_inv.visible = true
    _animar_subida(_painel_inv)
    _btn_inventario.modulate = TOM_ATIVO_NEON


func esconder_inventario() -> void:
    _painel_inv.visible = false
    _btn_inventario.modulate = Color.WHITE
    # K47: status fixo so vive com a lista aberta; fechar
    # a lista desfaz o fixo (CTRL segurado ainda mostra)
    _status_fixo_inv = false
    _atualizar_status_visivel()


func definir_modo_inventario_ativo(ativo: bool) -> void:
    _btn_inventario.modulate = TOM_ATIVO_NEON \
        if ativo else Color.WHITE


## K47: clicar no status com a lista do inventario aberta
## fixa/desfixa na tela (so ai); fora da lista nao fixa --
## segurar CTRL/botao e o status rapido, soltar esconde.
func alternar_status() -> void:
    if _painel_inv.visible:
        _status_fixo_inv = not _status_fixo_inv
        _status_suprimido = false
        _atualizar_status_visivel()


## CTRL segurado (main faz o poll e chama aqui).
func definir_status_ctrl(segurando: bool) -> void:
    _status_ctrl = segurando
    if not segurando:
        _status_suprimido = false
    _atualizar_status_visivel()


func _atualizar_status_visivel() -> void:
    var visivel: bool = _status_direto or _status_fixo_inv \
        or ((_status_ctrl or _status_segurando)
            and not _status_suprimido)
    if visivel and not _painel_status.visible:
        _badge.visible = false
        _painel_status.visible = true
        _animar_subida(_painel_status)
    elif not visivel:
        _painel_status.visible = false


## API legada (testes, fotos, Esc/X): mostrar direto ou
## fechar tudo que nao depende de segurar. Fechar com CTRL
## segurado suprime ate soltar (Esc nao briga com o poll).
func definir_status_visivel(visivel: bool) -> void:
    if visivel:
        _status_direto = true
        _status_suprimido = false
    else:
        _status_direto = false
        _status_fixo_inv = false
        if _status_ctrl or _status_segurando:
            _status_suprimido = true
    _atualizar_status_visivel()


func status_visivel() -> bool:
    return _painel_status.visible


func definir_celular_visivel(visivel: bool) -> void:
    _painel_celular.visible = visivel
    if visivel:
        _atualizar_botao_conta()
        _animar_subida(_painel_celular)


func celular_visivel() -> bool:
    return _painel_celular.visible


func definir_ajuda_visivel(visivel: bool) -> void:
    _painel_ajuda.visible = visivel


func ajuda_visivel() -> bool:
    return _painel_ajuda.visible


func fechar_retrateis() -> void:
    definir_status_visivel(false)
    if celular_visivel():
        _main._fechar_celular()


func relogio_texto() -> String:
    return _hora_texto


func barras_status() -> int:
    return _barras_ui.size()


func badge_critica_visivel() -> bool:
    return _badge.visible


func tarefas_texto() -> String:
    var partes: Array = []
    for filho in _celular_lista.get_children():
        var pilha: Array = [filho]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            pilha.append_array(no.get_children())
            if no is Label:
                partes.append((no as Label).text)
    return "\n".join(partes)


## Celular nao pode ter barra nenhuma (pedido do Lukas).
func celular_tem_barras() -> bool:
    var pilha: Array = [_painel_celular]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if no.name.begins_with("Barra"):
            return true
    return false


## K32: estado do botao de pagar conta (check do supervisor).
func conta_botao_estado() -> Dictionary:
    if _celular_botao_conta == null:
        return {"visivel": false, "texto": "",
            "desativado": true}
    return {"visivel": _celular_botao_conta.visible,
        "texto": _celular_botao_conta.text,
        "desativado": _celular_botao_conta.disabled}


## Dados vivos (logica_dia): pilula, tarefas, barras, badge.
func definir_dados(hora: String, subtitulo: String,
        valores: Dictionary, objetivos: Array,
        saldo: String) -> void:
    _hora_texto = hora
    var saldo_curto := saldo.replace("Saldo: ", "R$ ") \
        .split(" · ")[0]
    _relogio.text = "%s · %s" % [hora, saldo_curto]
    _celular_cabecalho.text = subtitulo
    _celular_saldo.text = saldo
    # antes do retorno por assinatura: a conta pode mudar
    # sem a lista de tarefas mudar
    _atualizar_botao_conta()
    var critica := false
    for nome in valores:
        if not _barras_ui.has(nome):
            continue
        var v := clampf(float(valores[nome]), 0.0, 100.0)
        var ui: Dictionary = _barras_ui[nome]
        var regiao: Rect2 = REGIOES[ui["regiao"]]
        var tex := AtlasTexture.new()
        tex.atlas = _atlas
        tex.region = Rect2(regiao.position,
            Vector2(regiao.size.x * v / 100.0, regiao.size.y))
        tex.filter_clip = true
        var preench: TextureRect = ui["preench"]
        preench.texture = tex
        preench.size = Vector2(272.0 * v / 100.0, 24.0)
        (ui["valor"] as Label).text = str(int(round(v)))
        if nome == "Estresse":
            critica = critica or v > 75.0
        else:
            critica = critica or v < 25.0
    _badge.visible = critica and not _painel_status.visible
    var assinatura := "|".join(objetivos.map(
        func(o): return String(o)))
    if assinatura == _tarefas_assinatura:
        return
    _tarefas_assinatura = assinatura
    for filho in _celular_lista.get_children():
        filho.queue_free()
    # N07: Agora (uma prioridade com prazo) / Hoje
    # (expectativas do dia) / Casa (compras, lixo, livro,
    # avisos). A logica etiqueta [agora]/[hoje]/[casa];
    # tag antiga [trabalho] cai em Hoje e o resto em Casa,
    # entao nenhum aviso de casa passa na frente de prazo.
    var secoes := {"agora": [], "hoje": [], "casa": []}
    for o in objetivos:
        var texto := String(o)
        var secao := "casa"
        for tag in ["agora", "hoje", "casa"]:
            if texto.begins_with("[" + tag + "]"):
                secao = tag
                texto = texto.trim_prefix(
                    "[" + tag + "] ").strip_edges()
                break
        if secao == "casa" and texto.begins_with("["):
            var fim := texto.find("]")
            var tag_antiga := texto.substr(1, fim - 1) \
                if fim >= 0 else ""
            if tag_antiga == "trabalho":
                secao = "hoje"
            texto = texto.substr(fim + 1).strip_edges() \
                if fim >= 0 else texto
        secoes[secao].append(texto)
    if secoes["agora"].is_empty() \
            and secoes["hoje"].is_empty() \
            and secoes["casa"].is_empty():
        _rotulo(_celular_lista, "Nada pendente agora ✓", 17,
            Color(0.4, 0.5, 0.42))
        return
    for par in [["agora", "Agora"], ["hoje", "Hoje"],
            ["casa", "Casa"]]:
        var itens: Array = secoes[par[0]]
        if itens.is_empty():
            continue
        _rotulo(_celular_lista, par[1], 19)
        for texto in itens:
            _linha_tarefa(texto)


func _linha_tarefa(texto: String) -> void:
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 8)
    linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _celular_lista.add_child(linha)
    var caixa := TextureRect.new()
    caixa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    caixa.texture = _tex("checkbox_marcado"
        if "✓" in texto else "checkbox_vazio")
    caixa.custom_minimum_size = Vector2(34, 34)
    caixa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
    linha.add_child(caixa)
    var rotulo := _rotulo(linha, texto, 16)
    rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ---------- conta no celular (K32) ----------

## Logica pode ainda nao ter os metodos da conta (agente A
## em paralelo): tudo defensivo, sem logica = sem botao.
func _logica_defensiva():
    if _main == null or not ("_logica" in _main):
        return null
    return _main._logica


func _atualizar_botao_conta() -> void:
    if _celular_botao_conta == null:
        return
    # refresh chegou: libera a trava do clique anterior
    _conta_pagando = false
    var logica = _logica_defensiva()
    if logica == null \
            or not logica.has_method("conta_estado"):
        _celular_botao_conta.visible = false
        return
    var estado = logica.conta_estado()
    if not (estado is Dictionary) \
            or not bool(estado.get("ativa", false)):
        _celular_botao_conta.visible = false
        return
    var total := int(estado.get("total", 0))
    var atrasada := bool(estado.get("atrasada", false))
    var pode_pagar := bool(estado.get("pode_pagar", false))
    _celular_botao_conta.visible = true
    if pode_pagar and atrasada:
        _celular_botao_conta.text = \
            "Conta atrasada · pagar R$ %d" % total
        _celular_botao_conta.disabled = false
        _aplicar_estilo_conta("atrasada")
    elif pode_pagar:
        _celular_botao_conta.text = \
            "Pagar conta · R$ %d" % total
        _celular_botao_conta.disabled = false
        _aplicar_estilo_conta("normal")
    else:
        _celular_botao_conta.text = \
            "Saldo insuficiente · R$ %d" % total
        _celular_botao_conta.disabled = true
        _aplicar_estilo_conta("atrasada_insuficiente"
            if atrasada else "insuficiente")


func _ao_apertar_pagar_conta() -> void:
    if _conta_pagando or _celular_botao_conta == null \
            or not _celular_botao_conta.visible \
            or _celular_botao_conta.disabled:
        return
    var logica = _logica_defensiva()
    if logica == null \
            or not logica.has_method("pagar_conta_celular"):
        return
    # trava ate o refresh (definir_dados) p/ nao pagar 2x
    _conta_pagando = true
    _celular_botao_conta.disabled = true
    _celular_botao_conta.text = "Pagando…"
    logica.pagar_conta_celular()
    if logica.has_method("atualizar_celular_agora"):
        logica.atualizar_celular_agora()


func _estilo_conta(cor: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = cor
    s.set_corner_radius_all(14)
    s.set_content_margin_all(10)
    return s


## Cores do proprio arquivo: verde do saldo, laranja do
## selo PAUSADO p/ atraso, cinza do cabecalho p/ desativado.
## So recria styleboxes quando a variante muda.
func _aplicar_estilo_conta(variante: String) -> void:
    if _celular_botao_conta == null \
            or variante == _conta_estilo_atual:
        return
    _conta_estilo_atual = variante
    var base := Color(0.30, 0.62, 0.36)
    var desativado := Color(0.78, 0.80, 0.86)
    var texto_desativado := Color(0.40, 0.44, 0.58)
    if variante == "atrasada":
        base = Color(0.88, 0.48, 0.18)
    elif variante == "atrasada_insuficiente":
        base = Color(0.88, 0.48, 0.18)
        desativado = Color(0.93, 0.74, 0.56)
        texto_desativado = Color(0.45, 0.28, 0.12)
    _celular_botao_conta.add_theme_stylebox_override(
        "normal", _estilo_conta(base))
    _celular_botao_conta.add_theme_stylebox_override(
        "hover", _estilo_conta(base.lightened(0.08)))
    _celular_botao_conta.add_theme_stylebox_override(
        "pressed", _estilo_conta(base.darkened(0.12)))
    _celular_botao_conta.add_theme_stylebox_override(
        "disabled", _estilo_conta(desativado))
    _celular_botao_conta.add_theme_stylebox_override(
        "focus", StyleBoxEmpty.new())
    for nome_cor in ["font_color", "font_hover_color",
            "font_pressed_color"]:
        _celular_botao_conta.add_theme_color_override(
            nome_cor, Color.WHITE)
    _celular_botao_conta.add_theme_color_override(
        "font_disabled_color", texto_desativado)


# ---------- touch ----------

func modo_touch() -> bool:
    return _modo_touch


func definir_modo_touch(ativo: bool) -> void:
    _modo_touch = ativo
    _botao_acao.visible = ativo
    if _main and _main._jogador:
        _main._jogador.modo_touch = ativo
    if ativo:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Controles (2026-12-28): gesto decide, nao a metade da
## tela. controles_sistema arbitra toque curto/longo/
## arrasto e chama estas pecas (joystick/camera de sempre).
func joystick_ativo() -> bool:
    return _joy_indice != -1


func iniciar_joystick(indice: int, pos: Vector2) -> void:
    _joy_indice = indice
    _joy_origem = pos
    _joy_base.position = pos - _joy_base.size / 2.0
    _joy_thumb.position = pos - _joy_thumb.size / 2.0
    _joy_base.visible = true
    _joy_thumb.visible = true


func mover_joystick(pos: Vector2) -> void:
    if _joy_indice == -1 or not _main._jogador:
        return
    var vetor := (pos - _joy_origem) / 55.0
    if vetor.length() > 1.0:
        vetor = vetor.normalized()
    # K47: no inventario o joystick voa a camera livre;
    # fora dele anda a mae (borda = correr, player decide)
    if _main.has_method("camera_livre_ativa") \
            and _main.camera_livre_ativa():
        _main.definir_entrada_livre_touch(vetor)
    else:
        _main._jogador.definir_entrada_touch(vetor)
    _joy_thumb.position = _joy_origem \
        + vetor * 42.0 - _joy_thumb.size / 2.0


func fim_joystick(indice: int) -> void:
    if indice != _joy_indice:
        return
    _joy_indice = -1
    _joy_base.visible = false
    _joy_thumb.visible = false
    if _main._jogador:
        _main._jogador.definir_entrada_touch(Vector2.ZERO)
    if _main.has_method("definir_entrada_livre_touch"):
        _main.definir_entrada_livre_touch(Vector2.ZERO)


func arrastar_camera(relativo: Vector2) -> void:
    if not _main._jogador:
        return
    if _main.has_method("camera_livre_ativa") \
            and _main.camera_livre_ativa():
        _main.olhar_livre_touch(relativo)
    else:
        _main._jogador.olhar_touch(relativo)


func _input(event: InputEvent) -> void:
    if not visible:
        return
    if event is InputEventScreenTouch \
            or event is InputEventScreenDrag:
        if _controles:
            _controles.tratar_touch(event)
            return
        # sem sistema de controles: comportamento antigo
        if event is InputEventScreenTouch:
            var toque := event as InputEventScreenTouch
            if not _modo_touch:
                definir_modo_touch(true)
            var tamanho := get_viewport() \
                .get_visible_rect().size
            var zona_jogo := toque.position.y \
                < tamanho.y - 140.0
            var painel_aberto: bool = _painel_inv.visible \
                or _painel_status.visible \
                or _painel_celular.visible \
                or (_main._pausa and _main._pausa.visible)
            if toque.pressed and zona_jogo \
                    and not painel_aberto \
                    and not get_tree().paused:
                if toque.position.x < tamanho.x * 0.45 \
                        and _joy_indice == -1:
                    iniciar_joystick(toque.index,
                        toque.position)
                elif toque.position.x >= tamanho.x * 0.45 \
                        and _cam_indice == -1:
                    _cam_indice = toque.index
            else:
                fim_joystick(toque.index)
                if toque.index == _cam_indice:
                    _cam_indice = -1
        elif event is InputEventScreenDrag:
            var arrasto := event as InputEventScreenDrag
            if arrasto.index == _joy_indice:
                mover_joystick(arrasto.position)
            elif arrasto.index == _cam_indice:
                arrastar_camera(arrasto.relative)
