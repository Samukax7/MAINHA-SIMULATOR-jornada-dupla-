extends Node3D
## Onda 3 da Lista 3 — Agente B: K34 lixo da casa + K39
## coisa quebrando (o K15 do gato mora no gato_npc.gd).
## Modulo novo, filho da logica_dia (ela cria e chama os
## ganchos cirurgicos documentados la). Nao toca menu/audio/
## beleza/direcao/filho: a lampada queimada e um pos-ajuste
## por frame nas OmniLights do comodo (process_priority
## alto, igual a chuva da onda 2), o profissional reusa o
## NPC de visita (faz-tudo com servico pedido) e o gato
## fucando reusa a maquina de acoes do gato_npc.
##
## K34: o saco da lixeira da cozinha enche cozinhando (+16
## por cozimento) e voltando do mercado (+5 por tipo, teto
## 25). A partir de 35 ela amarra e pega o saco (T, canal),
## carrega na mao (prop visivel) e joga na lixeira grande
## da area comum (T) — sair de casa justifica o trajeto.
## Esquecido (>= 75): cheira (moscas + fumaca verde, peso
## na organizacao, estresse/higiene cobram com as horas,
## objetivo no celular) e o gato fuca (>= 85, uma vez por
## saco): espalha lixo no chao, que vira divida T da
## cozinha. Sem coleta seletiva, sem minigame de reciclar.
##
## K39: 3 quebras rotativas deterministicas (primeira no
## dia 2, depois a cada ~2-3 dias; uma por vez, atravessa
## o dia ate consertar): torneira do banheiro pingando,
## lampada da cozinha queimada, chuveiro gotejando. Duas
## saidas sempre: consertar ela mesma perto da quebra
## (T, canal longo de 25 s, custa tempo) ou chamar o
## faz-tudo pelo interfone da porta de entrada (T, 80
## dinheiros; ele vem como visita com servico, entra,
## conversa e sai — o conserto fecha na saida dele; se
## ninguem atender, ele cobra metade da visita e a quebra
## fica). Sem reforma, sem obra, sem elenco novo.

# canto oeste da cozinha, entre a estante (y ate 4,81) e
# a bancada norte (y de 5,26): nao atravessa nenhum dos dois
const POS_LIXEIRA := Vector3(0.42, 0.0, -5.03)
# mesma ancora da pia na logica/chuva: o raio da lixeira
# (1.4) alcanca quem esta na pia bebendo/lavando
const POS_PIA_COZINHA := Vector3(1.75, 0.0, -4.95)
# K2: era (-6,2, 3,0) e o container atravessava o banco da
# area comum (-5,2, 3,4); (-6,9, 4,5) libera os dois bancos
# e a ponta da cerca-viva sul, sem sair da area do lixo.
# K9: container movido pro canto sudeste da pracinha
# (visual vem de pracinha.gd; raio do T acompanha daqui)
const POS_CONTAINER := Vector3(-1.35, 0.0, 6.0)
const POS_PORTA := Vector3(0.04, 0.0, -1.05)
const NIVEL_TIRAR := 35.0
const NIVEL_CHEIRO := 75.0
const NIVEL_FUCAR := 85.0
const PRECO_FAZTUDO := 80
const DURACAO_CONSERTO := 25.0
const QUEBRAS := {
    "torneira": {"rotulo": "a torneira do banheiro pingando",
        "curto": "torneira pingando",
        "pos": Vector3(6.10, 0.0, -0.55),
        "gota_de": Vector3(6.10, 0.99, -0.28),
        "gota_ate": 0.90},
    "lampada_cozinha": {"rotulo": "a lâmpada da cozinha queimada",
        "curto": "lâmpada da cozinha queimada",
        "pos": Vector3(2.10, 0.0, -4.55),
        "comodo": "cozinha"},
    "chuveiro": {"rotulo": "o chuveiro gotejando",
        "curto": "chuveiro gotejando",
        "pos": Vector3(6.05, 0.0, -2.35),
        "gota_de": Vector3(6.05, 1.95, -2.80),
        "gota_ate": 0.06},
}
const ORDEM_QUEBRAS := ["torneira", "lampada_cozinha",
    "chuveiro"]

