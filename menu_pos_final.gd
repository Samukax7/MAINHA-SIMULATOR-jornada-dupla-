extends Node
## Lista 4 T6.5 — menu depois do final ruim
## (PONTO EM ABERTO: nao decidir pelo Lukas).
## Camada de APRESENTACAO por cima do estado do T6.4
## (frase_ausencia_menu.gd): recebe o estado_menu()
## dele e decide SO como o menu pos-final se apresenta.
## Nao le/grava save, nao sabe qual final foi, nao
## canoniza nada. Modulo nao fiado em nada nesta fatia
## — inerte ate o supervisor plugar (linhas exatas no
## RELATORIO da T6.5); desplugar/reverter devolve o
## menu de hoje (reversivel).
##
## TRES VARIANTES PRONTAS PRA JULGAR (A/B do Lukas):
## A (PADRAO, ativa): menu fofo e musica IGUAIS aos de
##   hoje — mesmo fundo/titulo/botoes/dica, mesma
##   musica_menu no mesmo volume/ritmo. Unicas
##   diferencas pos-final: a frase exata no lugar do
##   CONTINUAR (sem CONTINUAR) e JOGAR confirmado
##   (T6.4/T0.4). Contraste registrado na lista: o
##   mundo continua alegre, quem mudou foi o jogador.
## B (flag DESLIGADA): variacao leve do mesmo menu —
##   mesma musica com duck de -6 dB e ritmo 0,97x,
##   fundos/titulo levemente dessaturados (saturacao
##   0,70, shader 2D barato, sem textura nova). Botoes
##   e frase intactos (leitura nao piora).
## C (flag DESLIGADA): tela propria da frase ANTES do
##   menu — frase exata sozinha, centrada, sobre o
##   escuro do fade do menu, sem texto/botao extra;
##   qualquer tecla/clique/toque fecha apos 1,2 s
##   (nunca prende) e fecha sozinha em 4,5 s. Depois
##   dela, menu fofo igual ao A mas SEM repetir a
##   frase (ela ja foi a tela) e sem CONTINUAR.
##   Musica do menu toca igual por baixo (so a tela
##   muda — variavel isolada pro julgamento).
##
## B/C NUNCA LIGAM SOZINHOS: VARIANTE_B_APROVADA e
## VARIANTE_C_APROVADA nascem false e so o supervisor
## muda a constante DEPOIS do Lukas julgar. Pedir
## "variante" no ctx sem flag nao faz nada (segue A).
## O unico caminho de preview e explicito e dev:
## ctx {"dev_forcar_variante": "B"} ou "C" (A/B de
## bancada, fora do save, nunca em campanha). B e C
## sao alternativas: se as duas forem forcadas, C
## ganha e B nao entra (julgar uma de cada vez).
## Sem final confirmado (menu normal, Final 3 que nao
## encerra, registro corrompido/invalido do T6.4):
## nenhuma variante se aplica — menu de hoje, B/C
## inertes mesmo forcadas.
##
## CONTRATO P/ SUPERVISOR (menu.gd; linhas exatas no
## RELATORIO da T6.5). Este modulo e a porta unica da
## apresentacao pos-final: ele insere a frase (via
## T6.4), entao NAO chamar inserir_frase() tambem.
##   const MenuPosFinal := preload(
##       "res://menu_pos_final.gd")
##   var _menu_pos_final = MenuPosFinal.new()
##   add_child(_menu_pos_final)
##   # em _montar_botoes, no lugar do bloco CONTINUAR
##   # (estado = FraseAusenciaMenu.estado_menu(
##   #     _saida_final2.leitura_menu()), T6.4):
##   var plano = _menu_pos_final.aplicar(
##       _botoes, estado, {},
##       [_fundo_a, _fundo_b, _titulo])
##   if not plano["mostrar_continuar"]:
##       pass  # nao montar CONTINUAR (frase ja entrou)
##   elif ... bloco CONTINUAR de hoje, sem mudanca ...
##   # antes de _jogar/_continuar sair do menu:
##   _menu_pos_final.reverter()
## ctx {} em campanha = variante A sempre. Preview
## dev (tecla de bancada, fora do save):
##   aplicar(_botoes, estado,
##       {"dev_forcar_variante": "B"}, alvos)
##
## REVERSIVEL: reverter() tira frase/tela propria e
## devolve material dos fundos, volume do bus Musica
## e pitch dos players — mas so o que ainda estiver
## como este modulo deixou (se o jogador mexeu no
## slider de musica durante o B, o valor dele fica).
## _exit_tree reverte audio/visual sozinho: sair do
## menu nunca vaza duck/pitch/dessaturacao pro jogo.

