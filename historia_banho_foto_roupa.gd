extends Node3D
## Onda 3 da Lista 3 — Agente C: K18 ler historia na cama
## a noite, K24 banho e escovar os dentes antes da
## historia, K28 foto no celular e album dos dias, K33
## cesta de roupa suja e lavar roupa. Modulo novo, filho
## da logica_dia (ela cria e chama os ganchos cirurgicos
## documentados la). Nao toca menu/audio/beleza/direcao/
## gato/filho: le o filho pela API que ja existe (roupa,
## sujeira do K10 via brinquedos_roupa, dormir) e a mae
## pelo player (variantes de roupa).
##
## K24+K18 ritual da noite (antes de deitar, sem tela
## nova): banho dele no box (T junto do box com ele perto,
## a partir das 17:30 ou quando estiver sujo — sujo do
## K10 resolve no banho, nao so na troca), escovar os
## dentes na pia do banheiro (T, depois do banho ou a
## partir das 19:00) e historia na cama (T junto da cama
## a partir das 19:00, Y troca o livro da pilha da mesa
## de cabeceira). K19 (armario do escritorio) feito: se ela
## pegou um livro la, e esse que a historia le (prompt
## nomeia, Y nao troca por cima da escolha dela); sem livro
## na mao, a pilha oferece as cores igual a antes. Ao
## concluir, registrar_leitura() do modulo K19 guarda
## historico/fita/tema do desenho/influencia placeholder e
## o livro da mao dorme na cabeceira. O efeito exato de
## cada genero continua decisao do Lukas — aqui o preto
## chama registrar_livro_preto() (K29) e os outros acalmam
## igual na base. Pular e suave: sem historia ele dorme
## assim mesmo e acorda um pouco mais pedindo atencao;
## dormiu sujo/sem escovar acorda pior (higiene/atencao),
## sem punicao dura nem game over. Historia lida rende
## noite calma e +energia amanha (mesma moeda do cafe).
##
## K28: X tira foto do celular (captura reduzida 320x180,
## flash + legenda de contexto: dia/hora/comodo/quem esta
## perto), O abre/fecha o album na HUD (grade de
## miniaturas com legenda, alimenta o domingo K38).
## Album guarda no save (arquivo em user://album/, teto
## 24 fotos, a mais velha sai). Foto com filho/gato vira
## momento bom do dia se ainda nao houver.
##
## K33: cesta de roupa suja no banheiro (pilha le a
## quantidade). Roupa dela e dele: a variante usada no
## dia vai pra cesta ao fechar o dia, a troca (guarda-
## roupa dela, quarto dele K10) pula variante suja e a
## antiga entra na cesta; se so restar roupa suja, a
## troca nao acontece e o aviso manda lavar. Lavar e
## canal T na cesta (15 s, compete com trabalho/tempo),
## limpa tudo de uma vez — sem passar/dobrar peca a peca
## e sem loja de roupa.

const HORA_BANHO := 1050.0    # 17:30, ritual comeca
const HORA_HISTORIA := 1140.0 # 19:00, junto do ritual K35
const DURACAO_BANHO := 14.0
const DURACAO_DENTES := 8.0
const DURACAO_HISTORIA := 20.0
const DURACAO_LAVAR := 15.0
const POS_BOX := Vector3(6.05, 0.0, -2.65)
const POS_PIA_BANHEIRO := Vector3(6.10, 0.0, -0.75)
const POS_CESTA := Vector3(7.02, 0.0, -1.50)
const MAX_FOTOS := 24
const FOTO_TAMANHO := Vector2i(320, 180)
# K19 (onda 4): cores/generos do armario; a pilha da mesa
# de cabeceira oferece os mesmos hoje (gancho)
const LIVROS := [
    {"cor": "azul", "genero": "conto de fadas",
     "rgb": Color(0.30, 0.50, 0.90)},
    {"cor": "amarelo", "genero": "aventura",
     "rgb": Color(0.95, 0.78, 0.22)},
    {"cor": "verde", "genero": "fantasia medieval",
     "rgb": Color(0.32, 0.62, 0.40)},
    {"cor": "vermelho", "genero": "religioso",
     "rgb": Color(0.78, 0.26, 0.26)},
    {"cor": "laranja", "genero": "didático",
     "rgb": Color(0.95, 0.55, 0.20)},
    {"cor": "roxo", "genero": "ficção científica",
     "rgb": Color(0.55, 0.38, 0.85)},
    {"cor": "ciano", "genero": "biologia (animais)",
     "rgb": Color(0.30, 0.78, 0.85)},
    {"cor": "rosa", "genero": "contos clássicos",
     "rgb": Color(0.92, 0.62, 0.72)},
    {"cor": "preto", "genero": "terror",
     "rgb": Color(0.10, 0.10, 0.12)}]

var _main
var _logica
# ritual da noite (K24/K18)
var _banho_hoje := false
var _dentes_hoje := false
var _historia_hoje := false
var _livro_indice := 0
var _historico_livros: Array = []  # cores lidas (save/K19)
var _dormiu_sujo := false      # pendencia p/ amanha
var _sem_historia := false     # pendencia leve p/ amanha
var _banhos_dia := 0
# cesta (K33): indices de variante suja dela/dele
var _sujas_mae: Array = []
var _sujas_filho: Array = []
var _ultima_roupa_mae := -1
var _ultima_roupa_filho := -1
var _lavagens := 0
# album (K28)
var _album: Array = []  # {dia,hora,legenda,caminho,textura}
var _album_painel: PanelContainer
var _album_grade: GridContainer
var _album_titulo: Label
var _flash: ColorRect
var _flash_t := 0.0
var _foto_cooldown := 0.0
var _fotografando := false
var _fotos_dia := 0
# props leves
var _cesta_pilha: Array = []
var _livro_aberto: Node3D
var _livro_capa: MeshInstance3D
var _pilha_livros: Node3D
var _espuma: Node3D
var _escova: Node3D
var _chuveiro_ligado_por_mim := false
var _poll_t := 0.0
var _vista_foto := ""


func setup(main, logica) -> void:
    _main = main
    _logica = logica
    _garantir_espelho_roupa()
    _construir_props()
    _construir_album()
    _sincronizar_roupas()
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot=onda3_"):
            call_deferred("preparar_foto",
                a.trim_prefix("--screenshot="))


# ---------- estado / dia ----------

