class_name EscaladaEstresse
extends RefCounted
## Lista 4 T3.1 (2026-12-28): escalada de estresse alem do
## desabamento diario -- camada de CAMPANHA sobre o
## desabamento que ja existe (>90 sustentado 20 min fecha o
## dia; dormir corta o estresse pela metade, teto 60 ao
## acordar). Modulo puro (sem cena/HUD/draw call): a
## logica_dia chama registrar_dia() ao fechar o dia com os
## sinais reais e mostra os textos retornados nos canais que
## ja existem (leitura do dia + lista da casa do celular +
## aviso ao acordar; o corpo -- coracao >70, rosto cansado,
## lentidao, lente T1.4 -- ja le o estresse vivo). Sem HUD
## nova, sem numero/faixa na tela, sem pensamento-guia (ele
## ainda nao existe no codigo; nao inventar sistema
## paralelo). Estresse e lente, nao explicacao (T1.5):
## nenhum texto crava cansaco como causa do misterio nem
## sobrenatural -- so rotina e cuidado.
##
## GATE: campanha LIGADA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes desligada, padrao
## T2.5) ate o Lukas aprovar limiares/leitura; sem gate nem
## A/B dev (F2 na logica_dia), registrar_dia() e inerte:
## nao conta, nao avisa, campanha identica. O disparo do
## Final 1 (Colapso) esta aprovado (conclusao Lista 4) e a cutscene e T4:
## FINAL1_APROVADO=true (conclusao Lista 4) faz o irreversivel nunca armar --
## no maximo sinaliza cruzaria_irreversivel (leitura dev).
## Mesmo aprovado um dia, este modulo so devolve
## irreversivel_pronto=true; quem encena/encerra e o
## supervisor/T4, nunca daqui.
##
## Correcao do Lukas (2026-12-30): o gatilho do
## Final 1 pela trilha do estresse e o estresse vivo
## chegar a 100% -- dispara na hora, qualquer dia,
## sem esperar faixa/dias/domingo (logica_dia
## _checar_final1_estresse_100). Esta escalada segue
## como camada de aviso/leitura e caminho de
## fechamento; nao e mais a porta do final.
##
## Regra de justica T0.3 (numeros = PROPOSTA AJUSTAVEL do
## Lukas, nao canon): 4 faixas internas 0 normal -> 1 aviso
## -> 2 escalada -> 3 critico -> irreversivel. Sobe no
## maximo 1 faixa/dia; irreversivel so apos >=1 dia inteiro
## em critico + novo desabamento; recuperacao nomeada
## derruba 1 faixa, parcial congela 1 dia, alivio imediato
## T3.9 compra o dia sem derrubar faixa; 1a hora real de
## campanha so aviso e nao alimenta carga; domingo ruim
## carrega a escalada sem encerrar e nunca arma o
## irreversivel (calendario nao sentencia); conta/trabalho
## nao somam carga direto aqui (trilhas T3.2/T3.3; T0.3
## secao 7) -- quem empurra e repeticao de desabamento,
## sono ruim (acordar no teto), estresse alto repetido e
## casa pesada agravando desabamento.
##
## Fiacao (logica_dia): preload + instancia; iniciar_
## campanha limpa; _comecar_dia guarda estresse ao acordar;
## _fechar_dia registra 1x/dia (idempotente) e junta
## texto_leitura; celular le texto_celular(ligado); acordar
## le aviso_acordar(ligado); save guarda para_save() como
## chave opcional v1 (save antigo sem a chave migra neutro;
## carimbo de build segue zerando entre builds).

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Gates de aprovacao do Lukas (virar so com aprovacao dele).
const CAMPANHA_APROVADO := true
const FINAL1_APROVADO := true

# Limiares propostos (T0.3 secao 2; ajustaveis, nao canon).
const PRIMEIRA_HORA_S := 3600.0
const JANELA_DESAB_DIAS := 7
const ESTRESSE_ALTO := 70.0      # dia pesado repetido
const DIAS_ALTO_PARA_AVISO := 2
const ACORDAR_TETO := 60.0       # teto real ao acordar
const DIAS_ACORDAR_PARA_ESCALADA := 3
const DESAB_PARA_ESCALADA := 2   # em janela de 7 dias
const DESAB_PARA_CRITICO := 3    # em janela de 7 dias
const ORG_CASA_PESADA := 35.0    # reusa limiar K38
const DIVIDAS_CASA_PESADA := 5   # reusa limiar K38
const ESTRESSE_OK_AVISO := 55.0  # recuperar da faixa 1
const ESTRESSE_OK_ESCALADA := 60.0
const HISTORICO_MAX := 28

