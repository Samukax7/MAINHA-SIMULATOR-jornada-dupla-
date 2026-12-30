class_name TelaComandos
extends CanvasLayer
## Tela de comandos (pedido do Lukas, 2026-12-28): overlay
## 2D leve (0 tris) que aparece DEPOIS da cutscene de
## abertura e ANTES dela acordar, uma vez por campanha nova
## (o menu zera a bandeira no JOGAR; CONTINUAR so mostra se
## nunca viu). Mostra o nucleo de 6 + roda/status/inventario
## do dispositivo preferido (Opcoes do menu) ou do detectado
## (controle conectado > celular > teclado), com abas p/
## espiar os outros dois sem sair da tela. Confirma com
## botao Entendi (toque/clique), E ou ✕/Enter (ui_accept).
## Quem pausa o despertar e o diretor_cutscene: ele so
## devolve jogador/relogio/mouse depois do sinal confirmado.
##
## Preferencias em user://comandos.cfg (ConfigFile):
##   dispositivo = "auto"|"controle"|"teclado"|"touch"
##   vistos      = bool (ja confirmou a tela alguma vez)

signal confirmado

const ARQUIVO := "user://comandos.cfg"
const DISPOSITIVOS := ["controle", "teclado", "touch"]
const ROTULO_DISPOSITIVO := {
    "controle": "Controle (PlayStation)",
    "teclado": "Teclado e mouse",
    "touch": "Celular (toque)",
}
## N04 (2026-12-30): duas camadas. PRIMEIRA leitura = 4
## verbos grandes (mexer/cuidar, voltar, celular, pausa);
## roda/status/inventario viram "depois, quando precisar".
## [tecla/gesto, verbo] por dispositivo.
const COMANDOS_PRINCIPAIS := {
    "controle": [
        ["✕", "Mexer e cuidar: confirma o que a mira mostra (abrir, pegar, cuidar, soltar)"],
        ["○", "Voltar: recusar, cancelar, fechar, devolver"],
        ["△", "Celular: mostra o que importa agora"],
        ["Options", "Pausa: salvar e voltar depois"],
        ["Analógicos", "Esquerdo anda (L3 corre) · direito câmera (R3: 1ª/3ª pessoa)"],
    ],
    "teclado": [
        ["E ou clique", "Mexer e cuidar: confirma o que a mira mostra (abrir, pegar, cuidar, soltar)"],
        ["F", "Voltar: recusar, cancelar, fechar, devolver"],
        ["C", "Celular: mostra o que importa agora"],
        ["Esc", "Pausa: salvar e voltar depois"],
        ["WASD + mouse", "Andar e câmera (Shift corre · V: 1ª/3ª pessoa)"],
    ],
    "touch": [
        ["Tocar no mundo", "Mexer e cuidar: confirma o que a mira/prompt mostra"],
        ["Toque longo", "Folha de ações (falar, elogiar, repreender…)"],
        ["Ícone do celular", "Celular: mostra o que importa agora"],
        ["Ícone de pausa", "Pausa: salvar e voltar depois"],
        ["Polegares", "Esquerdo anda (borda corre) · direito arrasta a câmera"],
    ],
}
const COMANDOS_DEPOIS := {
    "controle": [
        ["R1 segurar", "Roda de ações (falar, comer, luz…)"],
        ["L2 segurar", "Status rápido (soltar esconde)"],
        ["L1", "Inventário / arrumar a casa"],
    ],
    "teclado": [
        ["Botão direito segurar", "Roda de ações (falar, comer, luz…)"],
        ["CTRL segurar", "Status rápido (soltar esconde)"],
        ["I", "Inventário / arrumar a casa"],
    ],
    "touch": [
        ["Avatar do filho", "Folha de ações dele, sem chegar perto"],
        ["Segurar o status", "Espiada rápida (soltar esconde)"],
        ["Ícone da mochila", "Inventário / arrumar a casa"],
        ["Tocar fora / ✕", "Recusar, cancelar, fechar"],
    ],
}
## Compat: lista completa (principais + depois) p/ quem lia.
const COMANDOS := {
    "controle": [
        ["✕", "Ação: confirma o que a mira mostra (abrir, pegar, cuidar, soltar)"],
        ["○", "Recusar, cancelar, fechar, devolver"],
        ["△", "Celular: tarefas, conta, álbum"],
        ["Analógico esquerdo", "Andar (clicar L3 corre)"],
        ["Analógico direito", "Câmera (clicar R3: 1ª/3ª pessoa)"],
        ["R1 segurar", "Roda de ações (falar, comer, luz…)"],
        ["L2 segurar", "Status rápido (soltar esconde)"],
        ["L1", "Inventário / arrumar a casa"],
    ],
    "teclado": [
        ["E ou clique", "Ação: confirma o que a mira mostra (abrir, pegar, cuidar, soltar)"],
        ["F", "Recusar, cancelar, fechar, devolver"],
        ["C", "Celular: tarefas, conta, álbum"],
        ["WASD + mouse", "Andar e câmera (Shift corre)"],
        ["V", "1ª/3ª pessoa"],
        ["Botão direito segurar", "Roda de ações (falar, comer, luz…)"],
        ["CTRL segurar", "Status rápido (soltar esconde)"],
        ["I", "Inventário / arrumar a casa"],
    ],
    "touch": [
        ["Tocar no mundo", "Confirma o que a mira/prompt mostra: abrir, pegar, cuidar, pousar"],
        ["Toque longo", "Folha de ações (falar, elogiar, repreender…)"],
        ["Tocar fora / ✕", "Recusar, cancelar, fechar"],
        ["Ícone do celular", "Tarefas, conta, álbum"],
        ["Polegar esquerdo", "Andar (empurrar até a borda corre)"],
        ["Polegar direito", "Arrastar gira a câmera"],
        ["Avatar do filho", "Folha de ações dele, sem chegar perto"],
        ["Segurar o status", "Espiada rápida (soltar esconde)"],
        ["Ícone da mochila", "Inventário / arrumar a casa"],
    ],
}

