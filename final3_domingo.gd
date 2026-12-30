class_name Final3Domingo
extends RefCounted
## Lista 4 T6.1 (2026-12-29): conclusao de domingo e
## avaliacao da semana -- a DECISAO entre semana que
## segurou (dispara o hook do Final 3, T6.2, e continua
## pra semana seguinte) e semana que pesou (avisos e
## escalada carregam pra segunda, sem Final 3 e sem
## encerrar). Modulo puro (sem cena/HUD/draw call): a
## logica_dia chama decidir() no fechamento do domingo,
## DEPOIS de domingo_conclusao.concluir() (K38) e dos
## registrar_dia() das escaladas T3.1-T3.4 daquele dia,
## e quem encena a cutscene do espelho (T6.2) e o
## supervisor, a partir do hook devolvido -- nunca daqui.
##
## Principio 11 (calendario avalia, nao condena): domingo
## NUNCA dispara final ruim, em nenhuma faixa, com nenhum
## sinal. Este modulo nao tem caminho para Final 1/2:
## final ruim so por evento pesado acumulado nas trilhas
## T3.1-T3.3, em qualquer dia, depois de escalada legivel
## (T0.3). Aqui o pior desfecho e "pesou_critico": sem
## cena do espelho esta semana, avisos carregados, jogo
## segue pra segunda. Sem nota, sem trofeu, sem sentenca
## (K38): nenhum numero/faixa vai pra tela; os textos sao
## de rotina, nos canais que ja existem.
##
## GATE: campanha LIGADA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes desligada,
## padrao T2.5/T3.x) ate o supervisor ligar com aprovacao
## do Lukas. Sem gate nem A/B dev (dev_forcar), decidir()
## e inerte: nao decide, nao conta, nao dispara hook,
## campanha identica a de hoje (K38 sozinho).
##
## SEM DUPLA CONTAGEM (auditoria T0.3: a foto K38 usa
## sinais correlacionados -- conta atrasada, saldo,
## estresse, dividas, cobrancas, organizacao -- e as
## trilhas leem parte dos mesmos fatos): a decisao e um
## OU de duas lentes binarias, nunca uma soma.
##   Lente foto (K38): apertada ou nao, com os motivos
##     ja legiveis do domingo_conclusao. Nao reler
##     estresse/saldo/organizacao crus aqui.
##   Lente memoria (T3.1-T3.4): faixa de cada trilha
##     (0 normal, 1 aviso, 2 escalada, 3 critico) e a
##     faixa da casa. Faixa ja e o acumulo com justica
##     (sobe 1/dia, recupera, 1a hora so aviso); reler o
##     fato cru somaria o mesmo peso duas vezes.
## Semana pesou se QUALQUER lente pesar (regras abaixo);
## segurou so se as duas estiverem leves. Os avisos
## carregados deduplicam por tema: trilha pesada cujo
## tema ja esta num motivo K38 nao gera segundo aviso.
##
## REGRAS (numeros = PROPOSTA AJUSTAVEL, nao canon;
## calibragem e playtest do Lukas, T7):
##   pesou_critico: alguma trilha em faixa 3 (critico)
##     ou cruzaria_irreversivel sinalizado por uma trilha
##     -- nao celebra por cima de critico, mesmo com a
##     foto K38 leve; o texto extra explica em rotina.
##   pesou: foto K38 apertada, OU duas ou mais trilhas
##     em faixa >= 2 ao mesmo tempo (acumulo largo).
##   segurou: todo o resto -- inclusive UMA trilha em
##     faixa 2 com foto leve (escalada avisada segue
##     legivel nos canais dela; negar o ritual por um
##     unico fio em escalada puniria recuperacao em
##     curso) e faixas 1 (aviso nao nega conclusao).
##   primeira semana protegida (justica de estreia): na
##     semana 1, foto apertada e/ou trilhas em faixa 2
##     NAO negam o Final 3 -- a primeira conclusao ensina
##     o ritual "ate amanha, filho" (T6.2) e a estrutura
##     semanal; os avisos K38 carregam do mesmo jeito,
##     nada e apagado. So pesou_critico (faixa 3 /
##     cruzaria, que ja exigem acumulo legivel e nao
##     armam na 1a hora) nega tambem na semana 1.
##     Idem dentro da 1a hora real de campanha, em
##     qualquer semana (save estranho/atalho dev).
##   final ruim ja ativo (supervisor informa): bloqueado
##     -- domingo nao celebra, nao conta semana e nao
##     compete com a cena que ja manda no jogo.
##
## Idempotente por semana: repetir o mesmo domingo
## devolve a decisao guardada com repetida=true e
## hook_disparar=false (o hook dispara UMA vez por
## semana concluida, mesmo com save/load na leitura).
## Contadores internos (semanas/final3) sao memoria de
## save, nunca trofeu/HUD (T6.6 segue em aberto).

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Gate de aprovacao (virar so o supervisor, com o Lukas).
const CAMPANHA_APROVADO := true

