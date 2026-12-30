extends Node3D
## Lista 4 T5.3 — virada para a sala (Final 2). Depois
## da negacao (T5.2, janela 5-9 s da T5.0), o jogador
## se vira e o filho aparece como cadaver na sala, em
## ruptura visual com a rotina: deitado imovel no chao
## do corredor sofa x mesa de centro, onde ele nunca
## deita na rotina (soneca/cama sao outros lugares),
## olhos fechados, sem gore, sem fala nova, causa/
## motivacao NAO canonizadas (pena+medo, ambiguo; a
## mae acredita na realidade dela). Conteudo e
## enquadramento finais sao aprovacao especifica do
## Lukas: A/B abaixo e PROPOSTA, nenhum cravado.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T5.0/T5.1/T5.2): nada dispara sozinho; A/B dev usa
## "dev_forcar" no ctx, fora do save. Este modulo nao
## le escalada, conta, prazo nem calendario e nao
## salva nada (save/frase/menu sao T5.5/T6.4).
##
## TROCA FORA DE VISTA (o "pronto" da tarefa), em duas
## camadas provaveis:
## 1. Encencacao invisivel: no disparar (t=0 da T5.0,
##    camera ainda na porta) o filho REAL da rotina e
##    escondido e encenado invisivel no ponto da sala
##    (pose/posicao/expressao/textura-hook). Troca com
##    o no invisivel e fora de vista por construcao,
##    nao depende de frustum nem de movel no lugar.
## 2. Virar visivel so sem a camera ver o ponto: o
##    flip visible=false->true so acontece quando a
##    camera NAO ve o ponto (fora do frustum, ou
##    ocluso pelos oclusores AABB do ctx, ou angulo
##    > ANGULO_FORA_VISTA do eixo) — na trajetoria
##    proposta isso e t=9,0 (inicio da virada, sofa
##    oclui o corredor da camera da porta; sonda
##    2026-12-29) e a virada/corte REVELA o que ja
##    estava la, sem pop. Se a camera ja estiver
##    vendo o ponto (encenacao errada/dev), o flip
##    adia e so forca no corte/pular ou em t>=13,
##    registrado como "corte_forcado" — nunca finge
##    que foi fora de vista.
## Pular (T5.0) chega ao MESMO estado final: flip no
## corte do pular (tela preta/jornal cobrem), pose e
## registro identicos salvo "pulada"/"modo_troca".
##
## POSE SEM ASSET NOVO: reusa a animacao "deitar" que
## o filho.glb ja tem (dormir/soneca), congelada num
## instante (congelar_acao) = imovel, sem respiracao
## de loop, sem Zzz (escondido: Zzz leria "dormindo
## fofo", nao ruptura), piscar desligado, expressao
## "sonolento" (olhos quase fechados, celula existente
## do atlas dele) como PLACEHOLDER. A origem da
## deitar nasce na altura da cama (ossos a ~0,68 m
## com origem no chao, sonda 2026-12-29): a origem
## desce ALTURA_PISO p/ o corpo apoiar no piso.
## Cabeca p/ o norte (yaw PI): rosto perto da camera
## que termina ao norte do corredor. Reflexo do filho
## segue desligado por decisao do Lukas — este modulo
## nao mexe em espelho.
##
## TEXTURA DE REVELACAO = HOOK T5.6: a celula
## "crianca" do atlas_revelacao (T3.6,
## destruicao_texturas.revelacao_uv) e placeholder
## abstrato e a arte final e A/B do Lukas na T5.6.
## Este modulo NAO aplica textura de parede/tecido no
## corpo nem finge a final: chama ctx
## "ao_aplicar_textura_revelacao" (Callable(filho)
## -> bool) ainda com o filho invisivel; sem hook,
## textura_revelacao_confirmada=false e o placeholder
## honesto e pose+sonolento. Sem hook, cena nao finge.
##
## ENQUADRAMENTO A/B (proposta, mesmo ponto/pose):
## - "A" virada ampla (padrao dev): camera vira suave
##   9-13 s da porta p/ o norte do corredor e termina
##   ampla, sala inteira no quadro, corpo no centro
##   do corredor. ATENCAO: a camera_sala padrao da
##   T5.0 (hall, 1,6 m) NAO le o corpo — o sofa tampa
##   o corredor (captura sonda 2026-12-29); supervisor
##   passa camera_sala/alvo_sala de marcas("A") a T5.0.
## - "B" corte fechado: corte seco em 11,0 s (T5.0
##   enquadramento "B") p/ camera baixa ao norte,
##   perto da cabeca, corpo enchendo o quadro.
## Intensidade reduzivel (1,0/0,5/0,0) NAO apaga nem
## suaviza a revelacao: ela e o fato do final, nao um
## efeito. Pose, ponto e leitura sao identicos nas
## tres; o que a intensidade governa (lente/tremor) e
## da T5.0/T5.2, nao daqui. Este modulo nao tem
## efeito proprio p/ desligar — 0 draws proprios.
##
## FIACAO (supervisor, quando o Lukas aprovar):
##   const Virada := preload(
##       "res://virada_sala_final2.gd")
##   _virada = Virada.criar(self)
##   var marcas = Virada.marcas("A")  # ou "B"
##   # no disparo da T5.0, ANTES dela:
##   _virada.disparar({"dev_forcar": dev,
##       "variante": "A", "filho": _filho,
##       "camera": _camera,
##       "oclusores": [sofa_aabb, mesa_aabb],
##       "intensidade": intensidade_acessibilidade,
##       "ao_aplicar_textura_revelacao": ...}) # T5.6
##   _final2.disparar({..., "enquadramento": "A",
##       "camera_sala": marcas["camera"],
##       "alvo_sala": marcas["alvo"],
##       "ao_revelar_filho": _virada.revelar})
##   # a cada tick da T5.0:
##   _virada.sincronizar(_final2.estado()["t"], _camera)
##   # pular da T5.0 chama tambem _virada.pular();
##   # reset/encerrar ao sair p/ menu (T5.5).
## NAO passar "filho"/"filho_revelacao" no ctx da
## T5.0 junto com este modulo: la o no some em t=0 e
## reaparece em 11,0 s no meio da virada (pop) e os
## dois disputariam posicao/visibilidade. Com o hook
## daqui, "revelacao_confirmada" da T5.0 vem do
## retorno de revelar().
##
## Custo: inativo 0 draw/0 _process. Ativo: 0 draws
## proprios e 0 tris novos — e o MESMO no do filho da
## rotina (1 malha, 2 superficies, 12.024 tris medidos
## na sonda; desempenho() remede no disparar), so
## muda de lugar/pose. Atlas de revelacao nao e
## carregado aqui (hook T5.6; ~0,67 MiB VRAM se
## residente, T3.6). Deterministico, sem RNG.

