extends Node
## Lista 4 T5.4 — folha de jornal do Final 2
## (encerramento por manchete, PNG 2D leve). Encenacao
## da janela 18-24 s da cutscene T5.0
## (cutscene_final2_verdade.gd): a folha entra, fica
## legivel e sai antes da conducao/preto (24-28 s).
## O jornal confirma uma realidade externa — existe
## mundo fora da casa e ele registrou o acontecimento —
## sem virar artigo explicativo: colunas sao barras
## abstratas ilegiveis, a "foto" e uma fachada generica
## desenhada (sem pessoa, sem marca real), e NENHUM
## texto alem de cabecalho generico + manchete + linha
## de apoio aparece. Sem gore, sem Game Over, sem
## estatistica. Frase de ausencia e T5.5/T6, nao daqui.
##
## MANCHETE DEFINIDA PELO LUKAS (2026-12-29, item N12):
## jornal popular simples inspirado no genero "jornal
## do povo" (cabecalho ficticio, nenhuma marca real),
## com o destaque exato dele em MANCHETE + APOIO abaixo
## (so capitalizacao de manchete). Causa/confissao sao
## texto dele no jornal — a cena em si continua sem
## explicar e a negacao exata "nao eu nao fiz nada"
## (T5.0/T5.2) nao muda. Arquitetura: PNG sem texto +
## texto desenhado por codigo nas zonas (autofit p/
## caber sem cortar em 720p e retrato mobile); ponto
## unico de troca segue MANCHETE/APOIO ou ctx
## "manchete"/"apoio" na fiacao, entao traduzir nao
## exige textura nova nem textura por idioma.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T5.0/T5.2): nada dispara sozinho. A/B dev usa
## "dev_forcar" no ctx, fora do save.
##
## INTENSIDADE (acessibilidade 1,0/0,5/0,0): escala so
## o movimento de entrada (subida + inclinacao leve).
## Intensidade 0 NAO apaga nem encurta o jornal — e
## encerramento, nao glitch: folha entra direta, opaca,
## reta, e fica a janela inteira. Fade de entrada/saida
## e o mesmo nas tres intensidades (ritmo da T5.0).
##
## INTEGRACAO (supervisor, quando o Lukas aprovar):
## um dono so na janela 18-24. Este modulo encena o
## overlay completo (fundo escuro + folha + manchete,
## 1 Control desenhando tudo) e cobre o placeholder
## que a T5.0 desenha sozinha; NAO passar
## "jornal_textura" p/ a T5.0 nesse caminho (a textura
## sozinha nao tem a manchete — o texto vive fora do
## PNG). Fiacao sugerida (relogio da T5.0 manda):
##   const Jornal := preload(
##       "res://folha_jornal_final2.gd")
##   _jornal = Jornal.criar(self)
##   # no disparo da T5.0:
##   _jornal.disparar({"dev_forcar": dev,
##       "intensidade": intensidade_acessibilidade})
##   # a cada tick da T5.0 (ou _process proprio):
##   _jornal.sincronizar(_final2.estado()["t"])
##   # pular da T5.0 chama tambem _jornal.pular();
##   # encerrar() ao sair p/ menu (T5.5).
## textura() expoe o PNG p/ quem so quer o papel.
##
## Deterministico, sem RNG: roteiro puro amostra_em.
## Custo: inativo 0 draw/0 _process; ativo 1 Control
## (fundo + textura + 3 textos no mesmo _draw) so na
## janela 18-24 s; fora dela some sem residuo.

signal comecou
signal jornal_mostrado
signal terminou(pulada: bool)

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar a
## manchete e o supervisor fiar na T5.0.
const CAMPANHA_APROVADO := true

## PONTO UNICO DO TEXTO. Destaque exato do Lukas
## (2026-12-29, N12), so com capitalizacao de manchete.
const MANCHETE := "MULHER É PRESA POR MATAR MARIDO E FILHO ENVENENADOS!"
const APOIO := "Ao ser abordada nega o fato, mas é confrontada pelo delegado e confessa."
const MANCHETE_DEFINIDA := true
## Cabecalho generico ficticio, substituivel no mesmo
## ponto (ctx "cabecalho"); nao e marca real.
const CABECALHO := "JORNAL DA MANHÃ"
const TEXTURA_CAMINHO := \
    "res://assets/jornal_final2_folha.png"