# Limiares propostos (ajustaveis, nao canon).
const PRIMEIRA_HORA_S := 3600.0
const FAIXA_CRITICA := 3        # trilha em critico nega
const FAIXA_ESCALADA := 2       # 2+ trilhas aqui negam
const TRILHAS_ESCALADA_PARA_PESAR := 2
const PRIMEIRA_SEMANA_PROTEGIDA := true
const HISTORICO_MAX := 8

# Trilhas lidas (chave do sinal -> aviso de rotina e
# palavras que ja cobrem o tema num motivo K38).
const _TRILHAS := {
    "faixa_estresse": {
        "nome": "estresse",
        "aviso": "o cansaço dela vem acumulando",
        "coberto_por": ["estresse"]},
    "faixa_financeira": {
        "nome": "conta",
        "aviso": "a conta da casa segue esperando",
        "coberto_por": ["conta", "saldo"]},
    "faixa_trabalho": {
        "nome": "trabalho",
        "aviso": "o trabalho vem atrasando",
        "coberto_por": ["cobran"]},
    "faixa_casa": {
        "nome": "casa",
        "aviso": "a casa vem pedindo cuidado",
        "coberto_por": ["bagunça", "organizada"]},
}

var ultima_semana_decidida := 0
var semanas_seguradas := 0
var semanas_pesadas := 0
var final3_disparados := 0
var historico: Array = []  # {semana, decisao, trilhas}
var _ultimo_resultado: Dictionary = {}


func ligado(dev_forcar := false) -> bool:
    return CAMPANHA_APROVADO or dev_forcar


func limpar_campanha() -> void:
    ultima_semana_decidida = 0
    semanas_seguradas = 0
    semanas_pesadas = 0
    final3_disparados = 0
    historico = []
    _ultimo_resultado = {}


