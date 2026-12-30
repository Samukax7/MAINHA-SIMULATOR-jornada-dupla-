class_name DomingoConclusao
extends RefCounted
## K38 (2026-12-28): domingo de conclusao da semana.
## Modulo puro (sem cena/HUD/draw call): a logica_dia
## chama concluir() ao fechar o domingo (leitura do dia
## existente) e mostra o texto retornado; o celular le
## texto_celular(). Domingo segue rotina comum sem
## trabalho (K8) e visitas podem aumentar (K8) -- aqui e
## so o checkpoint de leitura do desempenho.
##
## Regras do Lukas: NAO e tela de final, sem nota, sem
## trofeu, sem ranking, sem "mae do ano", e domingo nunca
## encerra o jogo. Desempenho ok -> semana conclui e a
## rotina continua; desempenho ruim sem evento pesado ->
## avisos/escalada carregam pra semana seguinte. So evento
## pesado por acumulo encerra, em qualquer dia (Lista 4 --
## terror/finais NAO implementados aqui, nem as condicoes
## exatas de "algo pesado": isso e decisao do Lukas).
##
## Desenho inicial AJUSTAVEL (nao canon fechado): a
## leitura usa so sinais que ja existem (conta atrasada
## K32, saldo, estresse, dividas, cobrancas, organizacao)
## e a semana "pesa" com SINAIS_PARA_APERTADA ou mais
## sinais ao mesmo tempo. Os limiares abaixo sao o ponto
## de calibragem do playtest; nenhum numero vira nota
## exibida. Escalada e so memoria suave (0..3): semana
## apertada soma, semana que segura desce um degrau, e os
## avisos ficam no celular ate a proxima conclusao.

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Limiares do desenho inicial (ajustaveis, nao canon).
const ESTRESSE_ALTO := 75.0
const DIVIDAS_MUITAS := 5
const COBRANCAS_MUITAS := 3
const ORGANIZACAO_BAIXA := 35.0
const SINAIS_PARA_APERTADA := 2
const ESCALADA_MAX := 3
const HISTORICO_MAX := 8
const FOTOS_NO_TEXTO := 6

var ultima_semana_concluida := 0
var semanas_concluidas := 0
var ultima_apertada := false
var escalada := 0
var avisos: Array = []      # motivos carregados (String)
var historico: Array = []   # {semana, dia, apertada, motivos}
var _ultimo_resultado: Dictionary = {}


# ---------- leitura de desempenho (pura) ----------

## sinais: {estresse, dividas, cobrancas, organizacao,
## saldo, conta_atrasada}. Retorna {apertada, motivos}.
## Motivo e frase legivel, nunca nota/ponto exibido.
static func avaliar(sinais: Dictionary) -> Dictionary:
    var motivos: Array = []
    if bool(sinais.get("conta_atrasada", false)):
        motivos.append("conta da casa atrasada")
    if int(sinais.get("saldo", 0)) < 0:
        motivos.append("saldo no negativo")
    if float(sinais.get("estresse", 0.0)) >= ESTRESSE_ALTO:
        motivos.append("estresse dela alto ao fechar " \
            + "a semana")
    var dividas := int(sinais.get("dividas", 0))
    if dividas >= DIVIDAS_MUITAS:
        motivos.append("bagunça acumulada na casa " \
            + "(%d dívida(s))" % dividas)
    var cobrancas := int(sinais.get("cobrancas", 0))
    if cobrancas >= COBRANCAS_MUITAS:
        motivos.append("cobranças esperando resposta " \
            + "(%d)" % cobrancas)
    if float(sinais.get("organizacao", 100.0)) \
            < ORGANIZACAO_BAIXA:
        motivos.append("casa pouco organizada")
    return {"apertada": motivos.size() \
        >= SINAIS_PARA_APERTADA, "motivos": motivos}


# ---------- conclusao (idempotente por semana) ----------

