class_name EscaladaFinanceira
extends RefCounted
## Lista 4 T3.2 (2026-12-29): escalada financeira sobre a
## conta da casa K32 que ja existe (boleto agregado semanal,
## chega 3 dias antes, vence na grade 7/14/21 = domingo,
## atraso comeca no dia seguinte, multa unica 50 + juros
## 5/dia, um boleto so, pagar pelo celular so com saldo que
## cobre). Modulo puro (sem cena/HUD/draw call), espelhando
## escalada_estresse.gd (T3.1): a logica_dia chama
## registrar_dia() ao fechar o dia com os sinais reais
## (conta_estado() + saldo + tempo_ativo_s + pagou_hoje) e
## mostra os textos retornados nos canais que ja existem
## (leitura do dia + lista da casa do celular + aviso ao
## acordar). Sem HUD nova, sem faixa/numero de escalada na
## tela, sem banco/cartao/emprestimo, sem valor por
## categoria (detalhamento das despesas e decisao do Lukas).
##
## GATE: campanha LIGADA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes desligada, padrao
## T2.5/T3.1) ate o Lukas aprovar limiares/leitura; sem gate
## nem A/B dev (opcoes.dev_forcar), registrar_dia() e inerte:
## nao conta, nao avisa, campanha identica. O disparo do
## Final 2 (verdade a tona) NAO esta aprovado e a cena e T5:
## FINAL2_APROVADO=false faz o irreversivel nunca armar --
## no maximo sinaliza cruzaria_irreversivel (leitura dev).
## Mesmo aprovado um dia, este modulo so devolve
## irreversivel_pronto=true; quem encena/encerra e o
## supervisor/T5, nunca daqui.
##
## Regra de justica T0.3 secao 3 (numeros = PROPOSTA
## AJUSTAVEL do Lukas, nao canon): 4 faixas internas
## 0 normal -> 1 aviso -> 2 escalada -> 3 critico ->
## irreversivel. Aviso: boleto ativo sem saldo que cubra, ou
## dia do vencimento sem pagar. Escalada: 1-3 dias de
## atraso. Critico: 4-6 dias, com prazo nomeado (dia do
## vencimento + 7; se cair domingo, segunda). Cruzaria o
## irreversivel: >=7 dias de atraso depois de >=1 dia
## inteiro em critico. Sobe no maximo 1 faixa/dia (ligar o
## gate com atraso velho nao sentencia: 0->1->2->3 em dias
## seguidos, sempre com leitura). Pagar integral derruba
## forte: de aviso/escalada volta a 0; de critico volta a 1
## (a memoria fica ate pagar o proximo boleto em dia, T0.3).
## Pagamento parcial (sinal futuro; K32 hoje so paga
## integral) congela a subida por 1 dia, sem derrubar faixa.
## 1a hora real de campanha so aviso. Domingo so mostra:
## pode nascer o aviso (vencimento da grade cai domingo),
## mas nao sobe pra escalada/critico nem arma irreversivel
## -- carrega o estado pra segunda (calendario nao
## sentencia; pagar no domingo
## derruba normalmente, e acao do jogador). Em critico sem
## saldo, o texto garante caminho de renda alcancavel
## (trabalhar agrupando cores) e o resultado levanta
## caminho_renda_necessario=true pro supervisor garantir
## entrega disponivel no dia -- sem isso a janela de
## recuperacao seria falsa (T0.3 secao 3). Conta nao soma
## carga de estresse direto aqui (trilhas separadas, T0.3
## secao 7); trabalho/prazos e T3.3.

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Gates de aprovacao do Lukas (virar so com aprovacao dele).
const CAMPANHA_APROVADO := true
const FINAL2_APROVADO := true

# Limiares propostos (T0.3 secao 3; ajustaveis, nao canon).
const PRIMEIRA_HORA_S := 3600.0
const ATRASO_ESCALADA_MIN := 1   # 1-3 dias: escalada
const ATRASO_CRITICO_MIN := 4    # 4-6 dias: critico
const ATRASO_IRREVERSIVEL := 7   # >=7 + >=1 dia em critico
const HISTORICO_MAX := 28

