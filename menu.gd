extends Control
## Tela de titulo do MAINHA SIMULATOR -- menu 2D leve
## (2026-12-27, pedido do Lukas: o menu 3D travava no
## notebook fraco). Fundo = imagens estaticas dos ambientes
## (assets/menu/fundo_*.jpg, fotos do proprio jogo) com
## crossfade e zoom lento; titulo = logo do Lukas
## (2026-12-28: referencia dele com o fundo creme removido,
## assets/menu/titulo.png 862x533, aspecto 1,62 -- mais alto
## que o letreiro desenhado por codigo que substituiu, por
## isso a caixa do _montar_titulo mudou), flutuando de leve.
## NADA do apartamento carrega antes do PLAY: a cena do jogo
## so e pedida (ResourceLoader em thread) quando o jogador
## aperta PLAY/CONTINUAR, com tela de carregamento simples
## (Esc cancela e volta; o carregamento continua morno e o
## proximo PLAY entra na hora). Antes, o menu instanciava o
## jogo inteiro ao fundo (segunda renderizacao da casa) e
## ainda pre-carregava a cena em thread -- era o peso da
## abertura e do menu travando.

const CENA_JOGO := "res://main.tscn"
# Fase F (Lista 2): qualidade no menu (F4) + overlay/medicao (F1)
const QualidadeVisual := preload("res://qualidade_visual.gd")
const OverlayPerformance := preload("res://overlay_performance.gd")
# Fase H (Lista 2): interruptor de efeitos no menu (H5)
const BelezaVisual := preload("res://beleza_visual.gd")
# Opcoes (2026-12-28): controle preferido + musica/efeitos;
# a tela de comandos le a mesma preferencia de dispositivo
const TelaComandosScript := preload("res://tela_comandos.gd")
# Carimbo de build (2026-12-28): save de build anterior nao
# vira CONTINUAR e e apagado aqui; logica unica no save
const SaveCampanhaScript := preload("res://save_campanha.gd")
# N21: intensidade da lente/glitch nas Opcoes (persistente)
const PrefsAcessibilidade := preload(
    "res://preferencias_acessibilidade.gd")
## Fundos estaticos na ordem do passeio (exterior -> sala ->
## cozinha -> noite). So o primeiro carrega na abertura; os
## outros entram um a um, sob demanda, no crossfade.
const FUNDOS := [
    "res://assets/menu/fundo_exterior.jpg",
    "res://assets/menu/fundo_sala.jpg",
    "res://assets/menu/fundo_cozinha.jpg",
    "res://assets/menu/fundo_noite.jpg",
]
const TEMPO_FUNDO := 5.0

## N02 (2026-12-29, decisao do Lukas): aviso de conteudo
## direto antes do menu, uma vez por abertura do jogo --
## tela preta, simbolo amarelo desenhado por codigo (sem
## asset/textura nova), ATENCAO em vermelho grande e texto
## branco curto, sem revelar o terror nem inventar
## classificacao etaria. Flags de teste/screenshot/validar
## nao ficam presas nele; --screenshot=aviso e a prova
## visual. Static: voltar ao menu na mesma abertura nao
## repete o aviso.
static var _aviso_visto_na_abertura := false


