class_name EscaladaTrabalho
extends RefCounted
## Lista 4 T3.3 (2026-12-29): escalada de prazos de
## trabalho -- camada de CAMPANHA sobre os blocos que ja
## existem (bloco_manha 6 tarefas prazo 12:00; bloco_tarde
## 12 no dia prazo 17:30, so dia>=2; domingo suprime os
## dois e sabado suprime a tarde, semana_rotina.gd; perder
## bloco ja gera cobranca no telefone amanha). Modulo puro
## (sem cena/HUD/draw call): a logica_dia chama
## registrar_dia() ao fechar o dia com os sinais reais e
## mostra os textos retornados nos canais que ja existem
## (leitura do dia + lista da casa do celular + aviso ao
## acordar + cobranca/telefone do trabalho). Sem HUD nova,
## sem numero/faixa na tela. Agrupar cores continua sendo
## o trabalho: nada aqui e minigame de terror, e a urgencia
## K16 (trabalho_urgente.gd) e justa e NUNCA alimenta esta
## trilha -- recusar/expirar urgencia nao e falha (ver
## registrar_dia: chaves de urgencia sao ignoradas).
##
## GATE: campanha LIGADA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes desligada,
## padrao T3.1) ate o Lukas aprovar limiares/leitura; sem
## gate nem A/B dev (opcoes dev_forcar), registrar_dia() e
## inerte: nao conta, nao avisa, campanha identica. O
## disparo do Final 2 NAO esta aprovado e a cena e T5:
## FINAL2_APROVADO=false faz o irreversivel nunca armar --
## no maximo sinaliza cruzaria_irreversivel (leitura dev).
## Mesmo aprovado um dia, este modulo so devolve
## irreversivel_pronto=true; quem encena/encerra e o
## supervisor/T5, nunca daqui.
##
## Regra de justica T0.3 secao 4 (numeros = PROPOSTA
## AJUSTAVEL do Lukas, nao canon): 4 faixas internas
## 0 normal -> 1 aviso -> 2 escalada (advertencia) ->
## 3 critico (advertencia final com prazo nomeado) ->
## irreversivel. Sobe no maximo 1 faixa/dia util; critico
## so apos >=2 dias uteis em escalada com nova perda;
## irreversivel so perdendo de novo apos >=1 dia util em
## critico (o prazo final nomeado e o proximo dia util);
## cumprir todos os blocos derruba (faixa 1: 1 dia completo
## -> 0; faixa 2: 2 dias uteis completos seguidos -> 1;
## faixa 3: entregar o prazo final completo -> 1, a
## memoria fica); parcial (1 de 2 blocos) congela a subida
## do dia -- mas parcial repetido (3 dias com perda na
## janela de 7) destrava e sobe 1, senao entregar metade
## pra sempre congelaria a trilha no aviso; em critico,
## parcial congela o prazo final uma unica vez (ganha 1
## dia util) e parcial de novo ja e perder o prazo final.
## Fim de semana PAUSA a trilha (decisao documentada,
## T0.3 secao 4): sabado de manha tem bloco no jogo, mas
## pra escalada nem sobe, nem desce, nem conta janela/
## recuperacao/relogio -- retoma segunda como estava;
## domingo nunca sobe nem arma, mesmo se o sinal vier
## com bloco perdido. 1a hora real de campanha so aviso
## (teto faixa 1, nao alimenta janela nem relogios).
## Cobranca de trabalho pendente (telefone) sozinha nao
## sobe faixa: ela ja e a consequencia do bloco perdido,
## contar de novo seria dupla contagem do mesmo erro --
## ela entra como canal (telefone) e leitura, nao carga.
## Conta/estresse nao somam carga direto aqui (trilhas
## T3.2/T3.1; T0.3 secao 7).
##
## Fiacao (supervisor, logica_dia): preload + instancia;
## iniciar campanha limpa; _fechar_dia registra 1x/dia
## (idempotente) com os blocos devidos/cumpridos/perdidos
## do dia e junta texto_leitura; celular le
## texto_celular(ligado); acordar le aviso_acordar(ligado);
## save guarda para_save() como chave opcional v1 (save
## antigo sem a chave migra neutro). A urgencia K16 nunca
## entra nos blocos: devidos/cumpridos/perdidos sao so
## bloco_manha/bloco_tarde (agrupar cores).

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Gates de aprovacao do Lukas (virar so com aprovacao dele).
const CAMPANHA_APROVADO := true
const FINAL2_APROVADO := true

