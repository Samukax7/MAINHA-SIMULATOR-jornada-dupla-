class_name FavorVizinha
extends RefCounted
## K40 (2026-12-28): a vizinha pede um favor curto e depois
## retribui -- social vira rede, nao so cobranca. Modulo puro
## (sem cena): a logica_dia encena com a visita existente
## (visita_f1), balao, escolha T/Y e canal ja existentes.
## Sem barra de amizade, presente ou romance; recusar/ignorar
## so adia, nunca pune. Numeros = desenho inicial ajustavel.

const DIA_PRIMEIRO_PEDIDO := 2
const HORA_INICIO := 540.0    # 09:00
const HORA_FIM := 1020.0      # 17:00
const CANAL_ACUCAR_SEG := 4.0
const ALIVIO_CUMPRIR := 3.0   # estresse ao emprestar
const DIAS_ATE_RETRIBUIR := 2
const DIAS_ADIAR_RECUSA := 2
const DIAS_ATE_PROXIMO_PEDIDO := 3
const MARMITA_FOME_MAE := 30.0
const MARMITA_FOME_FILHO := 35.0
const MARMITA_ALIVIO := 4.0
const FILHO_BLOCO_MIN := 120.0  # 2 h de jogo de respiro
const FILHO_ATENCAO_ALIVIO := 30.0
const FILHO_TEDIO_ALIVIO := 30.0

## "" | pedido_na_porta | aceito | retribuir |
## retribuicao_na_porta
var estado := ""
var proximo_pedido_dia := DIA_PRIMEIRO_PEDIDO
var retribuir_dia := 0
var ciclo := 0  # retribuicoes ja feitas; alterna o tipo
var ultimo_disparo_dia := 0
var filho_ate_dia := 0
var filho_ate_hora := 0.0
var contadores := {"pedido": 0, "cumprido": 0,
    "recusado": 0, "ignorado": 0, "marmita": 0, "filho": 0}


## O que cabe disparar agora: "pedido", "retribuicao" ou "".
## Um disparo por dia no maximo (ignorar nao re-toca a
## campainha no mesmo dia).
func devido(dia: int, hora_min: float) -> String:
    if hora_min < HORA_INICIO or hora_min > HORA_FIM:
        return ""
    if dia <= ultimo_disparo_dia:
        return ""
    if estado == "" and dia >= proximo_pedido_dia:
        return "pedido"
    if estado == "retribuir" and dia >= retribuir_dia:
        return "retribuicao"
    return ""


func marcar_disparo(tipo: String, dia: int) -> bool:
    if tipo == "pedido" and estado == "":
        estado = "pedido_na_porta"
    elif tipo == "retribuicao" and estado == "retribuir":
        estado = "retribuicao_na_porta"
    else:
        return false
    ultimo_disparo_dia = dia
    if tipo == "pedido":
        contadores["pedido"] = int(contadores["pedido"]) + 1
    return true


## T na conversa: aceitou; o canal curto cumpre de verdade.
func aceitar() -> bool:
    if estado != "pedido_na_porta":
        return false
    estado = "aceito"
    return true


## Canal do acucar concluiu: ela deve uma, volta em
## DIAS_ATE_RETRIBUIR dias.
func cumprir(dia: int) -> bool:
    if estado != "aceito":
        return false
    estado = "retribuir"
    retribuir_dia = dia + DIAS_ATE_RETRIBUIR
    contadores["cumprido"] = int(contadores["cumprido"]) + 1
    return true


## Y, nao atender, ou aceitar e ela ir embora antes do canal
## fechar: adia sem punir (sem estresse, divida ou cobranca).
func recusar_ou_ignorar(dia: int, recusou: bool) -> bool:
    if estado not in ["pedido_na_porta", "aceito"]:
        return false
    estado = ""
    proximo_pedido_dia = dia + DIAS_ADIAR_RECUSA
    var chave := "recusado" if recusou else "ignorado"
    contadores[chave] = int(contadores[chave]) + 1
    return true


