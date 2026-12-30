extends Node3D
## Onda 2 da Lista 3 — Agente C: K30 chuva na janela,
## K31 lista de compras no celular, K36 tempo dela de
## verdade. Modulo novo, filho da logica_dia (ela cria e
## chama os ganchos cirurgicos documentados la e no
## pedidos_filhas). Nao toca menu/audio/beleza/direcao/
## filho/gato: luz da chuva e um pos-ajuste por frame
## (process_priority alto, depois da direcao_luz reescrever
## sol/ambiente do keyframe da hora — multiplicar aqui nao
## acumula). Som da chuva: chuva.ogg do Lukas (2026-12-28;
## o ruido gerado pela equipe foi removido, entrou o dele),
## loop ambiente com fade enquanto chuva_ativa().
##
## K30: dia de chuva deterministico pelo numero do dia
## (~3 em 10, primeiro no dia 3; dia 1 seco pra abertura
## ler limpa). Muda luz (sol fraco cinza-azulado, ambiente
## e ceu cinzentos, fog mais perto),
## sujeira (pegadas molhadas na entrada viram divida T,
## higiene dela/filho cai mais rapido) e planta (umidade
## sobe com a janela). Le na casa inteira: gotas no vidro
## das janelas principais, chuva caindo fora das 4 fachadas
## (48 particulas CPU no total, teto da lista 60), pocos
## la fora e pegadas dentro. Sem clima novo alem de chuva.
##
## K31: lista DERIVADA do estoque real (pedidos_filhas.
## estoque_quantidade sobre o catalogo do Mercadao):
## geladeira/despensa vazia (estoque 0) gera item, comprar
## e guardar tira da lista sozinho. Sem inventario por
## grama, sem lista manual paralela pra dessincronizar.
## Celular mostra a lista nos objetivos; no Mercadao o
## painel/prompt marca ☐ na lista / ✓ ja na cestinha.
##
## K36: hobby curto e barato em 3 ancoras que ja existem
## (caderno na mesa de jantar, cantar perto do sofa, cha
## na janela da sala), canal T de 18 s que recupera sem
## produzir nada (estresse/energia/descanso, rendimento
## decrescente no dia) — e e o primeiro que o dia rouba:
## filho pedindo (degrau >= 2) bloqueia o prompt e crise/
## telefone interrompe o canal no meio. Sem arvore de
## habilidades, sem carreira paralela.

const PARTICULAS_TOTAL := 48  # teto K30: 60
const DURACAO_TEMPO_DELA := 18.0
const POS_JANELA_SALA := Vector3(2.20, 0.0, -0.55)
const POS_SOFA_FALLBACK := Vector3(1.55, 0.0, -1.55)
const POS_MESA_FALLBACK := Vector3(2.60, 0.0, -4.55)

var _main
var _logica
var _forcado_chuva := -1  # -1 automatico, 0 seco, 1 chuva
var _emissores: Array = []
var _gotas_vidro: Array = []
var _pocos: Array = []
var _pegadas: Array = []
var _fog_original := Vector2(16.0, 95.0)
var _fog_mexido := false
var _ceu: ProceduralSkyMaterial
var _aviso_pendente := ""
var _aviso_timer := 0.0
var _tempo_dela_dia := 0
var _tempo_dela_roubado := 0
var _ultimo_hobby := ""
var _nota_musical: Label3D
var _caderno: MeshInstance3D
var _xicara: MeshInstance3D
var _poll_t := 0.0
var _vista_foto := ""


func setup(main, logica) -> void:
    _main = main
    _logica = logica
    # depois da direcao_luz (prioridade 0) reescrever a luz
    # da hora: o pos-ajuste da chuva vence sem editar ela
    process_priority = 90
    _construir_chuva()
    _construir_props_tempo_dela()
    # vistas de foto da onda 2 (o main captura qualquer
    # --screenshot=<vista> apos 1,2 s; quem encena e aqui,
    # sem editar o main)
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot=onda2_"):
            call_deferred("preparar_foto",
                a.trim_prefix("--screenshot="))


# ---------- K30: dia de chuva ----------

## Deterministico pelo dia (save/replay le igual): 3 em 10
## dias chovem, o primeiro e o dia 3.
func dia_de_chuva(dia: int) -> bool:
    return (dia * 7 + 1) % 10 < 3


func forcar_chuva(valor: int) -> void:
    _forcado_chuva = valor
    _aplicar_visibilidade()
    _sincronizar_som_chuva()