signal comecou
signal revelado(modo_troca: String)
signal terminou(pulada: bool)

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar
## conteudo/enquadramento A/B e o supervisor fiar.
const CAMPANHA_APROVADO := true

## Janela no relogio da T5.0: virada 9-13 s, troca
## 11,0 s, revelacao segurada 13-18 s (jornal depois).
const JANELA_INICIO := 9.0
const TROCA_T := 11.0
const REVELACAO_INICIO := 13.0
const JANELA_FIM := 18.0
## Flip visivel so com o ponto fora deste angulo do
## eixo da camera (periferia extrema) ou ocluso/fora
## do frustum — ver camera_vendo().
const ANGULO_FORA_VISTA := 50.0
## Pose reusada do filho.glb, congelada neste instante
## (loop deitar mexe ~1 cm; congelado = imovel).
const POSE := &"deitar"
const POSE_TEMPO := 0.5
const EXPRESSAO_PLACEHOLDER := &"sonolento"
## Origem do filho p/ o corpo centrar no corredor
## sofa x mesa (corpo medido: x 2,12..2,46,
## z -2,17..-0,93; sofa AABB x ..2,07, mesa x 2,56..,
## folgas ~0,19/0,10 m) com cabeca p/ o norte.
## ALTURA_PISO compensa a origem-na-cama da deitar.
const ORIGEM_FILHO := Vector3(2.025, -0.55, -1.42)
const YAW_CAMA := PI
const PONTO_CORPO := Vector3(2.29, 0.15, -1.55)
const CORPO_CAIXA := AABB(Vector3(2.12, 0.0, -2.17),
    Vector3(0.34, 0.25, 1.24))