var _main
var _logica
var _nivel := 25.0
var _carregando_saco := false
var _fucou_neste_saco := false
var _lixos_tirados := 0
var _quebra := ""
var _quebra_desde_dia := 0
var _quebras_total := 0
var _consertos := 0
var _profissional := false     # faz-tudo chamado e a caminho
var _profissional_atendido := false
var _flicker_t := 0.0
var _aviso_pendente := ""
var _aviso_timer := 0.0
var _poll_t := 0.0
var _tempo := 0.0
var _mercado_ligado := false
var _vista_foto := ""
# visuais
var _saco_lixeira: MeshInstance3D
var _tampa_lixeira: MeshInstance3D
var _saco_mao: Node3D
var _moscas: Array = []
var _cheiro: Array = []
var _gota: MeshInstance3D
var _poca: MeshInstance3D


func setup(main, logica) -> void:
    _main = main
    _logica = logica
    # depois da direcao_luz/chuva reescreverem a luz: a
    # lampada queimada vence sem editar nenhum dos dois
    process_priority = 95
    _construir_lixeira()
    # K9: visual do container vem da pracinha (movido, nao
    # apagado); _construir_container fica como referencia
    _construir_saco_mao()
    _construir_quebra_visual()
    if _main._rotina:
        _main._rotina.cozimento_mudou.connect(_ao_cozinhar)
    if _main._gato and _main._gato.has_signal("fucou_lixo"):
        _main._gato.fucou_lixo.connect(_ao_gato_fucar)
    if _main._visita:
        _main._visita.visita_atendida.connect(
            _ao_visita_atendida)
        _main._visita.visita_saiu.connect(_ao_visita_saiu)
    _atualizar_visual_lixo()
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot=onda3_"):
            call_deferred("preparar_foto",
                a.trim_prefix("--screenshot="))


# ---------- K34: lixo ----------

func nivel_lixo() -> float:
    return _nivel


func carregando_saco() -> bool:
    return _carregando_saco


func cheiro_ativo() -> bool:
    return _nivel >= NIVEL_CHEIRO


func definir_lixo(valor: float) -> void:
    _nivel = clampf(valor, 0.0, 100.0)
    if _nivel < 50.0:
        _fucou_neste_saco = false
    _atualizar_visual_lixo()


func _encher(quanto: float, origem: String) -> void:
    if _logica == null or not _logica.ativo:
        return
    var antes := _nivel
    definir_lixo(_nivel + quanto)
    if antes < NIVEL_CHEIRO and _nivel >= NIVEL_CHEIRO:
        _main._avisar(("O lixo encheu e começou a cheirar "
            + "(%s) — tirar até a área comum") % origem)
    elif antes < NIVEL_TIRAR and _nivel >= NIVEL_TIRAR:
        _main._avisar(("Lixeira enchendo (%s) — T junto "
            + "dela amarra o saco") % origem)


func _ao_cozinhar(_id: String, estado: String) -> void:
    if estado == "cozinhando":
        _encher(16.0, "cozinhando")


func _ao_mercado_saiu(compras: Dictionary) -> void:
    if not compras.is_empty():
        _encher(minf(5.0 * compras.size(), 25.0),
            "embalagem do mercado")


func _ao_gato_fucar() -> void:
    if _logica == null or not _logica.ativo:
        return
    definir_lixo(maxf(0.0, _nivel - 15.0))
    _logica._criar_divida("lixo",
        "lixo espalhado pelo gato", "cozinha",
        POS_LIXEIRA + Vector3(0.55, 0.06, 0.25),
        Color(0.35, 0.38, 0.30), Vector3(0.42, 0.10, 0.36))
    _logica.mae["estresse"] = clampf(
        _logica.mae["estresse"] + 3.0, 0.0, 100.0)
    _main._avisar("O gato fuçou o lixo cheio e espalhou "
        + "pela cozinha (dívida da cozinha)")


# ---------- K39: quebra ----------

func quebra_atual() -> String:
    return _quebra


func profissional_chamado() -> bool:
    return _profissional


## Deterministico pelo dia (save/replay le igual): dia 1
## limpo, primeira quebra no dia 2, ~1 a cada 2-3 dias.
func dia_de_quebra(dia: int) -> bool:
    return dia >= 2 and (dia * 3 + 1) % 7 < 2


func forcar_quebra(tipo: String) -> bool:
    if not QUEBRAS.has(tipo):
        return false
    _quebra = tipo
    _quebra_desde_dia = int(_logica.dia) if _logica else 1
    _quebras_total += 1
    _flicker_t = 3.0
    _atualizar_visual_quebra()
    return true