func chuva_ativa() -> bool:
    if _forcado_chuva >= 0:
        return _forcado_chuva == 1
    return _logica != null and _logica.ativo \
        and dia_de_chuva(int(_logica.dia))


## Intensidade 0..1 pela hora: manha e fim de tarde fortes,
## noite amansa. So modula som/particulas/luz.
func intensidade() -> float:
    if not chuva_ativa():
        return 0.0
    var hora := 10.0
    if _logica and _logica.ativo:
        hora = float(_logica.hora_min) / 60.0
    var curva := 0.62 + 0.30 * sin(
        clampf((hora - 5.5) / 16.0, 0.0, 1.0) * PI * 1.5)
    return clampf(curva, 0.35, 0.95)


func particulas_total() -> int:
    var total := 0
    for e in _emissores:
        total += int((e as CPUParticles3D).amount)
    return total


## Som da chuva: chuva.ogg do Lukas em loop ambiente
## (Audio.chuva), volume pela intensidade. O ruido gerado
## pela equipe continua removido -- este e o arquivo dele.
func som_chuva_tocando() -> bool:
    return Audio.chuva_tocando()


## Liga/desliga o loop conforme chuva_ativa(); chamado no
## poll do _process (pega virada de dia/hora), ao forcar e
## ao comecar o dia. Idempotente no Audio (sem reiniciar).
func _sincronizar_som_chuva() -> void:
    Audio.chuva(chuva_ativa(), intensidade())


func _construir_chuva() -> void:
    # chuva fora das 4 fachadas (nunca dentro dos comodos):
    # 4 emissores x 12 = 48 particulas, 1 quad fino por gota
    var malha := QuadMesh.new()
    malha.size = Vector2(0.022, 0.40)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color(0.78, 0.87, 1.0, 0.72)
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    mat.no_depth_test = false
    malha.material = mat
    var fachadas := [
        [Vector3(5.0, 4.6, 1.35), Vector3(5.6, 0.4, 0.9)],
        [Vector3(5.0, 4.6, -7.35), Vector3(5.6, 0.4, 0.9)],
        [Vector3(-1.35, 4.6, -3.0), Vector3(0.9, 0.4, 3.4)],
        [Vector3(11.35, 4.6, -3.0), Vector3(0.9, 0.4, 3.4)],
    ]
    for f in fachadas:
        var e := CPUParticles3D.new()
        e.amount = PARTICULAS_TOTAL / 4
        e.lifetime = 0.85
        e.preprocess = 0.85
        e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
        e.emission_box_extents = f[1]
        e.direction = Vector3(0.08, -1.0, 0.0)
        e.spread = 2.0
        e.initial_velocity_min = 6.5
        e.initial_velocity_max = 8.5
        e.gravity = Vector3.ZERO
        e.mesh = malha  # CPUParticles3D: mesh, nao draw_pass
        e.position = f[0]
        e.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_OFF
        add_child(e)
        _emissores.append(e)
    # gotas escorrendo no vidro (textura gerada, 1 material
    # pros 4 quads): sala sul, cozinha oeste, quarto 2 sul,
    # quarto principal norte
    var mat_vidro := StandardMaterial3D.new()
    mat_vidro.shading_mode = \
        BaseMaterial3D.SHADING_MODE_UNSHADED
    mat_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_vidro.albedo_texture = _textura_gotas()
    mat_vidro.albedo_color = Color(0.85, 0.92, 1.0, 0.55)
    mat_vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
    var vidros := [
        [Vector3(2.20, 1.60, -0.03), Vector2(2.0, 1.30), 0.0],
        [Vector3(0.03, 1.70, -4.60), Vector2(1.0, 1.05),
            PI / 2.0],
        [Vector3(7.80, 1.60, -0.03), Vector2(1.15, 1.15), 0.0],
        [Vector3(8.45, 1.60, -5.97), Vector2(1.30, 1.25), 0.0],
    ]
    for v in vidros:
        var quad := MeshInstance3D.new()
        var qm := QuadMesh.new()
        qm.size = v[1]
        quad.mesh = qm
        quad.material_override = mat_vidro
        quad.position = v[0]
        quad.rotation.y = float(v[2])
        quad.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_OFF
        add_child(quad)
        _gotas_vidro.append(quad)
    # pocos la fora (area comum/entrada) + pegadas molhadas
    # da porta pra dentro: sujeira que le sem HUD
    var mat_poco := StandardMaterial3D.new()
    mat_poco.albedo_color = Color(0.16, 0.22, 0.32, 0.62)
    mat_poco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_poco.roughness = 0.12
    mat_poco.metallic = 0.35
    for p in [Vector3(-1.6, 0.012, 1.6), Vector3(-0.7, 0.012, 3.1),
            Vector3(1.8, 0.012, 1.9), Vector3(-2.6, 0.012, -0.4),
            Vector3(3.4, 0.012, 2.8)]:
        var poco := MeshInstance3D.new()
        var disco := CylinderMesh.new()
        disco.top_radius = 0.55
        disco.bottom_radius = 0.55
        disco.height = 0.012
        disco.radial_segments = 18
        poco.mesh = disco
        poco.material_override = mat_poco
        poco.position = p
        poco.scale = Vector3(1.25, 1.0, 0.8)
        poco.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_OFF
        add_child(poco)
        _pocos.append(poco)
    var mat_pegada := StandardMaterial3D.new()
    mat_pegada.albedo_color = Color(0.20, 0.18, 0.16, 0.45)
    mat_pegada.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat_pegada.roughness = 0.25
    for i in 6:
        var pegada := MeshInstance3D.new()
        var qm2 := QuadMesh.new()
        qm2.size = Vector2(0.10, 0.24)
        qm2.orientation = QuadMesh.FACE_Y
        pegada.mesh = qm2
        pegada.material_override = mat_pegada
        pegada.position = Vector3(0.28 + 0.22 * i
            + (0.09 if i % 2 == 0 else -0.09),
            0.012, -1.05 + 0.16 * float(i % 3))
        pegada.rotation.y = -0.5 + 0.1 * i
        pegada.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_OFF
        add_child(pegada)
        _pegadas.append(pegada)
    _aplicar_visibilidade()


