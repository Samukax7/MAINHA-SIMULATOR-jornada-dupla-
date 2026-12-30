extends RefCounted
## K20 (Lista 3): relacao filho x gato e escolha da cena entre
## os dois -- carinho, brincar, puxar rabo, dormir junto.
## Modulo PURO (sem no, sem HUD, sem texto): filho_npc.gd encena
## o que daqui sai; logica_dia.gd alimenta pelos registros
## publicos (atencao K17, livro K19, repreensao K21, elogio
## K22) e guarda serializar() no save. Anti-Frankenstein: fecha
## o ciclo que ja existe (atencao/livro/nao/elogio), sem moeda,
## sem mapa, sem elenco novo, falha sempre suave.
##
## Relacao continua interna -100..100, comecando neutra (0):
##   >= 25 boa | -24..24 neutra | <= -25 ruim
## Filho bem cuidado (atencao, livro junto, elogio) fica gentil
## com o gato; filho sem atencao recente e relacao negativa
## puxa o rabo -- e a mae intervem pelo "nao" que ja existe
## (baguncou -> pose de nao) ou pelo elogio quando ele e gentil.
## Repreensao LOGO APOS o puxao ensina: sobe a relacao e trava
## o proximo puxao por mais tempo. Repreensao sem puxao recente
## so frustra: desce um pouco. Nada aqui pune nem da game over.

const VERSAO := 1
const LIMIAR_BOA := 25.0
const LIMIAR_RUIM := -25.0
## Cenas raras e legiveis, sem spam: pausa global depois de
## qualquer cena + pausa propria de cada uma (segundos reais;
## o dia dura 45 min, entao cena e acontecimento, nao rotina).
const COOLDOWN_GLOBAL := 100.0
const COOLDOWN_INICIAL := 90.0
const COOLDOWN_CENA := {
    "carinho": 120.0, "brincar": 150.0,
    "puxar_rabo": 240.0, "dormir_junto": 300.0,
}
## Porta fechada/gato em outro comodo: cancela suave e tenta
## de novo logo, sem penalidade nenhuma.
const RETRY_PORTA := 20.0
## Janela em que a repreensao conta como correcao do puxao.
const JANELA_CORRECAO := 90.0
## Atencao recente decai devagar: colo/livro de manha ainda
## contam no comeco da tarde, mas nao o dia inteiro.
const DECAIMENTO_ATENCAO := 100.0 / 900.0  # 0 em ~15 min

var relacao := 0.0
var atencao_recente := 40.0
var atencao_dia := 0.0
var contadores := {"carinho": 0, "brincar": 0,
    "puxar_rabo": 0, "dormir_junto": 0, "cancelada": 0}
var ultimo_livro_cor := ""
var _tempo := 0.0
var _cooldown_global := COOLDOWN_INICIAL
var _cooldowns := {}       # cena -> segundos restantes
var _ultimo_puxao_em := -1e9
var _ultima_cena := ""
var _atencoes_dia := 0     # rendimento decrescente no dia
var _elogios_dia := 0

# ---------- leitura ----------
func faixa() -> String:
    if relacao >= LIMIAR_BOA:
        return "boa"
    if relacao <= LIMIAR_RUIM:
        return "ruim"
    return "neutra"

func cooldown_restante(cena := "") -> float:
    if cena == "":
        return _cooldown_global
    return maxf(_cooldown_global,
        float(_cooldowns.get(cena, 0.0)))

func ultima_cena() -> String:
    return _ultima_cena

# ---------- registros (supervisor liga na logica) ----------
## K17: atencao que a mae deu hoje, casando com
## logica_dia.registrar_atencao_filho(pontos, tipo): o
## supervisor liga _filho.registrar_atencao_gato(tipo, pontos)
## la dentro. Com pontos > 0 (colo chama por frame com
## pontos pequenos, teto anti-farm ja e do K17), a relacao
## anda proporcional: colo cheio (30) ~ +3,6, atender (10)
## +1,2, dormir (20) +2,4, objeto (15) +1,8. Tipo "elogio"
## e ignorado aqui: K22 ja conta via registrar_incentivo do
## filho (sem dobrar). Sem pontos (chamada direta por tipo),
## vale a tabela com rendimento decrescente no dia.
func registrar_atencao(tipo := "colo",
        pontos := 0.0) -> float:
    if tipo == "elogio":
        return relacao
    if pontos > 0.0:
        atencao_dia += pontos
        atencao_recente = clampf(
            atencao_recente + pontos * 1.5, 0.0, 100.0)
        return _mover(pontos * 0.12)
    var base := 4.0 if tipo in ["colo", "brincar"] else 2.5
    var fator: float = [1.0, 0.7, 0.45, 0.25][
        mini(_atencoes_dia, 3)]
    _atencoes_dia += 1
    atencao_dia += base * fator * 4.0
    atencao_recente = clampf(atencao_recente + 30.0 * fator,
        0.0, 100.0)
    return _mover(base * fator)