## Campanha nova: ritual, cesta e album recomecam (as
## fotos antigas em user://album/ ficam no aparelho, o
## album da campanha e que zera).
func reiniciar_campanha() -> void:
    _banho_hoje = false
    _dentes_hoje = false
    _historia_hoje = false
    _livro_indice = 0
    _historico_livros.clear()
    _dormiu_sujo = false
    _sem_historia = false
    _sujas_mae.clear()
    _sujas_filho.clear()
    _lavagens = 0
    _album.clear()
    _fotos_dia = 0
    _sincronizar_roupas()
    _atualizar_cesta_visual()
    _fechar_album()


func ao_comecar_dia() -> void:
    _banho_hoje = false
    _dentes_hoje = false
    _historia_hoje = false
    _banhos_dia = 0
    _fotos_dia = 0
    # custo leve de pular o ritual ontem (K24/K18): acorda
    # pior, sem punicao dura; a leitura de ontem ja contou
    if _dormiu_sujo:
        _logica.filho_nec["higiene"] = clampf(
            float(_logica.filho_nec["higiene"]) + 25.0,
            0.0, 100.0)
        _logica.filho_nec["atencao"] = clampf(
            float(_logica.filho_nec["atencao"]) + 10.0,
            0.0, 100.0)
        _dormiu_sujo = false
    if _sem_historia:
        _logica.filho_nec["atencao"] = clampf(
            float(_logica.filho_nec["atencao"]) + 5.0,
            0.0, 100.0)
        _sem_historia = false
    _sincronizar_roupas()
    _atualizar_cesta_visual()


## Fechar o dia: a roupa usada hoje (dela e dele) vai pra
## cesta, e o que do ritual ficou por fazer vira o custo
## leve de amanha. Chamado pela logica antes da leitura.
func ao_fechar_dia() -> void:
    _por_na_cesta(_sujas_mae, _main._jogador.roupa_indice())
    _por_na_cesta(_sujas_filho, _main._filho.roupa_indice())
    _atualizar_cesta_visual()
    if _logica.hora_min >= HORA_HISTORIA:
        if filho_sujo() or not _dentes_hoje:
            _dormiu_sujo = true
        if not _historia_hoje:
            _sem_historia = true


func texto_leitura() -> String:
    var partes: Array = []
    if _historia_hoje:
        var livro: Dictionary = LIVROS[_livro_indice]
        partes.append("História na cama: livro %s (%s) — "
            % [livro["cor"], livro["genero"]]
            + "noite calma, amanhã rende um pouco mais")
    elif _logica.hora_min >= HORA_HISTORIA:
        partes.append("Sem história hoje — ele dormiu "
            + "assim mesmo (amanhã pede um pouco mais)")
    if _banho_hoje or _dentes_hoje:
        partes.append("Ritual da noite: %s%s" % [
            "banho ✓ " if _banho_hoje else "banho ✗ ",
            "· dentes ✓" if _dentes_hoje
                else "· dentes ✗ (acorda pior)"])
    elif _logica.hora_min >= HORA_HISTORIA:
        partes.append("Ritual da noite: pulado — dormiu "
            + "sujo, acorda pior (custo leve)")
    var cesta := total_cesta()
    if cesta > 0:
        partes.append("Cesta de roupa suja: %d peça(s) — "
            % cesta + "variantes acabam se não lavar (T "
            + "na cesta do banheiro)")
    if _fotos_dia > 0:
        partes.append("Fotos de hoje no álbum: %d (O abre)"
            % _fotos_dia)
    return "\n".join(partes)


## Linha curta pro celular a noite: o ritual que falta.
func texto_celular() -> String:
    if _logica.hora_min < HORA_BANHO \
            or _logica.estado != "dia":
        return ""
    var faltam: Array = []
    if not _banho_hoje:
        faltam.append("banho dele")
    if not _dentes_hoje:
        faltam.append("escovar os dentes")
    if not _historia_hoje:
        faltam.append("história na cama")
    if faltam.is_empty():
        return "Ritual da noite ✓ — pode deitar"
    return "Ritual da noite — falta: %s" % ", ".join(faltam)


func assinatura() -> String:
    return "%d%d%d|%d|%d" % [int(_banho_hoje),
        int(_dentes_hoje), int(_historia_hoje),
        total_cesta(), _album.size()]


# ---------- K24/K18: acoes do ritual (T) ----------

## Filho sujo de verdade: sujeira do K10 (brinquedos_roupa)
## ou higiene da logica alta. Banho resolve os dois.
func filho_sujo() -> bool:
    var mod = _brinquedos_roupa()
    if mod and mod.has_method("esta_sujo") \
            and mod.esta_sujo():
        return true
    return float(_logica.filho_nec.get("higiene", 0.0)) \
        >= 55.0


func _brinquedos_roupa():
    if _main._fase_a and _main._fase_a.has_method(
            "brinquedos_roupa"):
        return _main._fase_a.brinquedos_roupa()
    return null


func _perto(pos: Vector3, raio: float) -> bool:
    var d: Vector3 = _main._jogador.global_position - pos
    d.y = 0.0
    return d.length() <= raio


func _filho_perto(raio: float) -> bool:
    return not _main._filho.esta_dormindo() and _perto(
        _main._filho.global_position, raio)


func _pos_cama() -> Vector3:
    if _main._pecas.has("cama_casal") \
            and _main._pecas["cama_casal"]["colocada"]:
        return (_main._pecas["cama_casal"]["no"] as Node3D) \
            .global_position
    return Vector3(8.60, 0.0, -4.60)


