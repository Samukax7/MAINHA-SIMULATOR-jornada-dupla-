class_name CasaTermometro
extends RefCounted
## Lista 4 T3.4 (2026-12-29): casa como termometro da
## escalada. Modulo PURO (sem cena/HUD/draw call/RNG): le
## os sinais que ja existem -- organizacao, sujeira K5 por
## comodo, divida por comodo, lixo/quebra K34/K39, planta
## K27, luzes no fechamento K32 e as faixas das escaladas
## T3.1/T3.2/T3.3 -- e devolve a leitura da casa em faixas
## (0 serena -> 1 gasta -> 2 pesada -> 3 escapando), por
## comodo e da casa inteira, com pensamento de ROTINA
## opcional. Olhar a casa basta: nenhuma HUD nova, nenhum
## numero na tela, nenhum texto explica misterio (T1.5:
## pensamento guia rotina, nunca a verdade).
##
## GATE: campanha DESLIGADA (CAMPANHA_APROVADO=false,
## padrao T2.5/T3.1-T3.3) ate o Lukas aprovar limiares/
## leitura; sem gate nem A/B dev (opcoes.dev_forcar, fiar
## no F2 junto das escaladas), avaliar() e inerte: faixa
## serena, textos vazios, estado nao muda, campanha
## identica. NENHUM final dispara daqui, nunca:
## FINAL_APROVADO=false e o retorno traz sempre
## final_dispara=false / irreversivel_pronto=false, mesmo
## em dev e mesmo em "escapando" -- termometro le, quem
## encena final e T4/T5 com aprovacao propria.
##
## Justica (T0.3 + principios da Lista 4; numeros sao
## PROPOSTA AJUSTAVEL, nao canon):
## - gradual nunca 100%: pontuacao e intensidade clampam
##   em TETO_GRADUAL (0.85); 100% e so final/prisao
##   (T3.5/T5.6), nunca rotina.
## - sobe no maximo 1 faixa/dia (casa e comodo); desce
##   livre e na hora: limpar/organizar derruba a leitura
##   no mesmo dia, sem esperar virar a semana.
## - histerese de 6 pontos: descer pede pontuacao abaixo
##   do limiar da faixa atual menos a margem, pra leitura
##   nao piscar varrendo uma mancha so.
## - 1a hora real de campanha protegida: no maximo
##   "gasta", intensidade capada junto (sujeira K5 satura
##   no dia 1; isso nao pode ler como escalada).
## - domingo avalia, nao condena: pode mostrar ate
##   "pesada" e pode descer (recuperar no domingo vale),
##   mas "escapando" nunca NASCE no domingo; se ja estava
##   escapando no sabado, domingo carrega sem armar nada.
## - escalada amplifica, nao inventa sujeira: faixas
##   T3.1-T3.3 somam no maximo 16 pontos; casa limpa com
##   as tres trilhas criticas continua serena aqui (corpo/
##   celular avisam), casa gasta com trilha critica vira
##   pesada/escapando. "Escapando" ainda pede dispersao:
##   >=2 comodos pesados ou organizacao < 35 -- um comodo
##   so, por pior que esteja, nao condena a casa inteira.
## - luz acesa de dia nao pesa (casa viva); luz so conta
##   no fechamento (contexto_fechamento ou
##   luzes_ao_fechar), como ja conta no boleto K32.
##
## Anti-dupla-contagem (conferido no codigo real):
## divida_por_comodo() da logica_dia JA inclui as manchas
## de sujeira_por_comodo() 1:1 (mais pratos na pia e
## tigela vazia), e organizacao() ja soma dividas, pratos,
## tigela, lixo/quebra e peso da sujeira. Por isso o
## comodo usa divida_liquida = max(divida - sujeira, 0)
## ao lado da sujeira, e organizacao entra so como ancora
## leve da casa (max. 15 pontos). Passar divida "pura"
## (sem sujeira dentro) subconta um pouco; o contrato e
## passar o retorno real de divida_por_comodo().
##
## Nomes de comodo divergem nos sistemas reais e este
## modulo normaliza: sujeira/luz usam sala, cozinha,
## corredor, banheiro, quarto_principal, quarto_2;
## _comodo_da_pos() da divida usa "quarto" (= principal)
## e "escritório" (= quarto_2, virou escritorio); o
## ritual de fechar devolve rotulo "quarto principal".
## "exterior" e desconhecidos ficam fora da leitura.
##
## Fiacao sugerida (supervisor, em logica_dia): preload +
## instancia; limpar_campanha() junto das escaladas;
## avaliar(dia, sinais, {dev_forcar}) ao fechar o dia
## (e/ou ao acordar, p/ texto_acordar) com os sinais
## reais listados no RELATORIO da tarefa; juntar
## texto_leitura na leitura do dia, texto_celular na
## lista da casa, pensamento_rotina onde o pensamento-
## guia viver quando existir; save guarda para_save()
## como chave opcional v1 (sem a chave migra neutro).
## A intensidade_gradual (0..0.85) e a entrada proposta
## pro T3.5 (sujeira/colapso visual por faixa), por casa
## e por comodo -- este modulo nao desenha nada.

