extends Node3D
## Props na mao da mae (Lista 3, Onda 1: K1 + K14).
## - K1 celular: aparece na mao direita durante a animacao
##   falar_telefone (atender ligacao) e, em 3a pessoa, com o
##   HUD do celular aberto (tecla C). Em 1a pessoa com o HUD
##   aberto nao duplica: o painel do HUD ja e o celular na
##   frente dela. Tela por emissivo (sem luz nova).
## - K14 controle: aparece na mao direita (a do lado da
##   camera em 3a pessoa) enquanto o casa_interativa esta
##   com "controle_sala" carregando (a regra "TV so com o
##   controle na mao" ja existia; o objeto da mesa vira so a
##   previa de posicionamento translucida sobre superficie,
##   ver casa_interativa.atualizar_fantasma). Se o celular
##   entra (ligacao/HUD), ele tem precedencia visual na mesma
##   mao e o controle recolhe ate a ligacao/HUD acabar -- a
##   regra de carregando nao muda, so o desenho.
## Malhas procedurais fundidas por vertex color (2 draw calls
## por prop, sem asset/import novo): celular 144 tris
## (teto 300), controle 156 tris (teto 200).
## Acoplamento: filho do Jogador (FORA do Modelo, que some em
## 1a pessoa) seguindo o osso da mao do Skeleton3D por codigo;
## em 1a pessoa mistura p/ pose de viewmodel junto a camera
## conforme a transicao 1a<->3a do player.gd, entao o prop
## acompanha a camera recuando sem trocar de lugar de repente.
## Entrada/saida sem pop: escala + deslize p/ a palma em
## ~0,25 s (mesmo tempo da mistura da animacao de atender e
## do gesto de pegar), emissivo da tela acompanhando.
## Quem liga e o player.gd (setup); estado vem de leitura:
## animacao_atual() do jogador, carregando() da casa e
## celular_visivel() da Fase A (nos irmaos, achados sob demanda
## porque nascem depois do Jogador no _ready do main).
##
## Talher em uso (2026-12-28, Lukas: "existe talher mas nao se
## usa"): refeicao de verdade (prato servido na mesa + dono
## sentado na cadeira dele, mesmo criterio do _processar_comer
## da cozinha_rotina) com o talher posto na mesa = o GARFO do
## conjunto sai do lugar pra mao direita (faca/colher ficam),
## pose comer_talher externa no pose_bracos (prato -> boca em
## ciclo) e o garfo acompanha o osso; levantar/terminar devolve
## o garfo ao lugar exato. Ao terminar (sinal comeu da rotina)
## o talher usado fica "sujo" de verdade (estado do item +
## veu marrom translucido) e entra no ciclo que ja existia:
## por na pia conta na louca e o T lava (marcar_lavado volta
## "limpo" e o veu some). Sem talher na mesa, come sem pose --
## nao mima garfo invisivel. Filho idem, com o esqueleto dele.
##
## Vassoura na mao (casa_interativa guarda o objeto/estado):
## carregando "vassoura", o no dela acompanha a mao direita
## diagonal; varrendo (casa.varrendo() >= 0), pose varrer
## externa e a cabeca varre o chao a frente dela.
##
## Item carregado na mao (Lista 7 B0.2, 2026-12-29): o no
## do item carregando e o FANTASMA de posicionar (verde/
## vermelho, snap K46 continua mandando no pegar/pousar),
## entao ele nao pode ir pra mao sem quebrar o pousar. A
## leitura na mao e uma duplicata leve do mesmo no (mesmas
## surfaces, sem colisao/script/overlay), ancorada no osso
## da mao direita como celular/controle/garfo: xicara, copo,
## prato, panela, caixa, livro leem na mao dela em 1a e 3a
## pessoa, sem atravessar a camera (alvo da pose segurar ja
## fica a frente/abaixo da cabeca). Custo: draw calls do
## item so enquanto carrega; pousou/devolveu, duplicata some.
## Controle/vassoura/celular ja tem prop proprio e ficam fora.

const OSSO_DIREITA := "mixamorig_RightHand"
const OSSO_ESQUERDA := "mixamorig_LeftHand"
## Poses de viewmodel (1a pessoa), no espaco da camera
## (olha -Z, X direita, Y cima): controle embaixo a direita
## apontando p/ frente; celular na borda direita, junto a
## orelha, tela virada p/ ela.
const VM_CONTROLE_POS := Vector3(0.21, -0.21, -0.45)
const VM_CONTROLE_ROT := Vector3(0.75, -0.18, 0.10)
const VM_CELULAR_POS := Vector3(0.40, -0.08, -0.36)
const VM_CELULAR_ROT := Vector3(0.10, -1.35, -0.12)
const VELOCIDADE_ENTRADA := 4.0  # fator/s: ~0,25 s sem pop

