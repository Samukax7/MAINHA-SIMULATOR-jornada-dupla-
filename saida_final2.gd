extends Node
## Lista 4 T5.5 — saida do Final 2: frase de ausencia no
## save e retorno ao menu (T6.4/T0.4, decisoes do Lukas
## 2026-12-28). Espelha o contrato do saida_final1.gd
## (T4.3): a tentativa encerra de verdade, sem Continuar
## ressuscitando a cena, sem Game Over, sem estatistica,
## sem trofeu. Causa/motivacao/manchete NAO sao
## canonizadas aqui: o registro guarda so estado de jogo
## e a origem da escalada (conta/trabalho, T3.2/T3.3).
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T4.3/T5.0): nada grava nem dispara sozinho; A/B dev usa
## "dev_forcar" no ctx (fora do save). Este modulo NAO esta
## fiado em logica_dia/menu/save_campanha nesta fatia — o
## supervisor integra pelo contrato no fim do cabecalho e
## liga CAMPANHA_APROVADO na integracao (decisao do Lukas).
## Leitura (leitura_menu/pode_continuar) e pura e segura:
## sem registro, devolve o comportamento normal de hoje.
##
## ORIGEM E DOMINGO (T5.0/T0.3): so grava com
## "gatilho_confirmado" + "origem" em ["conta","trabalho"]
## (quem confirma o irreversivel e a escalada/supervisor;
## este modulo nao le conta, prazo nem estresse). Domingo
## NUNCA dispara: ctx "dia" (dia da campanha, grade de
## semana_rotina.gd: dia 7/14/21... = domingo) em domingo
## ou "eh_domingo"=true bloqueia com
## "domingo_nao_dispara" — domingo ruim so carrega
## escalada pra semana seguinte. Final nao vem de data,
## de fim de semana nem de sorteio.
##
## NAO SE CONFUNDE COM O FINAL 3 (T6): conclusao boa de
## domingo nao encerra o jogo e nao passa por aqui — ctx
## "final_3"/"conclusao_domingo"=true ou origem fora de
## conta/trabalho (ex.: "domingo", "semana_concluida")
## bloqueia sem gravar nada. O registro deste modulo e
## sempre final="verdade" /
## estado_da_tentativa="encerrada_final_2".
##
## ATOMICIDADE ANTES DA CENA (T0.4 par.6, padrao T4.3):
## preparar_e_disparar() grava a transacao de
## encerramento ANTES de chamar o Callable da cutscene
## T5.0; se a gravacao falhar, a cena NAO comeca e nada
## finge que o final aconteceu. (Por isso a fiacao usa
## preparar_e_disparar em volta do disparar() da T5.0, e
## nao o sinal comecou dela: no comecou a cena ja comecou
## e uma falha de gravacao chegaria tarde.) Fechar no
## meio da cena: o registro ja esta gravado, a reabertura
## cai no menu com a frase, sem repetir a cena e sem
## retomar a rotina. Pular chega ao MESMO estado gravado
## (bytes identicos p/ a mesma origem: "pulada" nao entra
## no save).
##
## FAIL-CLOSED nos dois slots reais (risco da auditoria
## T0.4: manual velho ressuscitando por cima): a transacao
## e 1) registro de ausencia proprio (tombstone) gravado
## tmp+checksum+rename, com copia .bak tecnica invisivel;
## 2) manual E auto sobrescritos com o mesmo registro
## encerrado (tipo/versao/build_id iguais aos de hoje, +
## estado_da_tentativa/frase/origem) — mesmo sem a fiacao
## do menu, o carregar() atual recusa esse save
## (incompleto) em vez de ressuscitar; 3) bandeira de
## CONTINUAR apagada. Se um passo falhar, devolve false, a
## cena nao comeca e a chamada e idempotente (repetir com
## a MESMA origem completa o que faltou; o tombstone ja
## gravado mantem a frase no menu). Tentativa ja encerrada
## nao muda de final nem de origem: registro do Final 1
## ou do Final 2 com outra origem bloqueia sem sobrescrever.
##
## LEITURA CRUZADA FINAL 1 x FINAL 2: os dois finais
## dividem os slots manual/auto e a bandeira. Por isso
## leitura_menu() daqui reconhece TAMBEM o encerramento
## do Final 1 (tombstone dele ou slot
## "encerrada_final_1"): frase exata, sem Continuar. O
## inverso nao vale — saida_final1.gd sozinho nao conhece
## "encerrada_final_2" e leria o slot como continuavel;
## a fiacao do menu/save deve consultar ESTE leitura_menu
## (que cobre os dois) antes de CONTINUAR/carregar/salvar.
## preparar_novo_jogo() daqui apaga os tombstones dos
## dois finais + slots + bandeira (zera so a tentativa).
##
## BUILD NOVA ZERA (decisao do Lukas): registro e memoria
## levam "build_id" = application/config/version (hoje
## 0.2.0.20261228, NAO bumpado nesta fatia, sem build).
## Registro de outra build e descartado ao ser lido, como
## o save de hoje; configuracoes nunca sao tocadas aqui.
##
## MEMORIA/META = PONTO EM ABERTO (T6.6): preparada, nao
## canonizada. MEMORIA_APROVADA=false: nenhum arquivo de
## memoria e criado. Se o Lukas aprovar (ctx
## "memoria_aprovada"=true na fiacao), grava so o booleano
## final_2_visto, preservando finais ja registrados (ex.:
## final_1) — sem contagem, sem galeria, sem HUD, sem % —
## e novo jogo NAO apaga esse registro nem as
## configuracoes; zera so a tentativa. Menu pos-final
## (visual/musica, T6.5) segue aberto: aqui so sai a
## frase exata e a acao voltar_menu.
##
## CONTRATO P/ SUPERVISOR (fiacao em logica_dia.gd quando
## o Lukas aprovar; linhas exatas no RELATORIO da T5.5):
##   const SaidaFinal2Mod := preload(
##       "res://saida_final2.gd")  # T5.5 Lista 4
##   var _saida_final2
##   _saida_final2 = SaidaFinal2Mod.criar(main)
##   # no irreversivel confirmado (T3.2/T3.3), ANTES da
##   # cutscene T5.0 (pre-conferir pode_disparar dela):
##   var ctx_saida := {"gatilho_confirmado": true,
##       "origem": origem,  # "conta" ou "trabalho"
##       "dia": dia}        # domingo bloqueia aqui
##   var ok = _saida_final2.preparar_e_disparar(
##       ctx_saida,
##       func() -> bool: return _cutscene_final2.disparar(
##           ctx_cena))
##   # se ok==false: cena nao comecou, estado critico fica
##   # jogavel e tenta de novo no proximo fechamento
##   # (domingo: carrega a escalada, nao sentencia).
##   _cutscene_final2.terminou.connect(
##       func(pulada: bool) -> void:
##           _saida_final2.concluir_saida(pulada,
##               {"origem": origem, "dia": dia,
##               "ao_voltar_menu": _voltar_ao_menu}))
##   # menu/save: consultar _saida_final2.leitura_menu()
##   # (cobre Final 1 e 2) ANTES de CONTINUAR/carregar/
##   # salvar; mostrar_frase => Label com frase exata no
##   # lugar do CONTINUAR; pode_continuar==false => sem
##   # botao e carregar/salvar recusam (nao ressuscita).
##   # JOGAR apos a frase (confirmacao do jogador):
##   _saida_final2.preparar_novo_jogo(
##       {"confirmacao_explicita": true})
## Ligar em campanha = CAMPANHA_APROVADO=true (e memoria
## so se T6.6 aprovar) — decisao do Lukas, nao desta fatia.

