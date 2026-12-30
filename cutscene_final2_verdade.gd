extends Node3D
## Lista 4 T5.0 — cutscene do Final 2: a verdade vem a
## tona (IDEIA DEFINIDA do Lukas, 2026-12-28). Amarra
## T5.1-T5.4 e T5.6 numa cena so, nesta ordem:
##   dois policiais prendem -> ela nega ("nao eu nao fiz
##   nada", fala exata do Lukas, unica fala da cena) ->
##   o jogador vira p/ a sala -> filho como cadaver na
##   sala (revelacao, sem gore) -> casa colapsa de
##   imediato e a prisao mostra a realidade a 100% ->
##   folha de jornal -> policiais conduzem a mae e a
##   imagem escurece. Sem explicacao verbal extra, sem
##   Game Over, sem estatistica, sem HUD de pistas.
## A cena mostra, nao explica: causa/confissao so
## aparecem como texto do jornal (manchete do Lukas,
## 2026-12-29, N12); nenhuma fala nova entra aqui.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T2.8/T4.2): nada dispara sozinho. Quem decide que a
## escalada financeira (T3.2) ou de trabalho (T3.3)
## cruzou o irreversivel e o supervisor, que confirma no
## ctx "gatilho_confirmado" (+ "origem": "conta" ou
## "trabalho", so p/ registro) — este modulo nao le
## conta, prazo nem calendario; final nao vem de data,
## de domingo nem de sorteio. A/B dev usa "dev_forcar".
##
## O QUE E HOOK/PLACEHOLDER (honesto, T5.1-T5.6 fecham):
## - T5.1 policiais: visita_evento.gd hoje encena 1 NPC
##   por vez e policial NAO entra (conversa na porta).
##   Aqui os dois corpos (policial_m/policial_f do
##   elenco) entram por ctx "policiais" [Node3D, Node3D]
##   e sao interpolados em linha reta porta -> flancos
##   da mae. Rota andando sem travar em porta/movel,
##   varredura K2 e desempenho com 2 NPCs sao T5.1.
##   Sem os nos, sai o sinal policiais_pedido e o estado
##   final registra policiais_confirmados=false.
## - T5.2 negacao: texto exato e tempo estao aqui; voz
##   (se houver) e expressao final sao aprovacao do
##   Lukas. Atlas da mae nao tem celula de desespero:
##   usa "triste" -> "exausta", como o T4.2.
## - T5.3 virada/revelacao: ctx "filho" some no disparo
##   (troca fora de vista) e na virada o hook
##   "ao_revelar_filho" (Callable) faz a troca de
##   pose/textura; ctx "filho_revelacao" (Node3D), se
##   dado, e quem aparece na sala. Sem hook/no, o filho
##   reaparece como esta — placeholder, nao e o cadaver
##   encenado. Enquadramento final e aprovacao
##   especifica do Lukas: A/B preparado via ctx
##   "enquadramento" ("A" camera vira com o jogador,
##   "B" corte seco p/ a sala no instante da troca),
##   nenhum dos dois cravado; "A" e so o padrao dev.
## - T5.4 jornal: manchete definida pelo Lukas
##   (2026-12-29, N12; JORNAL_MANCHETE + JORNAL_APOIO,
##   espelho de folha_jornal_final2.gd, dono da folha
##   em campanha). Sem modulo externo, o papel interno
##   abaixo mostra o mesmo texto; ctx "jornal_textura"
##   (Texture2D) troca o papel desenhado pelo PNG 2D.
## - T5.6 prisao 100% + texturas mae/crianca: NENHUM
##   modulo atual aplica 100% — destruicao_texturas.gd
##   tem FINAL_APROVADO=false (faixa maxima inalcancavel)
##   e casa_destruida_final1.gd clampa em 0,97 (nunca
##   1,0, de proposito: 100% e so da prisao). Por isso
##   aqui sao hooks: "ao_aplicar_prisao_100"
##   (Callable(intensidade=1.0) -> bool) chamado UMA
##   vez, de imediato apos a revelacao (colapso
##   imediato, nao gradual), e "ao_aplicar_revelacao"
##   (Callable(mae, filho) -> bool) na troca. Sem hook,
##   o pedido fica registrado e confirmado=false: a
##   cena nao finge que a casa chegou a 100%.
##
## Lente (T1.4) no maximo da revelacao em diante: ctx
## "lente" opcional, dirigida com estresse 100 e
## contexto vazio em subpassos de 0,25 s (padrao T4.2);
## intensidade 0 dela e respeitada. Supervisor nao
## chama o tick proprio da lente durante a cena.
##
## Pulavel a qualquer momento (pular() ou input apos
## 1 s): pular dispara os hooks que faltam, NA ORDEM
## (policiais -> revelacao -> prisao 100% -> jornal),
## leva lente/preto ao teto e aplica O MESMO estado
## final do fim natural (salvo "pulada" e
## "fala_exibida": quem pula antes da negacao nao ve a
## fala, mas o registro do roteiro e o estado final nao
## mudam). A tela fica preta depois do terminou: frase
## de ausencia/menu/save sao T5.5/T6.4, que chamam
## encerrar() ao sair. cancelar() durante a cena e
## RECUSADO (final nao se cancela nem ressuscita).
##
## CONTRATO P/ T5.5 (fechar no meio nao ressuscita,
## T0.4): este modulo nao salva nada. comecou sai no
## disparo, ANTES do 1o frame, e estado_para_saida()
## devolve o registro persistivel com a frase exata
## "mainha nao esta mais aqui" (com acentos, ver
## FRASE_AUSENCIA). A T5.5 grava no comecou e de novo
## no terminou; fechar no meio reabre no menu com a
## frase, nunca retoma a rotina nem repete a cena.
##
## Deterministico, sem RNG, sem depender de FPS: roteiro
## puro amostra_em(t); relogio acumula delta real com
## teto de 1 s/tick; fases/cues cruzados num tick grande
## saem todos, em ordem. Custo: inativo 0 draw/0
## _process; ativo <= 3 draws proprios (fala, papel do
## jornal, preto) + aritmetica. Policiais/casa/lente
## sao dos modulos donos.
##
## Fiacao do supervisor (quando o Lukas aprovar):
##   const Final2 := preload(
##       "res://cutscene_final2_verdade.gd")
##   _final2 = Final2.criar(self)
##   _final2.comecou.connect(_gravar_final_no_save) # T5.5
##   _final2.terminou.connect(_saida_final2)        # T5.5
##   var ok = _final2.disparar({
##       "gatilho_confirmado": true, "origem": "conta",
##       "final_ativo": outro_final, "cena_ativa": ...,
##       "mae": _jogador, "camera": _camera,
##       "lente": _lente, "filho": _filho,
##       "policiais": [_policial_m, _policial_f],
##       "ao_revelar_filho": ...,          # T5.3/T5.6
##       "ao_aplicar_revelacao": ...,      # T5.6
##       "ao_aplicar_prisao_100": ...,     # T5.6
##       "jornal_textura": ...,            # T5.4
##       "enquadramento": "A"})            # A/B Lukas