## Janela do jornal no relogio da T5.0 (28 s).
const JANELA_INICIO := 18.0
const JANELA_FIM := 24.0
const FADE_ENTRADA := 0.6   # 18,0-18,6 entra
const FADE_SAIDA := 0.6     # 23,4-24,0 sai
## Camada: mesma da cena T5.0 (8), acima da lente (2)
## e da HUD (4), abaixo do preto (9). O fundo escuro
## proprio cobre o placeholder da T5.0 (um dono so).
const LAYER_JORNAL := 8
const DELTA_TETO := 1.0
## Zonas de texto na folha (fracoes; espelham o
## gerador do PNG, que deixa essas areas vazias).
const CABECALHO_ZONA := Rect2(0.10, 0.022, 0.80, 0.085)
const MANCHETE_ZONA := Rect2(0.055, 0.155, 0.89, 0.330)
const APOIO_ZONA := Rect2(0.07, 0.505, 0.86, 0.100)
## Folha: proporcao do PNG e ocupacao maxima da tela.
const FOLHA_ASPECTO := 768.0 / 960.0
const FOLHA_ALTURA_MAX := 0.92  # fracao da altura
const FOLHA_LARGURA_MAX := 0.92  # fracao da largura


## Control unico: fundo + folha + textos num _draw so.
class FolhaControl:
    extends Control
    var textura: Texture2D
    var cabecalho := ""
    var manchete := ""
    var apoio := ""
    var opacidade := 0.0
    var subida_px := 0.0      # deslocamento da entrada
    var inclinacao_deg := 0.0
    var _fonte: Font
    var _fonte_forte: Font

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        # filho de CanvasLayer nao herda tamanho de
        # ancora: tamanho explicito do viewport + resize
        _ajustar_tamanho()
        get_tree().root.size_changed.connect(
            _ajustar_tamanho)

    func _ajustar_tamanho() -> void:
        size = get_viewport_rect().size
        queue_redraw()
        _fonte = get_theme_default_font()
        var variacao := FontVariation.new()
        variacao.base_font = _fonte
        variacao.variation_embolden = 0.7
        # condensado leve: cara de manchete popular sem
        # fonte nova no projeto (medicao acompanha)
        variacao.variation_transform = Transform2D(
            Vector2(0.82, 0.0), Vector2(0.0, 1.0),
            Vector2.ZERO)
        _fonte_forte = variacao

    ## Retangulo da folha p/ um tamanho de tela dado
    ## (puro, testavel): maior folha que cabe nas
    ## fracoes maximas, centrada. Retrato mobile e
    ## 720p paisagem saem da mesma conta.
    static func retangulo_folha(tela: Vector2) -> Rect2:
        var altura := tela.y * FOLHA_ALTURA_MAX
        var largura := altura * FOLHA_ASPECTO
        if largura > tela.x * FOLHA_LARGURA_MAX:
            largura = tela.x * FOLHA_LARGURA_MAX
            altura = largura / FOLHA_ASPECTO
        return Rect2((tela - Vector2(largura, altura)) / 2.0,
            Vector2(largura, altura))

    func _draw() -> void:
        if opacidade <= 0.001:
            return
        # fundo escuro: ruptura de contraste, cobre a
        # cena (e o placeholder da T5.0) sem residuo
        draw_rect(Rect2(Vector2.ZERO, size),
            Color(0.05, 0.04, 0.04, 0.78 * opacidade))
        var folha := retangulo_folha(size)
        folha.position.y += subida_px
        var centro := folha.get_center()
        draw_set_transform(centro,
            deg_to_rad(inclinacao_deg), Vector2.ONE)
        var local := Rect2(-folha.size / 2.0, folha.size)
        if textura:
            draw_texture_rect(textura, local, false,
                Color(1, 1, 1, opacidade))
        var tinta := Color(0.10, 0.09, 0.08, opacidade)
        _texto(cabecalho, CABECALHO_ZONA, local,
            Color(1, 1, 1, opacidade), folha.size.x * 0.078)
        _texto(manchete, MANCHETE_ZONA, local, tinta,
            folha.size.x * 0.125)
        _texto(apoio, APOIO_ZONA, local, tinta,
            folha.size.x * 0.047)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    func _texto(texto: String, zona: Rect2,
            folha: Rect2, cor: Color,
            tamanho: float) -> void:
        if texto == "" or _fonte_forte == null:
            return
        var caixa := Rect2(
            folha.position + zona.position * folha.size,
            zona.size * folha.size)
        var fonte_tam := int(clampf(tamanho, 14.0, 140.0))
        # autofit: encolhe ate o bloco caber na zona e
        # nenhuma palavra estourar a largura (manchete
        # longa nao corta nem invade foto/faixas)
        while fonte_tam > 12:
            var bloco := _fonte_forte \
                .get_multiline_string_size(texto,
                    HORIZONTAL_ALIGNMENT_CENTER,
                    caixa.size.x, fonte_tam)
            var palavra_max := 0.0
            for palavra in texto.split(" "):
                palavra_max = maxf(palavra_max,
                    _fonte_forte.get_string_size(palavra,
                        HORIZONTAL_ALIGNMENT_LEFT, -1,
                        fonte_tam).x)
            if bloco.y <= caixa.size.y \
                    and palavra_max <= caixa.size.x:
                break
            fonte_tam -= 2
        # centra verticalmente o bloco
        var linhas := _fonte_forte.get_multiline_string_size(
            texto, HORIZONTAL_ALIGNMENT_CENTER, caixa.size.x,
            fonte_tam)
        var y := caixa.position.y \
            + (caixa.size.y - linhas.y) / 2.0 \
            + _fonte_forte.get_ascent(fonte_tam)
        draw_multiline_string(_fonte_forte,
            Vector2(caixa.position.x, y), texto,
            HORIZONTAL_ALIGNMENT_CENTER, caixa.size.x,
            fonte_tam, -1, cor)