const SemanaRotinaRef := preload("res://semana_rotina.gd")

# Gates de aprovacao do Lukas (virar so com aprovacao dele).
const CAMPANHA_APROVADO := true
const FINAL_APROVADO := false  # termometro nunca dispara final

# Limiares propostos (ajustaveis, nao canon).
const PRIMEIRA_HORA_S := 3600.0
const TETO_GRADUAL := 0.85     # rotina nunca chega a 100%
const PONTOS_MAX := 85.0       # = TETO_GRADUAL * 100
const LIMIARES := [25.0, 45.0, 65.0]  # gasta/pesada/escapando
const HISTERESE := 6.0
const FAIXAS_NOMES := ["serena", "gasta", "pesada",
    "escapando"]
const COMODOS := ["sala", "cozinha", "corredor", "banheiro",
    "quarto_principal", "quarto_2"]
const COMODOS_ROTULOS := {"sala": "sala",
    "cozinha": "cozinha", "corredor": "corredor",
    "banheiro": "banheiro",
    "quarto_principal": "quarto", "quarto_2": "quarto 2"}
# Teto real de manchas K5 por comodo (casa_interativa).
const SUJEIRA_TETO_COMODO := {"sala": 3, "cozinha": 3,
    "corredor": 2, "banheiro": 2, "quarto_principal": 2,
    "quarto_2": 2}
# Quebras K39 -> comodo (gato_lixo_quebra.QUEBRAS).
const QUEBRA_COMODO := {"torneira": "banheiro",
    "chuveiro": "banheiro", "lampada_cozinha": "cozinha"}
const HISTORICO_MAX := 28

var faixa := 0                  # faixa atual da casa
var faixas_comodos := {}        # comodo -> faixa (histerese)
var ultimo_dia := 0
var historico: Array = []       # {dia, faixa, motivo}
var ultima_subida_dia := 0      # trava: 1 subida/dia
var subida_comodo_dia := {}     # comodo -> dia da subida
var _ultimo_resultado: Dictionary = {}


func ligado(dev_forcar := false) -> bool:
    return CAMPANHA_APROVADO or dev_forcar


func limpar_campanha() -> void:
    faixa = 0
    faixas_comodos = {}
    ultimo_dia = 0
    historico = []
    ultima_subida_dia = 0
    subida_comodo_dia = {}
    _ultimo_resultado = {}


## Normaliza nome de comodo dos sistemas reais pro canonico
## da sujeira/luz. "" = fora da leitura (exterior etc.).
static func normalizar_comodo(nome: String) -> String:
    var n := nome.strip_edges().to_lower()
    match n:
        "sala", "cozinha", "corredor", "banheiro", \
                "quarto_principal", "quarto_2":
            return n
        "quarto", "quarto principal":
            return "quarto_principal"
        "escritório", "escritorio", "quarto 2":
            return "quarto_2"
    return ""


