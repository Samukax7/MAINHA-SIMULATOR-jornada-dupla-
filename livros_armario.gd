extends Node3D
## K19 (Lista 3, onda 4) — armario de livros no escritorio,
## por cor. Modulo proprio, filho da logica_dia (mesmo padrao
## do ritual K18/K24/K28/K33): a logica cria e chama os
## ganchos cirurgicos documentados la; a historia K18 le o
## livro da mao daqui. Nao toca main/casa/tv/filho/gato: o
## desenho K23 entra pela API que ja existe
## (definir_tema_livro) e o pesadelo K29 pelo gancho que ja
## existia (registrar_livro_preto, chamado pelo K18).
##
## O objeto: armario fixo na parede oeste do escritorio
## (quarto 2; mesa/PC ao sul, planta no canto sudeste,
## prateleira fixa no nordeste, porta ao norte — parede
## oeste era a livre), com colisao propria. Nove livros de
## lombada colorida numa prateleira aberta; embaixo portas
## fechadas, em cima caixas de arquivo. Historico le no
## objeto, sem HUD nova: livro ja lido ganha fita dourada
## na lombada, o selecionado fica puxado pra fora e o que
## esta fora deixa buraco na fileira.
##
## Fluxo (teclas que ja existem): perto do armario, Y troca
## a cor selecionada e T pega (canal curto, interrompivel);
## o livro na mao le na frente dela. A noite, o livro da
## mao e o da historia na cama (K18, prompt nomeia); sem
## livro na mao, a pilha da cabeceira continua valendo
## igual a antes do K19 — pegar no escritorio e o caminho
## de escolher, nao uma trava nova no ritual. Depois de
## ler, o livro fica na mesa de cabeceira; T perto da cama
## pega de volta e T no armario guarda. Um livro fora por
## vez (falhar suave: nada de inventario de livros).
##
## Influencia: DESENHO INICIAL AJUSTAVEL, nao canone — o
## efeito exato de cada genero e decisao do Lukas. Aqui so
## ganchos que ja existem, em magnitude pequena: tema do
## proximo desenho na geladeira (K23), preto aumentando a
## chance do pesadelo (K29, ja existia) e um empurraozinho
## de atencao/tedio/estresse na manha seguinte. Nada de
## texto explicativo do efeito: le no desenho, no corpo
## dele e na fita da lombada. Tabela INFLUENCIA abaixo e o
## unico lugar pra ajustar quando o Lukas decidir.

const LivroReceitas := preload("res://livro_receitas.gd")
const POS_ARMARIO := Vector3(7.73, 0.0, -1.60)
const DURACAO_PEGAR := 2.0
const DURACAO_GUARDAR := 2.0
# Mesmas cores/generos do K18 (historia_banho_foto_roupa.
# LIVROS); o check K19 confere que as duas listas casam.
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
# Placeholder ajustavel (ver cabecalho): tema do desenho
# K23 + delta na manha seguinte (filho_nec/mae). Preto sem
# tema: o efeito dele e o pesadelo K29 que ja existia.
const INFLUENCIA := {
    "azul": {"tema": "familia", "atencao": -6.0},
    "amarelo": {"tema": "taxi", "tedio": -8.0},
    "verde": {"tema": "arvore", "tedio": -5.0},
    "vermelho": {"tema": "casa", "estresse_mae": -4.0},
    "laranja": {"tema": "bolo", "tedio": -4.0,
        "atencao": -2.0},
    "roxo": {"tema": "foguete", "tedio": -6.0},
    "ciano": {"tema": "peixe", "atencao": -4.0},
    "rosa": {"tema": "gato", "atencao": -5.0},
    "preto": {"tema": "", "atencao": 4.0}}

var _main
var _logica
var _livro_receitas
var _selecionado := 0
var _fora_cor := ""      # cor fora do armario ("" = nenhum)
var _fora_local := ""    # "mao" / "cabeceira"
var _contagem := {}      # cor -> vezes lido (historico)
var _ultima_cor := ""
var _ultimo_dia := -1
var _influencia_pendente := ""  # cor p/ manha seguinte
var _livro_hoje := ""
# visuais
var _livros_no: Array = []   # Node3D por livro na prateleira
var _fitas_no: Array = []
var _mao_no: Node3D
var _mao_capa: MeshInstance3D
var _cabeceira_no: Node3D
var _cabeceira_capa: MeshInstance3D
var _mats_cor: Array = []
var _vista_foto := ""