var faixa := 0
var critico_desde_dia := -1
var ultimo_dia_registrado := 0
var desabamentos: Array = []  # dias (janela de 7)
var alto_seguidos := 0
var acordar_alto_seguidos := 0
var ok_seguidos := 0
var congelado_ate_dia := 0
var cruzaria_dia := 0  # dev: cruzaria o irreversivel
var historico: Array = []  # {dia, faixa, motivo}
var _ultimo_resultado: Dictionary = {}


func ligado(dev_forcar := false) -> bool:
    return CAMPANHA_APROVADO or dev_forcar


func limpar_campanha() -> void:
    faixa = 0
    critico_desde_dia = -1
    ultimo_dia_registrado = 0
    desabamentos = []
    alto_seguidos = 0
    acordar_alto_seguidos = 0
    ok_seguidos = 0
    congelado_ate_dia = 0
    cruzaria_dia = 0
    historico = []
    _ultimo_resultado = {}


## Registra o fechamento de um dia (1x/dia, idempotente).
## sinais: {tempo_ativo_s, desabou, estresse_fecho,
## estresse_acordar, dormiu_no_horario, dormiu_cedo,
## comeu_ok, refeicao_completa, casa_minima,
## descanso_ok (pausa de verdade; proxy ate T3.9),
## alivio_imediato (T3.9 futuro), parcial, organizacao,
## dividas}. opcoes: {dev_forcar, final_aprovado} -- o
## segundo so o check/supervisor pos-aprovacao passa true;
## a fiacao de campanha usa FINAL1_APROVADO (false).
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
        "final_aprovado", FINAL1_APROVADO))
    var faixa_antes := faixa
    var domingo := SemanaRotinaRef.eh_domingo(dia)
    var primeira_hora := float(sinais.get(
        "tempo_ativo_s", 0.0)) < PRIMEIRA_HORA_S
    var desabou := bool(sinais.get("desabou", false))
    var estresse := float(sinais.get("estresse_fecho", 0.0))
    var dias_em_critico := 0
    if faixa_antes == 3 and critico_desde_dia >= 0:
        dias_em_critico = maxi(dia - critico_desde_dia, 0)

    # Contadores de repeticao. Na 1a hora nada alimenta a
    # carga (T0.3 secao 6): desabamento so fecha o dia.
    if not primeira_hora:
        if desabou and dia not in desabamentos:
            desabamentos.append(dia)
        alto_seguidos = alto_seguidos + 1 \
            if estresse >= ESTRESSE_ALTO else 0
        acordar_alto_seguidos = acordar_alto_seguidos + 1 \
            if float(sinais.get("estresse_acordar", 0.0)) \
                >= ACORDAR_TETO else 0
    desabamentos = _podar_janela(desabamentos, dia)
    var desab_janela := desabamentos.size()
    var casa_pesada := float(sinais.get(
            "organizacao", 100.0)) < ORG_CASA_PESADA \
        or int(sinais.get("dividas", 0)) \
            >= DIVIDAS_CASA_PESADA

    # Evidencia acumulada -> faixa alvo (subida clampada
    # abaixo; alvo menor sozinho nunca derruba faixa).
    var alvo := 0
    var motivo_alvo := "neutro"
    if desab_janela >= DESAB_PARA_CRITICO \
            or (desabou and casa_pesada \
                and not primeira_hora):
        alvo = 3
        motivo_alvo = "desab_casa_pesada" if desabou \
            and casa_pesada \
            and desab_janela < DESAB_PARA_CRITICO \
            else "repeticao_desabamentos"
    elif desab_janela >= DESAB_PARA_ESCALADA:
        alvo = 2
        motivo_alvo = "repeticao_desabamentos"
    elif acordar_alto_seguidos \
            >= DIAS_ACORDAR_PARA_ESCALADA:
        alvo = 2
        motivo_alvo = "acordar_no_teto_repetido"
    elif desabou or alto_seguidos \
            >= DIAS_ALTO_PARA_AVISO:
        alvo = 1
        motivo_alvo = "desabamento" if desabou \
            else "estresse_alto_repetido"

    # Dia ok / recuperacao nomeada / parcial / alivio.
    var dormiu := bool(sinais.get("dormiu_no_horario",
        false)) and not desabou
    var comeu := bool(sinais.get("comeu_ok", false))
    var casa_ok := bool(sinais.get("casa_minima", false))
    var dia_ok := not desabou and dormiu and comeu \
        and estresse < ESTRESSE_OK_ESCALADA
    ok_seguidos = ok_seguidos + 1 if dia_ok else 0
    var recuperou := false
    if faixa_antes == 1:
        recuperou = dia_ok and estresse < ESTRESSE_OK_AVISO
    elif faixa_antes == 2:
        recuperou = dia_ok and casa_ok \
            and ok_seguidos >= 2
    elif faixa_antes == 3:
        recuperou = not desabou \
            and bool(sinais.get("dormiu_cedo", false)) \
            and bool(sinais.get("refeicao_completa",
                false)) \
            and bool(sinais.get("descanso_ok", false)) \
            and estresse < ESTRESSE_OK_ESCALADA
    var parcial := not desabou and not recuperou and (
        bool(sinais.get("parcial", false))
        or (faixa_antes >= 1 and estresse \
            < ESTRESSE_ALTO and (dormiu or comeu
                or casa_ok
                or bool(sinais.get("descanso_ok",
                    false)))))
    var alivio := not desabou and bool(sinais.get(
        "alivio_imediato", false))
    var congelou := parcial or alivio

    var motivo := "mantem_faixa"
    var cruzaria := false
    var irreversivel := false
    if faixa_antes >= 4:
        motivo = "irreversivel_pronto"
        irreversivel = true
    elif faixa_antes == 3 and desabou \
            and dias_em_critico >= 1 \
            and not primeira_hora and not domingo:
        # Novo desabamento depois da janela em critico.
        if final_aprovado:
            faixa = 4
            irreversivel = true
            motivo = "irreversivel_pronto"
        else:
            # Final 1 nao aprovado (cena e T4): sinaliza
            # p/ leitura dev, faixa segue critica, nada
            # encerra e o proximo dia bom ainda recupera.
            cruzaria = true
            cruzaria_dia = dia
            motivo = "cruzaria_irreversivel"
    elif recuperou and faixa_antes >= 1:
        faixa = faixa_antes - 1
        ok_seguidos = 0
        motivo = "recuperacao"
    elif domingo and dia_ok \
            and estresse < ESTRESSE_OK_AVISO \
            and faixa_antes >= 1 and not primeira_hora:
        # Domingo de descanso de verdade derruba 1 faixa
        # de estresse (T0.3 secao 6, proposta). Domingo
        # ruim, ao contrario, so carrega (subida abaixo e
        # pela evidencia do dia, nunca pela data).
        faixa = faixa_antes - 1
        ok_seguidos = 0
        motivo = "domingo_descanso"
    elif congelou and faixa_antes >= 1:
        # Parcial/alivio compra o dia: nao sobe, nao desce.
        congelado_ate_dia = dia
        motivo = "alivio_compra_dia" if alivio \
            else "parcial_congela"
    elif alvo > faixa_antes:
        var teto := 1 if primeira_hora else 3
        faixa = mini(faixa_antes + 1, mini(alvo, teto))
        motivo = "primeira_hora_aviso" if primeira_hora \
            else motivo_alvo
    if faixa == 3 and faixa_antes < 3:
        critico_desde_dia = dia
    elif faixa < 3:
        critico_desde_dia = -1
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
        "desab_janela": desab_janela,
        "dias_em_critico": dias_em_critico,
        "cruzaria_irreversivel": cruzaria,
        "irreversivel_pronto": irreversivel,
        "motivo": motivo,
        "texto_leitura": _texto_leitura(faixa,
            faixa_antes, motivo),
        "texto_celular": texto_celular(true),
        "texto_acordar": aviso_acordar(true),
        "canais": _canais(faixa, estresse, desabou)}
    return _ultimo_resultado.duplicate(true)