signal comecou
signal terminou(pulada: bool)
signal fase_mudou(fase: String)
signal fala(quem: String, texto: String)
signal policiais_pedido
signal revelacao_pedida
signal prisao_100_pedida
signal jornal_pedido

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar A/B e a
## fiacao T5.1-T5.6 existir. A/B dev usa "dev_forcar".
const CAMPANHA_APROVADO := true

## Unica fala da cena, texto exato definido pelo Lukas.
const FALA_NEGACAO := "não eu não fiz nada"
## Frase de ausencia (T6.4/T5.5), so p/ o registro.
const FRASE_AUSENCIA := "mainha não está mais aqui"
## Manchete do jornal (T5.4): texto exato do Lukas
## (2026-12-29, N12), espelho de folha_jornal_final2.gd.
const JORNAL_MANCHETE := "MULHER É PRESA POR MATAR MARIDO E FILHO ENVENENADOS!"
const JORNAL_APOIO := "Ao ser abordada nega o fato, mas é confrontada pelo delegado e confessa."
const JORNAL_MANCHETE_DEFINIDA := true
const POLICIAIS_IDS := ["policial_m", "policial_f"]
## Intensidade da prisao: 100% so neste cenario (T5.6).
const INTENSIDADE_PRISAO := 1.0

## Roteiro (segundos, deterministico), total 28 s:
## policiais entram e flanqueiam -> negacao -> virada
## p/ a sala (troca no meio, fora de vista) ->
## revelacao segurada c/ colapso imediato 100% ->
## jornal -> conducao p/ a porta e preto total.
const DURACAO := 28.0
const FASES := [
    {"id": "policiais", "ini": 0.0, "fim": 5.0},
    {"id": "negacao", "ini": 5.0, "fim": 9.0},
    {"id": "virada_sala", "ini": 9.0, "fim": 13.0},
    {"id": "revelacao", "ini": 13.0, "fim": 18.0},
    {"id": "jornal", "ini": 18.0, "fim": 24.0},
    {"id": "prisao_fecho", "ini": 24.0, "fim": 28.0},
]
const FALA_T := 5.5
const FALA_DURACAO := 3.5
## Instante da troca/revelacao: meio da virada (camera
## de costas p/ a sala no A; corte no B) e inicio do
## colapso imediato 100% logo em seguida.
const REVELACAO_T := 11.0
const PRISAO_100_T := 11.6
const JORNAL_T := 18.0
const ESCURECER_INICIO := 24.5
const PULAR_GRACA := 1.0
const DELTA_TETO := 1.0
## Camadas: fala/jornal abaixo do preto (9, padrao
## T4.2), acima da lente (2) e da HUD (4).
const LAYER_CENA := 8
const LAYER_PRETO := 9
## Marcas padrao (planta real: porta_dentro/hall a
## oeste, sala_centro a leste — rota_condominio.gd).
## Supervisor pode passar marcas proprias no ctx;
## posicao final aprovada e encenacao T5.1/T5.3.
const PORTA := Vector3(0.32, 0.0, -1.05)
const SALA_CENTRO := Vector3(2.55, 0.0, -1.75)
const FLANCO_DIST := 0.85  # policiais ao lado da mae