var _jogador: CharacterBody3D
var _esqueleto: Skeleton3D
var _osso_direita := -1
var _osso_esquerda := -1
var _casa: Node  # casa_interativa.gd (irmao, sob demanda)
var _fase_a: Node  # fase_a_placeholders.gd (idem)
var _celular: Node3D
var _controle: Node3D
var _tela_mat: StandardMaterial3D
var _ir_mat: StandardMaterial3D
var _cel_fator := 0.0   # 0 guardado, 1 na mao (entrada/saida)
var _con_fator := 0.0
var _cel_modo := 0      # 0 nenhum, 1 telefone, 2 HUD (pose)
var _tv_ligada := false
var _ir_pulso := 0.0    # pisca o infravermelho ao alternar a TV
var _tempo := 0.0       # balanco leve do viewmodel andando
var _tris := {"celular": 0, "controle": 0}
var _rotina: Node       # cozinha_rotina.gd (irmao, sob demanda)
var _filho: Node3D      # filho_npc (irmao "Filho", sob demanda)
var _esq_filho: Skeleton3D
var _osso_filho_direita := -1
var _mat_sujo: StandardMaterial3D  # veu do talher usado
# dono -> {ativo, fator, suporte, pecas: [{no, pai, local}]}
var _garfos := {"mae": {}, "filho": {}}
var _vassoura_fator := 0.0  # 0 carregando, 1 varrendo
var _cozinha: Node  # cozinha_interativa.gd (irmao)
var _item_mao_id := ""      # B0.2: item duplicado na mao
var _item_mao_no: Node3D
var _item_mao_fator := 0.0
var _item_mao_duas := false
var _contador_clone_mao := 0


func setup(jogador: CharacterBody3D, no_menu := false) -> void:
    # depois da camada de bracos (pose_bracos, prioridade
    # 100): o prop pousa na mao ja na pose de segurar, nao na
    # mao balancando do walk um quadro atras
    process_priority = 110
    _jogador = jogador
    var pilha: Array = [jogador.get_node("Modelo")]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            _esqueleto = no
        pilha.append_array(no.get_children())
    if _esqueleto:
        _osso_direita = _esqueleto.find_bone(OSSO_DIREITA)
        _osso_esquerda = _esqueleto.find_bone(OSSO_ESQUERDA)
    _mat_sujo = StandardMaterial3D.new()
    _mat_sujo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _mat_sujo.albedo_color = Color(0.42, 0.28, 0.14, 0.38)
    _mat_sujo.roughness = 0.9
    _celular = _construir_celular()
    _controle = _construir_controle()
    add_child(_celular)
    add_child(_controle)
    _celular.visible = false
    _controle.visible = false
    # fundo do menu: mae sentada sem prop, nao gasta _process
    set_process(not no_menu and _esqueleto != null
        and _osso_direita >= 0 and _osso_esquerda >= 0)


## Leitura p/ teste/screenshot: fator de entrada e tris reais.
func estado_props() -> Dictionary:
    return {
        "celular_fator": _cel_fator, "celular_modo": _cel_modo,
        "celular_visivel": _celular != null and _celular.visible,
        "controle_fator": _con_fator,
        "controle_visivel": _controle != null
            and _controle.visible,
        "tris_celular": _tris["celular"],
        "tris_controle": _tris["controle"],
        "garfo_mae_fator": float(
            _garfos["mae"].get("fator", 0.0)),
        "garfo_filho_fator": float(
            _garfos["filho"].get("fator", 0.0)),
        "vassoura_na_mao": _casa != null
            and _casa.carregando() == "vassoura",
        "item_mao_id": _item_mao_id,
        "item_mao_visivel": _item_mao_no != null
            and _item_mao_no.visible,
    }