## Gotas geradas: riscos verticais translucidos com cabeca
## redonda, 128x128, sem arquivo novo.
func _textura_gotas() -> ImageTexture:
    var img := Image.create(256, 128, false,
        Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var rng := RandomNumberGenerator.new()
    rng.seed = 30030
    for i in 80:
        var x := rng.randi_range(2, 253)
        var y := rng.randi_range(0, 90)
        var comp := rng.randi_range(6, 22)
        var alfa := rng.randf_range(0.30, 0.80)
        for j in comp:
            if y + j < 128:
                img.set_pixel(x, y + j,
                    Color(0.9, 0.95, 1.0, alfa * 0.55))
        if y + comp < 127:
            img.set_pixel(x, y + comp,
                Color(0.95, 0.98, 1.0, alfa))
            img.set_pixel(x, y + comp + 1,
                Color(0.95, 0.98, 1.0, alfa * 0.7))
    return ImageTexture.create_from_image(img)


func _aplicar_visibilidade() -> void:
    var ligada := chuva_ativa()
    for e in _emissores:
        (e as CPUParticles3D).emitting = ligada
        (e as CPUParticles3D).visible = ligada
    for lista in [_gotas_vidro, _pocos, _pegadas]:
        for no in lista:
            (no as Node3D).visible = ligada


## Pos-ajuste de luz da chuva, chamado todo frame DEPOIS
## da direcao_luz (ver process_priority): a base do
## keyframe e reescrita la, multiplicar aqui nao acumula.
## So fog begin/end e restaurado na mao (a direcao nao
## reescreve esses dois).
func aplicar_luz_chuva() -> void:
    var sol := _main.get_node_or_null("Sol") \
        as DirectionalLight3D
    var we := _main.get_node_or_null("WorldEnvironment") \
        as WorldEnvironment
    var amb: Environment = we.environment if we else null
    if not chuva_ativa():
        if _fog_mexido and amb:
            amb.fog_depth_begin = _fog_original.x
            amb.fog_depth_end = _fog_original.y
            _fog_mexido = false
        return
    var i := intensidade()
    if sol:
        sol.light_energy *= lerpf(0.62, 0.38, i)
        sol.light_color = sol.light_color.lerp(
            Color(0.62, 0.70, 0.85), 0.65)
    if amb:
        if not _fog_mexido:
            _fog_original = Vector2(amb.fog_depth_begin,
                amb.fog_depth_end)
            _fog_mexido = true
        amb.ambient_light_energy *= lerpf(0.90, 0.78, i)
        amb.ambient_light_color = amb.ambient_light_color \
            .lerp(Color(0.58, 0.64, 0.76), 0.55)
        amb.tonemap_exposure *= 0.93
        amb.fog_depth_begin = lerpf(13.0, 9.0, i)
        amb.fog_depth_end = lerpf(70.0, 48.0, i)
        amb.fog_light_color = amb.fog_light_color.lerp(
            Color(0.55, 0.60, 0.70), 0.7)
        if _ceu == null and amb.sky \
                and amb.sky.sky_material \
                is ProceduralSkyMaterial:
            _ceu = amb.sky.sky_material
        if _ceu:
            _ceu.sky_top_color = _ceu.sky_top_color.lerp(
                Color(0.32, 0.38, 0.50), 0.75)
            _ceu.sky_horizon_color = _ceu.sky_horizon_color \
                .lerp(Color(0.58, 0.63, 0.72), 0.75)
            _ceu.ground_horizon_color = \
                _ceu.sky_horizon_color


## Gancho da logica ao comecar o dia: zera o tempo dela,
## avisa a chuva (depois do aviso de abertura) e suja a
## entrada (divida T das pegadas, uma vez por dia).
func ao_comecar_dia() -> void:
    _tempo_dela_dia = 0
    _tempo_dela_roubado = 0
    _ultimo_hobby = ""
    _aplicar_visibilidade()
    _sincronizar_som_chuva()
    if chuva_ativa():
        _aviso_pendente = "Chuva lá fora — janela molhada, " \
            + "casa mais escura e pegadas na entrada"
        _aviso_timer = 2.5
        var ja := false
        for d in _logica.dividas:
            if String(d["tipo"]) == "molhado":
                ja = true
        if not ja:
            _logica._criar_divida("molhado",
                "pegadas molhadas na entrada", "sala",
                Vector3(0.75, 0.03, -1.15),
                Color(0.25, 0.28, 0.34),
                Vector3(0.85, 0.02, 0.55))


# ---------- K31: lista de compras ----------

## Itens que acabaram (estoque 0), na ordem do catalogo do
## Mercadao. Derivado: comprar/guardar tira da lista.
func lista_compras() -> Array:
    var lista: Array = []
    var pedidos = _main.get("_pedidos")
    if pedidos == null or not pedidos.has_method("catalogo"):
        return lista
    for item in pedidos.catalogo():
        if pedidos.estoque_quantidade(String(item["id"])) <= 0:
            lista.append(item)
    return lista


func _nome_curto(nome: String) -> String:
    return nome.split(" ")[0].to_lower()


## Linha do celular: "Lista: ☐ arroz ☐ feijão +2".
func texto_lista_celular() -> String:
    var lista := lista_compras()
    if lista.is_empty():
        return ""
    var nomes: Array = []
    for item in lista.slice(0, 3):
        nomes.append("☐ " + _nome_curto(String(item["nome"])))
    var texto := "Lista de compras: " + " ".join(nomes)
    if lista.size() > 3:
        texto += " +%d" % (lista.size() - 3)
    return texto


## Marca de um produto no Mercadao: ✓ ja na cestinha,
## ☐ na lista esperando, "" fora da lista.
func marca_lista(id: String, carrinho: Dictionary) -> String:
    if int(carrinho.get(id, 0)) > 0:
        return "✓ na cestinha"
    for item in lista_compras():
        if String(item["id"]) == id:
            return "☐ na lista do celular"
    return ""


## Resumo da lista pro painel do caixa: o que ja marcou e
## o que ainda falta pegar.
func texto_lista_mercado(carrinho: Dictionary) -> String:
    var lista := lista_compras()
    if lista.is_empty() and carrinho.is_empty():
        return ""
    var partes: Array = []
    for item in lista:
        var id := String(item["id"])
        partes.append("%s %s" % [
            "✓" if int(carrinho.get(id, 0)) > 0 else "☐",
            _nome_curto(String(item["nome"]))])
    if partes.is_empty():
        return ""
    return "Lista do celular: " + " · ".join(partes)


# ---------- K36: tempo dela de verdade ----------

func _construir_props_tempo_dela() -> void:
    # caderno dela (capa roxa, folhas claras): objeto dela,
    # sempre na mesa — 2 caixas, ~24 tris
    _caderno = MeshInstance3D.new()
    var capa := BoxMesh.new()
    capa.size = Vector3(0.25, 0.018, 0.34)
    _caderno.mesh = capa
    var mat_capa := StandardMaterial3D.new()
    mat_capa.albedo_color = Color(0.42, 0.25, 0.72)
    mat_capa.roughness = 0.7
    _caderno.material_override = mat_capa
    var folhas := MeshInstance3D.new()
    var fm := BoxMesh.new()
    fm.size = Vector3(0.23, 0.012, 0.32)
    folhas.mesh = fm
    var mat_folha := StandardMaterial3D.new()
    mat_folha.albedo_color = Color(0.96, 0.94, 0.88)
    folhas.material_override = mat_folha
    folhas.position = Vector3(0.008, 0.012, 0.0)
    _caderno.add_child(folhas)
    _caderno.cast_shadow = GeometryInstance3D \
        .SHADOW_CASTING_SETTING_OFF
    add_child(_caderno)
    # xicara do cha no peitoril da janela da sala
    _xicara = MeshInstance3D.new()
    var copo := CylinderMesh.new()
    copo.top_radius = 0.045
    copo.bottom_radius = 0.034
    copo.height = 0.075
    copo.radial_segments = 14
    _xicara.mesh = copo
    var mat_xicara := StandardMaterial3D.new()
    mat_xicara.albedo_color = Color(0.92, 0.55, 0.62)
    mat_xicara.roughness = 0.35
    _xicara.material_override = mat_xicara
    _xicara.position = Vector3(1.72, 0.96, -0.14)
    _xicara.cast_shadow = GeometryInstance3D \
        .SHADOW_CASTING_SETTING_OFF
    add_child(_xicara)
    # nota musical enquanto canta (so no canal)
    _nota_musical = Label3D.new()
    _nota_musical.text = "♪"
    _nota_musical.font_size = 96
    _nota_musical.pixel_size = 0.0035
    _nota_musical.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _nota_musical.modulate = Color(0.85, 0.65, 1.0)
    _nota_musical.visible = false
    add_child(_nota_musical)
    _posicionar_caderno()


func _posicionar_caderno() -> void:
    var pos := POS_MESA_FALLBACK + Vector3(0.15, 0.78, 0.1)
    var pecas = _main.get("_pecas")
    if pecas is Dictionary and pecas.has("mesa_jantar") \
            and bool(pecas["mesa_jantar"].get("colocada",
                false)):
        var no: Node3D = pecas["mesa_jantar"]["no"]
        pos = no.global_position + Vector3(0.18, 0.79, 0.08)
    _caderno.global_position = pos
    _caderno.rotation.y = 0.35


func _ancora(id_peca: String, fallback: Vector3) -> Vector3:
    var pecas = _main.get("_pecas")
    if pecas is Dictionary and pecas.has(id_peca) \
            and bool(pecas[id_peca].get("colocada", false)):
        return (pecas[id_peca]["no"] as Node3D).global_position
    return fallback


## Acao T do hobby perto de uma ancora, ou {} longe.
## Filho pedindo rouba antes de comecar (info, sem canal).
func acao_tempo_dela() -> Dictionary:
    var pos: Vector3 = _main._jogador.global_position
    # na pia quem manda e lavar/beber (mesa fica colada)
    if pos.distance_to(Vector3(1.75, 0.0, -4.95)) < 1.4:
        return {}
    var hobby := ""
    var rotulo := ""
    if pos.distance_to(POS_JANELA_SALA) < 1.35:
        hobby = "cha_janela"
        rotulo = "tomar um chá na janela"
    elif pos.distance_to(_ancora("mesa_jantar",
            POS_MESA_FALLBACK)) < 1.15:
        hobby = "caderno"
        rotulo = "rabiscar no caderno dela"
    elif pos.distance_to(_ancora("sofa",
            POS_SOFA_FALLBACK)) < 1.45:
        hobby = "cantar"
        rotulo = "cantar baixinho pra ela mesma"
    if hobby == "":
        return {}
    if _logica.degrau_demanda_filho() >= 2:
        return {"tipo": "info",
            "rotulo": "Tempo dela roubado — o filho está "
                + "pedindo (atende ele primeiro)"}
    return {"tipo": "tempo_dela", "id": hobby,
        "rotulo": "T — tempo dela: %s (%.0f s, sem produzir)"
            % [rotulo, DURACAO_TEMPO_DELA]}


## Roubo no meio do canal (crise do filho/telefone):
## chamado pela logica no poll do canal.
func canal_roubado() -> bool:
    if _logica.degrau_demanda_filho() >= 3:
        _tempo_dela_roubado += 1
        _main._avisar("O dia roubou o tempo dela — o filho "
            + "entrou em crise")
        return true
    if not _logica._telefone.is_empty():
        _tempo_dela_roubado += 1
        _main._avisar("O dia roubou o tempo dela — o "
            + "telefone tocou")
        return true
    return false


## Concluir o hobby: recupera sem produzir nada. Primeiro
## do dia rende cheio, repetido rende menos (anti-farm).
func concluir_tempo_dela(hobby: String) -> void:
    var fator: float = [1.0, 0.5, 0.25][
        mini(_tempo_dela_dia, 2)]
    _tempo_dela_dia += 1
    _ultimo_hobby = hobby
    var mae: Dictionary = _logica.mae
    mae["estresse"] = clampf(float(mae["estresse"])
        - 10.0 * fator, 0.0, 100.0)
    mae["energia"] = clampf(float(mae["energia"])
        + 6.0 * fator, 0.0, 100.0)
    if hobby == "cha_janela":
        mae["sede"] = clampf(float(mae["sede"]) + 12.0,
            0.0, 100.0)
    _logica.descanso_real += 30.0 * fator
    var nomes := {"caderno": "rabiscou no caderno dela",
        "cantar": "cantou baixinho pra ela mesma",
        "cha_janela": "tomou um chá na janela"}
    var feito := String(nomes.get(hobby, "teve um tempo dela"))
    _logica._registrar_feito("tempo dela: " + feito)
    if _logica.momento_bom == "":
        _logica.momento_bom = "um tempo só dela (%s)" % feito
    _main._jogador.set_expressao(&"feliz")
    if "suspiro_alivio" in _main._jogador.lista_animacoes():
        _main._jogador.tocar_animacao(&"suspiro_alivio")
    _main._avisar("Tempo dela: %s — estresse -%d, sem "
        % [feito, int(10.0 * fator)]
        + "produzir nada")


func tempo_dela_hoje() -> int:
    return _tempo_dela_dia


func tempo_dela_roubado_hoje() -> int:
    return _tempo_dela_roubado


## Linha da leitura do dia (K36 + K30).
func texto_leitura() -> String:
    var partes: Array = []
    if chuva_ativa() or dia_de_chuva(int(_logica.dia)):
        partes.append("Dia de chuva: janela molhada, casa "
            + "mais escura, sujeira mais rápida")
    if _tempo_dela_dia > 0:
        partes.append("Tempo dela: %d vez(es)%s — descanso "
            % [_tempo_dela_dia,
                " (roubado %d vez(es) no meio)"
                    % _tempo_dela_roubado
                if _tempo_dela_roubado > 0 else ""]
            + "de verdade, sem produzir")
    elif _tempo_dela_roubado > 0:
        partes.append("Tempo dela: nenhum — o dia roubou "
            + "todas as tentativas")
    else:
        partes.append("Tempo dela: nenhum hoje — descanso "
            + "foi só ausência de tarefa")
    return "\n".join(partes)


func estado_save() -> Dictionary:
    return {"tempo_dela_dia": _tempo_dela_dia,
        "tempo_dela_roubado": _tempo_dela_roubado,
        "ultimo_hobby": _ultimo_hobby}


func aplicar_estado_save(dados: Dictionary) -> void:
    _tempo_dela_dia = int(dados.get("tempo_dela_dia", 0))
    _tempo_dela_roubado = int(
        dados.get("tempo_dela_roubado", 0))
    _ultimo_hobby = String(dados.get("ultimo_hobby", ""))


func medidas() -> Dictionary:
    return {"particulas": particulas_total(),
        "emissores": _emissores.size(),
        "tris_props": 24 + 14 * 4}


func _process(delta: float) -> void:
    aplicar_luz_chuva()
    if _vista_foto != "":
        # legenda/prompt do tour voltam todo frame no main
        if _main._legenda:
            _main._legenda.visible = false
        if _main._prompt \
                and _vista_foto != "onda2_tempo_dela":
            _main._prompt.visible = false
    _poll_t += delta
    if _poll_t < 0.25:
        return
    var passo := _poll_t
    _poll_t = 0.0
    _aplicar_visibilidade()
    _sincronizar_som_chuva()
    var por_emissor := int(round(
        float(PARTICULAS_TOTAL / 4)
        * clampf(intensidade(), 0.35, 1.0)))
    for e in _emissores:
        if (e as CPUParticles3D).amount != por_emissor:
            (e as CPUParticles3D).amount = por_emissor
    if _aviso_pendente != "":
        _aviso_timer -= passo
        if _aviso_timer <= 0.0:
            _main._avisar(_aviso_pendente)
            _aviso_pendente = ""
    # nota musical acompanha o canal de cantar
    var cantando := false
    if _logica and not _logica._canal.is_empty() \
            and String(_logica._canal.get("tipo", "")) \
                == "tempo_dela" \
            and String(_logica._canal.get("id", "")) \
                == "cantar":
        cantando = true
    _nota_musical.visible = cantando
    if cantando:
        _nota_musical.global_position = \
            _main._jogador.global_position \
            + Vector3(0.25, 1.95, 0.0)
    _posicionar_caderno()


# ---------- fotos onda 2 (encenacao, sem editar main) ----------

## Dia de foto sem abertura deitada nem cobranca vencida
## pelo salto de hora: estado limpo p/ encenar a vista.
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


func preparar_foto(vista: String) -> void:
    _vista_foto = vista
    var jogador = _main._jogador
    for hud in [_main._ajuda, _main._legenda, _main._titulo]:
        if hud:
            hud.visible = false
    _main._montar_layout_video()
    match vista:
        "onda2_chuva_janela":
            _comecar_foto(600.0)
            forcar_chuva(1)
            jogador.definir_visao(false, true)
            jogador.ir_para(Vector3(2.20, 0.05, -2.35),
                Vector3(2.20, 1.45, 0.60))
            _main._filho.ir_para_ponto(Vector2(4.20, 4.60),
                Vector2(2.20, 0.60))
            _main._fase_a.definir_celular_visivel(false)
        "onda2_chuva_sala":
            _comecar_foto(600.0)
            forcar_chuva(1)
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(3.65, 0.05, -3.55),
                Vector3(1.55, 0.85, -0.25))
            _main._filho.ir_para_ponto(Vector2(2.90, 1.85),
                Vector2(3.55, 3.05))
            _main._fase_a.definir_celular_visivel(false)
        "onda2_lista_celular":
            _comecar_foto(600.0)
            # leite e fruta acabaram na geladeira
            for id in ["leite", "fruta"]:
                var item: Dictionary = \
                    _main._rotina.item(id)
                item["local"] = "consumida"
                item["porcoes"] = 0
                (item["no"] as Node3D).visible = false
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(1.60, 0.05, -2.60),
                Vector3(4.20, 0.90, -3.40))
            _logica._atualizar_celular(true)
            _main._fase_a.definir_celular_visivel(true)
        "onda2_lista_mercado":
            _comecar_foto(600.0)
            var item_leite: Dictionary = \
                _main._rotina.item("leite")
            item_leite["local"] = "consumida"
            item_leite["porcoes"] = 0
            (item_leite["no"] as Node3D).visible = false
            var pedidos = _main._pedidos
            pedidos.preparar_vista("fase_j_mercado_caixa")
            # arroz ja na cestinha (✓), leite ainda falta (☐)
            pedidos._carrinho = {"arroz": 1, "pao_frances": 2}
            jogador.ir_para(
                pedidos.ORIGEM_MERCADO
                    + Vector3(-4.6, 0.05, -2.4),
                pedidos.ORIGEM_MERCADO
                    + Vector3(2.0, 1.1, -8.5))
            pedidos.abrir_caixa()
        "onda2_tempo_dela":
            _comecar_foto(1020.0)
            forcar_chuva(1)
            for k in _logica.filho_nec:
                _logica.filho_nec[k] = 10.0
            _main._filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.20, 0.60))
            jogador.definir_visao(true, true)
            jogador.ir_para(Vector3(2.20, 0.05, -0.95),
                Vector3(2.20, 1.20, 0.40))
            _logica._iniciar_canal("tempo_dela",
                "tomando um chá na janela",
                DURACAO_TEMPO_DELA, "cha_janela")
            _logica._atualizar_prompt_logica()
            _main._fase_a.definir_celular_visivel(false)
    if _main._legenda:
        _main._legenda.visible = false
    if _main._prompt and vista != "onda2_tempo_dela":
        _main._prompt.visible = false
    _aplicar_visibilidade()
    aplicar_luz_chuva()