## Canais reais do aviso (T0.3: >=2). Leitura do dia e
## celular sao garantidos pela fiacao com faixa >=1; corpo
## entra quando o estresse vivo ja le no corpo/lente.
func _canais(faixa_atual: int, estresse: float,
        desabou: bool) -> Array:
    if faixa_atual < 1:
        return []
    var canais: Array = ["leitura", "celular"]
    if desabou or estresse >= 55.0:
        canais.append("corpo")
    return canais


func _texto_leitura(faixa_atual: int, faixa_antes: int,
        motivo: String) -> String:
    if motivo == "recuperacao" \
            or motivo == "domingo_descanso":
        return "O descanso fez efeito — o corpo dela " \
            + "baixou o ritmo um pouco."
    match faixa_atual:
        1:
            return "O corpo dela pediu pausa — coração " \
                + "acelerado, rosto cansado. Dormir no " \
                + "horário e comer bem amanhã ajuda a " \
                + "baixar o ritmo."
        2:
            return "Não é só hoje: o cansaço vem se " \
                + "repetindo e a casa sente junto. Dois " \
                + "dias seguidos de sono, comida e casa " \
                + "minimamente em ordem baixam o peso."
        3:
            return "Ela está no limite há dias — corpo, " \
                + "casa e rotina pedindo socorro ao mesmo " \
                + "tempo. Um dia inteiro de cuidado " \
                + "(deitar cedo, refeição completa e uma " \
                + "pausa de verdade) ainda baixa o peso; " \
                + "desabar de novo assim é perigoso."
    return ""