## Acao T do ritual/cesta perto da ancora, ou {} longe.
## Prioridade na logica: depois de telefone/escolha/
## retorno e ANTES de colo generico/divida (senao o filho
## por perto sequestra o banho e a historia).
func acao_ritual() -> Dictionary:
    var hora: float = _logica.hora_min
    # K24: banho dele no box (sujo resolve; a noite, ritual)
    if _perto(POS_BOX, 1.45) and _filho_perto(2.4) \
            and (filho_sujo() or hora >= HORA_BANHO) \
            and not (_banho_hoje and not filho_sujo()):
        return {"tipo": "banho_filho",
            "duracao": DURACAO_BANHO,
            "rotulo": "T — dar banho nele%s (%.0f s)" % [
                " (está sujo)" if filho_sujo() else "",
                DURACAO_BANHO]}
    # K24: escovar os dentes na pia do banheiro
    if _perto(POS_PIA_BANHEIRO, 1.35) \
            and _filho_perto(2.2) and not _dentes_hoje \
            and (_banho_hoje or hora >= HORA_HISTORIA):
        return {"tipo": "dentes_filho",
            "duracao": DURACAO_DENTES,
            "rotulo": "T — escovar os dentes dele "
                + "(%.0f s)" % DURACAO_DENTES}
    # K18: historia na cama, escolhendo o livro (Y troca
    # a pilha; livro pego no escritorio K19 manda)
    if hora >= HORA_HISTORIA and not _historia_hoje \
            and _perto(_pos_cama(), 2.1) \
            and _filho_perto(3.0):
        var livro := _livro_da_historia()
        var antes := ""
        if not _banho_hoje or not _dentes_hoje:
            antes = " · antes: %s" % ", ".join(
                _faltam_ritual())
        var origem := " que você pegou no escritório" \
            if _livro_na_mao() else "; Y troca o livro"
        return {"tipo": "historia",
            "duracao": DURACAO_HISTORIA,
            "id": String(livro["cor"]),
            "rotulo": "T — ler história na cama (livro "
                + "%s · %s%s)%s" % [
                livro["cor"], livro["genero"], origem,
                antes]}
    # K33: lavar na cesta por ultimo (raio cruza box/pia:
    # banho/dentes/historia mandam no ritual)
    if _perto(POS_CESTA, 1.35):
        var n := total_cesta()
        if n > 0:
            return {"tipo": "lavar_roupa",
                "duracao": DURACAO_LAVAR,
                "rotulo": "T — lavar a roupa da cesta "
                    + "(%d peça(s), %.0f s)" % [n,
                    DURACAO_LAVAR]}
        return {"tipo": "info",
            "rotulo": "Cesta vazia — roupa suja dela e "
                + "dele cai aqui"}
    return {}


func _faltam_ritual() -> Array:
    var faltam: Array = []
    if not _banho_hoje:
        faltam.append("banho")
    if not _dentes_hoje:
        faltam.append("dentes")
    return faltam


## Modulo K19 (armario) via logica, sem preload cruzado.
func _livros():
    if _logica and _logica.has_method("modulo_livros"):
        return _logica.modulo_livros()
    return null


func _livro_na_mao() -> bool:
    var mod = _livros()
    return mod != null \
        and not mod.livro_na_mao().is_empty()


## Livro que a historia le: o da mao (K19) se houver,
## senao o selecionado da pilha da cabeceira.
func _livro_da_historia() -> Dictionary:
    var mod = _livros()
    if mod:
        var da_mao: Dictionary = mod.livro_na_mao()
        if not da_mao.is_empty():
            return da_mao
    return LIVROS[_livro_indice]


## Y junto da cama a noite troca o livro da pilha (o prompt
## avisa); com livro do escritorio na mao a escolha ja foi
## feita la, e fora disso o Y continua sendo chamar o filho.
func quer_trocar_livro() -> bool:
    return not _livro_na_mao() \
        and String(acao_ritual().get("tipo", "")) \
        == "historia"


func trocar_livro() -> void:
    _livro_indice = (_livro_indice + 1) % LIVROS.size()
    var livro: Dictionary = LIVROS[_livro_indice]
    _main._avisar("Livro da pilha: %s — %s (T lê, Y troca)"
        % [livro["cor"], livro["genero"]])
    _logica._atualizar_prompt_logica()


## Canal comecou: encena (ele no box/pia/cama, espuma,
## livro aberto, chuveiro ligado). Interromper desfaz no
## _process (poll do canal), sem punicao.
func ao_iniciar_canal(tipo: String) -> void:
    match tipo:
        "banho_filho":
            _main._filho.ir_para_ponto(
                Vector2(POS_BOX.x, -POS_BOX.z),
                Vector2(POS_BOX.x, -POS_BOX.z + 1.0))
            _main._filho.set_expressao(&"feliz")
            if _main._casa and not _main._casa.esta_ligado(
                    "banheiro_chuveiro"):
                _main._casa.alternar("banheiro_chuveiro",
                    true)
                _chuveiro_ligado_por_mim = true
            _espuma.visible = true
        "dentes_filho":
            _main._filho.ir_para_ponto(
                Vector2(POS_PIA_BANHEIRO.x + 0.35,
                    -POS_PIA_BANHEIRO.z),
                Vector2(POS_PIA_BANHEIRO.x,
                    -POS_PIA_BANHEIRO.z))
            _escova.visible = true
        "historia":
            var cama := _pos_cama()
            _main._filho.ir_para_ponto(
                Vector2(cama.x - 0.55, -cama.z - 0.85),
                Vector2(cama.x, -cama.z))
            _main._filho.set_expressao(&"feliz")
            _mostrar_livro_aberto(true)


func concluir_canal(tipo: String) -> void:
    match tipo:
        "banho_filho":
            _banho_hoje = true
            _banhos_dia += 1
            _logica.filho_nec["higiene"] = 8.0
            _limpar_sujeira_filho()
            _logica._registrar_feito("deu banho no filho")
            _main._filho.set_expressao(&"feliz")
            _main._avisar("Banho feito — limpinho. "
                + "Agora escovar os dentes (pia) e "
                + "história na cama")
        "dentes_filho":
            _dentes_hoje = true
            _logica.filho_nec["higiene"] = clampf(
                float(_logica.filho_nec["higiene"]) - 10.0,
                0.0, 100.0)
            _logica._registrar_feito(
                "escovou os dentes dele")
            _main._avisar("Dentes escovados — ritual "
                + "quase fechado: história na cama")
        "historia":
            _concluir_historia()
        "lavar_roupa":
            var n := total_cesta()
            _sujas_mae.clear()
            _sujas_filho.clear()
            _lavagens += 1
            _atualizar_cesta_visual()
            _logica.mae["higiene"] = clampf(
                float(_logica.mae["higiene"]) - 3.0,
                0.0, 100.0)
            _logica._registrar_feito(
                "lavou a roupa da cesta (%d)" % n)
            _main._avisar("Roupa lavada: %d peça(s) — "
                % n + "variantes dela e dele de volta "
                + "(sem passar/dobrar peça a peça)")
    _logica._atualizar_celular(true)