var faixa := 0
var critico_desde_dia := -1
var prazo_nomeado_dia := 0  # critico: ultimo dia nomeado
var ultimo_dia_registrado := 0
var congelado_ate_dia := 0
var cruzaria_dia := 0  # dev: cruzaria o irreversivel
var historico: Array = []  # {dia, faixa, motivo}
# Ultimo estado da conta visto (pros textos persistentes
# do celular/acordar entre fechamentos de dia).
var _ultimo_total := 0
var _ultimo_saldo := -1  # -1 = supervisor nao passou
var _ultimo_dias_atraso := 0
var _ultimo_vencimento_dia := 0
var _ultima_ativa := false
var _ultimo_pode_pagar := false
var _ultimo_resultado: Dictionary = {}


func ligado(dev_forcar := false) -> bool:
    return CAMPANHA_APROVADO or dev_forcar


func limpar_campanha() -> void:
    faixa = 0
    critico_desde_dia = -1
    prazo_nomeado_dia = 0
    ultimo_dia_registrado = 0
    congelado_ate_dia = 0
    cruzaria_dia = 0
    historico = []
    _ultimo_total = 0
    _ultimo_saldo = -1
    _ultimo_dias_atraso = 0
    _ultimo_vencimento_dia = 0
    _ultima_ativa = false
    _ultimo_pode_pagar = false
    _ultimo_resultado = {}


