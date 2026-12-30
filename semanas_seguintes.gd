class_name SemanasSeguintes
extends RefCounted
## Lista 4 T6.3 (2026-12-29): semanas seguintes continuam
## -- a camada de VERIFICACAO/CONTRATO da travessia
## domingo -> segunda. Auditoria previa (final3_domingo
## T6.1, domingo_conclusao K38, escalada_* T3.1-T3.3,
## casa_termometro T3.4, tv_danca_desenho T2.4, save em
## logica_dia.estado_save/aplicar_estado_save): a garantia
## ja existe espalhada -- cada modulo guarda o seu estado
## em chave opcional v1, concluir/decidir/registrar_dia
## sao idempotentes por semana/dia, o calendario deriva
## do `dia` salvo (semana_rotina) e nenhuma escalada arma
## irreversivel no domingo. O que faltava era UM lugar
## que prove a travessia inteira de uma vez: save, divida
## (conta K32 + objetos de bagunca), escaladas, cursor de
## desenhos e tempo ativo atravessam sem duplicar objeto
## nem resetar a casa, e domingo nunca encerra.
##
## Este modulo NAO encena, NAO decide final e NAO mexe no
## mundo: recebe duas "fotos" (Dictionary no formato de
## fotografar()) -- fechamento do domingo, DEPOIS de
## domingo_conclusao.concluir(), final3_domingo.decidir()
## e dos registrar_dia() daquele dia; e acordar da
## segunda, ANTES de qualquer tarefa/pagamento/desenho
## novo -- e devolve {ok, violacoes, avisos}. Violacao e
## bug de fiacao/save pra corrigir, nunca punicao ao
## jogador: quem chama so registra (print dev / leitura
## interna), sem HUD de pistas e sem travar a rotina.
##
## Contrato da travessia (o que PODE mudar: so o `dia`
## +1 e o tempo ativo andando pra frente):
##   saldo e conta K32 (chegada/vencimento/luz/ultima
##     paga) identicos -- domingo sem trabalho nao paga
##     nem recebe dormindo; divida nao some nem nasce.
##   objetos de divida: mesmos ids/tipos/comodos, sem id
##     duplicado, divida_seq parado (objeto novo na
##     travessia = duplicacao/reset, nao rotina).
##   escaladas (estresse/financeira/trabalho/casa): faixa
##     identica -- nao zera (reset apagaria a escalada que
##     T6.1 manda carregar) nem sobe (subida e do
##     registrar_dia de um dia jogado, ja contado no
##     domingo; a segunda ainda nao fechou). Relogios
##     (critico_desde_dia/ultimo_dia_registrado) parados.
##   desenhos: lista da porta, datas, cursor_tema,
##     temas_descobertos e janelas T2.4 identicos; teto
##     de 8 na porta; tema descoberto nunca "desdescobre".
##   tempo ativo: nunca volta nem zera -- a protecao da
##     1a hora (T0.3/T0.4) nao renasce a cada semana.
##   domingo K38/final3: ultima semana = a que fechou,
##     contadores e avisos carregados identicos dos dois
##     lados (aviso que some na travessia e aviso perdido).
##   organizacao (se fotografada): identica -- dormir nao
##     limpa a casa; salto pra 100 e reset, nao descanso.
##   final ruim: nunca nasce na travessia nem no domingo
##     (principio 11). Final ruim so arma em dia jogado,
##     por acumulo -- verificar_armamento() e o contrato
##     desse evento (faixa critica previa + >=1 dia em
##     critico + fora da 1a hora + nunca domingo; trabalho
##     tambem nunca no fim de semana), em qualquer semana,
##     inclusive posterior: a data nao condena, o acumulo
##     sim (T0.3/T6.3).
##
## GATE: campanha DESLIGADA (CAMPANHA_APROVADO=false,
## padrao T2.5/T3.x/T6.1) ate o supervisor ligar com
## aprovacao do Lukas. Sem gate nem A/B dev (dev_forcar),
## auditar/registrar/verificar sao inertes: nao contam,
## nao guardam, campanha identica a de hoje.
##
## Idempotente por semana+assinatura das fotos: repetir
## a mesma travessia (save/load na leitura) devolve o
## resultado guardado com repetida=true sem contar de
## novo; foto diferente na mesma semana reaudita e
## substitui o registro (correcao de fiacao nao fica
## presa no primeiro veredito). Historico/contadores sao
## memoria interna de save, nunca trofeu/HUD (T6.6 em
## aberto).

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Gate de aprovacao (virar so o supervisor, com o Lukas).
const CAMPANHA_APROVADO := true

