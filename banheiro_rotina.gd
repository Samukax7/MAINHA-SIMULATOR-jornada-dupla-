extends Node3D
## Lista 7 — rotina do banheiro metódica (2026-12-29).
## Módulo filho da logica_dia (mesmo desenho do
## historia_banho_foto_roupa): a lógica cria, pergunta a
## ação T aqui antes do ritual K24 e devolve início/fim do
## canal. NÃO é sistema paralelo: transforma os canais
## únicos que já existiam (banho/dentes dele K24, chuveiro/
## torneira/vaso da casa_interativa, cesta K33, escada de
## alívios T3.9) em passo a passo pelo objeto na mão e pelo
## prompt que já existe (T cuida; E mexe nas portas/torneira
## como sempre; F continua devolvendo item). Sem HUD nova.
##
## Rotinas (cada passo é um T no objeto/âncora; canal curto
## quando o gesto demora, instantâneo quando é pegar/guardar;
## interromper o canal só pausa o passo, sair do banheiro no
## meio falha suave e lê no estresse/corpo, sem travar):
## - banho_mae (B1.1): fechar a porta -> tirar a roupa
##   (censura, ver abaixo) -> entrar no box -> ligar o
##   chuveiro (som do Lukas) -> ensaboar com a mão (B0) ->
##   enxaguar -> desligar -> sair e enxugar com a toalha ->
##   vestir (limpa se houver, a mesma se não; a antiga vai
##   pra cesta pelo poll K33). Completo registra "banho" na
##   escada de alívios (pausa de verdade, B4.1).
## - dentes_mae (B1.2): abrir o armário -> pegar a escova ->
##   pegar a pasta -> pasta na escova -> guardar a pasta ->
##   escovar na pia (mão B0, espelho lendo) -> enxaguar a
##   boca -> lavar a escova -> guardar a escova -> fechar o
##   armário. Sair sem guardar deixa a escova na pia, como a
##   louça na cozinha (prompt de guardar depois).
## - rosto_maos (B1.3): torneira -> lavar rosto/mãos com a
##   mão visível -> fechar -> enxugar. Alívio pequeno
##   ("lavar_rosto" na escada). Depois do vaso vira o passo
##   de lavar as mãos do B1.4 (flag pós-descarga).
## - vaso (B1.4): a sequência que já existe (casa_interativa)
##   ganha privacidade (gate lá: só com a porta fechada,
##   pensamento avisa) + T se limpar sentada + lavar a mão
##   depois. Pular se limpar lê na higiene, sem punição dura.
## - banho_filho (B3.1): chamar -> tirar a roupa dele
##   (censura total) -> colocar no box -> ligar o chuveiro ->
##   ensaboar -> enxaguar -> desligar -> enxugar -> vestir
##   roupa limpa (variantes que já existem; antiga na cesta
##   pelo poll K33, B3.3). No fim chama
##   ritual.concluir_canal("banho_filho"): higiene/atenção e
##   "dormiu sujo acorda pior" do K24 continuam valendo.
## - dentes_filho (B3.2): escova dele no armário -> pasta ->
##   escovar com a mão dela (B0) -> enxaguar -> guardar.
##   Fecha o ritual antes da história (K18) e da cama.
##
## CENSURA SEMPRE, sem exceção: nenhum modelo despido existe
## nem aparece — ela e ele continuam vestidos por baixo; o
## que muda é a leitura: toalha enrolada (cilindro leve) +
## censura sobre o torso dela. Filho: toalha + espuma do K24
## + enquadramento (censura total). Censura dela é decisão
## ABERTA do Lukas (blur/tarja/pixelado): A/B reversível
## atrás de flag, padrão mais seguro = tarja opaca.
## Trocar: definir_censura("tarja"|"pixelado"|"blur") ou
## --censura= na linha de comando (dev/A/B, fora do save).
## "blur" aqui é véu fosco translúcido (sem blur de cena no
## Compatibility leve); "pixelado" é shader de células.
##
## Porta e filho (B2): mãe trancada no banheiro + filho
## acordado fora = ele vai até a porta, bate e chora até
## abrir (demanda/estresse pelos sistemas atuais, sem
## punição nova). Dormindo não bate: é a janela dela.
## Gato/visita já não atravessam porta fechada (rota do gato
## e conversa no hall já existiam); câmera livre/inventário
## não furam a censura porque ela é geometria no corpo, não
## efeito de câmera.
##
## Pensamentos de guia (B4.2) pelo aviso que já existe, sem
## texto indicativo novo; prompt continua dizendo o verbo
## do passo e a tradução PlayStation/touch é a do
## controles_sistema (B4.3: "T — ..." vira □/sem tecla).
## Consumiveis infinitos (L7-4) e alivios banho 12 /
## rosto-maos 3 (L7-3), aprovados 2026-12-30.

const POS_PIA := Vector3(6.10, 0.0, -0.85)
const POS_ARMARIO := Vector3(6.10, 0.0, -0.38)
const POS_BOX := Vector3(6.05, 0.0, -2.65)
const POS_BOX_FORA := Vector3(6.20, 0.0, -1.95)
const POS_VASO := Vector3(7.02, 0.0, -0.85)
const POS_PORTA_DENTRO := Vector3(5.95, 0.0, -1.60)
const POS_PORTA_FORA := Vector3(5.08, 0.0, -1.60)
const POS_CESTA := Vector3(7.02, 0.0, -1.50)
# banheiro na planta: x 5,5-7,5, y 0-3,2 (z Godot 0..-3,2)
const RET_BANHEIRO := Rect2(5.55, 0.0, 1.95, 3.2)
const HORA_BANHO_FILHO := 1050.0  # 17:30, mesmo K24
const HORA_DENTES_FILHO := 1140.0 # 19:00, mesmo K24
# tempos de canal por passo (s reais) = PROPOSTA ajustável
const DUR := {
    "ensaboar": 6.0, "enxaguar": 5.0, "enxugar": 4.0,
    "escovar": 7.0, "escovar_filho": 6.0,
    "enxaguar_boca": 3.0, "lavar_escova": 2.0,
    "lavar_rosto": 4.0, "lavar_maos": 3.0,
}
const CENSURA_PADRAO := "tarja"  # mais seguro até o A/B
const CENSURAS := ["tarja", "pixelado", "blur"]

var _main
var _logica
var _ritual  # historia_banho_foto_roupa (K24/K33)
# rotina passo a passo ativa ("" = nenhuma)
var _rotina := ""
var _passos: Array = []  # [{id, rotulo, ancora, raio, dur}]
var _passo := 0
var _molhada := false    # banho dela já passou do chuveiro
var _roupa_antes := -1   # variante dela antes do banho
# props e onde estão: armario/mao/pia/box/gancho
var _props := {}
var _onde := {"escova_mae": "armario",
    "escova_filho": "armario", "pasta": "armario",
    "sabonete": "box", "toalha": "gancho"}
var _toalha_corpo_mae: Node3D
var _censura_mae: Node3D
var _toalha_filho: Node3D
var _censura_modo := CENSURA_PADRAO
var _despida_mae := false
var _despido_filho := false
# dia
var _banho_mae_hoje := false
var _dentes_mae_hoje := false
var _banhos_mae_dia := 0
# vaso (B1.4)
var _vaso_antes := false
var _vaso_limpou := false
var _precisa_lavar_maos := false
# filho na porta (B2.1)
var _batendo := false
var _batendo_t := 0.0
var _batida_t := 0.0
var _pensamento_t := 0.0
var _poll_t := 0.0
var _esqueleto: Skeleton3D
var _osso_direita := -1
var _vista_foto := ""


func setup(main, logica) -> void:
    _main = main
    _logica = logica
    _ritual = logica._ritual_noite
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--censura="):
            definir_censura(a.trim_prefix("--censura="))
        if a.begins_with("--screenshot=lista7_"):
            call_deferred("preparar_foto",
                a.trim_prefix("--screenshot="))
        if a == "--teste-lista7":
            call_deferred("testar")
    var pilha: Array = [main._jogador.get_node("Modelo")]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            _esqueleto = no
        pilha.append_array(no.get_children())
    if _esqueleto:
        _osso_direita = _esqueleto.find_bone(
            "mixamorig_RightHand")
    _construir_props()


# ---------- leitura de estado (checks/foto) ----------

func rotina_atual() -> String:
    return _rotina


func passo_atual() -> String:
    if _rotina == "" or _passo >= _passos.size():
        return ""
    return String(_passos[_passo]["id"])


func censura_modo() -> String:
    return _censura_modo