signal tela_propria_fechada

const FraseAusenciaMenu := preload(
    "res://frase_ausencia_menu.gd")

## Flags de aprovacao (T6.5 em aberto): false ate o
## Lukas julgar o A/B. Supervisor muda a constante na
## integracao; nenhum ctx de campanha liga B/C.
const VARIANTE_B_APROVADA := false
const VARIANTE_C_APROVADA := false

const VARIANTE_A := "A"
const VARIANTE_B := "B"
const VARIANTE_C := "C"
const VARIANTE_NORMAL := "normal"

## B: valores da variacao leve (proposta p/ julgar,
## nao canon). Duck no bus Musica (slider do jogador
## continua mandando por baixo), ritmo no pitch dos
## players da musica, dessaturacao so nos alvos
## visuais passados (fundos/titulo; botoes intactos).
const B_DUCK_DB := -6.0
const B_PITCH := 0.97
const B_SATURACAO := 0.70
## C: tela propria nunca prende o jogador.
const C_TEMPO_MINIMO_S := 1.2
const C_DURACAO_MAXIMA_S := 4.5
const C_FONTE_FRASE := 34
## Mesmo escuro do fade de entrada do menu.gd.
const C_COR_FUNDO := Color(0.08, 0.03, 0.12, 1.0)

const _SHADER_DESSATURAR := """
shader_type canvas_item;
uniform float saturacao : hint_range(0.0, 1.0) = 0.70;
void fragment() {
    // COLOR ja chega texturizado (textura x modulate
    // do crossfade); multiplicar TEXTURE de novo
    // escureceria e saturaria, o oposto do B.
    vec4 cor = COLOR;
    float luz = dot(cor.rgb, vec3(0.299, 0.587, 0.114));
    cor.rgb = mix(vec3(luz), cor.rgb, saturacao);
    COLOR = cor;
}
"""

var _plano_atual := {}
var _rotulo_frase: Label
var _tela_propria: CanvasLayer
var _tempo_tela := 0.0
var _alvos_salvos: Array = []  # [{no, material}]
var _material_b: ShaderMaterial
var _bus_musica_idx := -1
var _bus_volume_original := 0.0
var _bus_volume_aplicado := 0.0
var _players_pitch: Array = []  # [{player, pitch}]


func _ready() -> void:
    set_process(false)
    set_process_input(false)


func _exit_tree() -> void:
    # sair do menu (jogar/sair/trocar cena) nunca vaza
    # B pro jogo; frase/tela sao filhos da cena e
    # morrem com ela, audio/material voltam aqui.
    _reverter_audio_visual()