func _consertar(como: String) -> void:
    if _quebra == "":
        return
    var rotulo: String = QUEBRAS[_quebra]["curto"]
    _quebra = ""
    _consertos += 1
    _restaurar_luzes()
    _atualizar_visual_quebra()
    _logica._registrar_feito("consertou: %s (%s)"
        % [rotulo, como])
    _logica.mae["estresse"] = clampf(
        _logica.mae["estresse"] - 4.0, 0.0, 100.0)
    _main._avisar("Consertado: %s (%s)" % [rotulo, como])


func _restaurar_luzes() -> void:
    var luzes = _main.get("_luzes")
    var acesa = _main.get("_luz_acesa")
    if luzes is Dictionary and acesa is Dictionary:
        for comodo in luzes:
            for luz in luzes[comodo]:
                (luz as OmniLight3D).visible = bool(
                    acesa.get(comodo, true))


func _ao_visita_atendida(id: String) -> void:
    if _profissional and id.begins_with("faztudo"):
        _profissional_atendido = true


func _ao_visita_saiu(id: String, _motivo: String) -> void:
    if not _profissional or not id.begins_with("faztudo"):
        return
    _profissional = false
    if _profissional_atendido:
        _profissional_atendido = false
        _consertar("faz-tudo")
    else:
        # veio e ninguem abriu: cobra metade da visita,
        # a quebra continua (falha suave, sem game over)
        _logica.saldo += PRECO_FAZTUDO / 2
        _main._avisar("O faz-tudo veio e ninguém atendeu — "
            + "cobrou metade da visita, a quebra continua")


# ---------- ganchos da logica ----------

func ao_comecar_dia() -> void:
    _profissional = false
    _profissional_atendido = false
    if _quebra == "" and dia_de_quebra(int(_logica.dia)):
        var tipo: String = ORDEM_QUEBRAS[
            _quebras_total % ORDEM_QUEBRAS.size()]
        forcar_quebra(tipo)
        _aviso_pendente = ("Quebrou: %s — T perto conserta "
            + "(tempo) ou chama o faz-tudo na porta (%d)"
            ) % [QUEBRAS[tipo]["rotulo"], PRECO_FAZTUDO]
        _aviso_timer = 6.0
    elif _quebra != "" \
            and _quebra_desde_dia < int(_logica.dia):
        _aviso_pendente = "Continua quebrado: %s" \
            % QUEBRAS[_quebra]["rotulo"]
        _aviso_timer = 6.0
    _atualizar_visual_lixo()
    _atualizar_visual_quebra()


## Custo com as horas (chamado do _avancar da logica):
## cheiro cobra estresse/higiene, pingando cobra estresse.
func avancar(horas: float) -> void:
    if horas <= 0.0 or _logica == null \
            or not _logica.ativo:
        return
    if cheiro_ativo():
        _logica.mae["estresse"] = clampf(
            _logica.mae["estresse"] + 1.2 * horas, 0.0, 100.0)
        _logica.mae["higiene"] = clampf(
            _logica.mae["higiene"] - 1.0 * horas, 0.0, 100.0)
    if _quebra in ["torneira", "chuveiro"]:
        _logica.mae["estresse"] = clampf(
            _logica.mae["estresse"] + 0.6 * horas, 0.0, 100.0)


func peso_organizacao() -> float:
    var peso := 0.0
    if cheiro_ativo():
        peso += 12.0
    elif _nivel >= 60.0:
        peso += 6.0
    if _quebra != "":
        peso += 8.0
    return peso


func texto_celular() -> String:
    var partes: Array = []
    if _carregando_saco:
        partes.append("Saco de lixo na mão — jogar na "
            + "lixeira da área comum")
    elif cheiro_ativo():
        partes.append("Lixo cheio cheirando — tirar até "
            + "a área comum")
    if _quebra != "":
        partes.append("Quebrado: %s%s" % [
            QUEBRAS[_quebra]["curto"],
            " (faz-tudo a caminho)" if _profissional
            else (" — T perto conserta, porta chama "
                + "o faz-tudo (%d)") % PRECO_FAZTUDO])
    return " · ".join(partes)


func pendentes() -> Array:
    var lista: Array = []
    if cheiro_ativo() or _carregando_saco:
        lista.append("lixo pra tirar até a área comum")
    if _quebra != "":
        lista.append("quebrado: %s" % QUEBRAS[_quebra]["curto"])
    return lista