signal encerramento_gravado
signal saida_concluida(pulada: bool)

const SemanaRotinaRef := preload("res://semana_rotina.gd")

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar o A/B e a
## fiacao. O supervisor liga na integracao. A/B dev usa
## "dev_forcar" no ctx.
const CAMPANHA_APROVADO := true
## Memoria/meta entre tentativas: PONTO EM ABERTO (T6.6).
const MEMORIA_APROVADA := false
## Frase exata (T6.4): minusculas, sem ponto final, sem
## Game Over/estatistica/consolo acrescentados.
const FRASE_AUSENCIA := "mainha não está mais aqui"
const ESTADO_ENCERRADA := "encerrada_final_2"
## Estado do Final 1, reconhecido na leitura cruzada.
const ESTADO_ENCERRADA_FINAL1 := "encerrada_final_1"
const ORIGENS_VALIDAS := ["conta", "trabalho"]
const CENA_MENU := "res://menu.tscn"
## Mesmos valores de save_campanha.gd (lido, nao editado).
const VERSAO_SAVE := 1
const TIPO_SAVE := "mainha-campanha"
const CAMINHO_MANUAL := "user://save-campanha.json"
const CAMINHO_AUTO := "user://save-campanha-auto.json"
const BANDEIRA_CONTINUAR := "user://continuar_campanha.flag"
const CAMINHO_REGISTRO := "user://mainha-ausencia-final2.json"
const CAMINHO_REGISTRO_FINAL1 := \
    "user://mainha-ausencia-final1.json"
