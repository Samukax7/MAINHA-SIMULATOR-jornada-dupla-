extends RefCounted
## Lista 4 T6.7 -- segunda volta com outros olhos.
## Modulo PURO e isolado: nao encena nada, nao cria Node,
## nao tem HUD/texto/frase, nao salva, nao le arquivo.
## Ele so PLANEJA variacao deterministica para uma nova
## tentativa DEPOIS de final ruim visto (memoria_finais
## T6.6): ordem/janela de sinais-ancora ja existentes e
## prioridade/janela de desconfortos JA aprovados no
## motor T1.2. Sem memoria / sem final ruim / gate
## desligado = plano BASE, identico ao jogo de hoje
## (desenhos 0..7 nas semanas T2.4, desconfortos na
## ordem do catalogo, deslocamento zero).
##
## GATE CAMPANHA_APROVADO=false: em campanha planejar()
## devolve sempre o plano base, mesmo com memoria de
## final ruim. "dev_forcar" no ctx e so check/A/B dev,
## fora do save. Ligar exige decisao do Lukas +
## MEMORIA_APROVADA (T6.6) ligada pelo supervisor.
##
## DETERMINISTICO, SEM SORTEIO PURO: nada de RNG. A
## semente e hash FNV-1a de (finais ruins vistos +
## sinais vistos ordenados + numero da tentativa que o
## chamador passa). Mesma memoria + mesma tentativa =
## mesmo plano, byte a byte; tentativa seguinte (2a ->
## 3a volta) muda a semente e a variacao. O numero da
## tentativa NAO mora na memoria (T6.6: sem contagem/
## trofeu); mora no save da tentativa (integracao no
## RELATORIO da T6.7). Sem numero (<=1) com final ruim,
## assume 2: segunda volta minima, nunca primeira.
##
## O QUE VARIA (e o que NUNCA varia):
## - Desenhos T2.4: ordem so troca DENTRO do par da
##   mesma semana ((2,3) tres pratos/papai, (5,6)
##   cadeira/prato do filho). Familia abre, mae grande
##   e a 2a, caixa verde e a 5a posicao, sol fecha --
##   a sequencia que conta os fatos nao embaralha e
##   nenhum tema novo canoniza causa. Semana minima e
##   por POSICAO ([1,2,3,3,4,5,5,6], a de hoje); o
##   dia preferido dentro da semana varia (distinto
##   no par), sem furar 1 tema novo/dia e 2/semana.
## - Desconfortos T1.2: so os que chegam aprovados
##   (definicao do motor com aprovado=true E id na
##   lista de aprovados do chamador). Item nao aprovado
##   NUNCA entra no plano -- variacao nao aprova item
##   nem cria sinal novo. Varia a ordem de prioridade
##   (permutacao deterministica) e a janela de hora
##   desloca -60..+60 min em passos de 30, sempre
##   dentro de 05:30-22:00 e com a largura original.
##   Semana minima nunca desce abaixo da do catalogo
##   (semana 2/3, T0.2) e nunca sobe: variar nao atrasa.
## - Ancoras de som T2.6 / gato T2.3: idem, so se o
##   chamador as passar como aprovadas; varia so a
##   prioridade entre elas, semana minima 2 fixa.
## - Pracinha sabado ~15h, visita de domingo, piscada
##   do espelho (Final 3) e conteiner: NAO variam.
##   Sao cena/dia/gesto deliberado definidos; mexer
##   neles mudaria regra aprovada, nao "outros olhos".
##   Entram no plano como fixos, para a prova do
##   essencial cobrir o mapa inteiro.
##
## ESSENCIAL NUNCA ATRAS DE SORTE RARA (T0.4/T6.7):
## todo essencial tem semana_limite fechada no plano
## (desenhos ate a semana da posicao, sol na 6;
## pracinha no 1o sabado) e a variacao e permutacao/
## deslocamento limitado -- nao existe caminho em que
## um essencial dependa de sorteio, de sinal opcional
## ou de memoria: com memoria vazia ele esta no plano
## base nas mesmas semanas. Desconforto aprovado nao
## e essencial individual, mas tambem nao some:
## prioridade e permutacao completa (todos entram) e
## os tetos do motor (1/dia, 3/semana) dao limite
## calculavel, exposto em semana_limite_prioridade.
##
## PRIMEIRA HORA PROTEGIDA (T0.2): nenhum sinal novo
## antes de 3600 s ativos de campanha, em qualquer
## volta; a unica excecao e a de hoje (desenho familia,
## leitura inocente). pode_aparecer() e a trava que a
## integracao consulta; tempo desconhecido (<0) mantem
## a protecao ligada. Desconforto segue semana >= 2.
##
## NENHUM SINAL NOVO, NENHUMA CAUSA: ids so da lista
## fechada abaixo (a mesma de memoria_finais T6.6);
## id desconhecido do chamador e ignorado, nunca
## inventado. O plano nao carrega texto, explicacao,
## nome nem leitura: canoniza_causa=false,
## exibir_ao_jogador=false, hud=false sempre.
##
## CONTRATO P/ SUPERVISOR (integracao no RELATORIO):
##   const SegundaVolta := preload(
##       "res://segunda_volta.gd")
##   var _volta = SegundaVolta.criar()
##   var plano = _volta.planejar(leitura, {
##       "tentativa": numero_da_tentativa,
##       "desconfortos_aprovados":
##           motor.aprovados_ids(),
##       "definicoes_motor": motor.definicoes(),
##       "ancoras_aprovadas": [...]})
##   # leitura = memoria.leitura_segunda_volta()
##   # plano base (variacao=false) = nao aplicar nada.

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o supervisor ligar na
## integracao final, com decisao do Lukas (e T6.6).
const CAMPANHA_APROVADO := true
const PRIMEIRA_HORA_S := 3600.0
const HORA_PISO_MIN := 330.0   # 05:30, piso do catalogo
const HORA_TETO_MIN := 1320.0  # 22:00, teto do catalogo