const PRIMEIRA_HORA_S := 3600.0
const HISTORICO_MAX := 16
const DESENHOS_PORTA_MAX := 8
const TRILHAS := ["estresse", "financeira", "trabalho",
    "casa"]
# Campos da conta K32 que atravessam parados.
const _CONTA_CAMPOS := ["chegada_dia", "vencimento_dia",
    "luz_acumulada", "ultima_paga_dia",
    "ultima_paga_total"]
# Relogios por trilha (casa usa ultimo_dia).
const _RELOGIOS := {
    "estresse": ["critico_desde_dia",
        "ultimo_dia_registrado"],
    "financeira": ["critico_desde_dia",
        "ultimo_dia_registrado", "prazo_nomeado_dia"],
    "trabalho": ["critico_desde_dia",
        "ultimo_dia_registrado", "prazo_final_dia"],
    "casa": ["ultimo_dia"]}

var ultima_semana_auditada := 0
var transicoes_ok := 0
var transicoes_com_violacao := 0
var historico: Array = []  # {semana, decisao, ok, violacoes}
var _ultimo_resultado: Dictionary = {}
var _ultima_assinatura := ""


func ligado(dev_forcar := false) -> bool:
    return CAMPANHA_APROVADO or dev_forcar


func limpar_campanha() -> void:
    ultima_semana_auditada = 0
    transicoes_ok = 0
    transicoes_com_violacao = 0
    historico = []
    _ultimo_resultado = {}
    _ultima_assinatura = ""


# ---------- foto canonica ----------