## Teste aponta p/ arquivo temporario sem sujar a preferencia
## real do jogador.
static var arquivo_prefs := ARQUIVO

var persistir_visto := true  # suite desliga (nao grava cfg)
var liberar_ao_confirmar := true
# menu/pausa reusam a tela fora do despertar (N01/N09)
var texto_botao := "Entendi, acordar!"
var fechar_com_esc := false

var _dispositivo := "teclado"
var _aberta := false
var _grade: GridContainer
var _subtitulo: Label
var _botao_entendi: Button
var _abas := {}  # dispositivo -> Button


# ---------- preferencias (static: menu e diretor leem) ----------

static func _cfg() -> ConfigFile:
    var cfg := ConfigFile.new()
    cfg.load(arquivo_prefs)  # ausente = padroes, sem erro
    return cfg


static func dispositivo_preferido() -> String:
    var d := String(_cfg().get_value(
        "comandos", "dispositivo", "auto"))
    return d if d == "auto" or d in DISPOSITIVOS else "auto"


static func definir_dispositivo_preferido(d: String) -> void:
    if d != "auto" and d not in DISPOSITIVOS:
        return
    var cfg := _cfg()
    cfg.set_value("comandos", "dispositivo", d)
    cfg.save(arquivo_prefs)


static func ja_viu() -> bool:
    return bool(_cfg().get_value("comandos", "vistos", false))


static func marcar_visto() -> void:
    var cfg := _cfg()
    cfg.set_value("comandos", "vistos", true)
    cfg.save(arquivo_prefs)


## Campanha nova (JOGAR no menu): a tela volta a aparecer
## depois da abertura do dia 1. CONTINUAR nao chama isto.
static func reiniciar_visto() -> void:
    var cfg := _cfg()
    cfg.set_value("comandos", "vistos", false)
    cfg.save(arquivo_prefs)


## Dispositivo que a tela mostra: preferencia das Opcoes
## manda; "auto" detecta controle conectado, depois celular
## (feature mobile -- touchscreen de notebook nao conta),
## senao teclado. As abas da tela corrigem na hora se errar.
static func dispositivo_atual() -> String:
    var pref := dispositivo_preferido()
    if pref != "auto":
        return pref
    if not Input.get_connected_joypads().is_empty():
        return "controle"
    if OS.has_feature("mobile"):
        return "touch"
    return "teclado"


## Resumo de uma linha do esquema (painel de Opcoes do menu).
static func resumo_esquema(dispositivo: String) -> String:
    match dispositivo:
        "controle":
            return "✕ ação · ○ recusa · △ celular · " \
                + "R1 roda · L2 status · L1 inventário"
        "touch":
            return "Toque no mundo age · toque longo abre a " \
                + "folha de ações · ícones no topo"
        "teclado":
            return "E/clique ação · F recusa · C celular · " \
                + "botão direito roda · CTRL status · I inventário"
    return "Detecta sozinho: controle conectado, celular " \
        + "ou teclado — e a tela tem abas pros outros."


# ---------- overlay ----------