func setup(main, logica) -> void:
    _main = main
    _logica = logica
    # Lista 6 C4: livro de receitas ao lado deste armario
    # (filho daqui pra nao pedir fiacao nova no logica)
    _livro_receitas = LivroReceitas.new()
    _livro_receitas.name = "LivroReceitas"
    add_child(_livro_receitas)
    _livro_receitas.setup(main)
    _construir_armario()
    _atualizar_visual()
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot=k19_"):
            call_deferred("preparar_foto",
                a.trim_prefix("--screenshot="))


# ---------- estado / dia ----------

func reiniciar_campanha() -> void:
    _selecionado = 0
    _fora_cor = ""
    _fora_local = ""
    _contagem.clear()
    _ultima_cor = ""
    _ultimo_dia = -1
    _influencia_pendente = ""
    _livro_hoje = ""
    _atualizar_visual()


## Manha seguinte: aplica o empurraozinho do livro de ontem
## (placeholder, ver INFLUENCIA) depois do reset diario da
## logica — e aqui que atencao/tedio acordam diferentes.
func ao_comecar_dia() -> void:
    _livro_hoje = ""
    if _influencia_pendente == "":
        return
    var efeito: Dictionary = INFLUENCIA.get(
        _influencia_pendente, {})
    _influencia_pendente = ""
    for chave in ["atencao", "tedio"]:
        if efeito.has(chave) \
                and _logica.filho_nec.has(chave):
            _logica.filho_nec[chave] = clampf(
                float(_logica.filho_nec[chave])
                + float(efeito[chave]), 0.0, 100.0)
    if efeito.has("estresse_mae") \
            and _logica.mae.has("estresse"):
        _logica.mae["estresse"] = clampf(
            float(_logica.mae["estresse"])
            + float(efeito["estresse_mae"]), 0.0, 100.0)


func livro_por_cor(cor: String) -> Dictionary:
    for livro in LIVROS:
        if String(livro["cor"]) == cor:
            return livro
    return {}


## Livro na mao dela ({} se nenhum): e o que a historia
## K18 le a noite.
func livro_na_mao() -> Dictionary:
    if _fora_local == "mao":
        return livro_por_cor(_fora_cor)
    return {}


func contagem() -> Dictionary:
    return _contagem.duplicate()


func texto_celular() -> String:
    if _fora_local == "cabeceira":
        return "Livro %s na cabeceira — guardar no " \
            % _fora_cor + "escritório"
    if _fora_local == "mao" and _logica.hora_min >= 1050.0:
        return "Livro %s na mão — história na cama à noite" \
            % _fora_cor
    return ""


func assinatura() -> String:
    return "%s|%s|%d|%d" % [_fora_cor, _fora_local,
        _selecionado, _contagem.size()]


# ---------- acoes (T/Y, via logica) ----------

func _perto_armario() -> bool:
    var pos: Vector3 = _main._jogador.global_position
    # x > frente do armario: da parede do banheiro (oeste)
    # nao pega livro atraves da parede
    if pos.x < POS_ARMARIO.x + 0.12:
        return false
    var d := pos - POS_ARMARIO
    d.y = 0.0
    return d.length() <= 1.45


func _pos_cama() -> Vector3:
    if _main._pecas.has("cama_casal") \
            and _main._pecas["cama_casal"]["colocada"]:
        return (_main._pecas["cama_casal"]["no"] as Node3D) \
            .global_position
    return Vector3(8.60, 0.0, -4.60)


func _perto_cabeceira() -> bool:
    var d: Vector3 = _main._jogador.global_position \
        - _pos_cama()
    d.y = 0.0
    return d.length() <= 2.1