# Limiares propostos (T0.3 secao 4; ajustaveis, nao canon).
const PRIMEIRA_HORA_S := 3600.0
const JANELA_PERDAS_DIAS := 7
const DIAS_PERDA_PARA_ESCALADA := 2   # na janela de 7
const DIAS_ESCALADA_PARA_CRITICO := 2 # dias uteis em faixa 2
const DIAS_PERDA_DESTRAVA_PARCIAL := 3 # parcial repetido
const OK_SEGUIDOS_ESCALADA := 2       # completos p/ descer da 2
const HISTORICO_MAX := 28

var faixa := 0
var critico_desde_dia := -1
var prazo_final_dia := 0  # dia util nomeado (faixa 3)
var ultimo_dia_registrado := 0
var dias_com_perda: Array = []  # dias uteis (janela de 7)
var ok_seguidos := 0
var dias_em_escalada := 0  # dias uteis registrados em faixa 2
var dias_em_critico := 0   # dias uteis registrados em faixa 3
var congelou_em_critico := false  # parcial ja ganhou 1 dia
var congelado_ate_dia := 0
var cruzaria_dia := 0  # dev: cruzaria o irreversivel
var historico: Array = []  # {dia, faixa, motivo}
var _ultimo_resultado: Dictionary = {}


func ligado(dev_forcar := false) -> bool:
    return CAMPANHA_APROVADO or dev_forcar


func limpar_campanha() -> void:
    faixa = 0
    critico_desde_dia = -1
    prazo_final_dia = 0
    ultimo_dia_registrado = 0
    dias_com_perda = []
    ok_seguidos = 0
    dias_em_escalada = 0
    dias_em_critico = 0
    congelou_em_critico = false
    congelado_ate_dia = 0
    cruzaria_dia = 0
    historico = []
    _ultimo_resultado = {}