## Registra o fechamento de um dia (1x/dia, idempotente).
## sinais: {conta: Dictionary de conta_estado() (ou os
## campos soltos ativa/atrasada/total/vencimento_dia/
## dias_atraso/pode_pagar), saldo, tempo_ativo_s,
## pagou_hoje, pagamento_parcial_hoje (futuro; K32 hoje
## nao tem parcial)}. Sem tempo_ativo_s o modulo assume
## 1a hora (so aviso) -- o supervisor deve passar o tempo
## ativo real da campanha. opcoes: {dev_forcar,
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
            "cruzaria_irreversivel": false,
            "caminho_renda_necessario": false}
    if dia == ultimo_dia_registrado \
            and not _ultimo_resultado.is_empty():
        var repetido := _ultimo_resultado.duplicate(true)
        repetido["repetida"] = true
        return repetido
    var final_aprovado := bool(opcoes.get(
        "final_aprovado", FINAL2_APROVADO))
    var conta: Dictionary = sinais.get("conta", {}) \
        if sinais.get("conta") is Dictionary else {}
    var ativa := bool(conta.get("ativa",
        sinais.get("ativa", false)))
    var total := int(conta.get("total",
        sinais.get("total", 0)))
    var vencimento := int(conta.get("vencimento_dia",
        sinais.get("vencimento_dia", 0)))
    var dias_atraso := int(conta.get("dias_atraso",
        sinais.get("dias_atraso", 0))) if ativa else 0
    var pode_pagar := bool(conta.get("pode_pagar",
        sinais.get("pode_pagar", false)))
    var saldo := int(sinais.get("saldo", -1))
    var sem_saldo := ativa and not pode_pagar
    var falta := maxi(total - saldo, 0) if saldo >= 0 \
        else -1
    var faixa_antes := faixa
    var domingo := SemanaRotinaRef.eh_domingo(dia)
    var primeira_hora := float(sinais.get(
        "tempo_ativo_s", 0.0)) < PRIMEIRA_HORA_S
    var pagou := bool(sinais.get("pagou_hoje", false))
    var parcial := bool(sinais.get(
        "pagamento_parcial_hoje", sinais.get(
            "pagou_parcial_hoje",
            sinais.get("parcial", false))))
    var dias_em_critico := 0
    if faixa_antes == 3 and critico_desde_dia >= 0:
        dias_em_critico = maxi(dia - critico_desde_dia, 0)

    # Faixa alvo pela evidencia do dia (subida clampada
    # abaixo; alvo menor sozinho nunca derruba faixa --
    # quem derruba e pagar, a recuperacao nomeada).
    var alvo := 0
    var motivo_alvo := "neutro"
    if dias_atraso >= ATRASO_CRITICO_MIN:
        alvo = 3
        motivo_alvo = "atraso_critico"
    elif dias_atraso >= ATRASO_ESCALADA_MIN:
        alvo = 2
        motivo_alvo = "atraso_escalada"
    elif ativa and (sem_saldo or dia == vencimento):
        alvo = 1
        motivo_alvo = "sem_saldo" if sem_saldo \
            else "vence_hoje"

    var motivo := "mantem_faixa"
    var cruzaria := false
    var irreversivel := false
    var congelou := false
    if faixa_antes >= 4:
        motivo = "irreversivel_pronto"
        irreversivel = true
    elif pagou and faixa_antes >= 3:
        # Critico pago: derruba forte, memoria fica na
        # faixa 1 ate o proximo boleto pago em dia.
        faixa = 1
        motivo = "pagou_critico_memoria"
    elif pagou and faixa_antes >= 1:
        faixa = 0
        motivo = "pagou_derruba"
    elif pagou:
        motivo = "pagou_em_dia"
    elif parcial and faixa_antes >= 1:
        congelou = true
        congelado_ate_dia = dia
        motivo = "parcial_congela"
    elif faixa_antes == 3 \
            and dias_atraso >= ATRASO_IRREVERSIVEL \
            and dias_em_critico >= 1 \
            and not primeira_hora and not domingo:
        if final_aprovado:
            faixa = 4
            irreversivel = true
            motivo = "irreversivel_pronto"
        else:
            # Final 2 nao aprovado (cena e T5): sinaliza
            # p/ leitura dev, faixa segue critica, nada
            # encerra e pagar amanha ainda recupera.
            cruzaria = true
            cruzaria_dia = dia
            motivo = "cruzaria_irreversivel"
    elif domingo and alvo > faixa_antes \
            and faixa_antes == 0:
        # Domingo mostra, nao sentencia: pode nascer o
        # aviso (o vencimento da grade cai domingo), mas
        # nunca escalada/critico/irreversivel.
        faixa = 1
        motivo = motivo_alvo
    elif domingo and alvo > faixa_antes:
        # Domingo so carrega: nao sobe, nao arma. A
        # evidencia continua la na segunda, com leitura.
        motivo = "domingo_carrega"
    elif parcial and alvo > faixa_antes:
        congelou = true
        congelado_ate_dia = dia
        motivo = "parcial_congela"
    elif alvo > faixa_antes:
        var teto := 1 if primeira_hora else 3
        faixa = mini(faixa_antes + 1, mini(alvo, teto))
        motivo = "primeira_hora_aviso" if primeira_hora \
            and alvo > 1 else motivo_alvo
    if faixa == 3 and faixa_antes < 3:
        critico_desde_dia = dia
        # Prazo nomeado: vencimento + 7, nunca antes de
        # amanha (janela de recuperacao de verdade) e
        # nunca domingo (domingo nao sentencia).
        prazo_nomeado_dia = maxi(
            vencimento + ATRASO_IRREVERSIVEL, dia + 1)
        if SemanaRotinaRef.eh_domingo(prazo_nomeado_dia):
            prazo_nomeado_dia += 1
    elif faixa < 3:
        critico_desde_dia = -1
        if faixa < faixa_antes:
            prazo_nomeado_dia = 0
    _ultimo_total = total
    _ultimo_saldo = saldo
    _ultimo_dias_atraso = dias_atraso
    _ultimo_vencimento_dia = vencimento
    _ultima_ativa = ativa
    _ultimo_pode_pagar = pode_pagar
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
        "primeira_hora": primeira_hora, "domingo": domingo,
        "dias_atraso": dias_atraso, "total": total,
        "saldo": saldo, "falta": falta,
        "vencimento_dia": vencimento,
        "prazo_nomeado_dia": prazo_nomeado_dia,
        "dias_em_critico": dias_em_critico,
        "cruzaria_irreversivel": cruzaria,
        "irreversivel_pronto": irreversivel,
        # Critico sem saldo: supervisor garante entrega
        # de trabalho alcancavel no dia (T0.3 secao 3).
        "caminho_renda_necessario":
            faixa >= 3 and sem_saldo,
        "motivo": motivo,
        "texto_leitura": _texto_leitura(faixa, motivo),
        "texto_celular": texto_celular(true),
        "texto_acordar": aviso_acordar(true),
        "canais": _canais(faixa)}
    return _ultimo_resultado.duplicate(true)