## Plano puro e deterministico da apresentacao a
## partir do estado_menu() do T6.4. Sem IO, sem RNG,
## sem relogio, sem tocar em no nenhum: mesmo estado
## + mesmo ctx, mesmo plano. ctx so aceita a chave
## dev "dev_forcar_variante" ("B"/"C"); qualquer
## outra chave (ex.: "variante") e ignorada de
## proposito — B/C nao ligam por pedido solto.
static func plano(estado_frase: Variant,
        ctx: Dictionary = {}) -> Dictionary:
    var estado: Dictionary = estado_frase \
        if estado_frase is Dictionary else {}
    var pos_final := String(estado.get("modo", "")) \
            == FraseAusenciaMenu.MODO_POS_FINAL \
        and bool(estado.get("mostrar_frase", false))
    var dev := String(ctx.get("dev_forcar_variante", ""))
    var variante := VARIANTE_NORMAL
    if pos_final:
        variante = VARIANTE_A
        if VARIANTE_C_APROVADA or dev == VARIANTE_C:
            variante = VARIANTE_C
        elif VARIANTE_B_APROVADA or dev == VARIANTE_B:
            variante = VARIANTE_B
    var eh_b := variante == VARIANTE_B
    var eh_c := variante == VARIANTE_C
    return {
        "variante": variante,
        "pos_final": pos_final,
        # frase: no menu em A/B; na tela propria em C
        # (sem repetir no menu depois); nunca fora do
        # pos-final
        "mostrar_frase_menu": pos_final and not eh_c,
        "frase_na_tela_propria": eh_c,
        "frase": FraseAusenciaMenu.FRASE_AUSENCIA
            if pos_final else "",
        "texto_extra": "",
        # CONTINUAR: so o T6.4 manda; pos-final nunca,
        # nem que o estado venha adulterado
        "mostrar_continuar": (not pos_final) and bool(
            estado.get("mostrar_continuar", false)),
        "slot_continuar": String(
            estado.get("slot_continuar", ""))
            if not pos_final else "",
        # JOGAR/OPCOES/SAIR: texto e presenca de hoje
        # nas tres variantes
        "jogar_visivel": true,
        "jogar_texto": FraseAusenciaMenu.TEXTO_JOGAR,
        "jogar_requer_confirmacao_explicita": bool(
            estado.get(
                "jogar_requer_confirmacao_explicita",
                pos_final)),
        "opcoes_visivel": true,
        "sair_visivel": true,
        # menu fofo: igual em normal/A/C; B e a unica
        # que mexe (e so fundo/titulo + musica)
        "menu_fofo_igual": not eh_b,
        "musica_mesma": true,
        "musica_nome": "menu",
        "musica_duck_db": B_DUCK_DB if eh_b else 0.0,
        "musica_pitch_scale": B_PITCH if eh_b else 1.0,
        "visual_dessaturacao":
            1.0 - B_SATURACAO if eh_b else 0.0,
        "visual_saturacao": B_SATURACAO if eh_b else 1.0,
        "visual_modulate": Color.WHITE,
        "tela_propria_antes_do_menu": eh_c,
        "tela_propria_tempo_minimo_s":
            C_TEMPO_MINIMO_S if eh_c else 0.0,
        "tela_propria_duracao_maxima_s":
            C_DURACAO_MAXIMA_S if eh_c else 0.0,
        # proibicoes T6.4 valem nas tres variantes
        "game_over_exibido": false,
        "estatistica_exibida": false,
        "consolo_exibido": false,
        # flags expostas p/ check/log (nunca p/ tela)
        "variante_b_aprovada": VARIANTE_B_APROVADA,
        "variante_c_aprovada": VARIANTE_C_APROVADA,
        "dev_forcado": dev if pos_final else "",
        "motivo": String(estado.get("motivo", "")),
    }


## Descricao curta das tres variantes p/ o Lukas
## julgar (relatorio/A/B). Texto de bancada, nunca
## exibido no jogo.
static func descricao_variantes() -> Dictionary:
    return {
        "A": "Padrao: menu fofo e musica iguais aos "
            + "de hoje; so a frase no lugar do "
            + "CONTINUAR (sem CONTINUAR). O mundo "
            + "continua alegre, quem mudou foi o "
            + "jogador.",
        "B": "Variacao leve (flag desligada): mesma "
            + "musica com duck -6 dB e ritmo 0,97x, "
            + "fundos/titulo dessaturados (0,70); "
            + "botoes e frase intactos.",
        "C": "Tela propria (flag desligada): frase "
            + "sozinha antes do menu (fecha com "
            + "qualquer tecla/clique apos 1,2 s ou "
            + "sozinha em 4,5 s); depois menu fofo "
            + "igual, sem repetir a frase e sem "
            + "CONTINUAR.",
    }


## Aplica o plano no menu montado. caixa_botoes e o
## VBox _botoes do menu.gd (frase entra no ponto do
## CONTINUAR, via T6.4); alvos_visuais sao os
## fundos/titulo p/ o B dessaturar (sem eles, o B
## visual fica inerte e o plano avisa); audio_node e
## o autoload Audio (null = procura /root/Audio).
## Idempotente: aplicar de novo reverte o anterior
## antes. Devolve o plano + o que de fato entrou.
func aplicar(caixa_botoes: Container,
        estado_frase: Dictionary,
        ctx: Dictionary = {},
        alvos_visuais: Array = [],
        audio_node: Node = null) -> Dictionary:
    reverter()
    var resultado := plano(estado_frase, ctx)
    _plano_atual = resultado.duplicate()
    resultado["frase_inserida"] = false
    resultado["audio_aplicado"] = false
    resultado["visual_aplicado"] = false
    resultado["tela_propria_aberta"] = false
    if bool(resultado["mostrar_frase_menu"]) \
            and caixa_botoes != null:
        _rotulo_frase = FraseAusenciaMenu.inserir_frase(
            caixa_botoes, estado_frase)
        resultado["frase_inserida"] = _rotulo_frase != null
    if String(resultado["variante"]) == VARIANTE_B:
        resultado["audio_aplicado"] = _aplicar_audio_b(
            audio_node)
        resultado["visual_aplicado"] = \
            _aplicar_visual_b(alvos_visuais)
    if bool(resultado["tela_propria_antes_do_menu"]):
        resultado["tela_propria_aberta"] = \
            _abrir_tela_propria()
    return resultado