## Marcas de encenacao A/B (proposta p/ o Lukas).
## camera/alvo alimentam camera_sala/alvo_sala da
## T5.0; t_mostrar e o flip visivel planejado (antes
## do ponto entrar em leitura, com o sofa ocluindo).
static func marcas(variante: String) -> Dictionary:
    if variante == "B":
        return {"variante": "B",
            "camera": Vector3(2.29, 1.5, -0.15),
            "alvo": Vector3(2.29, 0.15, -1.7),
            "ponto_corpo": PONTO_CORPO,
            "origem_filho": ORIGEM_FILHO,
            "yaw_cama": YAW_CAMA, "t_mostrar": 10.8,
            "transicao": "corte"}
    return {"variante": "A",
        "camera": Vector3(2.05, 1.95, -0.25),
        "alvo": Vector3(2.45, 0.1, -1.85),
        "ponto_corpo": PONTO_CORPO,
        "origem_filho": ORIGEM_FILHO,
        "yaw_cama": YAW_CAMA, "t_mostrar": 9.0,
        "transicao": "virada"}


var _ativo := false
var _manual := false
var _ja_terminou := false
var _t := 0.0
var _variante := "A"
var _intensidade := 1.0
var _filho: Node3D
var _camera: Camera3D
var _oclusores: Array = []  # AABBs (sofa/mesa reais)
var _hook_textura: Variant = null
var _encenado := false
var _mostrado := false
var _modo_troca := ""
var _troca_adiada := false
var _textura_confirmada := false
var _pose_confirmada := false
var _antes := {}
var _desempenho := {}
var _estado_final := {"pronto": false}


static func criar(pai: Node) -> Node:
    var cena = load(
        "res://virada_sala_final2.gd").new()
    cena.name = "ViradaSalaFinal2"
    pai.add_child(cena)
    return cena


func _ready() -> void:
    # final roda com a arvore pausada pela leitura:
    # relogio da cena nao congela (inativo = sem _process,
    # pausa normal da rotina nao e afetada)
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process(false)


# ---------- gate de disparo (puro) ----------

static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("ja_rodando", false)):
        return "ja_rodando"
    if bool(ctx.get("ja_terminou", false)):
        return "ja_terminou_sem_reset"
    if String(ctx.get("variante", "A")) not in ["A", "B"]:
        return "variante_invalida"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_disparar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- visibilidade do ponto (puro) ----------

## Segmento camera->ponto cruza a caixa? (slab test)
static func segmento_cruza_aabb(a: Vector3, b: Vector3,
        caixa: AABB) -> bool:
    var d := b - a
    var t0 := 0.0
    var t1 := 1.0
    for eixo in 3:
        if absf(d[eixo]) < 0.0001:
            if a[eixo] < caixa.position[eixo] \
                    or a[eixo] > caixa.end[eixo]:
                return false
        else:
            var ta := (caixa.position[eixo] - a[eixo]) \
                / d[eixo]
            var tb := (caixa.end[eixo] - a[eixo]) / d[eixo]
            t0 = maxf(t0, minf(ta, tb))
            t1 = minf(t1, maxf(ta, tb))
            if t0 > t1:
                return false
    return t1 > t0


## A camera VE o ponto agora? So ve se esta no
## frustum, dentro do angulo de leitura e sem
## oclusor no caminho. Fora disso, flip e seguro.
static func camera_vendo(camera: Camera3D, ponto: Vector3,
        oclusores: Array) -> Dictionary:
    if camera == null:
        return {"vendo": false, "frustum": false,
            "angulo": 180.0, "oclusor": "",
            "sem_camera": true}
    var frustum := camera.is_position_in_frustum(ponto)
    var dir := ponto - camera.global_position
    var angulo := 180.0
    if dir.length() > 0.01:
        angulo = rad_to_deg(
            (-camera.global_transform.basis.z)
            .angle_to(dir.normalized()))
    var oclusor := ""
    for i in oclusores.size():
        if oclusores[i] is AABB and segmento_cruza_aabb(
                camera.global_position, ponto, oclusores[i]):
            oclusor = "oclusor_%d" % i
            break
    return {"vendo": frustum and oclusor == "" \
            and angulo <= ANGULO_FORA_VISTA,
        "frustum": frustum, "angulo": angulo,
        "oclusor": oclusor, "sem_camera": false}


# ---------- ciclo de vida ----------