## Fecha a semana do domingo `dia_domingo`. fotos =
## legendas do album K28 da semana; desenhos = temas dos
## desenhos K23 com data na semana; desenhos_porta = total
## atual na geladeira. Fora de domingo retorna {} (nada
## conclui por data errada); repetir a mesma semana
## retorna o resultado guardado com repetida=true, sem
## somar escalada/historico de novo.
func concluir(dia_domingo: int, sinais: Dictionary,
        fotos: Array, desenhos: Array,
        desenhos_porta: int) -> Dictionary:
    if not SemanaRotinaRef.eh_domingo(dia_domingo):
        return {}
    var semana := SemanaRotinaRef.semana_numero(dia_domingo)
    if semana == ultima_semana_concluida \
            and not _ultimo_resultado.is_empty():
        var repetido := _ultimo_resultado.duplicate(true)
        repetido["repetida"] = true
        return repetido
    var leitura := avaliar(sinais)
    var apertada := bool(leitura["apertada"])
    var motivos: Array = leitura["motivos"]
    if apertada:
        escalada = mini(escalada + 1, ESCALADA_MAX)
        avisos = motivos.duplicate()
    else:
        escalada = maxi(escalada - 1, 0)
        avisos = []
    ultima_semana_concluida = semana
    semanas_concluidas += 1
    ultima_apertada = apertada
    historico.append({"semana": semana, "dia": dia_domingo,
        "apertada": apertada, "motivos": motivos.duplicate()})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    _ultimo_resultado = {"semana": semana,
        "dia": dia_domingo, "apertada": apertada,
        "motivos": motivos.duplicate(), "repetida": false,
        "texto": _texto_conclusao(semana, apertada, motivos,
            fotos, desenhos, desenhos_porta)}
    return _ultimo_resultado.duplicate(true)


func _texto_conclusao(semana: int, apertada: bool,
        motivos: Array, fotos: Array, desenhos: Array,
        desenhos_porta: int) -> String:
    var linhas: Array = []
    linhas.append("— Semana %d fechou (domingo) —" % semana)
    if fotos.is_empty():
        linhas.append("Fotos da semana no celular: " \
            + "nenhuma nova — a semana ficou na memória, " \
            + "sem registro (X fotografa, O abre o álbum)")
    else:
        var mostradas: Array = []
        for legenda in fotos.slice(0, FOTOS_NO_TEXTO):
            mostradas.append(String(legenda))
        var resto := fotos.size() - mostradas.size()
        linhas.append("Fotos da semana no celular: %s%s " \
            % ["; ".join(mostradas),
                " …e mais %d" % resto if resto > 0 else ""]
            + "(O abre o álbum)")
    if desenhos.is_empty():
        linhas.append("Desenhos do filho na semana: " \
            + "nenhum novo com data nesta semana " \
            + "(na porta da geladeira: %d)" % desenhos_porta)
    else:
        var temas: Array = []
        for tema in desenhos:
            temas.append(String(tema))
        linhas.append("Desenhos do filho na semana: %s " \
            % ", ".join(temas)
            + "(na porta da geladeira: %d)" % desenhos_porta)
    if apertada:
        var peso := ""
        if escalada == 2:
            peso = " É a segunda semana seguida pesando" \
                + " — vale olhar com calma."
        elif escalada >= ESCALADA_MAX:
            peso = " Vem pesando há algumas semanas" \
                + " — vale olhar com calma."
        linhas.append(("Leitura da semana: pesou — %s. " \
            + "Nada encerra por ser domingo: os avisos " \
            + "seguem com ela pra semana %d, pra ir " \
            + "resolvendo no ritmo da casa.%s") % [
            ", ".join(motivos), semana + 1, peso])
    else:
        linhas.append(("Leitura da semana: a rotina " \
            + "segurou. Sem nota, sem troféu — amanhã é " \
            + "segunda e a vida segue pra semana %d.")
            % (semana + 1))
    return "\n".join(linhas)


# ---------- celular / acordar (textos curtos) ----------

