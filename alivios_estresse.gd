class_name AliviosEstresse
extends RefCounted
## Lista 4 T3.9 (Agente B, 2026-12-29): alivios de
## estresse em escada diegetica -- chocolate (imediato,
## pequeno e finito), beber agua (pausa curta), escrever
## (pausa de verdade) e fazer receita com calma (cuidado
## que demora). Modulo PURO (sem cena/HUD/draw call): ele
## decide e contabiliza; quem encena (prompt, canal de
## tempo, animacao, aplicar o delta em mae["estresse"]) e
## o supervisor na fiacao, depois do A/B aprovado.
##
## Amarra nos sistemas REAIS, sem sistema paralelo:
## - estresse da mae 0..100 (logica_dia): >90 sustentado
##   desaba; sofa alivia 6/h, banho tem teto 6/dia,
##   devolucao do filho e cafe ja usam o diminishing
##   [1, 0.5, 0.25, 0] por dia -- a escada reusa o mesmo.
## - sede da mae e satisfacao (55 ao acordar, cai 10/h,
##   <25 empurra estresse +2/h); beber agua hoje paga
##   sede +45 (teto 100) e banheiro +8, so com copo limpo
##   e vazio na mao (cozinha_rotina.motivo_agua_copo()).
##   Aqui a agua so soma o alivio por cima disso.
## - receitas sao as do K45 (cozinha_rotina.RECEITAS):
##   panelada_domingo, omelete (preferida DELE, fato do
##   codigo), refogado, mexido_proteina. Mistura da casa
##   (sem receita) come igual, mas nao vira remedio.
## - escalada T3.1 ja espera os sinais: alivio_imediato
##   compra/congela o dia SEM derrubar faixa, descanso_ok
##   so conta dentro da recuperacao nomeada completa
##   (dormir cedo + refeicao + estresse baixo). Este
##   modulo devolve os sinais do dia; quem decide faixa
##   continua sendo escalada_estresse.gd, nunca daqui.
##
## Regra de justica T0.3: alivio compra tempo, nao apaga
## a escalada. Por construcao: nenhum alivio zera o
## estresse (piso PISO_ESTRESSE), nenhum derruba faixa,
## nenhum cancela divida/sujeira/destruicao/prazo (o
## modulo nem conhece esses sistemas e nao devolve efeito
## sobre eles), repetir no dia rende metade -> um quarto
## -> zero, e ha teto total de alivio por dia anti-farm.
## Leitura no corpo/casa: os textos nao trazem numero nem
## "+X alivio"; quem le e respiracao/rosto/vinheta que ja
## leem o estresse vivo (lente T1.4, coracao >70).
##
## GATE: campanha LIGADA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes desligada,
## padrao T2.5/T3.1/T3.5/T3.7) ate o Lukas aprovar o A/B
## de ritmo. Sem gate nem dev (definir_dev(true), fora do
## save), registrar()/repor_chocolate() sao inertes: nao
## consomem estoque, nao contam, alivio 0, campanha
## identica. avaliar() e leitura pura em qualquer gate.
##
## Valores/custos = PROPOSTA AJUSTAVEL (nao canon; a
## Lista 4 deixa exatos em aberto). Custo em minutos de
## jogo (dia de 45 min reais, 05:30-22:30): alivio maior
## custa mais tempo de rotina, como pede a escada.
## Decisoes ABERTAS do Lukas, nao decididas aqui:
## - onde ela escreve: LOCAL_ESCREVER fica "" (placeholder
##   neutro; a fiacao passa o local no contexto quando ele
##   decidir caderno/PC/mesa). O texto escrito NUNCA vira
##   diario de pistas/plot: o modulo nao guarda conteudo.
## - preco/estoque inicial do chocolate: proposta em
##   especificacao_mercado() (catalogo de pedidos_filhas
##   hoje nao tem chocolate); estoque nasce 0 (migracao
##   neutra) e so repoe pelo mercado via repor_chocolate.
## - qual receita e a preferida DELA: RECEITA_DELA = ""
##   ate ele dizer; a dele (omelete) ja e fato do K45.
##
## Divergencia honesta p/ fiacao: a Lista 4 pede custo de
## louca na agua, mas hoje beber agua mantem o copo limpo
## na mao (Ajuste 5). O efeito "louca_depois" devolve a
## intencao da Lista; ligar (copo sujo/pia apos beber) e
## decisao do supervisor/Lukas na fiacao, nao daqui.
##
## Fiacao do supervisor (depois do A/B aprovado):
##   const Alivios := preload("res://alivios_estresse.gd")
##   alivios = Alivios.new()  # junto das escaladas
##   # _comecar_dia: alivios.virar_dia(dia)
##   # prompt/canal existente chama avaliar(tipo, ctx) p/
##   # mostrar/recusar ensinando; ao concluir o canal,
##   # registrar(tipo, ctx) e aplicar o retorno:
##   #   mae["estresse"] = resultado["estresse_depois"]
##   #   custo_min_jogo entra no canal de tempo da acao
##   #   efeitos de sede/banheiro da agua espelham o
##   #   beber_agua atual (nao duplicar o pagamento)
##   # mercado: item de especificacao_mercado() no
##   #   CATALOGO; compra paga chama repor_chocolate(qtd)
##   # _registrar_escalada_estresse le sinais_dia():
##   #   "alivio_imediato" e "pausa_verdade" (candidata a
##   #   descanso_ok junto do descanso_real existente)
##   # save: chave opcional "alivios_estresse" =
##   #   para_save(); carregar com aplicar_save(valor)
## Contexto (snapshot, sem cena): {dia, hora_min,
## estresse, sede, copo_motivo (motivo_agua_copo()),
## receita_id, com_calma, local_escrever}.

