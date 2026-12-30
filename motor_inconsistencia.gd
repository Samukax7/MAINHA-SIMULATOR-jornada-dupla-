class_name MotorInconsistencia
extends RefCounted
## T1.2 Lista 4 (2026-12-28): motor de inconsistencia rara.
## Modulo puro (sem cena/no/textura/som): decide SE um
## desconforto aprovado pode disparar por estado e controla
## duracao/saida limpa. Quem encena o efeito e o T1.3, so
## depois do Lukas aprovar item a item no catalogo T1.1 --
## por isso os 12 itens nascem aprovado=false e, sem
## aprovacao explicita via aprovar_item(), NADA dispara.
##
## Aprovacao 2026-12-30 (Lukas, lista D): D2
## som_outro_comodo, D4 objeto_duplicado, D5
## utensilio_flutua e D6 porta_nao_fecha ATIVOS em
## campanha junto do gato (APROVADOS_CAMPANHA abaixo;
## quem aplica e a logica via definir_aprovados, patch
## no INTEGRACAO-A). D3 musica_corta segue cautela
## (nao ativar), D7/D9/D11/D12 recusados, D8/D10
## adiados: todos seguem aprovado=false e fora da
## lista. As repeticoes exigidas de D2/D4/D5/D6
## (tarefa_repetida_dia/mesa_cozinha/pouso_utensilio/
## porta_fechada_dia) nunca tiveram contador na logica
## -- item aprovado nunca dispararia; sairam como
## porta (estresse/hora/semana>=2/tetos/cooldown
## seguem mandando, gatilho continua por estado).
## Janelas afrouxadas um degrau (noite a partir das
## 18h, estresse 50/60) p/ nao repetir o desenho que
## ele so viu 1x: raro pelo teto (1/dia, 3/semana,
## 20 min entre disparos), nao invisivel pela janela.
##
## Gatilho por estado, nunca sorteio puro: estresse, hora,
## dia da semana, semana, repeticao e tetos decidem; se mais
## de um item estiver elegivel, vence o primeiro na ordem
## estavel do registro (a ordem do catalogo, do mais seguro
## ao mais arriscado). Sem RNG.
##
## Regras gerais do catalogo T1.1 aplicadas aqui: um por vez;
## nunca na 1a hora real de campanha; primeiro disparo so na
## semana >= 2 (na semana 2, ter-qui); teto 1/dia e 3/semana
## (semana 2: 1/semana); >= 20 min reais entre disparos;
## cooldown do item >= 3 dias; estresse por item (padrao
## 55-84); contexto bloqueado impede e cancela o ativo na
## hora, com saida limpa. Numeros = proposta ajustavel do
## catalogo, nao canon.
##
## Custo: avaliacao O(12) com comparacoes simples, sem
## alocacao alem do array de eventos (vazio na maioria das
## chamadas). Chamador pode chamar tick() 1x/s ou menos;
## nao precisa ser por frame. Notebook nao sente peso novo.
##
## Contexto (Dictionary montado pelo chamador, ex. logica_dia):
##   dia: int (1 = segunda da semana 1, como SemanaRotina)
##   hora_min: float (minutos do dia, ex. 1140.0 = 19h)
##   estresse: float 0..100
##   energia: float 0..100
##   tempo_ativo_campanha_s: float (segundos reais jogados
##     na campanha, acumulado entre sessoes; se reiniciar,
##     o intervalo de 20 min e ignorado, nunca trava)
##   bloqueado: bool (tarefa critica/cutscene/save/colo em
##     demanda alta/choro degrau 3/timer etc; quem decide
##     e o chamador) e motivo_bloqueio: String (opcional)
##   repeticoes: Dictionary chave -> int (contadores do
##     chamador, ex. {"passagem_comodo": 3})

const SemanaRotinaRef := preload("res://semana_rotina.gd")

