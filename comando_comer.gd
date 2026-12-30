class_name ComandoComer
extends RefCounted
## K9 (2026-12-28): comando explicito pra mae comer, a
## pedido do Lukas ("coloca um comando pra ela comer para
## ter certeza"). Modulo puro (sem cena), no molde de
## favor_vizinha.gd/semana_rotina.gd: decide e orquestra,
## quem encena e o main.gd (hook no fim deste arquivo).
##
## Por que existe: hoje ela COME, mas passivo e escondido --
## cozinha_rotina.gd:_processar_comer so avanca se ela ja
## estiver sentada em cadeira_jantar_1 com o prato_mae
## servido (pronta/passada) na mesa colocada, perto da
## cadeira (<= 0,80 m); ai sao 8 s, prato vira "sujo",
## sinal comeu("mae") e logica_dia.gd:_ao_comer paga
## fome +45 (fome da mae e satisfacao: 60 no inicio, cai
## 8/h). Em pe, em outra cadeira, prato longe/na mao/na
## bancada ou so o prato do filho servido: nada acontece,
## sem aviso. E o E mirando o prato servido hoje PEGA o
## prato (cozinha_rotina prompt "prato"), nao come.
##
## O comando NAO cria sistema paralelo: nao mexe em fome,
## progresso nem estado do prato. Ele so (a) diz com todas
## as letras se da pra comer e por que nao, e (b) senta a
## mae na cadeira dela chamando o _sentar que ja existe.
## Sentada com prato valido, o _processar_comer existente
## consome a porcao em 8 s, o garfo de props_mao.gd anima
## sozinho (_comendo/_atualizar_garfo) e o comeu("mae")
## baixa a fome pela via de sempre. Sem porcao servida,
## recusa suave com motivo legivel -- nunca come do nada.

const CADEIRA_MAE := "cadeira_jantar_1"
const PRATO_MAE := "prato_mae"
## Espelha cozinha_rotina.gd:_prato_perto_da_cadeira
## (distancia XZ prato-cadeira). Se la mudar, mudar aqui.
const DISTANCIA_PARA_COMER := 0.80
## Atalho de certeza (alem do E contextual no prato):
## J nao e usado em nenhum .gd do projeto (conferido
## 2026-12-28; ocupadas incluem WASD/E/F/T/Y/B/C/I/H/V/
## G/L/M/N/P/R/Q/X/O/Z/Shift/Esc/F3/F10/F11/7/8/9).
## J = "janta": mae senta e come a porcao dela, sem
## precisar mirar o prato. Registrar no guia H via
## linha_guia_h() (hook abaixo).
const TECLA := KEY_J
const LINHA_GUIA_H := "Comer: sirva o prato dela na mesa " \
    + "e aperte E mirando o prato (ou J de qualquer lugar " \
    + "perto) — ela senta e come; sem porcao servida, " \
    + "o J avisa o que falta."


## Estado minimo que o comando le (snapshot, sem cena):
## {prato_existe, prato_estado, prato_local,
##  prato_perto_cadeira, sentado_em, progresso,
##  carregando}. Quem monta no jogo e estado_de();
## o check isolado monta a mao.
static func avaliar(estado: Dictionary) -> Dictionary:
    var sentado_em := String(estado.get("sentado_em", ""))
    var progresso := clampf(
        float(estado.get("progresso", 0.0)), 0.0, 1.0)
    var prato_estado := String(
        estado.get("prato_estado", ""))
    var servido: bool = bool(estado.get(
        "prato_existe", false)) \
        and prato_estado in ["pronta", "passada"]
    if not servido:
        var motivo := "Sem porcao dela servida — cozinhe " \
            + "e sirva no prato da mae na mesa primeiro"
        if prato_estado == "sujo":
            motivo = "O prato dela esta sujo (ja comeu) — " \
                + "lave na pia e sirva outra porcao"
        return {"pode": false, "acao": "recusar",
            "motivo": motivo, "progresso": progresso}
    if String(estado.get("prato_local", "")) != "mesa":
        return {"pode": false, "acao": "recusar",
            "motivo": "A porcao dela nao esta na mesa — " \
                + "ponha o prato servido na mesa",
            "progresso": progresso}
    if not bool(estado.get("prato_perto_cadeira", false)):
        return {"pode": false, "acao": "recusar",
            "motivo": "Prato servido longe da cadeira " \
                + "dela — aproxime o prato (E pega) e " \
                + "tente de novo",
            "progresso": progresso}
    if sentado_em == CADEIRA_MAE:
        return {"pode": true, "acao": "comer",
            "motivo": "Ela ja esta comendo (%d%%) — " \
                % int(round(progresso * 100.0))
                + "E levanta, o progresso fica",
            "progresso": progresso}
    if sentado_em != "":
        return {"pode": false, "acao": "recusar",
            "motivo": "Ela esta sentada em outro lugar — " \
                + "levante (E) e use o comando de novo",
            "progresso": progresso}
    if String(estado.get("carregando", "")) != "":
        return {"pode": false, "acao": "recusar",
            "motivo": "Com algo na mao nao da pra sentar " \
                + "pra comer — pouse/devolva (E/F) antes",
            "progresso": progresso}
    return {"pode": true, "acao": "sentar_e_comer",
        "motivo": "Porcao dela servida (%s) — " % prato_estado
            + "ela senta e come",
        "progresso": progresso}