## Linha persistente da lista da casa no celular (""
## = nada). Quem chama passa o gate efetivo.
func texto_celular(esta_ligado: bool) -> String:
    if not esta_ligado:
        return ""
    match faixa:
        1:
            return "Ela anda no limite — dormir no " \
                + "horário e comer bem ajuda"
        2:
            return "Cansaço se repetindo — dois dias de " \
                + "sono, comida e casa em ordem aliviam"
        3:
            return "No limite há dias — hoje: deitar " \
                + "cedo, comer bem e uma pausa de verdade"
    return ""


## Aviso ao acordar ("": nada). Rotina, nunca misterio.
func aviso_acordar(esta_ligado: bool) -> String:
    if not esta_ligado:
        return ""
    match faixa:
        1:
            return "ela acordou pesada — hoje vale " \
                + "comer bem e deitar no horário"
        2:
            return "ela acordou cansada de novo — sono, " \
                + "comida e casa em ordem, sem pressa"
        3:
            return "ela acordou no limite — hoje é dia " \
                + "de cuidado: comer bem, pausar e " \
                + "deitar cedo"
    return ""


func _podar_janela(dias: Array, dia: int) -> Array:
    var fora: Array = []
    for d in dias:
        if int(d) > dia - JANELA_DESAB_DIAS \
                and int(d) <= dia and int(d) not in fora:
            fora.append(int(d))
    fora.sort()
    return fora


# ---------- save (chave opcional v1, migra neutro) ----------

func para_save() -> Dictionary:
    return {"faixa": faixa,
        "critico_desde_dia": critico_desde_dia,
        "ultimo_dia_registrado": ultimo_dia_registrado,
        "desabamentos": desabamentos.duplicate(),
        "alto_seguidos": alto_seguidos,
        "acordar_alto_seguidos": acordar_alto_seguidos,
        "ok_seguidos": ok_seguidos,
        "congelado_ate_dia": congelado_ate_dia,
        "cruzaria_dia": cruzaria_dia,
        "historico": historico.duplicate(true)}


## Save antigo sem a chave (null/{}) migra neutro e
## retorna false. Faixa 4 so restaura com o Final 1
## aprovado -- save dev nunca ressuscita final sem
## aprovacao do Lukas (clampa pra critico).
func aplicar_save(dados: Variant,
        final_aprovado := FINAL1_APROVADO) -> bool:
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
    var brutos: Array = []
    if d.get("desabamentos") is Array:
        for item in d["desabamentos"]:
            if item is int or item is float:
                brutos.append(int(item))
    desabamentos = _podar_janela(brutos,
        maxi(ultimo_dia_registrado, 1))
    alto_seguidos = clampi(int(d.get(
        "alto_seguidos", 0)), 0, 30)
    acordar_alto_seguidos = clampi(int(d.get(
        "acordar_alto_seguidos", 0)), 0, 30)
    ok_seguidos = clampi(int(d.get("ok_seguidos", 0)),
        0, 30)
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