func _process(delta: float) -> void:
    _tempo += delta
    if _casa == null or _fase_a == null \
            or _rotina == null or _filho == null \
            or _cozinha == null:
        var pai := _jogador.get_parent()
        if pai:
            if _casa == null:
                _casa = pai.get_node_or_null("CasaInterativa")
            if _fase_a == null:
                _fase_a = pai.get_node_or_null(
                    "FaseAPlaceholders")
            if _rotina == null:
                _rotina = pai.get_node_or_null("CozinhaRotina")
                if _rotina and _rotina.has_signal("comeu") \
                        and not _rotina.comeu.is_connected(
                            _ao_comeu):
                    _rotina.comeu.connect(_ao_comeu)
            if _filho == null:
                _filho = pai.get_node_or_null("Filho")
            if _cozinha == null:
                _cozinha = pai.get_node_or_null(
                    "CozinhaInterativa")
    # K1: telefone manda; HUD (C) so em 3a pessoa (em 1a o
    # painel ja e o celular; ver cabecalho)
    var alvo_cel := 0.0
    if _jogador.animacao_atual() == &"falar_telefone":
        _cel_modo = 1
        alvo_cel = 1.0
    elif _fase_a and _fase_a.celular_visivel() \
            and _jogador.terceira_pessoa:
        _cel_modo = 2
        alvo_cel = 1.0
    _cel_fator = move_toward(_cel_fator, alvo_cel,
        VELOCIDADE_ENTRADA * delta)
    # K14: controle carregando na casa = controle na mao
    var com_controle: bool = _casa != null \
        and _casa.carregando() == "controle_sala" \
        and alvo_cel == 0.0  # celular tem a mao direita
    _con_fator = move_toward(_con_fator,
        1.0 if com_controle else 0.0,
        VELOCIDADE_ENTRADA * delta)
    if _casa:
        var tv: bool = _casa.esta_ligado("sala_tv")
        if tv != _tv_ligada:
            _tv_ligada = tv
            if com_controle:
                _ir_pulso = 1.0  # clique do controle le na mao
    _ir_pulso = move_toward(_ir_pulso, 0.0, 3.5 * delta)
    _tela_mat.emission_energy_multiplier = \
        0.25 + 1.15 * _cel_fator
    _ir_mat.emission_energy_multiplier = \
        0.35 + 3.0 * _ir_pulso
    _aplicar_pose(_celular, _cel_fator, _osso_direita, true)
    _aplicar_pose(_controle, _con_fator, _osso_direita, false)
    _atualizar_garfo("mae", delta)
    _atualizar_garfo("filho", delta)
    _atualizar_vassoura(delta)
    _atualizar_item_mao(delta, alvo_cel > 0.0)


## Pose final do prop: mistura osso (3a pessoa) <-> viewmodel
## (1a pessoa) pela transicao do player; deitada o modelo
## esta visivel, entao vale o osso. Escala/deslize do fator
## dao a entrada/saida sem pop.
func _aplicar_pose(prop: Node3D, fator: float, osso: int,
        celular: bool) -> void:
    prop.visible = fator > 0.02
    if not prop.visible:
        return
    var pose_osso := _pose_osso(osso, celular)
    var t := 1.0
    if not _jogador.deitada:
        var transicao := float(_jogador.get("_transicao"))
        t = transicao * transicao * (3.0 - 2.0 * transicao)
    var pose := pose_osso
    if t < 0.999:
        var pose_vm := _pose_viewmodel(celular)
        var q := Quaternion(pose_vm.basis).slerp(
            Quaternion(pose_osso.basis), t)
        pose = Transform3D(Basis(q),
            pose_vm.origin.lerp(pose_osso.origin, t))
    var e := fator * fator * (3.0 - 2.0 * fator)
    var escala := 0.45 + 0.55 * e
    # desliza p/ a palma ao entrar (celular desce pelo eixo
    # dele; controle recua p/ o pulso): nasce na mao, nao no ar
    var deslize := pose.basis.y * (-(1.0 - e) * 0.05) \
        if celular else pose.basis.z * ((1.0 - e) * 0.04)
    prop.global_transform = Transform3D(
        pose.basis.scaled(Vector3.ONE * escala),
        pose.origin + deslize)


## Osso da mao -> pose do prop. Eixos do osso Mixamo: Y =
## pulso->dedos, Z = dorso da mao (palma p/ -Z), X = frente.
## Celular (X largura, Y altura, Z espessura, tela +Z): altura
## ao longo dos dedos, tela p/ o lado da palma (orelha dela;
## de fora le a capa roxa e o modulo de camera).
## Controle (X largura, Y botoes, Z comprimento, frente -Z):
## frente p/ a frente dela (eixo X do osso) e botoes p/ fora
## (dorso): apontando p/ TV sentada e lendo de perfil com o
## braco ao lado do corpo. Ao longo dos dedos ele sumia
## atras da mao/coxa e so a ponta aparecia.
func _pose_osso(osso: int, celular: bool) -> Transform3D:
    var mundo: Transform3D = _esqueleto.global_transform \
        * _esqueleto.get_bone_global_pose(osso)
    var b := mundo.basis.orthonormalized()
    if celular:
        return Transform3D(Basis(-b.x, b.y, -b.z),
            mundo.origin + b.y * 0.045 - b.z * 0.014)
    return Transform3D(Basis(-b.y, b.z, -b.x),
        mundo.origin + b.y * 0.05 + b.x * 0.03 + b.z * 0.03)


func _pose_viewmodel(celular: bool) -> Transform3D:
    var camera: Camera3D = _jogador.camera
    var pos := VM_CELULAR_POS if celular else VM_CONTROLE_POS
    var rot := VM_CELULAR_ROT if celular else VM_CONTROLE_ROT
    if not celular:
        # balanco leve andando (viewmodel colado na camera le
        # como objeto de HUD; o balanco devolve a mao dela)
        var vel := Vector2(_jogador.velocity.x,
            _jogador.velocity.z).length()
        pos.y += sin(_tempo * 9.0) * 0.006 \
            * clampf(vel / 1.6, 0.0, 1.0)
    return camera.global_transform \
        * Transform3D(Basis.from_euler(rot), pos)