var _ativo := false
var _manual := false
var _ja_terminou := false
var _t := JANELA_INICIO
var _intensidade := 1.0
var _manchete := MANCHETE
var _apoio := APOIO
var _cabecalho := CABECALHO
var _mostrado := false
var _exibido_segundos := 0.0
var _ultimo_t := JANELA_INICIO
var _estado_final := {"pronto": false}
var _camada: CanvasLayer
var _folha: FolhaControl


## Cria, anexa ao pai (main) e devolve pronto, inativo.
static func criar(pai: Node) -> Node:
    var modulo = load(
        "res://folha_jornal_final2.gd").new()
    modulo.name = "FolhaJornalFinal2"
    pai.add_child(modulo)
    return modulo


## O papel (PNG sem texto) p/ fiacao alternativa.
static func textura() -> Texture2D:
    return load(TEXTURA_CAMINHO) as Texture2D


func _ready() -> void:
    # final roda com a arvore pausada pela leitura:
    # relogio da cena nao congela (inativo = sem _process,
    # pausa normal da rotina nao e afetada)
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process(false)
    _camada = CanvasLayer.new()
    _camada.name = "JornalFinal2"
    _camada.layer = LAYER_JORNAL
    add_child(_camada)
    _folha = FolhaControl.new()
    _folha.name = "Folha"
    # textura NAO carrega aqui: so no disparar, e sai
    # no concluir — zero VRAM residente na rotina
    _folha.visible = false
    _camada.add_child(_folha)


# ---------- gate de disparo (puro) ----------

static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("ja_terminou", false)):
        return "ja_terminou"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_disparar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- ciclo de vida ----------

## Dispara se o gate deixar; false sem tocar em nada
## se bloqueado/ja rodando. ctx: dev_forcar,
## intensidade (0/0,5/1), manchete/apoio/cabecalho (so texto
## aprovado pelo Lukas ou traducao dele).
func disparar(ctx: Dictionary) -> bool:
    if _ativo or _ja_terminou \
            or not pode_disparar(ctx):
        return false
    _intensidade = clampf(
        float(ctx.get("intensidade", 1.0)), 0.0, 1.0)
    _manchete = String(ctx.get("manchete", MANCHETE))
    _apoio = String(ctx.get("apoio", APOIO))
    _cabecalho = String(ctx.get("cabecalho", CABECALHO))
    _t = JANELA_INICIO
    _ultimo_t = JANELA_INICIO
    _mostrado = false
    _exibido_segundos = 0.0
    _estado_final = {"pronto": false}
    if _folha:
        _folha.textura = textura()
    _ativo = true
    comecou.emit()
    _aplicar(amostra_em(_t, _intensidade))
    set_process(not _manual)
    return true


## Relogio proprio (standalone/dev): avanca da janela.
func atualizar(delta: float) -> void:
    if not _ativo:
        return
    sincronizar(_t + clampf(delta, 0.0, DELTA_TETO))


## Relogio da T5.0 manda: sincroniza no t absoluto da
## cutscene. Antes de 18 espera escondido; em 24
## conclui e some sem residuo.
func sincronizar(t_cena: float) -> void:
    if not _ativo:
        return
    var alvo := clampf(t_cena, JANELA_INICIO, JANELA_FIM)
    if alvo > _ultimo_t:
        _exibido_segundos += alvo - _ultimo_t
    _ultimo_t = maxf(_ultimo_t, alvo)
    _t = alvo
    if _t >= JANELA_FIM:
        _concluir(false)
        return
    _aplicar(amostra_em(_t, _intensidade))


## Pula p/ o MESMO estado final do fim natural (salvo
## "pulada" e o tempo realmente exibido): o cue do
## jornal conta como disparado, como na T5.0.
func pular() -> bool:
    if not _ativo:
        return false
    _concluir(true)
    return true