const CAMINHO_MEMORIA := "user://mainha-memoria.json"

## Caminhos configuraveis p/ check nao sujar o save real
## (mesmo padrao de save_campanha.gd/saida_final1.gd).
var caminho_manual := CAMINHO_MANUAL
var caminho_auto := CAMINHO_AUTO
var caminho_bandeira := BANDEIRA_CONTINUAR
var caminho_registro := CAMINHO_REGISTRO
var caminho_registro_final1 := CAMINHO_REGISTRO_FINAL1
var caminho_memoria := CAMINHO_MEMORIA
var ultimo_motivo := ""

var _gravado := false
var _concluido := false
var _origem := ""


static func criar(pai: Node) -> Node:
    var modulo = load("res://saida_final2.gd").new()
    modulo.name = "SaidaFinal2"
    pai.add_child(modulo)
    return modulo


## Identificador da build atual (fonte unica: project.godot,
## igual a save_campanha.build_id_atual()).
static func build_id_atual() -> String:
    return String(ProjectSettings.get_setting(
        "application/config/version", "")).strip_edges()


# ---------- gate (puro, conferido na porta) ----------

## "" se pode gravar/disparar; senao o motivo. O modulo nao
## le conta/prazo/estresse: quem confirma o irreversivel e
## a escalada/supervisor (final nao vem de data/sorteio).
## Domingo e Final 3 nunca passam por aqui.
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("final_ativo", false)):
        return "final_ativo"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    if bool(ctx.get("final_3", false)) \
            or bool(ctx.get("conclusao_domingo", false)):
        return "final_3_nao_encerra"
    if not bool(ctx.get("gatilho_confirmado", false)):
        return "gatilho_nao_confirmado"
    if String(ctx.get("origem", "")) not in ORIGENS_VALIDAS:
        return "origem_invalida"
    if bool(ctx.get("eh_domingo", false)) \
            or (int(ctx.get("dia", 0)) > 0
                and SemanaRotinaRef.eh_domingo(
                    int(ctx.get("dia", 0)))):
        return "domingo_nao_dispara"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_executar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- registro encerrado (conteudo deterministico) --

## Conteudo gravado: so estado de jogo + origem da
## escalada. Sem data/hora real, sem semana/dia do final,
## sem contagem, sem causa/manchete — pular, fechar no
## meio e fim natural gravam bytes identicos (mesma
## origem).
func _registro(slot: String, origem: String) -> Dictionary:
    var dados := {
        "versao": VERSAO_SAVE, "tipo": TIPO_SAVE,
        "build_id": build_id_atual(), "slot": slot,
        "estado_da_tentativa": ESTADO_ENCERRADA,
        "final": "verdade",
        "origem": origem,
        "frase_ausencia": FRASE_AUSENCIA,
        "tentativa_encerrada": true,
        "rotina_retomavel": false,
        "ressuscitar": false,
        "repetir_cena_ao_reabrir": false,
        "game_over_exibido": false,
        "estatistica_exibida": false,
    }
    dados["checksum"] = _checksum(dados)
    return dados