## Acao T do armario/cabeceira, ou {} longe. Prioridade na
## logica: depois do ritual da noite (banho/historia mandam
## perto da cama) e antes do colo generico (filho por perto
## nao sequestra o pegar/guardar).
func acao_armario() -> Dictionary:
    if _perto_armario():
        if _fora_local == "mao":
            var livro := livro_por_cor(_fora_cor)
            return {"tipo": "guardar_livro",
                "duracao": DURACAO_GUARDAR,
                "id": _fora_cor,
                "rotulo": "T — guardar o livro %s (%s) " % [
                    livro["cor"], livro["genero"]]
                    + "no armário"}
        if _fora_local == "cabeceira":
            return {"tipo": "info",
                "rotulo": "Falta o livro %s — está na " \
                    % _fora_cor
                    + "mesa de cabeceira (T lá pega)"}
        var sel: Dictionary = LIVROS[_selecionado]
        return {"tipo": "pegar_livro",
            "duracao": DURACAO_PEGAR,
            "id": String(sel["cor"]),
            "rotulo": "T — pegar o livro %s (%s) · " % [
                sel["cor"], sel["genero"]]
                + "Y troca a cor"}
    if _fora_local == "cabeceira" and _perto_cabeceira():
        var livro := livro_por_cor(_fora_cor)
        return {"tipo": "pegar_cabeceira",
            "duracao": DURACAO_PEGAR,
            "id": _fora_cor,
            "rotulo": "T — pegar o livro %s (%s) da " % [
                livro["cor"], livro["genero"]]
                + "cabeceira pra guardar"}
    return {}


## Y perto do armario troca a cor selecionada (mesmo gesto
## do Y da pilha na cama); com livro na mao o Y volta a ser
## chamar o filho.
func quer_trocar_livro() -> bool:
    return _fora_local == "" and _perto_armario()


func trocar_livro() -> void:
    _selecionado = (_selecionado + 1) % LIVROS.size()
    var sel: Dictionary = LIVROS[_selecionado]
    _atualizar_visual()
    _main._avisar("Livro do armário: %s — %s (T pega, "
        % [sel["cor"], sel["genero"]] + "Y troca)")
    _logica._atualizar_prompt_logica()


func concluir_canal(tipo: String) -> void:
    match tipo:
        "pegar_livro":
            if _fora_local != "":
                return
            _fora_cor = String(LIVROS[_selecionado]["cor"])
            _fora_local = "mao"
            var livro := livro_por_cor(_fora_cor)
            _main._avisar("Pegou o livro %s (%s) — " % [
                livro["cor"], livro["genero"]]
                + "história na cama à noite, ou T aqui "
                + "guarda de volta")
        "pegar_cabeceira":
            if _fora_local != "cabeceira":
                return
            _fora_local = "mao"
            _main._avisar("Pegou o livro %s da cabeceira "
                % _fora_cor + "— guardar no escritório")
        "guardar_livro":
            if _fora_local != "mao":
                return
            _main._avisar("Livro %s guardado no armário"
                % _fora_cor)
            _fora_cor = ""
            _fora_local = ""
    _atualizar_visual()
    _logica._atualizar_celular(true)


## Historia lida (K18 chama ao concluir, valha o livro da
## mao ou o da pilha): historico, fita, tema do desenho de
## amanha e influencia pendente. Livro da mao dorme na
## cabeceira.
func registrar_leitura(cor: String) -> void:
    if livro_por_cor(cor).is_empty():
        return
    _contagem[cor] = int(_contagem.get(cor, 0)) + 1
    # K20: genero lido influencia a relacao filho x gato
    if _main and _main._filho \
            and _main._filho.has_method("registrar_livro_gato"):
        _main._filho.registrar_livro_gato(cor)
    _ultima_cor = cor
    _ultimo_dia = _logica.dia
    _livro_hoje = cor
    _influencia_pendente = cor
    var tema := String(INFLUENCIA.get(cor, {}).get(
        "tema", ""))
    if tema != "" and _main._fase_a:
        var tv = _main._fase_a.tv_danca_desenho()
        if tv and tv.has_method("definir_tema_livro"):
            tv.definir_tema_livro(tema)  # K23
    if _fora_cor == cor and _fora_local == "mao":
        _fora_local = "cabeceira"
    _atualizar_visual()


# ---------- visual ----------

func _mat(cor: Color, emissao := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = 0.85
    if emissao > 0.0:
        m.emission_enabled = true
        m.emission = cor
        m.emission_energy_multiplier = emissao
    return m


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3,
        mat: Material, sempre := false) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    no.mesh = malha
    no.material_override = mat
    no.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    if sempre:
        # livro que viaja (mao/cabeceira): leveza nao pode
        # prender na mascara do escritorio
        no.set_meta("leveza_bits", 1)
    pai.add_child(no)
    return no