## Triangulo amarelo com "!" preto, desenhado por codigo:
## nao depende de glifo da fonte nem de textura nova.
class SimboloAtencao:
    extends Control

    func _init() -> void:
        custom_minimum_size = Vector2(150, 132)
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var topo := Vector2(size.x * 0.5, 4.0)
        var esq := Vector2(4.0, size.y - 4.0)
        var dir := Vector2(size.x - 4.0, size.y - 4.0)
        draw_colored_polygon(PackedVector2Array(
            [topo, esq, dir]), Color(1.0, 0.85, 0.10))
        draw_polyline(PackedVector2Array(
            [topo, esq, dir, topo]), Color(0.05, 0.05, 0.05),
            6.0, true)
        var fonte := get_theme_default_font()
        var texto := "!"
        var tamanho_fonte := 84
        var largura := fonte.get_string_size(texto,
            HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
        draw_string(fonte,
            Vector2((size.x - largura) * 0.5, size.y - 22.0),
            texto, HORIZONTAL_ALIGNMENT_LEFT, -1,
            tamanho_fonte, Color(0.05, 0.05, 0.05))

var _fundo_a: TextureRect
var _fundo_b: TextureRect
var _fundo_atual := 0
var _fundo_na_frente_b := false
var _tempo_fundo := 0.0
var _titulo: TextureRect
var _titulo_y := 0.0
var _fade: ColorRect
var _carregando: VBoxContainer
var _barra: ProgressBar
var _botoes: VBoxContainer
var _t := 0.0
var _saindo := false       # JOGAR apertado, carregando o jogo
var _jogo_pedido := false  # thread do ResourceLoader pedida
var _teste := false
var _botao_jogar: Button
var _botao_opcoes: Button
var _aviso: Control  # N02: tela preta de aviso (ou null)
var _aviso_confirmar: Button
var _painel_opcoes: Control  # veu + painel (Opcoes)
var _resumo_controle: Label
var _botoes_dispositivo := {}  # "auto"/"controle"/... -> Button
var _check_musica: CheckButton
var _slider_musica: HSlider
var _slider_efeitos: HSlider
var _pct_musica: Label
var _pct_efeitos: Label
var _sincronizando_opcoes := false  # abrir nao re-dispara salvar
var _botoes_lente := {}  # 1.0/0.5/0.0 -> Button (N21)
var _botao_como_jogar: Button
# caminhos do save (teste usa arquivos teste_, nao suja o real)
var _caminho_manual := "user://save-campanha.json"
var _caminho_auto := "user://save-campanha-auto.json"
var _caminho_bandeira := "user://continuar_campanha.flag"

func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    _teste = args.has("--teste-menu")
    # a suite e os screenshots do jogo rodam na cena do jogo
    # direto; so o screenshot/medicao do menu fica aqui
    for a in args:
        if a in ["--validar", "--teste-interacao",
                "--teste-ajuste2", "--teste-ajuste3",
                "--teste-ajuste4", "--teste-ajuste5",
                "--teste-fase-c", "--teste-correcoes",
                "--teste-fase-d", "--teste-fase-e",
                "--teste-fase-j", "--teste-k46", "--teste-k45",
                "--teste-receitas-livro",
                "--teste-k47", "--teste-distancia-braco",
                "--teste-lista7", "--teste-acao-unica",
                "--teste-terror-a", "--teste-manha-guiada",
                "--medir=sala", "--medir=cozinha",
                "--medir=exterior", "--medir=mercado",
                "--medir=espelho", "--medir=espelho_sem"] \
                or a.begins_with("--backdrop-foto-dir=") \
                or a.begins_with("--hud-foto-dir=") \
                or (a.begins_with("--screenshot")
                and a not in ["--screenshot=aviso",
                "--screenshot=menu",
                "--screenshot=carregando",
                "--screenshot=menu_sala",
                "--screenshot=opcoes",
                "--screenshot=comandos",
                "--screenshot=comandos_controle",
                "--screenshot=comandos_touch"]):
            get_tree().change_scene_to_file.call_deferred(CENA_JOGO)
            return
    for a in args:
        if a.begins_with("--teste"):
            _caminho_manual = \
                "user://teste_save_campanha.json"
            _caminho_auto = \
                "user://teste_save_campanha_auto.json"
            _caminho_bandeira = \
                "user://teste_continuar_campanha.flag"
            # menu de teste deterministico: sem save/bandeira
            # de teste herdados (o real nao e tocado)
            for caminho_teste in [_caminho_manual,
                    _caminho_auto, _caminho_bandeira]:
                if FileAccess.file_exists(caminho_teste):
                    DirAccess.remove_absolute(
                        ProjectSettings.globalize_path(
                            caminho_teste))
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    # voltar do jogo: ambiente/coracao do jogo nao vazam pro
    # menu, e a musica do menu (re)comeca mesmo se o crossfade
    # anterior foi interrompido no meio (bug 2026-12-27)
    Audio.ao_voltar_menu()
    _montar_fundo()
    _montar_titulo()
    _montar_botoes()
    _montar_opcoes()
    _montar_carregando()
    # N02: aviso antes do menu, uma vez por abertura.
    # Teste/screenshot/validar/medir nunca ficam presos
    # nele -- so a prova visual --screenshot=aviso o mostra
    var mostrar_aviso := not _aviso_visto_na_abertura
    for a in args:
        if a == "--screenshot=aviso":
            mostrar_aviso = true
        elif a.begins_with("--teste") \
                or a.begins_with("--validar") \
                or a.begins_with("--screenshot") \
                or a.begins_with("--medir"):
            mostrar_aviso = false
    if mostrar_aviso:
        _montar_aviso()
    # F1: overlay tambem no menu (F3, desligado por padrao)
    var overlay = OverlayPerformance.new()
    overlay.name = "OverlayPerformance"
    add_child(overlay)
    print("MENU_ABERTO_MS ", Time.get_ticks_msec(),
        " fundos=1/", FUNDOS.size(), " jogo_carregado=false")
    if args.has("--medir=menu"):
        QualidadeVisual.aplicar_nivel(0, get_viewport())
        await overlay.medir("menu")
        get_tree().quit()
        return
    if args.has("--screenshot=aviso"):
        _capturar("screenshot_aviso.png")
    elif args.has("--screenshot=menu"):
        _capturar("screenshot_menu.png")
    elif args.has("--screenshot=menu_sala"):
        _trocar_fundo()  # segundo fundo (sala) p/ a foto
        _capturar("screenshot_menu_sala.png", 1.6)
    elif args.has("--screenshot=carregando"):
        _jogar()
        _capturar("screenshot_carregando.png", 0.45)
    elif args.has("--screenshot=opcoes"):
        _abrir_opcoes()
        _capturar("screenshot_opcoes.png")
    elif args.has("--screenshot=comandos") \
            or args.has("--screenshot=comandos_controle") \
            or args.has("--screenshot=comandos_touch"):
        var tela = TelaComandosScript.new()
        tela.persistir_visto = false
        tela.liberar_ao_confirmar = false
        add_child(tela)
        var disp := "controle" \
            if args.has("--screenshot=comandos_controle") \
            else "touch" \
            if args.has("--screenshot=comandos_touch") \
            else "teclado"
        tela.mostrar(disp)
        _capturar("screenshot_comandos_%s.png" % disp)
    elif args.has("--teste-opcoes"):
        _rodar_teste_opcoes()
    elif _teste:
        _rodar_teste()

## Dois TextureRects empilhados p/ crossfade; zoom lento por
## escala (barato: 1 quad por fundo, sem cena 3D nenhuma).
func _montar_fundo() -> void:
    for i in 2:
        var rect := TextureRect.new()
        rect.set_anchors_preset(Control.PRESET_FULL_RECT)
        rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        rect.pivot_offset = Vector2(640, 360)
        add_child(rect)
        if i == 0:
            _fundo_a = rect
        else:
            _fundo_b = rect
    _fundo_a.texture = load(FUNDOS[0])
    _fundo_b.modulate.a = 0.0
    # veu escuro embaixo p/ botoes lerem sobre qualquer foto
    var veu := ColorRect.new()
    veu.color = Color(0.10, 0.04, 0.14, 0.28)
    veu.set_anchors_preset(Control.PRESET_FULL_RECT)
    veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(veu)

func _trocar_fundo() -> void:
    _fundo_atual = (_fundo_atual + 1) % FUNDOS.size()
    var frente := _fundo_a if _fundo_na_frente_b else _fundo_b
    var tras := _fundo_b if _fundo_na_frente_b else _fundo_a
    # carrega so a proxima foto (100 KB), nunca todas de uma vez
    frente.texture = load(FUNDOS[_fundo_atual])
    frente.scale = Vector2.ONE
    frente.modulate.a = 0.0
    move_child(frente, 1)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(frente, "modulate:a", 1.0, 1.1)
    tween.tween_property(frente, "scale",
        Vector2(1.06, 1.06), TEMPO_FUNDO + 1.1)
    tween.tween_property(tras, "modulate:a", 0.0, 1.1)
    _fundo_na_frente_b = not _fundo_na_frente_b

func _montar_titulo() -> void:
    _titulo = TextureRect.new()
    _titulo.texture = load("res://assets/menu/titulo.png")
    _titulo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _titulo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
    # logo do Lukas (aspecto 1,62): 620x383 encosta nos
    # botoes so com o fiozinho de baixo, que o JOGAR cobre
    # no centro; vassoura e plantinha ficam dos lados
    _titulo.position = Vector2(-310, -16)
    _titulo.size = Vector2(620, 383)
    _titulo.pivot_offset = Vector2(310, 191)
    _titulo_y = _titulo.position.y
    add_child(_titulo)

func _botao(texto: String, fonte: int, cor: Color) -> Button:
    var b := Button.new()
    b.text = texto
    b.custom_minimum_size = Vector2(320, 62) if fonte > 32 \
        else Vector2(240, 46)
    b.add_theme_font_size_override("font_size", fonte)
    b.add_theme_color_override("font_color", Color(0.36, 0.18, 0.14))
    b.add_theme_color_override("font_hover_color", Color(0.30, 0.14, 0.12))
    b.add_theme_color_override("font_focus_color", Color(0.30, 0.14, 0.12))
    b.add_theme_color_override("font_pressed_color", Color(0.30, 0.14, 0.12))
    for estado in ["normal", "hover", "pressed", "focus"]:
        var estilo := StyleBoxFlat.new()
        estilo.bg_color = cor if estado == "normal" else \
            Color(0.72, 0.90, 0.82) if estado == "hover" else \
            Color(0.98, 0.78, 0.62)
        estilo.border_color = Color(0.42, 0.23, 0.17)
        estilo.set_border_width_all(4)
        estilo.set_corner_radius_all(26)
        estilo.shadow_color = Color(0.42, 0.23, 0.17, 0.35)
        estilo.shadow_size = 6
        estilo.shadow_offset = Vector2(0, 4)
        b.add_theme_stylebox_override(estado, estilo)
    return b

func _estilizar_botao_opcao(botao: Button, cor: Color) -> void:
    botao.custom_minimum_size = Vector2(300, 44)
    botao.add_theme_font_size_override("font_size", 21)
    botao.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    botao.add_theme_color_override("font_hover_color",
        Color(0.30, 0.14, 0.12))
    for estado in ["normal", "hover", "pressed", "focus"]:
        var estilo := StyleBoxFlat.new()
        estilo.bg_color = cor if estado == "normal" \
            else Color(0.98, 0.78, 0.62)
        estilo.border_color = Color(0.42, 0.23, 0.17)
        estilo.set_border_width_all(4)
        estilo.set_corner_radius_all(24)
        estilo.shadow_color = Color(0.42, 0.23, 0.17, 0.35)
        estilo.shadow_size = 6
        estilo.shadow_offset = Vector2(0, 4)
        botao.add_theme_stylebox_override(estado, estilo)
    botao.pressed.connect(
        func() -> void: Audio.efeito("select"))
    botao.mouse_entered.connect(
        func() -> void: Audio.efeito("select"))

func _montar_botoes() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 2
    add_child(camada)
    _botoes = VBoxContainer.new()
    _botoes.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _botoes.position = Vector2(-170, -452)
    _botoes.size = Vector2(340, 444)
    _botoes.alignment = BoxContainer.ALIGNMENT_END
    _botoes.add_theme_constant_override("separation", 10)
    camada.add_child(_botoes)
    # pt-BR (analise do novato, 2026-12-28): PLAY -> JOGAR;
    # nenhum check lia o texto do botao (grep no projeto)
    var play := _botao("▶  JOGAR", 40, Color(0.98, 0.72, 0.78))
    _botao_jogar = play
    play.pressed.connect(_jogar)
    play.mouse_entered.connect(func() -> void: Audio.efeito("select"))
    play.focus_entered.connect(func() -> void: Audio.efeito("select"))
    _botoes.add_child(play)
    # N02b: legenda JOGAR x CONTINUAR (JOGAR nao apaga save)
    _botoes.add_child(_legenda_botao(
        "nova campanha — começa do dia 1"))
    # Fase E: CONTINUAR quando ha save DA BUILD ATUAL (manual
    # ou autosave da leitura, o mais recente pelo salvo_em --
    # P0.1: pelo dia maior, um save antigo dia 23 ressuscitava
    # por cima da campanha nova dia 1 e a leitura mandava pro
    # dia 24). Save de build anterior (ou sem carimbo) e
    # apagado em _save_mais_recente e nao vira botao: build
    # nova comeca do zero. JOGAR comeca campanha nova sem
    # apagar save da build atual
    # T6.4/T6.5: final ruim -> frase exata, sem
    # CONTINUAR (slots ja neutralizados na saida);
    # menu fofo e musica iguais (padrao A)
    var _saida2 = load("res://saida_final2.gd").new()
    var _leitura_ausencia: Dictionary = \
        _saida2.leitura_menu()
    if bool(_leitura_ausencia.get("ausente", false)) \
            or String(_leitura_ausencia.get(
                "frase", "")) != "":
        var rotulo_frase := Label.new()
        rotulo_frase.text = "mainha não está mais aqui"
        rotulo_frase.horizontal_alignment = \
            HORIZONTAL_ALIGNMENT_CENTER
        var centro_frase := CenterContainer.new()
        centro_frase.add_child(rotulo_frase)
        _botoes.add_child(centro_frase)
    var continuar := _save_mais_recente()
    if not continuar.is_empty():
        var botao_continuar := _botao(
            "CONTINUAR · Dia %d %02d:%02d" % [
                continuar["dia"],
                int(continuar["hora_min"]) / 60,
                int(continuar["hora_min"]) % 60],
            24, Color(0.72, 0.90, 0.82))
        var slot: String = continuar["slot"]
        botao_continuar.pressed.connect(
            func() -> void: _continuar(slot))
        botao_continuar.mouse_entered.connect(
            func() -> void: Audio.efeito("select"))
        botao_continuar.focus_entered.connect(
            func() -> void: Audio.efeito("select"))
        var centro_continuar := CenterContainer.new()
        centro_continuar.add_child(botao_continuar)
        _botoes.add_child(centro_continuar)
        _botoes.add_child(_legenda_botao(
            "campanha atual — continua de onde parou"))
    # N01: menu limpo -- JOGAR/CONTINUAR, COMO JOGAR,
    # OPCOES, SAIR. Qualidade/efeitos moram nas OPCOES.
    _botao_como_jogar = _botao("COMO JOGAR", 24,
        Color(0.99, 0.94, 0.88))
    _botao_como_jogar.pressed.connect(_abrir_como_jogar)
    _botao_como_jogar.mouse_entered.connect(
        func() -> void: Audio.efeito("select"))
    _botao_como_jogar.focus_entered.connect(
        func() -> void: Audio.efeito("select"))
    var centro_como := CenterContainer.new()
    centro_como.add_child(_botao_como_jogar)
    _botoes.add_child(centro_como)
    # Opcoes (2026-12-28): controle, musica e volume
    # separado musica x efeitos, no estilo pastel do menu
    _botao_opcoes = _botao("OPÇÕES", 24, Color(0.99, 0.94, 0.88))
    _botao_opcoes.pressed.connect(_abrir_opcoes)
    _botao_opcoes.mouse_entered.connect(
        func() -> void: Audio.efeito("select"))
    _botao_opcoes.focus_entered.connect(
        func() -> void: Audio.efeito("select"))
    var centro_opcoes := CenterContainer.new()
    centro_opcoes.add_child(_botao_opcoes)
    _botoes.add_child(centro_opcoes)
    var sair := _botao("SAIR", 24, Color(0.99, 0.94, 0.88))
    sair.pressed.connect(func() -> void: get_tree().quit())
    sair.mouse_entered.connect(func() -> void: Audio.efeito("select"))
    sair.focus_entered.connect(func() -> void: Audio.efeito("select"))
    var centro := CenterContainer.new()
    centro.add_child(sair)
    _botoes.add_child(centro)
    # N01: qualidade/efeitos sairam da primeira tela (vivem
    # nas OPCOES); a escolha salva continua aplicada ja aqui
    QualidadeVisual.definir_escolha(
        QualidadeVisual.escolha(), get_viewport())
    var dica := Label.new()
    dica.text = "Enter também joga · no jogo, Esc abre a pausa"
    dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dica.add_theme_font_size_override("font_size", 17)
    dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
    dica.add_theme_color_override("font_shadow_color",
        Color(0.25, 0.12, 0.10, 0.8))
    dica.add_theme_constant_override("shadow_offset_x", 2)
    dica.add_theme_constant_override("shadow_offset_y", 2)
    _botoes.add_child(dica)
    play.grab_focus()
    _montar_premissa_e_versao(camada)
    # fade de entrada por cima de tudo (some sozinho)
    var camada_fade := CanvasLayer.new()
    camada_fade.layer = 5
    add_child(camada_fade)
    _fade = ColorRect.new()
    _fade.color = Color(0.08, 0.03, 0.12, 1.0)
    _fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    camada_fade.add_child(_fade)
    var tween_fade := create_tween()
    tween_fade.tween_property(_fade, "color:a", 0.0, 0.55)

## N02b: legenda curta sob JOGAR/CONTINUAR.
func _legenda_botao(texto: String) -> Label:
    var legenda := Label.new()
    legenda.text = texto
    legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    legenda.add_theme_font_size_override("font_size", 15)
    legenda.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.88))
    legenda.add_theme_color_override("font_shadow_color",
        Color(0.25, 0.12, 0.10, 0.85))
    legenda.add_theme_constant_override("shadow_offset_x", 2)
    legenda.add_theme_constant_override("shadow_offset_y", 2)
    return legenda