func definir_censura(modo: String) -> bool:
    if modo not in CENSURAS:
        return false
    _censura_modo = modo
    _aplicar_censura_visual()
    return true


func filho_batendo() -> bool:
    return _batendo


func estado() -> Dictionary:
    return {"rotina": _rotina, "passo": passo_atual(),
        "censura": _censura_modo,
        "despida_mae": _despida_mae,
        "despido_filho": _despido_filho,
        "banho_mae_hoje": _banho_mae_hoje,
        "dentes_mae_hoje": _dentes_mae_hoje,
        "onde": _onde.duplicate(),
        "batendo": _batendo,
        "precisa_lavar_maos": _precisa_lavar_maos}


# ---------- âncoras / contexto ----------

func _perto(pos: Vector3, raio: float) -> bool:
    var d: Vector3 = _main._jogador.global_position - pos
    d.y = 0.0
    return d.length() <= raio


func _dist(pos: Vector3) -> float:
    var d: Vector3 = _main._jogador.global_position - pos
    d.y = 0.0
    return d.length()


func _no_banheiro(pos: Vector3) -> bool:
    return RET_BANHEIRO.has_point(
        Vector2(pos.x, -pos.z))


func _mae_no_banheiro() -> bool:
    return _no_banheiro(_main._jogador.global_position)


func _porta_fechada() -> bool:
    return not bool(_main._portas["banheiro"]["aberta"])


func _casa():
    return _main._casa


func _olhando_para(pos: Vector3) -> bool:
    # direção 3D da câmera: olhar o espelho (alto) é
    # intenção de escovar; olhar a torneira (baixo) é
    # lavar o rosto — a altura separa os dois na mesma pia
    var camera: Camera3D = _main._jogador.camera
    var frente: Vector3 = -camera.global_transform.basis.z
    var dir: Vector3 = pos - camera.global_position
    if dir.length() < 0.01:
        return false
    return frente.normalized().dot(dir.normalized()) > 0.72


func _pensar(texto: String) -> void:
    _main._avisar("💭 " + texto)


func _em_teste() -> bool:
    for a in OS.get_cmdline_user_args():
        if a == "--validar" or (a.begins_with("--teste")
                and a != "--teste-lista7") \
                or a.begins_with("--screenshot"):
            return true
    return false


# ---------- montagem das rotinas ----------

func _p(id: String, rotulo: String, ancora: Vector3,
        raio: float, dur := 0.0) -> Dictionary:
    return {"id": id, "rotulo": rotulo, "ancora": ancora,
        "raio": raio, "dur": dur}


## Passos da rotina, pulando o que já está feito no mundo
## (porta fechada, armário aberto, chuveiro ligado): a
## rotina lê a casa, não exige refazer o que já está pronto.
func _montar_passos(rotina: String) -> Array:
    var casa = _casa()
    var passos: Array = []
    match rotina:
        "banho_mae":
            if not _porta_fechada():
                passos.append(_p("fechar_porta",
                    "fechar a porta do banheiro",
                    POS_PORTA_DENTRO, 1.35))
            passos.append(_p("tirar_roupa",
                "tirar a roupa (toalha e censura)",
                POS_BOX_FORA, 1.45))
            if not casa.esta_ligado("banheiro_porta_box"):
                passos.append(_p("abrir_box",
                    "abrir a porta do box",
                    POS_BOX_FORA, 1.35))
            passos.append(_p("entrar_box",
                "entrar no box", POS_BOX_FORA, 1.35))
            if not casa.esta_ligado("banheiro_chuveiro"):
                passos.append(_p("ligar_chuveiro",
                    "ligar o chuveiro", POS_BOX, 1.45))
            passos.append(_p("ensaboar",
                "passar o sabonete com a mão",
                POS_BOX, 1.45, DUR["ensaboar"]))
            passos.append(_p("enxaguar",
                "enxaguar no chuveiro",
                POS_BOX, 1.45, DUR["enxaguar"]))
            passos.append(_p("desligar_chuveiro",
                "desligar o chuveiro", POS_BOX, 1.45))
            passos.append(_p("sair_enxugar",
                "sair do box e se enxugar com a toalha",
                POS_BOX, 1.55, DUR["enxugar"]))
            passos.append(_p("vestir",
                "vestir roupa (limpa se tiver)",
                POS_BOX_FORA, 1.55))
        "dentes_mae", "dentes_filho":
            var dele := rotina == "dentes_filho"
            if not casa.esta_ligado("banheiro_espelho"):
                passos.append(_p("abrir_armario",
                    "abrir o armário do espelho",
                    POS_ARMARIO, 1.25))
            passos.append(_p("pegar_escova",
                "pegar a escova %s no armário"
                % ("dele" if dele else "dela"),
                POS_ARMARIO, 1.25))
            passos.append(_p("pegar_pasta",
                "pegar a pasta de dente",
                POS_ARMARIO, 1.25))
            passos.append(_p("pasta_na_escova",
                "pôr pasta na escova", POS_PIA, 1.25))
            passos.append(_p("guardar_pasta",
                "guardar a pasta no armário",
                POS_ARMARIO, 1.25))
            passos.append(_p("escovar",
                "escovar os dentes %s na pia"
                % ("dele" if dele else "dela"),
                POS_PIA, 1.30,
                DUR["escovar_filho" if dele else "escovar"]))
            passos.append(_p("enxaguar_boca",
                "enxaguar a boca na torneira",
                POS_PIA, 1.30, DUR["enxaguar_boca"]))
            if not dele:
                passos.append(_p("lavar_escova",
                    "lavar a escova", POS_PIA, 1.30,
                    DUR["lavar_escova"]))
            passos.append(_p("guardar_escova",
                "guardar a escova no armário",
                POS_ARMARIO, 1.25))
            passos.append(_p("fechar_armario",
                "fechar o armário do espelho",
                POS_ARMARIO, 1.25))
        "rosto_maos":
            if not casa.esta_ligado("banheiro_torneira"):
                passos.append(_p("abrir_torneira",
                    "abrir a torneira da pia",
                    POS_PIA, 1.25))
            passos.append(_p("lavar_rosto",
                "lavar o rosto e as mãos",
                POS_PIA, 1.30, DUR["lavar_rosto"]))
            passos.append(_p("fechar_torneira",
                "fechar a torneira", POS_PIA, 1.25))
            passos.append(_p("enxugar_rosto",
                "enxugar com a toalha", POS_PIA, 1.35,
                DUR["enxugar"] * 0.5))
        "lavar_maos":
            if not casa.esta_ligado("banheiro_torneira"):
                passos.append(_p("abrir_torneira",
                    "abrir a torneira da pia",
                    POS_PIA, 1.25))
            passos.append(_p("lavar_maos",
                "lavar as mãos", POS_PIA, 1.30,
                DUR["lavar_maos"]))
            passos.append(_p("fechar_torneira",
                "fechar a torneira", POS_PIA, 1.25))
            passos.append(_p("enxugar_rosto",
                "enxugar as mãos na toalha", POS_PIA, 1.35,
                DUR["enxugar"] * 0.5))
        "banho_filho":
            passos.append(_p("chamar_filho",
                "chamar ele pro banho", POS_BOX_FORA, 1.60))
            passos.append(_p("tirar_roupa_filho",
                "tirar a roupa dele (toalha e espuma)",
                POS_BOX_FORA, 1.60))
            if not casa.esta_ligado("banheiro_porta_box"):
                passos.append(_p("abrir_box",
                    "abrir a porta do box",
                    POS_BOX_FORA, 1.45))
            passos.append(_p("colocar_box",
                "colocar ele no box", POS_BOX_FORA, 1.60))
            if not casa.esta_ligado("banheiro_chuveiro"):
                passos.append(_p("ligar_chuveiro",
                    "ligar o chuveiro", POS_BOX, 1.60))
            passos.append(_p("ensaboar_filho",
                "passar o sabonete nele",
                POS_BOX, 1.60, DUR["ensaboar"]))
            passos.append(_p("enxaguar_filho",
                "enxaguar ele no chuveiro",
                POS_BOX, 1.60, DUR["enxaguar"]))
            passos.append(_p("desligar_chuveiro",
                "desligar o chuveiro", POS_BOX, 1.60))
            passos.append(_p("enxugar_filho",
                "enxugar ele com a toalha",
                POS_BOX, 1.70, DUR["enxugar"]))
            passos.append(_p("vestir_filho",
                "vestir roupa limpa nele",
                POS_BOX_FORA, 1.70))
    return passos