func _concluir_historia() -> void:
    _historia_hoje = true
    var livro := _livro_da_historia()
    for i in LIVROS.size():
        if String(LIVROS[i]["cor"]) == String(livro["cor"]):
            _livro_indice = i
    _historico_livros.append(String(livro["cor"]))
    var mod_livros = _livros()
    if mod_livros:
        # K19: historico/fita/desenho/influencia; livro da
        # mao dorme na cabeceira pra guardar amanha
        mod_livros.registrar_leitura(String(livro["cor"]))
    if String(livro["cor"]) == "preto":
        # gancho K19/K29: terror aumenta a chance do
        # pesadelo desta noite (ponte, sem decidir terror)
        _logica.registrar_livro_preto()
    _logica.filho_nec["sono"] = 15.0
    _logica.filho_nec["atencao"] = clampf(
        float(_logica.filho_nec["atencao"]) - 25.0,
        0.0, 100.0)
    if _logica.has_method("registrar_atencao_filho"):
        _logica.registrar_atencao_filho(25.0, "historia")  # K17
    _logica.filho_nec["tedio"] = clampf(
        float(_logica.filho_nec["tedio"]) - 20.0, 0.0, 100.0)
    _logica.mae["estresse"] = clampf(
        float(_logica.mae["estresse"]) - 6.0, 0.0, 100.0)
    # efeito no dia seguinte, mesma moeda do cafe (K37):
    # noite calma rende energia amanha
    _logica._energia_amanha_delta += 4.0
    _logica._registrar_feito("leu história na cama "
        + "(livro %s)" % livro["cor"])
    if _logica.momento_bom == "":
        _logica.momento_bom = "a história do livro %s na cama" \
            % livro["cor"]
    if _main._pecas["cama_casal"]["colocada"]:
        var cama: Dictionary = _main._pecas["cama_casal"]
        _logica._filho_dorme_ate_min = 9999.0
        _main._filho.ir_dormir(
            (cama["no"] as Node3D).global_position,
            float(cama["yaw"]))
    _main._avisar("História lida (livro %s · %s) — ele "
        % [livro["cor"], livro["genero"]]
        + "dorme calmo e amanhã rende um pouco mais")


## Sujo do K10 resolve no banho: limpa a sujeira do modulo
## brinquedos_roupa (API limpar_sujeira se existir; senao
## zera o estado dele — gancho documentado p/ o agente A).
func _limpar_sujeira_filho() -> void:
    var mod = _brinquedos_roupa()
    if mod:
        if mod.has_method("limpar_sujeira"):
            mod.limpar_sujeira()
        elif mod.has_method("consumir_roupa_suja_cesta"):
            mod.set("_sujeira", 0.0)
            mod.set("_sujeira_fonte", "")
    if _main._filho.has_method("definir_sujeira_roupa"):
        _main._filho.definir_sujeira_roupa(0.0)


# ---------- K33: cesta e variantes ----------

func total_cesta() -> int:
    return _sujas_mae.size() + _sujas_filho.size()


func _por_na_cesta(lista: Array, indice: int) -> void:
    if indice >= 0 and indice not in lista:
        lista.append(indice)


func _sincronizar_roupas() -> void:
    _ultima_roupa_mae = _main._jogador.roupa_indice()
    _ultima_roupa_filho = _main._filho.roupa_indice()


## Espelho x troca de roupa (2026-12-28, Lukas: a copia
## espelhada da mae ficava com a textura inicial). Causa: o
## material de roupa da mae nasce SEM resource_name (o do
## filho nasce "Corpo"); a copia do espelho (pedidos_filhas)
## classifica a surface pelo resource_name do override, entao
## a roupa dela caia em modo 0 (cor de vertice = mostarda
## inicial) e a sincronizacao de modo/cor nunca alcancava
## ela. Aqui, sem tocar player/pedidos: nomeia o material
## fonte cedo (copia nova ja nasce certa) e repara copia ja
## criada (meta "" + chave mae so pode ser a surface Roupa;
## cabelo/pele tem nome proprio). Depois disso a
## sincronizacao existente do espelho acompanha a troca,
## sem render target e so com o espelho visivel, como era.
var _espelho_reparado := {}