func _construir_armario() -> void:
    var madeira := _mat(Color(0.78, 0.58, 0.42))
    var madeira_escura := _mat(Color(0.62, 0.42, 0.32))
    var madeira_clara := _mat(Color(0.92, 0.80, 0.64))
    var faixa := _mat(Color(0.97, 0.94, 0.86))
    var fita := _mat(Color(0.95, 0.75, 0.30), 0.18)
    var armario := Node3D.new()
    armario.name = "ArmarioLivrosK19"
    armario.position = POS_ARMARIO
    add_child(armario)
    # estrutura: laterais, topo, rodape, fundo, prateleiras
    for lado in [-0.60, 0.60]:
        _caixa(armario, Vector3(0.0, 0.925, lado),
            Vector3(0.30, 1.85, 0.05), madeira)
    _caixa(armario, Vector3(0.0, 1.825, 0.0),
        Vector3(0.32, 0.05, 1.25), madeira)
    _caixa(armario, Vector3(0.0, 0.04, 0.0),
        Vector3(0.32, 0.08, 1.25), madeira_escura)
    _caixa(armario, Vector3(-0.135, 0.925, 0.0),
        Vector3(0.03, 1.85, 1.15), madeira_clara)
    _caixa(armario, Vector3(0.0, 0.885, 0.0),
        Vector3(0.28, 0.04, 1.15), madeira)
    _caixa(armario, Vector3(0.0, 1.335, 0.0),
        Vector3(0.28, 0.04, 1.15), madeira)
    # portas fechadas embaixo + puxadores
    for lado in [-0.29, 0.29]:
        _caixa(armario, Vector3(0.135, 0.48, lado),
            Vector3(0.03, 0.76, 0.54), madeira_escura)
    for lado in [-0.06, 0.06]:
        _caixa(armario, Vector3(0.17, 0.48, lado),
            Vector3(0.03, 0.16, 0.03), fita)
    # caixas de arquivo na prateleira de cima (escritorio)
    var cores_caixa := [Color(0.92, 0.62, 0.72),
        Color(0.30, 0.78, 0.85), Color(0.32, 0.62, 0.40)]
    for i in 3:
        var z := -0.36 + i * 0.36
        _caixa(armario, Vector3(-0.01, 1.525, z),
            Vector3(0.22, 0.34, 0.30), madeira_clara)
        _caixa(armario, Vector3(0.105, 1.60, z),
            Vector3(0.012, 0.05, 0.14),
            _mat(cores_caixa[i]))
    # os 9 livros: capa/lombada colorida + faixa clara na
    # lombada + fita dourada (ja lido). 2 caixas = 24 tris
    # por livro (teto da lista: 100), 9 materiais de cor.
    for i in LIVROS.size():
        var livro: Dictionary = LIVROS[i]
        var mat_cor := _mat(livro["rgb"])
        _mats_cor.append(mat_cor)
        var no := Node3D.new()
        no.name = "LivroK19_" + String(livro["cor"])
        no.position = Vector3(0.02, 1.085,
            -0.46 + i * 0.115)
        armario.add_child(no)
        _caixa(no, Vector3.ZERO,
            Vector3(0.23, 0.36, 0.065), mat_cor)
        _caixa(no, Vector3(0.117, 0.09, 0.0),
            Vector3(0.006, 0.07, 0.045), faixa)
        var fita_no := _caixa(no, Vector3(0.117, -0.13, 0.0),
            Vector3(0.006, 0.045, 0.05), fita)
        fita_no.visible = false
        _livros_no.append(no)
        _fitas_no.append(fita_no)
    # colisao: ninguem atravessa o armario (K2). fixo_nome
    # faz a mira do main ler o armario em vez de vazar pela
    # parede ate a porta do banheiro atras dele
    var corpo := StaticBody3D.new()
    corpo.name = "ColisaoArmarioK19"
    corpo.set_meta("fixo_nome", "Armário de livros")
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = Vector3(0.32, 1.85, 1.26)
    forma.shape = caixa
    forma.position = Vector3(0.0, 0.925, 0.0)
    corpo.add_child(forma)
    armario.add_child(corpo)
    # livro na mao (fechado, capa da cor) e na cabeceira
    _mao_no = Node3D.new()
    _mao_no.name = "LivroMaoK19"
    _mao_no.visible = false
    add_child(_mao_no)
    _mao_capa = _caixa(_mao_no, Vector3.ZERO,
        Vector3(0.30, 0.045, 0.22), _mats_cor[0], true)
    _caixa(_mao_no, Vector3(0.008, 0.012, 0.0),
        Vector3(0.28, 0.028, 0.20), faixa, true)
    _cabeceira_no = Node3D.new()
    _cabeceira_no.name = "LivroCabeceiraK19"
    _cabeceira_no.visible = false
    add_child(_cabeceira_no)
    _cabeceira_capa = _caixa(_cabeceira_no, Vector3.ZERO,
        Vector3(0.28, 0.04, 0.20), _mats_cor[0], true)
    _caixa(_cabeceira_no, Vector3(0.008, 0.010, 0.0),
        Vector3(0.26, 0.024, 0.18), faixa, true)