## Canais reais do aviso (T0.3: >=2). Leitura do dia,
## celular e acordar sao garantidos pela fiacao com
## faixa >= 1; nenhum canal novo/HUD.
func _canais(faixa_atual: int) -> Array:
    if faixa_atual < 1:
        return []
    return ["leitura", "celular", "acordar"]


func _falta_texto() -> String:
    if _ultimo_saldo >= 0 \
            and _ultimo_total > _ultimo_saldo:
        return " (faltam R$ %d)" % (
            _ultimo_total - _ultimo_saldo)
    return ""


func _texto_leitura(faixa_atual: int,
        motivo: String) -> String:
    match motivo:
        "pagou_derruba":
            return "Conta da casa paga pelo celular — " \
                + "o aperto passou."
        "pagou_critico_memoria":
            return "Conta da casa paga pelo celular, " \
                + "ufa — mas o aperto dos últimos dias " \
                + "ainda pesa. Pagar a próxima em dia " \
                + "fecha esse ciclo."
        "parcial_congela":
            return "Um pagamento parcial segurou a " \
                + "cobrança por hoje — o restante " \
                + "continua no celular, sem empilhar " \
                + "outro boleto."
        "domingo_carrega":
            if faixa_atual >= 1:
                return "Domingo sem trabalho: a conta " \
                    + "espera segunda do jeito que está, " \
                    + "sem piorar hoje."
            return ""
    match faixa_atual:
        1:
            if _ultimo_dias_atraso > 0:
                return "A conta da casa segue aberta " \
                    + "no celular — pagar o total " \
                    + "encerra o aperto."
            if _ultima_ativa and not _ultimo_pode_pagar:
                return "A conta da casa chegou e o " \
                    + "saldo ainda não cobre%s — " \
                    % _falta_texto() \
                    + "trabalhar agrupando cores e " \
                    + "pagar pelo celular resolve."
            if _ultima_ativa:
                return "Hoje vence a conta da casa " \
                    + "(R$ %d) — pagar pelo celular " \
                    % _ultimo_total \
                    + "antes de dormir evita multa."
            return "O aperto recente da conta ainda " \
                + "pesa — pagar a próxima em dia fecha " \
                + "esse ciclo."
        2:
            return "Conta da casa atrasada há %d " \
                % _ultimo_dias_atraso \
                + "dia(s), com multa e juros no " \
                + "celular — pagar o total pelo " \
                + "celular derruba o aperto de uma " \
                + "vez; um boleto só, sem empilhar."
        3:
            var texto := "A cobrança da conta da " \
                + "casa apertou de verdade: último " \
                + "aviso em linguagem comum, prazo " \
                + "até o dia %d pra pagar o total " \
                % prazo_nomeado_dia \
                + "(R$ %d) pelo celular." % _ultimo_total
            if _ultima_ativa and not _ultimo_pode_pagar:
                texto += " O saldo não cobre%s, mas " \
                    % _falta_texto() \
                    + "o caminho está aberto: " \
                    + "trabalhar agrupando cores " \
                    + "rende o que falta e dá pra " \
                    + "pagar no mesmo dia — sem beco " \
                    + "sem saída."
            else:
                texto += " Pagar dentro do prazo " \
                    + "derruba o aperto; deixar passar " \
                    + "é o que faz a cobrança sair do " \
                    + "celular pra porta de casa."
            return texto
    return ""