func _garantir_espelho_roupa() -> void:
    if _main == null:
        return
    var jogador = _main.get("_jogador")
    if jogador and jogador.has_method("material_roupa"):
        var mat: ShaderMaterial = jogador.material_roupa()
        if mat and mat.resource_name == "":
            mat.resource_name = "Roupa"
    var pedidos = _main.get("_pedidos")
    if pedidos == null:
        return
    var copias: Dictionary = pedidos.get("_copias")
    if copias == null:
        return
    for id_copia in copias:
        if _espelho_reparado.has(id_copia):
            continue
        var raiz: Node = copias[id_copia].get("raiz")
        if raiz == null:
            continue
        var chave := String(id_copia).get_slice(":", 1)
        var pilha: Array = [raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D:
                var mi := no as MeshInstance3D
                if mi.mesh:
                    for s in mi.mesh.get_surface_count():
                        var m := mi.get_surface_override_material(s) \
                            as ShaderMaterial
                        if m == null:
                            continue
                        if String(m.get_meta("reflexo_surface",
                                "")) == "":
                            m.set_meta("reflexo_surface",
                                "Roupa" if chave == "mae"
                                else "Corpo")
                            m.set_shader_parameter("modo",
                                2 if chave == "mae" else 3)
            pilha.append_array(no.get_children())
        _espelho_reparado[id_copia] = true


## Bloqueador da crianca (2026-12-28, Lukas): durante a
## semana ela nao sai de casa com o filho no colo (lixo/
## parquinho fora de hora); ao tentar cruzar a faixa da
## porta de entrada, fala a frase exata e volta pra sala.
## Sabado a pracinha (K8/K9) continua livre; colo dentro de
## casa intacto. Decisao pura p/ check isolado.
const FALA_BLOQUEIO := "estou ocupada agora, não posso fazer isso"
var _bloqueio_cooldown := 0.0

static func deve_bloquear_saida(no_colo: bool,
        eh_sabado: bool, pos: Vector3) -> bool:
    if not no_colo or eh_sabado:
        return false
    var planta_y := -pos.z
    return pos.x < 0.30 and planta_y > 0.30 \
        and planta_y < 1.80

func _bloquear_saida_com_filho(delta: float) -> void:
    if _bloqueio_cooldown > 0.0:
        _bloqueio_cooldown -= delta
    if _main == null or _logica == null \
            or _bloqueio_cooldown > 0.0:
        return
    if not _logica.has_method("no_colo") \
            or not _logica.no_colo():
        return
    var sabado: bool = _logica.semana_rotina != null \
        and _logica.semana_rotina.eh_sabado(int(_logica.dia))
    var jogador = _main._jogador
    if not deve_bloquear_saida(true, sabado,
            jogador.global_position):
        return
    _bloqueio_cooldown = 2.5
    # volta pra sala (noroeste dela, fora da faixa da porta
    # e do sofa) olhando pra dentro de casa
    jogador.ir_para(Vector3(0.45, 0.05, -2.95),
        Vector3(2.3, 1.2, -1.8))
    var fase_a = _main.get("_fase_a")
    if fase_a and fase_a.has_method("mostrar_fala"):
        fase_a.mostrar_fala(jogador, FALA_BLOQUEIO, 3.5, 1.95)
    else:
        _main._avisar(FALA_BLOQUEIO)


## Poll das trocas (guarda-roupa dela, quarto dele): a
## antiga vai pra cesta, variante suja e pulada e, se so
## restar suja, a troca volta atras com aviso. Sem tocar
## casa/pedidos/filho — so le e corrige o indice.
func _poll_roupas() -> void:
    _garantir_espelho_roupa()
    if not _logica.ativo or _logica.estado not in [
            "dia", "abertura"]:
        _sincronizar_roupas()
        return
    # pendentes do K10 ja sao a variante antiga (indice
    # abaixo); consome p/ o contador deles nao duplicar
    var mod = _brinquedos_roupa()
    if mod and mod.has_method("consumir_roupa_suja_cesta") \
            and mod.roupas_sujas_pendentes() > 0:
        mod.consumir_roupa_suja_cesta()
    var atual_mae: int = _main._jogador.roupa_indice()
    if atual_mae != _ultima_roupa_mae:
        _ultima_roupa_mae = _corrigir_troca(
            _main._jogador, _sujas_mae,
            _ultima_roupa_mae, atual_mae, "dela")
    var atual_filho: int = _main._filho.roupa_indice()
    if atual_filho != _ultima_roupa_filho:
        _ultima_roupa_filho = _corrigir_troca(
            _main._filho, _sujas_filho,
            _ultima_roupa_filho, atual_filho, "dele")


func _corrigir_troca(quem, sujas: Array, antiga: int,
        nova: int, dono: String) -> int:
    var total: int = quem.ROUPAS.size()
    if nova not in sujas:
        _por_na_cesta(sujas, antiga)
        _atualizar_cesta_visual()
        return nova
    # variante pedida esta na cesta: pula pra proxima limpa
    for passo in range(1, total + 1):
        var cand := (nova + passo) % total
        if cand != antiga and cand not in sujas:
            quem.trocar_roupa(cand)
            _por_na_cesta(sujas, antiga)
            _atualizar_cesta_visual()
            _main._avisar("Essa roupa %s está na cesta "
                % dono + "suja — pulou pra uma limpa")
            return cand
    # acabaram as limpas: volta pra que estava vestindo
    quem.trocar_roupa(antiga)
    _main._avisar("Sem roupa limpa %s — a cesta está "
        % dono + "cheia: lavar no banheiro (T na cesta)")
    return antiga


# ---------- K28: foto e album ----------

func tirar_foto() -> void:
    if _fotografando or _foto_cooldown > 0.0:
        return
    if _album_painel.visible:
        _fechar_album()
        return
    _fotografando = true
    _foto_cooldown = 1.5
    _flash_t = 0.22
    _flash.visible = true
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    var img: Image = null
    var textura_vp := get_viewport().get_texture()
    if textura_vp:
        img = textura_vp.get_image()
    if img == null or img.get_width() == 0:
        img = _imagem_placeholder()
    img.resize(FOTO_TAMANHO.x, FOTO_TAMANHO.y,
        Image.INTERPOLATE_BILINEAR)
    var legenda := _legenda_foto()
    var caminho := "user://album/foto-dia%d-%s-%d.png" % [
        _logica.dia,
        _logica.hora_texto().replace(":", ""),
        _album.size() + _fotos_dia]
    DirAccess.make_dir_recursive_absolute(
        ProjectSettings.globalize_path("user://album"))
    img.save_png(caminho)
    _album.append({"dia": _logica.dia,
        "hora": _logica.hora_texto(), "legenda": legenda,
        "caminho": caminho,
        "textura": ImageTexture.create_from_image(img)})
    while _album.size() > MAX_FOTOS:
        var velha: Dictionary = _album.pop_front()
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(
                String(velha["caminho"])))
    _fotos_dia += 1
    if _logica.momento_bom == "" and (
            _perto(_main._filho.global_position, 3.0)
            or _perto(_main._gato.global_position, 3.0)):
        _logica.momento_bom = "uma foto guardada no álbum"
    _main._avisar("Foto guardada no álbum (O abre) — %s"
        % legenda)
    _fotografando = false
    _logica._atualizar_celular(true)


func _legenda_foto() -> String:
    var comodo: String = _logica._comodo_da_pos(
        _main._jogador.global_position)
    var quem := ""
    var canal_tipo := String(_logica._canal.get("tipo", ""))
    if canal_tipo == "historia":
        quem = "história na cama"
    elif canal_tipo == "banho_filho":
        quem = "banho dele"
    elif _main._filho.esta_dormindo():
        quem = "ele dormindo"
    elif _perto(_main._filho.global_position, 2.5):
        quem = "com o filho"
    if _perto(_main._gato.global_position, 2.5):
        quem += " e o gato" if quem != "" else "o gato"
    if quem == "":
        quem = comodo
    var chuva := ""
    if _logica._onda2 and _logica._onda2.chuva_ativa():
        chuva = " · chuva lá fora"
    return "Dia %d · %s · %s%s" % [_logica.dia,
        _logica.hora_texto(), quem, chuva]


func _imagem_placeholder() -> Image:
    # captura indisponivel (headless): cartao da hora/comodo
    var img := Image.create(FOTO_TAMANHO.x, FOTO_TAMANHO.y,
        false, Image.FORMAT_RGB8)
    var noite: bool = _logica.hora_min >= 1140.0
    img.fill(Color(0.16, 0.14, 0.30) if noite
        else Color(0.55, 0.72, 0.92))
    img.fill_rect(Rect2i(0, 130, 320, 50),
        Color(0.35, 0.28, 0.20))
    img.fill_rect(Rect2i(230, 24, 52, 52),
        Color(0.96, 0.90, 0.70))
    return img