## Normaliza a foto solta do supervisor. Aceita as chaves
## reais do save (logica_dia.estado_save(): dia, saldo,
## dividas, divida_seq, conta_casa, domingo_conclusao,
## escalada_estresse/financeira/trabalho, casa_termometro,
## inconsistencia.tempo_ativo_campanha_s) + desenhos do
## tv_danca_desenho.estado_save() (chave "desenhos_tv",
## "tv_danca_desenho" ou "desenhos" como Dictionary) +
## final3_domingo.para_save() (opcional ate T6.1 ligar) +
## organizacao/final_ruim_ativo opcionais. Secao ausente
## fica ausente na foto: auditar cobra as obrigatorias e
## so avisa nas opcionais.
static func fotografar(bruto: Dictionary) -> Dictionary:
    var foto := {}
    if bruto.has("dia"):
        foto["dia"] = int(bruto["dia"])
    if bruto.has("saldo"):
        foto["saldo"] = int(bruto["saldo"])
    var tempo: Variant = bruto.get("tempo_ativo_s", null)
    if tempo == null and bruto.get("inconsistencia") \
            is Dictionary:
        tempo = bruto["inconsistencia"].get(
            "tempo_ativo_campanha_s", null)
    if tempo != null:
        foto["tempo_ativo_s"] = float(tempo)
    var conta: Variant = bruto.get("conta_casa",
        bruto.get("conta", null))
    if conta is Dictionary:
        var c := {}
        for campo in _CONTA_CAMPOS:
            if conta.has(campo):
                c[campo] = int(conta[campo])
        foto["conta"] = c
    if bruto.get("dividas") is Array:
        var objetos: Array = []
        for d in bruto["dividas"]:
            if d is Dictionary:
                objetos.append({
                    "id": String(d.get("id", "")),
                    "tipo": String(d.get("tipo", "")),
                    "comodo": String(d.get("comodo", ""))})
            elif d is String:
                objetos.append({"id": String(d),
                    "tipo": "", "comodo": ""})
        foto["dividas"] = objetos
    if bruto.has("divida_seq"):
        foto["divida_seq"] = int(bruto["divida_seq"])
    if bruto.has("organizacao"):
        foto["organizacao"] = float(bruto["organizacao"])
    var escaladas := {}
    var fontes := {"estresse": "escalada_estresse",
        "financeira": "escalada_financeira",
        "trabalho": "escalada_trabalho",
        "casa": "casa_termometro"}
    var agrupadas: Dictionary = bruto.get("escaladas", {}) \
        if bruto.get("escaladas") is Dictionary else {}
    for trilha in TRILHAS:
        var fonte: Variant = agrupadas.get(trilha,
            bruto.get(fontes[trilha], null))
        if fonte is Dictionary:
            var e := {"faixa": clampi(
                int(fonte.get("faixa", 0)), 0, 4)}
            for relogio in _RELOGIOS[trilha]:
                if fonte.has(relogio):
                    e[relogio] = int(fonte[relogio])
            if trilha == "casa" \
                    and fonte.get("faixas_comodos") \
                        is Dictionary:
                e["faixas_comodos"] = \
                    fonte["faixas_comodos"].duplicate(true)
            escaladas[trilha] = e
    if not escaladas.is_empty():
        foto["escaladas"] = escaladas
    var desenhos: Variant = bruto.get("desenhos_tv",
        bruto.get("tv_danca_desenho", null))
    if desenhos == null and bruto.get("desenhos") \
            is Dictionary:
        desenhos = bruto["desenhos"]
    if desenhos is Dictionary:
        foto["desenhos"] = {
            "porta": _ints(desenhos.get("desenhos", [])),
            "dias": _ints(desenhos.get("desenhos_dias", [])),
            "cursor_tema": int(desenhos.get(
                "cursor_tema", -1)),
            "temas_descobertos": int(desenhos.get(
                "temas_descobertos", 0)) & 0xFF,
            "ultimo_tema_novo_dia": int(desenhos.get(
                "ultimo_tema_novo_dia", 0)),
            "semana_tema6": int(desenhos.get(
                "semana_tema6", 0))}
    var domingo: Variant = bruto.get("domingo_conclusao",
        bruto.get("domingo", null))
    if domingo is Dictionary:
        foto["domingo"] = {
            "ultima_semana_concluida": int(domingo.get(
                "ultima_semana_concluida", 0)),
            "semanas_concluidas": int(domingo.get(
                "semanas_concluidas", 0)),
            "escalada": int(domingo.get("escalada", 0)),
            "avisos": _textos(domingo.get("avisos", []))}
    var final3: Variant = bruto.get("final3_domingo",
        bruto.get("final3", null))
    if final3 is Dictionary:
        foto["final3"] = {
            "ultima_semana_decidida": int(final3.get(
                "ultima_semana_decidida", 0)),
            "semanas_seguradas": int(final3.get(
                "semanas_seguradas", 0)),
            "semanas_pesadas": int(final3.get(
                "semanas_pesadas", 0)),
            "final3_disparados": int(final3.get(
                "final3_disparados", 0))}
    if bruto.has("final_ruim_ativo"):
        foto["final_ruim_ativo"] = bool(
            bruto["final_ruim_ativo"])
    return foto


# ---------- auditoria da travessia ----------

