extends Node
## Lista 4 T4.3 — saida do Final 1: frase de ausencia no
## save e retorno ao menu (T6.4/T0.4, decisoes do Lukas
## 2026-12-28). A tentativa encerra de verdade: sem
## Continuar ressuscitando a cena, sem Game Over, sem
## estatistica, sem trofeu. Causa/motivacao nao sao
## canonizadas aqui: o registro guarda so estado de jogo.
##
## LIGADO EM CAMPANHA (CAMPANHA_APROVADO=true, conclusao Lista 4 2026-12-29; antes inerte, padrao
## T4.1/T4.2): nada grava nem dispara sozinho; A/B dev usa
## "dev_forcar" no ctx (fora do save). Este modulo NAO esta
## fiado em logica_dia/menu/save_campanha nesta fatia — o
## supervisor integra pelo contrato no fim do cabecalho.
## Leitura (leitura_menu/pode_continuar) e pura e segura:
## sem registro, devolve o comportamento normal de hoje.
##
## ATOMICIDADE ANTES DA CENA (T0.4 par.6): preparar_e_
## disparar() grava a transacao de encerramento ANTES de
## chamar o Callable da cutscene; se a gravacao falhar, a
## cena NAO comeca e nada finge que o final aconteceu.
## Fechar no meio da cena: o registro ja esta gravado, a
## reabertura cai no menu com a frase, sem repetir a cena
## e sem retomar a rotina. Pular chega ao MESMO estado
## gravado (bytes identicos: "pulada" nao entra no save).
##
## FAIL-CLOSED nos dois slots reais (risco da auditoria
## T0.4: manual velho ressuscitando por cima): a transacao
## e 1) registro de ausencia proprio (tombstone) gravado
## tmp+checksum+rename, com copia .bak tecnica invisivel;
## 2) manual E auto sobrescritos com o mesmo registro
## encerrado (tipo/versao/build_id iguais aos de hoje, +
## estado_da_tentativa/frase) — mesmo sem a fiacao do menu,
## o carregar() atual recusa esse save (incompleto) em vez
## de ressuscitar; 3) bandeira de CONTINUAR apagada. Se um
## passo falhar, devolve false, a cena nao comeca e a
## chamada e idempotente (repetir completa o que faltou;
## o tombstone ja gravado mantem a frase no menu).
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
## final_1_visto — sem contagem, sem galeria, sem HUD, sem
## % — e novo jogo NAO apaga esse registro nem as
## configuracoes; zera so a tentativa (tombstone+slots+
## bandeira). Menu pos-final (visual/musica, T6.5) segue
## aberto: aqui so sai a frase exata e a acao voltar_menu.
##
## CONTRATO P/ SUPERVISOR (fiacao quando o Lukas aprovar):
##   const Saida := preload("res://saida_final1.gd")
##   _saida = Saida.criar(self)  # caminhos reais padrao
##   # no gatilho irreversivel confirmado (T3.1), ANTES
##   # da cutscene T4.2 (pre-conferir pode_disparar dela):
##   var ok = _saida.preparar_e_disparar(
##       {"gatilho_confirmado": true},
##       func() -> bool: return _final1.disparar(ctx_cena))
##   # se ok==false: cena nao comecou, estado critico fica
##   # jogavel e tenta de novo no proximo fechamento.
##   _final1.terminou.connect(func(pulada):
##       _saida.concluir_saida(pulada,
##           {"ao_voltar_menu": _voltar_ao_menu}))
##   # menu.gd _montar_botoes/_save_mais_recente e
##   # save_campanha cabecalho/carregar/salvar: consultar
##   # _saida.leitura_menu() ANTES de CONTINUAR/carregar/
##   # salvar; mostrar_frase => Label com frase exata no
##   # lugar do CONTINUAR; pode_continuar==false => sem
##   # botao e carregar/salvar recusam (nao ressuscita).
##   # JOGAR apos a frase (confirmacao do jogador):
##   _saida.preparar_novo_jogo(
##       {"confirmacao_explicita": true})
## Ligar em campanha = CAMPANHA_APROVADO=true (e memoria
## so se T6.6 aprovar) — decisao do Lukas, nao desta fatia.

signal encerramento_gravado
signal saida_concluida(pulada: bool)

## Gate de campanha: true desde a conclusao Lista 4 (2026-12-29); antes false ate o Lukas aprovar o A/B e a
## fiacao. A/B dev usa "dev_forcar" no ctx.
const CAMPANHA_APROVADO := true
## Memoria/meta entre tentativas: PONTO EM ABERTO (T6.6).
const MEMORIA_APROVADA := false
## Frase exata (T6.4): minusculas, sem ponto final, sem
## Game Over/estatistica/consolo acrescentados.
const FRASE_AUSENCIA := "mainha não está mais aqui"
const ESTADO_ENCERRADA := "encerrada_final_1"
const CENA_MENU := "res://menu.tscn"
## Mesmos valores de save_campanha.gd (lido, nao editado).
const VERSAO_SAVE := 1
const TIPO_SAVE := "mainha-campanha"
const CAMINHO_MANUAL := "user://save-campanha.json"
const CAMINHO_AUTO := "user://save-campanha-auto.json"
const BANDEIRA_CONTINUAR := "user://continuar_campanha.flag"
const CAMINHO_REGISTRO := "user://mainha-ausencia-final1.json"
const CAMINHO_MEMORIA := "user://mainha-memoria.json"