## Executa o comando. `sentar` e o Callable do main
## (_sentar); recebe CADEIRA_MAE e retorna bool.
## Retorna {ok, acao, motivo}: ok=true com acao
## "sentar_e_comer" (sentou agora) ou "comer" (ja estava
## comendo; idempotente, nao reinicia o progresso).
## ok=false = recusa suave, motivo pronto pro _avisar.
## Nunca chama `sentar` sem porcao valida na mesa.
static func executar(estado: Dictionary,
        sentar: Callable) -> Dictionary:
    var decisao := avaliar(estado)
    if not bool(decisao["pode"]):
        return {"ok": false, "acao": "recusar",
            "motivo": decisao["motivo"]}
    if decisao["acao"] == "comer":
        return {"ok": true, "acao": "comer",
            "motivo": decisao["motivo"]}
    if not sentar.is_valid() \
            or not bool(sentar.call(CADEIRA_MAE)):
        return {"ok": false, "acao": "recusar",
            "motivo": "Nao deu pra sentar na cadeira " \
                + "dela agora (bloqueada/ocupada?) — " \
                + "libera a aproximacao e tenta de novo"}
    return {"ok": true, "acao": "sentar_e_comer",
        "motivo": "Sentou pra comer — garfo na mao, " \
            + "8 s e o prato fica sujo"}


## Prompt contextual do E mirando o prato dela.
## "" = nao rouba o prompt (sem porcao valida, o E
## continua pegando o prato como hoje -- inclusive
## pra aproximar prato longe da cadeira).
static func prompt_prato(estado: Dictionary) -> String:
    var decisao := avaliar(estado)
    if decisao["acao"] == "sentar_e_comer":
        return "E — comer (ela senta na cadeira dela) " \
            + "· J tambem"
    if decisao["acao"] == "comer":
        return "Comendo (%d%%)… E levanta — " \
            % int(round(float(decisao["progresso"])
                * 100.0)) + "da pra terminar depois"
    return ""


## Linha pro guia H (hud_nova.gd, texto da ajuda).
static func linha_guia_h() -> String:
    return LINHA_GUIA_H