## Checksum sobre forma canonica (chaves ordenadas, float
## integral vira int): sobrevive ao roundtrip JSON, que
## reordena chaves e devolve numeros como float.
static func _canonico(valor: Variant) -> Variant:
    if valor is Dictionary:
        var chaves: Array = (valor as Dictionary).keys()
        chaves.sort()
        var saida := {}
        for chave in chaves:
            saida[chave] = _canonico(valor[chave])
        return saida
    if valor is Array:
        var saida: Array = []
        for item in valor:
            saida.append(_canonico(item))
        return saida
    if valor is float and valor == floorf(valor) \
            and absf(valor) < 9007199254740992.0:
        return int(valor)
    return valor


static func _checksum(dados: Dictionary) -> String:
    var copia := dados.duplicate()
    copia.erase("checksum")
    return JSON.stringify(_canonico(copia)).sha256_text()


## Registro valido de um estado encerrado dado (Final 2
## por padrao; Final 1 na leitura cruzada). No Final 2 a
## origem tambem precisa ser conta/trabalho.
static func _registro_valido(dados: Variant,
        estado: String = ESTADO_ENCERRADA) -> bool:
    if not (dados is Dictionary):
        return false
    var d: Dictionary = dados
    if estado == ESTADO_ENCERRADA \
            and String(d.get("origem", "")) \
                not in ORIGENS_VALIDAS:
        return false
    return String(d.get("tipo", "")) == TIPO_SAVE \
        and int(d.get("versao", 0)) == VERSAO_SAVE \
        and String(d.get("estado_da_tentativa", "")) \
            == estado \
        and String(d.get("frase_ausencia", "")) \
            == FRASE_AUSENCIA \
        and String(d.get("checksum", "")) == _checksum(d)


func _carimbo_valido(dados: Dictionary) -> bool:
    var atual := build_id_atual()
    return atual != "" \
        and String(dados.get("build_id", "")) == atual


## Escrita atomica: tmp -> reler e conferir -> rename.
## Falhou qualquer passo: false, destino intacto (ou o
## estado anterior inteiro, nunca meio estado).
func _escrever_atomico(caminho: String,
        dados: Dictionary) -> bool:
    var temporario := caminho + ".tmp"
    var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
    if arquivo == null:
        ultimo_motivo = "nao_consegui_escrever"
        return false
    arquivo.store_string(JSON.stringify(dados, "  "))
    arquivo.close()
    var relido: Variant = _ler_json(temporario)
    if not (relido is Dictionary) \
            or String(relido.get("checksum", "")) \
                != String(dados.get("checksum", "")):
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(temporario))
        ultimo_motivo = "verificacao_da_escrita_falhou"
        return false
    var erro := DirAccess.rename_absolute(
        ProjectSettings.globalize_path(temporario),
        ProjectSettings.globalize_path(caminho))
    if erro != OK:
        ultimo_motivo = "rename_falhou_%d" % erro
        return false
    return true


func _ler_json(caminho: String) -> Variant:
    if not FileAccess.file_exists(caminho):
        return null
    var json := JSON.new()
    if json.parse(FileAccess.get_file_as_string(caminho)) != OK:
        return null
    return json.data


func _apagar(caminho: String) -> void:
    if FileAccess.file_exists(caminho):
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(caminho))


# ---------- transacao: grava ANTES da cena ----------