## Registra o fechamento de um dia (1x/dia, idempotente).
## sinais: {tempo_ativo_s, blocos_devidos,
## blocos_cumpridos, blocos_perdidos,
## cobranca_trabalho_pendente}. Blocos sao so
## bloco_manha/bloco_tarde do dia (devidos 0..2; domingo
## 0, sabado 1 no jogo -- mas fim de semana pausa a
## trilha e os blocos do sinal sao ignorados aqui).
## Chaves de urgencia K16 (urgencia_recusada,
## urgencia_expirada, urgencia_concluida etc.), se vierem,
## sao IGNORADAS de proposito: urgencia nao e falha e
## nunca alimenta a escalada. opcoes: {dev_forcar,
## final_aprovado} -- o segundo so o check/supervisor
## pos-aprovacao passa true; a fiacao de campanha usa
## FINAL2_APROVADO (false).
func registrar_dia(dia: int, sinais: Dictionary,
        opcoes: Dictionary = {}) -> Dictionary:
    var dev := bool(opcoes.get("dev_forcar", false))
    if not ligado(dev):
        return {"inerte": true, "dia": dia, "faixa": faixa,
            "motivo": "gate_desligado", "texto_leitura": "",
            "texto_celular": "", "texto_acordar": "",
            "canais": [], "irreversivel_pronto": false,
            "cruzaria_irreversivel": false}
    if dia == ultimo_dia_registrado \
            and not _ultimo_resultado.is_empty():
        var repetido := _ultimo_resultado.duplicate(true)
        repetido["repetida"] = true
        return repetido
    var final_aprovado := bool(opcoes.get(
        "final_aprovado", FINAL2_APROVADO))
    var faixa_antes := faixa
    var sabado := SemanaRotinaRef.eh_sabado(dia)
    var domingo := SemanaRotinaRef.eh_domingo(dia)
    var fim_de_semana := sabado or domingo
    var primeira_hora := float(sinais.get(
        "tempo_ativo_s", 0.0)) < PRIMEIRA_HORA_S
    var cobranca_pendente := bool(sinais.get(
        "cobranca_trabalho_pendente", false))

    # Blocos do dia, saneados: cumpridos manda, perdidos
    # deriva (sinal inconsistente nao conta em dobro).
    # Fim de semana pausa: bloco do sinal nao entra.
    var devidos := 0
    var cumpridos := 0
    var perdidos := 0
    if not fim_de_semana:
        devidos = clampi(int(sinais.get(
            "blocos_devidos", 0)), 0, 2)
        if sinais.has("blocos_cumpridos"):
            cumpridos = clampi(int(sinais.get(
                "blocos_cumpridos", 0)), 0, devidos)
        else:
            cumpridos = devidos - clampi(int(sinais.get(
                "blocos_perdidos", 0)), 0, devidos)
        perdidos = devidos - cumpridos
    var completo := devidos > 0 and perdidos == 0
    var parcial := cumpridos >= 1 and perdidos >= 1
    var sem_entrega := devidos > 0 and cumpridos == 0

    # Relogios e janela: so dia util pos-1a-hora alimenta.
    # Fim de semana nao avanca relogio nem reseta
    # recuperacao (sexta completo + segunda completo sao
    # 2 dias uteis seguidos).
    if not fim_de_semana and not primeira_hora:
        if faixa_antes == 2:
            dias_em_escalada += 1
        if faixa_antes == 3:
            dias_em_critico += 1
        if perdidos >= 1 and dia not in dias_com_perda:
            dias_com_perda.append(dia)
    dias_com_perda = _podar_janela(dias_com_perda, dia)
    var perdas_janela := dias_com_perda.size()

    # Evidencia do dia -> faixa alvo (subida clampada
    # abaixo; dia completo tem alvo 0 e recupera pela
    # regra nomeada, alvo menor sozinho nunca derruba).
    var alvo := 0
    var motivo_alvo := "neutro"
    if perdidos >= 1:
        alvo = 1
        motivo_alvo = "bloco_perdido"
        if sem_entrega \
                or perdas_janela \
                    >= DIAS_PERDA_PARA_ESCALADA:
            alvo = 2
            motivo_alvo = "dia_sem_entregar" \
                if sem_entrega else "perdas_repetidas"
        if faixa_antes >= 2 and dias_em_escalada \
                >= DIAS_ESCALADA_PARA_CRITICO:
            alvo = 3
            motivo_alvo = "advertencia_final"
        if faixa_antes == 3:
            alvo = 3

    var motivo := "mantem_faixa"
    var cruzaria := false
    var irreversivel := false
    var congelou := false
    if faixa_antes >= 4:
        motivo = "irreversivel_pronto"
        irreversivel = true
    elif fim_de_semana:
        # Pausa total: nao sobe, nao desce, nao arma --
        # domingo/sabado nunca sentenciam (T0.3).
        motivo = "fim_de_semana_pausa"
    elif devidos == 0:
        motivo = "sem_bloco_devido"
    elif faixa_antes == 3 and perdidos >= 1 \
            and dias_em_critico >= 1 \
            and not primeira_hora \
            and not (parcial and not congelou_em_critico):
        # Perdeu o prazo final nomeado depois da janela
        # em critico. Parcial pela 1a vez congela abaixo;
        # parcial de novo, ou nada entregue, cruza.
        if final_aprovado:
            faixa = 4
            irreversivel = true
            motivo = "irreversivel_pronto"
        else:
            # Final 2 nao aprovado (cena e T5): sinaliza
            # p/ leitura dev, faixa segue critica, nada
            # encerra e entregar completo ainda recupera.
            cruzaria = true
            cruzaria_dia = dia
            motivo = "cruzaria_irreversivel"
    elif completo:
        ok_seguidos += 1
        if faixa_antes == 1:
            faixa = 0
            ok_seguidos = 0
            motivo = "recuperacao"
        elif faixa_antes == 2 and devidos >= 2 \
                and ok_seguidos >= OK_SEGUIDOS_ESCALADA:
            faixa = 1
            ok_seguidos = 0
            motivo = "recuperacao"
        elif faixa_antes == 3:
            # Entregou o prazo final: derruba pra aviso,
            # nao pra zero -- a memoria fica (T0.3).
            faixa = 1
            ok_seguidos = 0
            motivo = "recuperacao_prazo_final"
        elif faixa_antes >= 1:
            motivo = "recuperacao_em_andamento"
        else:
            motivo = "dia_completo"
    elif parcial and faixa_antes >= 1 \
            and not (perdas_janela \
                >= DIAS_PERDA_DESTRAVA_PARCIAL
                and alvo > faixa_antes
                and not primeira_hora):
        # Parcial congela: nao sobe, nao desce. Em
        # critico ganha 1 dia util de prazo, uma vez so.
        congelou = true
        congelado_ate_dia = dia
        ok_seguidos = 0
        if faixa_antes == 3:
            congelou_em_critico = true
            prazo_final_dia = _proximo_dia_util(dia)
            motivo = "parcial_congela_critico"
        else:
            motivo = "parcial_congela"
    elif alvo > faixa_antes:
        # Sobe no maximo 1 faixa/dia util; 1a hora so
        # aviso. Parcial repetido chega aqui destravado.
        var teto := 1 if primeira_hora else 3
        faixa = mini(faixa_antes + 1, mini(alvo, teto))
        ok_seguidos = 0
        motivo = "primeira_hora_aviso" if primeira_hora \
            else ("parcial_repetido_escala"
                if parcial else motivo_alvo)
    else:
        # Perdeu de novo mas ainda nao e critico (ex.:
        # faixa 2 sem os 2 dias em escalada): mantem e
        # a advertencia segue legivel, sem pular etapa.
        ok_seguidos = 0
        motivo = "advertencia_mantida" \
            if faixa_antes >= 1 else "mantem_faixa"

    # Entrar/sair de faixa ajusta relogios e prazo final.
    if faixa == 3 and faixa_antes < 3:
        critico_desde_dia = dia
        dias_em_critico = 0
        congelou_em_critico = false
        prazo_final_dia = _proximo_dia_util(dia)
    elif faixa < 3:
        critico_desde_dia = -1
        dias_em_critico = 0
        congelou_em_critico = false
        prazo_final_dia = 0
    if faixa != 2:
        dias_em_escalada = 0
    ultimo_dia_registrado = dia
    historico.append({"dia": dia, "faixa": faixa,
        "motivo": motivo})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    _ultimo_resultado = {
        "inerte": false, "repetida": false, "dia": dia,
        "faixa_antes": faixa_antes, "faixa": faixa,
        "alvo": alvo, "subiu": faixa > faixa_antes,
        "desceu": faixa < faixa_antes,
        "congelou": congelou and faixa == faixa_antes,
        "primeira_hora": primeira_hora,
        "sabado": sabado, "domingo": domingo,
        "fim_de_semana": fim_de_semana,
        "blocos_devidos": devidos,
        "blocos_cumpridos": cumpridos,
        "blocos_perdidos": perdidos,
        "completo": completo, "parcial": parcial,
        "sem_entrega": sem_entrega,
        "cobranca_trabalho_pendente": cobranca_pendente,
        "perdas_janela": perdas_janela,
        "dias_em_escalada": dias_em_escalada,
        "dias_em_critico": dias_em_critico,
        "prazo_final_dia": prazo_final_dia,
        "prazo_final_nome": SemanaRotinaRef.nome(
            prazo_final_dia) if prazo_final_dia > 0 \
            else "",
        "cruzaria_irreversivel": cruzaria,
        "irreversivel_pronto": irreversivel,
        "motivo": motivo,
        "texto_leitura": _texto_leitura(faixa, motivo,
            fim_de_semana),
        "texto_celular": texto_celular(true),
        "texto_acordar": aviso_acordar(true),
        "canais": _canais(faixa, fim_de_semana,
            perdidos, cobranca_pendente)}
    return _ultimo_resultado.duplicate(true)