## API p/ main/logica (L7-6/L7-7).
func banho_mae_hoje() -> bool:
    return _banho_mae_hoje


## L7-7: F desiste da rotina. Sem punicao dura alem da que
## ja existia (sair molhada no meio do banho le no estresse).
func cancelar_rotina_jogador() -> bool:
    if _rotina == "":
        return false
    _cancelar_rotina("depois eu termino isso…")
    return true


func _comecar_rotina(rotina: String) -> void:
    _rotina = rotina
    _passos = _montar_passos(rotina)
    _passo = 0
    _molhada = false
    if rotina == "banho_mae" and not _porta_fechada() \
            and not _main._filho.esta_dormindo():
        _pensar("ele vai bater na porta… é assim mesmo")


## Cancela sem punição dura: desfaz censura/toalha, desliga
## água que a rotina ligou, escova na mão fica na pia.
## Molhada saindo no meio lê no estresse (proposta +3).
func _cancelar_rotina(motivo: String) -> void:
    if _rotina == "":
        return
    var era := _rotina
    if _molhada and era == "banho_mae":
        _logica.mae["estresse"] = clampf(
            float(_logica.mae["estresse"]) + 3.0, 0.0, 100.0)
        _pensar("saiu molhada no meio do banho…")
    elif motivo != "":
        _pensar(motivo)
    _despida_mae = false
    _despido_filho = false
    _molhada = false
    for prop in ["escova_mae", "escova_filho"]:
        if _onde[prop] == "mao":
            _onde[prop] = "pia"  # ficou na pia, como a louça
    if _onde["pasta"] == "mao":
        _onde["pasta"] = "pia"
    if _onde["sabonete"] == "mao":
        _onde["sabonete"] = "box"
    if _onde["toalha"] == "mao":
        _onde["toalha"] = "gancho"
    var casa = _casa()
    if casa and era in ["banho_mae", "banho_filho"] \
            and casa.esta_ligado("banheiro_chuveiro"):
        casa.alternar("banheiro_chuveiro", true)
    if casa and era in ["rosto_maos", "lavar_maos",
            "dentes_mae", "dentes_filho"] \
            and casa.esta_ligado("banheiro_torneira"):
        casa.alternar("banheiro_torneira", true)
    _rotina = ""
    _passos = []
    _passo = 0
    _atualizar_props()


# ---------- ação T (prompt que já existe) ----------

## Ação do banheiro perto da âncora, ou {} longe/sem nada.
## Prioridade na lógica: antes do ritual K24 (é a mesma ação
## dele, agora passo a passo — tipo banho_filho/dentes_filho
## preservado no prompt) e antes do colo genérico.
func acao_banheiro() -> Dictionary:
    if not _logica.ativo or _logica.estado not in [
            "dia", "abertura"]:
        return {}
    var casa = _casa()
    # B1.4: sentada no vaso, T se limpa antes de levantar
    if casa and casa.usando_vaso() \
            and casa.fase_vaso() == "sentada" \
            and not _vaso_limpou:
        return {"tipo": "banheiro_passo",
            "id": "passo:vaso:se_limpar", "duracao": 0.0,
            "rotulo": "T — se limpar (E levanta e dá "
                + "descarga)"}
    if _rotina != "":
        if _passo >= _passos.size():
            return {}
        var passo: Dictionary = _passos[_passo]
        if not _perto(passo["ancora"],
                float(passo["raio"])):
            if _mae_no_banheiro():
                return {"tipo": "info",
                    "rotulo": "%s: %s (chega perto)"
                    % [_nome_rotina(), passo["rotulo"]]}
            return {}
        return {"tipo": _tipo_prompt(_rotina),
            "id": "passo:%s:%s" % [_rotina, passo["id"]],
            "duracao": float(passo["dur"]),
            "rotulo": "T — %s (%d/%d) · F desiste"
                % [passo["rotulo"], _passo + 1,
                _passos.size()]}
    if not _mae_no_banheiro():
        return {}
    # pós-vaso: lavar as mãos manda na pia (B1.4 -> B1.3)
    if _precisa_lavar_maos and _perto(POS_PIA, 1.30):
        return _acao_entrada("lavar_maos",
            "lavar as mãos depois do vaso")
    # cesta cheia olhando pra ela: lavar a roupa (K33)
    # manda no T; a entrada dela na pia (rosto/dentes/
    # banho) nao sequestra quem chegou na cesta. Ritual
    # dele (banho/dentes do filho) continua mandando.
    if _ritual and _ritual.total_cesta() > 0 \
            and _perto(POS_CESTA, 1.05) \
            and _olhando_para(POS_CESTA
                + Vector3(0.0, 0.40, 0.0)) \
            and not _pode_banho_filho() \
            and not _pode_dentes_filho():
        return {}
    # escova esquecida na pia: guardar (B1.2, falha suave)
    if _onde["escova_mae"] == "pia" \
            and _perto(POS_PIA, 1.25):
        return {"tipo": "banheiro_passo",
            "id": "passo:avulso:guardar_escova_pia",
            "duracao": 0.0,
            "rotulo": "T — guardar a escova que ficou "
                + "na pia"}
    # entradas por prioridade de intenção: ritual dele
    # manda; na pia, olhar o espelho/armário aberto é
    # escovar os dentes dela, olhar a torneira é lavar o
    # rosto; no box, banho dela
    var candidatos: Array = []
    if _pode_banho_filho():
        candidatos.append([0, "banho_filho",
            "dar banho nele passo a passo"
            + (" (está sujo)" if _ritual.filho_sujo()
                else "")])
    if _pode_dentes_filho():
        candidatos.append([0, "dentes_filho",
            "escovar os dentes dele passo a passo"])
    if _perto(POS_ARMARIO, 1.25) and (
            casa.esta_ligado("banheiro_espelho")
            or _olhando_para(POS_ARMARIO + Vector3(
                0.0, 1.5, 0.0))):
        candidatos.append([1, "dentes_mae",
            "escovar os dentes dela passo a passo"
            + (" (de novo)" if _dentes_mae_hoje else "")])
    if _perto(POS_BOX_FORA, 1.10) \
            and not _logica.no_colo():
        # junto da pia quem manda e o rosto; junto do
        # box, o banho (ancora mais perto decide)
        candidatos.append([
            2 if _dist(POS_BOX_FORA) < _dist(POS_PIA)
                else 4, "banho_mae",
            "tomar banho passo a passo"
            + (" (de novo)" if _banho_mae_hoje else "")])
    if _perto(POS_PIA, 1.25):
        candidatos.append([3, "rosto_maos",
            "lavar o rosto e as mãos"])
    if candidatos.is_empty():
        return {}
    candidatos.sort_custom(
        func(a, b): return int(a[0]) < int(b[0]))
    return _acao_entrada(String(candidatos[0][1]),
        String(candidatos[0][2]))


func _tipo_prompt(rotina: String) -> String:
    # tipo do K24 preservado: prompt/touch/checks leem igual
    if rotina in ["banho_filho", "dentes_filho"]:
        return rotina
    return "banheiro_passo"


func _nome_rotina() -> String:
    return {"banho_mae": "Banho dela",
        "dentes_mae": "Dentes dela",
        "dentes_filho": "Dentes dele",
        "banho_filho": "Banho dele",
        "rosto_maos": "Lavar o rosto",
        "lavar_maos": "Lavar as mãos"}.get(_rotina,
            "Banheiro")


func _acao_entrada(rotina: String,
        rotulo: String) -> Dictionary:
    # o primeiro T já executa o primeiro passo (sem tela
    # de confirmação): monta a rotina e devolve o passo 1
    var passos := _montar_passos(rotina)
    if passos.is_empty():
        return {}
    return {"tipo": _tipo_prompt(rotina),
        "id": "passo:%s:%s" % [rotina, passos[0]["id"]],
        "duracao": float(passos[0]["dur"]),
        "rotulo": "T — %s · %s (1/%d)" % [rotulo,
            passos[0]["rotulo"], passos.size()]}


func _pode_banho_filho() -> bool:
    if _ritual == null or _logica.no_colo():
        return false
    var filho = _main._filho
    if filho.esta_dormindo():
        return false
    var d: Vector3 = filho.global_position \
        - _main._jogador.global_position
    d.y = 0.0
    return _perto(POS_BOX_FORA, 1.60) and d.length() <= 2.6 \
        and (_ritual.filho_sujo()
            or _logica.hora_min >= HORA_BANHO_FILHO) \
        and not (bool(_ritual._banho_hoje)
            and not _ritual.filho_sujo())