## N02b: premissa curta (tom direto, sem revelar o terror)
## sob o titulo e versao discreta no canto inferior.
func _montar_premissa_e_versao(camada: CanvasLayer) -> void:
    var premissa := Label.new()
    premissa.name = "PremissaMenu"
    premissa.text = "Cuide da casa e do seu filho, trabalhe " \
        + "e tente chegar ao fim do dia."
    premissa.set_anchors_preset(Control.PRESET_CENTER_TOP)
    premissa.position = Vector2(-340, 352)
    premissa.size = Vector2(680, 34)
    premissa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    premissa.add_theme_font_size_override("font_size", 21)
    premissa.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.95))
    premissa.add_theme_color_override("font_shadow_color",
        Color(0.25, 0.12, 0.10, 0.9))
    premissa.add_theme_constant_override("shadow_offset_x", 2)
    premissa.add_theme_constant_override("shadow_offset_y", 2)
    premissa.mouse_filter = Control.MOUSE_FILTER_IGNORE
    camada.add_child(premissa)
    var versao := Label.new()
    versao.name = "VersaoMenu"
    versao.text = "versão " + String(ProjectSettings.get_setting(
        "application/config/version", ""))
    versao.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    versao.position = Vector2(14, -34)
    versao.size = Vector2(360, 26)
    versao.add_theme_font_size_override("font_size", 15)
    versao.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.75))
    versao.add_theme_color_override("font_shadow_color",
        Color(0.25, 0.12, 0.10, 0.85))
    versao.add_theme_constant_override("shadow_offset_x", 1)
    versao.add_theme_constant_override("shadow_offset_y", 1)
    versao.mouse_filter = Control.MOUSE_FILTER_IGNORE
    camada.add_child(versao)