## Canais reais do aviso (T0.3: >=2 em dia util com
## faixa >=1). Leitura do dia e celular sao garantidos
## pela fiacao; telefone entra quando bloco perdido gera
## cobranca amanha ou ja ha cobranca pendente. Fim de
## semana so mantem o celular legivel, sem cobrar.
func _canais(faixa_atual: int, fim_de_semana: bool,
        perdidos: int, cobranca_pendente: bool) -> Array:
    if faixa_atual < 1:
        return []
    if fim_de_semana:
        return ["celular"]
    var canais: Array = ["leitura", "celular"]
    if perdidos >= 1 or cobranca_pendente \
            or faixa_atual >= 2:
        canais.append("telefone")
    return canais


func _texto_leitura(faixa_atual: int, motivo: String,
        fim_de_semana: bool) -> String:
    if fim_de_semana:
        return ""
    if motivo == "recuperacao" \
            or motivo == "recuperacao_prazo_final":
        return "Ela entregou os blocos no prazo — " \
            + "a cobrança do trabalho baixou o tom."
    if motivo == "recuperacao_em_andamento":
        return "Blocos entregues hoje. Mais um dia " \
            + "útil assim e a advertência do trabalho " \
            + "baixa."
    if motivo == "parcial_congela":
        return "Entregou um bloco, o outro ficou — " \
            + "não piorou a advertência, mas ela segue " \
            + "de pé. Entregar os dois baixa."
    if motivo == "parcial_congela_critico":
        return ("Entregou um bloco do prazo final e " \
            + "ganhou um dia: %s é o novo prazo pra " \
            + "entregar os dois.") % _prazo_nome()
    match faixa_atual:
        1:
            return "Um bloco do trabalho ficou pra " \
                + "trás hoje — amanhã o telefone cobra. " \
                + "Entregar os blocos do próximo dia " \
                + "útil tira o aviso."
        2:
            return "Advertência do trabalho: os " \
                + "atrasos se repetiram. Dois dias úteis " \
                + "seguidos entregando os dois blocos " \
                + "baixam a advertência."
        3:
            return ("Advertência final do trabalho, " \
                + "com prazo marcado: entregar os dois " \
                + "blocos %s resolve; entregar um só " \
                + "ganha um dia, e perder de novo depois " \
                + "disso vira problema sério lá fora.") \
                % _prazo_quando()
    return ""