func _pode_dentes_filho() -> bool:
    if _ritual == null or _logica.no_colo():
        return false
    var filho = _main._filho
    if filho.esta_dormindo() \
            or bool(_ritual._dentes_hoje):
        return false
    var d: Vector3 = filho.global_position \
        - _main._jogador.global_position
    d.y = 0.0
    return _perto(POS_ARMARIO, 1.35) and d.length() <= 2.4 \
        and (bool(_ritual._banho_hoje)
            or _logica.hora_min >= HORA_DENTES_FILHO)


# ---------- execução dos passos ----------

## Canal de passo começou: encena pose/prop (a mão que age
## é a dela, B0/B0.2). Interromper desfaz só a pose; o
## passo continua pendente, como na cozinha.
func ao_iniciar_canal(tipo: String, id: String) -> void:
    if tipo != "banheiro_passo":
        return
    var pose := _pose_do_passo(id)
    if pose != &"":
        _renovar_pose(pose)


func _pose_do_passo(id: String) -> StringName:
    var passo := id.get_slice(":", 2)
    match passo:
        "escovar":
            return &"escovar_dentes"
        "lavar_rosto", "lavar_maos", "enxaguar_boca":
            return &"lavar_rosto"
        "ensaboar", "ensaboar_filho", "enxaguar", \
                "enxaguar_filho":
            return &"ensaboar"
        "sair_enxugar", "enxugar_filho", "enxugar_rosto":
            return &"enxugar_toalha"
    return &""


func _renovar_pose(pose: StringName) -> void:
    var pose_no = _main._jogador.get("_pose_bracos")
    if pose_no and pose_no.has_method(
            "definir_pose_externa"):
        pose_no.definir_pose_externa(pose, 0.5)


## Passo concluído (canal terminou ou T instantâneo).
## id = "passo:<rotina>:<passo>".
func concluir_passo(id: String) -> void:
    var rotina := id.get_slice(":", 1)
    var passo := id.get_slice(":", 2)
    if rotina == "vaso" and passo == "se_limpar":
        _vaso_limpou = true
        _main._avisar("Se limpou — E levanta e dá descarga")
        return
    if rotina == "avulso" \
            and passo == "guardar_escova_pia":
        _onde["escova_mae"] = "armario"
        _atualizar_props()
        _main._avisar("Escova guardada no armário")
        return
    if _rotina == "":
        _comecar_rotina(rotina)
    if _rotina != rotina or _passo >= _passos.size() \
            or String(_passos[_passo]["id"]) != passo:
        return  # passo fora de ordem não avança nada
    _efeito_passo(rotina, passo)
    _passo += 1
    _atualizar_props()
    if _passo >= _passos.size():
        _concluir_rotina(rotina)
    _logica._atualizar_prompt_logica()


func _efeito_passo(rotina: String, passo: String) -> void:
    var casa = _casa()
    var filho = _main._filho
    match passo:
        "fechar_porta":
            if not _porta_fechada():
                _main._alternar_porta("banheiro")
            _pensar("agora sim, um minuto pra mim")
        "tirar_roupa":
            _roupa_antes = _main._jogador.roupa_indice()
            _despida_mae = true
            _onde["toalha"] = "gancho"
            _pensar("toalha enrolada, porta fechada")
        "tirar_roupa_filho":
            _despido_filho = true
            filho.set_expressao(&"feliz")
        "abrir_box":
            if not casa.esta_ligado("banheiro_porta_box"):
                casa.alternar("banheiro_porta_box", true)
        "entrar_box":
            _main._jogador.ir_para(
                Vector3(POS_BOX.x, 0.05, -2.62),
                Vector3(POS_BOX.x, 1.0, -3.10))
            if casa.esta_ligado("banheiro_porta_box"):
                casa.alternar("banheiro_porta_box", true)
        "chamar_filho":
            filho.ir_para_ponto(
                Vector2(POS_BOX_FORA.x, -POS_BOX_FORA.z),
                Vector2(POS_BOX.x, -POS_BOX.z))
            filho.set_expressao(&"feliz")
            _main._avisar("“Vem, filho, hora do banho”")
        "colocar_box":
            filho.ir_para_ponto(
                Vector2(POS_BOX.x, -POS_BOX.z),
                Vector2(POS_BOX.x, -POS_BOX.z - 1.0))
            if casa.esta_ligado("banheiro_porta_box"):
                casa.alternar("banheiro_porta_box", true)
        "ligar_chuveiro":
            if not casa.esta_ligado("banheiro_chuveiro"):
                casa.alternar("banheiro_chuveiro", true)
            _molhada = rotina == "banho_mae"
            if rotina == "banho_filho":
                _onde["sabonete"] = "mao"
        "ensaboar", "ensaboar_filho":
            _onde["sabonete"] = "mao"
            _molhada = _molhada or rotina == "banho_mae"
        "enxaguar", "enxaguar_filho":
            _onde["sabonete"] = "box"
        "desligar_chuveiro":
            if casa.esta_ligado("banheiro_chuveiro"):
                casa.alternar("banheiro_chuveiro", true)
        "sair_enxugar":
            if not casa.esta_ligado("banheiro_porta_box"):
                casa.alternar("banheiro_porta_box", true)
            _main._jogador.ir_para(
                Vector3(POS_BOX_FORA.x, 0.05,
                    POS_BOX_FORA.z),
                Vector3(POS_BOX.x, 0.9, POS_BOX.z))
            _onde["toalha"] = "mao"
            _molhada = false
        "enxugar_filho":
            if not casa.esta_ligado("banheiro_porta_box"):
                casa.alternar("banheiro_porta_box", true)
            filho.ir_para_ponto(
                Vector2(POS_BOX_FORA.x, -POS_BOX_FORA.z),
                Vector2(POS_BOX.x, -POS_BOX.z))
            _onde["toalha"] = "mao"
        "vestir":
            _despida_mae = false
            _onde["toalha"] = "gancho"
            # limpa se houver: a próxima variante; o poll
            # K33 põe a antiga na cesta e pula a suja (B3.3)
            _main._jogador.trocar_roupa_proxima()
        "vestir_filho":
            _despido_filho = false
            _onde["toalha"] = "gancho"
            filho.trocar_roupa_proxima()
            filho.set_expressao(&"feliz")
        "abrir_armario":
            if not casa.esta_ligado("banheiro_espelho"):
                casa.alternar("banheiro_espelho", true)
            if _onde["escova_mae"] == "armario" \
                    and rotina == "dentes_mae":
                _pensar("onde eu deixei a escova? Ah, "
                    + "no armário")
        "pegar_escova":
            _onde["escova_filho" if rotina
                == "dentes_filho" else "escova_mae"] = "mao"
        "pegar_pasta":
            _onde["pasta"] = "mao"
        "pasta_na_escova":
            _main._avisar("Pasta na escova — guarda a pasta")
        "guardar_pasta":
            _onde["pasta"] = "armario"
        "escovar":
            if rotina == "dentes_filho":
                filho.ir_para_ponto(
                    Vector2(POS_PIA.x + 0.35, -POS_PIA.z),
                    Vector2(POS_PIA.x, -POS_PIA.z))
        "enxaguar_boca":
            if not casa.esta_ligado("banheiro_torneira"):
                casa.alternar("banheiro_torneira", true)
            _fechar_torneira_depois()
        "lavar_escova":
            if not casa.esta_ligado("banheiro_torneira"):
                casa.alternar("banheiro_torneira", true)
            _fechar_torneira_depois()
        "guardar_escova":
            _onde["escova_filho" if rotina
                == "dentes_filho" else "escova_mae"] \
                = "armario"
        "fechar_armario":
            if casa.esta_ligado("banheiro_espelho"):
                casa.alternar("banheiro_espelho", true)
        "abrir_torneira":
            if not casa.esta_ligado("banheiro_torneira"):
                casa.alternar("banheiro_torneira", true)
        "fechar_torneira":
            if casa.esta_ligado("banheiro_torneira"):
                casa.alternar("banheiro_torneira", true)
        "enxugar_rosto":
            _onde["toalha"] = "gancho"


## Enxaguar/lavar escova liga a torneira (som dela) e ela
## fecha sozinha no fim do gesto — sem passo extra bobo.
func _fechar_torneira_depois() -> void:
    await get_tree().create_timer(1.6, false).timeout
    var casa = _casa()
    if casa and _rotina in ["dentes_mae", "dentes_filho"] \
            and casa.esta_ligado("banheiro_torneira"):
        casa.alternar("banheiro_torneira", true)