## Dispara e ENCENA INVISIVEL ja (t=0 da T5.0): salva
## o estado do filho, esconde, poe no ponto com pose
## congelada/expressao placeholder, chama o hook de
## textura T5.6. False sem tocar em nada se bloqueado.
## Filho e opcional (sem ele e roteiro+estado, p/
## check; pose/textura ficam nao-confirmadas).
## ctx: dev_forcar, variante, filho, camera,
## oclusores [AABB], intensidade,
## ao_aplicar_textura_revelacao (Callable T5.6).
func disparar(ctx: Dictionary) -> bool:
    var gate := ctx.duplicate()
    gate["ja_rodando"] = _ativo
    gate["ja_terminou"] = _ja_terminou
    if not pode_disparar(gate):
        return false
    _variante = String(ctx.get("variante", "A"))
    _intensidade = clampf(
        float(ctx.get("intensidade", 1.0)), 0.0, 1.0)
    _filho = ctx.get("filho") as Node3D
    _camera = ctx.get("camera") as Camera3D
    _oclusores = ctx.get("oclusores", [])
    _hook_textura = ctx.get(
        "ao_aplicar_textura_revelacao")
    _t = 0.0
    _encenado = false
    _mostrado = false
    _modo_troca = ""
    _troca_adiada = false
    _textura_confirmada = false
    _pose_confirmada = false
    _estado_final = {"pronto": false}
    _desempenho = _medir_desempenho()
    _encenar()
    _ativo = true
    comecou.emit()
    set_process(not _manual)
    return true


## Encena o filho invisivel no ponto. Idempotente.
func _encenar() -> void:
    if _encenado:
        return
    _encenado = true
    if _filho == null or not is_instance_valid(_filho):
        return
    _antes = {
        "posicao": _filho.global_position,
        "rotacao_y": _filho.rotation.y,
        "modelo_rotacao_y": _filho.modelo.rotation.y
            if _filho.get("modelo") is Node3D else 0.0,
        "visivel": _filho.visible,
        "ativo": bool(_filho.get("ativo"))
            if _filho.get("ativo") != null else true,
        "expressao": String(_filho.expressao_atual())
            if _filho.has_method("expressao_atual")
            else "",
    }
    # invisivel ANTES de mover: nenhum frame mostra a
    # troca de lugar/pose, em nenhuma camera
    _filho.visible = false
    if _filho.has_method("definir_ativo"):
        _filho.definir_ativo(false)
    var zzz := _filho.get_node_or_null("ZzzSoneca")
    if zzz is Node3D:
        _antes["zzz_visivel"] = (zzz as Node3D).visible
        (zzz as Node3D).visible = false
    if _filho.has_method("forcar_dormindo"):
        # deitar + sonolento + colisao desligada; a
        # origem nasce na altura da cama, desce ao piso
        _filho.forcar_dormindo(
            Vector3(ORIGEM_FILHO.x, 0, ORIGEM_FILHO.z),
            YAW_CAMA)
        _filho.global_position = ORIGEM_FILHO
        _pose_confirmada = _filho.has_method(
            "congelar_acao")
        if _pose_confirmada:
            _filho.congelar_acao(POSE, POSE_TEMPO)
    var expr = _filho.get("expressao")
    if expr is Node and expr.has_method(
            "definir_piscar_ativo"):
        expr.definir_piscar_ativo(false)
        _antes["piscar_pausado"] = true
    if _filho.has_method("set_expressao"):
        _filho.set_expressao(EXPRESSAO_PLACEHOLDER)
    # textura de revelacao (T5.6) ainda invisivel
    if _hook_textura is Callable \
            and (_hook_textura as Callable).is_valid():
        var retorno = (_hook_textura as Callable).call(
            _filho)
        _textura_confirmada = retorno is bool \
            and bool(retorno)
    _filho.visible = false


## Hook da T5.0 (ao_revelar_filho, t=11,0): garante a
## encenacao e mostra SE a camera nao ve o ponto;
## se ve, agenda (sincronizar/pular mostram no corte).
## Retorna a troca encenada (confirmacao p/ a T5.0).
func revelar() -> bool:
    if not _ativo:
        return false
    _encenar()
    _tentar_mostrar(_camera, "fora_de_vista")
    return _encenado and (_filho == null
        or _pose_confirmada)


## Sincroniza com o relogio da T5.0. A partir de
## t_mostrar tenta o flip fora de vista a cada tick;
## em t>=13 (revelacao segurada) forca no corte se
## ainda escondido, registrado. Conclui em 18,0 com
## o filho revelado (quem tira e reset/T5.5).
func sincronizar(t_cutscene: float,
        camera: Camera3D = null) -> void:
    if not _ativo:
        return
    if camera:
        _camera = camera
    _t = maxf(_t, t_cutscene)
    var t_mostrar := float(marcas(_variante)["t_mostrar"])
    if _t >= t_mostrar and not _mostrado:
        if _t >= REVELACAO_INICIO:
            _mostrar("corte_forcado")
        else:
            _tentar_mostrar(_camera, "fora_de_vista")
    if _t >= JANELA_FIM:
        _concluir(false)