## K19: livro lido junto -- supervisor liga em
## livros_armario.registrar_leitura(cor). A cor so fica
## registrada (historico ja vai pro save pelo K19).
## Momento calmo: gentileza.
func registrar_livro(cor := "") -> float:
    ultimo_livro_cor = cor
    atencao_dia += 12.0
    atencao_recente = clampf(atencao_recente + 25.0, 0.0, 100.0)
    return _mover(4.0)

## K22: elogio/incentivo da mae (filho_npc chama de dentro
## de registrar_incentivo, so quando registrou de verdade).
## Logo depois de uma cena
## gentil vale mais (reforca o carinho, nao so o humor).
func registrar_elogio() -> float:
    var fator: float = [1.0, 0.7, 0.45, 0.25][
        mini(_elogios_dia, 3)]
    _elogios_dia += 1
    atencao_recente = clampf(atencao_recente + 15.0 * fator,
        0.0, 100.0)
    var bonus := 2.0 if _ultima_cena in [
        "carinho", "brincar", "dormir_junto"] else 0.0
    return _mover((5.0 + bonus) * fator)

## K21: o "nao" da mae (filho_npc chama de dentro de
## registrar_repreensao, so com ela na frente). Com puxao
## recente, e correcao: ele
## aprende (relacao sobe e o puxao trava por mais tempo).
## Sem puxao recente, e so frustracao: desce um pouco.
func registrar_repreensao() -> float:
    if _tempo - _ultimo_puxao_em <= JANELA_CORRECAO:
        _cooldowns["puxar_rabo"] = maxf(
            float(_cooldowns.get("puxar_rabo", 0.0)), 420.0)
        _ultimo_puxao_em = -1e9  # correcao consumida
        return _mover(6.0)
    return _mover(-3.0)

## Cena encenada ate o fim (filho_npc chama ao concluir).
## Gentileza concluida aproxima os dois; puxao afasta e marca
## a janela pra mae corrigir com o K21.
func registrar_cena(cena: String) -> float:
    if not contadores.has(cena):
        return relacao
    contadores[cena] = int(contadores[cena]) + 1
    _ultima_cena = cena
    match cena:
        "carinho":
            return _mover(3.0)
        "brincar":
            return _mover(2.0)
        "dormir_junto":
            return _mover(2.0)
        "puxar_rabo":
            _ultimo_puxao_em = _tempo
            atencao_recente = clampf(atencao_recente - 10.0,
                0.0, 100.0)
            return _mover(-8.0)
    return relacao

func _mover(delta: float) -> float:
    relacao = clampf(relacao + delta, -100.0, 100.0)
    return relacao

# ---------- tempo / cooldowns ----------
func avancar(delta: float) -> void:
    if delta <= 0.0:
        return
    _tempo += delta
    _cooldown_global = maxf(0.0, _cooldown_global - delta)
    for cena in _cooldowns:
        _cooldowns[cena] = maxf(0.0,
            float(_cooldowns[cena]) - delta)
    atencao_recente = clampf(
        atencao_recente - DECAIMENTO_ATENCAO * delta, 0.0, 100.0)

## Cena comecou: arma as pausas (global + a dela).
func iniciar_cena(cena: String) -> void:
    _cooldown_global = COOLDOWN_GLOBAL
    _cooldowns[cena] = float(COOLDOWN_CENA.get(cena, 120.0))

## Cena cancelada no caminho (porta fechada, gato fugiu,
## mae pegou no colo): tenta de novo em RETRY_PORTA, sem
## penalidade e sem consumir o cooldown da cena.
func cancelar_cena(_cena: String) -> void:
    contadores["cancelada"] = int(contadores["cancelada"]) + 1
    _cooldown_global = maxf(_cooldown_global, RETRY_PORTA)

## Virada de dia: atencao do dia zera, relacao fica (e o que
## atravessa os dias) com uma deriva leve rumo ao neutro --
## um dia ruim nao condena a semana, um dia bom nao aposenta
## o cuidado.
func novo_dia() -> void:
    atencao_dia = 0.0
    atencao_recente = 40.0
    _atencoes_dia = 0
    _elogios_dia = 0
    relacao = clampf(relacao * 0.9, -100.0, 100.0)
    _cooldown_global = maxf(_cooldown_global, COOLDOWN_INICIAL)