func texto_leitura() -> String:
    var partes: Array = []
    if _lixos_tirados > 0:
        partes.append(("Lixo tirado até a área comum: "
            + "%d vez(es)") % _lixos_tirados)
    elif cheiro_ativo():
        partes.append("Lixo esquecido cheirando na cozinha")
    if _consertos > 0:
        partes.append("Coisa consertada: %d" % _consertos)
    if _quebra != "":
        partes.append("Segue quebrado: %s"
            % QUEBRAS[_quebra]["curto"])
    return "\n".join(partes)


func estado_save() -> Dictionary:
    return {"nivel_lixo": _nivel,
        "carregando_saco": _carregando_saco,
        "fucou_neste_saco": _fucou_neste_saco,
        "lixos_tirados": _lixos_tirados,
        "quebra": _quebra,
        "quebra_desde_dia": _quebra_desde_dia,
        "quebras_total": _quebras_total,
        "consertos": _consertos}


func aplicar_estado_save(dados: Dictionary) -> void:
    _nivel = clampf(float(dados.get("nivel_lixo", 25.0)),
        0.0, 100.0)
    _carregando_saco = bool(dados.get("carregando_saco",
        false))
    _fucou_neste_saco = bool(dados.get("fucou_neste_saco",
        false))
    _lixos_tirados = int(dados.get("lixos_tirados", 0))
    _quebra = String(dados.get("quebra", ""))
    if not QUEBRAS.has(_quebra):
        _quebra = ""
    _quebra_desde_dia = int(dados.get("quebra_desde_dia", 0))
    _quebras_total = int(dados.get("quebras_total", 0))
    _consertos = int(dados.get("consertos", 0))
    _profissional = false
    _profissional_atendido = false
    _restaurar_luzes()
    _atualizar_visual_lixo()
    _atualizar_visual_quebra()


## Campanha nova: lixo/quebra recomecam do zero (dia 1
## limpo, primeira quebra no dia 2) -- sem isto a campanha
## nova herdava o saco cheirando e a quebra da anterior,
## igual o ritual_noite ja fazia com cesta/album.
func reiniciar_campanha() -> void:
    _aviso_pendente = ""
    _aviso_timer = 0.0
    _flicker_t = 0.0
    aplicar_estado_save({})


func desativar() -> void:
    _restaurar_luzes()


func medidas() -> Dictionary:
    # lixeira+container+saco+moscas+gota: poucos cientos
    return {"tris_props": 420, "nivel_lixo": _nivel,
        "quebra": _quebra}


# ---------- acoes T (perto = lugar, longe = porta) ----------

func acao_perto() -> Dictionary:
    var pos: Vector3 = _main._jogador.global_position
    # info e passivo: se a pia esta mais perto que a
    # lixeira, quem manda no T e lavar/beber (o info
    # sequestrava a pia e o T nao fazia nada); acao de
    # verdade (pegar/jogar/consertar) segue urgente
    var pia_mais_perto: bool = pos.distance_to(
        POS_PIA_COZINHA) < pos.distance_to(POS_LIXEIRA)
    # quebra: consertar ela mesma, custando tempo
    if _quebra != "" and not _profissional:
        var pos_quebra: Vector3 = QUEBRAS[_quebra]["pos"]
        if pos.distance_to(pos_quebra) < 1.6:
            return {"tipo": "consertar_quebra",
                "rotulo": ("T — consertar %s você mesma "
                    + "(%.0f s) · na porta chama o "
                    + "faz-tudo (%d)") % [
                    QUEBRAS[_quebra]["rotulo"],
                    DURACAO_CONSERTO, PRECO_FAZTUDO]}
    if _carregando_saco:
        if pos.distance_to(POS_CONTAINER) < 2.0:
            return {"tipo": "jogar_lixo",
                "rotulo": "T — jogar o saco na lixeira "
                    + "da área comum"}
        if pos.distance_to(POS_LIXEIRA) < 1.4 \
                and not pia_mais_perto:
            return {"tipo": "info",
                "rotulo": "Saco na mão — leva até a "
                    + "lixeira da área comum"}
        return {}
    if pos.distance_to(POS_LIXEIRA) < 1.4:
        if _nivel >= NIVEL_TIRAR:
            return {"tipo": "pegar_lixo",
                "rotulo": ("T — amarrar e pegar o saco "
                    + "de lixo (%d%% cheio)") % int(_nivel)}
        if _nivel >= 20.0 and not pia_mais_perto:
            return {"tipo": "info",
                "rotulo": ("Lixo enchendo (%d%%) — ainda "
                    + "não precisa tirar") % int(_nivel)}
    return {}


