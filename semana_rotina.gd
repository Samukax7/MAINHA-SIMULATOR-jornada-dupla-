class_name SemanaRotina
extends RefCounted
## K8 (2026-12-28): rotina semanal. Modulo puro (sem cena):
## a logica_dia pergunta aqui que dia da semana e, se pode
## trabalhar, quando o convite da pracinha e devido e que
## expectativas de trabalho suprimir/adicionar. Sem HUD nova,
## moeda, mapa ou elenco novos; falha suave, leve.
##
## Desenho (Lukas, 2026-12-28): seg-sex rotina definida
## (trabalho/cuidados/entregas); sabado comeca igual e ~15h
## dispara o evento da pracinha; domingo rotina comum SEM
## trabalho e com visitas podendo aumentar; varias semanas
## repetem. Conclusao/avaliacao da semana e K38 (nao aqui) e
## final nunca e por calendario.
##
## Dia 1 da campanha = segunda-feira (desenho inicial
## registravel): tudo deriva do `dia` ja salvo em
## logica_dia, entao save antigo migra de graca -- um save
## no dia 6 acorda sabado sem chave nova. Numeros abaixo =
## desenho inicial ajustavel, nao canon fechado.

const DIAS_POR_SEMANA := 7
# Sabado: manha igual a dia util, tarde e da pracinha.
# PONTO ABERTO do Lukas: "manha de sabado inclui
# trabalho?" -- desenho inicial: sim, so ate as 15:00.
# Se ele decidir que nao, basta baixar este teto (ex.:
# 330.0 = nunca) ou suprimir bloco_manha no sabado em
# ids_trabalho_suprimidos(); nada mais muda.
const SABADO_TRABALHO_ATE := 900.0   # 15:00 (exclusivo)
const PRACINHA_INICIO := 900.0        # sabado 15:00
const PRACINHA_FIM := 1020.0          # sabado 17:00
const PRACINHA_PRAZO := 1020.0        # expectativa ate 17:00
# Domingo: janela diurna p/ UMA visita extra alem da comum
# (supervisor decide a encenacao com a visita existente).
const VISITA_EXTRA_DOMINGO_INICIO := 600.0   # 10:00
const VISITA_EXTRA_DOMINGO_FIM := 1020.0     # 17:00

const _NOMES := ["segunda", "terça", "quarta", "quinta",
    "sexta", "sábado", "domingo"]
const _NOMES_CURTOS := ["seg", "ter", "qua", "qui", "sex",
    "sáb", "dom"]

## Estado minimo (so p/ nao repetir disparo no mesmo dia;
## o calendario em si nao guarda nada).
var ultimo_sabado_pracinha_dia := 0
var ultimo_domingo_extra_dia := 0


# ---------- calendario (puro, derivado do dia salvo) ----------

## 0=segunda .. 6=domingo. Dia < 1 e tratado como dia 1
## (nunca quebra com save estranho).
static func indice(dia: int) -> int:
    return (maxi(dia, 1) - 1) % DIAS_POR_SEMANA


## "segunda".."domingo" (com acento, p/ exibicao).
static func nome(dia: int) -> String:
    return _NOMES[indice(dia)]


## "seg".."dom" (p/ celular/HUD apertada).
static func nome_curto(dia: int) -> String:
    return _NOMES_CURTOS[indice(dia)]


## Semana da campanha, 1-based: dias 1-7 = semana 1.
static func semana_numero(dia: int) -> int:
    return (maxi(dia, 1) - 1) / DIAS_POR_SEMANA + 1


static func eh_dia_util(dia: int) -> bool:
    return indice(dia) <= 4


static func eh_sabado(dia: int) -> bool:
    return indice(dia) == 5


static func eh_domingo(dia: int) -> bool:
    return indice(dia) == 6


## Rotulo pronto p/ celular/leitura: "sábado · semana 1".
static func rotulo(dia: int) -> String:
    return "%s · semana %d" % [nome(dia), semana_numero(dia)]


# ---------- trabalho ----------

## Domingo nunca; sabado so ate SABADO_TRABALHO_ATE
## (manha igual, depois pracinha); seg-sex sempre.
## hora_min no formato da logica_dia (minutos do dia).
static func trabalho_permitido(dia: int,
        hora_min: float) -> bool:
    if eh_domingo(dia):
        return false
    if eh_sabado(dia):
        return hora_min < SABADO_TRABALHO_ATE
    return true


