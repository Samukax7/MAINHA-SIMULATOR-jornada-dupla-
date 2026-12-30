class_name TrabalhoUrgente
extends Control
## K16 (2026-12-28): trabalho urgente no PC -- minigame de
## logica DIFERENTE de agrupar cores: "apagar todas as luzes"
## (Lights Out 4x4). UI 2D autocontida, 0 tris, touch+mouse,
## alvo grande (84 px). Regra de uma frase, desfazer sempre.
##
## Sempre soluvel por construcao: o tabuleiro nasce de aplicar
## N cliques distintos sobre o tabuleiro apagado; clicar nas
## mesmas casas (qualquer ordem) apaga tudo. Nunca sem solucao.
##
## Urgencia sem punicao: barra de prazo le como pressa, mas
## estourar o prazo NAO encerra nem apaga nada -- emite
## prazo_estourado uma vez e o tabuleiro continua jogavel
## (falhar suave, sem game over). Interrupcao do filho =
## pausar("filho"): prazo e tabuleiro congelam, retomar volta
## exatamente do mesmo ponto.
##
## Integracao (supervisor, ex. logica_dia): instanciar,
## add_child, conectar os sinais e chamar abrir(seed).
## Fechar o ciclo com recursos existentes: no concluido,
## aplicar resultado["pagamento_sugerido"] (60 = 3 tarefas
## normais de 20; registrar 3 no teto da hora p/ nao farmar)
## e resultado["estresse_sugerido"]; no prazo_estourado,
## +ESTRESSE_PRAZO uma vez; no cancelado, +ESTRESSE_ADIAR e
## reagendar a urgencia (nunca sumir com ela em silencio).
## Numeros = desenho inicial ajustavel.

signal concluido(resultado: Dictionary)
signal cancelado(motivo: String)
signal prazo_estourado
signal pausado(motivo: String)
signal retomado

const COLUNAS := 4
const LINHAS := 4
const CASAS := COLUNAS * LINHAS
## dificuldade -> cliques de geracao / prazo (segundos reais)
const DIFICULDADES := [
	{"cliques": 5, "prazo": 180.0},
	{"cliques": 7, "prazo": 150.0},
	{"cliques": 9, "prazo": 120.0},
]
const PAGAMENTO_SUGERIDO := 60
const ESTRESSE_CONCLUIR := -2.0   # alivio: entregou a urgencia
const ESTRESSE_PRAZO := 4.0       # uma vez, sem game over
const ESTRESSE_ADIAR := 2.0       # deixou pra depois

const COR_FUNDO := Color(0.16, 0.12, 0.20, 0.72)
const COR_PAINEL := Color(0.99, 0.95, 0.90)
const COR_URGENTE := Color(0.90, 0.42, 0.38)
const COR_TEXTO := Color(0.30, 0.22, 0.20)
const COR_ACESA := Color(1.00, 0.84, 0.42)
const COR_APAGADA := Color(0.64, 0.72, 0.84)
const COR_BOTAO := Color(0.93, 0.88, 0.82)

var luzes: Array = []        # Array[bool], true = acesa
var solucao: Array = []      # Array[int] que apaga tudo
var historico: Array = []    # Array[int] de cliques (desfazer)
var seed_atual := 0
var dificuldade_atual := 1
var cliques := 0
var tempo_decorrido := 0.0
var prazo_restante := 0.0
var esta_aberto := false
var esta_pausado := false
var _concluido := false
var _prazo_avisado := false
var _inicial: Array = []
var _pulso := 0.0

var _titulo: Label
var _info: Label
var _barra: ProgressBar
var _botoes: Array = []
var _btn_desfazer: Button
var _overlay_pausa: PanelContainer
var _texto_pausa: Label
var _ui_pronta := false


# ---------- logica pura (testavel sem cena) ----------