func _concluir_rotina(rotina: String) -> void:
    _rotina = ""
    _passos = []
    _passo = 0
    _molhada = false
    match rotina:
        "banho_mae":
            _banho_mae_hoje = true
            _banhos_mae_dia += 1
            _logica.mae["higiene"] = clampf(
                float(_logica.mae["higiene"]) + 25.0,
                0.0, 100.0)
            _logica.mae["beleza"] = clampf(
                float(_logica.mae["beleza"]) + 10.0,
                0.0, 100.0)
            _logica._registrar_feito("tomou banho")
            # B4.1: pausa de verdade na escada T3.9
            var alivio: Dictionary = \
                _logica.alivios_estresse.registrar("banho", {
                    "dia": _logica.dia,
                    "hora_min": _logica.hora_min,
                    "estresse": float(
                        _logica.mae["estresse"]),
                    "completo": true})
            if bool(alivio.get("ok", false)):
                _logica.mae["estresse"] = float(
                    alivio["estresse_depois"])
                _main._avisar(String(alivio["texto"]))
            else:
                _main._avisar("Banho tomado — limpinha "
                    + "e de roupa trocada")
        "dentes_mae":
            _dentes_mae_hoje = true
            _logica.mae["higiene"] = clampf(
                float(_logica.mae["higiene"]) + 8.0,
                0.0, 100.0)
            _logica._registrar_feito(
                "escovou os dentes dela")
            _main._avisar("Dentes escovados — hálito "
                + "de gente de novo")
        "rosto_maos", "lavar_maos":
            _precisa_lavar_maos = false
            _logica._registrar_feito(
                "lavou o rosto e as mãos"
                if rotina == "rosto_maos"
                else "lavou as mãos")
            var alivio2: Dictionary = \
                _logica.alivios_estresse.registrar(
                    "lavar_rosto", {
                        "dia": _logica.dia,
                        "hora_min": _logica.hora_min,
                        "estresse": float(
                            _logica.mae["estresse"])})
            if bool(alivio2.get("ok", false)):
                _logica.mae["estresse"] = float(
                    alivio2["estresse_depois"])
            _main._avisar("Rosto lavado — acorda um pouco"
                if rotina == "rosto_maos"
                else "Mãos lavadas")
        "banho_filho":
            # efeitos do K24 (higiene/atenção/registro)
            _ritual.concluir_canal("banho_filho")
        "dentes_filho":
            _ritual.concluir_canal("dentes_filho")
    _atualizar_props()
    _logica._atualizar_celular(true)


# ---------- processo: encenação e B2 ----------

func _process(delta: float) -> void:
    if _main == null:
        return
    _atualizar_props()
    _atualizar_censura_posicao()
    # pose do passo renova enquanto o canal corre (B0)
    var canal: Dictionary = _logica._canal \
        if _logica else {}
    if String(canal.get("tipo", "")) == "banheiro_passo":
        var pose := _pose_do_passo(
            String(canal.get("id", "")))
        if pose != &"":
            _renovar_pose(pose)
    # filho fica na âncora durante a rotina dele (a ronda
    # não rouba o banho/dentes no meio, igual ao K24)
    if _rotina == "banho_filho" and _passo >= 3:
        _ancorar_filho(POS_BOX if _passo < 8
            else POS_BOX_FORA)
        if _ritual and _ritual._espuma:
            var ensaboando := passo_atual() in [
                "ensaboar_filho", "enxaguar_filho"] \
                or _despido_filho
            _ritual._espuma.visible = ensaboando
            if ensaboando:
                _ritual._espuma.global_position = \
                    _main._filho.global_position \
                    + Vector3(0.0, 1.12, 0.0)
    elif _rotina == "dentes_filho" and _passo >= 5:
        _ancorar_filho(POS_PIA + Vector3(0.35, 0.0, 0.0))
    elif _ritual and _ritual._espuma \
            and _ritual._espuma.visible \
            and String(canal.get("tipo", "")) \
                != "banho_filho" and _vista_foto == "":
        _ritual._espuma.visible = false
    _poll_t += delta
    if _poll_t < 0.25:
        return
    _poll_t = 0.0
    _poll_vaso()
    # sair do banheiro no meio falha suave (sem travar) --
    # vale tambem em teste/logica inativa: rotina vazada
    # deixava a torneira ligada pra sempre (Ajuste 5
    # iniciava rosto_maos, limpava o canal e saia)
    if _rotina != "" and not _mae_no_banheiro():
        _cancelar_rotina("depois eu termino isso…")
    if _em_teste() or not _logica.ativo \
            or _logica.estado != "dia":
        return
    _poll_bater_porta(0.25)
    _poll_pensamentos(0.25)


func _ancorar_filho(pos: Vector3) -> void:
    var filho = _main._filho
    var alvo := Vector3(pos.x, 0.02, pos.z)
    if filho.global_position.distance_to(alvo) > 0.02:
        filho.global_position = alvo
    filho.velocity = Vector3.ZERO


## B1.4: descarga terminou -> lavar as mãos entra no fluxo;
## não se limpou lê na higiene (suave, proposta -3).
func _poll_vaso() -> void:
    var casa = _casa()
    if casa == null:
        return
    var usando: bool = casa.usando_vaso()
    if usando and not _vaso_antes:
        _vaso_limpou = false
    if _vaso_antes and not usando:
        _precisa_lavar_maos = true
        if not _vaso_limpou and _logica.ativo:
            _logica.mae["higiene"] = clampf(
                float(_logica.mae["higiene"]) - 3.0,
                0.0, 100.0)
            _pensar("esqueci de me limpar direito…")
        _pensar("agora lavar as mãos")
    _vaso_antes = usando


## B2.1 condição pura (checkável): mãe trancada dentro,
## filho acordado fora, sem colo e sem rotina com ele.
static func deve_bater(mae_dentro: bool,
        porta_fechada: bool, filho_acordado: bool,
        filho_fora: bool, no_colo: bool,
        rotina_com_ele: bool) -> bool:
    return mae_dentro and porta_fechada \
        and filho_acordado and filho_fora \
        and not no_colo and not rotina_com_ele


func _poll_bater_porta(delta: float) -> void:
    var filho = _main._filho
    var quer: bool = deve_bater(_mae_no_banheiro(),
        _porta_fechada(), not filho.esta_dormindo(),
        not _no_banheiro(filho.global_position),
        _logica.no_colo(),
        _rotina in ["banho_filho", "dentes_filho"]) \
        and filho.ativo and not filho.esperando_mae() \
        and filho.sentado_em == ""
    if not quer:
        if _batendo:
            _batendo = false
            _batendo_t = 0.0
            if not _porta_fechada() \
                    and not filho.esta_dormindo():
                # abriu: acalma (atenção que já existe)
                _logica.filho_nec["atencao"] = clampf(
                    float(_logica.filho_nec["atencao"])
                    - 12.0, 0.0, 100.0)
                filho.set_expressao(&"aliviado")
                _pensar("pronto, filho, a mãe tá aqui")
            filho.iniciar_ronda(1)
        return
    if not _batendo:
        _batendo = true
        _batendo_t = 0.0
        _batida_t = 0.0
        if not filho.ir_ate_alvo(POS_PORTA_FORA):
            _batendo = false
            return
        _pensar("ele já percebeu que eu tranquei…")
    _batendo_t += delta
    var d: Vector3 = filho.global_position - POS_PORTA_FORA
    d.y = 0.0
    if d.length() > 0.60:
        if _batendo_t > 14.0:
            # não achou caminho: desiste suave, sem teleporte
            _batendo = false
            filho.iniciar_ronda(1)
        return
    # chegou: bate e chora até abrir
    filho.olhar_para_ponto(
        Vector3(5.55, 0.9, POS_PORTA_FORA.z))
    filho.set_expressao(&"chorando")
    _batida_t -= delta
    if _batida_t <= 0.0:
        _batida_t = 1.6
        filho.alcancar_alto()
        Audio.efeito("selecionar_moveis", -7.0, true)
    # demorar lê nos sistemas atuais, sem punição nova:
    # demanda dele sobe e o estresse dela acompanha devagar
    _logica.filho_nec["atencao"] = clampf(
        float(_logica.filho_nec["atencao"])
        + delta * 0.55, 0.0, 100.0)
    if _batendo_t > 20.0:
        _logica.mae["estresse"] = clampf(
            float(_logica.mae["estresse"])
            + delta * 0.10, 0.0, 100.0)