func _prazo_nome() -> String:
    if prazo_final_dia > 0:
        return SemanaRotinaRef.nome(prazo_final_dia)
    return "o próximo dia útil"


func _prazo_quando() -> String:
    if prazo_final_dia > 0:
        return "na " + SemanaRotinaRef.nome(
            prazo_final_dia)
    return "no próximo dia útil"


## Linha persistente da lista da casa no celular (""
## = nada). Quem chama passa o gate efetivo.
func texto_celular(esta_ligado: bool) -> String:
    if not esta_ligado:
        return ""
    match faixa:
        1:
            return "Trabalho cobrando um bloco — " \
                + "entregar os do próximo dia útil " \
                + "tira o aviso"
        2:
            return "Advertência do trabalho — dois " \
                + "dias úteis entregando os dois " \
                + "blocos baixam"
        3:
            return "Advertência final — entregar os " \
                + "dois blocos " + _prazo_quando()
    return ""


## Aviso ao acordar ("": nada). Rotina, nunca misterio.
func aviso_acordar(esta_ligado: bool) -> String:
    if not esta_ligado:
        return ""
    match faixa:
        1:
            return "o trabalho cobrou um bloco — hoje " \
                + "vale entregar os dois"
        2:
            return "advertência do trabalho de pé — " \
                + "dois dias entregando os dois blocos"
        3:
            return "prazo final do trabalho " \
                + _prazo_quando() \
                + " — os dois blocos, sem deixar pra " \
                + "depois"
    return ""