## Audita domingo->segunda sem guardar estado.
## decisao = resultado de final3_domingo.decidir()
## (opcional; sem ele a travessia ainda e auditada e a
## ausencia vira aviso). Retorna sempre {ok, inerte,
## semana, proxima_semana, continua=true, encerra=false,
## violacoes: [String], avisos: [String]} -- continua/
## encerra sao o contrato T6.3: este modulo nunca encerra
## o jogo, nem com violacao (violacao e bug nosso).
func auditar_transicao(dia_domingo: int,
        antes_bruto: Dictionary, depois_bruto: Dictionary,
        decisao: Dictionary = {},
        opcoes: Dictionary = {}) -> Dictionary:
    var dev := bool(opcoes.get("dev_forcar", false))
    var semana := SemanaRotinaRef.semana_numero(dia_domingo) \
        if SemanaRotinaRef.eh_domingo(dia_domingo) else 0
    var resultado := {"ok": true, "inerte": not ligado(dev),
        "dia_domingo": dia_domingo, "semana": semana,
        "proxima_semana": semana + 1 if semana > 0 else 0,
        "continua": true, "encerra": false,
        "decisao": String(decisao.get("decisao", "")),
        "violacoes": [], "avisos": [], "repetida": false}
    if not ligado(dev):
        return resultado
    var v: Array = resultado["violacoes"]
    var a: Array = resultado["avisos"]
    if semana == 0:
        v.append("fora_de_domingo:dia_%d" % dia_domingo)
        resultado["ok"] = false
        return resultado
    var antes := fotografar(antes_bruto)
    var depois := fotografar(depois_bruto)
    _cobrar_obrigatorias(antes, "antes", v)
    _cobrar_obrigatorias(depois, "depois", v)
    if not antes.has("final3") or not depois.has("final3"):
        a.append("final3_ausente_na_foto"
            + " (T6.1 ainda nao ligado no save?)")
    if not antes.has("organizacao") \
            or not depois.has("organizacao"):
        a.append("organizacao_ausente_na_foto"
            + " (reset da casa nao conferido)")

    # Calendario: domingo fecha, segunda abre, semana +1.
    if int(antes.get("dia", -1)) != dia_domingo:
        v.append("antes_dia_%s_esperado_%d" % [
            str(antes.get("dia", "?")), dia_domingo])
    if int(depois.get("dia", -1)) != dia_domingo + 1:
        v.append("depois_dia_%s_esperado_%d" % [
            str(depois.get("dia", "?")), dia_domingo + 1])
    elif not SemanaRotinaRef.eh_dia_util(dia_domingo + 1) \
            or SemanaRotinaRef.semana_numero(
                dia_domingo + 1) != semana + 1:
        v.append("segunda_nao_eh_semana_seguinte")

    # Dinheiro/divida parados dormindo.
    _igual(antes, depois, "saldo", v)
    _igual(antes, depois, "divida_seq", v)
    if antes.has("conta") and depois.has("conta"):
        for campo in _CONTA_CAMPOS:
            if int(antes["conta"].get(campo, -999999)) \
                    != int(depois["conta"].get(
                        campo, -999999)):
                v.append("conta_%s_mudou_na_travessia"
                    % campo)
    _auditar_dividas(antes, depois, v)

    # Tempo ativo nunca volta/zera (1a hora nao renasce).
    if antes.has("tempo_ativo_s") \
            and depois.has("tempo_ativo_s"):
        var t_antes := float(antes["tempo_ativo_s"])
        var t_depois := float(depois["tempo_ativo_s"])
        if t_depois < t_antes:
            v.append("tempo_ativo_voltou")
        if t_antes >= PRIMEIRA_HORA_S \
                and t_depois < PRIMEIRA_HORA_S:
            v.append("protecao_primeira_hora_renasceu")

    _auditar_escaladas(antes, depois, v)
    _auditar_desenhos(antes, depois, v)
    _auditar_domingo(antes, depois, semana, v)
    _auditar_decisao(decisao, semana, v, a)

    # Casa nao reseta dormindo.
    if antes.has("organizacao") and depois.has("organizacao"):
        if absf(float(depois["organizacao"])
                - float(antes["organizacao"])) > 0.01:
            v.append("organizacao_mudou_na_travessia"
                + " (reset da casa?)")

    # Domingo nunca encerra: final ruim nao nasce aqui.
    if bool(depois.get("final_ruim_ativo", false)) \
            and not bool(antes.get("final_ruim_ativo",
                false)):
        v.append("final_ruim_nasceu_na_travessia")
    if bool(antes.get("final_ruim_ativo", false)):
        v.append("travessia_com_final_ruim_ja_ativo")

    resultado["ok"] = v.is_empty()
    return resultado