# ---------- talher em uso: garfo na mao (mae e filho) ----------

func _pose_no(esq: Skeleton3D) -> Node:
    return esq.get_node_or_null("PoseBracos") if esq else null


func _garantir_esqueleto_filho() -> void:
    if _esq_filho or _filho == null:
        return
    var modelo := _filho.get_node_or_null("Modelo")
    if modelo == null:
        return
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            _esq_filho = no
            _osso_filho_direita = _esq_filho.find_bone(
                OSSO_DIREITA)
            return
        pilha.append_array(no.get_children())


## Refeicao acontecendo de verdade p/ este dono: mesmo
## criterio do _processar_comer da rotina (prato servido na
## mesa + sentado na cadeira dele), lido sem editar a rotina.
func _comendo(dono: String) -> bool:
    if _rotina == null:
        return false
    var prato_id := "prato_" + dono
    if not _rotina.tem_item(prato_id) \
            or _rotina.local_item(prato_id) != "mesa" \
            or _rotina.estado_item(prato_id) \
                not in ["pronta", "passada"]:
        return false
    if dono == "mae":
        var pai := _jogador.get_parent()
        return pai != null and String(
            pai.get("_sentado_em")) == "cadeira_jantar_1"
    return _filho != null and String(
        _filho.get("sentado_em")) == "cadeira_jantar_2"


func _atualizar_garfo(dono: String, delta: float) -> void:
    var estado: Dictionary = _garfos[dono]
    if _rotina == null:
        return
    var talher_id := "talher_" + dono
    if not _rotina.tem_item(talher_id):
        if estado.get("ativo", false):
            _devolver_garfo(dono)
        return
    var item: Dictionary = _rotina.item(talher_id)
    var no: Node3D = item["no"]
    var na_mesa: bool = _rotina.local_item(talher_id) == "mesa" \
        and _rotina.carregando() != talher_id \
        and is_instance_valid(no)
    var comendo := na_mesa and _comendo(dono)
    if comendo and not estado.get("ativo", false) \
            and not estado.get("sem_garfo", false):
        _pegar_garfo(dono, item)
        estado = _garfos[dono]
    if not comendo:
        estado.erase("sem_garfo")
    if estado.get("ativo", false):
        if not na_mesa:
            # mae pegou o talher / save carregou: garfo volta
            # pro conjunto na hora, sem ficar orfao na mao
            _devolver_garfo(dono)
        else:
            var fator := move_toward(
                float(estado["fator"]),
                1.0 if comendo else 0.0, delta / 0.45)
            estado["fator"] = fator
            if comendo:
                var esq := _esqueleto if dono == "mae" \
                    else _esq_filho
                var pose := _pose_no(esq)
                if pose and pose.has_method(
                        "definir_pose_externa"):
                    pose.definir_pose_externa(
                        &"comer_talher", 0.5)
            var suporte: Node3D = estado["suporte"]
            var inicio: Transform3D = no.global_transform \
                * Transform3D(Basis.IDENTITY,
                    Vector3(-0.055, 0.004, 0.02))
            var mao := _pose_garfo_mao(dono)
            var e := fator * fator * (3.0 - 2.0 * fator)
            var q := Quaternion(inicio.basis).slerp(
                Quaternion(mao.basis), e)
            suporte.global_transform = Transform3D(
                Basis(q), inicio.origin.lerp(mao.origin, e))
            if fator <= 0.0 and not comendo:
                _devolver_garfo(dono)
    _atualizar_veu_sujo(item, _garfos[dono])


## Destaca so as pecas Garfo_* do conjunto p/ um suporte
## nosso (faca/colher ficam no lugar); guarda pai + transform
## local de cada peca p/ devolver exato.
func _pegar_garfo(dono: String, item: Dictionary) -> void:
    if dono == "filho":
        _garantir_esqueleto_filho()
        if _esq_filho == null or _osso_filho_direita < 0:
            _garfos[dono] = {"sem_garfo": true}
            return
    var no: Node3D = item["no"]
    var pecas_garfo: Array = []
    var pilha: Array = [no]
    while not pilha.is_empty():
        var atual: Node = pilha.pop_back()
        if atual != no and atual is Node3D \
                and String(atual.name).begins_with("Garfo_"):
            pecas_garfo.append(atual)
        pilha.append_array(atual.get_children())
    if pecas_garfo.is_empty():
        _garfos[dono] = {"sem_garfo": true}
        return
    var suporte := Node3D.new()
    suporte.name = "SuporteGarfo_" + dono
    add_child(suporte)
    suporte.global_transform = no.global_transform \
        * Transform3D(Basis.IDENTITY,
            Vector3(-0.055, 0.004, 0.02))
    var pecas: Array = []
    for peca in pecas_garfo:
        var global: Transform3D = peca.global_transform
        pecas.append({"no": peca, "pai": peca.get_parent(),
            "local": peca.transform})
        peca.get_parent().remove_child(peca)
        suporte.add_child(peca)
        peca.global_transform = global
    _garfos[dono] = {"ativo": true, "fator": 0.0,
        "suporte": suporte, "pecas": pecas}