const CAMPANHA_APROVADO := true

# Escada proposta (ajustavel): base de alivio e custo.
const ALIVIO_BASE := {
    "chocolate": 6.0,   # imediato, finito
    "agua": 4.0,        # pausa curta
    "escrever": 10.0,   # pausa de verdade (bloco sentado)
    "receita": 8.0,     # pelo fazer, com calma
    # Lista 7 B4.1 (proposta, decisao 3 em aberto): banho
    # dela completo e pausa de verdade (o teto de 6/dia do
    # chuveiro ligado na logica continua valendo por cima;
    # somar ou fundir os dois e decisao do Lukas)
    "banho": 12.0,      # pausa de verdade (ritual inteiro)
    "lavar_rosto": 3.0, # imediato, pequeno e rapido
}
const ALIVIO_RECEITA_PREFERIDA := 12.0
const CUSTO_MIN_JOGO := {
    "chocolate": 2.0,
    "agua": 5.0,
    "escrever": 30.0,
    "receita": 15.0,  # extra de calma sobre o cozinhar
    "banho": 35.0,    # ritual passo a passo inteiro
    "lavar_rosto": 5.0,
}
# Cooldown entre usos do mesmo alivio (min de jogo). A
# agua tem ainda o cooldown natural da sede cheia.
const COOLDOWN_MIN := {
    "chocolate": 60.0,
    "agua": 30.0,
    "escrever": 180.0,
    "receita": 240.0,
    "banho": 240.0,
    "lavar_rosto": 60.0,
}
# Mesmo diminishing da devolucao do filho/cafe: repetir
# no dia rende metade, um quarto e depois zero.
const FATORES_DIA := [1.0, 0.5, 0.25, 0.0]
const TETO_ALIVIO_DIA := 30.0   # anti-farm do conjunto
const PISO_ESTRESSE := 5.0      # alivio nunca zera
const SEDE_CHEIA := 85.0        # agua nao rende alivio
const ESTOQUE_CHOCOLATE_MAX := 6
# Espelham o beber_agua atual da logica_dia (nao mudar
# aqui sem mudar la): sede +45 com teto, banheiro +8.
const AGUA_SEDE := 45.0
const AGUA_BANHEIRO := 8.0
# K45: ids reais de cozinha_rotina.RECEITAS.
const RECEITAS_K45 := ["panelada_domingo", "omelete",
    "refogado", "mexido_proteina"]
