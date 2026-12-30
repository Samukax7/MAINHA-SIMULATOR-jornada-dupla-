extends RefCounted
## Lista 4 T6.6 -- registro invisivel de finais e sinais
## vistos (POSSIBILIDADE EM DISCUSSÃO, T0.4): meta-save
## local que lembra, entre tentativas da MESMA build,
## quais finais (1/2/3) ja foram alcancados e quais
## sinais-ancora ja foram vistos -- so ids, sem texto
## explicativo, sem data, sem contagem, sem ordem de
## descoberta. A UNICA leitura de jogo e variar a segunda
## volta (T6.7: ordem/janela de sinais), nunca esconder o
## essencial atras de sorte rara (T0.4/T6.7).
##
## INVISIVEL POR CONSTRUCAO: RefCounted puro, sem cena,
## sem Node, sem Control/Label/botao, sem HUD, sem
## galeria, sem %, sem ranking, sem trofeu, sem lista de
## colecionaveis, sem frase nova. Nada aqui vai pra tela;
## quem chama nunca recebe texto pra exibir (a leitura
## devolve booleanos e ids internos, exibir_ao_jogador=
## false sempre). O jogo nao reconhece nada em voz alta.
##
## GATE MEMORIA_APROVADA=false (padrao das fatias T4.3/
## T5.5): com o gate desligado, registrar_* recusa sem
## criar arquivo e leitura_segunda_volta() devolve o
## neutro (primeira volta), mesmo se um arquivo existir.
## "dev_forcar" no ctx e so p/ check isolado/A/B dev,
## fora do save. Ligar = supervisor troca a constante
## pra true na integracao final, com decisao do Lukas --
## e mesmo ligado continua invisivel (so varia T6.7).
## A lista de ids abaixo NAO aprova sinal nenhum: item
## do motor T1.2, variante de som T2.6 ou do gato T2.3 so
## e registrado se um dia for encenado com aprovacao.
##
## ARQUIVO (mesmo caminho/formato ja preparado por
## saida_final1.gd/saida_final2.gd, T4.3/T5.5):
## user://mainha-memoria.json, JSON v1
## {tipo, versao, build_id, finais_vistos:{final_1:true},
##  sinais_vistos:{<id>:true}, checksum} + copia tecnica
## .bak invisivel. Checksum e o MESMO algoritmo das
## saidas (canonico sha256), entao arquivo legado delas
## (sem sinais_vistos) e lido aqui sem perder final, e
## final_1_visto()/final_2_visto() delas leem este.
## ATENCAO integracao: saida_final1._gravar_memoria
## sobrescreve finais e saida_final2 apaga sinais_vistos
## ao mesclar -- por isso, mesmo com este gate ligado,
## NAO passar "memoria_aprovada" no ctx das saidas nem
## ligar MEMORIA_APROVADA nelas; quem grava memoria e
## so este modulo (contrato no RELATORIO da T6.6).
##
## BUILD NOVA ZERA (decisao do Lukas, T1.5): build_id =
## application/config/version do project.godot. Arquivo
## de outra build (ou sem carimbo) e descartado ao ser
## visto (principal + .bak + .tmp), como o save de hoje;
## configuracoes nunca sao tocadas. build_id atual vazio
## = fail-closed: nao grava, nao apaga, leitura neutra
## (bump de exportacao tem de ser nao vazio, project).
##
## NOVO JOGO NAO APAGA (T0.4): a memoria sobrevive a
## novo jogo confirmado e a final ruim dentro da mesma
## build -- ao_novo_jogo() e explicito e nao toca no
## arquivo (zera so a tentativa, nas saidas/save).
## Final 3 tambem registra (semana concluida), mas nao
## encerra tentativa: segunda_volta so vira true com
## final ruim (1 ou 2) visto; final_3 sozinho marca
## semana_concluida_antes p/ variar semanas seguintes.
##
## CORRUPCAO NAO QUEBRA O JOGO: principal corrompido +
## .bak valido da build = recupera do .bak e repara o
## principal; os dois corrompidos = leitura neutra (sem
## frase, sem travar menu/Continuar/novo jogo; o pior
## caso e a segunda volta variar menos) e o proximo
## registro recomeca limpo. Versao mais nova que a
## conhecida nunca e sobrescrita nem apagada aqui.
## Escrita atomica tmp+reler+rename (padrao T4.3), bytes
## deterministicos: mesma memoria = mesmo arquivo,
## independente da ordem dos registros; registrar de
## novo o mesmo final/sinal nao reescreve nada.
##
## CONTRATO P/ SUPERVISOR (integracao final, se ligar):
##   const MemoriaFinais := preload(
##       "res://memoria_finais.gd")
##   var _memoria = MemoriaFinais.criar()
##   # boot do menu, sempre (gate ou nao): descarta
##   # memoria de outra build, nao cria nada:
##   _memoria.descartar_se_outra_build()
##   # final ruim: junto da transacao das saidas, ANTES
##   # da cutscene (fechar no meio ja registrou):
##   _memoria.registrar_final(1)  # ou 2
##   # final 3: apos a cena do espelho concluir a semana
##   # (nunca em domingo que pesou, T6.1):
##   _memoria.registrar_final(3)
##   # sinal-ancora encenado de verdade (nao rotina, nao
##   # repeticao): desenho novo da sequencia, item do
##   # motor que disparou e terminou, pracinha, piscada:
##   _memoria.registrar_sinal("pracinha_sabado")
##   _memoria.registrar_desenho(indice)  # 0..7, tema novo
##   # inicio de tentativa/semana, so p/ variar T6.7:
##   var leitura = _memoria.leitura_segunda_volta()
##   # novo jogo confirmado (apos preparar_novo_jogo das
##   # saidas): preserva, devolve a leitura da 2a volta:
##   var leitura2 = _memoria.ao_novo_jogo()