## Desenhos T2.4 na ordem de hoje (indice do atlas) e
## semana minima por posicao (DESENHO_T24_SEMANA_MINIMA
## de tv_danca_desenho.gd, copiada p/ nao acoplar cena).
const DESENHOS := ["desenho_familia", "desenho_mae_grande",
    "desenho_tres_pratos", "desenho_papai_dormindo",
    "desenho_caixa_verde", "desenho_cadeira_vazia",
    "desenho_prato_do_filho", "desenho_sol"]
const DESENHO_SEMANA_MINIMA := [1, 2, 3, 3, 4, 5, 5, 6]
## Pares que podem trocar entre si (mesma semana).
const DESENHO_PARES := [[2, 3], [5, 6]]

## Ancoras fixas: cena/dia/gesto definidos, nao variam.
const ANCORAS_FIXAS := [
    {"id": "pracinha_sabado", "essencial": true,
        "semana_minima": 1, "semana_limite": 1,
        "regra": "sabado_15h"},
    {"id": "visita_domingo", "essencial": false,
        "semana_minima": 1, "semana_limite": 1,
        "regra": "domingo_sem_trabalho"},
    {"id": "espelho_piscada", "essencial": false,
        "semana_minima": 1, "semana_limite": 0,
        "regra": "so_final_3_domingo"},
    {"id": "conteiner_aberto", "essencial": false,
        "semana_minima": 1, "semana_limite": 0,
        "regra": "gesto_deliberado_nunca_agendado"},
]