## B4.2: pensamento curto no lugar de texto indicativo,
## com cooldown longo pra não virar spam de HUD.
func _poll_pensamentos(delta: float) -> void:
    _pensamento_t -= delta
    if _pensamento_t > 0.0 or _rotina != "":
        return
    var mae: Dictionary = _logica.mae
    if float(mae.get("banheiro", 0.0)) >= 78.0 \
            and not _mae_no_banheiro():
        _pensar("preciso ir no banheiro")
        _pensamento_t = 120.0
    elif float(mae.get("higiene", 100.0)) <= 32.0 \
            and not _banho_mae_hoje:
        _pensar("preciso tomar banho… quando ele dormir. "
            + "Se hoje não der, amanhã eu tento — "
            + "só não vou me sentir tão bem")
        _pensamento_t = 180.0
    elif _ritual and _ritual.filho_sujo() \
            and _logica.hora_min >= HORA_BANHO_FILHO \
            and not _mae_no_banheiro():
        _pensar("ele tá sujinho… banho hoje, se der tempo")
        _pensamento_t = 240.0
    elif _mae_no_banheiro() and not _dentes_mae_hoje \
            and _onde["escova_mae"] == "armario" \
            and _logica.hora_min < 600.0:
        _pensar("onde eu deixei a escova? Ah, no armário")
        _pensamento_t = 180.0


# ---------- dia / save ----------

func reiniciar_campanha() -> void:
    _cancelar_rotina("")
    _banho_mae_hoje = false
    _dentes_mae_hoje = false
    _banhos_mae_dia = 0
    _precisa_lavar_maos = false
    _onde = {"escova_mae": "armario",
        "escova_filho": "armario", "pasta": "armario",
        "sabonete": "box", "toalha": "gancho"}
    _atualizar_props()


func ao_comecar_dia() -> void:
    _cancelar_rotina("")
    _banho_mae_hoje = false
    _dentes_mae_hoje = false
    _banhos_mae_dia = 0
    _precisa_lavar_maos = false
    _batendo = false


func ao_fechar_dia() -> void:
    _cancelar_rotina("")
    _batendo = false


func estado_save() -> Dictionary:
    return {"banho_mae_hoje": _banho_mae_hoje,
        "dentes_mae_hoje": _dentes_mae_hoje,
        "banhos_mae_dia": _banhos_mae_dia,
        "onde": _onde.duplicate()}


func aplicar_estado_save(dados: Dictionary) -> void:
    _cancelar_rotina("")
    _banho_mae_hoje = bool(dados.get("banho_mae_hoje",
        false))
    _dentes_mae_hoje = bool(dados.get("dentes_mae_hoje",
        false))
    _banhos_mae_dia = int(dados.get("banhos_mae_dia", 0))
    var onde: Dictionary = dados.get("onde", {})
    for prop in _onde:
        var lugar := String(onde.get(prop, _onde[prop]))
        # mão não atravessa save: volta pro lugar dela
        _onde[prop] = lugar if lugar != "mao" \
            else ("armario" if prop.begins_with("escova")
                or prop == "pasta" else
                "box" if prop == "sabonete" else "gancho")
    _atualizar_props()


func medidas() -> Dictionary:
    var tris := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D \
                and (no as MeshInstance3D).mesh:
            tris += 24
        pilha.append_array(no.get_children())
    return {"tris_props": tris}


# ---------- props leves (B0.2: objeto na mão) ----------

func _mat(cor: Color, alfa := 1.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(cor.r, cor.g, cor.b, alfa)
    m.roughness = 0.75
    if alfa < 1.0:
        m.transparency = \
            BaseMaterial3D.TRANSPARENCY_ALPHA
    return m


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3,
        mat: Material, nome: String) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = tamanho
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = mat
    mi.name = nome
    # leveza (G6) classifica por caixa na posicao inicial:
    # prop/toalha/censura se movem -> BIT_SEMPRE (1)
    mi.set_meta("leveza_bits", 1)
    mi.layers = 1
    pai.add_child(mi)
    return mi


func _cilindro(pai: Node3D, pos: Vector3, raio: float,
        altura: float, mat: Material,
        nome: String) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = raio
    mesh.bottom_radius = raio
    mesh.height = altura
    mesh.radial_segments = 14
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return mi


## Escova/pasta/sabonete/toalha lowpoly procedural (sem
## asset novo, sem crédito): ~15 caixas/cilindros no total,
## visíveis só no armário aberto, na mão ou onde ficaram.
## Nome "Corpo..." fora da fusao estatica da leveza (G6):
## prop/toalha/censura se movem, nao podem fundir na pose
## inicial (mesmo remedio dos paineis do box).
func _construir_props() -> void:
    var rosa := _mat(Color(0.92, 0.45, 0.62))
    var azul := _mat(Color(0.30, 0.55, 0.95))
    var branco := _mat(Color(0.96, 0.97, 0.98))
    var verde := _mat(Color(0.35, 0.75, 0.50))
    var creme := _mat(Color(0.98, 0.90, 0.72))
    var toalha_mat := _mat(Color(0.55, 0.80, 0.85))
    for dados in [["escova_mae", rosa],
            ["escova_filho", azul]]:
        var escova := Node3D.new()
        escova.name = "CorpoProp_" + dados[0]
        add_child(escova)
        # cabo ao longo de +Y (dedos), cerdas na ponta
        _caixa(escova, Vector3(0.0, 0.075, 0.0),
            Vector3(0.022, 0.15, 0.014), dados[1], "CorpoCabo")
        _caixa(escova, Vector3(0.0, 0.16, 0.0),
            Vector3(0.026, 0.035, 0.018), dados[1],
            "Cabeca")
        _caixa(escova, Vector3(0.0, 0.16, -0.016),
            Vector3(0.022, 0.030, 0.014), branco, "CorpoCerdas")
        _props[dados[0]] = escova
    var pasta := Node3D.new()
    pasta.name = "CorpoProp_pasta"
    add_child(pasta)
    _caixa(pasta, Vector3(0.0, 0.055, 0.0),
        Vector3(0.045, 0.11, 0.028), verde, "Tubo")
    _caixa(pasta, Vector3(0.0, 0.055, -0.016),
        Vector3(0.036, 0.07, 0.004), branco, "Rotulo")
    _cilindro(pasta, Vector3(0.0, 0.125, 0.0), 0.016,
        0.03, branco, "TampaPasta")
    _props["pasta"] = pasta
    var sabonete := Node3D.new()
    sabonete.name = "CorpoProp_sabonete"
    add_child(sabonete)
    _caixa(sabonete, Vector3.ZERO,
        Vector3(0.085, 0.028, 0.055), creme, "Barra")
    _caixa(sabonete, Vector3(0.0, 0.016, 0.0),
        Vector3(0.06, 0.006, 0.036), branco, "Espuma")
    _props["sabonete"] = sabonete
    var toalha := Node3D.new()
    toalha.name = "CorpoProp_toalha"
    add_child(toalha)
    _caixa(toalha, Vector3.ZERO,
        Vector3(0.20, 0.05, 0.14), toalha_mat, "Dobrada")
    _caixa(toalha, Vector3(0.0, 0.028, 0.0),
        Vector3(0.18, 0.012, 0.12), branco, "BarraToalha")
    _props["toalha"] = toalha
    # toalha enrolada no corpo (censura total dele, leitura
    # dela): cilindro leve ao redor do torso, modelo sempre
    # vestido por baixo — nudez não existe no jogo
    _toalha_corpo_mae = Node3D.new()
    _toalha_corpo_mae.name = "CorpoToalhaMae"
    add_child(_toalha_corpo_mae)
    _cilindro(_toalha_corpo_mae, Vector3(0.0, 0.92, 0.0),
        0.305, 0.80, toalha_mat, "CorpoToalhaEnrolada")
    _caixa(_toalha_corpo_mae, Vector3(0.0, 1.24, 0.23),
        Vector3(0.16, 0.07, 0.03), branco, "NoToalha")
    _toalha_corpo_mae.visible = false
    _toalha_filho = Node3D.new()
    _toalha_filho.name = "CorpoToalhaFilho"
    add_child(_toalha_filho)
    _cilindro(_toalha_filho, Vector3(0.0, 0.68, 0.0),
        0.21, 0.58, toalha_mat, "CorpoToalhaEnroladaFilho")
    _toalha_filho.visible = false
    # censura dela sobre o torso (A/B tarja/pixelado/blur)
    _censura_mae = Node3D.new()
    _censura_mae.name = "CorpoCensuraMae"
    add_child(_censura_mae)
    _censura_mae.visible = false
    _aplicar_censura_visual()
    _atualizar_props()