## Gera tabuleiro sempre soluvel a partir da solucao.
## Retorna {luzes, solucao, acesas}.
static func gerar_tabuleiro(seed_valor: int,
		dificuldade: int) -> Dictionary:
	var dif: Dictionary = DIFICULDADES[clampi(dificuldade,
		0, DIFICULDADES.size() - 1)]
	var n := int(dif["cliques"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_valor
	var melhor: Dictionary = {}
	for tentativa in 64:
		var casas: Array = []
		while casas.size() < n:
			var c := rng.randi_range(0, CASAS - 1)
			if c not in casas:
				casas.append(c)
		var tab: Array = []
		tab.resize(CASAS)
		tab.fill(false)
		for c in casas:
			tab = aplicar(tab, int(c))
		var acesas := 0
		for v in tab:
			if v:
				acesas += 1
		if melhor.is_empty() or acesas > int(melhor["acesas"]):
			melhor = {"luzes": tab, "solucao": casas.duplicate(),
				"acesas": acesas}
		if acesas >= 6:
			break
	return melhor


## Copia de `tab` com o clique em `idx` aplicado (inverte a
## casa e as vizinhas ortogonais). Clicar de novo desfaz.
static func aplicar(tab: Array, idx: int) -> Array:
	var novo := tab.duplicate()
	if idx < 0 or idx >= CASAS:
		return novo
	var x := idx % COLUNAS
	var y := idx / COLUNAS
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0),
			Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and nx < COLUNAS and ny >= 0 and ny < LINHAS:
			var j: int = ny * COLUNAS + nx
			novo[j] = not bool(novo[j])
	return novo


static func resolvido(tab: Array) -> bool:
	if tab.size() != CASAS:
		return false
	for v in tab:
		if v:
			return false
	return true


# ---------- ciclo de vida / API ----------

func _ready() -> void:
	_montar_ui()
	visible = false
	set_process(false)


## Abre uma urgencia nova. seed -1 = aleatoria.
func abrir(seed_valor: int = -1, dificuldade: int = 1) -> void:
	if not _ui_pronta:
		_montar_ui()
	dificuldade_atual = clampi(dificuldade, 0,
		DIFICULDADES.size() - 1)
	seed_atual = seed_valor
	if seed_atual < 0:
		seed_atual = int(Time.get_ticks_msec() % 2000000000)
	var gerado := gerar_tabuleiro(seed_atual, dificuldade_atual)
	luzes = (gerado["luzes"] as Array).duplicate()
	_inicial = luzes.duplicate()
	solucao = (gerado["solucao"] as Array).duplicate()
	historico.clear()
	cliques = 0
	tempo_decorrido = 0.0
	prazo_restante = float(
		DIFICULDADES[dificuldade_atual]["prazo"])
	_concluido = false
	_prazo_avisado = false
	esta_pausado = false
	esta_aberto = true
	visible = true
	_overlay_pausa.visible = false
	set_process(true)
	_atualizar_ui()


## Fecha sem emitir sinal (integracao decidiu encerrar).
func fechar() -> void:
	esta_aberto = false
	esta_pausado = false
	visible = false
	set_process(false)


## Filho chamou: congela prazo e tabuleiro, sem punir.
func pausar(motivo: String = "filho") -> void:
	if not esta_aberto or esta_pausado or _concluido:
		return
	esta_pausado = true
	if _ui_pronta:
		_texto_pausa.text = ("Pausado — %s chamou.\n"
			+ "Sem pressa: o prazo também parou.") % (
			"seu filho" if motivo == "filho" else motivo)
		_overlay_pausa.visible = true
	pausado.emit(motivo)


func retomar() -> void:
	if not esta_aberto or not esta_pausado:
		return
	esta_pausado = false
	if _ui_pronta:
		_overlay_pausa.visible = false
	_atualizar_ui()
	retomado.emit()


## Deixar pra depois: fecha e avisa (supervisor reagenda).
func cancelar(motivo: String = "depois") -> void:
	if not esta_aberto or _concluido:
		return
	fechar()
	cancelado.emit(motivo)


func clicar(idx: int) -> bool:
	if not esta_aberto or esta_pausado or _concluido:
		return false
	if idx < 0 or idx >= CASAS:
		return false
	luzes = aplicar(luzes, idx)
	historico.append(idx)
	cliques += 1
	_atualizar_ui()
	if resolvido(luzes):
		_concluir()
	return true


## Desfazer sempre: clique e a propria inversa.
func desfazer() -> bool:
	if not esta_aberto or esta_pausado or _concluido:
		return false
	if historico.is_empty():
		return false
	var idx := int(historico.pop_back())
	luzes = aplicar(luzes, idx)
	_atualizar_ui()
	return true


func reiniciar() -> void:
	if not esta_aberto or esta_pausado or _concluido:
		return
	luzes = _inicial.duplicate()
	historico.clear()
	_atualizar_ui()


## Estado serializavel (save/integracao), sem a UI.
func estado() -> Dictionary:
	return {
		"seed": seed_atual, "dificuldade": dificuldade_atual,
		"luzes": luzes.duplicate(), "inicial": _inicial.duplicate(),
		"solucao": solucao.duplicate(),
		"historico": historico.duplicate(), "cliques": cliques,
		"tempo": tempo_decorrido, "prazo": prazo_restante,
		"pausado": esta_pausado, "prazo_avisado": _prazo_avisado,
		"concluido": _concluido,
	}


func restaurar(d: Dictionary) -> bool:
	if d.is_empty() or (d.get("luzes", []) as Array).size() != CASAS:
		return false
	if not _ui_pronta:
		_montar_ui()
	seed_atual = int(d.get("seed", 0))
	dificuldade_atual = clampi(int(d.get("dificuldade", 1)), 0,
		DIFICULDADES.size() - 1)
	luzes = (d["luzes"] as Array).duplicate()
	_inicial = (d.get("inicial", luzes) as Array).duplicate()
	solucao = (d.get("solucao", []) as Array).duplicate()
	historico = (d.get("historico", []) as Array).duplicate()
	cliques = int(d.get("cliques", 0))
	tempo_decorrido = float(d.get("tempo", 0.0))
	prazo_restante = float(d.get("prazo", 0.0))
	_prazo_avisado = bool(d.get("prazo_avisado", false))
	_concluido = bool(d.get("concluido", false))
	esta_pausado = bool(d.get("pausado", false))
	esta_aberto = true
	visible = true
	_overlay_pausa.visible = esta_pausado
	set_process(true)
	_atualizar_ui()
	return true


func _concluir() -> void:
	_concluido = true
	var resultado := {
		"pagamento_sugerido": PAGAMENTO_SUGERIDO,
		"estresse_sugerido": ESTRESSE_CONCLUIR,
		"cliques": cliques,
		"tempo_seg": tempo_decorrido,
		"dentro_do_prazo": not _prazo_avisado,
		"seed": seed_atual,
		"dificuldade": dificuldade_atual,
	}
	fechar()
	concluido.emit(resultado)


func _process(delta: float) -> void:
	if not esta_aberto or esta_pausado or _concluido:
		return
	tempo_decorrido += delta
	_pulso += delta
	if _titulo:
		# pulso suave no titulo: le como urgencia, sem piscar
		var a := 0.82 + 0.18 * sin(_pulso * 4.0)
		_titulo.modulate = Color(1, 1, 1, a)
	if prazo_restante > 0.0:
		prazo_restante = maxf(0.0, prazo_restante - delta)
		if prazo_restante <= 0.0 and not _prazo_avisado:
			_prazo_avisado = true
			_atualizar_ui()
			prazo_estourado.emit()  # suave: continua jogavel
		elif _barra:
			_barra.value = prazo_restante


func _unhandled_input(event: InputEvent) -> void:
	if not esta_aberto or not visible:
		return
	if event is InputEventKey and event.pressed \
			and not event.echo:
		var codigo := (event as InputEventKey).keycode
		if codigo == KEY_Z:
			desfazer()
			get_viewport().set_input_as_handled()


# ---------- UI 2D (construida por codigo, 0 tris) ----------

func _estilo(cor: Color, raio: int = 12) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = cor
	e.set_corner_radius_all(raio)
	e.set_border_width_all(2)
	e.border_color = cor.darkened(0.18)
	e.content_margin_left = 16
	e.content_margin_right = 16
	e.content_margin_top = 12
	e.content_margin_bottom = 12
	return e


func _rotulo(texto: String, tamanho: int,
		cor: Color = COR_TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _botao_acao(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(132, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", COR_TEXTO)
	b.add_theme_stylebox_override("normal", _estilo(COR_BOTAO))
	b.add_theme_stylebox_override("hover",
		_estilo(COR_BOTAO.lightened(0.06)))
	b.add_theme_stylebox_override("pressed",
		_estilo(COR_BOTAO.darkened(0.08)))
	b.add_theme_stylebox_override("disabled",
		_estilo(COR_BOTAO.darkened(0.12)))
	return b


func _montar_ui() -> void:
	if _ui_pronta:
		return
	_ui_pronta = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var fundo := ColorRect.new()
	fundo.color = COR_FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(COR_PAINEL, 20))
	centro.add_child(painel)

	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	painel.add_child(caixa)

	_titulo = _rotulo("⚠ TRABALHO URGENTE", 30, COR_URGENTE)
	caixa.add_child(_titulo)
	caixa.add_child(_rotulo(
		"Cliente esperando: apague todas as luzes — tocar numa "
		+ "luz inverte ela e as vizinhas.", 19))

	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(420, 18)
	_barra.show_percentage = false
	_barra.add_theme_stylebox_override("background",
		_estilo(Color(0.90, 0.86, 0.82), 8))
	_barra.add_theme_stylebox_override("fill",
		_estilo(COR_URGENTE, 8))
	caixa.add_child(_barra)

	_info = _rotulo("", 17)
	caixa.add_child(_info)

	var grade := GridContainer.new()
	grade.columns = COLUNAS
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caixa.add_child(grade)
	for i in CASAS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(84, 84)
		b.add_theme_font_size_override("font_size", 34)
		var indice := i
		b.pressed.connect(func() -> void: clicar(indice))
		grade.add_child(b)
		_botoes.append(b)

	var acoes := HBoxContainer.new()
	acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	acoes.add_theme_constant_override("separation", 10)
	caixa.add_child(acoes)
	_btn_desfazer = _botao_acao("↩ Desfazer")
	_btn_desfazer.pressed.connect(desfazer)
	acoes.add_child(_btn_desfazer)
	var btn_reiniciar := _botao_acao("Recomeçar")
	btn_reiniciar.pressed.connect(reiniciar)
	acoes.add_child(btn_reiniciar)
	var btn_depois := _botao_acao("Deixar pra depois")
	btn_depois.custom_minimum_size = Vector2(190, 52)
	btn_depois.pressed.connect(func() -> void: cancelar("depois"))
	acoes.add_child(btn_depois)

	caixa.add_child(_rotulo(
		"Desfazer sempre pode (Z) · sem game over: "
		+ "estourar o prazo só estressa um pouco.", 15,
		COR_TEXTO.lightened(0.25)))

	# overlay de pausa (filho chamou): cobre o painel
	_overlay_pausa = PanelContainer.new()
	_overlay_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_pausa.add_theme_stylebox_override("panel",
		_estilo(Color(0.99, 0.95, 0.90, 0.96), 0))
	_overlay_pausa.visible = false
	add_child(_overlay_pausa)
	var centro_pausa := CenterContainer.new()
	_overlay_pausa.add_child(centro_pausa)
	var caixa_pausa := VBoxContainer.new()
	caixa_pausa.add_theme_constant_override("separation", 14)
	centro_pausa.add_child(caixa_pausa)
	_texto_pausa = _rotulo("Pausado.", 24)
	caixa_pausa.add_child(_texto_pausa)
	var btn_voltar := _botao_acao("Voltar ao trabalho")
	btn_voltar.custom_minimum_size = Vector2(240, 60)
	btn_voltar.pressed.connect(retomar)
	caixa_pausa.add_child(btn_voltar)


func _atualizar_ui() -> void:
	if not _ui_pronta:
		return
	var acesas := 0
	for i in CASAS:
		var acesa := i < luzes.size() and bool(luzes[i])
		if acesa:
			acesas += 1
		var b := _botoes[i] as Button
		b.text = "●" if acesa else "○"
		var cor := COR_ACESA if acesa else COR_APAGADA
		b.add_theme_color_override("font_color",
			COR_TEXTO if acesa else Color.WHITE)
		b.add_theme_stylebox_override("normal", _estilo(cor, 16))
		b.add_theme_stylebox_override("hover",
			_estilo(cor.lightened(0.07), 16))
		b.add_theme_stylebox_override("pressed",
			_estilo(cor.darkened(0.10), 16))
	_info.text = "%d luz(es) acesa(s) · %d clique(s)%s" % [
		acesas, cliques,
		" · prazo estourou, mas dá pra terminar" \
			if _prazo_avisado else ""]
	_btn_desfazer.disabled = historico.is_empty()
	if _barra:
		_barra.max_value = float(
			DIFICULDADES[dificuldade_atual]["prazo"])
		_barra.value = prazo_restante