const PRIMEIRA_HORA_S := 3600.0
const INTERVALO_MIN_S := 1200.0  # 20 min reais
const TETO_DIA := 1
const TETO_SEMANA := 3
const TETO_SEMANA_2 := 1
const HISTORICO_MAX := 32
# Primeiro disparo na semana 2 so ter/qua/qui (indice
# 0=seg..6=dom), proposta do catalogo/T0.2.
const PRIMEIRO_DIAS_SEMANA_2 := [1, 2, 3]
## Aprovados p/ campanha (Lukas 2026-12-30): gato +
## D2/D4/D5/D6. A logica aplica via definir_aprovados
## (apos setup/load/campanha nova); fora daqui, nada.
const APROVADOS_CAMPANHA := ["gato_encarando",
    "som_outro_comodo", "objeto_duplicado",
    "utensilio_flutua", "porta_nao_fecha"]

# Registro: os 12 do catalogo T1.1, na ordem dele, com os
# numeros propostos la. TODOS aprovado=false: nenhum foi
# aprovado um a um ainda. hora em minutos, janela inclusiva
# nos dois extremos. dias_semana vazio = todos os dias.
# repeticao_chave "" = sem exigencia de repeticao.
# energia_max 101 = sem teto de energia. max_total 0 =
# sem teto de campanha.
const _CATALOGO := [
    {"id": "gato_encarando", "duracao_max_s": 6.0,
        "estresse_min": 55.0, "estresse_max": 84.0,
        "hora_inicio_min": 1080.0, "hora_fim_min": 1320.0,
        "dias_semana": [], "repeticao_chave": "passagem_comodo",
        "repeticao_min": 3, "cooldown_dias": 3,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "som_outro_comodo", "duracao_max_s": 3.0,
        "estresse_min": 50.0, "estresse_max": 84.0,
        "hora_inicio_min": 1080.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "",
        "repeticao_min": 0, "cooldown_dias": 4,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "musica_corta", "duracao_max_s": 2.0,
        "estresse_min": 60.0, "estresse_max": 84.0,
        "hora_inicio_min": 330.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "bloco_trabalho_sem_pausa",
        "repeticao_min": 1, "cooldown_dias": 5,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "objeto_duplicado", "duracao_max_s": 8.0,
        "estresse_min": 50.0, "estresse_max": 84.0,
        "hora_inicio_min": 330.0, "hora_fim_min": 1320.0,
        "dias_semana": [], "repeticao_chave": "",
        "repeticao_min": 0, "cooldown_dias": 5,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "utensilio_flutua", "duracao_max_s": 3.5,
        "estresse_min": 60.0, "estresse_max": 84.0,
        "hora_inicio_min": 330.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "",
        "repeticao_min": 0, "cooldown_dias": 5,
        "semana_min": 2, "energia_max": 70.0,
        "max_total": 0, "aprovado": false},
    {"id": "porta_nao_fecha", "duracao_max_s": 5.0,
        "estresse_min": 50.0, "estresse_max": 84.0,
        "hora_inicio_min": 1080.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "",
        "repeticao_min": 0, "cooldown_dias": 5,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "prompt_parede", "duracao_max_s": 2.0,
        "estresse_min": 65.0, "estresse_max": 84.0,
        "hora_inicio_min": 1140.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "passagem_corredor",
        "repeticao_min": 4, "cooldown_dias": 6,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "luz_volta_sozinha", "duracao_max_s": 3.0,
        "estresse_min": 60.0, "estresse_max": 84.0,
        "hora_inicio_min": 1140.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "luzes_apagadas_ronda",
        "repeticao_min": 3, "cooldown_dias": 6,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "camera_fov_pulsa", "duracao_max_s": 4.0,
        "estresse_min": 70.0, "estresse_max": 84.0,
        "hora_inicio_min": 330.0, "hora_fim_min": 1320.0,
        "dias_semana": [], "repeticao_chave": "",
        "repeticao_min": 0, "cooldown_dias": 6,
        "semana_min": 2, "energia_max": 55.0,
        "max_total": 0, "aprovado": false},
    {"id": "visita_lugar_errado", "duracao_max_s": 5.0,
        "estresse_min": 55.0, "estresse_max": 84.0,
        "hora_inicio_min": 600.0, "hora_fim_min": 1320.0,
        "dias_semana": [6],
        "repeticao_chave": "visita_comum",
        "repeticao_min": 1, "cooldown_dias": 7,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "colo_demora_soltar", "duracao_max_s": 2.0,
        "estresse_min": 60.0, "estresse_max": 84.0,
        "hora_inicio_min": 330.0, "hora_fim_min": 1320.0,
        "dias_semana": [], "repeticao_chave": "colo_dia",
        "repeticao_min": 3, "cooldown_dias": 7,
        "semana_min": 2, "energia_max": 101.0,
        "max_total": 0, "aprovado": false},
    {"id": "quarto_sumindo", "duracao_max_s": 2.0,
        "estresse_min": 70.0, "estresse_max": 84.0,
        "hora_inicio_min": 330.0, "hora_fim_min": 1320.0,
        "dias_semana": [],
        "repeticao_chave": "cutscene_vista",
        "repeticao_min": 2, "cooldown_dias": 7,
        "semana_min": 3, "energia_max": 101.0,
        "max_total": 2, "aprovado": false},
]