## Caminhos configuraveis p/ check nao sujar o save real
## (mesmo padrao de save_campanha.gd).
var caminho_manual := CAMINHO_MANUAL
var caminho_auto := CAMINHO_AUTO
var caminho_bandeira := BANDEIRA_CONTINUAR
var caminho_registro := CAMINHO_REGISTRO
var caminho_memoria := CAMINHO_MEMORIA
var ultimo_motivo := ""

var _gravado := false
var _concluido := false


static func criar(pai: Node) -> Node:
    var modulo = load("res://saida_final1.gd").new()
    modulo.name = "SaidaFinal1"
    pai.add_child(modulo)
    return modulo


## Identificador da build atual (fonte unica: project.godot,
## igual a save_campanha.build_id_atual()).
static func build_id_atual() -> String:
    return String(ProjectSettings.get_setting(
        "application/config/version", "")).strip_edges()


# ---------- gate (puro, conferido na porta) ----------

## "" se pode gravar/disparar; senao o motivo. O modulo nao
## le estresse/calendario: quem confirma o irreversivel e
## a escalada/supervisor (final nao vem de data/sorteio).
static func motivo_bloqueio(ctx: Dictionary) -> String:
    if bool(ctx.get("final_ativo", false)):
        return "final_ativo"
    if bool(ctx.get("cena_ativa", false)):
        return "cena_ativa"
    if not bool(ctx.get("gatilho_confirmado", false)):
        return "gatilho_nao_confirmado"
    if not CAMPANHA_APROVADO \
            and not bool(ctx.get("dev_forcar", false)):
        return "campanha_inerte_sem_aprovacao"
    return ""


static func pode_executar(ctx: Dictionary) -> bool:
    return motivo_bloqueio(ctx) == ""


# ---------- registro encerrado (conteudo deterministico) --

## Conteudo gravado: so estado de jogo. Sem data/hora real,
## sem semana/dia da morte, sem contagem, sem causa — pular,
## fechar no meio e fim natural gravam bytes identicos.
func _registro(slot: String) -> Dictionary:
    var dados := {
        "versao": VERSAO_SAVE, "tipo": TIPO_SAVE,
        "build_id": build_id_atual(), "slot": slot,
        "estado_da_tentativa": ESTADO_ENCERRADA,
        "final": "colapso",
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


static func _registro_valido(dados: Variant) -> bool:
    if not (dados is Dictionary):
        return false
    var d: Dictionary = dados
    return String(d.get("tipo", "")) == TIPO_SAVE \
        and int(d.get("versao", 0)) == VERSAO_SAVE \
        and String(d.get("estado_da_tentativa", "")) \
            == ESTADO_ENCERRADA \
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
## bandeira [+ memoria se aprovada]). Idempotente.
## false = gravacao falhou: a cena NAO deve comecar.
func gravar_encerramento(ctx: Dictionary) -> bool:
    var motivo := motivo_bloqueio(ctx)
    if motivo != "":
        ultimo_motivo = motivo
        return false
    # 1) tombstone autoritativo + copia tecnica .bak
    if not _escrever_atomico(caminho_registro,
            _registro("ausencia")):
        return false
    if not _escrever_atomico(caminho_registro + ".bak",
            _registro("ausencia")):
        return false
    # 2) neutraliza manual E auto (nenhum ressuscita)
    if not _escrever_atomico(caminho_manual,
            _registro("manual")):
        return false
    if not _escrever_atomico(caminho_auto,
            _registro("auto")):
        return false
    # 3) bandeira de CONTINUAR some
    _apagar(caminho_bandeira)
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
## (pode_disparar da T4.2 conferido) — se ela recusar
## depois do registro, a tentativa segue encerrada e a
## reabertura mostra a frase (nunca ressuscita).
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


## Fim natural ou pulado: mesmo estado gravado, regrava
## idempotente e devolve a acao de voltar ao menu. O
## Callable ctx["ao_voltar_menu"] (supervisor) e chamado
## uma unica vez; sem ele, quem chamou usa o retorno.
func concluir_saida(pulada: bool,
        ctx: Dictionary = {}) -> Dictionary:
    if _concluido:
        return _retorno_menu(pulada, true)
    # regrava o mesmo conteudo (fechar entre terminou e
    # menu tambem cai na frase); gate dev/campanha do ctx
    var ctx_gravar := ctx.duplicate()
    ctx_gravar["gatilho_confirmado"] = true
    if not _gravado and not gravar_encerramento(ctx_gravar):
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
        "rotina_retomavel": false, "ressuscitar": false,
        "game_over_exibido": false,
        "estatistica_exibida": false}


