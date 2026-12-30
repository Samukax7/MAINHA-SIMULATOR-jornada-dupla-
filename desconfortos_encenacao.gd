extends Node
## Desconfortos do catalogo T1.1 (2026-12-29/30).
## Aprovados p/ campanha pelo Lukas em 2026-12-30:
## D2 som_outro_comodo, D4 objeto_duplicado, D5
## utensilio_flutua, D6 porta_nao_fecha (motor:
## APROVADOS_CAMPANHA; logica aplica a lista). D3
## musica_corta segue encenado mas NAO aprovado
## (cautela); D7/D9/D11/D12 recusados, D8/D10 adiados
## -- nenhum deles tem encenacao aqui. Quem decide
## SE/QUANDO e o motor (gatilho, tetos, cooldown,
## janela critica); este modulo so encena o evento
## que o motor emitiu e sai limpo no terminou/
## cancelou dele. A/B dev: forcar_para_teste (F7).
## S7: todo desconforto que encena dispara o sting
## de violino (audio.violino_terror) -- anomalia
## rapida com assinatura sonora le feature, nao bug.
##
## Regras do catalogo aplicadas na encenacao:
## - um por vez (segundo iniciar() e recusado);
## - intensidade 0 = nada (recusa, custo zero);
## - nunca punir: nenhum estado de jogo muda (sem
##   estresse/dinheiro/tarefa/save/HUD/prompt);
## - saida limpa em segundos: encerrar() desfaz tudo na
##   hora e um timer de seguranca interno encerra sozinho
##   se o chamador nao encerrar (nada fica preso);
## - inativo = 0 custo: sem _process, sem nos filhos,
##   sem draw (a copia do objeto so existe ativa).
##
## Os efeitos:
## 2 som_outro_comodo: bip de micro-ondas DO LUKAS
##   (audio.gd, player dedicado, abafado, 1x, <=3 s);
##   nao liga aparelho nenhum.
## 3 musica_corta: pausa o stream da musica da casa e
##   retoma do MESMO ponto (audio.gd stream_paused);
##   nenhum outro som muda.
## 4 objeto_duplicado: copia decorativa SO das malhas
##   de um utensilio existente (xicara da sala), ao lado
##   do original, sem colisao/prompt/receita/script;
##   surge so fora de vista (ctx) e some no encerrar.
## 5 utensilio_flutua: utensilio pousado da mesa de
##   centro sobe 1 cm devagar, segura e assenta devagar
##   (posicao local animada aqui; se ela pegar o objeto
##   no meio, a encenacao solta sem restaurar).
## 6 porta_nao_fecha: porta interna FECHADA reabre uma
##   fresta (~3,5 graus) e fecha sozinha; flag aberta
##   nao muda, nenhum sinal emite; se ela alternar a
##   porta no meio, o tween dela manda e soltamos.
## D5/D6 se auto-conectam pelo pai (main): _casa.
## objeto_no() e _portas -- ctx so p/ teste isolado.
##
## Aprovacao um a um continua do Lukas: aprovar aqui
## nao existe -- aprovar_item() e do motor, chamado
## pelo supervisor/logica so depois da decisao dele.

const IDS := ["som_outro_comodo", "musica_corta",
    "objeto_duplicado", "utensilio_flutua",
    "porta_nao_fecha"]
## D5: altura da flutuacao (1 cm, catalogo).
const FLUTUA_ALTURA_M := 0.01
## D6: fresta da porta (rad; ponta da folha ~5 cm).
const PORTA_FRESTA_RAD := 0.06
## D6: ordem de preferencia (internas, nunca entrada).
const PORTAS_INTERNAS := ["banheiro",
    "quarto_principal", "quarto_2"]
## Deslocamento da copia no espaco do pai (mesa de
## centro: xicara em (-0,16; 0,15), copia cai em
## (0,01; 0,13), livre do livro/controle/vaso).
const COPIA_DESLOCAMENTO := Vector3(0.17, 0.0, -0.02)
## Folga do timer de seguranca alem da duracao do motor.
const FOLGA_SEGURANCA_S := 0.5