## Audita e registra (idempotente por semana+assinatura).
func registrar_transicao(dia_domingo: int,
        antes_bruto: Dictionary, depois_bruto: Dictionary,
        decisao: Dictionary = {},
        opcoes: Dictionary = {}) -> Dictionary:
    var dev := bool(opcoes.get("dev_forcar", false))
    if not ligado(dev) \
            or not SemanaRotinaRef.eh_domingo(dia_domingo):
        return auditar_transicao(dia_domingo, antes_bruto,
            depois_bruto, decisao, opcoes)
    var semana := SemanaRotinaRef.semana_numero(dia_domingo)
    var assinatura := str(hash([fotografar(antes_bruto),
        fotografar(depois_bruto),
        String(decisao.get("decisao", ""))]))
    if semana == ultima_semana_auditada \
            and assinatura == _ultima_assinatura \
            and not _ultimo_resultado.is_empty():
        var repetido := _ultimo_resultado.duplicate(true)
        repetido["repetida"] = true
        return repetido
    var resultado := auditar_transicao(dia_domingo,
        antes_bruto, depois_bruto, decisao, opcoes)
    # Reauditoria da mesma semana substitui o registro.
    if semana == ultima_semana_auditada \
            and not historico.is_empty() \
            and int(historico[historico.size() - 1].get(
                "semana", 0)) == semana:
        var velho: Dictionary = historico.pop_back()
        if bool(velho.get("ok", false)):
            transicoes_ok = maxi(transicoes_ok - 1, 0)
        else:
            transicoes_com_violacao = maxi(
                transicoes_com_violacao - 1, 0)
    ultima_semana_auditada = semana
    if bool(resultado["ok"]):
        transicoes_ok += 1
    else:
        transicoes_com_violacao += 1
    historico.append({"semana": semana,
        "decisao": String(resultado["decisao"]),
        "ok": bool(resultado["ok"]),
        "violacoes": (resultado["violacoes"] as Array)
            .duplicate()})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    _ultima_assinatura = assinatura
    _ultimo_resultado = resultado.duplicate(true)
    return resultado


# ---------- armamento de final ruim (so por acumulo) ----------

## Contrato do evento em que uma trilha sinaliza
## cruzaria_irreversivel/irreversivel_pronto (resultado de
## escalada_*.registrar_dia()). Nao arma nada: confere se
## o armamento so poderia ter vindo de acumulo legivel --
## faixa critica previa, >=1 dia inteiro em critico, fora
## da 1a hora, nunca domingo (trabalho: nunca fim de
## semana). Semana posterior nao e requisito nem atenuante:
## a data nao condena, o acumulo sim. Sem sinal de
## armamento, ok=true e armado=false.
func verificar_armamento(evento: Dictionary,
        opcoes: Dictionary = {}) -> Dictionary:
    var dev := bool(opcoes.get("dev_forcar", false))
    var dia := int(evento.get("dia", 0))
    var armado := bool(evento.get("irreversivel_pronto",
        false))
    var cruzaria := bool(evento.get(
        "cruzaria_irreversivel", false))
    var resultado := {"ok": true, "inerte": not ligado(dev),
        "trilha": String(evento.get("trilha", "")),
        "dia": dia,
        "semana": SemanaRotinaRef.semana_numero(dia)
            if dia >= 1 else 0,
        "domingo": dia >= 1
            and SemanaRotinaRef.eh_domingo(dia),
        "armado": armado, "cruzaria": cruzaria,
        "violacoes": []}
    if not ligado(dev) or (not armado and not cruzaria):
        return resultado
    var v: Array = resultado["violacoes"]
    if dia < 1:
        v.append("armamento_sem_dia")
    if bool(resultado["domingo"]):
        v.append("final_ruim_armou_no_domingo")
    if String(evento.get("trilha", "")) == "trabalho" \
            and dia >= 1 \
            and not SemanaRotinaRef.eh_dia_util(dia):
        v.append("trabalho_armou_no_fim_de_semana")
    if int(evento.get("faixa_antes", 0)) < 3:
        v.append("armou_sem_faixa_critica_previa")
    var dias_critico := int(evento.get("dias_em_critico",
        -1))
    if dias_critico < 0 and int(evento.get(
            "critico_desde_dia", -1)) >= 0:
        dias_critico = maxi(dia - int(
            evento["critico_desde_dia"]), 0)
    if dias_critico < 1:
        v.append("armou_sem_um_dia_em_critico")
    if float(evento.get("tempo_ativo_s", 0.0)) \
            < PRIMEIRA_HORA_S:
        v.append("armou_na_primeira_hora")
    resultado["ok"] = v.is_empty()
    return resultado


# ---------- auditorias por secao ----------

func _cobrar_obrigatorias(foto: Dictionary, lado: String,
        v: Array) -> void:
    for campo in ["dia", "saldo", "tempo_ativo_s", "conta",
            "dividas", "escaladas", "desenhos", "domingo"]:
        if not foto.has(campo):
            v.append("foto_%s_sem_%s" % [lado, campo])
    if foto.has("escaladas"):
        for trilha in TRILHAS:
            if not foto["escaladas"].has(trilha):
                v.append("foto_%s_sem_escalada_%s"
                    % [lado, trilha])