## Desfaz tudo que aplicar() fez, na ordem inversa.
## Seguro chamar sem nada aplicado e mais de uma vez.
func reverter() -> void:
    fechar_tela_propria()
    if _rotulo_frase != null \
            and is_instance_valid(_rotulo_frase):
        # remocao propria (nao remover_frase do T6.4):
        # reaplicar no mesmo frame renomeia o centro
        # (FraseAusenciaCentro2) e o nome exato falha,
        # sobrando centro vazio na caixa. Centro com
        # so a frase dentro sai inteiro, qualquer nome.
        var pai := _rotulo_frase.get_parent()
        if pai is CenterContainer \
                and pai.get_child_count() == 1:
            pai.queue_free()
        else:
            _rotulo_frase.queue_free()
    _rotulo_frase = null
    _reverter_audio_visual()
    _plano_atual = {}


func plano_atual() -> Dictionary:
    return _plano_atual.duplicate()


func tela_propria_aberta() -> bool:
    return _tela_propria != null \
        and is_instance_valid(_tela_propria)


## Fecha a tela propria do C (se aberta) e devolve o
## menu. Chamado pelo input, pelo tempo maximo e por
## reverter(); fora do C e no-op.
func fechar_tela_propria() -> void:
    if not tela_propria_aberta():
        _tela_propria = null
        set_process(false)
        set_process_input(false)
        return
    _tela_propria.queue_free()
    _tela_propria = null
    set_process(false)
    set_process_input(false)
    tela_propria_fechada.emit()


func _process(delta: float) -> void:
    if not tela_propria_aberta():
        set_process(false)
        return
    _tempo_tela += delta
    if _tempo_tela >= C_DURACAO_MAXIMA_S:
        fechar_tela_propria()


func _input(evento: InputEvent) -> void:
    if not tela_propria_aberta() \
            or _tempo_tela < C_TEMPO_MINIMO_S:
        return
    var fechar := false
    if evento is InputEventKey \
            and (evento as InputEventKey).pressed \
            and not (evento as InputEventKey).echo:
        fechar = true
    elif evento is InputEventMouseButton \
            and (evento as InputEventMouseButton).pressed:
        fechar = true
    elif evento is InputEventScreenTouch \
            and (evento as InputEventScreenTouch).pressed:
        fechar = true
    elif evento is InputEventJoypadButton \
            and (evento as InputEventJoypadButton).pressed:
        fechar = true
    if fechar:
        get_viewport().set_input_as_handled()
        fechar_tela_propria()


# ---------- B: audio (duck + ritmo) ----------

## Duck no bus Musica + pitch 0,97 nos players da
## musica. Nao usa definir_volume_musica() do
## audio.gd (aquilo e o slider do jogador e persiste)
## nem mexe em variavel privada: players sao filhos
## publicos do autoload, achados pelo bus. Sem bus/
## sem player (ex.: check headless sem autoload), o
## B de audio fica inerte e devolve false.
func _aplicar_audio_b(audio_node: Node) -> bool:
    var entrou := false
    _bus_musica_idx = AudioServer.get_bus_index("Musica")
    if _bus_musica_idx >= 0:
        _bus_volume_original = AudioServer \
            .get_bus_volume_db(_bus_musica_idx)
        _bus_volume_aplicado = clampf(
            _bus_volume_original + B_DUCK_DB, -60.0, 24.0)
        AudioServer.set_bus_volume_db(
            _bus_musica_idx, _bus_volume_aplicado)
        entrou = true
    var raiz := audio_node
    if raiz == null and is_inside_tree():
        raiz = get_node_or_null("/root/Audio")
    if raiz != null:
        for player in _players_da_musica(raiz):
            _players_pitch.append({
                "player": player,
                "pitch": player.pitch_scale})
            player.pitch_scale = B_PITCH
            entrou = true
    return entrou