func _indice_cor(cor: String) -> int:
    for i in LIVROS.size():
        if String(LIVROS[i]["cor"]) == cor:
            return i
    return -1


func _atualizar_visual() -> void:
    for i in _livros_no.size():
        var cor := String(LIVROS[i]["cor"])
        var no := _livros_no[i] as Node3D
        no.visible = cor != _fora_cor
        # selecionado puxado pra fora da fileira
        no.position.x = 0.07 if i == _selecionado \
            and _fora_local == "" else 0.02
        (_fitas_no[i] as MeshInstance3D).visible = \
            int(_contagem.get(cor, 0)) > 0
    var indice := _indice_cor(_fora_cor)
    _mao_no.visible = _fora_local == "mao" and indice >= 0
    _cabeceira_no.visible = _fora_local == "cabeceira" \
        and indice >= 0
    if indice >= 0:
        _mao_capa.material_override = _mats_cor[indice]
        _cabeceira_capa.material_override = \
            _mats_cor[indice]


func desativar() -> void:
    _mao_no.visible = false


func medidas() -> Dictionary:
    var tris := 0
    var draws := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            tris += 12  # toda malha daqui e caixa
            draws += 1
        pilha.append_array(no.get_children())
    return {"tris": tris, "draws": draws,
        "livro_tris": 24, "materiais_cor": _mats_cor.size(),
        "livros": LIVROS.size(),
        "lidos_total": _contagem.values().reduce(
            func(a, b): return a + b, 0)}


# ---------- save ----------

func estado_save() -> Dictionary:
    return {"selecionado": _selecionado,
        "fora_cor": _fora_cor, "fora_local": _fora_local,
        "contagem": _contagem.duplicate(),
        "ultima_cor": _ultima_cor,
        "ultimo_dia": _ultimo_dia,
        "influencia_pendente": _influencia_pendente,
        "livro_hoje": _livro_hoje}


## Save antigo sem a chave migra justo: todos no armario e
## historico reconstruido do historico_livros que o K18 ja
## salvava (fitas nascem certas, nenhum livro some).
func aplicar_estado_save(dados: Dictionary,
        historico_migracao: Array = []) -> void:
    if dados.is_empty():
        reiniciar_campanha()
        for cor in historico_migracao:
            if not livro_por_cor(String(cor)).is_empty():
                _contagem[String(cor)] = int(
                    _contagem.get(String(cor), 0)) + 1
                _ultima_cor = String(cor)
        _atualizar_visual()
        return
    _selecionado = clampi(int(dados.get("selecionado", 0)),
        0, LIVROS.size() - 1)
    _fora_cor = String(dados.get("fora_cor", ""))
    _fora_local = String(dados.get("fora_local", ""))
    if livro_por_cor(_fora_cor).is_empty() \
            or _fora_local not in ["mao", "cabeceira"]:
        _fora_cor = ""
        _fora_local = ""
    _contagem = (dados.get("contagem", {}) as Dictionary) \
        .duplicate()
    _ultima_cor = String(dados.get("ultima_cor", ""))
    _ultimo_dia = int(dados.get("ultimo_dia", -1))
    _influencia_pendente = String(
        dados.get("influencia_pendente", ""))
    _livro_hoje = String(dados.get("livro_hoje", ""))
    _atualizar_visual()


# ---------- processo ----------