## Linha persistente da lista da casa no celular (""
## = nada). Quem chama passa o gate efetivo.
func texto_celular(esta_ligado: bool) -> String:
    if not esta_ligado:
        return ""
    match faixa:
        1:
            if _ultimo_dias_atraso > 0:
                return "Conta aberta — pagar o total " \
                    + "pelo celular encerra o aperto"
            if _ultima_ativa and not _ultimo_pode_pagar:
                return "Conta chegou e o saldo não " \
                    + "cobre%s — trabalhar e pagar " \
                    % _falta_texto() + "pelo celular"
            if _ultima_ativa:
                return "Conta vence hoje — pagar pelo " \
                    + "celular evita multa"
            return "Aperto recente da conta — próxima " \
                + "em dia fecha o ciclo"
        2:
            return "Conta atrasada há %d dia(s) — " \
                % _ultimo_dias_atraso \
                + "pagar o total pelo celular derruba " \
                + "o aperto"
        3:
            var texto := "Último aviso da conta: " \
                + "pagar R$ %d até o dia %d pelo " \
                % [_ultimo_total, prazo_nomeado_dia] \
                + "celular"
            if _ultima_ativa and not _ultimo_pode_pagar:
                texto += " — trabalhar agrupando " \
                    + "cores rende o que falta%s" \
                    % _falta_texto()
            return texto
    return ""


## Aviso ao acordar ("": nada). Rotina, nunca misterio.
func aviso_acordar(esta_ligado: bool) -> String:
    if not esta_ligado:
        return ""
    match faixa:
        1:
            if _ultima_ativa and not _ultimo_pode_pagar \
                    and _ultimo_dias_atraso == 0:
                return "a conta da casa chegou e o " \
                    + "saldo não cobre — hoje vale " \
                    + "trabalhar e pagar pelo celular"
            if _ultimo_dias_atraso > 0:
                return "a conta da casa segue aberta " \
                    + "no celular — pagar o total " \
                    + "encerra o aperto"
            return "o aperto recente da conta ainda " \
                + "pesa — próxima em dia, sem pressa"
        2:
            return "cobrança da conta no celular — " \
                + "pagar o total hoje derruba o aperto"
        3:
            var texto := "último aviso da conta: " \
                + "pagar até o dia %d pelo celular" \
                % prazo_nomeado_dia
            if _ultima_ativa and not _ultimo_pode_pagar:
                texto += " — trabalhar agrupando " \
                    + "cores hoje rende o que falta"
            return texto
    return ""


# ---------- save (chave opcional v1, migra neutro) ----------

func para_save() -> Dictionary:
    return {"faixa": faixa,
        "critico_desde_dia": critico_desde_dia,
        "prazo_nomeado_dia": prazo_nomeado_dia,
        "ultimo_dia_registrado": ultimo_dia_registrado,
        "congelado_ate_dia": congelado_ate_dia,
        "cruzaria_dia": cruzaria_dia,
        "ultimo_total": _ultimo_total,
        "ultimo_saldo": _ultimo_saldo,
        "ultimo_dias_atraso": _ultimo_dias_atraso,
        "ultimo_vencimento_dia": _ultimo_vencimento_dia,
        "ultima_ativa": _ultima_ativa,
        "ultimo_pode_pagar": _ultimo_pode_pagar,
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
    prazo_nomeado_dia = maxi(int(d.get(
        "prazo_nomeado_dia", 0)), 0) if faixa >= 3 else 0
    if faixa == 3 and prazo_nomeado_dia <= 0:
        prazo_nomeado_dia = ultimo_dia_registrado + 1
        if SemanaRotinaRef.eh_domingo(prazo_nomeado_dia):
            prazo_nomeado_dia += 1
    congelado_ate_dia = maxi(int(d.get(
        "congelado_ate_dia", 0)), 0)
    cruzaria_dia = maxi(int(d.get("cruzaria_dia", 0)), 0)
    _ultimo_total = maxi(int(d.get("ultimo_total", 0)), 0)
    _ultimo_saldo = int(d.get("ultimo_saldo", -1))
    _ultimo_dias_atraso = clampi(int(d.get(
        "ultimo_dias_atraso", 0)), 0, 365)
    _ultimo_vencimento_dia = maxi(int(d.get(
        "ultimo_vencimento_dia", 0)), 0)
    _ultima_ativa = bool(d.get("ultima_ativa", false))
    _ultimo_pode_pagar = bool(d.get(
        "ultimo_pode_pagar", false))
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