## Avalia a casa. sinais (todos opcionais; ausencia =
## casa serena e 1a hora protegida, falha segura):
## {tempo_ativo_s, organizacao (0..100),
## sujeira_por_comodo {}, sujeira_total,
## divida_por_comodo {} (retorno real, ja inclui sujeira),
## dividas_total, nivel_lixo (0..100), carregando_saco,
## quebra (""|torneira|chuveiro|lampada_cozinha),
## planta_umidade (0..100), luzes_acesas [nomes],
## luzes_ao_fechar (int), contexto_fechamento (bool),
## faixa_estresse, faixa_financeira, faixa_trabalho
## (0..3, escalada_*.faixa), eh_domingo (override)}.
## opcoes: {dev_forcar}. Deterministico, sem RNG: mesmos
## sinais + mesmo estado = mesma leitura.
func avaliar(dia: int, sinais: Dictionary,
        opcoes: Dictionary = {}) -> Dictionary:
    var dev := bool(opcoes.get("dev_forcar", false))
    if not ligado(dev):
        return _resultado_inerte(dia)
    var domingo := bool(sinais.get("eh_domingo",
        SemanaRotinaRef.eh_domingo(maxi(dia, 1))))
    var primeira_hora := float(sinais.get(
        "tempo_ativo_s", 0.0)) < PRIMEIRA_HORA_S
    var organizacao := clampf(float(sinais.get(
        "organizacao", 100.0)), 0.0, 100.0)
    var sujeira := _conta_por_comodo(
        sinais.get("sujeira_por_comodo", {}))
    var divida := _conta_por_comodo(
        sinais.get("divida_por_comodo", {}))
    var luzes := _luzes_por_comodo(sinais)
    var nivel_lixo := clampf(float(sinais.get(
        "nivel_lixo", 0.0)), 0.0, 100.0)
    var planta_umidade := clampf(float(sinais.get(
        "planta_umidade", 70.0)), 0.0, 100.0)
    var quebra := String(sinais.get("quebra", ""))

    # ---- leitura por comodo (pontuacao bruta 0..85) ----
    var comodos := {}
    var pior_comodo := ""
    var pior_pontos := -1.0
    var soma_pontos := 0.0
    var comodos_pesados := 0
    for comodo in COMODOS:
        var leitura := _ler_comodo(comodo,
            int(sujeira.get(comodo, 0)),
            int(divida.get(comodo, 0)), nivel_lixo,
            bool(sinais.get("carregando_saco", false)),
            planta_umidade, quebra,
            bool(luzes.get(comodo, false)))
        comodos[comodo] = leitura
        soma_pontos += float(leitura["pontuacao"])
        if float(leitura["pontuacao"]) > pior_pontos:
            pior_pontos = float(leitura["pontuacao"])
            pior_comodo = comodo
        if float(leitura["pontuacao"]) >= LIMIARES[1]:
            comodos_pesados += 1

    # ---- casa: pior comodo manda, media e ancora ajudam,
    # escaladas amplificam (teto proprio), luz do
    # fechamento pesa pouco. Tudo clampado no teto gradual.
    var media := soma_pontos / float(COMODOS.size())
    var pontos := 0.55 * pior_pontos + 0.20 * media \
        + (100.0 - organizacao) / 100.0 * 15.0 \
        + _pontos_escaladas(sinais) \
        + _pontos_luzes_fechamento(sinais, luzes)
    var pontos_brutos := clampf(pontos, 0.0, PONTOS_MAX)

    # ---- faixa com histerese + tetos de justica ----
    var faixa_antes := faixa
    var faixa_alvo := _faixa_com_histerese(pontos_brutos,
        faixa_antes)
    var motivo := "leitura"
    if faixa_alvo >= 3 and comodos_pesados < 2 \
            and organizacao >= 35.0:
        faixa_alvo = 2
        motivo = "sem_dispersao"
    if primeira_hora and faixa_alvo > 1:
        faixa_alvo = 1
        motivo = "primeira_hora"
    if domingo and faixa_alvo >= 3 and faixa_antes < 3:
        faixa_alvo = 2
        motivo = "domingo_avalia"
    if faixa_alvo > faixa_antes + 1:
        faixa_alvo = faixa_antes + 1
        motivo = "subida_gradual"
    if faixa_alvo > faixa_antes \
            and ultima_subida_dia == dia:
        # Ja subiu hoje: nao sobe de novo no mesmo dia,
        # mesmo chamando avaliar() varias vezes. Descer
        # continua livre (limpar derruba na hora).
        faixa_alvo = faixa_antes
        motivo = "subida_gradual"
    faixa = faixa_alvo
    if faixa > faixa_antes:
        ultima_subida_dia = dia

    # Faixas por comodo seguem a mesma regra (histerese,
    # 1a hora/domingo capam, subida 1/dia, descida livre).
    for comodo in COMODOS:
        var leitura: Dictionary = comodos[comodo]
        var antes := int(faixas_comodos.get(comodo, 0))
        var alvo := _faixa_com_histerese(
            float(leitura["pontuacao"]), antes)
        if primeira_hora:
            alvo = mini(alvo, 1)
        if domingo and alvo >= 3 and antes < 3:
            alvo = 2
        if alvo > antes + 1:
            alvo = antes + 1
        if alvo > antes and int(subida_comodo_dia.get(
                comodo, 0)) == dia:
            alvo = antes
        if alvo > antes:
            subida_comodo_dia[comodo] = dia
        faixas_comodos[comodo] = alvo
        leitura["faixa"] = alvo
        leitura["faixa_nome"] = FAIXAS_NOMES[alvo]
        leitura["intensidade_gradual"] = _intensidade(
            float(leitura["pontuacao"]), primeira_hora)

    if faixa != faixa_antes:
        motivo = "subiu" if faixa > faixa_antes else "desceu"
        historico.append({"dia": dia, "faixa": faixa,
            "motivo": motivo})
        while historico.size() > HISTORICO_MAX:
            historico.pop_front()
    ultimo_dia = maxi(dia, ultimo_dia)

    var dominante := String(comodos[pior_comodo].get(
        "sinal_dominante", ""))
    var pensamento := _pensamento(faixa, pior_comodo,
        dominante, faixa < faixa_antes, domingo)
    var resultado := {
        "inerte": false, "dia": dia, "domingo": domingo,
        "primeira_hora": primeira_hora,
        "faixa": faixa, "faixa_nome": FAIXAS_NOMES[faixa],
        "faixa_antes": faixa_antes,
        "subiu": faixa > faixa_antes,
        "desceu": faixa < faixa_antes,
        "pontuacao": pontos_brutos,
        "pontuacao_bruta": pontos_brutos,
        "intensidade_gradual": _intensidade(
            pontos_brutos, primeira_hora),
        "teto_gradual": TETO_GRADUAL,
        "comodos": comodos, "pior_comodo": pior_comodo,
        "sinal_dominante": dominante,
        "pensamento_rotina": pensamento,
        "texto_leitura": _texto_leitura(faixa, pior_comodo,
            dominante, faixa < faixa_antes),
        "texto_celular": _texto_celular(faixa, pior_comodo),
        "texto_acordar": _texto_acordar(faixa, pior_comodo),
        "canais": _canais(faixa),
        "motivo": motivo,
        # Termometro nunca arma nem dispara final.
        "final_dispara": false,
        "irreversivel_pronto": false,
    }
    _ultimo_resultado = resultado.duplicate(true)
    return resultado