## Decide o fechamento do domingo `dia_domingo`.
## sinais: {
##   k38_apertada: bool, k38_motivos: Array[String]
##     (resultado de domingo_conclusao.concluir()),
##   faixa_estresse/faixa_financeira/faixa_trabalho/
##     faixa_casa: int 0..3 (faixa da trilha; supervisor
##     passa 0 se o gate daquela trilha esta desligado),
##   cruzaria_irreversivel: bool (alguma trilha),
##   final_ruim_ativo: bool, tempo_ativo_s: float}
## opcoes: {dev_forcar: bool} -- A/B dev do supervisor.
## Retorna sempre Dictionary com decisao em
## segurou|pesou|pesou_critico|bloqueado|inerte|
## fora_de_domingo; hook_disparar=true so na primeira
## chamada de um domingo que segurou (hook T6.2).
func decidir(dia_domingo: int, sinais: Dictionary,
        opcoes: Dictionary = {}) -> Dictionary:
    var dev := bool(opcoes.get("dev_forcar", false))
    if not ligado(dev):
        return _resultado_base("inerte", dia_domingo)
    if not SemanaRotinaRef.eh_domingo(dia_domingo):
        return _resultado_base("fora_de_domingo",
            dia_domingo)
    var semana := SemanaRotinaRef.semana_numero(
        dia_domingo)
    if semana == ultima_semana_decidida \
            and not _ultimo_resultado.is_empty():
        var repetido := _ultimo_resultado.duplicate(true)
        repetido["repetida"] = true
        repetido["hook_disparar"] = false
        return repetido
    if bool(sinais.get("final_ruim_ativo", false)):
        # Nao conta semana nem guarda decisao: quem manda
        # e o final ruim ja ativo (T4/T5), nao o domingo.
        return _resultado_base("bloqueado", dia_domingo)

    var apertada := bool(sinais.get("k38_apertada", false))
    var motivos := _textos_limpos(
        sinais.get("k38_motivos", []))
    var cruzaria := bool(sinais.get(
        "cruzaria_irreversivel", false))
    var trilhas_criticas: Array = []
    var trilhas_escalada: Array = []
    for chave in _TRILHAS:
        var faixa := clampi(int(sinais.get(chave, 0)), 0, 3)
        if faixa >= FAIXA_CRITICA:
            trilhas_criticas.append(
                String(_TRILHAS[chave]["nome"]))
        elif faixa >= FAIXA_ESCALADA:
            trilhas_escalada.append(
                String(_TRILHAS[chave]["nome"]))

    # tempo_ativo ausente = assume fora da 1a hora (a
    # protecao nunca liga por esquecimento da fiacao).
    var protegida := (PRIMEIRA_SEMANA_PROTEGIDA
            and semana == 1) \
        or float(sinais.get("tempo_ativo_s",
            PRIMEIRA_HORA_S)) < PRIMEIRA_HORA_S
    var decisao := "segurou"
    if cruzaria or not trilhas_criticas.is_empty():
        decisao = "pesou_critico"
    elif not protegida and (apertada
            or trilhas_escalada.size()
                >= TRILHAS_ESCALADA_PARA_PESAR):
        decisao = "pesou"

    var avisos := _avisos_carregados(decisao, motivos,
        sinais, protegida and apertada)
    var resultado := _resultado_base(decisao, dia_domingo)
    resultado["hook_disparar"] = decisao == "segurou"
    resultado["hook"] = "final3_domingo" \
        if decisao == "segurou" else ""
    resultado["carrega_avisos"] = decisao != "segurou" \
        or not avisos.is_empty()
    resultado["avisos_carregados"] = avisos
    resultado["trilhas_criticas"] = trilhas_criticas
    resultado["trilhas_escalada"] = trilhas_escalada
    resultado["primeira_semana_protegida"] = protegida \
        and decisao == "segurou" \
        and (apertada or not trilhas_escalada.is_empty())
    resultado["texto_leitura_extra"] = _texto_extra(
        decisao, apertada, avisos, semana)

    ultima_semana_decidida = semana
    if decisao == "segurou":
        semanas_seguradas += 1
        final3_disparados += 1
    else:
        semanas_pesadas += 1
    historico.append({"semana": semana,
        "decisao": decisao,
        "trilhas": trilhas_criticas + trilhas_escalada})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    _ultimo_resultado = resultado.duplicate(true)
    return resultado


func _resultado_base(decisao: String,
        dia_domingo: int) -> Dictionary:
    var semana := SemanaRotinaRef.semana_numero(
        dia_domingo) \
        if SemanaRotinaRef.eh_domingo(dia_domingo) else 0
    return {"decisao": decisao, "dia": dia_domingo,
        "semana": semana, "proxima_semana": semana + 1
            if semana > 0 else 0,
        "hook_disparar": false, "hook": "",
        "carrega_avisos": false, "avisos_carregados": [],
        "trilhas_criticas": [], "trilhas_escalada": [],
        "primeira_semana_protegida": false,
        "texto_leitura_extra": "", "repetida": false,
        "inerte": decisao == "inerte"}