var _ativo := false
var _manual := false
var _t := 0.0
var _fase := ""
var _origem := ""
var _enquadramento := "A"
var _mae: Node3D
var _camera: Camera3D
var _lente: Node
var _filho: Node3D
var _filho_revelacao: Node3D
var _policiais: Array = []
var _hooks := {}
var _aceitar_input := true
var _mae_pos_antes := Vector3.ZERO
var _mae_rot_antes := Vector3.ZERO
var _cam_transform_antes := Transform3D.IDENTITY
var _cam_fov_antes := 70.0
var _expressao_antes := ""
var _expressao_atual := ""
var _pos_antes := {}       # no -> posicao antes da cena
var _vis_antes := {}       # no -> visible antes da cena
var _cam_porta := Vector3.ZERO
var _alvo_porta := Vector3.ZERO
var _cam_sala := Vector3.ZERO
var _alvo_sala := Vector3.ZERO
var _fala_emitida := false
var _pedidos := {}         # cue -> true (uma vez so)
var _confirmados := {}     # cue -> bool do hook/no
var _fala_label: Label
var _jornal_rect: ColorRect
var _jornal_label: Label
var _jornal_tex_rect: TextureRect
var _preto: CanvasLayer
var _quad_preto: ColorRect
var _estado_final := {"pronto": false}
var _concluindo := false
# Modulos externos (T5.1-T5.4 fiados pela logica):
# policiais/negacao/jornal/virada sao donos da propria
# encenacao; aqui so o relogio/cues/camera/preto. Sem
# externos, vale o placeholder interno (check isolado).
var _externos := false
var _conducao_pedida := false


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node) -> Node:
    var cena = load(
        "res://cutscene_final2_verdade.gd").new()
    cena.name = "CutsceneFinal2Verdade"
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
    set_process(false)
    set_process_unhandled_input(false)
    var camada := CanvasLayer.new()
    camada.name = "CenaFinal2"
    camada.layer = LAYER_CENA
    add_child(camada)
    _fala_label = Label.new()
    _fala_label.name = "FalaNegacao"
    _fala_label.text = FALA_NEGACAO
    _fala_label.set_anchors_preset(
        Control.PRESET_CENTER_BOTTOM)
    _fala_label.position = Vector2(-300, -120)
    _fala_label.size = Vector2(600, 60)
    _fala_label.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _fala_label.add_theme_font_size_override(
        "font_size", 36)
    _fala_label.add_theme_color_override(
        "font_color", Color(1, 1, 1))
    _fala_label.add_theme_color_override(
        "font_shadow_color", Color(0, 0, 0, 0.9))
    _fala_label.add_theme_constant_override(
        "shadow_offset_x", 2)
    _fala_label.add_theme_constant_override(
        "shadow_offset_y", 2)
    _fala_label.visible = false
    camada.add_child(_fala_label)
    # folha de jornal: papel desenhado + manchete do
    # Lukas, ou PNG via ctx (T5.4; em campanha quem
    # desenha e folha_jornal_final2.gd)
    _jornal_rect = ColorRect.new()
    _jornal_rect.name = "FolhaJornal"
    _jornal_rect.color = Color(0.92, 0.90, 0.84, 1)
    _jornal_rect.set_anchors_preset(
        Control.PRESET_CENTER)
    _jornal_rect.position = Vector2(-320, -210)
    _jornal_rect.size = Vector2(640, 420)
    _jornal_rect.mouse_filter = \
        Control.MOUSE_FILTER_IGNORE
    _jornal_rect.visible = false
    camada.add_child(_jornal_rect)
    _jornal_label = Label.new()
    _jornal_label.name = "Manchete"
    _jornal_label.text = JORNAL_MANCHETE \
        + "\n\n" + JORNAL_APOIO
    _jornal_label.set_anchors_preset(
        Control.PRESET_FULL_RECT)
    _jornal_label.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _jornal_label.vertical_alignment = \
        VERTICAL_ALIGNMENT_CENTER
    _jornal_label.autowrap_mode = \
        TextServer.AUTOWRAP_WORD_SMART
    _jornal_label.add_theme_font_size_override(
        "font_size", 32)
    _jornal_label.add_theme_color_override(
        "font_color", Color(0.15, 0.15, 0.15))
    _jornal_rect.add_child(_jornal_label)
    _jornal_tex_rect = TextureRect.new()
    _jornal_tex_rect.name = "JornalPNG"
    _jornal_tex_rect.set_anchors_preset(
        Control.PRESET_CENTER)
    _jornal_tex_rect.position = Vector2(-320, -210)
    _jornal_tex_rect.size = Vector2(640, 420)
    _jornal_tex_rect.expand_mode = \
        TextureRect.EXPAND_IGNORE_SIZE
    _jornal_tex_rect.stretch_mode = \
        TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _jornal_tex_rect.mouse_filter = \
        Control.MOUSE_FILTER_IGNORE
    _jornal_tex_rect.visible = false
    camada.add_child(_jornal_tex_rect)
    _preto = CanvasLayer.new()
    _preto.name = "PretoFinal2"
    _preto.layer = LAYER_PRETO
    _quad_preto = ColorRect.new()
    _quad_preto.name = "QuadPreto"
    _quad_preto.color = Color(0, 0, 0, 0)
    _quad_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
    _quad_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _quad_preto.visible = false
    _preto.add_child(_quad_preto)
    add_child(_preto)