## Final nao se cancela no meio da janela.
func cancelar() -> bool:
    return false


## Teardown pos-terminou (T5.5 ao ir p/ menu) ou reset
## dev: folha some, sem residuo, pronto p/ reusar so
## via reset explicito. Rodando, nao faz nada.
func encerrar() -> void:
    if _ativo:
        return
    if _folha:
        _folha.visible = false
        _folha.opacidade = 0.0
        _folha.queue_redraw()
    _estado_final = {"pronto": false}


func reset() -> void:
    if _ativo:
        return
    _ja_terminou = false
    encerrar()


func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)


func _process(delta: float) -> void:
    atualizar(delta)


func rodando() -> bool:
    return _ativo


func estado() -> Dictionary:
    var amostra := amostra_em(_t, _intensidade) \
        if _ativo else {}
    return {
        "ativo": _ativo, "t": _t,
        "janela": [JANELA_INICIO, JANELA_FIM],
        "intensidade": _intensidade,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "manchete": _manchete, "apoio": _apoio,
        "manchete_definida": MANCHETE_DEFINIDA,
        "visivel": bool(amostra.get("visivel", false)),
        "opacidade": amostra.get("opacidade", 0.0),
        "draw_calls": 1 if (_folha and _folha.visible)
            else 0,
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


## So depois do terminou (natural ou pulado, mesmo
## conteudo salvo "pulada"/"exibido_segundos").
func estado_final() -> Dictionary:
    return _estado_final.duplicate()


func _concluir(pulada: bool) -> void:
    if not _mostrado:
        _mostrado = true
        jornal_mostrado.emit()
    _t = JANELA_FIM
    _ativo = false
    _ja_terminou = true
    set_process(false)
    if _folha:
        _folha.visible = false
        _folha.opacidade = 0.0
        _folha.textura = null  # libera a VRAM da folha
        _folha.queue_redraw()
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "jornal_mostrado": true,
        "exibido_segundos": _exibido_segundos,
        "manchete": _manchete, "apoio": _apoio,
        "manchete_definida": MANCHETE_DEFINIDA,
        "placeholder": not MANCHETE_DEFINIDA,
        "intensidade": _intensidade,
        "artigo_explicativo": false,
        # causa/confissao: so o texto do Lukas na
        # folha; a cena nao explica alem do jornal
        "causa_canonizada": MANCHETE_DEFINIDA,
        "game_over_exibido": false,
        "estatistica_exibida": false,
        "residuo_visivel": false,
    }
    terminou.emit(pulada)


func _aplicar(amostra: Dictionary) -> void:
    if not _mostrado and bool(amostra["visivel"]):
        _mostrado = true
        jornal_mostrado.emit()
    if _folha == null:
        return
    _folha.cabecalho = _cabecalho
    _folha.manchete = _manchete
    _folha.apoio = _apoio
    _folha.opacidade = float(amostra["opacidade"])
    # subida em px depende da tela: fracao da altura
    var tela := get_viewport().get_visible_rect().size \
        if is_inside_tree() else Vector2(1280, 720)
    _folha.subida_px = float(amostra["subida_frac"]) * tela.y
    _folha.inclinacao_deg = float(amostra["inclinacao_deg"])
    _folha.visible = bool(amostra["visivel"])
    _folha.queue_redraw()


# ---------- roteiro puro e deterministico ----------

## Amostra no t absoluto da T5.0. Fora de 18-24:
## invisivel. Entrada 18,0-18,6 (fade + subida +
## inclinacao, movimento escalado pela intensidade;
## intensidade 0 = direto, opaco apos o fade, reto).
## Segurada opaca 18,6-23,4 em qualquer intensidade.
## Saida 23,4-24,0 (fade; preto da T5.0 vem 24,5).
static func amostra_em(t: float,
        intensidade := 1.0) -> Dictionary:
    var inten := clampf(intensidade, 0.0, 1.0)
    var visivel := t >= JANELA_INICIO and t < JANELA_FIM
    var entrada := _suave((t - JANELA_INICIO) / FADE_ENTRADA)
    var saida := 1.0 - _suave(
        (t - (JANELA_FIM - FADE_SAIDA)) / FADE_SAIDA)
    var opacidade := minf(entrada, saida) if visivel else 0.0
    return {
        "t": t, "visivel": visivel,
        "opacidade": opacidade,
        "manchete_visivel": visivel and opacidade > 0.5,
        "subida_frac": (1.0 - entrada) * 0.06 * inten,
        "inclinacao_deg": -1.1 * entrada * inten,
        "intensidade": inten,
    }


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)