## N01/N04: COMO JOGAR do menu abre a mesma tela de comandos
## do despertar, sem marcar visto (campanha nova continua
## vendo depois da abertura) e com Esc pra voltar.
func _abrir_como_jogar() -> void:
    if _saindo or (_aviso and _aviso.visible):
        return
    Audio.efeito("select")
    var tela = TelaComandosScript.new()
    tela.persistir_visto = false
    tela.texto_botao = "Entendi, voltar"
    tela.fechar_com_esc = true
    add_child(tela)
    tela.confirmado.connect(func() -> void:
        if is_instance_valid(_botao_como_jogar):
            _botao_como_jogar.grab_focus())
    tela.mostrar()


## Painel de Opcoes: controle preferido (a tela de comandos
## respeita), musica liga/desliga + slider, efeitos slider.
## Navegavel por mouse, teclado e joypad: tudo e Button/
## CheckButton/HSlider focavel (ui_cima/baixo/aceitar do
## Godot ja incluem D-pad e ✕; slider ajusta com ←/→).
func _montar_opcoes() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 3  # acima dos botoes (2), abaixo do fade
    add_child(camada)
    _painel_opcoes = Control.new()
    _painel_opcoes.set_anchors_preset(Control.PRESET_FULL_RECT)
    _painel_opcoes.visible = false
    camada.add_child(_painel_opcoes)
    var veu := ColorRect.new()
    veu.color = Color(0.10, 0.04, 0.14, 0.62)
    veu.set_anchors_preset(Control.PRESET_FULL_RECT)
    _painel_opcoes.add_child(veu)
    var centro := CenterContainer.new()
    centro.set_anchors_preset(Control.PRESET_FULL_RECT)
    _painel_opcoes.add_child(centro)
    var painel := PanelContainer.new()
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(1.0, 0.98, 0.95, 0.97)
    estilo.border_color = Color(0.42, 0.23, 0.17)
    estilo.set_border_width_all(4)
    estilo.set_corner_radius_all(28)
    estilo.shadow_color = Color(0.10, 0.04, 0.14, 0.45)
    estilo.shadow_size = 12
    estilo.shadow_offset = Vector2(0, 6)
    estilo.content_margin_left = 34
    estilo.content_margin_right = 34
    estilo.content_margin_top = 24
    estilo.content_margin_bottom = 26
    painel.add_theme_stylebox_override("panel", estilo)
    centro.add_child(painel)
    var rolagem := ScrollContainer.new()
    rolagem.custom_minimum_size = Vector2(620, 600)
    rolagem.horizontal_scroll_mode = \
        ScrollContainer.SCROLL_MODE_DISABLED
    painel.add_child(rolagem)
    var caixa := VBoxContainer.new()
    caixa.custom_minimum_size = Vector2(600, 0)
    caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rolagem.add_child(caixa)
    caixa.add_theme_constant_override("separation", 10)
    var titulo := Label.new()
    titulo.text = "Opções"
    titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    titulo.add_theme_font_size_override("font_size", 36)
    titulo.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    caixa.add_child(titulo)
    caixa.add_child(_rotulo_secao("Controle"))
    var linha_disp := HBoxContainer.new()
    linha_disp.alignment = BoxContainer.ALIGNMENT_CENTER
    linha_disp.add_theme_constant_override("separation", 8)
    caixa.add_child(linha_disp)
    for par in [["auto", "Automático"],
            ["controle", "Controle"], ["teclado", "Teclado"],
            ["touch", "Celular"]]:
        var b := _botao(par[1], 19, Color(0.72, 0.90, 0.82))
        b.custom_minimum_size = Vector2(128, 46)
        b.toggle_mode = true
        var alvo: String = par[0]
        b.pressed.connect(func() -> void:
            TelaComandosScript.definir_dispositivo_preferido(
                alvo)
            Audio.efeito("select")
            _sincronizar_opcoes())
        linha_disp.add_child(b)
        _botoes_dispositivo[alvo] = b
    _resumo_controle = Label.new()
    _resumo_controle.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _resumo_controle.autowrap_mode = \
        TextServer.AUTOWRAP_WORD_SMART
    _resumo_controle.add_theme_font_size_override(
        "font_size", 17)
    _resumo_controle.add_theme_color_override("font_color",
        Color(0.45, 0.30, 0.26))
    caixa.add_child(_resumo_controle)
    caixa.add_child(_rotulo_secao("Música"))
    _check_musica = CheckButton.new()
    _check_musica.text = "Música ligada"
    _check_musica.add_theme_font_size_override("font_size", 21)
    for cor in ["font_color", "font_pressed_color",
            "font_hover_color", "font_hover_pressed_color",
            "font_focus_color"]:
        _check_musica.add_theme_color_override(cor,
            Color(0.36, 0.18, 0.14))
    _check_musica.size_flags_horizontal = \
        Control.SIZE_SHRINK_BEGIN
    _check_musica.toggled.connect(func(ligada: bool) -> void:
        if _sincronizando_opcoes:
            return
        Audio.definir_musica_ligada(ligada)
        Audio.efeito("select"))
    caixa.add_child(_check_musica)
    var linha_musica := _linha_slider("Volume da música")
    _slider_musica = linha_musica[0]
    _pct_musica = linha_musica[1]
    caixa.add_child(linha_musica[2])
    _slider_musica.value_changed.connect(
        func(v: float) -> void:
            if _sincronizando_opcoes:
                return
            Audio.definir_volume_musica(v / 100.0)
            _pct_musica.text = "%d%%" % int(v))
    caixa.add_child(_rotulo_secao("Efeitos sonoros"))
    var linha_efeitos := _linha_slider("Volume dos efeitos")
    _slider_efeitos = linha_efeitos[0]
    _pct_efeitos = linha_efeitos[1]
    caixa.add_child(linha_efeitos[2])
    _slider_efeitos.value_changed.connect(
        func(v: float) -> void:
            if _sincronizando_opcoes:
                return
            Audio.definir_volume_efeitos(v / 100.0)
            _pct_efeitos.text = "%d%%" % int(v))
    # ouvir o nivel novo ao soltar o slider de efeitos
    _slider_efeitos.drag_ended.connect(
        func(_mudou: bool) -> void: Audio.efeito("confirme"))
    # N01: qualidade e efeitos visuais moram aqui agora
    caixa.add_child(_rotulo_secao("Qualidade"))
    var qualidade: Button = QualidadeVisual.criar_botao(
        get_viewport())
    _estilizar_botao_opcao(qualidade, Color(0.72, 0.90, 0.82))
    var centro_q := CenterContainer.new()
    centro_q.add_child(qualidade)
    caixa.add_child(centro_q)
    caixa.add_child(_rotulo_secao("Efeitos visuais"))
    var efeitos_visuais: Button = \
        BelezaVisual.criar_botao_efeitos()
    _estilizar_botao_opcao(efeitos_visuais,
        Color(0.98, 0.72, 0.78))
    var centro_ev := CenterContainer.new()
    centro_ev.add_child(efeitos_visuais)
    caixa.add_child(centro_ev)
    # N21: lente de estresse/glitch 100/50/desligado
    caixa.add_child(_rotulo_secao(
        "Lente de estresse e glitch"))
    var linha_lente := HBoxContainer.new()
    linha_lente.alignment = BoxContainer.ALIGNMENT_CENTER
    linha_lente.add_theme_constant_override("separation", 8)
    caixa.add_child(linha_lente)
    for valor in PrefsAcessibilidade.VALORES:
        var b := _botao(PrefsAcessibilidade.rotulo(valor),
            19, Color(0.72, 0.90, 0.82))
        b.custom_minimum_size = Vector2(150, 46)
        b.toggle_mode = true
        var alvo: float = valor
        b.pressed.connect(func() -> void:
            PrefsAcessibilidade.definir_intensidade_lente(alvo)
            Audio.efeito("select")
            _sincronizar_opcoes())
        linha_lente.add_child(b)
        _botoes_lente[valor] = b
    var nota_lente := Label.new()
    nota_lente.text = "Desligar tira só o efeito visual — " \
        + "a história continua igual."
    nota_lente.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    nota_lente.add_theme_font_size_override("font_size", 15)
    nota_lente.add_theme_color_override("font_color",
        Color(0.45, 0.30, 0.26))
    caixa.add_child(nota_lente)
    var voltar := _botao("VOLTAR", 24, Color(0.98, 0.72, 0.78))
    voltar.pressed.connect(_fechar_opcoes)
    voltar.mouse_entered.connect(
        func() -> void: Audio.efeito("select"))
    var centro_voltar := CenterContainer.new()
    centro_voltar.add_child(voltar)
    caixa.add_child(centro_voltar)