## Flag geral + intensidade (1.0 / 0.5 / 0.0). Persistem no
## save; com desligado ou intensidade 0, o jogo e o de hoje.
var ligado := true
var intensidade := 1.0

var _definicoes: Array = []
var _ativo_id := ""
var _ativo_restante_s := 0.0
var _ativo_duracao_s := 0.0
var _ativo_forcado := false
var _ativo_inicio: Dictionary = {}
var _ultimo_disparo_tempo_s := -1.0  # -1 = nunca disparou
var _total_disparos := 0
var _disparos_por_dia: Dictionary = {}     # dia -> int
var _disparos_por_semana: Dictionary = {}  # semana -> int
var _ultimo_dia_item: Dictionary = {}      # id -> dia
var _total_item: Dictionary = {}           # id -> int
var _historico: Array = []  # ultimos HISTORICO_MAX, so teste


func _init() -> void:
    _definicoes = _CATALOGO.duplicate(true)


# ---------- configuracao (flag / intensidade / aprovacao) ----------

func definir_ligado(valor: bool) -> void:
    ligado = valor


## So tres degraus (catalogo regra 7): 0.0 / 0.5 / 1.0.
## Valor fora do conjunto encaixa no degrau mais proximo.
func definir_intensidade(valor: float) -> void:
    if valor <= 0.25:
        intensidade = 0.0
    elif valor <= 0.75:
        intensidade = 0.5
    else:
        intensidade = 1.0


## Aprovacao e decisao de desenho (Lukas, um a um), nao do
## jogador: NAO entra no save. Supervisor chama depois de
## aplicar_save(), so com itens aprovados no T1.3.
func aprovar_item(id: String, aprovado: bool) -> bool:
    for def in _definicoes:
        if String(def["id"]) == id:
            def["aprovado"] = aprovado
            return true
    return false


## Conjunto aprovado inteiro de uma vez (ids fora da lista
## voltam a nao aprovados). Id desconhecido e ignorado.
func definir_aprovados(ids: Array) -> void:
    for def in _definicoes:
        def["aprovado"] = ids.has(String(def["id"]))


func ids() -> Array:
    var saida: Array = []
    for def in _definicoes:
        saida.append(String(def["id"]))
    return saida


func aprovados_ids() -> Array:
    var saida: Array = []
    for def in _definicoes:
        if bool(def["aprovado"]):
            saida.append(String(def["id"]))
    return saida


## Copia profunda das definicoes (leitura p/ T1.3/teste;
## mexer na copia nao muda o motor).
func definicoes() -> Array:
    return _definicoes.duplicate(true)


func definicao(id: String) -> Dictionary:
    for def in _definicoes:
        if String(def["id"]) == id:
            return (def as Dictionary).duplicate(true)
    return {}