## Tipo da retribuicao deste ciclo (alterna marmita/filho).
func tipo_retribuicao() -> String:
    return "marmita" if ciclo % 2 == 0 else "filho"


## Atendeu a retribuicao: aplica o tipo do ciclo, agenda o
## proximo pedido e fecha o ciclo. Retorna o tipo aplicado
## ("" se nao havia retribuicao na porta).
func aplicar_retribuicao(dia: int, hora_min: float) -> String:
    if estado != "retribuicao_na_porta":
        return ""
    var tipo := tipo_retribuicao()
    if tipo == "filho":
        filho_ate_dia = dia
        filho_ate_hora = hora_min + FILHO_BLOCO_MIN
    contadores[tipo] = int(contadores[tipo]) + 1
    ciclo += 1
    estado = ""
    retribuir_dia = 0
    proximo_pedido_dia = dia + DIAS_ATE_PROXIMO_PEDIDO
    return tipo


## Nao atendeu a retribuicao: ela volta amanha, nao se perde.
func adiar_retribuicao(dia: int) -> bool:
    if estado != "retribuicao_na_porta":
        return false
    estado = "retribuir"
    retribuir_dia = dia + 1
    contadores["ignorado"] = int(contadores["ignorado"]) + 1
    return true


## Bloco "ela fica com o filho" ativo neste dia/hora?
func filho_pausado(dia: int, hora_min: float) -> bool:
    return dia == filho_ate_dia and hora_min < filho_ate_hora


func serializar() -> Dictionary:
    return {"estado": estado,
        "proximo_pedido_dia": proximo_pedido_dia,
        "retribuir_dia": retribuir_dia, "ciclo": ciclo,
        "ultimo_disparo_dia": ultimo_disparo_dia,
        "filho_ate_dia": filho_ate_dia,
        "filho_ate_hora": filho_ate_hora,
        "contadores": contadores.duplicate()}


## Save antigo sem a chave (null/{}) migra p/ estado inicial
## e retorna false; valores fora da faixa sao clampados e
## estado desconhecido vira "" (nunca trava o load).
func restaurar(dados: Variant) -> bool:
    estado = ""
    proximo_pedido_dia = DIA_PRIMEIRO_PEDIDO
    retribuir_dia = 0
    ciclo = 0
    ultimo_disparo_dia = 0
    filho_ate_dia = 0
    filho_ate_hora = 0.0
    contadores = {"pedido": 0, "cumprido": 0, "recusado": 0,
        "ignorado": 0, "marmita": 0, "filho": 0}
    if not (dados is Dictionary) or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    var salvo := String(d.get("estado", ""))
    # visita na porta nao salva (save recusa com visita ativa);
    # se vier, volta p/ o estado estavel equivalente
    match salvo:
        "pedido_na_porta", "aceito":
            estado = ""
        "retribuicao_na_porta":
            estado = "retribuir"
        "retribuir":
            estado = "retribuir"
        _:
            estado = ""
    proximo_pedido_dia = maxi(int(d.get(
        "proximo_pedido_dia", DIA_PRIMEIRO_PEDIDO)),
        DIA_PRIMEIRO_PEDIDO)
    retribuir_dia = maxi(int(d.get("retribuir_dia", 0)), 0)
    if estado == "retribuir" and retribuir_dia < 1:
        retribuir_dia = proximo_pedido_dia
    ciclo = maxi(int(d.get("ciclo", 0)), 0)
    ultimo_disparo_dia = maxi(int(d.get(
        "ultimo_disparo_dia", 0)), 0)
    filho_ate_dia = maxi(int(d.get("filho_ate_dia", 0)), 0)
    filho_ate_hora = clampf(float(d.get(
        "filho_ate_hora", 0.0)), 0.0, 1410.0)
    var salvos: Variant = d.get("contadores", {})
    if salvos is Dictionary:
        for chave in contadores:
            contadores[chave] = maxi(int(
                (salvos as Dictionary).get(chave, 0)), 0)
    return true