func _rotulo_secao(texto: String) -> Label:
    var rotulo := Label.new()
    rotulo.text = texto
    rotulo.add_theme_font_size_override("font_size", 23)
    rotulo.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    return rotulo


## [slider, rotulo %, linha] -- slider 0-100 com passo 1.
func _linha_slider(rotulo: String) -> Array:
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 12)
    var nome := Label.new()
    nome.text = rotulo
    nome.custom_minimum_size = Vector2(190, 0)
    nome.add_theme_font_size_override("font_size", 19)
    nome.add_theme_color_override("font_color",
        Color(0.25, 0.16, 0.13))
    linha.add_child(nome)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 100.0
    slider.step = 1.0
    slider.custom_minimum_size = Vector2(260, 34)
    slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var trilha := StyleBoxFlat.new()
    trilha.bg_color = Color(0.90, 0.82, 0.76)
    trilha.set_corner_radius_all(8)
    trilha.content_margin_top = 7
    trilha.content_margin_bottom = 7
    slider.add_theme_stylebox_override("slider", trilha)
    var cheia := StyleBoxFlat.new()
    cheia.bg_color = Color(0.98, 0.55, 0.78)
    cheia.set_corner_radius_all(8)
    cheia.content_margin_top = 7
    cheia.content_margin_bottom = 7
    slider.add_theme_stylebox_override("grabber_area", cheia)
    slider.add_theme_stylebox_override(
        "grabber_area_highlight", cheia)
    linha.add_child(slider)
    var pct := Label.new()
    pct.custom_minimum_size = Vector2(58, 0)
    pct.add_theme_font_size_override("font_size", 19)
    pct.add_theme_color_override("font_color",
        Color(0.25, 0.16, 0.13))
    linha.add_child(pct)
    return [slider, pct, linha]


## Reflete o estado salvo (Audio + dispositivo) nos
## controles sem re-disparar os sinais de salvar.
func _sincronizar_opcoes() -> void:
    _sincronizando_opcoes = true
    var pref: String = \
        TelaComandosScript.dispositivo_preferido()
    for d in _botoes_dispositivo:
        (_botoes_dispositivo[d] as Button).button_pressed = \
            d == pref
    _resumo_controle.text = \
        TelaComandosScript.resumo_esquema(pref)
    _check_musica.button_pressed = Audio.musica_ligada()
    _slider_musica.value = Audio.volume_musica() * 100.0
    _pct_musica.text = "%d%%" % int(
        roundf(Audio.volume_musica() * 100.0))
    _slider_efeitos.value = Audio.volume_efeitos() * 100.0
    _pct_efeitos.text = "%d%%" % int(
        roundf(Audio.volume_efeitos() * 100.0))
    var lente: float = \
        PrefsAcessibilidade.intensidade_lente()
    for valor in _botoes_lente:
        (_botoes_lente[valor] as Button).button_pressed = \
            absf(float(valor) - lente) < 0.01
    _sincronizando_opcoes = false


func _abrir_opcoes() -> void:
    if _saindo or _painel_opcoes.visible \
            or (_aviso and _aviso.visible):
        return
    _sincronizar_opcoes()
    _painel_opcoes.visible = true
    _botoes.visible = false
    Audio.efeito("select")
    (_botoes_dispositivo[
        TelaComandosScript.dispositivo_preferido()] as Button) \
        .grab_focus()


## Fecha sem residual: painel some, botoes voltam, foco
## volta pro OPÇÕES (joypad/teclado nao ficam orfaos).
func _fechar_opcoes() -> void:
    if not _painel_opcoes.visible:
        return
    _painel_opcoes.visible = false
    _botoes.visible = true
    Audio.efeito("select")
    _botao_opcoes.grab_focus()


## Tela de carregamento simples do JOGAR: a cena do jogo
## carrega em thread (ResourceLoader) sem travar o menu.
func _montar_carregando() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 4
    add_child(camada)
    _carregando = VBoxContainer.new()
    _carregando.set_anchors_preset(Control.PRESET_CENTER)
    _carregando.position = Vector2(-210, 120)
    _carregando.size = Vector2(420, 110)
    _carregando.add_theme_constant_override("separation", 12)
    _carregando.visible = false
    camada.add_child(_carregando)
    var rotulo := Label.new()
    rotulo.text = "Carregando a casa…"
    rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rotulo.add_theme_font_size_override("font_size", 30)
    rotulo.add_theme_color_override("font_color", Color(1, 1, 1))
    rotulo.add_theme_color_override("font_shadow_color",
        Color(0.16, 0.05, 0.22, 0.9))
    rotulo.add_theme_constant_override("shadow_offset_x", 2)
    rotulo.add_theme_constant_override("shadow_offset_y", 2)
    _carregando.add_child(rotulo)
    _barra = ProgressBar.new()
    _barra.custom_minimum_size = Vector2(420, 26)
    _barra.min_value = 0.0
    _barra.max_value = 1.0
    _barra.value = 0.0
    _barra.show_percentage = false
    var fundo_barra := StyleBoxFlat.new()
    fundo_barra.bg_color = Color(0.10, 0.04, 0.16, 0.85)
    fundo_barra.border_color = Color(0.72, 0.35, 1.0)
    fundo_barra.set_border_width_all(3)
    fundo_barra.set_corner_radius_all(14)
    _barra.add_theme_stylebox_override("background", fundo_barra)
    var cheia := StyleBoxFlat.new()
    cheia.bg_color = Color(0.98, 0.55, 0.78)
    cheia.set_corner_radius_all(12)
    _barra.add_theme_stylebox_override("fill", cheia)
    _carregando.add_child(_barra)
    var dica := Label.new()
    dica.text = "Esc cancela"
    dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dica.add_theme_font_size_override("font_size", 16)
    dica.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.85))
    _carregando.add_child(dica)