# ---------- estado do ativo / historico ----------

func esta_ativo() -> bool:
    return _ativo_id != ""


func ativo_id() -> String:
    return _ativo_id


func tempo_restante_s() -> float:
    return _ativo_restante_s if esta_ativo() else 0.0


func total_disparos() -> int:
    return _total_disparos


## Registro interno p/ teste, invisivel ao jogador: sem
## trofeu/galeria/HUD e fora do save. Ultimos 32 desfechos:
## {id, dia, hora_min, estresse, duracao_s, desfecho,
## forcado}. desfecho = "terminou" ou "cancelou".
func historico() -> Array:
    return _historico.duplicate(true)


## Novo jogo: zera tetos/cooldowns/historico/ativo, mantem
## flag, intensidade e aprovacoes (configuracao, nao save).
func limpar_campanha() -> void:
    _limpar_ativo()
    _ultimo_disparo_tempo_s = -1.0
    _total_disparos = 0
    _disparos_por_dia.clear()
    _disparos_por_semana.clear()
    _ultimo_dia_item.clear()
    _total_item.clear()
    _historico.clear()


# ---------- avaliacao por estado (sem efeito colateral) ----------

## Id que dispararia neste contexto, ou "". Nao dispara:
## so consulta (teste/T1.3). Ordem estavel do registro.
func elegivel_agora(contexto: Dictionary) -> String:
    if esta_ativo() or not ligado or intensidade <= 0.0:
        return ""
    if bool(contexto.get("bloqueado", false)):
        return ""
    var dia := maxi(int(contexto.get("dia", 1)), 1)
    var semana := SemanaRotinaRef.semana_numero(dia)
    if semana < 2:
        return ""
    var tempo := float(contexto.get(
        "tempo_ativo_campanha_s", 0.0))
    if tempo < PRIMEIRA_HORA_S:
        return ""
    if _total_disparos == 0 and semana == 2 \
            and not PRIMEIRO_DIAS_SEMANA_2.has(
                SemanaRotinaRef.indice(dia)):
        return ""
    if int(_disparos_por_dia.get(dia, 0)) >= TETO_DIA:
        return ""
    var teto_semana := TETO_SEMANA_2 if semana == 2 \
        else TETO_SEMANA
    if int(_disparos_por_semana.get(semana, 0)) \
            >= teto_semana:
        return ""
    # Intervalo real entre disparos; relogio que reiniciou
    # (tempo < ultimo) nao trava o motor p/ sempre.
    if _ultimo_disparo_tempo_s >= 0.0 \
            and tempo >= _ultimo_disparo_tempo_s \
            and tempo - _ultimo_disparo_tempo_s \
                < INTERVALO_MIN_S:
        return ""
    for def in _definicoes:
        if _item_elegivel(def, contexto, dia, semana):
            return String(def["id"])
    return ""


func _item_elegivel(def: Dictionary, contexto: Dictionary,
        dia: int, semana: int) -> bool:
    if not bool(def["aprovado"]):
        return false
    if semana < int(def["semana_min"]):
        return false
    var dias: Array = def["dias_semana"]
    if not dias.is_empty() \
            and not dias.has(SemanaRotinaRef.indice(dia)):
        return false
    var hora := float(contexto.get("hora_min", 0.0))
    if hora < float(def["hora_inicio_min"]) \
            or hora > float(def["hora_fim_min"]):
        return false
    var estresse := float(contexto.get("estresse", 0.0))
    if estresse < float(def["estresse_min"]) \
            or estresse > float(def["estresse_max"]):
        return false
    if float(contexto.get("energia", 100.0)) \
            > float(def["energia_max"]):
        return false
    var chave := String(def["repeticao_chave"])
    if chave != "":
        var reps: Dictionary = contexto.get(
            "repeticoes", {})
        if int(reps.get(chave, 0)) \
                < int(def["repeticao_min"]):
            return false
    var id := String(def["id"])
    if _ultimo_dia_item.has(id) \
            and dia - int(_ultimo_dia_item[id]) \
                < int(def["cooldown_dias"]):
        return false
    var max_total := int(def["max_total"])
    if max_total > 0 \
            and int(_total_item.get(id, 0)) >= max_total:
        return false
    return true