## Grava o encerramento completo (registro + slots +
## bandeira [+ memoria se aprovada]). Idempotente p/ a
## mesma origem; tentativa ja encerrada (Final 1, ou
## Final 2 de outra origem) nao e sobrescrita.
## false = gravacao falhou/bloqueada: a cena NAO comeca.
func gravar_encerramento(ctx: Dictionary) -> bool:
    var motivo := motivo_bloqueio(ctx)
    if motivo != "":
        ultimo_motivo = motivo
        return false
    var origem := String(ctx.get("origem", ""))
    var existente := _estado_registro()
    if String(existente["estado"]) == "encerrada":
        if String(existente.get("final", "")) != "verdade":
            ultimo_motivo = "ja_encerrada_final_1"
            return false
        if String(existente.get("origem", "")) != origem:
            ultimo_motivo = "ja_encerrada_outra_origem"
            return false
        # mesma origem: segue e completa o que faltou
    # 1) tombstone autoritativo + copia tecnica .bak
    if not _escrever_atomico(caminho_registro,
            _registro("ausencia", origem)):
        return false
    if not _escrever_atomico(caminho_registro + ".bak",
            _registro("ausencia", origem)):
        return false
    # 2) neutraliza manual E auto (nenhum ressuscita)
    if not _escrever_atomico(caminho_manual,
            _registro("manual", origem)):
        return false
    if not _escrever_atomico(caminho_auto,
            _registro("auto", origem)):
        return false
    # 3) bandeira de CONTINUAR some
    _apagar(caminho_bandeira)
    _origem = origem
    # 4) memoria so se aprovada (T6.6 aberto): booleano,
    # sem contagem/trofeu; falha aqui nao desfaz o final
    # ja gravado, mas e reportada no motivo.
    if MEMORIA_APROVADA \
            or bool(ctx.get("memoria_aprovada", false)):
        if not _gravar_memoria():
            ultimo_motivo = "memoria_nao_gravou"
            _gravado = true
            encerramento_gravado.emit()
            return false
    ultimo_motivo = ""
    _gravado = true
    encerramento_gravado.emit()
    return true


## Ordem garantida: grava primeiro, so entao dispara a
## cena. Gravacao falhando, o Callable nunca e chamado.
## Pre-condicao do supervisor: cena pronta p/ disparar
## (pode_disparar da T5.0 conferido, mesma origem/dia) —
## se ela recusar depois do registro, a tentativa segue
## encerrada e a reabertura mostra a frase (nunca
## ressuscita).
func preparar_e_disparar(ctx: Dictionary,
        disparar_cena: Callable) -> bool:
    if not gravar_encerramento(ctx):
        return false
    if not disparar_cena.is_valid():
        ultimo_motivo = "cena_invalida_apos_gravar"
        return false
    var retorno = disparar_cena.call()
    if retorno is bool and not bool(retorno):
        ultimo_motivo = "cena_recusou_apos_gravar"
        return false
    return true


## Fim natural ou pulado: mesmo estado gravado e devolve
## a acao de voltar ao menu. Se o registro ainda nao foi
## gravado nesta instancia (fiacao so no terminou), grava
## agora com origem/dia do ctx — o caminho preferido e
## preparar_e_disparar ANTES da cena. O Callable
## ctx["ao_voltar_menu"] (supervisor) e chamado uma unica
## vez; sem ele, quem chamou usa o retorno.
func concluir_saida(pulada: bool,
        ctx: Dictionary = {}) -> Dictionary:
    if _concluido:
        return _retorno_menu(pulada, true)
    if not _gravado:
        var ctx_gravar := ctx.duplicate()
        ctx_gravar["gatilho_confirmado"] = true
        if String(ctx_gravar.get("origem", "")) == "" \
                and _origem != "":
            ctx_gravar["origem"] = _origem
        if not gravar_encerramento(ctx_gravar):
            return {"acao": "permanecer", "frase": "",
                "motivo": ultimo_motivo,
                "tentativa_encerrada": false}
    _concluido = true
    var voltar = ctx.get("ao_voltar_menu")
    if voltar is Callable and (voltar as Callable).is_valid():
        (voltar as Callable).call()
    saida_concluida.emit(pulada)
    return _retorno_menu(pulada, false)


func _retorno_menu(pulada: bool, repetido: bool) -> Dictionary:
    return {"acao": "voltar_menu", "cena_menu": CENA_MENU,
        "frase": FRASE_AUSENCIA, "pulada": pulada,
        "repetido": repetido, "tentativa_encerrada": true,
        "final": "verdade", "origem": _origem,
        "final_3": false,
        "rotina_retomavel": false, "ressuscitar": false,
        "game_over_exibido": false,
        "estatistica_exibida": false}


# ---------- leitura p/ menu/save (pura, fail-closed) -------