func _devolver_garfo(dono: String) -> void:
    var estado: Dictionary = _garfos[dono]
    if not estado.get("ativo", false):
        _garfos[dono] = {}
        return
    for dados in estado["pecas"]:
        var peca: Node3D = dados["no"]
        var pai: Node = dados["pai"]
        if is_instance_valid(peca) and is_instance_valid(pai):
            if peca.get_parent():
                peca.get_parent().remove_child(peca)
            pai.add_child(peca)
            peca.transform = dados["local"]
    var suporte: Node3D = estado["suporte"]
    if is_instance_valid(suporte):
        suporte.queue_free()
    _garfos[dono] = {}


## Garfo na mao direita: dentes (-Z do suporte) ao longo dos
## dedos (Y do osso), plano do garfo no dorso (Z do osso).
func _pose_garfo_mao(dono: String) -> Transform3D:
    var esq := _esqueleto if dono == "mae" else _esq_filho
    var osso := _osso_direita if dono == "mae" \
        else _osso_filho_direita
    if esq == null or osso < 0:
        return Transform3D.IDENTITY
    var mundo: Transform3D = esq.global_transform \
        * esq.get_bone_global_pose(osso)
    var b := mundo.basis.orthonormalized()
    return Transform3D(Basis(b.x, b.z, -b.y),
        mundo.origin + b.y * 0.02 + b.z * 0.01)


## Terminou de comer: o talher que estava posto (e foi usado)
## fica sujo de verdade. O ciclo da pia ja o alcanca (louca da
## rotina inclui talher; T lava e marcar_lavado volta limpo).
func _ao_comeu(quem: String) -> void:
    if _rotina == null:
        return
    var talher_id := "talher_" + quem
    if _rotina.tem_item(talher_id) \
            and _rotina.local_item(talher_id) == "mesa":
        _rotina.item(talher_id)["estado"] = "sujo"