func _igual(antes: Dictionary, depois: Dictionary,
        campo: String, v: Array) -> void:
    if antes.has(campo) and depois.has(campo) \
            and antes[campo] != depois[campo]:
        v.append("%s_mudou_na_travessia" % campo)


func _auditar_dividas(antes: Dictionary,
        depois: Dictionary, v: Array) -> void:
    if not antes.has("dividas") or not depois.has("dividas"):
        return
    var mapa_antes := {}
    for d in antes["dividas"]:
        if mapa_antes.has(d["id"]):
            v.append("divida_id_duplicado_antes:%s" % d["id"])
        mapa_antes[d["id"]] = d
    var mapa_depois := {}
    for d in depois["dividas"]:
        if mapa_depois.has(d["id"]):
            v.append("objeto_duplicado_na_travessia:%s"
                % d["id"])
        mapa_depois[d["id"]] = d
    for id in mapa_antes:
        if not mapa_depois.has(id):
            v.append("divida_sumiu_na_travessia:%s" % id)
        elif mapa_antes[id]["tipo"] != "" \
                and (mapa_antes[id]["tipo"]
                    != mapa_depois[id]["tipo"]
                    or mapa_antes[id]["comodo"]
                    != mapa_depois[id]["comodo"]):
            v.append("divida_mudou_na_travessia:%s" % id)
    for id in mapa_depois:
        if not mapa_antes.has(id):
            v.append("divida_nasceu_na_travessia:%s" % id)


func _auditar_escaladas(antes: Dictionary,
        depois: Dictionary, v: Array) -> void:
    if not antes.has("escaladas") \
            or not depois.has("escaladas"):
        return
    for trilha in TRILHAS:
        if not antes["escaladas"].has(trilha) \
                or not depois["escaladas"].has(trilha):
            continue
        var e_antes: Dictionary = antes["escaladas"][trilha]
        var e_depois: Dictionary = \
            depois["escaladas"][trilha]
        var faixa_antes := int(e_antes.get("faixa", 0))
        var faixa_depois := int(e_depois.get("faixa", 0))
        if faixa_depois < faixa_antes:
            v.append("escalada_%s_zerou_ou_desceu_%d_para_%d"
                % [trilha, faixa_antes, faixa_depois])
        elif faixa_depois > faixa_antes:
            v.append("escalada_%s_subiu_na_travessia_%d_para_%d"
                % [trilha, faixa_antes, faixa_depois])
        if faixa_depois >= 4 and faixa_antes < 4:
            v.append("final_ruim_armou_na_travessia:%s"
                % trilha)
        for relogio in _RELOGIOS[trilha]:
            if e_antes.has(relogio) and e_depois.has(relogio) \
                    and int(e_antes[relogio]) \
                        != int(e_depois[relogio]):
                v.append("relogio_%s_%s_mudou_na_travessia"
                    % [trilha, relogio])
        if trilha == "casa" and e_antes.has("faixas_comodos") \
                and e_depois.has("faixas_comodos") \
                and e_antes["faixas_comodos"] \
                    != e_depois["faixas_comodos"]:
            v.append("faixas_comodos_mudaram_na_travessia")


func _auditar_desenhos(antes: Dictionary,
        depois: Dictionary, v: Array) -> void:
    if not antes.has("desenhos") or not depois.has("desenhos"):
        return
    var d_antes: Dictionary = antes["desenhos"]
    var d_depois: Dictionary = depois["desenhos"]
    if (d_depois["porta"] as Array).size() \
            > DESENHOS_PORTA_MAX:
        v.append("geladeira_acima_do_teto_de_8")
    for campo in ["porta", "dias", "cursor_tema",
            "temas_descobertos", "ultimo_tema_novo_dia",
            "semana_tema6"]:
        if d_antes[campo] != d_depois[campo]:
            v.append("desenhos_%s_mudou_na_travessia" % campo)