## Snapshot a partir dos objetos vivos, so pela API
## publica da rotina (tem_item/estado_item/local_item/
## progresso_comer/carregando/item) + _pecas/_sentado_em
## do main. Defensivo: rotina/main nulos viram estado
## vazio, que avaliar() recusa com motivo (nunca quebra).
static func estado_de(rotina, main) -> Dictionary:
    var estado := {"prato_existe": false,
        "prato_estado": "", "prato_local": "",
        "prato_perto_cadeira": false, "sentado_em": "",
        "progresso": 0.0, "carregando": ""}
    if main != null:
        estado["sentado_em"] = String(
            main.get("_sentado_em"))
    if rotina == null or not rotina.tem_item(PRATO_MAE):
        return estado
    estado["prato_existe"] = true
    estado["prato_estado"] = rotina.estado_item(PRATO_MAE)
    estado["prato_local"] = rotina.local_item(PRATO_MAE)
    estado["progresso"] = rotina.progresso_comer("mae")
    estado["carregando"] = rotina.carregando()
    # mesmo criterio de _prato_perto_da_cadeira, lido de
    # fora: prato na mesa colocada, cadeira colocada,
    # distancia XZ <= DISTANCIA_PARA_COMER
    if main == null or estado["prato_local"] != "mesa":
        return estado
    var pecas: Dictionary = main.get("_pecas")
    if not pecas.has("mesa_jantar") \
            or not pecas.has(CADEIRA_MAE) \
            or not bool(pecas["mesa_jantar"]["colocada"]) \
            or not bool(pecas[CADEIRA_MAE]["colocada"]):
        return estado
    var no_prato: Node3D = rotina.item(PRATO_MAE)["no"]
    var no_cadeira: Node3D = pecas[CADEIRA_MAE]["no"]
    if no_prato == null or no_cadeira == null:
        return estado
    var d := Vector2(no_prato.global_position.x,
        no_prato.global_position.z).distance_to(Vector2(
            no_cadeira.global_position.x,
            no_cadeira.global_position.z))
    estado["prato_perto_cadeira"] = \
        d <= DISTANCIA_PARA_COMER
    return estado


## ---------- HOOK PRO SUPERVISOR (main.gd/hud_nova.gd) ----------
## Nao editei arquivo compartilhado; ligar e isto:
##
## 1) main.gd, junto dos preloads (~linha 33):
##      const ComandoComer := preload(
##          "res://comando_comer.gd")
##    (class_name tambem resolve; preload segue o molde
##    do CozinhaRotina.)
##
## 2) main.gd _unhandled_input, ramo
##    event.is_action_pressed("interagir") (~linha 1194):
##    ANTES de `elif _sentado_em != "": _levantar()` e
##    antes do pegar da rotina, interceptar so quando o
##    comando pode (senao cai no fluxo de hoje: E pega o
##    prato, inclusive pra aproximar prato longe):
##      elif _mirada == "rotina:prato_mae" and _rotina \
##              and ComandoComer.avaliar(
##                  ComandoComer.estado_de(
##                      _rotina, self))["acao"] \
##                  == "sentar_e_comer":
##          var r := ComandoComer.executar(
##              ComandoComer.estado_de(_rotina, self),
##              _sentar)
##          _avisar(r["motivo"])
##          _atualizar_prompt()
##    Sentada comendo, o E continua levantando (nao
##    interceptar acao "comer" aqui).
##
## 3) Tecla J, no mesmo _unhandled_input, num elif da
##    cadeia de teclas (perto de luz/celular, ~linha 1362),
##    com as mesmas guardas de modal das vizinhas:
##      elif event is InputEventKey and event.pressed \
##              and not event.echo \
##              and event.keycode == ComandoComer.TECLA \
##              and not _modal_aberto():
##          var rj := ComandoComer.executar(
##              ComandoComer.estado_de(_rotina, self),
##              _sentar)
##          _avisar(rj["motivo"])
##          _atualizar_prompt()
##    J sem porcao avisa o motivo (certeza pro Lukas);
##    J ja comendo confirma o % sem reiniciar nada.
##
## 4) Prompt: main.gd _atualizar_prompt, antes do prompt
##    da rotina pra mirada "rotina:prato_mae":
##      var pc := ComandoComer.prompt_prato(
##          ComandoComer.estado_de(_rotina, self)) \
##          if _mirada == "rotina:prato_mae" else ""
##      if pc != "": texto = pc
##    (encaixar na cadeia if/elif existente; "" mantem o
##    prompt atual de pegar.) O prompt sentada atual
##    (prompt_sentada) ja diz "Comendo…"; prompt_prato
##    acrescenta o % se o supervisor quiser trocar.
##
## 5) Guia H: hud_nova.gd _criar_painel_ajuda, somar ao
##    texto: "\n" + ComandoComer.linha_guia_h()
##    (hud_nova precisa do preload ou usa class_name.)
##
## 6) Touch: o botao redondo e a acao do prompt, entao o
##    E contextual do passo 2/4 cobre o toque; J e so
##    teclado.
##
## Nada mais: fome/progresso/garfo/louca seguem os de
## hoje (_processar_comer -> comeu("mae") -> _ao_comer
## fome +45; props_mao anima o garfo; prato "sujo" vai
## pra pia). Save nao muda (sem estado novo).