func alternar_album() -> void:
    if _album_painel.visible:
        _fechar_album()
    else:
        _reconstruir_album()
        _album_painel.visible = true


func _fechar_album() -> void:
    if _album_painel:
        _album_painel.visible = false


func album_aberto() -> bool:
    return _album_painel != null and _album_painel.visible


func fotos_album() -> int:
    return _album.size()


## K38: legendas das fotos tiradas entre `inicio` e `fim`
## (dias da campanha, inclusivos), na ordem do album. So
## leitura do que o K28 ja guarda (dia/legenda); o album
## visual continua no O, sem painel novo.
func fotos_da_semana(inicio: int, fim: int) -> Array:
    var legendas: Array = []
    for foto in _album:
        var dia_foto := int(foto.get("dia", 0))
        if dia_foto >= inicio and dia_foto <= fim:
            legendas.append(String(foto.get("legenda", "")))
    return legendas


func _reconstruir_album() -> void:
    for filho in _album_grade.get_children():
        filho.queue_free()
    _album_titulo.text = "Álbum dos dias — %d foto(s) · " \
        % _album.size() + "O fecha · X fotografa"
    if _album.is_empty():
        var vazio := Label.new()
        vazio.text = "Nenhuma foto ainda — X guarda o momento"
        vazio.add_theme_font_size_override("font_size", 15)
        _album_grade.add_child(vazio)
        return
    for foto in _album:
        var caixa := VBoxContainer.new()
        caixa.add_theme_constant_override("separation", 2)
        var mini := TextureRect.new()
        mini.texture = foto["textura"]
        mini.custom_minimum_size = Vector2(168, 94)
        mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        caixa.add_child(mini)
        var rotulo := Label.new()
        rotulo.text = String(foto["legenda"])
        rotulo.add_theme_font_size_override("font_size", 12)
        rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        rotulo.custom_minimum_size = Vector2(168, 0)
        caixa.add_child(rotulo)
        _album_grade.add_child(caixa)


# ---------- props / UI ----------

func _mat(cor: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = 0.85
    return m


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3,
        cor: Color) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    no.mesh = malha
    no.material_override = _mat(cor)
    no.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    pai.add_child(no)
    return no


func _construir_props() -> void:
    # cesta no banheiro: corpo + borda + pilha que le a
    # quantidade + rotulo (<= ~150 tris)
    var cesta := Node3D.new()
    cesta.name = "CestaRoupaSujaK33"
    cesta.position = POS_CESTA
    add_child(cesta)
    var corpo := MeshInstance3D.new()
    var cilindro := CylinderMesh.new()
    cilindro.top_radius = 0.26
    cilindro.bottom_radius = 0.20
    cilindro.height = 0.42
    cilindro.radial_segments = 10
    corpo.mesh = cilindro
    corpo.material_override = _mat(Color(0.72, 0.60, 0.44))
    corpo.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    corpo.position = Vector3(0.0, 0.21, 0.0)
    cesta.add_child(corpo)
    var borda := MeshInstance3D.new()
    var aro := TorusMesh.new()
    aro.inner_radius = 0.235
    aro.outer_radius = 0.27
    aro.rings = 10
    aro.ring_segments = 6
    borda.mesh = aro
    borda.material_override = _mat(Color(0.55, 0.42, 0.30))
    borda.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    borda.position = Vector3(0.0, 0.43, 0.0)
    cesta.add_child(borda)
    var cores_pilha := [Color(0.84, 0.57, 0.17),
        Color(0.48, 0.30, 0.72), Color(0.25, 0.45, 0.80),
        Color(0.92, 0.62, 0.70), Color(0.30, 0.62, 0.42),
        Color(0.78, 0.25, 0.28), Color(0.94, 0.88, 0.76),
        Color(0.35, 0.78, 0.85)]
    for i in cores_pilha.size():
        var peca := _caixa(cesta,
            Vector3(sin(i * 2.4) * 0.08,
                0.40 + i * 0.045, cos(i * 1.9) * 0.08),
            Vector3(0.34, 0.07, 0.28), cores_pilha[i])
        peca.rotation.y = i * 0.6
        peca.visible = false
        _cesta_pilha.append(peca)
    # Ajuste 1: sem rotulo flutuando sobre a cesta; a pilha
    # de roupa le a quantidade e o prompt nomeia.
    # pilha de livros da mesa de cabeceira (gancho K19):
    # 3 livros coloridos ao lado da cama, segue a cama
    _pilha_livros = Node3D.new()
    _pilha_livros.name = "PilhaLivrosK18"
    add_child(_pilha_livros)
    for i in 3:
        var livro: Dictionary = LIVROS[i]
        _caixa(_pilha_livros, Vector3(0.0, 0.03 + i * 0.055,
            0.0), Vector3(0.26, 0.05, 0.19),
            livro["rgb"]).rotation.y = i * 0.35
    # livro aberto da historia (capa = cor escolhida)
    _livro_aberto = Node3D.new()
    _livro_aberto.name = "LivroAbertoK18"
    _livro_aberto.visible = false
    add_child(_livro_aberto)
    _livro_capa = _caixa(_livro_aberto, Vector3.ZERO,
        Vector3(0.44, 0.02, 0.30), LIVROS[0]["rgb"])
    var pagina_e := _caixa(_livro_aberto,
        Vector3(-0.105, 0.025, 0.0),
        Vector3(0.20, 0.012, 0.27), Color(0.97, 0.95, 0.90))
    pagina_e.rotation.z = 0.10
    var pagina_d := _caixa(_livro_aberto,
        Vector3(0.105, 0.025, 0.0),
        Vector3(0.20, 0.012, 0.27), Color(0.97, 0.95, 0.90))
    pagina_d.rotation.z = -0.10
    # espuma do banho (esferas leves sobre a cabeca dele)
    _espuma = Node3D.new()
    _espuma.name = "EspumaBanhoK24"
    _espuma.visible = false
    add_child(_espuma)
    for i in 6:
        var bolha := MeshInstance3D.new()
        var esfera := SphereMesh.new()
        esfera.radius = 0.055
        esfera.height = 0.11
        esfera.radial_segments = 8
        esfera.rings = 4
        bolha.mesh = esfera
        bolha.material_override = _mat(Color(0.97, 0.98, 1.0))
        bolha.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        bolha.position = Vector3(sin(i * 2.1) * 0.11,
            (i % 3) * 0.05, cos(i * 1.7) * 0.11)
        _espuma.add_child(bolha)
    # escova de dentes na pia do banheiro
    _escova = Node3D.new()
    _escova.name = "EscovaDentesK24"
    _escova.position = POS_PIA_BANHEIRO \
        + Vector3(0.28, 0.92, 0.10)
    add_child(_escova)
    _caixa(_escova, Vector3.ZERO, Vector3(0.025, 0.02, 0.17),
        Color(0.30, 0.70, 0.95))
    _caixa(_escova, Vector3(0.0, 0.018, -0.075),
        Vector3(0.03, 0.025, 0.05), Color(0.97, 0.98, 1.0))