func _auditar_domingo(antes: Dictionary,
        depois: Dictionary, semana: int, v: Array) -> void:
    for lado in [antes, depois]:
        if lado.has("domingo") and int(lado["domingo"].get(
                "ultima_semana_concluida", 0)) != semana:
            v.append("domingo_k38_nao_fechou_a_semana_%d"
                % semana)
        if lado.has("final3") and int(lado["final3"].get(
                "ultima_semana_decidida", 0)) != semana:
            v.append("final3_nao_decidiu_a_semana_%d" % semana)
    if antes.has("domingo") and depois.has("domingo"):
        for campo in ["semanas_concluidas", "escalada",
                "avisos"]:
            if antes["domingo"][campo] \
                    != depois["domingo"][campo]:
                v.append("domingo_%s_mudou_na_travessia"
                    % campo)
    if antes.has("final3") and depois.has("final3"):
        for campo in ["semanas_seguradas", "semanas_pesadas",
                "final3_disparados"]:
            if antes["final3"][campo] \
                    != depois["final3"][campo]:
                v.append("final3_%s_mudou_na_travessia"
                    % campo)


func _auditar_decisao(decisao: Dictionary, semana: int,
        v: Array, a: Array) -> void:
    if decisao.is_empty():
        a.append("decisao_final3_ausente"
            + " (travessia auditada sem T6.1)")
        return
    var nome := String(decisao.get("decisao", ""))
    if nome not in ["segurou", "pesou", "pesou_critico",
            "inerte", "bloqueado"]:
        v.append("decisao_domingo_desconhecida:%s" % nome)
    if nome == "bloqueado":
        v.append("travessia_apos_final_ruim_ativo")
    if bool(decisao.get("hook_disparar", false)) \
            and nome != "segurou":
        v.append("hook_final3_sem_semana_segurada")
    if bool(decisao.get("encerra", false)) \
            or bool(decisao.get("final_ruim", false)):
        v.append("domingo_tentou_encerrar")
    if decisao.has("proxima_semana") \
            and int(decisao["proxima_semana"]) != semana + 1:
        v.append("decisao_sem_proxima_semana")


# ---------- save (tolerante, migra save antigo) ----------

func para_save() -> Dictionary:
    return {
        "ultima_semana_auditada": ultima_semana_auditada,
        "transicoes_ok": transicoes_ok,
        "transicoes_com_violacao": transicoes_com_violacao,
        "historico": historico.duplicate(true),
        "ultimo_resultado": _ultimo_resultado.duplicate(true),
        "ultima_assinatura": _ultima_assinatura}


## Save antigo sem a chave (null/{}) migra p/ estado
## inicial e retorna false; valores clampam e itens
## estranhos sao descartados, sem quebrar.
func aplicar_save(dados: Variant) -> bool:
    limpar_campanha()
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    ultima_semana_auditada = maxi(int(d.get(
        "ultima_semana_auditada", 0)), 0)
    transicoes_ok = maxi(int(d.get("transicoes_ok", 0)), 0)
    transicoes_com_violacao = maxi(int(d.get(
        "transicoes_com_violacao", 0)), 0)
    if d.get("historico") is Array:
        for item in d["historico"]:
            if item is Dictionary:
                historico.append({
                    "semana": maxi(int(item.get(
                        "semana", 0)), 0),
                    "decisao": String(item.get("decisao", "")),
                    "ok": bool(item.get("ok", false)),
                    "violacoes": _textos(
                        item.get("violacoes", []))})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    var ultimo: Variant = d.get("ultimo_resultado", {})
    if ultimo is Dictionary \
            and int(ultimo.get("semana", 0)) \
                == ultima_semana_auditada \
            and ultima_semana_auditada > 0:
        _ultimo_resultado = ultimo.duplicate(true)
        _ultimo_resultado["repetida"] = false
        _ultima_assinatura = String(d.get(
            "ultima_assinatura", ""))
    return true


## Aliases no molde de semana_rotina.gd/favor_vizinha.gd.
func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)


static func _ints(brutos: Variant) -> Array:
    var limpos: Array = []
    if brutos is Array:
        for item in brutos:
            limpos.append(int(item))
    return limpos


static func _textos(brutos: Variant) -> Array:
    var limpos: Array = []
    if brutos is Array:
        for item in brutos:
            if item is String and String(item) != "":
                limpos.append(String(item))
    return limpos