const RECEITA_DELE := "omelete"  # fato do K45
const RECEITA_DELA := ""         # aberto: decisao dele
const LOCAL_ESCREVER := ""       # aberto: decisao dele
# Proposta de mercado (catalogo nao tem chocolate hoje).
const CHOCOLATE_PRECO_PROPOSTO := 4.99
const CHOCOLATE_ESTOQUE_INICIAL_PROPOSTO := 2

var _dev := false
var estoque_chocolate := 0
var dia_atual := 0
var _contagens_dia := {}    # tipo -> usos efetivos hoje
var _ultimo_uso_min := {}   # tipo -> hora_min do uso
var _alivio_total_dia := 0.0
var _sinais_dia := {"alivio_imediato": false,
    "pausa_verdade": false}


func ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


## A/B dev fora do save (padrao T3.5/T3.7).
func definir_dev(valor: bool) -> void:
    _dev = valor


func limpar_campanha() -> void:
    estoque_chocolate = 0
    dia_atual = 0
    _contagens_dia = {}
    _ultimo_uso_min = {}
    _alivio_total_dia = 0.0
    _sinais_dia = {"alivio_imediato": false,
        "pausa_verdade": false}


## Virada de dia: contagens/teto/sinais zeram, estoque e
## cooldowns (hora do relogio) ficam. Idempotente no
## mesmo dia; dia menor que o atual nao volta o relogio.
func virar_dia(dia: int) -> void:
    if dia <= dia_atual and dia_atual != 0:
        return
    dia_atual = maxi(dia, 0)
    _contagens_dia = {}
    _alivio_total_dia = 0.0
    _sinais_dia = {"alivio_imediato": false,
        "pausa_verdade": false}


## Repoem pelo mercado (compra paga na fiacao). Teto de
## estoque p/ nao virar farm guardado. Gate desligado =
## inerte (nada entra sem aprovacao/A/B).
func repor_chocolate(quantidade: int,
        origem := "mercado") -> Dictionary:
    if not ligado():
        return {"ok": false, "inerte": true,
            "estoque": estoque_chocolate, "entrou": 0}
    var antes := estoque_chocolate
    estoque_chocolate = clampi(
        estoque_chocolate + maxi(quantidade, 0), 0,
        ESTOQUE_CHOCOLATE_MAX)
    return {"ok": estoque_chocolate > antes,
        "inerte": false, "origem": origem,
        "entrou": estoque_chocolate - antes,
        "estoque": estoque_chocolate}


## Leitura pura: pode? quanto renderia? por que nao?
## Recusa sempre ensina a saida, sem punir. Nao muta.
func avaliar(tipo: String,
        contexto: Dictionary = {}) -> Dictionary:
    var base := {"tipo": tipo, "pode": false,
        "motivo": "", "alivio_previsto": 0.0,
        "custo_min_jogo": float(
            CUSTO_MIN_JOGO.get(tipo, 0.0)),
        "fator_dia": 0.0}
    if tipo not in ALIVIO_BASE:
        base["motivo"] = "Alívio desconhecido"
        return base
    var estresse := clampf(float(
        contexto.get("estresse", 0.0)), 0.0, 100.0)
    var fator: float = FATORES_DIA[mini(
        int(_contagens_dia.get(tipo, 0)), 3)]
    base["fator_dia"] = fator
    # Recusas especificas primeiro (ensinam onde/como).
    match tipo:
        "chocolate":
            if estoque_chocolate <= 0:
                base["motivo"] = "Sem chocolate em casa" \
                    + " — dá pra repor no mercado"
                return base
        "agua":
            var copo := String(
                contexto.get("copo_motivo", ""))
            if copo != "":
                base["motivo"] = copo
                return base
            if float(contexto.get("sede", 0.0)) \
                    >= SEDE_CHEIA:
                base["motivo"] = "Ela já bebeu água —" \
                    + " sede cheia não rende pausa nova"
                return base
        "receita":
            var receita := String(
                contexto.get("receita_id", ""))
            if receita not in RECEITAS_K45:
                base["motivo"] = "Mistura da casa mata" \
                    + " a fome igual — o respiro vem de" \
                    + " fazer uma receita com calma"
                return base
            if not bool(contexto.get("com_calma",
                    false)):
                base["motivo"] = "Na correria não rende" \
                    + " respiro — receita com calma," \
                    + " sem pressa no fogão"
                return base
    if estresse <= PISO_ESTRESSE:
        base["motivo"] = "Ela está calma agora — guarda" \
            + " o respiro pra quando o dia pesar"
        return base
    var espera := _espera_cooldown(tipo, contexto)
    if espera > 0.0:
        base["motivo"] = _motivo_cooldown(tipo)
        base["espera_min_jogo"] = espera
        return base
    if fator <= 0.0:
        base["motivo"] = "Já rendeu o que tinha pra" \
            + " render hoje — amanhã rende de novo"
        return base
    var bruto := _base_de(tipo, contexto) * fator
    var alivio := minf(bruto, minf(
        estresse - PISO_ESTRESSE,
        TETO_ALIVIO_DIA - _alivio_total_dia))
    if alivio <= 0.0:
        base["motivo"] = "O dia já teve respiro" \
            + " bastante — o resto é dormir, comer e" \
            + " pôr a casa em ordem"
        return base
    base["pode"] = true
    base["alivio_previsto"] = alivio
    return base