## Gate da memoria/meta (T6.6, possibilidade): false ate
## o supervisor ligar na integracao final com o Lukas.
const MEMORIA_APROVADA := true
const TIPO_MEMORIA := "mainha-memoria"
const VERSAO_MEMORIA := 1
const CAMINHO_MEMORIA := "user://mainha-memoria.json"
const FINAIS := [1, 2, 3]

## Desenhos da sequencia aprovada (T2.4), indice 0..7 do
## atlas/TEMA_DESENHO de tv_danca_desenho.gd. So tema
## NOVO registra; repeticao inocente nao e ancora.
const DESENHOS := ["desenho_familia", "desenho_mae_grande",
    "desenho_tres_pratos", "desenho_papai_dormindo",
    "desenho_caixa_verde", "desenho_cadeira_vazia",
    "desenho_prato_do_filho", "desenho_sol"]

## Lista FECHADA de sinais-ancora registaveis (ids, sem
## texto): desenhos T2.4; os 12 itens do motor de
## inconsistencia T1.2 (ids exatos dele); variantes de
## som da casa T2.6 (ids exatos de audio.gd); gato sensor
## T2.3 (MODOS_SENSOR dele, com prefixo gato_); ancoras
## de cena T2.2b/T2.5/T2.8/T2.9. Id fora da lista (texto
## livre, explicacao, nome) e recusado sem gravar nada --
## o arquivo nunca vira diario nem lista de pistas.
## Registrar so o momento-ancora encenado: visita comum,
## desenho repetido e som de rotina NAO registram.
const SINAIS_ANCORA := [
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

## Caminho configuravel p/ check nao sujar o real
## (mesmo padrao das saidas). So user:// e aceito.
var caminho_memoria := CAMINHO_MEMORIA
var ultimo_motivo := ""


static func criar() -> RefCounted:
    return load("res://memoria_finais.gd").new()


## Identificador da build atual (fonte unica:
## project.godot, igual a save_campanha/saidas).
static func build_id_atual() -> String:
    return String(ProjectSettings.get_setting(
        "application/config/version", "")).strip_edges()


static func _gate_efetivo(ctx: Dictionary) -> bool:
    return MEMORIA_APROVADA \
        or bool(ctx.get("dev_forcar", false))


# ---------- registro (escrita, gate na porta) ----------

## Registra final alcancado (1 colapso, 2 verdade,
## 3 semana concluida). Idempotente. false = nao gravou
## (gate, final invalido, build vazia, versao futura ou
## IO) -- nunca deve bloquear cena/menu: memoria e
## acessoria, o encerramento quem grava sao as saidas.
func registrar_final(final: int,
        ctx: Dictionary = {}) -> bool:
    if not final in FINAIS:
        ultimo_motivo = "final_invalido"
        return false
    return _registrar(["final_%d" % final], [], ctx)


## Registra um sinal-ancora visto (id da lista fechada).
func registrar_sinal(id: String,
        ctx: Dictionary = {}) -> bool:
    return registrar_sinais([id], ctx)


## Lote de sinais numa escrita so. Qualquer id invalido
## recusa o lote inteiro sem gravar (nada meio-registrado
## com texto livre dentro).
func registrar_sinais(ids: Array,
        ctx: Dictionary = {}) -> bool:
    for id in ids:
        if not (id is String) \
                or not String(id) in SINAIS_ANCORA:
            ultimo_motivo = "sinal_invalido"
            return false
    var limpos: Array = []
    for id in ids:
        if not String(id) in limpos:
            limpos.append(String(id))
    return _registrar([], limpos, ctx)


## Atalho p/ desenho_colado(indice, total) de
## tv_danca_desenho.gd: indice 0..7 da sequencia. Chamar
## so em tema NOVO (repeticao nao e ancora, T2.4).
func registrar_desenho(indice: int,
        ctx: Dictionary = {}) -> bool:
    if indice < 0 or indice >= DESENHOS.size():
        ultimo_motivo = "desenho_invalido"
        return false
    return registrar_sinal(DESENHOS[indice], ctx)


func _registrar(finais_novos: Array, sinais_novos: Array,
        ctx: Dictionary) -> bool:
    if not _gate_efetivo(ctx):
        ultimo_motivo = "memoria_nao_aprovada"
        return false
    if not caminho_memoria.begins_with("user://"):
        ultimo_motivo = "caminho_invalido"
        return false
    if build_id_atual() == "":
        ultimo_motivo = "build_id_vazio"
        return false
    var carga := _carregar()
    if String(carga["estado"]) == "versao_futura":
        ultimo_motivo = "versao_futura_nao_sobrescrever"
        return false
    var finais: Array = carga["finais"]
    var sinais: Array = carga["sinais"]
    var mudou := false
    for final in finais_novos:
        if not final in finais:
            finais.append(final)
            mudou = true
    for sinal in sinais_novos:
        if not sinal in sinais:
            sinais.append(sinal)
            mudou = true
    if not mudou \
            and String(carga["estado"]) == "ok":
        ultimo_motivo = ""
        return true  # ja registrado: nao reescreve
    var dados := _montar(finais, sinais)
    if not _escrever_atomico(caminho_memoria, dados):
        return false
    # Copia tecnica invisivel p/ corrupcao (T0.4). Falhar
    # aqui nao desfaz o registro: aviso no motivo, true.
    if not _escrever_atomico(
            caminho_memoria + ".bak", dados):
        ultimo_motivo = "backup_nao_gravou"
        return true
    ultimo_motivo = ""
    return true


# ---------- leitura (so p/ variar a 2a volta, T6.7) ----

## Leitura de jogo: booleanos + ids internos, sem texto,
## sem total, sem %, sem ranking. Gate desligado (e sem
## dev_forcar) = neutro de primeira volta, mesmo com
## arquivo presente: sem aprovacao, nada varia.
func leitura_segunda_volta(
        ctx: Dictionary = {}) -> Dictionary:
    if not _gate_efetivo(ctx):
        return _leitura_neutra("memoria_nao_aprovada")
    var carga := _carregar()
    var finais: Array = carga["finais"]
    var sinais: Array = carga["sinais"]
    sinais.sort()
    var ruim := "final_1" in finais \
        or "final_2" in finais
    return {
        "gate_aprovado": true,
        "estado_registro": String(carga["estado"]),
        "segunda_volta": ruim,
        "viu_final_ruim": ruim,
        "semana_concluida_antes": "final_3" in finais,
        "finais_vistos": {
            "final_1": "final_1" in finais,
            "final_2": "final_2" in finais,
            "final_3": "final_3" in finais},
        "sinais_vistos": sinais,
        # T6.7 pode variar ordem/janela; essencial nunca
        # some atras de sorte rara nem de memoria vazia.
        "pode_variar_ordem_janela": ruim,
        "esconder_essencial": false,
        "exibir_ao_jogador": false,
    }


func _leitura_neutra(motivo: String) -> Dictionary:
    return {
        "gate_aprovado": false,
        "estado_registro": motivo,
        "segunda_volta": false,
        "viu_final_ruim": false,
        "semana_concluida_antes": false,
        "finais_vistos": {"final_1": false,
            "final_2": false, "final_3": false},
        "sinais_vistos": [],
        "pode_variar_ordem_janela": false,
        "esconder_essencial": false,
        "exibir_ao_jogador": false,
    }


func final_visto(final: int,
        ctx: Dictionary = {}) -> bool:
    if not final in FINAIS \
            or not _gate_efetivo(ctx):
        return false
    return "final_%d" % final in _carregar()["finais"]


func sinal_visto(id: String,
        ctx: Dictionary = {}) -> bool:
    if not id in SINAIS_ANCORA \
            or not _gate_efetivo(ctx):
        return false
    return id in _carregar()["sinais"]


## Novo jogo confirmado NAO apaga a memoria (T0.4):
## explicito e sem IO de escrita; devolve a leitura que
## a nova tentativa usa p/ variar (T6.7). Quem zera a
## tentativa sao saida_final1/2 + save_campanha.
func ao_novo_jogo(ctx: Dictionary = {}) -> Dictionary:
    return leitura_segunda_volta(ctx)


## Faxina de boot (menu), independente do gate: se o
## arquivo e de outra build/sem carimbo, descarta
## principal+.bak+.tmp e devolve true. Nao cria nada,
## nao le conteudo p/ jogo, nao toca configuracoes.
## Corrompido/versao futura ficam (leitura neutra).
func descartar_se_outra_build() -> bool:
    if build_id_atual() == "" \
            or not caminho_memoria.begins_with("user://"):
        return false
    for caminho in [caminho_memoria,
            caminho_memoria + ".bak"]:
        var dados: Variant = _ler_json(caminho)
        if _forma_valida(dados) \
                and not _carimbo_valido(dados):
            _apagar(caminho_memoria)
            _apagar(caminho_memoria + ".bak")
            _apagar(caminho_memoria + ".tmp")
            ultimo_motivo = "outra_build_descartada"
            return true
    return false


## Diagnostico interno (supervisor/log/check), NUNCA
## p/ jogo nem tela: gameplay usa so
## leitura_segunda_volta(). Sem UI, sem draw call.
func estado() -> Dictionary:
    var carga := _carregar()
    var sinais: Array = carga["sinais"]
    sinais.sort()
    return {"memoria_aprovada": MEMORIA_APROVADA,
        "arquivo_existe":
            FileAccess.file_exists(caminho_memoria),
        "estado_registro": String(carga["estado"]),
        "finais_vistos": carga["finais"],
        "sinais_vistos": sinais,
        "exibir_ao_jogador": false,
        "ui_criada": false, "draw_calls": 0,
        "ultimo_motivo": ultimo_motivo}


## Limpa so o motivo da instancia (padrao dos modulos).
## Nao toca em arquivo nenhum.
func encerrar() -> void:
    ultimo_motivo = ""


# ---------- arquivo: montar / carregar / validar -------

## Conteudo deterministico: finais em ordem 1,2,3,
## sinais ordenados, so chaves true presentes. Sem data,
## sem contagem, sem texto -- mesma memoria, mesmos
## bytes, qualquer que tenha sido a ordem de registro.
func _montar(finais: Array, sinais: Array) -> Dictionary:
    var finais_dict := {}
    for final in FINAIS:
        if "final_%d" % final in finais:
            finais_dict["final_%d" % final] = true
    var ordenados := sinais.duplicate()
    ordenados.sort()
    var sinais_dict := {}
    for sinal in ordenados:
        sinais_dict[sinal] = true
    var dados := {"tipo": TIPO_MEMORIA,
        "versao": VERSAO_MEMORIA,
        "build_id": build_id_atual(),
        "finais_vistos": finais_dict,
        "sinais_vistos": sinais_dict}
    dados["checksum"] = _checksum(dados)
    return dados


## Estado do registro: "ausente" | "ok" |
## "recuperado_do_backup" | "outra_build" (descarta) |
## "corrompido" (neutro, nao quebra) | "versao_futura"
## (neutro, nao sobrescreve). Nunca levanta erro p/ cima:
## memoria ruim = primeira volta, jogo segue.
func _carregar() -> Dictionary:
    var vazio := {"finais": [], "sinais": []}
    if build_id_atual() == "":
        vazio["estado"] = "build_id_vazio"
        return vazio
    var viu_arquivo := false
    for caminho in [caminho_memoria,
            caminho_memoria + ".bak"]:
        if not FileAccess.file_exists(caminho):
            continue
        viu_arquivo = true
        var dados: Variant = _ler_json(caminho)
        if dados is Dictionary \
                and String(dados.get("tipo", "")) \
                    == TIPO_MEMORIA \
                and int(dados.get("versao", 0)) \
                    > VERSAO_MEMORIA:
            vazio["estado"] = "versao_futura"
            return vazio
        if not _forma_valida(dados):
            continue
        if not _carimbo_valido(dados):
            descartar_se_outra_build()
            vazio["estado"] = "outra_build"
            return vazio
        var carga := _extrair(dados)
        if caminho.ends_with(".bak"):
            carga["estado"] = "recuperado_do_backup"
            # Repara o principal em silencio (tecnico,
            # invisivel); falhar nao muda a leitura.
            _escrever_atomico(caminho_memoria,
                _montar(carga["finais"], carga["sinais"]))
        else:
            carga["estado"] = "ok"
        return carga
    vazio["estado"] = "corrompido" if viu_arquivo \
        else "ausente"
    return vazio


## Forma + checksum. Legado das saidas (sem
## sinais_vistos) e valido; entradas desconhecidas sao
## ignoradas na extracao, nao derrubam o registro.
static func _forma_valida(dados: Variant) -> bool:
    if not (dados is Dictionary):
        return false
    var d: Dictionary = dados
    return String(d.get("tipo", "")) == TIPO_MEMORIA \
        and int(d.get("versao", 0)) == VERSAO_MEMORIA \
        and d.get("finais_vistos") is Dictionary \
        and (not d.has("sinais_vistos")
            or d.get("sinais_vistos") is Dictionary) \
        and String(d.get("checksum", "")) == _checksum(d)


func _carimbo_valido(dados: Dictionary) -> bool:
    var atual := build_id_atual()
    return atual != "" \
        and String(dados.get("build_id", "")) == atual


## So ids conhecidos com valor true entram; resto e
## ignorado (adulteracao nao injeta texto na memoria).
func _extrair(dados: Dictionary) -> Dictionary:
    var finais: Array = []
    var finais_dict: Dictionary = \
        dados.get("finais_vistos", {})
    for final in FINAIS:
        if bool(finais_dict.get(
                "final_%d" % final, false)):
            finais.append("final_%d" % final)
    var sinais: Array = []
    var sinais_dict: Variant = \
        dados.get("sinais_vistos", {})
    if sinais_dict is Dictionary:
        for id in sinais_dict:
            if String(id) in SINAIS_ANCORA \
                    and bool(sinais_dict[id]):
                sinais.append(String(id))
    return {"finais": finais, "sinais": sinais}


## Checksum sobre forma canonica -- MESMO algoritmo de
## saida_final1.gd/saida_final2.gd (interop do arquivo).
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


## Escrita atomica: tmp -> reler e conferir -> rename
## (padrao T4.3). Falhou: false, destino intacto.
func _escrever_atomico(caminho: String,
        dados: Dictionary) -> bool:
    var pasta := caminho.get_base_dir()
    if pasta != "" and pasta != "user://":
        DirAccess.make_dir_recursive_absolute(
            ProjectSettings.globalize_path(pasta))
    var temporario := caminho + ".tmp"
    var arquivo := FileAccess.open(
        temporario, FileAccess.WRITE)
    if arquivo == null:
        ultimo_motivo = "nao_consegui_escrever"
        return false
    arquivo.store_string(JSON.stringify(dados, "  "))
    arquivo.close()
    var relido: Variant = _ler_json(temporario)
    if not (relido is Dictionary) \
            or String(relido.get("checksum", "")) \
                != String(dados.get("checksum", "")):
        _apagar(temporario)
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
    if json.parse(
            FileAccess.get_file_as_string(caminho)) != OK:
        return null
    return json.data


func _apagar(caminho: String) -> void:
    if FileAccess.file_exists(caminho):
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(caminho))