## Longe da quebra: chamar o faz-tudo pelo interfone da
## porta de entrada (ancora existente, sem sequestrar o T
## da casa inteira; a noite o ritual K35 manda na porta).
func acao_longe() -> Dictionary:
    if _quebra == "" or _profissional:
        return {}
    if _main._visita and _main._visita.ativo():
        return {}
    var pos: Vector3 = _main._jogador.global_position
    if pos.distance_to(POS_PORTA) >= 1.6:
        return {}
    if _logica.saldo < PRECO_FAZTUDO:
        return {"tipo": "info",
            "rotulo": ("Faz-tudo custa R$ %d e o saldo não "
                + "cobre — conserta você mesma (T perto "
                + "da quebra)") % PRECO_FAZTUDO}
    return {"tipo": "chamar_faztudo",
        "rotulo": ("T — chamar o faz-tudo pelo interfone "
            + "(R$ %d)") % PRECO_FAZTUDO}


func concluir_canal(tipo: String) -> bool:
    match tipo:
        "pegar_lixo":
            _carregando_saco = true
            definir_lixo(0.0)
            _atualizar_visual_lixo()
            _main._avisar("Saco amarrado na mão — área "
                + "comum, lixeira grande")
            return true
        "jogar_lixo":
            _carregando_saco = false
            _lixos_tirados += 1
            _atualizar_visual_lixo()
            _logica._registrar_feito(
                "tirou o lixo até a área comum")
            _logica.mae["estresse"] = clampf(
                _logica.mae["estresse"] - 3.0, 0.0, 100.0)
            _main._avisar("Lixo jogado fora — cozinha "
                + "respira de novo")
            return true
        "consertar_quebra":
            _consertar("ela mesma, gastando tempo")
            return true
        "chamar_faztudo":
            if _quebra == "" or _profissional:
                return true
            var id := "faztudo_m" if _quebras_total % 2 == 1 \
                else "faztudo_f"
            if _main._visita and _main._visita \
                    .tocar_campainha(id, true):
                _logica.saldo -= PRECO_FAZTUDO
                _profissional = true
                _profissional_atendido = false
                _logica._registrar_feito(
                    "chamou o faz-tudo (%d)" % PRECO_FAZTUDO)
                _main._avisar(("Faz-tudo chamado (-%d) — "
                    + "atende a porta quando tocar")
                    % PRECO_FAZTUDO)
                _logica._atualizar_celular(true)
            else:
                _main._avisar("Já tem visita a caminho — "
                    + "espera ela sair pra chamar")
            return true
    return false


# ---------- processo: visual vivo, gato, profissional ----------