## Lista fechada de ids conhecidos (a mesma de
## memoria_finais.SINAIS_ANCORA, T6.6): desenhos, os 12
## do motor T1.2, som T2.6, gato T2.3, cenas. Fora
## daqui, nada entra no plano.
const IDS_CONHECIDOS := [
    "desenho_familia", "desenho_mae_grande",
    "desenho_tres_pratos", "desenho_papai_dormindo",
    "desenho_caixa_verde", "desenho_cadeira_vazia",
    "desenho_prato_do_filho", "desenho_sol",
    "gato_encarando", "som_outro_comodo", "musica_corta",
    "objeto_duplicado", "utensilio_flutua",
    "porta_nao_fecha", "prompt_parede",
    "luz_volta_sozinha", "camera_fov_pulsa",
    "visita_lugar_errado", "colo_demora_soltar",
    "quarto_sumindo",
    "silencio_casa", "campainha_distante",
    "campainha_atrasada", "telefone_distante",
    "telefone_atrasado", "agua_fora_de_lugar",
    "gato_ouviu_comodo", "gato_perto_filho",
    "gato_evita_ponto",
    "espelho_piscada", "pracinha_sabado",
    "conteiner_aberto", "visita_domingo",
]

## Ancoras opcionais variaveis (so aprovadas pelo
## chamador): som da casa T2.6 + gato sensor T2.3.
const ANCORAS_VARIAVEIS := [
    "silencio_casa", "campainha_distante",
    "campainha_atrasada", "telefone_distante",
    "telefone_atrasado", "agua_fora_de_lugar",
    "gato_ouviu_comodo", "gato_perto_filho",
    "gato_evita_ponto",
]

var ultimo_motivo := ""


static func criar() -> RefCounted:
    return load("res://segunda_volta.gd").new()


static func _gate_efetivo(ctx: Dictionary) -> bool:
    return CAMPANHA_APROVADO \
        or bool(ctx.get("dev_forcar", false))


## Semente deterministica da tentativa (FNV-1a 32).
## Publica p/ check/log interno; nunca vai pra tela.
static func semente(leitura: Dictionary,
        tentativa: int) -> int:
    var finais: Dictionary = leitura.get(
        "finais_vistos", {})
    var sinais: Array = []
    for id in leitura.get("sinais_vistos", []):
        if String(id) in IDS_CONHECIDOS:
            sinais.append(String(id))
    sinais.sort()
    var texto := "t%d|f1=%d|f2=%d|%s" % [tentativa,
        1 if bool(finais.get("final_1", false)) else 0,
        1 if bool(finais.get("final_2", false)) else 0,
        ",".join(sinais)]
    var hash_v := 2166136261
    for byte in texto.to_utf8_buffer():
        hash_v = (hash_v ^ int(byte)) & 0xFFFFFFFF
        hash_v = (hash_v * 16777619) & 0xFFFFFFFF
    return hash_v


## Gerador deterministico local (LCG) a partir da
## semente: mesma semente, mesma sequencia, em
## qualquer maquina/build. Nao e o RNG do jogo e nao
## consome o _rng da logica.
static func _proximo(estado: Array) -> int:
    estado[0] = (int(estado[0]) * 1664525
        + 1013904223) & 0xFFFFFFFF
    return int(estado[0])


static func _permutar(itens: Array,
        estado: Array) -> Array:
    var saida := itens.duplicate()
    for i in range(saida.size() - 1, 0, -1):
        var j := _proximo(estado) % (i + 1)
        var tmp: Variant = saida[i]
        saida[i] = saida[j]
        saida[j] = tmp
    return saida