# ---------- gate de disparo (puro) ----------

## "" se pode disparar; senao o motivo. Origem valida
## (conta/trabalho, T3.2/T3.3) e exigida p/ o registro
## nao nascer ambiguo — quem confirma e o supervisor.
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("final_ativo", false)):
        return "final_ativo"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    if bool(ctx.get("ja_terminou", false)):
        return "ja_terminou"
    if not bool(ctx.get("gatilho_confirmado", false)):
        return "gatilho_nao_confirmado"
    if String(ctx.get("origem", "")) not in ["conta", "trabalho"]:
        return "origem_invalida"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_disparar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- ciclo de vida ----------

## Dispara se o gate deixar; false sem tocar em nada se
## bloqueado/ja rodando. No disparo: comecou (T5.5
## grava o registro JA), filho some p/ a troca fora de
## vista, policiais sao pedidos/posicionados na porta.
## Mae/camera/lente/nos sao opcionais (sem eles e
## roteiro+estado, p/ check e encenacao do supervisor).
func disparar(ctx: Dictionary) -> bool:
    if _ativo or not pode_disparar(ctx):
        return false
    _origem = String(ctx.get("origem", ""))
    _enquadramento = "B" if String(
        ctx.get("enquadramento", "A")) == "B" else "A"
    _mae = ctx.get("mae") as Node3D
    _camera = ctx.get("camera") as Camera3D
    _lente = ctx.get("lente") as Node
    _filho = ctx.get("filho") as Node3D
    _filho_revelacao = ctx.get("filho_revelacao") as Node3D
    _policiais = []
    for no in ctx.get("policiais", []):
        if no is Node3D:
            _policiais.append(no)
    _hooks = {
        "ao_revelar_filho": ctx.get("ao_revelar_filho"),
        "ao_aplicar_revelacao": ctx.get(
            "ao_aplicar_revelacao"),
        "ao_aplicar_prisao_100": ctx.get(
            "ao_aplicar_prisao_100"),
        "ao_conduzir_policiais": ctx.get(
            "ao_conduzir_policiais"),
        "ao_sincronizar_cena": ctx.get(
            "ao_sincronizar_cena"),
    }
    _externos = bool(ctx.get("modulos_externos", false))
    _conducao_pedida = false
    _aceitar_input = bool(
        ctx.get("aceitar_input_pular", true))
    var mae_pos := _mae.global_position if _mae \
        else Vector3(1.2, 0, -1.4)
    _alvo_porta = ctx.get("alvo_porta",
        mae_pos + Vector3(0, 1.3, 0))
    _cam_porta = ctx.get("camera_porta",
        mae_pos + Vector3(-1.6, 1.55, 1.4))
    _alvo_sala = ctx.get("alvo_sala",
        SALA_CENTRO + Vector3(0, 0.45, 0))
    _cam_sala = ctx.get("camera_sala",
        mae_pos + Vector3(-0.4, 1.6, 1.2))
    _pos_antes.clear()
    _vis_antes.clear()
    if _mae:
        _mae_pos_antes = _mae.position
        _mae_rot_antes = _mae.rotation
        if _mae.has_method("expressao_atual"):
            _expressao_antes = String(_mae.expressao_atual())
    if _camera:
        _cam_transform_antes = _camera.global_transform
        _cam_fov_antes = _camera.fov
        _camera.current = true
    for no in _policiais:
        _pos_antes[no] = (no as Node3D).position
        _vis_antes[no] = (no as Node3D).visible
        (no as Node3D).visible = true
    # troca fora de vista: o filho da rotina some ja; o
    # que a virada mostra entra pelo hook/no da T5.3.
    # Com externos a virada ja encenou invisivel ANTES
    # do disparo (t=0) e e dona do flip: nao tocar.
    if _filho and not _externos:
        _pos_antes[_filho] = _filho.position
        _vis_antes[_filho] = _filho.visible
        _filho.visible = false
    if _filho_revelacao and not _externos:
        _pos_antes[_filho_revelacao] = \
            _filho_revelacao.position
        _vis_antes[_filho_revelacao] = \
            _filho_revelacao.visible
        _filho_revelacao.visible = false
    var textura = ctx.get("jornal_textura")
    if textura is Texture2D:
        _jornal_tex_rect.texture = textura
    else:
        _jornal_tex_rect.texture = null
    _t = 0.0
    _fase = ""
    _fala_emitida = false
    _pedidos.clear()
    _confirmados.clear()
    _expressao_atual = ""
    _estado_final = {"pronto": false}
    _ativo = true
    comecou.emit()  # T5.5 grava antes do 1o frame
    _pedir("policiais")
    _confirmados["policiais"] = _policiais.size() >= 2
    var conf_ext: Dictionary = ctx.get(
        "confirmados_externos", {})
    for chave in conf_ext:
        _confirmados[chave] = bool(conf_ext[chave])
    policiais_pedido.emit()
    _aplicar(amostra_em(0.0, _enquadramento))
    set_process(not _manual)
    set_process_unhandled_input(
        _aceitar_input and not _manual)
    return true