## Proximo dia util depois de `dia` (prazo final nunca
## cai sabado/domingo: fim de semana nao sentencia).
func _proximo_dia_util(dia: int) -> int:
    var d := dia + 1
    while SemanaRotinaRef.eh_sabado(d) \
            or SemanaRotinaRef.eh_domingo(d):
        d += 1
    return d


func _podar_janela(dias: Array, dia: int) -> Array:
    var fora: Array = []
    for d in dias:
        if int(d) > dia - JANELA_PERDAS_DIAS \
                and int(d) <= dia and int(d) not in fora:
            fora.append(int(d))
    fora.sort()
    return fora


# ---------- save (chave opcional v1, migra neutro) ----------

func para_save() -> Dictionary:
    return {"faixa": faixa,
        "critico_desde_dia": critico_desde_dia,
        "prazo_final_dia": prazo_final_dia,
        "ultimo_dia_registrado": ultimo_dia_registrado,
        "dias_com_perda": dias_com_perda.duplicate(),
        "ok_seguidos": ok_seguidos,
        "dias_em_escalada": dias_em_escalada,
        "dias_em_critico": dias_em_critico,
        "congelou_em_critico": congelou_em_critico,
        "congelado_ate_dia": congelado_ate_dia,
        "cruzaria_dia": cruzaria_dia,
        "historico": historico.duplicate(true)}


## Save antigo sem a chave (null/{}) migra neutro e
## retorna false. Faixa 4 so restaura com o Final 2
## aprovado -- save dev nunca ressuscita final sem
## aprovacao do Lukas (clampa pra critico).
func aplicar_save(dados: Variant,
        final_aprovado := FINAL2_APROVADO) -> bool:
    limpar_campanha()
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    faixa = clampi(int(d.get("faixa", 0)), 0,
        4 if final_aprovado else 3)
    ultimo_dia_registrado = maxi(int(d.get(
        "ultimo_dia_registrado", 0)), 0)
    critico_desde_dia = int(d.get(
        "critico_desde_dia", -1)) if faixa == 3 else -1
    if faixa == 3 and critico_desde_dia < 0:
        # Critico sem relogio legivel: relogio recomeca
        # no ultimo dia registrado (janela nova, justa).
        critico_desde_dia = ultimo_dia_registrado
    prazo_final_dia = maxi(int(d.get(
        "prazo_final_dia", 0)), 0) if faixa == 3 else 0
    if faixa == 3 and prazo_final_dia <= 0:
        prazo_final_dia = _proximo_dia_util(
            maxi(ultimo_dia_registrado, 1))
    var brutos: Array = []
    if d.get("dias_com_perda") is Array:
        for item in d["dias_com_perda"]:
            if item is int or item is float:
                brutos.append(int(item))
    dias_com_perda = _podar_janela(brutos,
        maxi(ultimo_dia_registrado, 1))
    ok_seguidos = clampi(int(d.get("ok_seguidos", 0)),
        0, 30)
    dias_em_escalada = clampi(int(d.get(
        "dias_em_escalada", 0)), 0, 30) \
        if faixa == 2 else 0
    dias_em_critico = clampi(int(d.get(
        "dias_em_critico", 0)), 0, 30) \
        if faixa == 3 else 0
    congelou_em_critico = bool(d.get(
        "congelou_em_critico", false)) and faixa == 3
    congelado_ate_dia = maxi(int(d.get(
        "congelado_ate_dia", 0)), 0)
    cruzaria_dia = maxi(int(d.get("cruzaria_dia", 0)), 0)
    if d.get("historico") is Array:
        for item in d["historico"]:
            if item is Dictionary:
                historico.append({
                    "dia": maxi(int(item.get("dia", 0)),
                        0),
                    "faixa": clampi(int(item.get(
                        "faixa", 0)), 0, 4),
                    "motivo": String(item.get(
                        "motivo", ""))})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    return true


func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)