# ---------- escolha da cena ----------
## contexto (filho_npc monta a partir do mundo real):
##   filho_livre: bool      fora de colo/soneca/refeicao/assento
##   demanda_urgente: bool  pedido no degrau alto (chorando)
##   gato_presente: bool
##   gato_dormindo: bool
##   gato_ocupado: bool     comendo, pulando, no alto (bancada)
##   rota_livre: bool       mesmo alcance sem porta fechada;
##                          false = outro comodo/porta fechada
## Devolve {"cena": String, "motivo": String}: cena "" = nada
## agora, motivo diz por que (p/ teste e depuracao, sem HUD).
func avaliar(contexto: Dictionary) -> Dictionary:
    if not bool(contexto.get("filho_livre", false)):
        return {"cena": "", "motivo": "filho_ocupado"}
    if bool(contexto.get("demanda_urgente", false)):
        return {"cena": "", "motivo": "demanda_urgente"}
    if not bool(contexto.get("gato_presente", false)):
        return {"cena": "", "motivo": "sem_gato"}
    if not bool(contexto.get("rota_livre", false)):
        return {"cena": "", "motivo": "porta_fechada"}
    if bool(contexto.get("gato_ocupado", false)):
        return {"cena": "", "motivo": "gato_ocupado"}
    if _cooldown_global > 0.0:
        return {"cena": "", "motivo": "cooldown"}
    if bool(contexto.get("gato_dormindo", false)):
        # dormindo so recebe companhia calma, e so de quem
        # esta bem com ele; relacao ruim nao perturba o sono
        if faixa() == "ruim":
            return {"cena": "", "motivo": "relacao_ruim"}
        return _se_liberada("dormir_junto")
    # gato acordado: relacao ruim (ou atencao zerada com
    # relacao ja negativa) vira puxao de rabo -- legivel sem
    # texto, e a mae intervem com o "nao"/elogio depois
    if faixa() == "ruim" or (relacao < 0.0
            and atencao_recente <= 5.0):
        return _se_liberada("puxar_rabo")
    # boa/neutra: alterna carinho e brincar p/ nao repetir a
    # mesma cena; relacao boa brinca mais, neutra acaricia mais
    var carinhos := int(contadores["carinho"])
    var brincadeiras := int(contadores["brincar"])
    var preferida := "carinho"
    if faixa() == "boa" and brincadeiras <= carinhos:
        preferida = "brincar"
    elif faixa() == "neutra" and carinhos > brincadeiras + 1:
        preferida = "brincar"
    var escolha := _se_liberada(preferida)
    if escolha["cena"] != "":
        return escolha
    var outra := "brincar" if preferida == "carinho" \
        else "carinho"
    return _se_liberada(outra)

func _se_liberada(cena: String) -> Dictionary:
    if float(_cooldowns.get(cena, 0.0)) > 0.0:
        return {"cena": "", "motivo": "cooldown_" + cena}
    return {"cena": cena, "motivo": "ok"}

func escolher_cena(contexto: Dictionary) -> String:
    return String(avaliar(contexto)["cena"])

# ---------- persistencia ----------
## So o que atravessa sessao/dia. Cooldowns salvam o RESTANTE
## (como os da logica), nunca o relogio absoluto.
func serializar() -> Dictionary:
    var restantes := {}
    for cena in _cooldowns:
        if float(_cooldowns[cena]) > 0.0:
            restantes[cena] = float(_cooldowns[cena])
    return {
        "versao": VERSAO,
        "relacao": relacao,
        "atencao_recente": atencao_recente,
        "atencao_dia": atencao_dia,
        "contadores": contadores.duplicate(),
        "ultimo_livro_cor": ultimo_livro_cor,
        "ultima_cena": _ultima_cena,
        "cooldown_global": _cooldown_global,
        "cooldowns": restantes,
        "atencoes_dia": _atencoes_dia,
        "elogios_dia": _elogios_dia,
    }

## Save antigo (sem a chave filho_gato, dicionario vazio ou
## nulo) migra pro padrao neutro sem quebrar; valores fora da
## faixa sao clampados. Devolve true se leu dados de verdade.
func restaurar(dados: Variant) -> bool:
    relacao = 0.0
    atencao_recente = 40.0
    atencao_dia = 0.0
    contadores = {"carinho": 0, "brincar": 0, "puxar_rabo": 0,
        "dormir_junto": 0, "cancelada": 0}
    ultimo_livro_cor = ""
    _ultima_cena = ""
    _cooldown_global = COOLDOWN_INICIAL
    _cooldowns.clear()
    _ultimo_puxao_em = -1e9
    _atencoes_dia = 0
    _elogios_dia = 0
    if dados == null or not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    relacao = clampf(float(d.get("relacao", 0.0)), -100.0, 100.0)
    atencao_recente = clampf(
        float(d.get("atencao_recente", 40.0)), 0.0, 100.0)
    atencao_dia = maxf(0.0, float(d.get("atencao_dia", 0.0)))
    var salvos: Dictionary = d.get("contadores", {})
    for cena in contadores:
        contadores[cena] = maxi(0, int(salvos.get(cena, 0)))
    ultimo_livro_cor = String(d.get("ultimo_livro_cor", ""))
    _ultima_cena = String(d.get("ultima_cena", ""))
    _cooldown_global = clampf(
        float(d.get("cooldown_global", COOLDOWN_INICIAL)),
        0.0, COOLDOWN_GLOBAL)
    var cds: Dictionary = d.get("cooldowns", {})
    for cena in cds:
        if COOLDOWN_CENA.has(cena):
            _cooldowns[cena] = clampf(float(cds[cena]), 0.0,
                420.0)
    _atencoes_dia = maxi(0, int(d.get("atencoes_dia", 0)))
    _elogios_dia = maxi(0, int(d.get("elogios_dia", 0)))
    return true