## Pula p/ o MESMO estado final: hooks faltantes
## disparam na ordem antes de concluir.
func pular() -> bool:
    if not _ativo:
        return false
    _concluir(true)
    return true


## Final nao se cancela nem ressuscita rotina.
func cancelar() -> bool:
    return false


## Teardown pos-terminou (T5.5/T6.4 ao ir p/ menu, ou
## reset dev): tira preto/fala/jornal e restaura
## camera/expressao/posicoes/visibilidade. Casa a 100%
## e texturas de revelacao sao dos donos (T5.6): quem
## aplicou restaura no reset da nova tentativa.
## Chamado com a cena rodando, nao faz nada.
func encerrar() -> void:
    if _ativo:
        return
    if _quad_preto:
        _quad_preto.color = Color(0, 0, 0, 0)
        _quad_preto.visible = false
    if _fala_label:
        _fala_label.visible = false
    if _jornal_rect:
        _jornal_rect.visible = false
    if _jornal_tex_rect:
        _jornal_tex_rect.visible = false
    for no in _vis_antes:
        if is_instance_valid(no):
            (no as Node3D).visible = _vis_antes[no]
            (no as Node3D).position = _pos_antes[no]
    _vis_antes.clear()
    _pos_antes.clear()
    if _mae and is_instance_valid(_mae):
        _mae.position = _mae_pos_antes
        _mae.rotation = _mae_rot_antes
        if _expressao_antes != "" \
                and _mae.has_method("set_expressao"):
            _mae.set_expressao(StringName(_expressao_antes))
    if _camera and is_instance_valid(_camera):
        _camera.global_transform = _cam_transform_antes
        _camera.fov = _cam_fov_antes
    _estado_final = {"pronto": false}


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


## Avanca pelo delta real (teto DELTA_TETO); lente so
## e dirigida da revelacao em diante (antes, a cena e
## "normal": o contraste e o ponto).
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    var dt := clampf(delta, 0.0, DELTA_TETO)
    if _t + dt >= REVELACAO_T:
        _dirigir_lente(dt)
    _t += dt
    if _t >= DURACAO:
        _concluir(false)
        return
    _sincronizar_externos()
    _aplicar(amostra_em(_t, _enquadramento))


func rodando() -> bool:
    return _ativo