func _construir_album() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 5
    add_child(camada)
    _flash = ColorRect.new()
    _flash.set_anchors_preset(Control.PRESET_FULL_RECT)
    _flash.color = Color(1, 1, 1, 0.85)
    _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _flash.visible = false
    camada.add_child(_flash)
    _album_painel = PanelContainer.new()
    _album_painel.set_anchors_preset(Control.PRESET_CENTER)
    _album_painel.position = Vector2(-300, -250)
    _album_painel.size = Vector2(600, 500)
    _album_painel.visible = false
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.13, 0.11, 0.20, 0.97)
    estilo.border_color = Color(0.62, 0.42, 0.90)
    estilo.set_border_width_all(3)
    estilo.set_corner_radius_all(18)
    estilo.set_content_margin_all(18)
    _album_painel.add_theme_stylebox_override("panel", estilo)
    camada.add_child(_album_painel)
    var caixa := VBoxContainer.new()
    caixa.add_theme_constant_override("separation", 8)
    _album_painel.add_child(caixa)
    _album_titulo = Label.new()
    _album_titulo.add_theme_font_size_override("font_size", 18)
    _album_titulo.add_theme_color_override("font_color",
        Color(0.96, 0.94, 1.0))
    caixa.add_child(_album_titulo)
    var rolagem := ScrollContainer.new()
    rolagem.horizontal_scroll_mode = \
        ScrollContainer.SCROLL_MODE_DISABLED
    rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
    caixa.add_child(rolagem)
    _album_grade = GridContainer.new()
    _album_grade.columns = 3
    _album_grade.add_theme_constant_override(
        "h_separation", 10)
    _album_grade.add_theme_constant_override(
        "v_separation", 10)
    rolagem.add_child(_album_grade)


func _atualizar_cesta_visual() -> void:
    var n := total_cesta()
    for i in _cesta_pilha.size():
        (_cesta_pilha[i] as MeshInstance3D).visible = i < n


func _mostrar_livro_aberto(mostrar: bool) -> void:
    _livro_aberto.visible = mostrar
    if mostrar:
        _livro_capa.material_override = _mat(
            _livro_da_historia()["rgb"])


func desativar() -> void:
    _fechar_album()
    _flash.visible = false
    _espuma.visible = false
    _mostrar_livro_aberto(false)


func medidas() -> Dictionary:
    # cesta ~120 + pilha/livro ~60 + espuma/escova ~90 tris
    return {"tris_props": 270, "cesta": total_cesta(),
        "fotos": _album.size(),
        "livros_lidos": _historico_livros.size()}


# ---------- save ----------

func estado_save() -> Dictionary:
    var fotos: Array = []
    for foto in _album:
        fotos.append({"dia": foto["dia"],
            "hora": foto["hora"],
            "legenda": foto["legenda"],
            "caminho": foto["caminho"]})
    return {"banho_hoje": _banho_hoje,
        "dentes_hoje": _dentes_hoje,
        "historia_hoje": _historia_hoje,
        "livro_indice": _livro_indice,
        "historico_livros": _historico_livros.duplicate(),
        "dormiu_sujo": _dormiu_sujo,
        "sem_historia": _sem_historia,
        "sujas_mae": _sujas_mae.duplicate(),
        "sujas_filho": _sujas_filho.duplicate(),
        "lavagens": _lavagens, "album": fotos,
        "fotos_dia": _fotos_dia}


func aplicar_estado_save(dados: Dictionary) -> void:
    _banho_hoje = bool(dados.get("banho_hoje", false))
    _dentes_hoje = bool(dados.get("dentes_hoje", false))
    _historia_hoje = bool(dados.get("historia_hoje", false))
    _livro_indice = clampi(int(dados.get("livro_indice", 0)),
        0, LIVROS.size() - 1)
    _historico_livros = (dados.get("historico_livros", [])
        as Array).duplicate()
    _dormiu_sujo = bool(dados.get("dormiu_sujo", false))
    _sem_historia = bool(dados.get("sem_historia", false))
    _sujas_mae = (dados.get("sujas_mae", []) as Array) \
        .duplicate()
    _sujas_filho = (dados.get("sujas_filho", []) as Array) \
        .duplicate()
    _lavagens = int(dados.get("lavagens", 0))
    _fotos_dia = int(dados.get("fotos_dia", 0))
    _album.clear()
    for salvo in dados.get("album", []):
        var caminho := String(salvo.get("caminho", ""))
        var img: Image = null
        if caminho != "" and FileAccess.file_exists(caminho):
            img = Image.load_from_file(caminho)
        if img == null or img.get_width() == 0:
            img = _imagem_placeholder()
        _album.append({"dia": int(salvo.get("dia", 1)),
            "hora": String(salvo.get("hora", "")),
            "legenda": String(salvo.get("legenda", "")),
            "caminho": caminho,
            "textura": ImageTexture.create_from_image(img)})
    _sincronizar_roupas()
    _atualizar_cesta_visual()
    _fechar_album()


# ---------- processo ----------