func _process(delta: float) -> void:
    _tempo += delta
    if _vista_foto != "":
        if _main._legenda:
            _main._legenda.visible = false
        if _main._prompt:
            _main._prompt.visible = false
    # lampada queimada: forca o comodo apagado (flicker nos
    # primeiros segundos le como queimando)
    if _quebra == "lampada_cozinha":
        if _flicker_t > 0.0:
            _flicker_t -= delta
        var luzes = _main.get("_luzes")
        if luzes is Dictionary and luzes.has("cozinha"):
            var acende := _flicker_t > 0.0 \
                and sin(_tempo * 31.0) > 0.2
            for luz in luzes["cozinha"]:
                (luz as OmniLight3D).visible = acende
    # gota pingando (torneira/chuveiro)
    if _gota and _gota.visible and QUEBRAS.has(_quebra):
        var de: Vector3 = QUEBRAS[_quebra]["gota_de"]
        var ate := float(QUEBRAS[_quebra]["gota_ate"])
        var ciclo := fmod(_tempo * 0.9, 1.0)
        _gota.position = Vector3(de.x,
            lerpf(de.y, ate, ciclo * ciclo), de.z)
        var escala := 1.0 - ciclo * 0.4
        _gota.scale = Vector3.ONE * escala
    # moscas + cheiro subindo do saco cheio
    var cheiro := cheiro_ativo() and not _carregando_saco
    for i in _moscas.size():
        var mosca := _moscas[i] as MeshInstance3D
        mosca.visible = cheiro
        if cheiro:
            var ang := _tempo * (2.2 + i * 0.7) + i * 2.1
            mosca.position = POS_LIXEIRA + Vector3(
                cos(ang) * 0.30, 0.72 + sin(_tempo * 3.0
                    + i) * 0.08, sin(ang) * 0.30)
    for i in _cheiro.size():
        var fumaca := _cheiro[i] as MeshInstance3D
        fumaca.visible = cheiro
        if cheiro:
            var sobe := fmod(_tempo * 0.35 + i * 0.33, 1.0)
            fumaca.position = POS_LIXEIRA + Vector3(
                sin(_tempo + i * 2.0) * 0.10,
                0.65 + sobe * 0.55, 0.0)
            fumaca.scale = Vector3.ONE * (0.7 + sobe * 0.9)
    # saco na mao acompanha ela (balanco leve ao andar)
    if _saco_mao:
        _saco_mao.visible = _carregando_saco
        if _carregando_saco and _main._jogador:
            var jogador = _main._jogador
            var frente: Vector3 = -jogador.global_transform \
                .basis.z
            frente.y = 0.0
            frente = frente.normalized()
            var lado := Vector3(-frente.z, 0.0, frente.x)
            _saco_mao.global_position = \
                jogador.global_position + frente * 0.42 \
                + lado * 0.30 + Vector3(0.0,
                    0.55 + sin(_tempo * 5.0) * 0.02, 0.0)
    _poll_t += delta
    if _poll_t < 0.5:
        return
    var passo := _poll_t
    _poll_t = 0.0
    if _aviso_pendente != "":
        _aviso_timer -= passo
        if _aviso_timer <= 0.0:
            _main._avisar(_aviso_pendente)
            _aviso_pendente = ""
    # mercado nasce depois da logica: liga o sinal quando der
    if not _mercado_ligado and _main.get("_pedidos") != null:
        _mercado_ligado = true
        _main._pedidos.mercado_saiu.connect(_ao_mercado_saiu)
    # gato fuca o saco esquecido (uma vez por saco)
    if _logica and _logica.ativo and _nivel >= NIVEL_FUCAR \
            and not _fucou_neste_saco \
            and not _carregando_saco and _main._gato \
            and _main._gato.ativo \
            and not _main._gato.esta_comendo():
        _fucou_neste_saco = true
        _main._gato.ir_fucar_lixo(POS_LIXEIRA)
    # profissional sumiu sem sair pela porta (fechar o dia
    # cancela a visita): resolve como nao atendido
    if _profissional and _main._visita \
            and not _main._visita.ativo() \
            and _logica and _logica.estado == "dia":
        _ao_visita_saiu("faztudo_m", "cancelado")


# ---------- visuais leves (codigo, sem asset novo) ----------

func _mat(cor: Color, rugosidade := 0.85) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = rugosidade
    if cor.a < 1.0:
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    return m


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3,
        cor: Color) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    no.mesh = malha
    no.material_override = _mat(cor)
    no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    pai.add_child(no)
    return no


func _cilindro(pai: Node3D, pos: Vector3, raio: float,
        altura: float, cor: Color,
        lados := 12) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := CylinderMesh.new()
    malha.top_radius = raio
    malha.bottom_radius = raio * 0.88
    malha.height = altura
    malha.radial_segments = lados
    no.mesh = malha
    no.material_override = _mat(cor)
    no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    pai.add_child(no)
    return no


func _esfera(pai: Node3D, pos: Vector3, raio: float,
        cor: Color) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := SphereMesh.new()
    malha.radius = raio
    malha.height = raio * 2.0
    malha.radial_segments = 10
    malha.rings = 6
    no.mesh = malha
    no.material_override = _mat(cor)
    no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    pai.add_child(no)
    return no


func _construir_lixeira() -> void:
    var raiz := Node3D.new()
    raiz.name = "LixeiraCozinhaK34"
    raiz.position = POS_LIXEIRA
    add_child(raiz)
    _cilindro(raiz, Vector3(0, 0.30, 0), 0.21, 0.60,
        Color(0.32, 0.55, 0.52))
    _cilindro(raiz, Vector3(0, 0.61, 0), 0.225, 0.04,
        Color(0.24, 0.42, 0.40))
    # saco preto que incha com o nivel (escala no update)
    _saco_lixeira = _esfera(raiz, Vector3(0, 0.62, 0), 0.19,
        Color(0.10, 0.10, 0.12))
    # tampa encostada atras, levanta quando transborda
    _tampa_lixeira = _cilindro(raiz, Vector3(-0.16, 0.66, 0),
        0.22, 0.035, Color(0.24, 0.42, 0.40))
    _tampa_lixeira.rotation.z = 0.5
    # Ajuste 1: sem rotulo "lixo" flutuando; lixeira + saco
    # leem sozinhos e o prompt/celular nomeiam.
    for i in 3:
        _moscas.append(_esfera(self, POS_LIXEIRA, 0.016,
            Color(0.08, 0.08, 0.08)))
        _cheiro.append(_esfera(self, POS_LIXEIRA, 0.07,
            Color(0.45, 0.75, 0.35, 0.30)))