## Avanca pelo delta real (standalone/dev).
func atualizar(delta: float) -> void:
    if _ativo:
        sincronizar(_t + clampf(delta, 0.0, 1.0), _camera)


## Pula p/ o MESMO estado final: flip no corte do
## pular (preto/jornal da T5.0 cobrem a troca).
func pular() -> bool:
    if not _ativo:
        return false
    _encenar()
    if not _mostrado:
        _mostrar("corte_pular")
    _concluir(true)
    return true


func _tentar_mostrar(camera: Camera3D, modo: String) -> bool:
    if _mostrado:
        return true
    var visao := camera_vendo(camera, PONTO_CORPO,
        _oclusores)
    if bool(visao["vendo"]):
        _troca_adiada = true
        return false
    _mostrar(modo if not bool(visao["sem_camera"])
        else "fora_de_vista_sem_camera")
    return true


func _mostrar(modo: String) -> void:
    if _mostrado:
        return
    _mostrado = true
    _modo_troca = modo
    if _filho and is_instance_valid(_filho):
        _filho.visible = true
    revelado.emit(modo)


func _concluir(pulada: bool) -> void:
    if not _mostrado:
        _mostrar("corte_forcado")
    _t = JANELA_FIM
    _ativo = false
    _ja_terminou = true
    set_process(false)
    _estado_final = {
        "pronto": true, "pulada": pulada,
        "variante": _variante,
        "intensidade": _intensidade,
        "janela": [JANELA_INICIO, JANELA_FIM],
        "ponto_corpo": PONTO_CORPO,
        "pose": String(POSE), "pose_congelada": true,
        "pose_confirmada": _pose_confirmada,
        "expressao_placeholder":
            String(EXPRESSAO_PLACEHOLDER),
        "textura_revelacao_confirmada":
            _textura_confirmada,
        "textura_placeholder": not _textura_confirmada,
        "modo_troca": _modo_troca,
        "troca_fora_de_vista":
            _modo_troca.begins_with("fora_de_vista"),
        "troca_adiada": _troca_adiada,
        "revelacao_apagada_por_intensidade": false,
        "gore": false, "fala_extra": false,
        "causa_canonizada": false,
        "reflexo_filho_tocado": false,
        "save_tocado": false,
        "draw_calls_proprios": 0,
        "desempenho": _desempenho.duplicate(),
    }
    terminou.emit(pulada)


## Reset limpo (menu T5.5/nova tentativa/dev): filho
## de volta a posicao/rotacao/expressao/visibilidade
## salvas, animacao solta, piscar/Zzz restaurados e
## ronda retomada (o estado interno da ronda — fila/
## timer — nao e restaurado: recomeca, como numa
## nova tentativa; limite honesto). Textura T5.6,
## se o hook aplicou, quem restaura e o dono dela.
func reset() -> void:
    _ativo = false
    _ja_terminou = false
    _t = 0.0
    set_process(false)
    if _filho and is_instance_valid(_filho) \
            and not _antes.is_empty():
        if _filho.has_method("soltar_animacao"):
            _filho.soltar_animacao()
        if _filho.has_method("parar_animacao"):
            _filho.parar_animacao()
        if _filho.has_method("ir_para_ponto"):
            var pos: Vector3 = _antes["posicao"]
            # planta (x, y=-z); _sair_do_dormir interno
            # religa colisao/modelo e limpa dormindo
            _filho.ir_para_ponto(
                Vector2(pos.x, -pos.z),
                Vector2(pos.x, -pos.z + 1.0))
            _filho.global_position = pos
            _filho.rotation.y = float(_antes["rotacao_y"])
        var expressao_salva := String(
            _antes.get("expressao", ""))
        var expr = _filho.get("expressao")
        if bool(_antes.get("piscar_pausado", false)) \
                and expr is Node and expr.has_method(
                    "definir_piscar_ativo"):
            expr.definir_piscar_ativo(true)
        var zzz := _filho.get_node_or_null("ZzzSoneca")
        if zzz is Node3D:
            (zzz as Node3D).visible = bool(
                _antes.get("zzz_visivel", false))
        _filho.visible = bool(_antes.get("visivel", true))
        if _filho.has_method("definir_ativo"):
            _filho.definir_ativo(
                bool(_antes.get("ativo", true)))
        if _filho.has_method("iniciar_ronda"):
            _filho.iniciar_ronda(1)
        # expressao por ultimo: a ronda nova nao a
        # sobrescreve no ato (depois ela manda, normal)
        if expressao_salva != "" \
                and _filho.has_method("set_expressao"):
            _filho.set_expressao(
                StringName(expressao_salva))
    _filho = null
    _camera = null
    _oclusores = []
    _hook_textura = null
    _antes.clear()
    _encenado = false
    _mostrado = false
    _modo_troca = ""
    _troca_adiada = false
    _textura_confirmada = false
    _pose_confirmada = false
    _estado_final = {"pronto": false}