func _process(delta: float) -> void:
    _bloquear_saida_com_filho(delta)
    if _flash_t > 0.0:
        _flash_t -= delta
        if _flash_t <= 0.0:
            _flash.visible = false
    if _foto_cooldown > 0.0:
        _foto_cooldown -= delta
    # pilha de livros acompanha a cama (mesa de cabeceira)
    if _pilha_livros:
        _pilha_livros.global_position = _pos_cama() \
            + Vector3(0.95, 0.52, -0.55)
    # visuais do canal acompanham e somem se interromper
    var canal_tipo := ""
    if _logica and not _logica._canal.is_empty():
        canal_tipo = String(_logica._canal.get("tipo", ""))
    # ele fica na ancora durante o ritual (a ronda dele
    # nao rouba o banho/dentes/historia no meio do canal)
    if canal_tipo in ["banho_filho", "dentes_filho",
            "historia"] and _vista_foto == "":
        var ancora := POS_BOX if canal_tipo == "banho_filho" \
            else POS_PIA_BANHEIRO + Vector3(0.35, 0.0, 0.0) \
            if canal_tipo == "dentes_filho" \
            else _pos_cama() + Vector3(-0.55, 0.0, 0.85)
        ancora.y = 0.02
        _main._filho.global_position = ancora
        _main._filho.velocity = Vector3.ZERO
    if canal_tipo == "banho_filho":
        _espuma.visible = true
        _espuma.global_position = \
            _main._filho.global_position \
            + Vector3(0.0, 1.12, 0.0)
    elif _espuma.visible:
        _espuma.visible = false
        if _chuveiro_ligado_por_mim and _main._casa \
                and _main._casa.esta_ligado(
                    "banheiro_chuveiro"):
            _main._casa.alternar("banheiro_chuveiro", true)
        _chuveiro_ligado_por_mim = false
    if canal_tipo == "historia":
        _mostrar_livro_aberto(true)
        var frente: Vector3 = \
            -_main._jogador.global_transform.basis.z
        frente.y = 0.0
        _livro_aberto.global_position = \
            _main._jogador.global_position \
            + frente.normalized() * 0.42 \
            + Vector3(0.0, 0.95, 0.0)
        _livro_aberto.rotation.y = _main._jogador.rotation.y
        _livro_aberto.rotation.x = -0.45
    elif _livro_aberto.visible and _vista_foto == "":
        _mostrar_livro_aberto(false)
    if _vista_foto != "":
        if _main._legenda:
            _main._legenda.visible = false
        if _main._prompt and _vista_foto not in [
                "onda3_historia", "onda3_banho",
                "onda3_cesta"]:
            _main._prompt.visible = false
    _poll_t += delta
    if _poll_t < 0.25:
        return
    _poll_t = 0.0
    _poll_roupas()


# ---------- fotos onda 3 (encenacao, sem editar main) ----------

func _comecar_foto(hora: float) -> void:
    _logica.dia = 1
    _logica.saldo = _logica.SALDO_INICIAL \
        - _logica.DESPESAS_MES
    reiniciar_campanha()
    _logica._comecar_dia(false)
    _logica.hora_min = hora
    _logica.expectativas.clear()
    _logica._limpar_dividas_teste()
    _main._deitada_em = ""
    _main._jogador.definir_deitada(false)
    (_main._jogador.get_node("Colisao")
        as CollisionShape3D).disabled = false
    if _main._filho.esta_dormindo():
        _main._filho.acordar()
    _main._filho.definir_ativo(false)
    _main._gato.definir_ativo(false)


func preparar_foto(vista: String) -> void:
    _vista_foto = vista
    var jogador = _main._jogador
    for hud in [_main._ajuda, _main._legenda, _main._titulo]:
        if hud:
            hud.visible = false
    _main._montar_layout_video()
    match vista:
        "onda3_historia":
            _comecar_foto(1185.0)  # 19:45
            _banho_hoje = true
            _dentes_hoje = true
            _livro_indice = 0
            var cama := _pos_cama()
            _main._alternar_porta("quarto_principal")
            jogador.definir_visao(true, true)
            jogador.ir_para(cama + Vector3(-1.35, 0.05, 0.75),
                cama + Vector3(-0.2, 0.70, -0.2))
            jogador.braco.spring_length = 3.4
            _main._filho.ir_para_ponto(
                Vector2(cama.x - 0.55, -cama.z - 0.85),
                Vector2(cama.x - 1.55, -cama.z - 1.35))
            _main._filho.set_expressao(&"feliz")
            _logica._iniciar_canal("historia",
                "lendo história na cama (livro azul)",
                DURACAO_HISTORIA, "azul")
            ao_iniciar_canal("historia")
            _main._fase_a.definir_celular_visivel(false)
        "onda3_banho":
            _comecar_foto(1125.0)  # 18:45
            _main._alternar_porta("banheiro")
            _logica.filho_nec["higiene"] = 70.0
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(6.05, 0.05, -1.55),
                Vector3(6.05, 0.75, -2.65))
            jogador.braco.spring_length = 3.0
            _logica._iniciar_canal("banho_filho",
                "dando banho nele", DURACAO_BANHO)
            ao_iniciar_canal("banho_filho")
            _main._fase_a.definir_celular_visivel(false)
        "onda3_album":
            _comecar_foto(1185.0)
            # album com 3 momentos guardados (capturas
            # reduzidas geradas p/ a foto; no jogo e o X)
            for dados in [[1, "08:10", "Dia 1 · 08:10 · "
                    + "com o filho"],
                    [1, "19:45", "Dia 1 · 19:45 · história "
                    + "na cama"],
                    [2, "18:45", "Dia 2 · 18:45 · banho "
                    + "dele"]]:
                _album.append({"dia": dados[0],
                    "hora": dados[1], "legenda": dados[2],
                    "caminho": "",
                    "textura": ImageTexture
                        .create_from_image(
                            _imagem_placeholder())})
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(2.20, 0.05, -1.60),
                Vector3(3.60, 0.90, -2.80))
            _main._filho.ir_para_ponto(Vector2(3.10, 2.70),
                Vector2(2.20, 1.60))
            alternar_album()
            _main._fase_a.definir_celular_visivel(false)
        "onda3_cesta":
            _comecar_foto(600.0)
            _sujas_mae = [0, 2, 4]
            _sujas_filho = [1, 3]
            _atualizar_cesta_visual()
            _main._alternar_porta("banheiro")
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(6.30, 0.05, -0.70),
                POS_CESTA + Vector3(0.0, 0.40, 0.0))
            _main._filho.ir_para_ponto(Vector2(5.85, 0.85),
                Vector2(7.02, 1.50))
            _logica._atualizar_prompt_logica()
            _main._fase_a.definir_celular_visivel(false)
    if _main._legenda:
        _main._legenda.visible = false
    if _main._prompt and vista not in ["onda3_historia",
            "onda3_banho", "onda3_cesta"]:
        _main._prompt.visible = false
    _logica._atualizar_prompt_logica()