func _construir_container() -> void:
    var raiz := Node3D.new()
    raiz.name = "LixeiraAreaComumK34"
    raiz.position = POS_CONTAINER
    raiz.rotation.y = 0.35
    add_child(raiz)
    _caixa(raiz, Vector3(0, 0.55, 0), Vector3(1.25, 1.05, 0.80),
        Color(0.20, 0.45, 0.30))
    var tampa := _caixa(raiz, Vector3(0, 1.13, -0.10),
        Vector3(1.30, 0.09, 0.85), Color(0.16, 0.36, 0.24))
    tampa.rotation.x = -0.14
    _caixa(raiz, Vector3(0, 0.92, 0.415),
        Vector3(1.10, 0.10, 0.03), Color(0.92, 0.88, 0.70))
    for dx in [-0.45, 0.45]:
        var roda := _cilindro(raiz, Vector3(dx, 0.11, 0.28),
            0.11, 0.07, Color(0.12, 0.12, 0.14), 10)
        roda.rotation.x = PI / 2.0
    _esfera(raiz, Vector3(-0.35, 1.12, 0.18), 0.20,
        Color(0.10, 0.10, 0.12))
    _esfera(raiz, Vector3(0.30, 1.10, 0.22), 0.17,
        Color(0.14, 0.14, 0.16))
    # Ajuste 1: sem letreiro "LIXO" flutuando sobre o
    # container; forma/sacos leem e o prompt nomeia.
    # colisao propria: nao atravessa o container
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 1
    corpo.collision_mask = 0
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = Vector3(1.25, 1.1, 0.80)
    forma.shape = caixa
    forma.position = Vector3(0, 0.55, 0)
    corpo.add_child(forma)
    raiz.add_child(corpo)


func _construir_saco_mao() -> void:
    _saco_mao = Node3D.new()
    _saco_mao.name = "SacoLixoNaMaoK34"
    add_child(_saco_mao)
    var corpo := _esfera(_saco_mao, Vector3.ZERO, 0.20,
        Color(0.10, 0.10, 0.12))
    corpo.scale = Vector3(1.0, 1.15, 1.0)
    _cilindro(_saco_mao, Vector3(0, 0.26, 0), 0.055, 0.12,
        Color(0.16, 0.16, 0.18), 8)
    _saco_mao.visible = false


func _construir_quebra_visual() -> void:
    _gota = _esfera(self, Vector3.ZERO, 0.018,
        Color(0.45, 0.70, 0.98, 0.85))
    _gota.visible = false
    _poca = _cilindro(self, Vector3.ZERO, 0.16, 0.012,
        Color(0.45, 0.70, 0.98, 0.45), 14)
    _poca.visible = false
    # Ajuste 1: quebra nao ganha texto flutuando sobre o
    # objeto; gota/poca mostram e celular/prompt nomeiam.


func _atualizar_visual_lixo() -> void:
    if _saco_lixeira:
        var cheio := clampf(_nivel / 100.0, 0.0, 1.0)
        _saco_lixeira.visible = _nivel > 4.0
        _saco_lixeira.scale = Vector3(
            0.55 + cheio * 0.65, 0.35 + cheio * 0.95,
            0.55 + cheio * 0.65)
        _saco_lixeira.position.y = 0.55 + cheio * 0.16
    if _tampa_lixeira:
        # transbordando, a tampa nem fecha
        _tampa_lixeira.rotation.z = 0.5 \
            + clampf((_nivel - 70.0) / 30.0, 0.0, 1.0) * 0.9
        _tampa_lixeira.position.y = 0.66 \
            + clampf((_nivel - 70.0) / 30.0, 0.0, 1.0) * 0.14
    if _saco_mao:
        _saco_mao.visible = _carregando_saco