## Plano da tentativa. leitura = saida de
## memoria_finais.leitura_segunda_volta() (ou {}).
## ctx: tentativa:int, desconfortos_aprovados:Array,
## definicoes_motor:Array (motor.definicoes()),
## ancoras_aprovadas:Array, dev_forcar:bool (check).
## Retorna sempre um plano completo e seguro; variacao
## so com gate + final ruim visto. Plano base e o jogo
## de hoje: aplicar nada muda nada.
func planejar(leitura: Dictionary,
        ctx: Dictionary = {}) -> Dictionary:
    var ruim := bool(leitura.get("viu_final_ruim", false)) \
        and bool(leitura.get("segunda_volta", false)) \
        and bool(leitura.get("pode_variar_ordem_janela",
            false))
    var varia := ruim and _gate_efetivo(ctx)
    var tentativa := maxi(int(ctx.get("tentativa", 0)), 0)
    if varia and tentativa < 2:
        tentativa = 2
    var estado := [semente(leitura, tentativa) \
        if varia else 0]
    ultimo_motivo = "" if varia else (
        "sem_final_ruim_primeira_volta" if not ruim
        else "campanha_nao_aprovada")
    var desenhos := _planejar_desenhos(varia, estado)
    var desconfortos := _planejar_desconfortos(
        varia, estado, ctx)
    var ancoras := _planejar_ancoras(varia, estado, ctx)
    var essenciais: Array = []
    for d in desenhos:
        essenciais.append(d["id"])
    for fixa in ANCORAS_FIXAS:
        if bool(fixa["essencial"]):
            essenciais.append(fixa["id"])
    return {
        "variacao": varia,
        "tentativa": tentativa if varia else 1,
        "semente": int(estado[0]) if varia else 0,
        "motivo": ultimo_motivo,
        "protecao_primeira_hora_s": PRIMEIRA_HORA_S,
        "desenhos": desenhos,
        "ordem_desenhos": _ids(desenhos),
        "desconfortos": desconfortos,
        "ordem_prioridade_desconfortos":
            _ids(desconfortos),
        "ancoras_variaveis": ancoras,
        "ancoras_fixas": ANCORAS_FIXAS.duplicate(true),
        "essenciais": essenciais,
        "esconder_essencial": false,
        "canoniza_causa": false,
        "sinal_novo": false,
        "exibir_ao_jogador": false,
        "hud": false,
    }


static func _ids(itens: Array) -> Array:
    var saida: Array = []
    for item in itens:
        saida.append(String(item["id"]))
    return saida


func _planejar_desenhos(varia: bool,
        estado: Array) -> Array:
    var ordem: Array = DESENHOS.duplicate()
    if varia:
        for par in DESENHO_PARES:
            if _proximo(estado) % 2 == 1:
                var a := int(par[0])
                var b := int(par[1])
                var tmp: Variant = ordem[a]
                ordem[a] = ordem[b]
                ordem[b] = tmp
    var saida: Array = []
    var dias_usados := {}
    for posicao in ordem.size():
        var semana := int(DESENHO_SEMANA_MINIMA[posicao])
        # Dia preferido (0=seg..6=dom): base espalha o
        # par; variacao gira dentro da semana sem
        # repetir dia no par nem sair da semana.
        var dia := (posicao * 2) % 7
        if varia:
            dia = _proximo(estado) % 7
            var chave := "%d:%d" % [semana, dia]
            var tentativas := 0
            while dias_usados.has(chave) \
                    and tentativas < 7:
                dia = (dia + 1) % 7
                chave = "%d:%d" % [semana, dia]
                tentativas += 1
        dias_usados["%d:%d" % [semana, dia]] = true
        saida.append({
            "id": String(ordem[posicao]),
            "indice_atlas": DESENHOS.find(
                String(ordem[posicao])),
            "posicao": posicao,
            "essencial": true,
            "semana_minima": semana,
            # Limite fechado: a posicao entra ate o fim
            # da sua semana (caps 1/dia, 2/semana de
            # hoje ja garantem; variacao nao atrasa).
            "semana_limite": semana,
            "dia_preferido_semana": dia,
            "protegido_primeira_hora":
                String(ordem[posicao]) \
                    != "desenho_familia",
        })
    return saida