## Avisos que atravessam pra segunda: motivos K38 (ja
## legiveis) + trilha em faixa >= 2 cujo tema ainda nao
## esta num motivo (dedup -- mesmo fato, um aviso so).
## Semana que segurou sem protecao nao carrega nada;
## protegida carrega os motivos K38 mesmo celebrando.
func _avisos_carregados(decisao: String, motivos: Array,
        sinais: Dictionary,
        protegida_apertada: bool) -> Array:
    # Segurou comum: nada carrega (1 motivo leve da foto
    # nao vira aviso -- mesmo desenho do K38). Protegida
    # apertada: celebra, mas os motivos atravessam.
    if decisao == "segurou":
        return motivos.duplicate() \
            if protegida_apertada else []
    var avisos := motivos.duplicate()
    for chave in _TRILHAS:
        if clampi(int(sinais.get(chave, 0)), 0, 3) \
                < FAIXA_ESCALADA:
            continue
        var coberto := false
        for palavra in _TRILHAS[chave]["coberto_por"]:
            for motivo in motivos:
                if String(motivo).to_lower().contains(
                        String(palavra)):
                    coberto = true
        if not coberto:
            avisos.append(String(_TRILHAS[chave]["aviso"]))
    return avisos


## Linha extra pra leitura do domingo SO quando a foto
## K38 nao explica a negacao (foto leve, memoria pesada)
## -- negar a cena sem leitura seria sentenca opaca.
## Nos outros casos o texto K38 ja diz tudo: "" aqui.
func _texto_extra(decisao: String, apertada: bool,
        avisos: Array, semana: int) -> String:
    if decisao == "segurou" or apertada:
        return ""
    var detalhe := ""
    if not avisos.is_empty():
        detalhe = " — %s" % ", ".join(avisos)
    return ("A semana %d fechou, mas tem coisa acumulada "
        + "pedindo cuidado%s. Nada encerra por ser "
        + "domingo: os avisos seguem com ela pra semana "
        + "%d, pra ir resolvendo no ritmo da casa.") % [
        semana, detalhe, semana + 1]


func _textos_limpos(brutos: Variant) -> Array:
    var limpos: Array = []
    if brutos is Array:
        for item in brutos:
            if item is String and String(item) != "":
                limpos.append(String(item))
    return limpos


# ---------- save (tolerante, migra save antigo) ----------

func para_save() -> Dictionary:
    return {
        "ultima_semana_decidida": ultima_semana_decidida,
        "semanas_seguradas": semanas_seguradas,
        "semanas_pesadas": semanas_pesadas,
        "final3_disparados": final3_disparados,
        "historico": historico.duplicate(true),
        "ultimo_resultado": _ultimo_resultado.duplicate(true)}


## Save antigo sem a chave (null/{}) migra p/ estado
## inicial e retorna false; valores clampam e itens
## estranhos sao descartados, sem quebrar.
func aplicar_save(dados: Variant) -> bool:
    limpar_campanha()
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    ultima_semana_decidida = maxi(int(d.get(
        "ultima_semana_decidida", 0)), 0)
    semanas_seguradas = maxi(int(d.get(
        "semanas_seguradas", 0)), 0)
    semanas_pesadas = maxi(int(d.get(
        "semanas_pesadas", 0)), 0)
    final3_disparados = maxi(int(d.get(
        "final3_disparados", 0)), 0)
    for item in d.get("historico", []):
        if item is Dictionary:
            historico.append({
                "semana": maxi(int(item.get("semana", 0)), 0),
                "decisao": String(item.get("decisao", "")),
                "trilhas": _textos_limpos(
                    item.get("trilhas", []))})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    var ultimo: Variant = d.get("ultimo_resultado", {})
    if ultimo is Dictionary \
            and int(ultimo.get("semana", 0)) \
                == ultima_semana_decidida \
            and ultima_semana_decidida > 0:
        _ultimo_resultado = ultimo.duplicate(true)
        _ultimo_resultado["hook_disparar"] = false
    return true


## Aliases no molde de semana_rotina.gd/favor_vizinha.gd.
func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)