func _atualizar_visual_quebra() -> void:
    var pinga := _quebra in ["torneira", "chuveiro"]
    if _gota:
        _gota.visible = pinga
    if _poca:
        _poca.visible = pinga
        if pinga:
            var de: Vector3 = QUEBRAS[_quebra]["gota_de"]
            _poca.position = Vector3(de.x,
                float(QUEBRAS[_quebra]["gota_ate"]) + 0.008,
                de.z)


# ---------- fotos onda 3 (encenacao, sem editar main) ----------

func _comecar_foto(hora: float) -> void:
    _logica.dia = 1
    _logica.saldo = _logica.SALDO_INICIAL \
        - _logica.DESPESAS_MES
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
    # filho longe: prompt dele nao sequestra a foto
    _main._filho.ir_para_ponto(Vector2(8.40, 2.65),
        Vector2(7.40, 2.65))
    _main._fase_a.definir_celular_visivel(false)


func _gato_dormindo_foto(planta: Vector2, altura: float,
        alvo: Vector2, local: String) -> void:
    var gato = _main._gato
    gato.definir_ativo(false)
    gato.posicionar(planta, altura, alvo, &"deitar", 1.2)
    gato.dormindo = true
    gato.soneca_local = local
    gato._atualizar_soneca_visual(0.4)


func preparar_foto(vista: String) -> void:
    # so as vistas deste modulo (os outros modulos da onda 3
    # encenam as deles no mesmo prefixo onda3_)
    if vista not in ["onda3_gato_sol", "onda3_gato_sofa",
            "onda3_lixo_cheio", "onda3_lixo_area_comum",
            "onda3_quebra_torneira", "onda3_quebra_lampada"]:
        return
    _vista_foto = vista
    # encena depois dos outros modulos (captura em ~1,2 s):
    # o prologo deles reseta jogador/filho/dia
    await get_tree().create_timer(0.7).timeout
    var jogador = _main._jogador
    for hud in [_main._ajuda, _main._legenda, _main._titulo]:
        if hud:
            hud.visible = false
    _main._montar_layout_video()
    match vista:
        "onda3_gato_sol":
            _comecar_foto(600.0)
            _gato_dormindo_foto(Vector2(2.25, 0.55), 0.0,
                Vector2(3.40, 0.55), "sol da janela")
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(3.35, 0.05, -0.62),
                Vector3(2.05, 0.15, -0.55))
        "onda3_gato_sofa":
            _comecar_foto(840.0)
            var sofa: Dictionary = _main._pecas["sofa"]
            var centro: Vector3 = (sofa["no"] as Node3D) \
                .global_position
            _gato_dormindo_foto(
                Vector2(centro.x + 0.20, -centro.z), 0.56,
                Vector2(centro.x + 1.20, -centro.z), "sofá")
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(3.45, 0.05, centro.z),
                Vector3(centro.x, 0.55, centro.z))
        "onda3_lixo_cheio":
            _comecar_foto(1020.0)
            definir_lixo(92.0)
            _main._gato.definir_ativo(false)
            _main._gato.posicionar(Vector2(0.95, 5.03), 0.0,
                Vector2(0.42, 5.03), &"sentar", 1.0)
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(1.65, 0.05, -4.45),
                Vector3(0.45, 0.55, -5.05))
            _logica._atualizar_prompt_logica()
        "onda3_lixo_area_comum":
            _comecar_foto(1020.0)
            _carregando_saco = true
            _atualizar_visual_lixo()
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(-4.85, 0.05, 3.85),
                Vector3(-6.20, 0.80, 3.00))
            _logica._atualizar_prompt_logica()
        "onda3_quebra_torneira":
            _comecar_foto(1140.0)
            forcar_quebra("torneira")
            _main._alternar_porta("banheiro")
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(6.60, 0.05, -1.45),
                Vector3(6.05, 0.85, -0.30))
            _logica._atualizar_prompt_logica()
        "onda3_quebra_lampada":
            _comecar_foto(1200.0)
            forcar_quebra("lampada_cozinha")
            _flicker_t = 0.0
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(3.25, 0.05, -3.80),
                Vector3(1.30, 1.10, -5.20))
            _logica._atualizar_prompt_logica()
    if _main._legenda:
        _main._legenda.visible = false
    if _main._prompt:
        _main._prompt.visible = false
    # prompt da logica (T) fica: e a prova da acao na foto
    _atualizar_visual_lixo()
    _atualizar_visual_quebra()