# ---------- leitura p/ menu/save (pura, fail-closed) -------

## Estado do registro: "ausente" | "encerrada" |
## "outra_build" (descarta) | "corrompido" (nao ressuscita
## nem finge ausencia: menu admite e oferece novo jogo).
func _estado_registro() -> Dictionary:
    for caminho in [caminho_registro, caminho_registro + ".bak"]:
        var dados: Variant = _ler_json(caminho)
        if _registro_valido(dados):
            if not _carimbo_valido(dados):
                _apagar(caminho_registro)
                _apagar(caminho_registro + ".bak")
                return {"estado": "outra_build"}
            return {"estado": "encerrada",
                "recuperado_do_backup":
                    caminho.ends_with(".bak")}
    if FileAccess.file_exists(caminho_registro) \
            or FileAccess.file_exists(caminho_registro + ".bak"):
        return {"estado": "corrompido"}
    # sem tombstone, slot encerrado tambem manda (defesa
    # em profundidade se um passo da transacao faltou)
    for caminho in [caminho_manual, caminho_auto]:
        var dados: Variant = _ler_json(caminho)
        if _registro_valido(dados) and _carimbo_valido(dados):
            return {"estado": "encerrada",
                "recuperado_do_backup": false}
    return {"estado": "ausente"}


## O que o menu mostra. Encerrada: frase exata no lugar do
## CONTINUAR, sem Continuar. Corrompido: sem Continuar e
## sem frase (novo jogo explicito). Ausente: comportamento
## de hoje (Continuar se houver save valido da build).
func leitura_menu() -> Dictionary:
    var reg := _estado_registro()
    match String(reg["estado"]):
        "encerrada":
            return {"mostrar_frase": true,
                "frase": FRASE_AUSENCIA,
                "pode_continuar": false, "slot_continuar": "",
                "tentativa_encerrada": true,
                "recuperado_do_backup":
                    bool(reg.get("recuperado_do_backup", false)),
                "motivo": ""}
        "corrompido":
            return {"mostrar_frase": false, "frase": "",
                "pode_continuar": false, "slot_continuar": "",
                "tentativa_encerrada": false,
                "recuperado_do_backup": false,
                "motivo": "registro_de_ausencia_corrompido"}
    var slot := _slot_continuavel()
    return {"mostrar_frase": false, "frase": "",
        "pode_continuar": slot != "", "slot_continuar": slot,
        "tentativa_encerrada": false,
        "recuperado_do_backup": false, "motivo": ""}


## Slot continuavel de hoje (manual/auto da build atual,
## nao encerrado), o mais recente pelo salvo_em — mesma
## regra do menu atual, sem tocar nele.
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
                    == ESTADO_ENCERRADA:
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
## zera SO a tentativa (registro+slots+bandeira). Memoria
## aprovada e configuracoes ficam intactas. Exige
## confirmacao explicita do jogador no ctx — sem ela,
## recusa e nao apaga nada.
func preparar_novo_jogo(ctx: Dictionary) -> bool:
    if not bool(ctx.get("confirmacao_explicita", false)):
        ultimo_motivo = "sem_confirmacao_explicita"
        return false
    _apagar(caminho_registro)
    _apagar(caminho_registro + ".bak")
    _apagar(caminho_manual)
    _apagar(caminho_auto)
    _apagar(caminho_bandeira)
    _gravado = false
    _concluido = false
    ultimo_motivo = ""
    return true


func _gravar_memoria() -> bool:
    var dados := {"tipo": "mainha-memoria", "versao": 1,
        "build_id": build_id_atual(),
        "finais_vistos": {"final_1": true}}
    dados["checksum"] = _checksum(dados)
    return _escrever_atomico(caminho_memoria, dados)


## Registro invisivel do final visto (so existe se a
## memoria for aprovada; nunca exibido como trofeu/HUD).
## Outra build: descartado, como o save (build nova zera).
func final_1_visto() -> bool:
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
        and bool(finais.get("final_1", false))


func estado() -> Dictionary:
    var leitura := leitura_menu()
    return {"campanha_aprovado": CAMPANHA_APROVADO,
        "memoria_aprovada": MEMORIA_APROVADA,
        "gravado": _gravado, "concluido": _concluido,
        "mostrar_frase": leitura["mostrar_frase"],
        "frase": leitura["frase"],
        "pode_continuar": leitura["pode_continuar"],
        "tentativa_encerrada": leitura["tentativa_encerrada"],
        "final_1_visto": final_1_visto(),
        "ultimo_motivo": ultimo_motivo, "draw_calls": 0}