func _aplicar_censura_visual() -> void:
    if _censura_mae == null:
        return
    for filho_no in _censura_mae.get_children():
        filho_no.queue_free()
    var mat: Material
    match _censura_modo:
        "pixelado":
            var shader := Shader.new()
            shader.code = "shader_type spatial;\n" \
                + "render_mode unshaded;\n" \
                + "float hash(vec2 p){return fract(" \
                + "sin(dot(p,vec2(127.1,311.7)))" \
                + "*43758.5453);}\n" \
                + "void fragment(){\n" \
                + "vec2 cel=floor(UV*vec2(7.0,11.0));\n" \
                + "float h=hash(cel);\n" \
                + "ALBEDO=mix(vec3(0.85,0.62,0.48)," \
                + "vec3(0.55,0.80,0.85),step(0.45,h));\n" \
                + "}"
            var sm := ShaderMaterial.new()
            sm.shader = shader
            mat = sm
        "blur":
            # véu fosco (sem blur de cena no leve)
            mat = _mat(Color(0.92, 0.95, 0.98), 0.62)
        _:  # tarja: padrão mais seguro, opaca
            mat = _mat(Color(0.05, 0.05, 0.06))
    _caixa(_censura_mae, Vector3(0.0, 0.86, 0.0),
        Vector3(0.36, 0.58, 0.02), mat, "Censura")


func _atualizar_censura_posicao() -> void:
    if _toalha_corpo_mae == null:
        return
    var jogador = _main._jogador
    _toalha_corpo_mae.visible = _despida_mae
    _censura_mae.visible = _despida_mae
    if _despida_mae:
        var frente: Vector3 = \
            -jogador.global_transform.basis.z
        frente.y = 0.0
        frente = frente.normalized() \
            if frente.length() > 0.01 \
            else Vector3(0.0, 0.0, -1.0)
        _toalha_corpo_mae.global_position = \
            jogador.global_position
        _toalha_corpo_mae.rotation.y = jogador.rotation.y
        _censura_mae.global_position = \
            jogador.global_position + frente * 0.20
        _censura_mae.rotation.y = jogador.rotation.y
    _toalha_filho.visible = _despido_filho
    if _despido_filho:
        _toalha_filho.global_position = \
            _main._filho.global_position
        _toalha_filho.rotation.y = _main._filho.rotation.y


## Prop onde está: mão direita (osso, B0.2 — mesmo desenho
## do props_mao), armário (só aberto), pia, box ou gancho.
func _atualizar_props() -> void:
    if _props.is_empty() or _main == null:
        return
    var casa = _casa()
    var armario_aberto: bool = casa != null \
        and casa.esta_ligado("banheiro_espelho")
    var lugares := {
        "armario_escova_mae": Vector3(5.92, 1.30, -0.18),
        "armario_escova_filho": Vector3(6.02, 1.30, -0.18),
        "armario_pasta": Vector3(6.18, 1.30, -0.18),
        "pia": Vector3(6.32, 0.90, -0.42),
        "box": Vector3(5.78, 1.02, -2.92),
        "gancho": Vector3(7.38, 1.35, -1.55),
    }
    for nome in _props:
        var prop: Node3D = _props[nome]
        var onde := String(_onde[nome])
        match onde:
            "mao":
                prop.visible = true
                prop.global_transform = _pose_mao(nome)
            "armario":
                prop.visible = armario_aberto
                var chave: String = "armario_" + nome
                prop.global_position = lugares.get(chave,
                    lugares["pia"])
                prop.rotation = Vector3(0.0, 0.0, 0.0)
            "pia":
                prop.visible = true
                prop.global_position = lugares["pia"] \
                    + Vector3(0.05 if nome == "pasta"
                        else 0.0, 0.0,
                        0.06 if nome == "escova_filho"
                            else 0.0)
                prop.rotation = Vector3(PI / 2.0, 0.0, 0.4)
            "box":
                prop.visible = true
                prop.global_position = lugares["box"]
                prop.rotation = Vector3.ZERO
            "gancho":
                prop.visible = true
                prop.global_position = lugares["gancho"]
                prop.rotation = Vector3(0.25, -PI / 2.0, 0.0)


## Osso da mão direita -> pose do prop (eixos Mixamo do
## props_mao: Y pulso->dedos, Z dorso). Escova/pasta ao
## longo dos dedos; sabonete/toalha na palma.
func _pose_mao(nome: String) -> Transform3D:
    if _esqueleto == null or _osso_direita < 0:
        return Transform3D(Basis.IDENTITY,
            _main._jogador.global_position
            + Vector3(0.0, 1.0, 0.0))
    var mundo: Transform3D = _esqueleto.global_transform \
        * _esqueleto.get_bone_global_pose(_osso_direita)
    var b := mundo.basis.orthonormalized()
    if nome.begins_with("escova") or nome == "pasta":
        return Transform3D(Basis(b.x, b.y, b.z),
            mundo.origin + b.y * 0.015 - b.z * 0.012)
    return Transform3D(Basis(b.x, b.z, -b.y),
        mundo.origin + b.y * 0.055 - b.z * 0.030)


# ---------- foto e check focado (dev) ----------

func preparar_foto(vista: String) -> void:
    _vista_foto = vista
    var jogador = _main._jogador
    for hud in [_main._ajuda, _main._legenda,
            _main._titulo]:
        if hud:
            hud.visible = false
    _main._montar_layout_video()
    if not _main._portas["banheiro"]["aberta"]:
        _main._alternar_porta("banheiro")
    match vista:
        "lista7_banheiro":
            # ela na pia escovando (braço 1ª pessoa + escova
            # na mão + espelho), filho de toalha/espuma no box
            jogador.definir_visao(false, true)
            _main._deitada_em = ""
            jogador.definir_deitada(false)
            jogador._acao_atual = &""
            jogador._acao_alvo = 0.0
            jogador.ir_para(Vector3(6.10, 0.05, -1.32),
                Vector3(6.10, 1.05, -0.20))
            _casa().alternar("banheiro_espelho", true)
            _comecar_rotina("dentes_mae")
            _passo = 5  # escovar
            _onde["escova_mae"] = "mao"
            _logica.estado = "dia"
            _logica._iniciar_canal("banheiro_passo",
                "escovando os dentes dela", 30.0,
                "passo:dentes_mae:escovar")
            _main._filho.ir_para_ponto(
                Vector2(POS_BOX.x, -POS_BOX.z),
                Vector2(POS_BOX.x, -POS_BOX.z - 1.0))
            _despido_filho = true
            if _ritual and _ritual._espuma:
                _ritual._espuma.visible = true
                _ritual._espuma.global_position = \
                    _main._filho.global_position \
                    + Vector3(0.0, 1.12, 0.0)
        "lista7_banho_dela":
            # 3ª pessoa: toalha + censura (tarja) no box,
            # chuveiro ligado — A/B da decisão 1
            # fora do box (camera 3a nao cabe la dentro):
            # toalha + censura em frente ao espelho, no
            # passo de se enxugar/vestir
            jogador.definir_visao(true, true)
            _main._deitada_em = ""
            jogador.definir_deitada(false)
            jogador._acao_atual = &""
            jogador._acao_alvo = 0.0
            jogador.ir_para(Vector3(6.35, 0.05, -1.55),
                Vector3(5.50, 1.00, -1.60))
            jogador.braco.spring_length = 1.15
            _despida_mae = true
            _onde["toalha"] = "mao"
            _logica.estado = "dia"
            _logica._iniciar_canal("banheiro_passo",
                "se enxugando com a toalha", 30.0,
                "passo:banho_mae:sair_enxugar")
    _atualizar_props()
    _atualizar_censura_posicao()