## Alias de teardown pos-cena (padrao T5.0 encerrar).
func encerrar() -> void:
    reset()


func definir_manual(manual: bool) -> void:
    _manual = manual
    set_process(_ativo and not _manual)


func _process(delta: float) -> void:
    atualizar(delta)


func rodando() -> bool:
    return _ativo


func estado() -> Dictionary:
    return {
        "ativo": _ativo, "t": _t,
        "janela": [JANELA_INICIO, JANELA_FIM],
        "variante": _variante,
        "intensidade": _intensidade,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "encenado": _encenado, "mostrado": _mostrado,
        "modo_troca": _modo_troca,
        "troca_adiada": _troca_adiada,
        "pose_confirmada": _pose_confirmada,
        "textura_revelacao_confirmada":
            _textura_confirmada,
        "filho_visivel": _filho.visible
            if _filho and is_instance_valid(_filho)
            else false,
        "draw_calls_proprios": 0,
        "desempenho": _desempenho.duplicate(),
        "estado_final_pronto":
            bool(_estado_final.get("pronto", false)),
    }


func estado_final() -> Dictionary:
    return _estado_final.duplicate()


## Medido no disparar: malhas/superficies/tris do
## filho real (o mesmo no da rotina: custo
## incremental 0). Sem filho, zeros honestos.
func desempenho() -> Dictionary:
    return _desempenho.duplicate()


func _medir_desempenho() -> Dictionary:
    var malhas := 0
    var superficies := 0
    var triangulos := 0
    if _filho and is_instance_valid(_filho):
        var pilha: Array = [_filho]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            pilha.append_array(no.get_children())
            if no is MeshInstance3D:
                var malha := (no as MeshInstance3D).mesh
                if malha:
                    malhas += 1
                    for sup in malha.get_surface_count():
                        superficies += 1
                        var arrays := malha \
                            .surface_get_arrays(sup)
                        var indices: PackedInt32Array = \
                            arrays[Mesh.ARRAY_INDEX]
                        if indices.size() > 0:
                            triangulos += indices.size() / 3
                        else:
                            var verts: PackedVector3Array = \
                                arrays[Mesh.ARRAY_VERTEX]
                            triangulos += verts.size() / 3
    return {"malhas": malhas, "superficies": superficies,
        "triangulos": triangulos,
        "draws_proprios": 0, "tris_novos": 0,
        "custo_incremental": 0, "inativo": 0}


# ---------- roteiro puro e deterministico ----------

## Amostra no relogio da T5.0. Intensidade nao muda
## pose/ponto/leitura em nenhum valor (ver cabecalho).
static func amostra_em(t: float, variante := "A",
        intensidade := 1.0) -> Dictionary:
    var m := marcas(variante)
    var fase := "antes"
    if t >= JANELA_FIM:
        fase = "depois"
    elif t >= REVELACAO_INICIO:
        fase = "revelacao"
    elif t >= JANELA_INICIO:
        fase = "virada"
    return {
        "t": t, "variante": variante,
        "intensidade": clampf(intensidade, 0.0, 1.0),
        "fase": fase,
        "transicao": m["transicao"],
        "t_mostrar": m["t_mostrar"],
        "filho_encenado_invisivel": t < float(
            m["t_mostrar"]),
        "filho_visivel_alvo": t >= float(m["t_mostrar"]),
        "ponto_corpo": PONTO_CORPO,
        "pose": String(POSE),
        "expressao_placeholder":
            String(EXPRESSAO_PLACEHOLDER),
        "revelacao_apagada_por_intensidade": false,
        "gore": false, "causa_canonizada": false,
    }