## Estado do registro: "ausente" | "encerrada" (Final 2
## ou, na leitura cruzada, Final 1) | "outra_build"
## (descarta) | "corrompido" (nao ressuscita nem finge
## ausencia: menu admite e oferece novo jogo).
func _estado_registro() -> Dictionary:
    # tombstone do Final 2 (principal + backup tecnico)
    for caminho in [caminho_registro, caminho_registro + ".bak"]:
        var dados: Variant = _ler_json(caminho)
        if _registro_valido(dados):
            if not _carimbo_valido(dados):
                _apagar(caminho_registro)
                _apagar(caminho_registro + ".bak")
                return {"estado": "outra_build"}
            return {"estado": "encerrada",
                "final": "verdade",
                "origem": String(dados.get("origem", "")),
                "recuperado_do_backup":
                    caminho.ends_with(".bak")}
    # tombstone do Final 1 (leitura cruzada: os slots e a
    # bandeira sao os mesmos; frase igual, sem Continuar)
    for caminho in [caminho_registro_final1,
            caminho_registro_final1 + ".bak"]:
        var dados1: Variant = _ler_json(caminho)
        if _registro_valido(dados1, ESTADO_ENCERRADA_FINAL1):
            if not _carimbo_valido(dados1):
                _apagar(caminho_registro_final1)
                _apagar(caminho_registro_final1 + ".bak")
                return {"estado": "outra_build"}
            return {"estado": "encerrada",
                "final": "colapso", "origem": "",
                "recuperado_do_backup":
                    caminho.ends_with(".bak")}
    if FileAccess.file_exists(caminho_registro) \
            or FileAccess.file_exists(caminho_registro + ".bak") \
            or FileAccess.file_exists(caminho_registro_final1) \
            or FileAccess.file_exists(
                caminho_registro_final1 + ".bak"):
        return {"estado": "corrompido"}
    # sem tombstone, slot encerrado tambem manda (defesa
    # em profundidade se um passo da transacao faltou)
    for caminho in [caminho_manual, caminho_auto]:
        var dados: Variant = _ler_json(caminho)
        if _registro_valido(dados) and _carimbo_valido(dados):
            return {"estado": "encerrada",
                "final": "verdade",
                "origem": String(dados.get("origem", "")),
                "recuperado_do_backup": false}
        if _registro_valido(dados, ESTADO_ENCERRADA_FINAL1) \
                and _carimbo_valido(dados):
            return {"estado": "encerrada",
                "final": "colapso", "origem": "",
                "recuperado_do_backup": false}
    return {"estado": "ausente"}


## O que o menu mostra. Encerrada (Final 1 ou 2): frase
## exata no lugar do CONTINUAR, sem Continuar. Corrompido:
## sem Continuar e sem frase (novo jogo explicito).
## Ausente: comportamento de hoje (Continuar se houver
## save valido da build). Final 3 nunca aparece aqui:
## semana concluida continua no mesmo save, sem frase.
func leitura_menu() -> Dictionary:
    var reg := _estado_registro()
    match String(reg["estado"]):
        "encerrada":
            return {"mostrar_frase": true,
                "frase": FRASE_AUSENCIA,
                "pode_continuar": false, "slot_continuar": "",
                "tentativa_encerrada": true,
                "final": String(reg.get("final", "")),
                "origem": String(reg.get("origem", "")),
                "final_3": false,
                "recuperado_do_backup":
                    bool(reg.get("recuperado_do_backup", false)),
                "motivo": ""}
        "corrompido":
            return {"mostrar_frase": false, "frase": "",
                "pode_continuar": false, "slot_continuar": "",
                "tentativa_encerrada": false,
                "final": "", "origem": "", "final_3": false,
                "recuperado_do_backup": false,
                "motivo": "registro_de_ausencia_corrompido"}
    var slot := _slot_continuavel()
    return {"mostrar_frase": false, "frase": "",
        "pode_continuar": slot != "", "slot_continuar": slot,
        "tentativa_encerrada": false,
        "final": "", "origem": "", "final_3": false,
        "recuperado_do_backup": false, "motivo": ""}