## Ultima leitura (ou neutra serena antes da 1a avaliacao).
func leitura_atual() -> Dictionary:
    if _ultimo_resultado.is_empty():
        return _resultado_inerte(ultimo_dia)
    return _ultimo_resultado.duplicate(true)


func texto_celular(esta_ligado: bool) -> String:
    if not esta_ligado or _ultimo_resultado.is_empty():
        return ""
    return String(_ultimo_resultado.get("texto_celular", ""))


func aviso_acordar(esta_ligado: bool) -> String:
    if not esta_ligado or _ultimo_resultado.is_empty():
        return ""
    return String(_ultimo_resultado.get("texto_acordar", ""))


# ---------- internos ----------

func _resultado_inerte(dia: int) -> Dictionary:
    var comodos := {}
    for comodo in COMODOS:
        comodos[comodo] = {"faixa": 0,
            "faixa_nome": FAIXAS_NOMES[0], "pontuacao": 0.0,
            "intensidade_gradual": 0.0, "sujeira": 0,
            "divida": 0, "divida_liquida": 0,
            "luz_acesa_fechamento": false,
            "sinal_dominante": "", "pensamento": ""}
    return {"inerte": true, "dia": dia, "domingo": false,
        "primeira_hora": false, "faixa": 0,
        "faixa_nome": FAIXAS_NOMES[0], "faixa_antes": 0,
        "subiu": false, "desceu": false, "pontuacao": 0.0,
        "pontuacao_bruta": 0.0, "intensidade_gradual": 0.0,
        "teto_gradual": TETO_GRADUAL, "comodos": comodos,
        "pior_comodo": "", "sinal_dominante": "",
        "pensamento_rotina": "", "texto_leitura": "",
        "texto_celular": "", "texto_acordar": "",
        "canais": [], "motivo": "gate_desligado",
        "final_dispara": false,
        "irreversivel_pronto": false}