## Registra o uso concluido (fim do canal na fiacao) e
## devolve o que aplicar. Gate desligado = inerte total.
## Recusa nao consome estoque nem contagem.
func registrar(tipo: String,
        contexto: Dictionary = {}) -> Dictionary:
    var estresse := clampf(float(
        contexto.get("estresse", 0.0)), 0.0, 100.0)
    var resultado := {"ok": false, "inerte": false,
        "tipo": tipo, "alivio": 0.0,
        "estresse_antes": estresse,
        "estresse_depois": estresse,
        "custo_min_jogo": 0.0, "texto": "",
        "motivo": "", "efeitos": {},
        "estoque_chocolate": estoque_chocolate,
        "alivio_total_dia": _alivio_total_dia,
        "sinais_dia": _sinais_dia.duplicate()}
    if not ligado():
        resultado["inerte"] = true
        resultado["motivo"] = "gate_desligado"
        return resultado
    var dia := int(contexto.get("dia", dia_atual))
    if dia > dia_atual:
        virar_dia(dia)
    var avaliacao := avaliar(tipo, contexto)
    if not bool(avaliacao["pode"]):
        resultado["motivo"] = String(avaliacao["motivo"])
        return resultado
    var alivio := float(avaliacao["alivio_previsto"])
    if tipo == "chocolate":
        # finito de verdade: registrar consome 1 do
        # estoque (sem isto o chocolate era infinito)
        estoque_chocolate = maxi(estoque_chocolate - 1, 0)
    _contagens_dia[tipo] = int(
        _contagens_dia.get(tipo, 0)) + 1
    # Relogio absoluto (dia*1440+hora): cooldown nao
    # atravessa a meia-noite cobrando o dia seguinte.
    _ultimo_uso_min[tipo] = float(dia) * 1440.0 \
        + float(contexto.get("hora_min", 0.0))
    _alivio_total_dia += alivio
    if tipo in ["chocolate", "agua", "lavar_rosto"]:
        _sinais_dia["alivio_imediato"] = true
    else:
        _sinais_dia["pausa_verdade"] = true
    resultado["ok"] = true
    resultado["alivio"] = alivio
    resultado["estresse_depois"] = maxf(
        PISO_ESTRESSE, estresse - alivio)
    resultado["custo_min_jogo"] = float(
        avaliacao["custo_min_jogo"])
    resultado["texto"] = _texto(tipo, contexto)
    resultado["efeitos"] = _efeitos(tipo, contexto)
    resultado["estoque_chocolate"] = estoque_chocolate
    resultado["alivio_total_dia"] = _alivio_total_dia
    resultado["sinais_dia"] = _sinais_dia.duplicate()
    return resultado


## Sinais do dia p/ escalada T3.1 (compra o dia / pausa
## de verdade). Nunca derrubam faixa sozinhos: quem
## decide e escalada_estresse.registrar_dia().
func sinais_dia() -> Dictionary:
    return _sinais_dia.duplicate()