## Check focado da Lista 7 (--teste-lista7): dirige as
## rotinas passo a passo pela API real (ação T + concluir
## passo), sem rodar a suíte inteira.
func testar() -> void:
    await get_tree().create_timer(1.8).timeout
    var checks := {}
    _main._montar_layout_video()
    _main._filho.definir_ativo(false)
    _main._gato.definir_ativo(false)
    if not _logica.ativo:
        _logica.iniciar_campanha()
    _main._deitada_em = ""
    _main._jogador.definir_deitada(false)
    _main._jogador.parar_animacao(false)
    _main._jogador.definir_visao(false, true)
    _main._jogador._acao_atual = &""
    _main._jogador._acao_alvo = 0.0
    _logica.estado = "dia"
    _logica.hora_min = 1125.0  # 18:45
    _logica.mae["estresse"] = 55.0
    var jogador = _main._jogador
    var filho = _main._filho
    var casa = _casa()
    if not _main._portas["banheiro"]["aberta"]:
        _main._alternar_porta("banheiro")
    # B1.4 privacidade: porta aberta recusa o vaso
    jogador.ir_para(Vector3(7.02, 0.05, -1.30),
        Vector3(7.02, 0.46, -0.54))
    await get_tree().physics_frame
    checks["vaso_porta_aberta_recusa"] = \
        not casa.alternar("banheiro_tampa_vaso") \
        and not casa.usando_vaso()
    _main._alternar_porta("banheiro")  # fecha
    checks["vaso_porta_fechada_aceita"] = \
        casa.alternar("banheiro_tampa_vaso") \
        and casa.usando_vaso()
    casa.cancelar_vaso()
    _main._alternar_porta("banheiro")  # abre de novo
    # B1.2 dentes dela: passos até guardar no armário
    jogador.ir_para(Vector3(6.10, 0.05, -1.05),
        Vector3(6.10, 1.30, -0.20))
    if casa.esta_ligado("banheiro_espelho"):
        casa.alternar("banheiro_espelho", true)
    var passos_dentes := await _dirigir_rotina(
        "dentes_mae", 12)
    checks["dentes_mae_passos"] = passos_dentes >= 9 \
        and _dentes_mae_hoje \
        and _onde["escova_mae"] == "armario" \
        and _onde["pasta"] == "armario" \
        and not casa.esta_ligado("banheiro_espelho")
    # B0.2 escova na mão ancorada no osso
    _onde["escova_mae"] = "mao"
    _renovar_pose(&"escovar_dentes")
    await get_tree().create_timer(0.7).timeout
    var prop: Node3D = _props["escova_mae"]
    var mao_mundo: Vector3 = \
        (_esqueleto.global_transform
        * _esqueleto.get_bone_global_pose(
            _osso_direita)).origin
    checks["escova_na_mao_b02"] = prop.visible \
        and prop.global_position.distance_to(mao_mundo) \
            < 0.12
    _onde["escova_mae"] = "armario"
    # B1.1 banho dela completo + censura + alívio escada
    jogador.ir_para(Vector3(6.20, 0.05, -1.80),
        Vector3(6.05, 1.0, -2.65))
    var estresse_antes := float(_logica.mae["estresse"])
    var passos_banho := await _dirigir_rotina(
        "banho_mae", 14, true)
    checks["banho_mae_passos"] = passos_banho >= 8 \
        and _banho_mae_hoje and not _despida_mae \
        and not casa.esta_ligado("banheiro_chuveiro")
    checks["banho_alivio_escada"] = \
        float(_logica.mae["estresse"]) < estresse_antes
    # censura A/B reversível, padrão tarja
    checks["censura_ab"] = _censura_modo == "tarja" \
        and definir_censura("pixelado") \
        and definir_censura("blur") \
        and definir_censura("tarja") \
        and not definir_censura("nada")
    # B1.3 lavar o rosto
    jogador.ir_para(Vector3(6.10, 0.05, -1.05),
        Vector3(6.10, 0.80, -0.55))  # olhando a torneira
    if casa.esta_ligado("banheiro_espelho"):
        casa.alternar("banheiro_espelho", true)
    var passos_rosto := await _dirigir_rotina(
        "rosto_maos", 8)
    checks["rosto_maos_passos"] = passos_rosto >= 3 \
        and not casa.esta_ligado("banheiro_torneira")
    # B3.1 banho dele passo a passo (efeitos K24 no fim)
    _ritual._banho_hoje = false
    _logica.filho_nec["higiene"] = 70.0
    filho.ir_para_ponto(Vector2(6.05, 1.80),
        Vector2(6.05, 2.65))
    jogador.ir_para(Vector3(6.20, 0.05, -1.80),
        Vector3(6.05, 0.8, -2.65))
    var passos_filho := await _dirigir_rotina(
        "banho_filho", 16, true)
    checks["banho_filho_passos"] = passos_filho >= 8 \
        and bool(_ritual._banho_hoje) \
        and float(_logica.filho_nec["higiene"]) < 20.0 \
        and not _despido_filho
    # B3.2 dentes dele
    _ritual._dentes_hoje = false
    filho.ir_para_ponto(Vector2(6.45, 0.85),
        Vector2(6.10, 0.85))
    jogador.ir_para(Vector3(6.10, 0.05, -1.15),
        Vector3(6.10, 1.2, -0.20))
    var passos_dentes_filho := await _dirigir_rotina(
        "dentes_filho", 14)
    checks["dentes_filho_passos"] = \
        passos_dentes_filho >= 8 \
        and bool(_ritual._dentes_hoje) \
        and _onde["escova_filho"] == "armario"
    # B2.1 condição pura: dormindo não bate
    checks["filho_bate_condicao"] = deve_bater(
        true, true, true, true, false, false) \
        and not deve_bater(true, true, false, true,
            false, false) \
        and not deve_bater(true, false, true, true,
            false, false) \
        and not deve_bater(false, true, true, true,
            false, false)
    # B4.3 prompt traduz p/ controle/touch sem tecla
    var controles = _main.get_node_or_null(
        "ControlesSistema")
    if controles == null:
        for no in _main.get_children():
            if no.has_method("_traduzir_prompt"):
                controles = no
    var prompt_ok := true
    if controles:
        var disp_antes: String = controles._dispositivo
        controles._dispositivo = "controle"
        prompt_ok = controles._traduzir_prompt(
            "T — escovar os dentes dela (6/10)") \
            .begins_with("✕")
        controles._dispositivo = "touch"
        prompt_ok = prompt_ok and not controles \
            ._traduzir_prompt(
                "T — escovar os dentes dela (6/10)") \
            .contains("T —")
        controles._dispositivo = disp_antes
    checks["prompt_tres_dispositivos"] = prompt_ok
    # B0.2 item carregado (xicara) le na mao, fantasma
    # de posicionar continua sendo o no original
    var rotina_cozinha = _main._rotina
    rotina_cozinha.colocar_em("xicara_mae", "bancada",
        Vector3(2.60, 0.97, -5.60))
    var pegou: bool = rotina_cozinha.pegar("xicara_mae")
    await get_tree().create_timer(0.8).timeout
    var props_mao = jogador.get_node("PropsMao")
    var estado_props: Dictionary = \
        props_mao.estado_props()
    checks["item_carregado_na_mao_b02"] = pegou \
        and bool(estado_props.get(
            "item_mao_visivel", false)) \
        and String(estado_props.get("item_mao_id", "")) \
            == "rotina:xicara_mae"
    if rotina_cozinha.carregando() != "":
        rotina_cozinha.devolver()
    var ok := true
    for nome in checks:
        print("TESTE_LISTA7 ", nome, "=", checks[nome],
            " ", "OK" if checks[nome] else "FALHOU")
        ok = ok and bool(checks[nome])
    print("TESTE_LISTA7_FIM ", "OK" if ok else "FALHOU",
        " checks=", checks.size(), " tris_props=",
        medidas()["tris_props"])
    get_tree().quit()


## Dirige a rotina pela ação real: lê acao_banheiro,
## conclui o passo (canal vira conclusão direta no check).
func _dirigir_rotina(rotina: String, max_passos: int,
        seguir_ancora := false) -> int:
    var feitos := 0
    for i in max_passos:
        var acao := acao_banheiro()
        if acao.is_empty() \
                or String(acao.get("tipo", "")) == "info":
            # chega perto da âncora do passo e tenta de novo
            if _rotina == rotina \
                    and _passo < _passos.size():
                var ancora: Vector3 = \
                    _passos[_passo]["ancora"]
                _main._jogador.ir_para(
                    Vector3(ancora.x, 0.05, ancora.z
                        + 0.55),
                    ancora + Vector3(0.0, 1.0, 0.0))
                await get_tree().physics_frame
                acao = acao_banheiro()
            if acao.is_empty() or String(
                    acao.get("tipo", "")) == "info":
                break
        var id := String(acao.get("id", ""))
        if not id.begins_with("passo:" + rotina + ":"):
            break
        concluir_passo(id)
        feitos += 1
        await get_tree().physics_frame
        if _rotina == "":
            break  # rotina concluiu; nao recomeca
        if seguir_ancora and _rotina == rotina \
                and _passo < _passos.size():
            var ancora2: Vector3 = \
                _passos[_passo]["ancora"]
            _main._jogador.ir_para(
                Vector3(ancora2.x, 0.05, ancora2.z + 0.55),
                ancora2 + Vector3(0.0, 1.0, 0.0))
            await get_tree().physics_frame
    return feitos