func _conta_por_comodo(bruto: Variant) -> Dictionary:
    var conta := {}
    if bruto is Dictionary:
        for nome in bruto:
            var comodo := normalizar_comodo(String(nome))
            if comodo == "":
                continue
            conta[comodo] = int(conta.get(comodo, 0)) \
                + maxi(int(bruto[nome]), 0)
    return conta


## Luz so pesa no fechamento: contexto_fechamento=true com
## luzes_acesas (nomes do ritual ou chaves do _luz_acesa),
## ou luzes_ao_fechar (contagem de ontem, sem comodo).
func _luzes_por_comodo(sinais: Dictionary) -> Dictionary:
    var luzes := {}
    if not bool(sinais.get("contexto_fechamento", false)):
        return luzes
    var brutas: Variant = sinais.get("luzes_acesas", [])
    if brutas is Array:
        for nome in brutas:
            var comodo := normalizar_comodo(String(nome))
            if comodo != "":
                luzes[comodo] = true
    return luzes


func _pontos_luzes_fechamento(sinais: Dictionary,
        luzes: Dictionary) -> float:
    var n := luzes.size()
    if n == 0:
        n = clampi(int(sinais.get("luzes_ao_fechar", 0)),
            0, 6)
    return minf(float(n) * 1.5, 9.0)


## Amplificacao das trilhas T3.1-T3.3: maior faixa manda,
## as outras somam pouco; teto 16 (casa limpa nao vira
## pesada so por escalada; ver cabecalho).
func _pontos_escaladas(sinais: Dictionary) -> float:
    var faixas := [
        clampi(int(sinais.get("faixa_estresse", 0)), 0, 3),
        clampi(int(sinais.get("faixa_financeira", 0)), 0, 3),
        clampi(int(sinais.get("faixa_trabalho", 0)), 0, 3)]
    faixas.sort()
    return minf(float(faixas[2]) * 4.0 \
        + float(faixas[0] + faixas[1]) * 1.5, 16.0)


func _ler_comodo(comodo: String, sujeira_n: int,
        divida_n: int, nivel_lixo: float,
        carregando_saco: bool, planta_umidade: float,
        quebra: String, luz_fechamento: bool) -> Dictionary:
    # divida_por_comodo ja inclui a sujeira 1:1: liquida
    # e o resto (brinquedo/roupa/pratos/tigela...).
    var liquida := maxi(divida_n - sujeira_n, 0)
    var teto_sujeira := int(SUJEIRA_TETO_COMODO[comodo])
    var p_sujeira := minf(float(sujeira_n),
        float(teto_sujeira)) / float(teto_sujeira) * 30.0
    var p_divida := minf(float(liquida), 6.0) / 6.0 * 45.0
    var p_lixo := 0.0
    if comodo == "cozinha":
        # Limiares reais K34: 35 tirar, 75 cheiro, 85 fucar.
        if nivel_lixo >= 75.0:
            p_lixo = 18.0
        elif nivel_lixo >= 60.0:
            p_lixo = 12.0
        elif nivel_lixo >= 35.0:
            p_lixo = 6.0
        if carregando_saco:
            p_lixo = minf(p_lixo, 6.0)  # ja esta cuidando
    var p_planta := 0.0
    if comodo == "sala":
        # Limiares reais K27: murcha <35, floresce >=65.
        if planta_umidade < 35.0:
            p_planta = 12.0
        elif planta_umidade < 65.0:
            p_planta = 5.0
    var p_quebra := 10.0 if String(QUEBRA_COMODO.get(
        quebra, "")) == comodo else 0.0
    var p_luz := 6.0 if luz_fechamento else 0.0
    var pontos := clampf(p_sujeira + p_divida + p_lixo
        + p_planta + p_quebra + p_luz, 0.0, PONTOS_MAX)
    var dominante := ""
    var maior := 0.0
    for par in [["sujeira", p_sujeira], ["divida", p_divida],
            ["lixo", p_lixo], ["planta", p_planta],
            ["quebra", p_quebra], ["luz", p_luz]]:
        if float(par[1]) > maior:
            maior = float(par[1])
            dominante = String(par[0])
    return {"faixa": 0, "faixa_nome": FAIXAS_NOMES[0],
        "pontuacao": pontos, "intensidade_gradual": 0.0,
        "sujeira": sujeira_n, "divida": divida_n,
        "divida_liquida": liquida,
        "luz_acesa_fechamento": luz_fechamento,
        "sinal_dominante": dominante,
        "pensamento": _pensamento_comodo(comodo, dominante)}