func estado() -> Dictionary:
    return {"ligado": ligado(),
        "campanha_aprovado": CAMPANHA_APROVADO,
        "dia_atual": dia_atual,
        "estoque_chocolate": estoque_chocolate,
        "contagens_dia": _contagens_dia.duplicate(),
        "alivio_total_dia": _alivio_total_dia,
        "teto_alivio_dia": TETO_ALIVIO_DIA,
        "sinais_dia": _sinais_dia.duplicate()}


## Tabela da escada p/ A/B (valores propostos).
static func tabela() -> Dictionary:
    return {"alivio_base": ALIVIO_BASE.duplicate(),
        "alivio_receita_preferida":
            ALIVIO_RECEITA_PREFERIDA,
        "custo_min_jogo": CUSTO_MIN_JOGO.duplicate(),
        "cooldown_min": COOLDOWN_MIN.duplicate(),
        "fatores_dia": FATORES_DIA.duplicate(),
        "teto_alivio_dia": TETO_ALIVIO_DIA,
        "piso_estresse": PISO_ESTRESSE,
        "sede_cheia": SEDE_CHEIA,
        "estoque_chocolate_max":
            ESTOQUE_CHOCOLATE_MAX}


## Item proposto p/ o CATALOGO do mercado (formato de
## pedidos_filhas: id, nome, preco, destino, estoque_id;
## posicao/atlas sao da fiacao). Preco = proposta.
static func especificacao_mercado() -> Dictionary:
    return {"id": "chocolate", "nome": "Chocolate",
        "preco_proposto": CHOCOLATE_PRECO_PROPOSTO,
        "destino_proposto": "despensa",
        "estoque_inicial_proposto":
            CHOCOLATE_ESTOQUE_INICIAL_PROPOSTO,
        "estoque_max": ESTOQUE_CHOCOLATE_MAX,
        "observacao": "preco/estoque inicial em aberto" \
            + " (decisao do Lukas); sem o item no" \
            + " catalogo, estoque so nasce do save"}


func _base_de(tipo: String,
        contexto: Dictionary) -> float:
    if tipo == "receita":
        var receita := String(
            contexto.get("receita_id", ""))
        if receita == RECEITA_DELE or (RECEITA_DELA != ""
                and receita == RECEITA_DELA):
            return ALIVIO_RECEITA_PREFERIDA
    return float(ALIVIO_BASE.get(tipo, 0.0))


func _espera_cooldown(tipo: String,
        contexto: Dictionary) -> float:
    if not _ultimo_uso_min.has(tipo):
        return 0.0
    var dia := int(contexto.get("dia", dia_atual))
    var agora := float(dia) * 1440.0 + float(
        contexto.get("hora_min", 0.0))
    var ultimo := float(_ultimo_uso_min[tipo])
    return maxf(0.0, ultimo
        + float(COOLDOWN_MIN.get(tipo, 0.0)) - agora)


func _motivo_cooldown(tipo: String) -> String:
    match tipo:
        "chocolate":
            return "Chocolate de novo tão cedo não" \
                + " rende — guarda pra daqui a pouco"
        "agua":
            return "Acabou de beber água — a pausa" \
                + " rende de novo daqui a pouco"
        "escrever":
            return "Ela acabou de escrever — outra" \
                + " pausa dessas só mais tarde"
        "receita":
            return "A cozinha acabou de render respiro" \
                + " — a próxima receita com calma é" \
                + " mais tarde"
        "banho":
            return "Banho de novo tão cedo não rende" \
                + " — o corpo já teve a pausa dele"
        "lavar_rosto":
            return "Rosto já lavado — sem ganho de novo" \
                + " tão cedo"
    return ""


## Leitura no corpo, sem numero na tela. Escrever nao
## mostra nem guarda o que foi escrito (sem diario).
func _texto(tipo: String,
        contexto: Dictionary) -> String:
    match tipo:
        "chocolate":
            return "Um chocolate — ombros baixaram um" \
                + " pouco"
        "agua":
            return "Água gelada, respiração mais lenta"
        "escrever":
            var local := String(contexto.get(
                "local_escrever", LOCAL_ESCREVER))
            if local != "":
                return "Ela sentou e escreveu um" \
                    + " pouco — respiração mais lenta"
            return "Ela parou e escreveu um pouco —" \
                + " respiração mais lenta"
        "receita":
            if _base_de(tipo, contexto) \
                    >= ALIVIO_RECEITA_PREFERIDA:
                return "Cozinhar o preferido com calma" \
                    + " — a cozinha cheira a casa"
            return "Receita feita sem pressa — mãos" \
                + " ocupadas, cabeça mais leve"
        "banho":
            return "Banho tomado com calma — ombros" \
                + " baixaram, cabeça mais leve"
        "lavar_rosto":
            return "Rosto lavado — acorda um pouco"
    return ""