func estado() -> Dictionary:
    var amostra := amostra_em(_t, _enquadramento) \
        if _ativo else {}
    return {
        "ativo": _ativo, "t": _t, "duracao": DURACAO,
        "fase": amostra.get("fase", _fase),
        "origem": _origem,
        "enquadramento": _enquadramento,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "fala_exibida": _fala_emitida,
        "pedidos": _pedidos.duplicate(),
        "confirmados": _confirmados.duplicate(),
        "escurecimento": amostra.get("escurecimento", 0.0),
        "draw_calls": _draws(),
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


## So depois do terminou (natural ou pulado, mesmo
## conteudo salvo "pulada"/"fala_exibida"): policiais
## prenderam, negacao no roteiro, revelacao feita,
## prisao 100% pedida, jornal mostrado, tela preta,
## tentativa encerrada, rotina NAO retomavel. Os
## *_confirmado dizem honestamente o que o hook/no
## real cumpriu (false = T5.1/T5.3/T5.6 ainda nao).
func estado_final() -> Dictionary:
    return _estado_final.duplicate()


## Registro persistivel p/ a T5.5 gravar no comecou e
## no terminou (T0.4). So tipos simples.
func estado_para_saida() -> Dictionary:
    return {
        "final": "verdade",
        "origem": _origem,
        "iniciado": _ativo or bool(_estado_final.get(
            "pronto", false)),
        "concluido": bool(_estado_final.get("pronto", false)),
        "tentativa_encerrada": true,
        "rotina_retomavel": false,
        "ressuscitar": false,
        "repetir_cena_ao_reabrir": false,
        "frase_ausencia": FRASE_AUSENCIA,
    }


func _draws() -> int:
    var n := 0
    if _fala_label and _fala_label.visible:
        n += 1
    if _jornal_rect and _jornal_rect.visible:
        n += 2  # papel + rotulo placeholder
    if _jornal_tex_rect and _jornal_tex_rect.visible:
        n += 1
    if _quad_preto and _quad_preto.visible:
        n += 1
    return n


func _pedir(cue: String) -> bool:
    if bool(_pedidos.get(cue, false)):
        return false
    _pedidos[cue] = true
    return true


## Cue da revelacao (T5.3+T5.6): hook da troca, no da
## revelacao aparece, textura mae/crianca por hook.
## Uma vez so, na ordem, mesmo ao pular.
func _disparar_revelacao() -> void:
    if not _pedir("revelacao"):
        return
    var hook = _hooks.get("ao_revelar_filho")
    var troca_ok := false
    if hook is Callable and (hook as Callable).is_valid():
        var retorno = (hook as Callable).call()
        troca_ok = retorno is bool and bool(retorno)
    if _filho_revelacao and not _externos:
        _filho_revelacao.visible = true
        troca_ok = true
    elif _filho and not _externos:
        # placeholder honesto: reaparece como esta;
        # pose/textura de cadaver sao T5.3/T5.6
        _filho.visible = true
    _confirmados["revelacao"] = troca_ok
    var hook_tex = _hooks.get("ao_aplicar_revelacao")
    var tex_ok := false
    if hook_tex is Callable \
            and (hook_tex as Callable).is_valid():
        var retorno_tex = (hook_tex as Callable).call(
            _mae, _filho_revelacao if _filho_revelacao
            else _filho)
        tex_ok = retorno_tex is bool and bool(retorno_tex)
    _confirmados["revelacao_texturas"] = tex_ok
    revelacao_pedida.emit()


## Cue da prisao 100% (T5.6): colapso imediato, uma
## vez, intensidade exatamente 1.0 — so neste cenario.
func _disparar_prisao_100() -> void:
    if not _pedir("prisao_100"):
        return
    var hook = _hooks.get("ao_aplicar_prisao_100")
    var ok := false
    if hook is Callable and (hook as Callable).is_valid():
        var retorno = (hook as Callable).call(
            INTENSIDADE_PRISAO)
        ok = retorno is bool and bool(retorno)
    _confirmados["prisao_100"] = ok
    prisao_100_pedida.emit()


func _disparar_jornal() -> void:
    if not _pedir("jornal"):
        return
    if not _externos:
        _confirmados["jornal"] = \
            _jornal_tex_rect.texture != null
    # com externos, confirmado veio da logica (modulo
    # T5.4 disparado com a manchete do Lukas)
    jornal_pedido.emit()


## Negacao/jornal/virada seguem o relogio da cena;
## conducao dos policiais entra no fecho (24 s).
func _sincronizar_externos() -> void:
    if not _externos:
        return
    var hook = _hooks.get("ao_sincronizar_cena")
    if hook is Callable and (hook as Callable).is_valid():
        (hook as Callable).call(_t)
    if _t >= 24.0 and not _conducao_pedida \
            and not _concluindo:
        _conducao_pedida = true
        var conduzir = _hooks.get("ao_conduzir_policiais")
        if conduzir is Callable \
                and (conduzir as Callable).is_valid():
            _confirmados["conducao"] = bool(
                (conduzir as Callable).call())


func _concluir(pulada: bool) -> void:
    # pular nao perde estado: cues faltantes na ordem
    if _pedir("policiais"):
        _confirmados["policiais"] = _policiais.size() >= 2
        policiais_pedido.emit()
    _disparar_revelacao()
    _disparar_prisao_100()
    _disparar_jornal()
    _t = DURACAO
    _concluindo = true
    _sincronizar_externos()  # modulos fecham no mesmo fim
    _aplicar(amostra_em(DURACAO, _enquadramento))
    _concluindo = false
    _levar_lente_ao_teto()
    _ativo = false
    set_process(false)
    set_process_unhandled_input(false)
    var lente_max := false
    var lente_intensidade := -1.0
    if _lente and _lente.has_method("estado"):
        var est: Dictionary = _lente.estado()
        lente_max = float(est.get("forca", 0.0)) >= 0.99
        lente_intensidade = float(
            est.get("intensidade", -1.0))
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "final": "verdade", "origem": _origem,
        "enquadramento": _enquadramento,
        "policiais_ids": POLICIAIS_IDS.duplicate(),
        "policiais_confirmados":
            bool(_confirmados.get("policiais", false)),
        "negacao_no_roteiro": true,
        "fala_exibida": _fala_emitida,
        "fala_texto": FALA_NEGACAO,
        "revelacao_pedida": true,
        "revelacao_confirmada":
            bool(_confirmados.get("revelacao", false)),
        "revelacao_texturas_confirmadas": bool(
            _confirmados.get("revelacao_texturas", false)),
        "prisao_100_pedida": true,
        "prisao_intensidade": INTENSIDADE_PRISAO,
        "prisao_100_confirmada":
            bool(_confirmados.get("prisao_100", false)),
        "jornal_mostrado": true,
        "jornal_placeholder": false,
        "jornal_confirmado": bool(
            _confirmados.get("jornal", false)),
        "manchete": JORNAL_MANCHETE,
        "manchete_apoio": JORNAL_APOIO,
        "manchete_definida": JORNAL_MANCHETE_DEFINIDA,
        "negacao_confirmada": bool(
            _confirmados.get("negacao", false)),
        "virada_confirmada": bool(
            _confirmados.get("virada", false)),
        "conducao_confirmada": bool(
            _confirmados.get("conducao", false)),
        "modulos_externos": _externos,
        "lente_no_maximo": lente_max,
        "lente_intensidade": lente_intensidade,
        "tela_preta": true, "escurecimento": 1.0,
        "tentativa_encerrada": true,
        "rotina_retomavel": false,
        "frase_ausencia": FRASE_AUSENCIA,
        "game_over_exibido": false,
        "estatistica_exibida": false,
        "fala_explicativa_extra": false,
        # causa/confissao: so o texto do Lukas no
        # jornal; a cena nao explica alem dele
        "causa_canonizada": JORNAL_MANCHETE_DEFINIDA,
    }
    terminou.emit(pulada)