func _ready() -> void:
    layer = 30  # acima da cutscene (20) e do HUD
    process_mode = Node.PROCESS_MODE_ALWAYS
    visible = false


func aberta() -> bool:
    return _aberta


func dispositivo_mostrado() -> String:
    return _dispositivo


## Monta (ou remonta) a tela p/ o dispositivo pedido; vazio
## = preferido/detectado. Idempotente: chamar de novo troca
## o layout sem duplicar nos.
func mostrar(dispositivo := "") -> void:
    _dispositivo = dispositivo if dispositivo in DISPOSITIVOS \
        else dispositivo_atual()
    for filho in get_children():
        filho.queue_free()
    _abas.clear()
    var veu := ColorRect.new()
    veu.color = Color(0.10, 0.04, 0.14, 0.72)
    veu.set_anchors_preset(Control.PRESET_FULL_RECT)
    veu.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(veu)
    var centro := CenterContainer.new()
    centro.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(centro)
    var painel := PanelContainer.new()
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(1.0, 0.98, 0.95, 0.97)
    estilo.border_color = Color(0.42, 0.23, 0.17)
    estilo.set_border_width_all(4)
    estilo.set_corner_radius_all(28)
    estilo.shadow_color = Color(0.10, 0.04, 0.14, 0.45)
    estilo.shadow_size = 12
    estilo.shadow_offset = Vector2(0, 6)
    estilo.content_margin_left = 30
    estilo.content_margin_right = 30
    estilo.content_margin_top = 22
    estilo.content_margin_bottom = 24
    painel.add_theme_stylebox_override("panel", estilo)
    centro.add_child(painel)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 12)
    painel.add_child(caixa)
    var titulo := Label.new()
    titulo.text = "Como jogar"
    titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    titulo.add_theme_font_size_override("font_size", 36)
    titulo.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    caixa.add_child(titulo)
    _subtitulo = Label.new()
    _subtitulo.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _subtitulo.add_theme_font_size_override("font_size", 19)
    _subtitulo.add_theme_color_override("font_color",
        Color(0.45, 0.30, 0.26))
    caixa.add_child(_subtitulo)
    var objetivo := Label.new()
    objetivo.name = "ObjetivoDia"
    objetivo.text = "Cuide da casa e do seu filho, trabalhe " \
        + "e tente chegar ao fim do dia.\n" \
        + "O celular mostra o que importa agora. " \
        + "Cada dia dura cerca de 45 minutos reais — " \
        + "dá pra pausar, salvar e voltar depois. " \
        + "Nesta versão de teste, uma build nova pode " \
        + "começar a campanha do zero."
    objetivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    objetivo.custom_minimum_size = Vector2(620, 0)
    objetivo.add_theme_font_size_override("font_size", 18)
    objetivo.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    caixa.add_child(objetivo)
    # abas: espiar o outro dispositivo sem sair da tela
    var linha_abas := HBoxContainer.new()
    linha_abas.alignment = BoxContainer.ALIGNMENT_CENTER
    linha_abas.add_theme_constant_override("separation", 8)
    caixa.add_child(linha_abas)
    for d in DISPOSITIVOS:
        var aba := _botao_pastel(ROTULO_DISPOSITIVO[d], 17)
        aba.toggle_mode = true
        var alvo: String = d
        aba.pressed.connect(
            func() -> void: _trocar_dispositivo(alvo))
        linha_abas.add_child(aba)
        _abas[d] = aba
    _grade = GridContainer.new()
    _grade.add_theme_constant_override("h_separation", 26)
    _grade.add_theme_constant_override("v_separation", 9)
    caixa.add_child(_grade)
    _botao_entendi = _botao_pastel(texto_botao, 26)
    _botao_entendi.custom_minimum_size = Vector2(300, 58)
    _botao_entendi.pressed.connect(confirmar)
    var centro_botao := CenterContainer.new()
    centro_botao.add_child(_botao_entendi)
    caixa.add_child(centro_botao)
    _preencher()
    visible = true
    _aberta = true
    _botao_entendi.grab_focus()


func _trocar_dispositivo(d: String) -> void:
    if d == _dispositivo:
        _preencher()  # aba ja ativa: so reafirma o destaque
        return
    _dispositivo = d
    Audio.efeito("select")
    _preencher()
    _botao_entendi.grab_focus()