## Slot continuavel de hoje (manual/auto da build atual,
## nao encerrado em nenhum final ruim), o mais recente
## pelo salvo_em — mesma regra do menu atual, sem tocar
## nele.
func _slot_continuavel() -> String:
    var melhor := ""
    var melhor_salvo := ""
    for slot in ["manual", "auto"]:
        var caminho := caminho_auto if slot == "auto" \
            else caminho_manual
        var dados: Variant = _ler_json(caminho)
        if not (dados is Dictionary) \
                or String(dados.get("tipo", "")) != TIPO_SAVE \
                or int(dados.get("versao", 0)) != VERSAO_SAVE \
                or not _carimbo_valido(dados) \
                or String(dados.get(
                    "estado_da_tentativa", "")) \
                    in [ESTADO_ENCERRADA,
                        ESTADO_ENCERRADA_FINAL1]:
            continue
        var salvo := String(dados.get("salvo_em", ""))
        if melhor == "" or salvo > melhor_salvo:
            melhor = slot
            melhor_salvo = salvo
    return melhor


func pode_continuar() -> bool:
    return bool(leitura_menu()["pode_continuar"])


# ---------- novo jogo / memoria (preparada, aberta) --------

## Novo jogo apos o final (ou sobre tentativa qualquer):
## zera SO a tentativa (tombstones dos dois finais +
## slots + bandeira). Memoria aprovada e configuracoes
## ficam intactas. Exige confirmacao explicita do jogador
## no ctx — sem ela, recusa e nao apaga nada.
func preparar_novo_jogo(ctx: Dictionary) -> bool:
    if not bool(ctx.get("confirmacao_explicita", false)):
        ultimo_motivo = "sem_confirmacao_explicita"
        return false
    _apagar(caminho_registro)
    _apagar(caminho_registro + ".bak")
    _apagar(caminho_registro_final1)
    _apagar(caminho_registro_final1 + ".bak")
    _apagar(caminho_manual)
    _apagar(caminho_auto)
    _apagar(caminho_bandeira)
    _gravado = false
    _concluido = false
    _origem = ""
    ultimo_motivo = ""
    return true


## Memoria (so se aprovada): mescla com finais ja
## registrados em vez de sobrescrever — final_1 visto
## continua visto. Arquivo de outra build/corrompido
## recomeca do zero (build nova zera, T1.5).
func _gravar_memoria() -> bool:
    var finais := {}
    var existente: Variant = _ler_json(caminho_memoria)
    if existente is Dictionary \
            and String(existente.get("checksum", "")) \
                == _checksum(existente) \
            and _carimbo_valido(existente):
        var vistos: Variant = existente.get("finais_vistos", {})
        if vistos is Dictionary:
            finais = (vistos as Dictionary).duplicate()
    finais["final_2"] = true
    var dados := {"tipo": "mainha-memoria", "versao": 1,
        "build_id": build_id_atual(),
        "finais_vistos": finais}
    dados["checksum"] = _checksum(dados)
    return _escrever_atomico(caminho_memoria, dados)


## Registro invisivel do final visto (so existe se a
## memoria for aprovada; nunca exibido como trofeu/HUD).
## Outra build: descartado, como o save (build nova zera).
func final_2_visto() -> bool:
    var dados: Variant = _ler_json(caminho_memoria)
    if not (dados is Dictionary) \
            or String(dados.get("checksum", "")) \
                != _checksum(dados):
        return false
    if not _carimbo_valido(dados):
        _apagar(caminho_memoria)
        return false
    var finais: Variant = dados.get("finais_vistos", {})
    return finais is Dictionary \
        and bool(finais.get("final_2", false))


## Limpa so o estado em memoria da instancia (p/ o
## iniciar_campanha do supervisor, padrao dos outros
## modulos). NAO toca em arquivo nenhum: quem manda e o
## registro gravado — frase/Continuar seguem leitura_menu.
func encerrar() -> void:
    _gravado = false
    _concluido = false
    _origem = ""


func estado() -> Dictionary:
    var leitura := leitura_menu()
    return {"campanha_aprovado": CAMPANHA_APROVADO,
        "memoria_aprovada": MEMORIA_APROVADA,
        "gravado": _gravado, "concluido": _concluido,
        "origem": _origem,
        "mostrar_frase": leitura["mostrar_frase"],
        "frase": leitura["frase"],
        "pode_continuar": leitura["pode_continuar"],
        "tentativa_encerrada": leitura["tentativa_encerrada"],
        "final": leitura["final"],
        "final_3": false,
        "final_2_visto": final_2_visto(),
        "ultimo_motivo": ultimo_motivo, "draw_calls": 0}