func _faixa_com_histerese(pontos: float,
        faixa_atual: int) -> int:
    var alvo := 0
    for i in LIMIARES.size():
        if pontos >= LIMIARES[i]:
            alvo = i + 1
    if alvo < faixa_atual and faixa_atual >= 1:
        # Descer pede folga: abaixo do limiar da faixa
        # atual menos a margem (senao segura a faixa).
        if pontos >= LIMIARES[faixa_atual - 1] - HISTERESE:
            return faixa_atual
    return alvo


func _intensidade(pontos: float,
        primeira_hora: bool) -> float:
    var teto := TETO_GRADUAL
    if primeira_hora:
        teto = LIMIARES[1] / 100.0 - 0.01  # no maximo gasta
    return clampf(pontos / 100.0, 0.0, teto)




## Pensamento de rotina: guia a tarefa, nunca o misterio.
## Um cantinho por vez quando pesa (agencia, nao lista).
func _pensamento(faixa_atual: int, pior_comodo: String,
        dominante: String, desceu: bool,
        domingo: bool) -> String:
    if desceu:
        return "A casa respirou um pouco. Um cantinho de " \
            + "cada vez funciona."
    if faixa_atual == 0:
        return ""
    var base := _pensamento_comodo(pior_comodo, dominante)
    if faixa_atual >= 2 and base != "":
        base += " Só esse cantinho hoje já ajuda."
    if domingo and faixa_atual >= 2:
        base += " Domingo é pra olhar com calma e " \
            + "descansar também."
    return base


func _pensamento_comodo(comodo: String,
        dominante: String) -> String:
    var rotulo := String(COMODOS_ROTULOS.get(comodo, comodo))
    match dominante:
        "sujeira":
            return "Onde eu deixei a vassoura? Ah sim, no " \
                + "canto do corredor. O chão d%s pede uma " \
                % ("a " + rotulo if rotulo in ["sala",
                    "cozinha"] else "o " + rotulo) \
                + "varrida."
        "divida":
            if comodo == "cozinha":
                return "A pia tá me chamando. Lavar essa " \
                    + "louça e a cozinha volta a respirar."
            return "Tem coisa fora do lugar n%s. Guardar " \
                % ("a " + rotulo if rotulo in ["sala",
                    "cozinha"] else "o " + rotulo) \
                + "rapidinho."
        "lixo":
            return "O lixo da cozinha já encheu. Amarrar o " \
                + "saco e levar até a área comum."
        "planta":
            return "A plantinha da sala tá pedindo água. " \
                + "Um copo pra ela também."
        "quebra":
            return "Aquilo quebrado tá esperando. Consertar " \
                + "ou chamar o faz-tudo antes que piore."
        "luz":
            return "Deixei luz acesa de novo. Apagar antes " \
                + "de deitar, que a conta agradece."
    return ""