func _aplicar(amostra: Dictionary) -> void:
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
    # cues cruzados num tick grande: todos, em ordem
    if not _concluindo:
        if not _fala_emitida and _t >= FALA_T:
            _fala_emitida = true
            fala.emit("mae", FALA_NEGACAO)
        if _t >= REVELACAO_T:
            _disparar_revelacao()
        if _t >= PRISAO_100_T:
            _disparar_prisao_100()
        if _t >= JORNAL_T:
            _disparar_jornal()
    if _fala_label:
        # legenda da negacao e do modulo T5.2 quando
        # externo (uma dona so, sem legenda dupla)
        _fala_label.visible = bool(amostra["fala_visivel"]) \
            and not _externos
    var jornal_visivel := bool(amostra["jornal_visivel"]) \
        and not _externos
    if _jornal_tex_rect and _jornal_tex_rect.texture:
        _jornal_tex_rect.visible = jornal_visivel
        if _jornal_rect:
            _jornal_rect.visible = false
    elif _jornal_rect:
        _jornal_rect.visible = jornal_visivel
    # policiais: porta -> flancos da mae (linha reta,
    # placeholder T5.1); no fecho acompanham a conducao
    var mae_base := _mae_pos_antes if _mae \
        else Vector3(1.2, 0, -1.4)
    var conducao := float(amostra["conducao"])
    var mae_pos := mae_base.lerp(
        Vector3(PORTA.x, mae_base.y, PORTA.z), conducao)
    if _mae and is_instance_valid(_mae):
        if _externos and conducao > 0.0:
            # policiais conduzem a mae pela rota deles;
            # aqui so o tremor sobre a posicao real
            _mae.position.y = mae_base.y \
                + float(amostra["mae_tremor_y"])
        else:
            _mae.position = mae_pos + Vector3(
                0, float(amostra["mae_tremor_y"]), 0)
        var expressao := String(amostra["mae_expressao"])
        if expressao != _expressao_atual \
                and _mae.has_method("set_expressao"):
            if _mae.set_expressao(StringName(expressao)):
                _expressao_atual = expressao
    var entrada := float(amostra["policiais_entrada"])
    # com externos os policiais andam pela rota deles
    # (T5.1); interpolar aqui disputava a posicao e
    # travava os dois (visto no --teste-terror-a)
    for i in (_policiais.size() if not _externos else 0):
        var no := _policiais[i] as Node3D
        if not is_instance_valid(no):
            continue
        var lado := -1.0 if i == 0 else 1.0
        var flanco := mae_pos + Vector3(
            lado * FLANCO_DIST, 0, 0.25)
        var inicio := Vector3(PORTA.x + lado * 0.45,
            flanco.y, PORTA.z)
        no.position = inicio.lerp(flanco, entrada)
        var alvo := mae_pos + Vector3(0, 1.2, 0)
        if no.position.distance_to(alvo) > 0.05:
            no.look_at(alvo, Vector3.UP)
    if _mae and is_instance_valid(_mae):
        # A3: modelo visivel durante a cena inteira
        var modelo = _mae.get("modelo")
        if modelo is Node3D:
            (modelo as Node3D).visible = true
    if _camera and is_instance_valid(_camera):
        # A1: current/FOV reafirmados (prioridade 120)
        _camera.current = true
        _camera.fov = _cam_fov_antes
        var u := float(amostra["camera_virada"])
        _camera.global_position = \
            _cam_porta.lerp(_cam_sala, u)
        var alvo_cam := _alvo_porta.lerp(_alvo_sala, u)
        if _camera.global_position.distance_to(
                alvo_cam) > 0.01:
            _camera.look_at(alvo_cam, Vector3.UP)
    var escuro := float(amostra["escurecimento"])
    if _quad_preto:
        _quad_preto.color = Color(0, 0, 0, escuro)
        _quad_preto.visible = escuro > 0.001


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
    return "prisao_fecho"