## Linha da lista da casa no celular: domingo anuncia a
## conclusao da noite; nos outros dias, aviso carregado
## da semana passada (se houver). "" = nada a mostrar.
func texto_celular(dia: int) -> String:
    if SemanaRotinaRef.eh_domingo(dia):
        return "Domingo sem trabalho — à noite, o " \
            + "celular mostra a semana em fotos e desenhos"
    if avisos.is_empty():
        return ""
    var extras := avisos.size() - 1
    return "Da semana passada: %s%s — segue pra " \
        % [String(avisos[0]),
            " (+%d aviso(s))" % extras if extras > 0 else ""] \
        + "resolver sem pressa"


## Aviso ao acordar: domingo anuncia o dia; segunda apos
## semana apertada lembra que os avisos seguem. "" = nada.
func aviso_acordar(dia: int) -> String:
    if SemanaRotinaRef.eh_domingo(dia):
        return "Domingo sem trabalho — casa, filho e " \
            + "visita; à noite a semana fecha no celular"
    if SemanaRotinaRef.indice(dia) == 0 \
            and ultima_apertada \
            and ultima_semana_concluida \
                == SemanaRotinaRef.semana_numero(dia) - 1 \
            and not avisos.is_empty():
        return "os avisos da semana passada seguem " \
            + "com ela: %s" % ", ".join(avisos)
    return ""


# ---------- save (tolerante, migra save antigo) ----------

func para_save() -> Dictionary:
    return {
        "ultima_semana_concluida": ultima_semana_concluida,
        "semanas_concluidas": semanas_concluidas,
        "ultima_apertada": ultima_apertada,
        "escalada": escalada,
        "avisos": avisos.duplicate(),
        "historico": historico.duplicate(true),
        "ultimo_resultado": _ultimo_resultado.duplicate(true)}


## Save antigo sem a chave (null/{}) migra p/ estado
## inicial e retorna false; valores fora da faixa clampam
## e itens estranhos sao descartados, sem quebrar.
func aplicar_save(dados: Variant) -> bool:
    ultima_semana_concluida = 0
    semanas_concluidas = 0
    ultima_apertada = false
    escalada = 0
    avisos = []
    historico = []
    _ultimo_resultado = {}
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    ultima_semana_concluida = maxi(int(d.get(
        "ultima_semana_concluida", 0)), 0)
    semanas_concluidas = maxi(int(d.get(
        "semanas_concluidas", 0)), 0)
    ultima_apertada = bool(d.get("ultima_apertada", false))
    escalada = clampi(int(d.get("escalada", 0)),
        0, ESCALADA_MAX)
    for aviso in d.get("avisos", []):
        if aviso is String and String(aviso) != "":
            avisos.append(String(aviso))
    for item in d.get("historico", []):
        if item is Dictionary:
            historico.append({
                "semana": maxi(int(item.get("semana", 0)), 0),
                "dia": maxi(int(item.get("dia", 0)), 0),
                "apertada": bool(item.get("apertada", false)),
                "motivos": _motivos_limpos(
                    item.get("motivos", []))})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    var ultimo: Variant = d.get("ultimo_resultado", {})
    if ultimo is Dictionary \
            and int(ultimo.get("semana", 0)) \
                == ultima_semana_concluida \
            and ultima_semana_concluida > 0:
        _ultimo_resultado = {
            "semana": ultima_semana_concluida,
            "dia": maxi(int(ultimo.get("dia", 0)), 0),
            "apertada": bool(ultimo.get("apertada", false)),
            "motivos": _motivos_limpos(
                ultimo.get("motivos", [])),
            "repetida": false,
            "texto": String(ultimo.get("texto", ""))}
    return true


func _motivos_limpos(brutos: Variant) -> Array:
    var limpos: Array = []
    if brutos is Array:
        for motivo in brutos:
            if motivo is String and String(motivo) != "":
                limpos.append(String(motivo))
    return limpos


## Aliases no molde de semana_rotina.gd/favor_vizinha.gd.
func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)