var _audio: Node  # autoload Audio (injetado)
var _ativo_id := ""
var _restante_s := 0.0
var _duracao_s := 0.0
var _copia: Node3D
# D5: no flutuando + posicao local original/esperada
var _flutua_no: Node3D
var _flutua_base := Vector3.ZERO
var _flutua_esperada := Vector3.ZERO
# D6: pivo da porta + angulo aberto (sinal da fresta)
var _porta_pivo: Node3D
var _porta_aberto_rad := 0.0
var _porta_dict: Dictionary = {}


static func criar(pai: Node) -> Node:
    var no = load(
        "res://desconfortos_encenacao.gd").new()
    no.name = "DesconfortosEncenacao"
    pai.add_child(no)
    return no


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_PAUSABLE
    set_process(false)  # inativo = 0 custo


## Audio injetado (autoload no jogo, instancia no check).
func configurar(audio: Node) -> void:
    _audio = audio


func ativo_id() -> String:
    return _ativo_id


## Encena o evento "iniciou" do motor. Retorna false =
## nao encenou (chamador cancela o motor com o motivo,
## igual ao gato_indisponivel). ctx so p/ objeto:
## {original: Node3D, pai_esperado: Node,
##  fora_de_vista: bool}.
func iniciar(id: String, duracao_s: float,
        intensidade: float, ctx := {}) -> bool:
    if _ativo_id != "" or intensidade <= 0.0 \
            or duracao_s <= 0.0 or not IDS.has(id):
        return false
    var ok := false
    match id:
        "som_outro_comodo":
            ok = _audio != null and _audio.has_method(
                "desconforto_som_outro_comodo") \
                and _audio.desconforto_som_outro_comodo(
                    duracao_s, intensidade)
        "musica_corta":
            ok = _audio != null and _audio.has_method(
                "desconforto_musica_corta") \
                and _audio.desconforto_musica_corta(
                    duracao_s)
        "objeto_duplicado":
            ok = _iniciar_copia(ctx)
        "utensilio_flutua":
            ok = _iniciar_flutua(ctx)
        "porta_nao_fecha":
            ok = _iniciar_porta(ctx)
    if not ok:
        return false
    _ativo_id = id
    _duracao_s = duracao_s
    _restante_s = duracao_s + FOLGA_SEGURANCA_S
    set_process(true)
    # S7: assinatura sonora da anomalia (cooldown no
    # audio; intensidade 0 ja recusou acima)
    if _audio != null and _audio.has_method(
            "violino_terror"):
        _audio.violino_terror(intensidade)
    return true


## Saida limpa imediata (terminou/cancelou do motor,
## fechar dia, menu, reset). Idempotente.
func encerrar(_motivo := "") -> void:
    if _ativo_id == "":
        return
    _ativo_id = ""
    _restante_s = 0.0
    set_process(false)
    if _audio != null and _audio.has_method(
            "cancelar_desconforto_audio"):
        _audio.cancelar_desconforto_audio()
    if is_instance_valid(_copia):
        _copia.queue_free()
    _copia = null
    _encerrar_flutua()
    _encerrar_porta()


func _process(delta: float) -> void:
    # so roda ativo: seguranca p/ nada ficar preso se o
    # evento de fim do motor se perder
    _restante_s -= delta
    if _restante_s <= 0.0:
        encerrar("seguranca")
        return
    # progresso 0..1 da duracao do motor (a folga de
    # seguranca fica fora: efeito assenta antes dela)
    var u := 1.0 - clampf(
        (_restante_s - FOLGA_SEGURANCA_S)
        / maxf(_duracao_s, 0.01), 0.0, 1.0)
    if _ativo_id == "utensilio_flutua":
        _avancar_flutua(u)
    elif _ativo_id == "porta_nao_fecha":
        _avancar_porta(u)