## Efeitos alem do estresse p/ fiacao aplicar nos
## sistemas que ja existem (nada de divida/sujeira/
## prazo: alivio nao cancela nada disso).
func _efeitos(tipo: String,
        contexto: Dictionary) -> Dictionary:
    match tipo:
        "chocolate":
            estoque_chocolate = maxi(
                estoque_chocolate - 1, 0)
            # Nao substitui refeicao: fome/sede intactas.
            return {"estoque_chocolate_delta": -1,
                "fome_delta": 0.0, "sede_delta": 0.0}
        "agua":
            var sede := clampf(float(
                contexto.get("sede", 0.0)), 0.0, 100.0)
            return {"sede_delta": minf(AGUA_SEDE,
                    100.0 - sede),
                "banheiro_delta": AGUA_BANHEIRO,
                # Intencao da Lista 4; hoje o copo fica
                # limpo (Ajuste 5) -- ligar e da fiacao.
                "louca_depois": true}
        "escrever":
            return {"pausa_verdade": true,
                "local_escrever": String(contexto.get(
                    "local_escrever", LOCAL_ESCREVER)),
                "conteudo_guardado": false}
        "receita":
            return {"pausa_verdade": true,
                "receita_id": String(contexto.get(
                    "receita_id", "")),
                "preferida": _base_de(tipo, contexto)
                    >= ALIVIO_RECEITA_PREFERIDA}
        "banho":
            return {"pausa_verdade": true,
                "completo": bool(contexto.get(
                    "completo", false))}
        "lavar_rosto":
            return {"pausa_verdade": false}
    return {}


# ---------- save (chave opcional, migra neutro) ----------

func para_save() -> Dictionary:
    return {"estoque_chocolate": estoque_chocolate,
        "dia_atual": dia_atual,
        "contagens_dia": _contagens_dia.duplicate(),
        "ultimo_uso_min": _ultimo_uso_min.duplicate(),
        "alivio_total_dia": _alivio_total_dia,
        "sinais_dia": _sinais_dia.duplicate()}


## Save antigo sem a chave (null/{}/lixo) migra neutro:
## estoque 0, sem contagem, retorna false. Valores sao
## clampados; tipo desconhecido e ignorado.
func aplicar_save(dados: Variant) -> bool:
    limpar_campanha()
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    estoque_chocolate = clampi(int(d.get(
        "estoque_chocolate", 0)), 0,
        ESTOQUE_CHOCOLATE_MAX)
    dia_atual = maxi(int(d.get("dia_atual", 0)), 0)
    if d.get("contagens_dia") is Dictionary:
        for tipo in d["contagens_dia"]:
            if tipo in ALIVIO_BASE:
                _contagens_dia[tipo] = clampi(int(
                    d["contagens_dia"][tipo]), 0, 99)
    if d.get("ultimo_uso_min") is Dictionary:
        for tipo in d["ultimo_uso_min"]:
            if tipo in ALIVIO_BASE:
                _ultimo_uso_min[tipo] = clampf(float(
                    d["ultimo_uso_min"][tipo]),
                    0.0, 1440.0 * 365.0)
    _alivio_total_dia = clampf(float(d.get(
        "alivio_total_dia", 0.0)), 0.0, TETO_ALIVIO_DIA)
    if d.get("sinais_dia") is Dictionary:
        for chave in _sinais_dia:
            _sinais_dia[chave] = bool(
                d["sinais_dia"].get(chave, false))
    return true


func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)


func to_dict() -> Dictionary:
    return para_save()


func from_dict(dados: Variant) -> bool:
    return aplicar_save(dados)