## Linhas do dispositivo atual. Retrato (touch em pe) vira
## uma coluna; paisagem/720p, duas colunas compactas.
func _preencher() -> void:
    _subtitulo.text = ROTULO_DISPOSITIVO[_dispositivo] \
        + " — o resto aparece na hora do uso"
    for d in _abas:
        (_abas[d] as Button).button_pressed = d == _dispositivo
    for filho in _grade.get_children():
        filho.queue_free()
    var tamanho := get_viewport().get_visible_rect().size
    _grade.columns = 2 if tamanho.x >= tamanho.y else 1
    for linha in COMANDOS_PRINCIPAIS[_dispositivo]:
        _linha_comando(linha, true)
    var depois := Label.new()
    depois.text = "Depois, quando precisar:"
    depois.add_theme_font_size_override("font_size", 17)
    depois.add_theme_color_override("font_color",
        Color(0.45, 0.30, 0.26))
    _grade.add_child(depois)
    _grade.add_child(Control.new())  # fecha a linha da grade
    for linha in COMANDOS_DEPOIS[_dispositivo]:
        _linha_comando(linha, false)


func _linha_comando(linha: Array, principal: bool) -> void:
    var item := HBoxContainer.new()
    item.add_theme_constant_override("separation", 10)
    var chip := PanelContainer.new()
    var estilo_chip := StyleBoxFlat.new()
    estilo_chip.bg_color = Color(0.72, 0.90, 0.82)
    estilo_chip.border_color = Color(0.42, 0.23, 0.17)
    estilo_chip.set_border_width_all(3)
    estilo_chip.set_corner_radius_all(16)
    estilo_chip.content_margin_left = 12
    estilo_chip.content_margin_right = 12
    estilo_chip.content_margin_top = 4
    estilo_chip.content_margin_bottom = 4
    chip.add_theme_stylebox_override("panel", estilo_chip)
    var tecla := Label.new()
    tecla.text = linha[0]
    tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tecla.add_theme_font_size_override("font_size",
        21 if principal else 17)
    tecla.add_theme_color_override("font_color",
        Color(0.30, 0.14, 0.12))
    chip.add_child(tecla)
    chip.custom_minimum_size = Vector2(150, 0)
    item.add_child(chip)
    var verbo := Label.new()
    verbo.text = linha[1]
    verbo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    verbo.custom_minimum_size = Vector2(230, 0)
    verbo.add_theme_font_size_override("font_size",
        19 if principal else 16)
    verbo.add_theme_color_override("font_color",
        Color(0.25, 0.16, 0.13))
    item.add_child(verbo)
    _grade.add_child(item)


func _botao_pastel(texto: String, fonte: int) -> Button:
    var b := Button.new()
    b.text = texto
    b.add_theme_font_size_override("font_size", fonte)
    b.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    b.add_theme_color_override("font_hover_color",
        Color(0.30, 0.14, 0.12))
    b.add_theme_color_override("font_focus_color",
        Color(0.30, 0.14, 0.12))
    b.add_theme_color_override("font_pressed_color",
        Color(0.30, 0.14, 0.12))
    for estado in ["normal", "hover", "pressed", "focus"]:
        var estilo := StyleBoxFlat.new()
        estilo.bg_color = Color(0.98, 0.72, 0.78) \
            if estado == "normal" else Color(0.72, 0.90, 0.82)
        estilo.border_color = Color(0.42, 0.23, 0.17)
        estilo.set_border_width_all(4)
        estilo.set_corner_radius_all(24)
        estilo.content_margin_left = 18
        estilo.content_margin_right = 18
        estilo.content_margin_top = 8
        estilo.content_margin_bottom = 8
        b.add_theme_stylebox_override(estado, estilo)
    return b


## Fecha e avisa quem pausou o despertar. Marca visto (uma
## vez por campanha; o JOGAR do menu zera p/ campanha nova).
func confirmar() -> void:
    if not _aberta:
        return
    _aberta = false
    visible = false
    if persistir_visto:
        marcar_visto()
    Audio.efeito("confirme")
    confirmado.emit()
    if liberar_ao_confirmar:
        queue_free()


## Fecha sem marcar visto (cancelar/sair pro menu no meio).
func fechar_sem_marcar() -> void:
    _aberta = false
    visible = false
    if liberar_ao_confirmar:
        queue_free()


func _unhandled_input(event: InputEvent) -> void:
    if not _aberta:
        return
    # ✕/Enter (ui_accept) e E (interagir) confirmam; o
    # botao focado ja consome ui_accept, isto cobre o resto.
    # ○/Esc NAO fecha: a tela e o portao do despertar.
    if event.is_action_pressed("interagir"):
        get_viewport().set_input_as_handled()
        confirmar()
    elif fechar_com_esc and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        confirmar()