# ---------- 4: objeto duplicado decorativo ----------

func _iniciar_copia(ctx: Dictionary) -> bool:
    var original: Node3D = ctx.get("original")
    var pai_esperado: Node = ctx.get("pai_esperado")
    if original == null or pai_esperado == null:
        return false
    # original carregado/movido (pai trocou) nao duplica:
    # a copia nao pode seguir a mao nem flutuar
    if original.get_parent() != pai_esperado:
        return false
    # surge fora de vista, nunca pipoca na frente dela
    if not bool(ctx.get("fora_de_vista", false)):
        return false
    var copia := Node3D.new()
    copia.name = "DesconfortoObjetoDuplicado"
    _clonar_malhas(original, original, copia)
    if copia.get_child_count() == 0:
        copia.free()
        return false
    pai_esperado.add_child(copia)
    copia.transform = original.transform.translated_local(
        COPIA_DESLOCAMENTO)
    _copia = copia
    return true


## So MeshInstance3D: sem StaticBody/colisao, sem
## script, sem meta de interacao -- prompt e receita
## vivem nos registros da casa/cozinha e a copia nao
## entra em nenhum. Malha/material compartilhados
## (nenhuma textura nova, peso de 3 draw calls curtos).
func _clonar_malhas(raiz: Node3D, no: Node,
        destino: Node3D) -> void:
    for filho in no.get_children():
        if filho is MeshInstance3D:
            var mi := filho as MeshInstance3D
            var clone := MeshInstance3D.new()
            clone.name = mi.name
            clone.mesh = mi.mesh
            clone.material_override = mi.material_override
            clone.cast_shadow = mi.cast_shadow
            clone.transform = raiz.global_transform \
                .affine_inverse() * mi.global_transform
            destino.add_child(clone)
        elif filho is Node3D \
                and not (filho is CollisionObject3D):
            _clonar_malhas(raiz, filho, destino)


# ---------- 5: utensilio flutua 1 cm ----------

## Utensilio pousado (xicara da sala preferida; livro/
## controle/vaso se ela estiver com a xicara na mao).
## ctx teste: {utensilio: Node3D}. Sem no = recusa
## (motor cancela, igual gato_indisponivel).
func _iniciar_flutua(ctx: Dictionary) -> bool:
    var no: Node3D = ctx.get("utensilio")
    if no == null:
        var main = get_parent()
        var casa = main.get("_casa") if main else null
        if casa == null or not casa.has_method(
                "objeto_no"):
            return false
        var carregando := String(casa.get("_carregando"))
        for id in ["xicara_sala", "livro_sala",
                "controle_sala", "vaso_sala"]:
            if id != carregando:
                no = casa.objeto_no(id)
                if no != null:
                    break
    if no == null or not is_instance_valid(no):
        return false
    _flutua_no = no
    _flutua_base = no.position
    _flutua_esperada = no.position
    return true


## Sobe nos primeiros 40%, segura, assenta devagar nos
## ultimos 40% (smoothstep: sem pipoco nem queda).
## Se a posicao fugir da esperada (ela pegou/moveu),
## solta sem restaurar -- objeto dela, regra dela.
func _avancar_flutua(u: float) -> void:
    if not is_instance_valid(_flutua_no):
        _flutua_no = null
        return
    if _flutua_no.position.distance_to(
            _flutua_esperada) > 0.002:
        _flutua_no = null  # ela mexeu: nao briga
        return
    var k: float
    if u < 0.4:
        k = _suave(u / 0.4)
    elif u > 0.6:
        k = 1.0 - _suave((u - 0.6) / 0.4)
    else:
        k = 1.0
    _flutua_esperada = _flutua_base + Vector3(
        0.0, FLUTUA_ALTURA_M * k, 0.0)
    _flutua_no.position = _flutua_esperada


func _encerrar_flutua() -> void:
    if is_instance_valid(_flutua_no) \
            and _flutua_no.position.distance_to(
                _flutua_esperada) <= 0.002:
        _flutua_no.position = _flutua_base
    _flutua_no = null