# ---------- ciclo de vida ----------

## Avanca o motor. delta_real em segundos reais. Retorna
## eventos p/ o chamador encenar (T1.3): lista com no
## maximo um de {tipo: "iniciou"|"terminou"|"cancelou",
## id, duracao_s, motivo}. Lista vazia = nada mudou.
## Bloqueio/desligar/intensidade 0 no meio cancela na hora.
func tick(delta_real: float,
        contexto: Dictionary) -> Array:
    var delta := maxf(delta_real, 0.0)
    if esta_ativo():
        if not ligado or intensidade <= 0.0:
            return [_encerrar("cancelou", "desligado")]
        if bool(contexto.get("bloqueado", false)):
            return [_encerrar("cancelou", String(
                contexto.get("motivo_bloqueio", "bloqueado")))]
        _ativo_restante_s -= delta
        if _ativo_restante_s <= 0.0:
            return [_encerrar("terminou", "")]
        return []
    var id := elegivel_agora(contexto)
    if id == "":
        return []
    return [_iniciar(id, contexto, false)]


## Cancelamento manual (ex. cutscene comecando): saida
## limpa imediata. Sem ativo, retorna [].
func cancelar(motivo := "manual") -> Array:
    if not esta_ativo():
        return []
    return [_encerrar("cancelou", motivo)]


## SO P/ TESTE/DEV (check e A/B do T1.3): dispara o item
## ignorando aprovacao, janelas, tetos, cooldown, semana,
## 1a hora e repeticao -- mas respeita flag desligada,
## intensidade 0, bloqueio e um-por-vez, p/ o A/B ser
## honesto. Nao conta teto/cooldown/total (nao polui save
## de campanha); historico marca forcado=true. Supervisor
## so pode ligar isto atras de flag dev (ex.
## OS.is_debug_build()); nunca em release sem essa trava.
func forcar_para_teste(id: String,
        contexto: Dictionary = {}) -> Array:
    if esta_ativo() or not ligado or intensidade <= 0.0:
        return []
    if bool(contexto.get("bloqueado", false)):
        return []
    if definicao(id).is_empty():
        return []
    return [_iniciar(id, contexto, true)]


func _iniciar(id: String, contexto: Dictionary,
        forcado: bool) -> Dictionary:
    var def := definicao(id)
    var dia := maxi(int(contexto.get("dia", 1)), 1)
    _ativo_id = id
    _ativo_duracao_s = float(def["duracao_max_s"]) \
        * intensidade
    _ativo_restante_s = _ativo_duracao_s
    _ativo_forcado = forcado
    _ativo_inicio = {
        "dia": dia,
        "hora_min": float(contexto.get("hora_min", 0.0)),
        "estresse": float(contexto.get("estresse", 0.0))}
    if not forcado:
        var semana := SemanaRotinaRef.semana_numero(dia)
        _disparos_por_dia[dia] = int(
            _disparos_por_dia.get(dia, 0)) + 1
        _disparos_por_semana[semana] = int(
            _disparos_por_semana.get(semana, 0)) + 1
        _ultimo_dia_item[id] = dia
        _total_item[id] = int(_total_item.get(id, 0)) + 1
        _total_disparos += 1
        _ultimo_disparo_tempo_s = float(contexto.get(
            "tempo_ativo_campanha_s", 0.0))
        _podar(dia, semana)
    return {"tipo": "iniciou", "id": id,
        "duracao_s": _ativo_duracao_s, "motivo": ""}