func _process(_delta: float) -> void:
    if _mao_no.visible and _vista_foto == "":
        var canal_tipo := ""
        if _logica and not _logica._canal.is_empty():
            canal_tipo = String(
                _logica._canal.get("tipo", ""))
        # durante a historia quem le e o livro aberto K18
        _mao_no.visible = canal_tipo != "historia"
        if _mao_no.visible:
            var frente: Vector3 = \
                -_main._jogador.global_transform.basis.z
            frente.y = 0.0
            _mao_no.global_position = \
                _main._jogador.global_position \
                + frente.normalized() * 0.40 \
                + Vector3(0.0, 0.92, 0.0)
            _mao_no.rotation.y = _main._jogador.rotation.y
            _mao_no.rotation.x = -0.45
    elif _fora_local == "mao" and _vista_foto == "" \
            and _logica and _logica._canal.is_empty():
        _atualizar_visual()
    if _cabeceira_no.visible:
        _cabeceira_no.global_position = _pos_cama() \
            + Vector3(0.95, 0.72, -0.55)
        _cabeceira_no.rotation.y = 0.35
    if _vista_foto != "":
        if _main._legenda:
            _main._legenda.visible = false
        if _main._ajuda:
            _main._ajuda.visible = false


# ---------- fotos K19 (encenacao, sem editar main) ----------

func preparar_foto(vista: String) -> void:
    _vista_foto = vista
    _logica.dia = 1
    _logica.saldo = _logica.SALDO_INICIAL \
        - _logica.DESPESAS_MES
    reiniciar_campanha()
    if _logica._ritual_noite:
        _logica._ritual_noite.reiniciar_campanha()
    _logica._comecar_dia(false)
    _logica.hora_min = 600.0  # 10:00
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
    _main._montar_layout_video()
    _main._alternar_porta("quarto_2")
    # historico encenado: azul e rosa ja lidos (fita), o
    # amarelo selecionado puxado pra fora
    _contagem = {"azul": 1, "rosa": 2}
    _selecionado = 1
    match vista:
        "k19_armario":
            _main._jogador.definir_visao(false, true)
            _main._jogador.ir_para(
                Vector3(9.15, 0.05, -1.60),
                Vector3(7.73, 0.98, -1.60))
        "k19_livro_mao":
            _fora_cor = "amarelo"
            _fora_local = "mao"
            _main._jogador.definir_visao(false, true)
            _main._jogador.ir_para(
                Vector3(8.75, 0.05, -1.60),
                Vector3(7.95, 0.78, -1.38))
            var frente: Vector3 = \
                -_main._jogador.global_transform.basis.z
            frente.y = 0.0
            _mao_no.global_position = \
                _main._jogador.global_position \
                + frente.normalized() * 0.40 \
                + Vector3(0.0, 0.92, 0.0)
            _mao_no.rotation.y = _main._jogador.rotation.y
            _mao_no.rotation.x = -0.45
    _atualizar_visual()
    if vista == "k19_livro_mao":
        _mao_no.visible = true
    _main._fase_a.definir_celular_visivel(false)
    _logica._atualizar_prompt_logica()


# ---------- check da suite ----------