# ---------- 6: porta reabre uma fresta ----------

## Porta interna fechada e sem tween: gira o pivo uma
## fresta no sentido de abrir e volta a 0. A flag
## "aberta" do main nao muda e porta_alternada nao
## emite (save/prompt/rotina nem ficam sabendo).
## ctx teste: {porta_pivo: Node3D, porta_aberto: rad}.
func _iniciar_porta(ctx: Dictionary) -> bool:
    var pivo: Node3D = ctx.get("porta_pivo")
    if pivo != null:
        _porta_pivo = pivo
        _porta_aberto_rad = float(
            ctx.get("porta_aberto", -1.75))
        _porta_dict = {}
        return true
    var main = get_parent()
    var portas = main.get("_portas") if main else null
    if not (portas is Dictionary):
        return false
    for id in PORTAS_INTERNAS:
        if not portas.has(id):
            continue
        var porta: Dictionary = portas[id]
        if bool(porta.get("aberta", true)):
            continue  # so porta fechada "nao fecha"
        var tween = porta.get("tween")
        if tween is Tween and (tween as Tween).is_valid() \
                and (tween as Tween).is_running():
            continue
        var p: Node3D = porta.get("pivo")
        if p == null or absf(p.rotation.y) > 0.01:
            continue
        _porta_pivo = p
        _porta_aberto_rad = float(porta.get("aberto", 0.0))
        _porta_dict = porta
        return _porta_aberto_rad != 0.0
    return false


## Fresta abre nos primeiros 30%, segura, fecha
## devagar ate o fim. Se ela alternar a porta no meio
## (flag mudou/tween dela), solta sem restaurar.
func _avancar_porta(u: float) -> void:
    if not is_instance_valid(_porta_pivo):
        _porta_pivo = null
        return
    if not _porta_dict.is_empty():
        var tween = _porta_dict.get("tween")
        if bool(_porta_dict.get("aberta", false)) \
                or (tween is Tween
                    and (tween as Tween).is_valid()
                    and (tween as Tween).is_running()):
            _porta_pivo = null  # ela mandou: nao briga
            _porta_dict = {}
            return
    var k: float
    if u < 0.3:
        k = _suave(u / 0.3)
    elif u > 0.55:
        k = 1.0 - _suave((u - 0.55) / 0.45)
    else:
        k = 1.0
    _porta_pivo.rotation.y = signf(_porta_aberto_rad) \
        * PORTA_FRESTA_RAD * k


func _encerrar_porta() -> void:
    if is_instance_valid(_porta_pivo) \
            and (_porta_dict.is_empty()
                or not bool(_porta_dict.get(
                    "aberta", false))):
        _porta_pivo.rotation.y = 0.0
    _porta_pivo = null
    _porta_dict = {}


static func _suave(u: float) -> float:
    var c := clampf(u, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)


# ---------- p/ teste ----------

func estado() -> Dictionary:
    var copia_colisao := false
    var copia_malhas := 0
    if is_instance_valid(_copia):
        var pilha: Array = [_copia]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is CollisionObject3D:
                copia_colisao = true
            if no is MeshInstance3D:
                copia_malhas += 1
            pilha.append_array(no.get_children())
    return {
        "ativo_id": _ativo_id,
        "processando": is_processing(),
        "copia_presente": is_instance_valid(_copia),
        "copia_malhas": copia_malhas,
        "copia_tem_colisao": copia_colisao,
        "copia_tem_script": is_instance_valid(_copia) \
            and _copia.get_script() != null,
        "flutuando": is_instance_valid(_flutua_no),
        "flutua_altura_m": (_flutua_no.position.y
            - _flutua_base.y)
            if is_instance_valid(_flutua_no) else 0.0,
        "porta_fresta_rad": absf(_porta_pivo.rotation.y)
            if is_instance_valid(_porta_pivo) else 0.0}