## Amostra em t. enquadramento "A": camera_virada sobe
## suave 9->13 s (jogador vira p/ a sala); "B": 0 ate
## REVELACAO_T e 1 depois (corte seco na troca). Os
## dois sao A/B do Lukas; tempos/hooks nao mudam.
static func amostra_em(t: float,
        enquadramento := "A") -> Dictionary:
    var tc := clampf(t, 0.0, DURACAO)
    var entrada := _suave(tc / 4.5)
    var fala_visivel := tc >= FALA_T \
        and tc < FALA_T + FALA_DURACAO
    var virada: float
    if enquadramento == "B":
        virada = 1.0 if tc >= REVELACAO_T else 0.0
    else:
        virada = _suave((tc - 9.0) / 4.0)
    var revelado := tc >= REVELACAO_T
    var prisao := tc >= PRISAO_100_T
    var jornal_visivel := tc >= JORNAL_T and tc < 24.0
    var conducao := _suave((tc - 24.0) / 3.0)
    var escurecimento := _suave(
        (tc - ESCURECER_INICIO)
        / (DURACAO - ESCURECER_INICIO))
    var lente_alvo := _suave((tc - REVELACAO_T) / 2.5)
    # tremor de desespero na negacao, morre na revelacao
    var envelope := _suave((tc - FALA_T) / 0.8) \
        * (1.0 - _suave((tc - REVELACAO_T) / 2.0))
    var tremor := sin(tc * TAU * 2.3) * 0.009 * envelope
    return {
        "t": tc, "fase": fase_em(tc),
        "enquadramento": enquadramento,
        "policiais_entrada": entrada,
        "policiais_ids": POLICIAIS_IDS.duplicate(),
        "fala_visivel": fala_visivel,
        "fala_texto": FALA_NEGACAO if fala_visivel else "",
        "camera_virada": virada,
        "revelado": revelado,
        "prisao_100": prisao,
        "prisao_intensidade":
            INTENSIDADE_PRISAO if prisao else 0.0,
        "jornal_visivel": jornal_visivel,
        "jornal_placeholder": false,
        "conducao": conducao,
        "escurecimento": escurecimento,
        "lente_alvo": lente_alvo,
        "mae_expressao": "triste" if tc < REVELACAO_T
            else "exausta",
        "mae_tremor_y": tremor,
    }


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)