## N02: tela preta cheia por cima de tudo (layer 6, acima
## do fade), 1 Control + rotulos + 1 botao, 0 textura nova.
## Botoes do menu somem atras dela p/ Enter/✕ nao cairem
## no JOGAR; confirmar devolve menu e foco ao JOGAR.
func _montar_aviso() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 6
    add_child(camada)
    _aviso = Control.new()
    _aviso.set_anchors_preset(Control.PRESET_FULL_RECT)
    camada.add_child(_aviso)
    var fundo := ColorRect.new()
    fundo.color = Color(0, 0, 0, 1)
    fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
    _aviso.add_child(fundo)
    var centro := CenterContainer.new()
    centro.set_anchors_preset(Control.PRESET_FULL_RECT)
    _aviso.add_child(centro)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 18)
    centro.add_child(caixa)
    var centro_simbolo := CenterContainer.new()
    centro_simbolo.add_child(SimboloAtencao.new())
    caixa.add_child(centro_simbolo)
    var titulo := Label.new()
    titulo.text = "ATENÇÃO"
    titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    titulo.add_theme_font_size_override("font_size", 76)
    titulo.add_theme_color_override("font_color",
        Color(0.92, 0.12, 0.12))
    caixa.add_child(titulo)
    var texto := Label.new()
    texto.text = "Este jogo trata de sobrecarga materna, " \
        + "estresse e exaustão.\nHá temas pesados, " \
        + "incluindo morte implícita.\nJogue só se " \
        + "estiver bem para isso agora."
    texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    texto.custom_minimum_size = Vector2(760, 0)
    texto.add_theme_font_size_override("font_size", 27)
    texto.add_theme_color_override("font_color",
        Color(1, 1, 1))
    caixa.add_child(texto)
    _aviso_confirmar = Button.new()
    _aviso_confirmar.text = "ENTENDI — CONTINUAR"
    _aviso_confirmar.custom_minimum_size = Vector2(380, 62)
    _aviso_confirmar.add_theme_font_size_override(
        "font_size", 26)
    _aviso_confirmar.add_theme_color_override(
        "font_color", Color(1, 1, 1))
    _aviso_confirmar.add_theme_color_override(
        "font_hover_color", Color(1, 1, 1))
    _aviso_confirmar.add_theme_color_override(
        "font_focus_color", Color(1, 1, 1))
    _aviso_confirmar.add_theme_color_override(
        "font_pressed_color", Color(0, 0, 0))
    for estado in ["normal", "hover", "pressed", "focus"]:
        var estilo := StyleBoxFlat.new()
        estilo.bg_color = Color(0.92, 0.12, 0.12) \
            if estado == "pressed" else \
            Color(0.16, 0.16, 0.16) \
            if estado == "normal" else Color(0.28, 0.28, 0.28)
        estilo.border_color = Color(1.0, 0.85, 0.10) \
            if estado == "focus" else Color(1, 1, 1)
        estilo.set_border_width_all(
            4 if estado == "focus" else 3)
        estilo.set_corner_radius_all(14)
        _aviso_confirmar.add_theme_stylebox_override(
            estado, estilo)
    _aviso_confirmar.pressed.connect(_confirmar_aviso)
    var centro_botao := CenterContainer.new()
    centro_botao.add_child(_aviso_confirmar)
    caixa.add_child(centro_botao)
    var dica := Label.new()
    dica.text = "Enter, E, ✕ ou toque para continuar · " \
        + "Esc sai do jogo"
    dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dica.add_theme_font_size_override("font_size", 17)
    dica.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.75))
    caixa.add_child(dica)
    _botoes.visible = false
    _aviso_confirmar.grab_focus()


func _confirmar_aviso() -> void:
    if not _aviso or not _aviso.visible:
        return
    _aviso_visto_na_abertura = true
    _aviso.visible = false
    _botoes.visible = true
    Audio.efeito("confirme")
    _botao_jogar.grab_focus()


func _process(delta: float) -> void:
    if _aviso and _aviso.visible:
        return  # tela preta parada: fundo/titulo nao rodam
    _t += delta
    # titulo flutuando de leve (so posicao/rotacao do quad 2D)
    if _titulo:
        _titulo.position.y = _titulo_y + sin(_t * 1.35) * 7.0
        _titulo.rotation = sin(_t * 0.9) * 0.008
    if _saindo:
        _acompanhar_carregamento()
        return
    _tempo_fundo += delta
    if _tempo_fundo >= TEMPO_FUNDO:
        _tempo_fundo = 0.0
        _trocar_fundo()

func _acompanhar_carregamento() -> void:
    var progresso: Array = []
    var status := ResourceLoader.load_threaded_get_status(
        CENA_JOGO, progresso)
    if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        if not progresso.is_empty():
            _barra.value = maxf(_barra.value,
                float(progresso[0]) * 0.92)
    elif status == ResourceLoader.THREAD_LOAD_LOADED:
        _barra.value = 1.0
        # 2 frames com a barra cheia antes da troca: a
        # montagem da casa (main._ready) ainda e sincrona,
        # entao o jogador ve "carregou" antes do engasgo
        _saindo = false
        _entrar_no_jogo()
    elif status == ResourceLoader.THREAD_LOAD_FAILED \
            or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
        # nao trava no carregamento: volta pros botoes
        _jogo_pedido = false
        _cancelar_carregamento()

func _entrar_no_jogo() -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    var cena: PackedScene = ResourceLoader.load_threaded_get(
        CENA_JOGO)
    if cena:
        get_tree().change_scene_to_packed(cena)
    else:
        get_tree().change_scene_to_file(CENA_JOGO)

func _cancelar_carregamento() -> void:
    _saindo = false
    _carregando.visible = false
    _botoes.visible = true
    # P0.1: cancelar um CONTINUAR nao deixa a bandeira pra
    # tras -- senao o proximo PLAY (campanha nova, dia 1)
    # carregava o save antigo em silencio (dia 23 -> leitura
    # mandando dormir e comecar o dia 24)
    _limpar_bandeira_continuar()
    # o pedido em thread continua morno: proximo PLAY entra
    # direto quando terminar, sem recomecar do zero


func _limpar_bandeira_continuar() -> void:
    if FileAccess.file_exists(_caminho_bandeira):
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(_caminho_bandeira))

func _unhandled_input(event: InputEvent) -> void:
    if _aviso and _aviso.visible:
        # N02: Enter/✕ caem no botao focado; E e o ✕ sem
        # foco confirmam aqui; Esc sai, como no menu.
        # Mouse/toque confirmam pelo botao.
        if event.is_action_pressed("ui_accept") \
                or (event is InputEventKey \
                    and event.pressed and not event.echo \
                    and (event as InputEventKey).keycode \
                        == KEY_E) \
                or (event is InputEventJoypadButton \
                    and event.pressed \
                    and (event as InputEventJoypadButton) \
                        .button_index == JOY_BUTTON_A):
            _confirmar_aviso()
        elif event.is_action_pressed("ui_cancel"):
            get_tree().quit()
        return
    if _saindo:
        if event.is_action_pressed("ui_cancel"):
            _cancelar_carregamento()
        return
    if _painel_opcoes.visible:
        # ○/Esc fecha as Opcoes; Enter/✕ num slider focado
        # NAO pode cair no _jogar() daqui
        if event.is_action_pressed("ui_cancel"):
            _fechar_opcoes()
        return
    if event.is_action_pressed("ui_accept"):
        _jogar()
    elif event.is_action_pressed("ui_cancel"):
        get_tree().quit()