## Veu marrom no talher sujo (leitura sem texto). Nao atropela
## o destaque de mira da rotina (overlay nao-nulo e nao-nosso
## fica); quando o destaque limpa, o veu volta no frame.
func _atualizar_veu_sujo(item: Dictionary,
        estado: Dictionary) -> void:
    var sujo: bool = String(item.get("estado", "")) == "sujo"
    var raizes: Array = [item["no"]]
    if estado.get("ativo", false):
        raizes.append(estado["suporte"])
    for raiz in raizes:
        if raiz == null or not is_instance_valid(raiz):
            continue
        var pilha: Array = [raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D:
                var mi := no as MeshInstance3D
                if sujo and mi.material_overlay == null:
                    mi.material_overlay = _mat_sujo
                elif not sujo \
                        and mi.material_overlay == _mat_sujo:
                    mi.material_overlay = null
            pilha.append_array(no.get_children())


# ---------- vassoura na mao (estado e da casa) ----------

func _atualizar_vassoura(delta: float) -> void:
    if _casa == null or _casa.carregando() != "vassoura" \
            or not _casa.has_method("objeto_no"):
        _vassoura_fator = 0.0
        return
    var no: Node3D = _casa.objeto_no("vassoura")
    if no == null or not is_instance_valid(no):
        return
    var varrendo: float = _casa.varrendo() \
        if _casa.has_method("varrendo") else -1.0
    _vassoura_fator = move_toward(_vassoura_fator,
        1.0 if varrendo >= 0.0 else 0.0, delta / 0.35)
    if varrendo >= 0.0:
        var pose := _pose_no(_esqueleto)
        if pose and pose.has_method("definir_pose_externa"):
            pose.definir_pose_externa(&"varrer", 0.5)
    var frente := -_jogador.global_transform.basis.z
    frente.y = 0.0
    frente = frente.normalized() \
        if frente.length() > 0.01 else Vector3(0, 0, -1)
    var direita := Vector3(-frente.z, 0.0, frente.x)
    var mae_pos := _jogador.global_position
    var mundo_mao: Transform3D = _esqueleto.global_transform \
        * _esqueleto.get_bone_global_pose(_osso_direita)
    # carregando: cabeca baixa a frente, cabo diagonal p/ cima
    var cabeca_carregando := mundo_mao.origin \
        + frente * 0.40 + direita * 0.08 \
        + Vector3(0.0, -0.80, 0.0)
    cabeca_carregando.y = maxf(cabeca_carregando.y, 0.06)
    var eixo_carregando := (mundo_mao.origin
        + Vector3(0.0, 0.38, 0.0) - cabeca_carregando) \
        .normalized()
    # varrendo: cabeca no chao a frente, balanco sincronizado
    # com o das maos (pose varrer, mesma frequencia/fase aprox)
    var cabeca_varrendo := mae_pos + frente * 0.62 \
        + direita * sin(_tempo * 3.4) * 0.30
    cabeca_varrendo.y = 0.02
    var eixo_varrendo := (mae_pos
        + Vector3(0.0, 0.98, 0.0) - cabeca_varrendo) \
        .normalized()
    var e := _vassoura_fator * _vassoura_fator \
        * (3.0 - 2.0 * _vassoura_fator)
    var cabeca := cabeca_carregando.lerp(cabeca_varrendo, e)
    var eixo := eixo_carregando.lerp(eixo_varrendo, e) \
        .normalized()
    var eixo_x := Vector3.UP.cross(eixo)
    eixo_x = eixo_x.normalized() \
        if eixo_x.length() > 0.01 else direita
    var eixo_z := eixo_x.cross(eixo).normalized()
    no.visible = true
    no.global_transform = Transform3D(
        Basis(eixo_x, eixo, eixo_z), cabeca)


# ---------- item carregado na mao (Lista 7 B0.2) ----------

## Fonte do item carregando: [id, no, duas_maos] ou [].
## O dono do estado continua sendo rotina/cozinha/casa;
## aqui so lemos (mesmo desenho do garfo/vassoura).
func _fonte_item_mao() -> Array:
    if _rotina and _rotina.carregando() != "":
        var id: String = _rotina.carregando()
        var item: Dictionary = _rotina.item(id)
        if item.has("no") and is_instance_valid(item["no"]):
            return ["rotina:" + id, item["no"],
                String(item.get("tipo", "")) == "panela"]
    if _cozinha and _cozinha.carregando() != "":
        var id2: String = _cozinha.carregando()
        var utensilios: Dictionary = \
            _cozinha.get("_utensilios")
        if utensilios.has(id2) and is_instance_valid(
                utensilios[id2]["no"]):
            return ["cozinha:" + id2,
                utensilios[id2]["no"],
                id2.begins_with("panela")]
    if _casa and _casa.carregando() != "" \
            and _casa.carregando() not in [
                "controle_sala", "vassoura"]:
        var id3: String = _casa.carregando()
        var no3: Node3D = _casa.objeto_no(id3)
        if no3 and is_instance_valid(no3):
            return ["casa:" + id3, no3, false]
    return []


func _atualizar_item_mao(delta: float,
        celular_na_mao: bool) -> void:
    var fonte := [] if celular_na_mao \
        else _fonte_item_mao()
    var id := String(fonte[0]) if not fonte.is_empty() \
        else ""
    if id != _item_mao_id:
        if _item_mao_no and is_instance_valid(_item_mao_no):
            _item_mao_no.queue_free()
        _item_mao_no = null
        _item_mao_id = id
        _item_mao_fator = 0.0
        if not fonte.is_empty():
            _item_mao_duas = bool(fonte[2])
            _item_mao_no = _duplicar_item(fonte[1])
            if _item_mao_no:
                add_child(_item_mao_no)
    if _item_mao_no == null:
        return
    _item_mao_fator = move_toward(_item_mao_fator, 1.0,
        VELOCIDADE_ENTRADA * delta)
    var e := _item_mao_fator * _item_mao_fator \
        * (3.0 - 2.0 * _item_mao_fator)
    _item_mao_no.visible = e > 0.02
    if not _item_mao_no.visible:
        return
    var mundo_mao: Transform3D = \
        _esqueleto.global_transform \
        * _esqueleto.get_bone_global_pose(_osso_direita)
    var frente := -_jogador.global_transform.basis.z
    frente.y = 0.0
    frente = frente.normalized() \
        if frente.length() > 0.01 else Vector3(0, 0, -1)
    var direita := Vector3(-frente.z, 0.0, frente.x)
    var pos := mundo_mao.origin + frente * 0.03 \
        + Vector3(0.0, -0.015, 0.0)
    if _item_mao_duas:
        # panela entre as duas maos (alvo segurar_duas_maos)
        var centro := _jogador.global_position \
            + frente * 0.27 + Vector3(0.0, 0.92, 0.0)
        pos = pos.lerp(centro, 0.6)
    # item em pe, frente dela; escala de entrada sem pop
    var escala := 0.55 + 0.45 * e
    _item_mao_no.global_transform = Transform3D(
        Basis(direita, Vector3.UP, -frente).scaled(
            Vector3.ONE * escala), pos)


## Duplicata leve: mesmas malhas/materiais, sem colisao,
## sem script e sem overlay do fantasma/destaque.
## Clone visual manual, no a no: duplicate() da arvore
## inteira quebrava nos filhos criados em runtime sem
## nome (forma do CorpoRotina, disco/pedacos do conteudo
## da panela/copo): "Child node disappeared while
## duplicating" + Node not found a cada pegada. Aqui so
## o visual atravessa (malha/rotulo/sprite + conteineres
## com transform/visibilidade); colisao, camera, luz,
## som e particula ficam no original.
func _duplicar_item(origem: Node3D) -> Node3D:
    var copia := _clonar_visual(origem)
    if copia == null:
        return null
    copia.name = "ItemNaMaoB02"
    copia.visible = false
    return copia


func _clonar_visual(origem: Node) -> Node3D:
    if origem is CollisionObject3D \
            or origem is CollisionShape3D \
            or origem is Camera3D or origem is Light3D \
            or origem is AudioStreamPlayer3D \
            or origem is GPUParticles3D \
            or origem is CPUParticles3D:
        return null
    var copia: Node3D
    if origem is MeshInstance3D:
        copia = origem.duplicate(false) as MeshInstance3D
        (copia as MeshInstance3D).material_overlay = null
        # item na mao le em qualquer comodo: sem o bit
        # de gate/comodo que a leveza pos no original
        (copia as MeshInstance3D).layers = 1
    elif origem is VisualInstance3D:
        # rotulo/sprite do item (etiqueta do cafe etc.)
        copia = origem.duplicate(false) as Node3D
        (copia as VisualInstance3D).layers = 1
    elif origem is Skeleton3D \
            or origem is BoneAttachment3D:
        copia = origem.duplicate(false) as Node3D
    elif origem is Node3D:
        copia = Node3D.new()
        copia.transform = (origem as Node3D).transform
        copia.visible = (origem as Node3D).visible
    else:
        return null
    if copia == null:
        return null
    if copia.get_script() != null:
        copia.set_script(null)
    if String(origem.name).begins_with("@"):
        _contador_clone_mao += 1
        copia.name = "%sMao%d" % [origem.get_class(),
            _contador_clone_mao]
    else:
        copia.name = origem.name
    for filho in origem.get_children():
        var clone_filho := _clonar_visual(filho)
        if clone_filho:
            copia.add_child(clone_filho)
    return copia


# ---------- malhas procedurais fundidas (vertex color) ----------

## Caixas [centro, tamanho, cor] numa malha so: 12 tris e
## 1 draw call por grupo, em vez de um MeshInstance por peca.
func _malha_caixas(caixas: Array) -> ArrayMesh:
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var cores := PackedColorArray()
    # faces: [normal, 4 cantos em sinais de meia-extensao]
    var faces := [
        [Vector3(0, 0, 1), [[-1, -1, 1], [1, -1, 1],
            [1, 1, 1], [-1, 1, 1]]],
        [Vector3(0, 0, -1), [[1, -1, -1], [-1, -1, -1],
            [-1, 1, -1], [1, 1, -1]]],
        [Vector3(1, 0, 0), [[1, -1, 1], [1, -1, -1],
            [1, 1, -1], [1, 1, 1]]],
        [Vector3(-1, 0, 0), [[-1, -1, -1], [-1, -1, 1],
            [-1, 1, 1], [-1, 1, -1]]],
        [Vector3(0, 1, 0), [[-1, 1, 1], [1, 1, 1],
            [1, 1, -1], [-1, 1, -1]]],
        [Vector3(0, -1, 0), [[-1, -1, -1], [1, -1, -1],
            [1, -1, 1], [-1, -1, 1]]],
    ]
    for caixa in caixas:
        var centro: Vector3 = caixa[0]
        var meia: Vector3 = (caixa[1] as Vector3) * 0.5
        var cor: Color = caixa[2]
        for face in faces:
            var cantos: Array = []
            for sinal in face[1]:
                cantos.append(centro + Vector3(
                    meia.x * float(sinal[0]),
                    meia.y * float(sinal[1]),
                    meia.z * float(sinal[2])))
            for i in [0, 1, 2, 0, 2, 3]:
                verts.append(cantos[i])
                normais.append(face[0])
                cores.append(cor)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = normais
    arrays[Mesh.ARRAY_COLOR] = cores
    var malha := ArrayMesh.new()
    malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
        arrays)
    return malha