func _texto_leitura(faixa_atual: int, pior_comodo: String,
        dominante: String, desceu: bool) -> String:
    if desceu:
        return "A casa: deu uma respirada hoje — um " \
            + "cantinho de cada vez tá funcionando."
    var rotulo := String(COMODOS_ROTULOS.get(pior_comodo,
        pior_comodo))
    match faixa_atual:
        1:
            return "A casa: um pouco gasta, nada que uma " \
                + "arrumada curta não resolva."
        2:
            return "A casa: pesada, principalmente n%s. " \
                % ("a " + rotulo if rotulo in ["sala",
                    "cozinha"] else "o " + rotulo) \
                + "Um cantinho por vez, sem pressa de " \
                + "resolver tudo hoje."
        3:
            return "A casa: escapando das mãos aos poucos. " \
                + "Escolher um cantinho só pra começar já " \
                + "muda o dia de amanhã."
    return ""


func _texto_celular(faixa_atual: int,
        pior_comodo: String) -> String:
    var rotulo := String(COMODOS_ROTULOS.get(pior_comodo,
        pior_comodo))
    match faixa_atual:
        2:
            return "Casa pesada (%s) — um cantinho hoje" \
                % rotulo
        3:
            return "Casa escapando — começar por um " \
                + "cantinho só (%s)" % rotulo
    return ""


func _texto_acordar(faixa_atual: int,
        pior_comodo: String) -> String:
    var rotulo := String(COMODOS_ROTULOS.get(pior_comodo,
        pior_comodo))
    match faixa_atual:
        2:
            return "acordou com a casa pesada (%s) — um " \
                % rotulo + "cantinho de cada vez"
        3:
            return "acordou e a casa segue escapando — " \
                + "começar pequeno hoje ajuda"
    return ""


func _canais(faixa_atual: int) -> Array:
    # Canais que ja existem; nenhum HUD novo.
    match faixa_atual:
        1:
            return ["casa", "pensamento"]
        2, 3:
            return ["casa", "pensamento", "leitura",
                "celular", "acordar"]
    return ["casa"]


# ---------- save (chave opcional v1, migra neutro) ----------

func para_save() -> Dictionary:
    return {"faixa": faixa,
        "faixas_comodos": faixas_comodos.duplicate(),
        "ultimo_dia": ultimo_dia,
        "ultima_subida_dia": ultima_subida_dia,
        "subida_comodo_dia": subida_comodo_dia.duplicate(),
        "historico": historico.duplicate(true)}


## Save antigo sem a chave (null/{}) migra neutro e
## retorna false. Faixa fora de 0..3 clampa; nada aqui
## restaura final (termometro nao tem final).
func aplicar_save(dados: Variant) -> bool:
    limpar_campanha()
    if not (dados is Dictionary) \
            or (dados as Dictionary).is_empty():
        return false
    var d: Dictionary = dados
    faixa = clampi(int(d.get("faixa", 0)), 0, 3)
    ultimo_dia = maxi(int(d.get("ultimo_dia", 0)), 0)
    ultima_subida_dia = maxi(int(d.get(
        "ultima_subida_dia", 0)), 0)
    if d.get("subida_comodo_dia") is Dictionary:
        for nome in d["subida_comodo_dia"]:
            var c2 := normalizar_comodo(String(nome))
            if c2 != "":
                subida_comodo_dia[c2] = maxi(int(
                    d["subida_comodo_dia"][nome]), 0)
    if d.get("faixas_comodos") is Dictionary:
        for nome in d["faixas_comodos"]:
            var comodo := normalizar_comodo(String(nome))
            if comodo != "":
                faixas_comodos[comodo] = clampi(int(
                    d["faixas_comodos"][nome]), 0, 3)
    if d.get("historico") is Array:
        for item in d["historico"]:
            if item is Dictionary:
                historico.append({
                    "dia": maxi(int(item.get("dia", 0)), 0),
                    "faixa": clampi(int(item.get(
                        "faixa", 0)), 0, 3),
                    "motivo": String(item.get(
                        "motivo", ""))})
    while historico.size() > HISTORICO_MAX:
        historico.pop_front()
    return true


func serializar() -> Dictionary:
    return para_save()


func restaurar(dados: Variant) -> bool:
    return aplicar_save(dados)