## Fase E: cabecalho dos saves em user:// (manual/auto).
## Save corrompido/de outra versao nao vira botao -- a pausa
## recusa com aviso la dentro. Save de outra build (ou sem
## carimbo) e APAGADO aqui, com a bandeira do slot, e nao
## vira CONTINUAR; configuracoes nao sao tocadas.
func _save_mais_recente() -> Dictionary:
    var melhor := {}
    var descartados: Array[String] = []
    for slot in ["manual", "auto"]:
        var caminho := _caminho_manual \
            if slot == "manual" else _caminho_auto
        if SaveCampanhaScript.descartar_se_outra_build(
                caminho):
            descartados.append(slot)
            continue
        if not FileAccess.file_exists(caminho):
            continue
        var json := JSON.new()
        var dados: Variant = json.data \
            if json.parse(FileAccess.get_file_as_string(
                caminho)) == OK else null
        if not (dados is Dictionary) \
                or int(dados.get("versao", 0)) != 1 \
                or String(dados.get("tipo", "")) \
                    != "mainha-campanha":
            continue
        var candidato := {"slot": slot,
            "dia": int(dados.get("dia", 1)),
            "hora_min": float(dados.get("hora_min", 330.0)),
            "salvo_em": String(dados.get("salvo_em", ""))}
        if _candidato_vence(candidato, melhor):
            melhor = candidato
    if not descartados.is_empty() \
            and FileAccess.file_exists(_caminho_bandeira):
        var slot_bandeira := FileAccess.get_file_as_string(
            _caminho_bandeira).strip_edges()
        if slot_bandeira != "auto":
            slot_bandeira = "manual"
        if slot_bandeira in descartados:
            _limpar_bandeira_continuar()
    return melhor

## P0.1: "mais recente" e o salvo_em (ISO, compara como
## texto), nao o dia maior do jogo. Save antigo dia 23 nao
## vence o autosave da campanha nova dia 1 gravado depois.
## Sem salvo_em (save anterior ao campo), desempata pelo
## dia/hora de jogo, como antes.
func _candidato_vence(candidato: Dictionary,
        melhor: Dictionary) -> bool:
    if melhor.is_empty():
        return true
    var salvo_c := String(candidato.get("salvo_em", ""))
    var salvo_m := String(melhor.get("salvo_em", ""))
    if salvo_c != "" and salvo_m != "" \
            and salvo_c != salvo_m:
        return salvo_c > salvo_m
    if int(candidato["dia"]) != int(melhor["dia"]):
        return int(candidato["dia"]) > int(melhor["dia"])
    return float(candidato["hora_min"]) \
        > float(melhor["hora_min"])

func _continuar(slot: String) -> void:
    var arquivo := FileAccess.open(
        _caminho_bandeira, FileAccess.WRITE)
    if arquivo:
        arquivo.store_string(slot)
        arquivo.close()
    _jogar(true)

func _jogar(continuando := false) -> void:
    if _saindo or _painel_opcoes.visible \
            or (_aviso and _aviso.visible):
        return
    if not continuando:
        # JOGAR = campanha nova dia 1: bandeira de um
        # CONTINUAR cancelado/fechado no meio nao pode
        # transformar o JOGAR em carga do save antigo (P0.1);
        # e a tela de comandos volta a aparecer depois da
        # abertura (uma vez por campanha nova)
        _limpar_bandeira_continuar()
        TelaComandosScript.reiniciar_visto()
    _saindo = true
    Audio.efeito("confirme")
    _botoes.visible = false
    _carregando.visible = true
    _barra.value = 0.0
    if not _jogo_pedido:
        _jogo_pedido = true
        # sub-threads ligadas: os GLBs da casa carregam em
        # paralelo sem congelar o menu
        ResourceLoader.load_threaded_request(CENA_JOGO, "", true)

## --teste-menu: menu abre (2D, sem casa) -> ciclo rapido de
## musica menu<->jogo (regressao do sumico, 2026-12-27) ->
## PLAY entra -> pausa volta -> menu com musica tocando.
## O main.gd cria a bandeira antes de voltar; aqui a segunda
## abertura encerra o ciclo.
func _rodar_teste() -> void:
    await get_tree().create_timer(1.0).timeout
    if FileAccess.file_exists("user://teste_menu_volta.flag"):
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(
                "user://teste_menu_volta.flag"))
        # espera o crossfade assentar e confere que a musica
        # do menu esta DE FATO tocando (nao so "atual")
        await get_tree().create_timer(2.0).timeout
        var estado: Dictionary = Audio.estado_musica()
        print("TESTE_MENU_VOLTOU ok=",
            estado["atual"] == "menu" and estado["tocando"],
            " musica=", estado)
        get_tree().quit()
        return
    var ok := _titulo != null and _titulo.texture != null \
        and _fundo_a.texture != null
    print("TESTE_MENU abriu=true titulo2d=", _titulo != null,
        " fundos=", FUNDOS.size(), " ", ok)
    # P0.1: CONTINUAR e o save gravado por ultimo, nao o de
    # dia maior; e a bandeira de continuar cancelado some
    # (senao o PLAY seguinte carregava o save antigo dia 23
    # e a leitura do "dia 1" mandava comecar o dia 24)
    var recente_ok: bool = _candidato_vence(
        {"slot": "auto", "dia": 1, "hora_min": 1290.0,
            "salvo_em": "2026-12-27T13:00:00"},
        {"slot": "manual", "dia": 23, "hora_min": 1290.0,
            "salvo_em": "2026-12-26T13:00:00"}) \
        and not _candidato_vence(
            {"slot": "manual", "dia": 23, "hora_min": 1290.0,
                "salvo_em": "2026-12-26T13:00:00"},
            {"slot": "auto", "dia": 1, "hora_min": 1290.0,
                "salvo_em": "2026-12-27T13:00:00"})
    var bandeira := FileAccess.open(
        _caminho_bandeira, FileAccess.WRITE)
    if bandeira:
        bandeira.store_string("manual")
        bandeira.close()
    _limpar_bandeira_continuar()
    recente_ok = recente_ok and not FileAccess.file_exists(
        _caminho_bandeira)
    print("TESTE_MENU_CONTINUAR_RECENTE recente_vence=",
        recente_ok, " ", "OK" if recente_ok else "FALHOU")
    # carimbo de build: manual de build velha + auto sem
    # carimbo nao viram CONTINUAR, sao apagados com a
    # bandeira, configuracao sentinela fica; save da build
    # atual volta a ser o CONTINUAR. Botoes montados no
    # _ready com os arquivos de teste limpos: sem CONTINUAR.
    var tem_continuar := false
    var pilha: Array = [_botoes]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Button \
                and (no as Button).text.contains("CONTINUAR"):
            tem_continuar = true
        pilha.append_array(no.get_children())
    var sentinela := "user://teste_config_sentinela.cfg"
    var arq := FileAccess.open(sentinela, FileAccess.WRITE)
    arq.store_string("[config]\nfica=1\n")
    arq.close()
    arq = FileAccess.open(_caminho_manual, FileAccess.WRITE)
    arq.store_string(JSON.stringify({
        "versao": 1, "tipo": "mainha-campanha", "dia": 23,
        "hora_min": 1290.0,
        "salvo_em": "2026-12-27T13:00:00",
        "build_id": "build-velha-0.0.0"}))
    arq.close()
    arq = FileAccess.open(_caminho_auto, FileAccess.WRITE)
    arq.store_string(JSON.stringify({
        "versao": 1, "tipo": "mainha-campanha", "dia": 22,
        "hora_min": 1290.0,
        "salvo_em": "2026-12-27T14:00:00"}))
    arq.close()
    arq = FileAccess.open(_caminho_bandeira, FileAccess.WRITE)
    arq.store_string("manual")
    arq.close()
    var build_ok: bool = not tem_continuar \
        and _save_mais_recente().is_empty() \
        and not FileAccess.file_exists(_caminho_manual) \
        and not FileAccess.file_exists(_caminho_auto) \
        and not FileAccess.file_exists(_caminho_bandeira) \
        and FileAccess.file_exists(sentinela)
    arq = FileAccess.open(_caminho_manual, FileAccess.WRITE)
    arq.store_string(JSON.stringify({
        "versao": 1, "tipo": "mainha-campanha", "dia": 2,
        "hora_min": 500.0,
        "salvo_em": "2026-12-28T22:00:00",
        "build_id": SaveCampanhaScript.build_id_atual()}))
    arq.close()
    var recente_atual := _save_mais_recente()
    build_ok = build_ok \
        and SaveCampanhaScript.build_id_atual() != "" \
        and String(recente_atual.get("slot", "")) == "manual" \
        and int(recente_atual.get("dia", 0)) == 2
    for caminho_teste in [_caminho_manual, sentinela]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(caminho_teste))
    print("TESTE_MENU_BUILD_VELHA ",
        "sem_continuar_descarta_config_fica=", build_ok, " ",
        "OK" if build_ok else "FALHOU")
    # idas e voltas rapidas dentro do crossfade (1,6 s): era
    # aqui que o tween velho parava o player que tinha
    # voltado a tocar e a musica sumia pra sempre
    for i in 3:
        Audio.tocar_musica_jogo()
        await get_tree().create_timer(0.15).timeout
        Audio.tocar_musica_menu()
        await get_tree().create_timer(0.15).timeout
    await get_tree().create_timer(2.0).timeout
    var estado2: Dictionary = Audio.estado_musica()
    print("TESTE_MENU_MUSICA ciclo_rapido ok=",
        estado2["atual"] == "menu" and estado2["tocando"],
        " musica=", estado2)
    _jogar()