func _material_corpo() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.vertex_color_use_as_albedo = true
    m.roughness = 0.55
    m.metallic = 0.05
    return m


func _peca(nome: String, caixas: Array,
        mat: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = _malha_caixas(caixas)
    mi.material_override = mat
    # prop pequeno/viewmodel: sombra nao le e custa passe
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return mi


## K1: celular 7,6 x 15,2 cm, capa roxa (identidade do jogo),
## tela emissiva com cards (le como tela acesa de longe, sem
## textura). Origem no pegada da palma (terco inferior).
func _construir_celular() -> Node3D:
    var raiz := Node3D.new()
    raiz.name = "CelularMao"
    var corpo := [
        # capa roxa atras, corpo preto na frente
        [Vector3(0, 0.01, -0.002), Vector3(0.076, 0.152, 0.007),
            Color(0.23, 0.12, 0.38)],
        [Vector3(0, 0.01, 0.0015), Vector3(0.072, 0.148, 0.008),
            Color(0.05, 0.05, 0.07)],
        # modulo de camera + lente (o que le de costas, na orelha)
        [Vector3(-0.02, 0.062, -0.007),
            Vector3(0.028, 0.028, 0.003), Color(0.12, 0.10, 0.18)],
        [Vector3(-0.02, 0.062, -0.009),
            Vector3(0.011, 0.011, 0.002), Color(0.05, 0.12, 0.22)],
        # botoes laterais
        [Vector3(0.038, 0.035, 0), Vector3(0.003, 0.028, 0.005),
            Color(0.35, 0.35, 0.40)],
        [Vector3(0.038, 0.005, 0), Vector3(0.003, 0.018, 0.005),
            Color(0.35, 0.35, 0.40)],
        # alto-falante da frente
        [Vector3(0, 0.078, 0.006), Vector3(0.02, 0.003, 0.002),
            Color(0.20, 0.20, 0.24)],
    ]
    _tela_mat = StandardMaterial3D.new()
    _tela_mat.vertex_color_use_as_albedo = true
    _tela_mat.emission_enabled = true
    _tela_mat.emission = Color(0.45, 0.55, 1.0)
    _tela_mat.emission_energy_multiplier = 0.25
    _tela_mat.roughness = 0.3
    var tela := [
        [Vector3(0, 0.008, 0.006), Vector3(0.064, 0.134, 0.002),
            Color(0.16, 0.20, 0.42)],
        [Vector3(-0.014, 0.068, 0.0075),
            Vector3(0.03, 0.008, 0.001), Color(0.85, 0.90, 1.0)],
        [Vector3(0, 0.045, 0.0075), Vector3(0.052, 0.02, 0.001),
            Color(0.55, 0.65, 0.95)],
        [Vector3(0, 0.018, 0.0075), Vector3(0.052, 0.02, 0.001),
            Color(0.42, 0.35, 0.75)],
        [Vector3(0, -0.052, 0.0075), Vector3(0.024, 0.004, 0.001),
            Color(0.90, 0.92, 1.0)],
    ]
    raiz.add_child(_peca("CorpoCelular", corpo,
        _material_corpo()))
    raiz.add_child(_peca("TelaCelular", tela, _tela_mat))
    _tris["celular"] = (corpo.size() + tela.size()) * 12
    return raiz


## K14: controle 5,2 x 16 cm, power vermelho, cruz direcional
## e 6 botoes; infravermelho emissivo na frente (pisca ao
## alternar a TV). Origem no centro da pegada.
func _construir_controle() -> Node3D:
    var raiz := Node3D.new()
    raiz.name = "ControleMao"
    var corpo := [
        [Vector3(0, 0, 0), Vector3(0.052, 0.024, 0.16),
            Color(0.07, 0.07, 0.09)],
        [Vector3(0, 0.013, -0.005), Vector3(0.046, 0.006, 0.148),
            Color(0.13, 0.13, 0.16)],
        [Vector3(0.014, 0.018, -0.062),
            Vector3(0.011, 0.005, 0.011), Color(0.85, 0.20, 0.20)],
        # cruz direcional
        [Vector3(0, 0.018, -0.028), Vector3(0.03, 0.005, 0.011),
            Color(0.55, 0.58, 0.62)],
        [Vector3(0, 0.018, -0.028), Vector3(0.011, 0.005, 0.03),
            Color(0.55, 0.58, 0.62)],
        # volume na lateral
        [Vector3(-0.027, 0.002, -0.03),
            Vector3(0.003, 0.01, 0.035), Color(0.35, 0.35, 0.40)],
    ]
    for i in 6:
        var roxo := i in [1, 4]
        corpo.append([
            Vector3(-0.013 + (i % 2) * 0.026, 0.018,
                0.008 + (i / 2) * 0.024),
            Vector3(0.014, 0.005, 0.014),
            Color(0.48, 0.30, 0.72) if roxo
                else Color(0.55, 0.58, 0.62)])
    _ir_mat = StandardMaterial3D.new()
    _ir_mat.vertex_color_use_as_albedo = true
    _ir_mat.emission_enabled = true
    _ir_mat.emission = Color(1.0, 0.25, 0.20)
    _ir_mat.emission_energy_multiplier = 0.35
    _ir_mat.roughness = 0.3
    var ir := [[Vector3(0, 0.004, -0.081),
        Vector3(0.016, 0.008, 0.003), Color(0.30, 0.08, 0.08)]]
    raiz.add_child(_peca("CorpoControle", corpo,
        _material_corpo()))
    raiz.add_child(_peca("Infravermelho", ir, _ir_mat))
    _tris["controle"] = (corpo.size() + ir.size()) * 12
    return raiz