func _encerrar(desfecho: String,
        motivo: String) -> Dictionary:
    var evento := {"tipo": desfecho, "id": _ativo_id,
        "duracao_s": _ativo_duracao_s, "motivo": motivo}
    _historico.append({
        "id": _ativo_id,
        "dia": int(_ativo_inicio.get("dia", 0)),
        "hora_min": float(_ativo_inicio.get("hora_min", 0.0)),
        "estresse": float(_ativo_inicio.get("estresse", 0.0)),
        "duracao_s": _ativo_duracao_s,
        "desfecho": desfecho,
        "forcado": _ativo_forcado})
    while _historico.size() > HISTORICO_MAX:
        _historico.pop_front()
    _limpar_ativo()
    return evento


func _limpar_ativo() -> void:
    _ativo_id = ""
    _ativo_restante_s = 0.0
    _ativo_duracao_s = 0.0
    _ativo_forcado = false
    _ativo_inicio = {}


# Tetos so olham dia/semana atuais: poda o resto p/ o save
# nao crescer sem fim numa campanha longa.
func _podar(dia: int, semana: int) -> void:
    for chave in _disparos_por_dia.keys():
        if int(chave) < dia - 13:
            _disparos_por_dia.erase(chave)
    for chave in _disparos_por_semana.keys():
        if int(chave) < semana - 3:
            _disparos_por_semana.erase(chave)


# ---------- save (tolerante; so o necessario) ----------

## Entra: flag, intensidade e o necessario p/ tetos e
## cooldowns. NAO entra: ativo (fechar no meio reabre
## limpo, regra 6), historico (so teste, sessao) nem
## aprovacoes (decisao de desenho, nao do jogador).
func para_save() -> Dictionary:
    return {
        "ligado": ligado,
        "intensidade": intensidade,
        "ultimo_disparo_tempo_s": _ultimo_disparo_tempo_s,
        "total_disparos": _total_disparos,
        "disparos_por_dia": _disparos_por_dia.duplicate(),
        "disparos_por_semana":
            _disparos_por_semana.duplicate(),
        "ultimo_dia_item": _ultimo_dia_item.duplicate(),
        "total_item": _total_item.duplicate()}


## Save antigo sem a chave (null/{}) migra p/ o neutro
## (ligado, intensidade 1.0, nenhum disparo, nenhum item
## aprovado) e retorna false. Valores sujos clampam;
## chaves int ou String (JSON) sao aceitas nos mapas.
## Carregar save ZERA as aprovacoes (seguranca: nada
## dispara por aprovacao esquecida de outra sessao):
## supervisor aprova DEPOIS de aplicar_save().
func aplicar_save(dados: Variant) -> bool:
    ligado = true
    intensidade = 1.0
    limpar_campanha()
    definir_aprovados([])
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    ligado = bool(d.get("ligado", true))
    definir_intensidade(float(d.get("intensidade", 1.0)))
    _ultimo_disparo_tempo_s = float(d.get(
        "ultimo_disparo_tempo_s", -1.0))
    _total_disparos = maxi(int(d.get("total_disparos", 0)), 0)
    _disparos_por_dia = _mapa_int_int(
        d.get("disparos_por_dia", {}))
    _disparos_por_semana = _mapa_int_int(
        d.get("disparos_por_semana", {}))
    _ultimo_dia_item = _mapa_str_int(
        d.get("ultimo_dia_item", {}))
    _total_item = _mapa_str_int(d.get("total_item", {}))
    return true


func _mapa_int_int(valor: Variant) -> Dictionary:
    var saida: Dictionary = {}
    if valor is Dictionary:
        for chave in (valor as Dictionary).keys():
            var n := int((valor as Dictionary)[chave])
            if n > 0:
                saida[int(chave)] = n
    return saida


func _mapa_str_int(valor: Variant) -> Dictionary:
    var saida: Dictionary = {}
    if valor is Dictionary:
        for chave in (valor as Dictionary).keys():
            var n := int((valor as Dictionary)[chave])
            if n > 0:
                saida[String(chave)] = n
    return saida


## Aliases no molde de semana_rotina.gd, p/ o supervisor
## ligar do jeito que preferir.
func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)