## --teste-opcoes: painel abre/fecha sem residual, volume
## musica != efeitos nos buses (Ambiente segue efeitos),
## musica desligada nao cala efeitos, slider 0 = mute,
## persistencia salva/recarrega, dispositivo preferido
## persiste e a tela de comandos monta/confirma nos 3.
## Preferencias reais restauradas no fim.
func _rodar_teste_opcoes() -> void:
    await get_tree().create_timer(0.6).timeout
    var contagem := [0, 0]  # [ok, total]; lambda captura array
    var conferir := func(nome: String, passou: bool) -> void:
        contagem[1] += 1
        if passou:
            contagem[0] += 1
        print("TESTE_OPCOES ", nome, " ",
            "OK" if passou else "FALHOU")
    conferir.call("botao_jogar_ptbr",
        _botao_jogar.text.contains("JOGAR"))
    # N02: flag de teste nao fica presa no aviso; montado
    # na mao, ele bloqueia o JOGAR e o confirmar devolve
    # botoes + foco sem quebrar menu/opcoes
    conferir.call("aviso_nao_prende_teste",
        not _aviso or not _aviso.visible)
    _montar_aviso()
    _jogar()
    conferir.call("aviso_bloqueia_jogar",
        _aviso.visible and not _botoes.visible
        and not _saindo)
    _confirmar_aviso()
    conferir.call("aviso_confirma_devolve_menu",
        not _aviso.visible and _botoes.visible
        and get_viewport().gui_get_focus_owner()
            == _botao_jogar)
    _abrir_opcoes()
    conferir.call("painel_abre", _painel_opcoes.visible
        and not _botoes.visible)
    _fechar_opcoes()
    conferir.call("painel_fecha_sem_residual",
        not _painel_opcoes.visible and _botoes.visible
        and get_viewport().gui_get_focus_owner()
            == _botao_opcoes)
    # guarda o estado real p/ restaurar depois
    var vol_m_antes: float = Audio.volume_musica()
    var vol_e_antes: float = Audio.volume_efeitos()
    var ligada_antes: bool = Audio.musica_ligada()
    var pref_antes: String = \
        TelaComandosScript.dispositivo_preferido()
    Audio.definir_volume_musica(0.25)
    Audio.definir_volume_efeitos(0.8)
    Audio.definir_musica_ligada(true)
    var buses: Dictionary = Audio.estado_buses()
    conferir.call("volume_musica_separado",
        absf(float(buses["Musica"]["db"])
            - linear_to_db(0.25)) < 0.05
        and absf(float(buses["Efeitos"]["db"])
            - linear_to_db(0.8)) < 0.05
        and absf(float(buses["Ambiente"]["db"])
            - linear_to_db(0.8)) < 0.05
        and not bool(buses["Musica"]["mudo"]))
    Audio.definir_musica_ligada(false)
    buses = Audio.estado_buses()
    conferir.call("musica_desligada_nao_cala_efeitos",
        bool(buses["Musica"]["mudo"])
        and not bool(buses["Efeitos"]["mudo"])
        and not bool(buses["Ambiente"]["mudo"]))
    Audio.definir_musica_ligada(true)
    Audio.definir_volume_efeitos(0.0)
    buses = Audio.estado_buses()
    conferir.call("slider_zero_mute_efeitos_e_ambiente",
        bool(buses["Efeitos"]["mudo"])
        and bool(buses["Ambiente"]["mudo"])
        and not bool(buses["Musica"]["mudo"]))
    # persistencia: arquivos temporarios, salva, embaralha
    # a memoria, recarrega e confere que voltou do disco
    var arquivo_audio_antes: String = Audio.arquivo_prefs
    var arquivo_cmd_antes: String = \
        TelaComandosScript.arquivo_prefs
    Audio.arquivo_prefs = "user://audio_teste.cfg"
    TelaComandosScript.arquivo_prefs = \
        "user://comandos_teste.cfg"
    Audio.definir_volume_musica(0.3)
    Audio.definir_volume_efeitos(0.7)
    Audio.definir_musica_ligada(false)
    TelaComandosScript.definir_dispositivo_preferido(
        "controle")
    TelaComandosScript.reiniciar_visto()
    Audio._vol_musica = 1.0
    Audio._vol_efeitos = 1.0
    Audio._musica_ligada = true
    Audio.recarregar_prefs()
    conferir.call("persistencia_audio_recarrega",
        absf(Audio.volume_musica() - 0.3) < 0.001
        and absf(Audio.volume_efeitos() - 0.7) < 0.001
        and not Audio.musica_ligada())
    conferir.call("persistencia_dispositivo_e_visto",
        TelaComandosScript.dispositivo_preferido()
            == "controle"
        and TelaComandosScript.dispositivo_atual()
            == "controle"
        and not TelaComandosScript.ja_viu())
    var tela_ok := true
    for d in ["controle", "teclado", "touch"]:
        var tela = TelaComandosScript.new()
        add_child(tela)
        tela.mostrar(d)
        tela_ok = tela_ok and tela.aberta() \
            and tela.dispositivo_mostrado() == d
        tela.confirmar()
        tela_ok = tela_ok and not tela.aberta()
    conferir.call("tela_comandos_3_dispositivos", tela_ok
        and TelaComandosScript.ja_viu())
    # restaura preferencias reais e apaga os temporarios
    Audio.arquivo_prefs = arquivo_audio_antes
    TelaComandosScript.arquivo_prefs = arquivo_cmd_antes
    Audio.definir_volume_musica(vol_m_antes)
    Audio.definir_volume_efeitos(vol_e_antes)
    Audio.definir_musica_ligada(ligada_antes)
    TelaComandosScript.definir_dispositivo_preferido(
        pref_antes)
    for temporario in ["user://audio_teste.cfg",
            "user://comandos_teste.cfg"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(temporario))
    print("TESTE_OPCOES_RESUMO ok=", contagem[0], "/",
        contagem[1], " ",
        "OK" if contagem[0] == contagem[1] else "FALHOU")
    get_tree().quit(0 if contagem[0] == contagem[1] else 1)


func _capturar(nome := "screenshot_menu.png",
        espera := 1.4) -> void:
    await get_tree().create_timer(espera).timeout
    await RenderingServer.frame_post_draw
    var img := get_viewport().get_texture().get_image()
    DirAccess.make_dir_recursive_absolute(
        ProjectSettings.globalize_path("user://screenshots"))
    var caminho := ProjectSettings.globalize_path(
        "user://screenshots/" + nome)
    print("APTO_SCREENSHOT ", caminho, " erro=",
        img.save_png(caminho), " tamanho=", img.get_size())
    get_tree().quit()