## Aviso curto p/ PC/celular quando o trabalho esta
## bloqueado; "" se permitido. Nao pune, so explica.
static func motivo_sem_trabalho(dia: int,
        hora_min: float) -> String:
    if trabalho_permitido(dia, hora_min):
        return ""
    if eh_domingo(dia):
        return "Domingo sem trabalho — hoje é casa, " \
            + "filho e visita."
    return "Sábado à tarde é da pracinha — " \
        + "o trabalho espera segunda."


# ---------- pracinha (sabado) e visita extra (domingo) ----------

## Convite da pracinha devido agora? Sabado, janela
## 15:00-17:00, 1x/dia. A pracinha em si ainda NAO existe
## no espaco (K9/Lista 4): aqui e so o disparo/convite
## honesto, sem fingir pracinha nem cutscene.
static func pracinha_devida(dia: int, hora_min: float,
        ja_disparou_hoje: bool) -> bool:
    return eh_sabado(dia) and not ja_disparou_hoje \
        and hora_min >= PRACINHA_INICIO \
        and hora_min <= PRACINHA_FIM


## Janela da visita extra de domingo (alem da comum),
## 1x/dia. Quem encena (visita existente) e o supervisor.
static func visita_extra_domingo(dia: int,
        hora_min: float, ja_teve_extra: bool) -> bool:
    return eh_domingo(dia) and not ja_teve_extra \
        and hora_min >= VISITA_EXTRA_DOMINGO_INICIO \
        and hora_min <= VISITA_EXTRA_DOMINGO_FIM


## Versoes com o estado interno (supervisor nao precisa
## guardar os flags): devida agora / marcar que disparou.
func pracinha_devida_agora(dia: int,
        hora_min: float) -> bool:
    return pracinha_devida(dia, hora_min,
        ultimo_sabado_pracinha_dia == dia)


func marcar_pracinha(dia: int) -> void:
    ultimo_sabado_pracinha_dia = maxi(dia, 0)


func visita_extra_devida_agora(dia: int,
        hora_min: float) -> bool:
    return visita_extra_domingo(dia, hora_min,
        ultimo_domingo_extra_dia == dia)


func marcar_visita_extra(dia: int) -> void:
    ultimo_domingo_extra_dia = maxi(dia, 0)


# ---------- expectativas do dia ----------

## Ids de trabalho que _gerar_expectativas deve SUPRIMIR
## neste dia: domingo sem bloco nenhum; sabado sem o bloco
## da tarde (a manha segue igual). Cuidados/entregas e
## casa_visita nao sao suprimidos aqui.
static func ids_trabalho_suprimidos(dia: int) -> Array:
    if eh_domingo(dia):
        return ["bloco_manha", "bloco_tarde"]
    if eh_sabado(dia):
        return ["bloco_tarde"]
    return []


## Expectativas extras p/ adicionar (dados puros no mesmo
## formato de _gerar_expectativas: id/dono/prazo/texto/
## custo; o supervisor poe estado="pendente" e decide como
## cumprir/perder). Sabado ganha a pracinha como
## expectativa LEVE, sem punicao dura: nao ir so adia p/ o
## proximo sabado (a pracinha em si espera o K9). Domingo
## nao ganha expectativa nova: visita extra e evento, nao
## cobranca.
static func expectativas_extras(dia: int) -> Array:
    if eh_sabado(dia):
        return [{"id": "pracinha_sabado", "dono": "filho",
            "prazo": PRACINHA_PRAZO,
            "texto": "Pracinha com o filho à tarde " \
                + "(convite das 15:00)",
            "custo": "sem punição — se não der, " \
                + "fica pro próximo sábado"}]
    return []


# ---------- save (minimo, tolerante) ----------

func para_save() -> Dictionary:
    return {
        "ultimo_sabado_pracinha_dia":
            ultimo_sabado_pracinha_dia,
        "ultimo_domingo_extra_dia":
            ultimo_domingo_extra_dia}


## Save antigo sem a chave (null/{}) migra p/ estado
## inicial e retorna false; valores negativos clampam.
## O calendario nao precisa de save: deriva do `dia`.
func aplicar_save(dados: Variant) -> bool:
    ultimo_sabado_pracinha_dia = 0
    ultimo_domingo_extra_dia = 0
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    ultimo_sabado_pracinha_dia = maxi(int(d.get(
        "ultimo_sabado_pracinha_dia", 0)), 0)
    ultimo_domingo_extra_dia = maxi(int(d.get(
        "ultimo_domingo_extra_dia", 0)), 0)
    return true


## Aliases no molde de favor_vizinha.gd (serializar/
## restaurar), p/ o supervisor ligar do jeito que preferir.
func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)