func _players_da_musica(no: Node) -> Array:
    var achados: Array = []
    for filho in no.get_children():
        if filho is AudioStreamPlayer \
                and (filho as AudioStreamPlayer).bus \
                    == "Musica":
            achados.append(filho)
        achados.append_array(_players_da_musica(filho))
    return achados


# ---------- B: visual (dessaturacao leve) ----------

## Shader de saturacao nos alvos (fundos/titulo).
## Material original de cada alvo fica guardado p/
## reverter exato; modulate/alpha do crossfade do
## menu continuam funcionando por cima do shader.
func _aplicar_visual_b(alvos: Array) -> bool:
    var validos: Array = []
    for alvo in alvos:
        if alvo is CanvasItem \
                and is_instance_valid(alvo):
            validos.append(alvo)
    if validos.is_empty():
        return false
    var shader := Shader.new()
    shader.code = _SHADER_DESSATURAR
    _material_b = ShaderMaterial.new()
    _material_b.shader = shader
    _material_b.set_shader_parameter(
        "saturacao", B_SATURACAO)
    for alvo in validos:
        _alvos_salvos.append({
            "no": alvo, "material": alvo.material})
        alvo.material = _material_b
    return true


func _reverter_audio_visual() -> void:
    # visual: so devolve onde o material ainda e o
    # nosso (quem trocou depois manda)
    for salvo in _alvos_salvos:
        var no = salvo.get("no")
        if no != null and is_instance_valid(no) \
                and no.material == _material_b:
            no.material = salvo.get("material")
    _alvos_salvos.clear()
    _material_b = null
    # pitch: idem, so onde ainda esta o 0,97 do B
    for salvo in _players_pitch:
        var player = salvo.get("player")
        if player != null and is_instance_valid(player) \
                and is_equal_approx(
                    player.pitch_scale, B_PITCH):
            player.pitch_scale = float(salvo["pitch"])
    _players_pitch.clear()
    # bus: so devolve se ninguem mexeu no slider
    # durante o B (valor do jogador nunca e pisado)
    if _bus_musica_idx >= 0 \
            and _bus_musica_idx < AudioServer.bus_count \
            and is_equal_approx(
                AudioServer.get_bus_volume_db(
                    _bus_musica_idx),
                _bus_volume_aplicado):
        AudioServer.set_bus_volume_db(
            _bus_musica_idx, _bus_volume_original)
    _bus_musica_idx = -1


# ---------- C: tela propria da frase ----------

## Overlay por cima do menu ja montado (layer 6,
## acima do fade layer 5 do menu.gd): fundo escuro,
## frase exata centrada, nada mais. O menu continua
## montado por baixo (musica/botoes iguais); fechar
## so tira o overlay.
func _abrir_tela_propria() -> bool:
    if not is_inside_tree():
        return false
    _tela_propria = CanvasLayer.new()
    _tela_propria.name = "MenuPosFinalTelaPropria"
    _tela_propria.layer = 6
    var fundo := ColorRect.new()
    fundo.name = "Fundo"
    fundo.color = C_COR_FUNDO
    fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_STOP
    _tela_propria.add_child(fundo)
    var frase := Label.new()
    frase.name = "FraseAusenciaTelaPropria"
    frase.text = FraseAusenciaMenu.FRASE_AUSENCIA
    frase.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    frase.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    frase.set_anchors_preset(Control.PRESET_FULL_RECT)
    frase.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frase.add_theme_font_size_override(
        "font_size", C_FONTE_FRASE)
    frase.add_theme_color_override(
        "font_color", Color(1, 1, 1, 0.92))
    frase.add_theme_color_override(
        "font_shadow_color", Color(0.25, 0.12, 0.10, 0.8))
    frase.add_theme_constant_override("shadow_offset_x", 2)
    frase.add_theme_constant_override("shadow_offset_y", 2)
    _tela_propria.add_child(frase)
    add_child(_tela_propria)
    _tempo_tela = 0.0
    set_process(true)
    set_process_input(true)
    return true