func _planejar_desconfortos(varia: bool, estado: Array,
        ctx: Dictionary) -> Array:
    var aprovados: Array = []
    for id in ctx.get("desconfortos_aprovados", []):
        if String(id) in IDS_CONHECIDOS:
            aprovados.append(String(id))
    var defs: Array = []
    for def in ctx.get("definicoes_motor", []):
        if not (def is Dictionary):
            continue
        var id := String(def.get("id", ""))
        # Dupla trava de aprovacao: catalogo do motor
        # aprovado=true E chamador listou. Sem os dois,
        # o item nao existe no plano (nada aprova aqui).
        if bool(def.get("aprovado", false)) \
                and id in aprovados \
                and id in IDS_CONHECIDOS:
            defs.append(def)
    if varia and defs.size() > 1:
        defs = _permutar(defs, estado)
    var saida: Array = []
    for i in defs.size():
        var def: Dictionary = defs[i]
        var inicio := float(def.get(
            "hora_inicio_min", HORA_PISO_MIN))
        var fim := float(def.get(
            "hora_fim_min", HORA_TETO_MIN))
        var desloc := 0.0
        if varia:
            desloc = float((_proximo(estado) % 5) - 2) \
                * 30.0
            # Janela desloca inteira, largura intacta,
            # nunca fora de 05:30-22:00.
            desloc = clampf(desloc,
                HORA_PISO_MIN - inicio,
                HORA_TETO_MIN - fim)
        var semana_min := maxi(
            int(def.get("semana_min", 2)), 2)
        saida.append({
            "id": String(def["id"]),
            "prioridade": i,
            "essencial": false,
            "semana_minima": semana_min,
            # Teto do motor: 3/semana (1 na semana 2).
            # Limite de oportunidade pela prioridade:
            # todos os aprovados cabem ate aqui sem
            # depender de sorteio.
            "semana_limite_prioridade":
                semana_min + 1 + (i / 3),
            "hora_inicio_min": inicio + desloc,
            "hora_fim_min": fim + desloc,
            "deslocamento_min": desloc,
            "protegido_primeira_hora": true,
        })
    return saida


func _planejar_ancoras(varia: bool, estado: Array,
        ctx: Dictionary) -> Array:
    var ids: Array = []
    for id in ctx.get("ancoras_aprovadas", []):
        if String(id) in ANCORAS_VARIAVEIS \
                and not String(id) in ids:
            ids.append(String(id))
    if varia and ids.size() > 1:
        ids = _permutar(ids, estado)
    var saida: Array = []
    for i in ids.size():
        saida.append({
            "id": String(ids[i]),
            "prioridade": i,
            "essencial": false,
            "semana_minima": 2,
            "semana_limite_prioridade": 3 + (i / 3),
            "protegido_primeira_hora": true,
        })
    return saida


## Trava da primeira hora + semana minima do plano.
## A integracao consulta antes de encenar sinal novo;
## desenho familia e a unica excecao da protecao (a
## de hoje). Id fora do plano = false (nada inventa).
## tempo_ativo_s < 0 (desconhecido) = protecao ligada.
func pode_aparecer(plano: Dictionary, id: String,
        semana: int, tempo_ativo_s: float) -> bool:
    if not id in IDS_CONHECIDOS:
        return false
    var entrada := _entrada(plano, id)
    if entrada.is_empty():
        return false
    if semana < int(entrada.get("semana_minima", 1)):
        return false
    if bool(entrada.get("protegido_primeira_hora", true)) \
            and (tempo_ativo_s < 0.0
                or tempo_ativo_s < PRIMEIRA_HORA_S):
        return false
    return true


static func _entrada(plano: Dictionary,
        id: String) -> Dictionary:
    for chave in ["desenhos", "desconfortos",
            "ancoras_variaveis", "ancoras_fixas"]:
        for item in plano.get(chave, []):
            if item is Dictionary \
                    and String(item.get("id", "")) == id:
                return item
    return {}


## Diagnostico interno (supervisor/log/check), nunca
## pra tela: sem UI, sem draw call.
func estado() -> Dictionary:
    return {"campanha_aprovado": CAMPANHA_APROVADO,
        "exibir_ao_jogador": false, "hud": false,
        "ui_criada": false, "draw_calls": 0,
        "ultimo_motivo": ultimo_motivo}


func encerrar() -> void:
    ultimo_motivo = ""