## Checks K19 sem depender do estado em que a suite deixou
## a casa: restaura livro, hora, posicoes e necessidades.
func testar() -> Dictionary:
    var checks := {}
    var salvo := estado_save()
    var hora_antes: float = _logica.hora_min
    var pos_antes: Vector3 = _main._jogador.global_position
    var filho_pos_antes: Vector3 = \
        _main._filho.global_position
    var nec_antes: Dictionary = _logica.filho_nec.duplicate()
    var mae_antes: Dictionary = _logica.mae.duplicate()
    var tv = _main._fase_a.tv_danca_desenho() \
        if _main._fase_a else null
    var tema_antes := String(tv.get("_tema_livro")) if tv \
        else ""
    reiniciar_campanha()
    # catalogo casa com o K18 e orcamento leve
    var ritual = _logica._ritual_noite
    var cores_casam: bool = ritual != null \
        and ritual.LIVROS.size() == LIVROS.size()
    if cores_casam:
        for i in LIVROS.size():
            cores_casam = cores_casam and String(
                LIVROS[i]["cor"]) == String(
                ritual.LIVROS[i]["cor"]) and String(
                LIVROS[i]["genero"]) == String(
                ritual.LIVROS[i]["genero"])
    var med := medidas()
    checks["catalogo_orcamento"] = cores_casam \
        and int(med["livro_tris"]) <= 100 \
        and int(med["materiais_cor"]) <= 9 \
        and int(med["tris"]) <= 900
    # pegar/guardar no armario (T/Y de verdade via acao)
    _main._jogador.ir_para(Vector3(8.55, 0.05, -1.60),
        Vector3(7.73, 1.05, -1.60))
    trocar_livro()  # Y: azul -> amarelo
    var acao := acao_armario()
    concluir_canal("pegar_livro")
    var buraco: bool = not (_livros_no[1] as Node3D).visible \
        and _mao_no.visible
    checks["pegar"] = String(acao.get("tipo", "")) \
        == "pegar_livro" and String(acao.get("id", "")) \
        == "amarelo" and _fora_local == "mao" and buraco \
        and String(livro_na_mao().get("cor", "")) == "amarelo"
    var acao_guardar := acao_armario()
    concluir_canal("guardar_livro")
    checks["guardar"] = String(
        acao_guardar.get("tipo", "")) == "guardar_livro" \
        and _fora_local == "" \
        and (_livros_no[1] as Node3D).visible
    # K18 le o livro da mao (prompt/id da historia)
    _selecionado = 0
    concluir_canal("pegar_livro")  # azul na mao
    _logica.hora_min = 1200.0  # 20:00
    var cama := _pos_cama()
    _main._jogador.ir_para(cama + Vector3(-1.35, 0.05, 0.75),
        cama + Vector3(-0.2, 0.70, -0.2))
    if _main._filho.esta_dormindo():
        _main._filho.acordar()
    _main._filho.ir_para_ponto(
        Vector2(cama.x - 0.55, -cama.z - 0.85),
        Vector2(cama.x, -cama.z))
    var acao_historia: Dictionary = ritual.acao_ritual() \
        if ritual else {}
    checks["historia_livro_mao"] = String(
        acao_historia.get("tipo", "")) == "historia" \
        and String(acao_historia.get("id", "")) == "azul" \
        and "escritório" in String(
            acao_historia.get("rotulo", ""))
    # leitura: historico, cabeceira, tema K23, influencia
    registrar_leitura("azul")
    checks["leitura_cabeceira"] = _fora_local == "cabeceira" \
        and int(_contagem.get("azul", 0)) == 1 \
        and (_fitas_no[0] as MeshInstance3D).visible \
        and _influencia_pendente == "azul" \
        and (tv == null or String(tv.get("_tema_livro"))
            == "familia")
    _logica.filho_nec["atencao"] = 35.0
    ao_comecar_dia()  # azul: atencao -6 (placeholder)
    checks["influencia_amanha"] = absf(
        float(_logica.filho_nec["atencao"]) - 29.0) < 0.01 \
        and _influencia_pendente == ""
    # preto: sem tema, atencao +4 amanha (pesadelo e K29)
    registrar_leitura("preto")
    _logica.filho_nec["atencao"] = 35.0
    ao_comecar_dia()
    checks["preto_placeholder"] = absf(
        float(_logica.filho_nec["atencao"]) - 39.0) < 0.01
    # pegar da cabeceira e guardar fecha o ciclo
    _fora_cor = "azul"
    _fora_local = "cabeceira"
    _atualizar_visual()
    var acao_cab := acao_armario()
    concluir_canal("pegar_cabeceira")
    concluir_canal("guardar_livro")
    checks["ciclo_cabeceira"] = String(
        acao_cab.get("tipo", "")) == "pegar_cabeceira" \
        and _fora_local == ""
    # save/load + migracao de save antigo (historico K18)
    _contagem = {"verde": 2}
    _fora_cor = "verde"
    _fora_local = "cabeceira"
    var salvo_k19 := estado_save()
    reiniciar_campanha()
    aplicar_estado_save(salvo_k19)
    var roundtrip: bool = _fora_local == "cabeceira" \
        and int(_contagem.get("verde", 0)) == 2
    aplicar_estado_save({}, ["azul", "azul", "preto",
        "cor_invalida"])
    checks["save_migracao"] = roundtrip \
        and _fora_local == "" \
        and int(_contagem.get("azul", 0)) == 2 \
        and int(_contagem.get("preto", 0)) == 1 \
        and _ultima_cor == "preto"
    # restaura o mundo p/ o resto da suite
    aplicar_estado_save(salvo)
    _logica.hora_min = hora_antes
    _logica.filho_nec = nec_antes
    _logica.mae = mae_antes
    if tv:
        tv.definir_tema_livro(tema_antes)
    _main._jogador.ir_para(pos_antes,
        pos_antes + Vector3(1.0, 0.9, 0.0))
    _main._filho.ir_para_ponto(
        Vector2(filho_pos_antes.x, -filho_pos_antes.z),
        Vector2(filho_pos_antes.x + 1.0,
            -filho_pos_antes.z))
    _atualizar_visual()
    return checks
