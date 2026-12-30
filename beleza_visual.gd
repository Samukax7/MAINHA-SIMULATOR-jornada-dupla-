extends Node3D
## Fase H (Lista 2) — bonito sem pesar: H1 sombra falsa/AO,
## H2 materiais procedurais bakeados, H3 leitura de material e
## personagens, H4 camera/UI, H5 efeitos economicos com
## interruptor. Beleza aqui e luz/cor/sombra falsa/material:
## zero geometria pesada nova (a sala ja encosta no teto de
## primitivas; outline por casca invertida NAO entrou — rim
## primeiro, como manda o alerta de orcamento).
##
## Ligacao em dois tempos (main.gd so chama):
##   setup_pre(main)  ANTES da fusao G6: bakes ORM 256 e
##     roughness por nome de material, rim mae/filho, emissivo
##     com intencao, vidro por parametro, paleta HUD/pausa,
##     fade de entrada. Material bakeado entra na chave do
##     material canonico da fusao (textura+canais), entao nao
##     quebra fusao nem gates: cor continua no vertex color,
##     o bake e multiplicador em volta de 1.0.
##   setup_pos(main)  DEPOIS da fusao: AO multiplicando o
##     vertex color das malhas fundidas (runtime bake por
##     proximidade/altura/normal — escolha leve: zero textura,
##     zero draw call; Blender assaria nos GLBs, mas a fusao
##     reescreve a cor no vertice e o AO precisa vir depois
##     dela), faixas de contato rodapé/batente/bancada num
##     mesh so, blob shadow mae/filho/gato/visita, glow/
##     particulas/feixes com interruptor.
##
## Interruptor de efeitos (H5): botao no menu e na pausa,
## persiste em user://efeitos.cfg; qualidade Baixa desliga
## tudo mesmo ligado. Debug/medicao: --efeitos=off|glow|
## particulas|feixes|tudo forca um subconjunto; --beleza-off
## (main) desliga a fase inteira p/ A/B; --sem-hud esconde o
## HUD (screenshots oficiais).
##
## SSAO: testado em sonda isolada no Compatibility — nao
## produz oclusao de contato mensuravel (so escurece o fundo
## pelo caminho HDR); fora, com medicao registrada no README.
## Quem entrega oclusao e o AO em vertex color (H1).

const ARQUIVO_EFEITOS := "user://efeitos.cfg"
const PASTA_BAKES := "res://assets/materiais_h/"
## bake -> [prefixos, uv1_scale, specular, fator_roughness,
## fator_metallic]. Debug visual 2026-12-27 (luz estranha nos
## objetos): os ORM crus deixavam plastico/azulejo/pedra com
## roughness ~0,3-0,4 e specular alto — armario turquesa e
## geladeira lavados de brilho, bancada/espelho com hotspot,
## madeira envernizada. Fator >1 multiplica o canal G do ORM
## (propriedade aceita >1, conferido em sonda); specular cai
## pro nivel de superficie fosca de casa.
const BAKES := {
    "madeira": [["Madeira_", "Piso_Madeira"], Vector3(1, 1, 1),
        0.32, 1.20, 1.0],
    "metal": [["Cromo", "Inox", "Metal_Lukas", "Latao"],
        Vector3(1, 1, 1), 0.70, 1.10, 0.85],
    "plastico": [["Plastico_", "Preto_Fosco", "Turquesa_",
        "Branco_Laca"], Vector3(2, 2, 1), 0.32, 1.55, 1.0],
    "pedra": [["Bancada_Granito", "Tampo_Pedra"],
        Vector3(2, 2, 1), 0.42, 1.40, 1.0],
    "azulejo": [["Ceramica_Banheiro", "Revestimento_Cozinha"],
        Vector3(5, 2, 1), 0.42, 1.50, 1.0],
    "tecido": [["Sofa_Tecido", "Almofada_", "Cobertor_",
        "Cortina_Linho", "Caminho_Mesa", "RoupaCama", "Tapete_",
        "Manta_Xadrez", "Poltrona_Couro"], Vector3(3, 3, 1),
        0.18, 1.0, 1.0],
}
## roughness pensado por superficie sem bake (H3)
const RUGOSIDADE := {
    "Louca_Branca": 0.18, "Ceramica_Azul": 0.22,
    "Ceramica_Branca": 0.22, "Parede_": 0.94, "Teto": 0.96,
    "Rodape_": 0.45, "Interior_Claro": 0.65, "Folha_Verde": 0.8,
    "Terra": 0.95, "Livro_": 0.8, "Papel_": 0.9,
    "TV_Tela": 0.25, "Armario_CozinhaVerde": 0.42,
    "Interior_Forno": 0.6, "Grama": 0.95, "Calcada": 0.9,
}
## emissivo com intencao (H3): nome -> [cor, energia]
const EMISSIVOS := {
    # 1.6 estourava o bulbo/abat-jour de dia (debug 2026-12-27);
    # a energia ainda escala com a hora no _process (dia 35%)
    "Lampada_": [Color(1.0, 0.72, 0.38), 1.15],
    "Luz_Armario": [Color(1.0, 0.85, 0.60), 1.2],
    "LED_Verde": [Color(0.30, 1.0, 0.45), 1.8],
    "Display": [Color(0.35, 0.90, 1.0), 1.1],
}
## FOV por comodo (H4): apertado abre, amplo fecha um pouco
const FOV_COMODO := {
    "exterior": 64.0, "sala": 68.0, "cozinha": 68.0,
    "corredor": 74.0, "banheiro": 74.0,
    "quarto_principal": 66.0, "quarto_2": 66.0,
}
const BITS_TODOS := 508  # sala|cozinha|corredor|banheiro|qp|q2|ext
const MAX_PARTICULAS := 60
## K42 fatia L1 — AO seletivo (custo zero, so vertex color/
## alpha que ja existem): aprofunda SO onde a referencia
## real mostra contato. Canto (0,85) e clamp (0,68) ficam —
## banda reta foi o defeito do debug de 27/12, nao volta.
## --k42-luz=antes restaura os valores pre-K42 (A/B).
const K42_AO_EMBAIXO := 0.72       # bancada/prat. (era 0,80)
const K42_FAIXA_PISO_ALPHA := 0.26 # faixa do piso (era 0,20)

static var _efeitos_cache := -1  # -1 nao lido, 0 desligado, 1 ligado

var _main
var _modo_menu := false
var _sem_hud := false
var _k42_antes := false  # --k42-luz=antes: AO pre-K42 (A/B)
var _forcar_efeitos := ""  # "", off, glow, particulas, feixes, tudo
var _stats := {"bakes": 0, "rim": 0, "emissivos": 0,
    "ao_vertices": 0, "ao_escurecidos": 0, "ao_soma": 0.0,
    "blobs": 0, "particulas": 0}
var _blobs := {}       # nome -> MeshInstance3D
var _particulas := {}  # nome -> GPUParticles3D
var _feixes: Array = []
var _ambiente: Environment
var _vidro_janela: BaseMaterial3D
var _dim_pausa: ColorRect
var _tempo_poll := 1.0
var _efeitos_aplicados := ""
var _lampadas_emissivas := {}  # instance_id -> [material, energia]


# ---------- interruptor de efeitos (menu/pausa) ----------

static func efeitos_ligados() -> bool:
    if _efeitos_cache >= 0:
        return _efeitos_cache == 1
    _efeitos_cache = 1
    var cfg := ConfigFile.new()
    if cfg.load(ARQUIVO_EFEITOS) == OK:
        # config corrompida/valor de outro tipo cai no padrao
        # ligado (bool("false") seria true: so bool de verdade
        # desliga) — correcao do avaliador da Fase H
        var v = cfg.get_value("efeitos", "ligados", true)
        if v is bool:
            _efeitos_cache = 1 if v else 0
    return _efeitos_cache == 1


static func definir_efeitos(ligados: bool) -> void:
    _efeitos_cache = 1 if ligados else 0
    var cfg := ConfigFile.new()
    cfg.set_value("efeitos", "ligados", ligados)
    cfg.save(ARQUIVO_EFEITOS)


static func criar_botao_efeitos() -> Button:
    var b := Button.new()
    b.name = "BotaoEfeitos"
    b.text = "Efeitos: " + ("Ligados" if efeitos_ligados()
        else "Desligados")
    b.pressed.connect(func() -> void:
        definir_efeitos(not efeitos_ligados())
        b.text = "Efeitos: " + ("Ligados" if efeitos_ligados()
            else "Desligados"))
    return b


# ---------- setup_pre: materiais, rim, HUD (antes da fusao) ----

func setup_pre(main) -> void:
    _main = main
    _modo_menu = bool(main.get("_modo_menu"))
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--efeitos="):
            _forcar_efeitos = a.trim_prefix("--efeitos=")
        elif a == "--sem-hud":
            _sem_hud = true
        elif a == "--k42-luz=antes":
            _k42_antes = true
    _tratar_materiais()
    _rim_personagens()
    if not _modo_menu:
        _paleta_hud()
        _paleta_pausa()
        _fade_entrada()


func _textura_bake(nome: String, sufixo: String) -> Texture2D:
    return load(PASTA_BAKES + nome + sufixo) as Texture2D


func _tratar_materiais() -> void:
    var tratados := {}
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if not (no is MeshInstance3D):
            continue
        var mi := no as MeshInstance3D
        if mi.mesh == null:
            continue
        for s in mi.mesh.get_surface_count():
            var mat: Material = mi.get_surface_override_material(s)
            if mat == null:
                mat = mi.material_override
            if mat == null:
                mat = mi.mesh.surface_get_material(s)
            if mat == null or not (mat is BaseMaterial3D):
                continue
            var m := mat as BaseMaterial3D
            if tratados.has(m.get_instance_id()):
                continue
            tratados[m.get_instance_id()] = true
            _tratar_material(m, mi, s)


func _tratar_material(m: BaseMaterial3D, mi: MeshInstance3D,
        superficie := 0) -> void:
    var nome: String = m.resource_name
    if nome == "":
        return
    # vidro por parametro (H2): alpha dosado ja vem do GLB,
    # leitura e roughness baixo + specular; zero textura.
    if nome.begins_with("Vidro") or nome == "Cortina_Voil":
        m.roughness = 0.08
        m.metallic_specular = 0.85
        if mi.name == "Estrutura_Vidro":
            # janela ganha emissivo azulado a noite (H3), em
            # copia propria p/ nao acender o box do banheiro
            var copia := m.duplicate() as BaseMaterial3D
            copia.emission_enabled = true
            copia.emission = Color(0.35, 0.50, 0.85)
            copia.emission_energy_multiplier = 0.0
            mi.set_surface_override_material(0, copia)
            _vidro_janela = copia
        return
    for bake in BAKES:
        var dados: Array = BAKES[bake]
        for prefixo in dados[0]:
            if nome.begins_with(prefixo):
                # malha sem UV (ex.: manta do sofa antes do
                # conserto do asset) amostaria 1 texel do bake
                # pra peca inteira: cor/roughness de um pixel
                # so, artefato silencioso. Sem UV, sem bake —
                # roughness pensado e cor do material mandam.
                var arrays: Array = mi.mesh.surface_get_arrays(
                    superficie)
                if arrays[Mesh.ARRAY_TEX_UV] == null:
                    # metal sem UV (panela/talher) continua
                    # metal, so sem a textura de 1 texel
                    if bake == "metal":
                        m.metallic = 0.85
                        m.roughness = 0.42
                        m.metallic_specular = 0.60
                    else:
                        m.roughness = 0.92
                        m.metallic_specular = 0.18
                    return
                _aplicar_bake(m, bake, dados, nome)
                return
    for prefixo in EMISSIVOS:
        if nome.begins_with(prefixo):
            var e: Array = EMISSIVOS[prefixo]
            m.emission_enabled = true
            m.emission = e[0]
            m.emission_energy_multiplier = float(e[1])
            if prefixo == "Lampada_":
                # bulbo segue a hora (dia nao precisa brilhar);
                # o liga/desliga continua no main (duplicata
                # apagada), aqui so a energia do original
                _lampadas_emissivas[m.get_instance_id()] = \
                    [m, float(e[1])]
            _stats["emissivos"] = int(_stats["emissivos"]) + 1
            return
    if nome == "Espelho":
        m.metallic = 1.0
        m.roughness = 0.05
        m.metallic_specular = 1.0
        return
    for prefixo in RUGOSIDADE:
        if nome.begins_with(prefixo):
            m.roughness = float(RUGOSIDADE[prefixo])
            return


func _aplicar_bake(m: BaseMaterial3D, bake: String,
        dados: Array, nome: String) -> void:
    # ORM 256: G=roughness, B=metallic; R (AO) ja vai assado
    # no multiplicador da base — feature AO do material
    # bloquearia a fusao G6, entao nao entra (documentado).
    m.albedo_texture = _textura_bake(bake, "_base.jpg")
    var orm := _textura_bake(bake, "_orm.png")
    m.roughness_texture = orm
    m.roughness_texture_channel = \
        BaseMaterial3D.TEXTURE_CHANNEL_GREEN
    m.metallic_texture = orm
    m.metallic_texture_channel = \
        BaseMaterial3D.TEXTURE_CHANNEL_BLUE
    m.roughness = float(dados[3])  # fator x canal G do ORM
    m.metallic = float(dados[4])   # fator x canal B do ORM
    m.metallic_specular = float(dados[2])
    # cor do material continua mandando: fusao assa albedo no
    # vertex color e o bake multiplica (veio/risca/trama)
    m.vertex_color_use_as_albedo = true
    m.uv1_scale = Vector3(7, 4.5, 1) if nome.begins_with("Piso_") \
        else dados[1]
    _stats["bakes"] = int(_stats["bakes"]) + 1


## Rim leve mae/filho (H3): separa do fundo em 3a pessoa sem
## casca invertida (+19k tris nao cabem na sala). Rosto fora:
## atlas de expressao nao pode lavar.
func _rim_personagens() -> void:
    for raiz_nome in ["Jogador", "Filho"]:
        var raiz: Node = _main.get_node_or_null(raiz_nome)
        if raiz == null:
            continue
        var pilha: Array = [raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            pilha.append_array(no.get_children())
            if not (no is MeshInstance3D):
                continue
            var mi := no as MeshInstance3D
            if mi.mesh == null:
                continue
            for s in mi.mesh.get_surface_count():
                var mat: Material = mi.mesh.surface_get_material(s)
                if mat == null or not (mat is BaseMaterial3D):
                    continue
                var m := mat as BaseMaterial3D
                if m.resource_name.begins_with("Rosto"):
                    continue
                if m.rim_enabled:
                    continue
                m.rim_enabled = true
                m.rim = 0.42
                m.rim_tint = 0.62
                if m.resource_name == "Pele":
                    m.roughness = 0.55
                elif m.resource_name == "Cabelo":
                    m.roughness = 0.45
                elif m.resource_name in ["Roupa", "Corpo"]:
                    m.roughness = 0.85
                _stats["rim"] = int(_stats["rim"]) + 1


# ---------- H4: paleta HUD/pausa + fade ----------

func _estilo_rotulo(rotulo: Label, cor: Color,
        outline := 8) -> void:
    if rotulo == null:
        return
    rotulo.add_theme_color_override("font_color", cor)
    rotulo.add_theme_color_override("font_outline_color",
        Color(0.08, 0.04, 0.14, 0.92))
    rotulo.add_theme_constant_override("outline_size", outline)
    rotulo.add_theme_color_override("font_shadow_color",
        Color(0.30, 0.10, 0.45, 0.85))
    rotulo.add_theme_constant_override("shadow_offset_x", 2)
    rotulo.add_theme_constant_override("shadow_offset_y", 2)


func _paleta_hud() -> void:
    # paleta do Lukas: roxo neon/preto/rosa/ciano
    # Ajuste 1: titulo/legenda de comodo e caixa de ajuda
    # sairam da tela; so o prompt contextual recebe paleta.
    _estilo_rotulo(_main.get("_prompt"), Color(0.45, 0.92, 1.0))
    # celular/status/inventario sao da HUD nova (vidro/gel);
    # paleta antiga do celular aposentou


func _paleta_pausa() -> void:
    var pausa: PanelContainer = _main.get("_pausa")
    if pausa == null:
        return
    # dim atras da pausa (fade no _process observando visible)
    var camada := CanvasLayer.new()
    camada.layer = 5
    _main.add_child(camada)
    _dim_pausa = ColorRect.new()
    _dim_pausa.color = Color(0.05, 0.03, 0.10, 0.0)
    _dim_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
    _dim_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
    camada.add_child(_dim_pausa)
    # painel de vidro ja vem da HUD nova (main._criar_pausa);
    # aqui so o dim de fundo + botao de efeitos
    var caixa: VBoxContainer = null
    for filho in pausa.get_children():
        if filho is VBoxContainer:
            caixa = filho
    if caixa == null:
        return
    for filho in caixa.get_children():
        if filho is Label:
            (filho as Label).add_theme_color_override(
                "font_color", Color(0.16, 0.18, 0.28))
    # botoes da pausa + qualidade na paleta; interruptor de
    # efeitos entra na mesma caixa (H5)
    var botoes: Array = []
    var pilha: Array = [caixa]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if no is Button:
            botoes.append(no)
    var efeitos := criar_botao_efeitos()
    efeitos.custom_minimum_size = Vector2(260, 48)
    efeitos.add_theme_font_size_override("font_size", 22)
    var centro := CenterContainer.new()
    centro.add_child(efeitos)
    caixa.add_child(centro)
    botoes.append(efeitos)
    for b in botoes:
        var botao := b as Button
        botao.add_theme_color_override("font_color",
            Color(0.16, 0.18, 0.28))
        botao.add_theme_color_override("font_hover_color",
            Color(0.08, 0.10, 0.20))
        botao.add_theme_color_override("font_focus_color",
            Color(0.08, 0.10, 0.20))
        botao.add_theme_color_override("font_pressed_color",
            Color(0.08, 0.10, 0.20))
        for estado in ["normal", "hover", "pressed", "focus"]:
            var eb := StyleBoxFlat.new()
            eb.bg_color = Color(1, 1, 1, 0.55) \
                if estado == "normal" \
                else Color(0.75, 0.88, 1.0, 0.8)
            eb.border_color = Color(0.55, 0.62, 0.75, 0.9)
            eb.set_border_width_all(2)
            eb.set_corner_radius_all(20)
            botao.add_theme_stylebox_override(estado, eb)
        botao.pressed.connect(func() -> void:
            Audio.efeito("select"))
    # offsets diretos: position depois do layout desconta a
    # ancora e joga o painel pro canto (sonda Fase H)
    pausa.offset_left = -210
    pausa.offset_top = -330
    pausa.offset_right = 210
    pausa.offset_bottom = 330


func _fade_entrada() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 10
    _main.add_child(camada)
    var veu := ColorRect.new()
    veu.color = Color(0.05, 0.03, 0.09, 1.0)
    veu.set_anchors_preset(Control.PRESET_FULL_RECT)
    veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
    camada.add_child(veu)
    var tween := create_tween()
    tween.tween_property(veu, "color:a", 0.0, 0.55)
    tween.tween_callback(camada.queue_free)


# ---------- setup_pos: AO, contato, blobs, efeitos ----------

func setup_pos(main) -> void:
    _main = main
    _aplicar_ao()
    _faixas_contato()
    _criar_blobs()
    _criar_efeitos()
    _aplicar_efeitos(true)


## H1 AO em vertex color sobre as malhas fundidas (G6):
## estatico ganha proximidade de parede/canto, peca ganha
## contato de base + embaixo (local, acompanha mover a peca).
func _aplicar_ao() -> void:
    var caixas: Array = _main.CAIXAS
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if not (no is MeshInstance3D):
            continue
        var mi := no as MeshInstance3D
        if not mi.name.begins_with("Fundido_") or mi.mesh == null:
            continue
        var estatico: bool = mi.get_parent() != null and \
            mi.get_parent().name == "LevezaEstrutural"
        var nova := ArrayMesh.new()
        var mudou := false
        for s in mi.mesh.get_surface_count():
            var arrays: Array = mi.mesh.surface_get_arrays(s)
            var cores = arrays[Mesh.ARRAY_COLOR]
            var mat: Material = mi.mesh.surface_get_material(s)
            if cores != null and mat is BaseMaterial3D and \
                    (mat as BaseMaterial3D) \
                    .vertex_color_use_as_albedo:
                var verts: PackedVector3Array = \
                    arrays[Mesh.ARRAY_VERTEX]
                var normais = arrays[Mesh.ARRAY_NORMAL]
                var novas_cores := PackedColorArray()
                novas_cores.resize(cores.size())
                for i in verts.size():
                    var p: Vector3 = verts[i]
                    var n: Vector3 = normais[i] \
                        if normais != null else Vector3.UP
                    if estatico:
                        p = mi.global_transform * p
                        n = (mi.global_transform.basis * n) \
                            .normalized()
                    var f := _fator_ao(p, n, estatico, caixas)
                    _stats["ao_vertices"] = \
                        int(_stats["ao_vertices"]) + 1
                    _stats["ao_soma"] = \
                        float(_stats["ao_soma"]) + f
                    if f < 0.97:
                        _stats["ao_escurecidos"] = \
                            int(_stats["ao_escurecidos"]) + 1
                    novas_cores[i] = cores[i] * Color(
                        f, f * 0.99, minf(1.0, f * 1.02), 1.0)
                arrays[Mesh.ARRAY_COLOR] = novas_cores
                mudou = true
            nova.add_surface_from_arrays(
                Mesh.PRIMITIVE_TRIANGLES, arrays)
            nova.surface_set_material(s, mat)
        if mudou:
            mi.mesh = nova


func _fator_ao(p: Vector3, n: Vector3, estatico: bool,
        caixas: Array) -> float:
    var f := 1.0
    if estatico and (p.x < -0.05 or p.x > 10.05 or p.z > 0.05
            or p.z < -6.05):
        return 1.0  # exterior: gradiente de predio nao e AO
    # gradiente de parede + contato de base de movel.
    # Debug 2026-12-27: 0,74/0,62 liam como artefato (banda
    # escura reta na base do sofa/moveis, embaixo preto) —
    # AO aqui e ancoragem, nao sujeira: valores mais rasos,
    # piso do clamp mais alto.
    if n.y < 0.55:
        f *= lerpf(0.87, 1.0, smoothstep(0.0, 0.55, p.y))
    # embaixo de bancada/prateleira/mesa (teto fica de fora);
    # K42 aprofunda so aqui (0,80 -> 0,72), contato real
    if n.y < -0.35 and p.y < 2.2:
        f *= 0.80 if _k42_antes else K42_AO_EMBAIXO
    if estatico:
        # teto levemente mais fechado que a parede
        if n.y < -0.35 and p.y >= 2.2:
            f *= 0.95
        if absf(n.y) < 0.55:
            # canto: perto de outra parede/bancada escurece
            var d := _distancia_caixas(p, caixas, true)
            f *= lerpf(0.85, 1.0, smoothstep(0.0, 0.5, d))
            # sombra de contato sob a bancada na parede
            if p.y > 0.55 and p.y < 1.0:
                var db := _distancia_caixas(p, caixas, false)
                f *= lerpf(0.88, 1.0, smoothstep(0.0, 0.35, db))
    return clampf(f, 0.68, 1.0)


## Distancia na planta ate as caixas de parede/bancada.
## so_altas: so paredes (h>2) e ignora a caixa que contem o
## ponto (o vertice mora na face dela).
func _distancia_caixas(p: Vector3, caixas: Array,
        so_altas: bool) -> float:
    var planta := Vector2(p.x, -p.z)
    var melhor := 99.0
    for caixa in caixas:
        var altura := float(caixa[4])
        if so_altas and altura < 2.0:
            continue
        if not so_altas and (altura < 0.8 or altura > 1.1):
            continue
        var dx := maxf(maxf(float(caixa[0]) - planta.x,
            planta.x - float(caixa[2])), 0.0)
        var dy := maxf(maxf(float(caixa[1]) - planta.y,
            planta.y - float(caixa[3])), 0.0)
        var d := Vector2(dx, dy).length()
        if so_altas and d < 0.012:
            continue  # a propria parede do vertice
        melhor = minf(melhor, d)
    return melhor


## Faixas de sombra de contato (H1): rodape/batente/bancada.
## Um mesh so (1 draw call, ~180 tris): faixa no piso saindo
## da parede e faixa na parede subindo do piso, alpha em
## gradiente no vertex color, seguindo as caixas de parede
## (vao de porta nao ganha faixa flutuando).
func _faixas_contato() -> void:
    var verts := PackedVector3Array()
    var cores := PackedColorArray()
    var indices := PackedInt32Array()
    var cor := Color(0.07, 0.04, 0.11)
    for caixa in _main.CAIXAS:
        var altura := float(caixa[4])
        if altura < 0.8:
            continue
        var x1 := float(caixa[0])
        var y1 := float(caixa[1])
        var x2 := float(caixa[2])
        var y2 := float(caixa[3])
        var horizontal: bool = (x2 - x1) >= (y2 - y1)
        for lado in [-1.0, 1.0]:
            # face da caixa: [inicio, fim] na planta + normal
            var a: Vector2
            var b: Vector2
            var normal: Vector2
            if horizontal:
                var y_face := y1 if lado < 0 else y2
                a = Vector2(x1, y_face)
                b = Vector2(x2, y_face)
                normal = Vector2(0, lado)
            else:
                var x_face := x1 if lado < 0 else x2
                a = Vector2(x_face, y1)
                b = Vector2(x_face, y2)
                normal = Vector2(lado, 0)
            # faixa do piso: da parede (alpha forte) p/ fora
            _quad_faixa(verts, cores, indices,
                _planta(a + normal * 0.015, 0.012),
                _planta(b + normal * 0.015, 0.012),
                _planta(b + normal * 0.40, 0.012),
                _planta(a + normal * 0.40, 0.012),
                cor, 0.20 if _k42_antes
                    else K42_FAIXA_PISO_ALPHA, 0.0)
            # faixa da parede: do piso p/ cima (so parede alta;
            # bancada ganha a do piso + AO embaixo do tampo)
            if altura > 2.0:
                _quad_faixa(verts, cores, indices,
                    _planta(a + normal * 0.012, 0.0),
                    _planta(b + normal * 0.012, 0.0),
                    _planta(b + normal * 0.012, 0.34),
                    _planta(a + normal * 0.012, 0.34),
                    cor, 0.16, 0.0)
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_COLOR] = cores
    arrays[Mesh.ARRAY_INDEX] = indices
    var malha := ArrayMesh.new()
    malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.vertex_color_use_as_albedo = true
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.render_priority = 1
    malha.surface_set_material(0, mat)
    var mi := MeshInstance3D.new()
    mi.name = "FaixasContato"
    mi.mesh = malha
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = BITS_TODOS
    add_child(mi)


func _planta(p: Vector2, altura: float) -> Vector3:
    return Vector3(p.x, altura, -p.y)


func _quad_faixa(verts: PackedVector3Array,
        cores: PackedColorArray, indices: PackedInt32Array,
        a: Vector3, b: Vector3, c: Vector3, d: Vector3,
        cor: Color, alpha_ab: float, alpha_cd: float) -> void:
    var base := verts.size()
    verts.append_array([a, b, c, d])
    var ca := cor
    ca.a = alpha_ab
    var cc := cor
    cc.a = alpha_cd
    cores.append_array([ca, ca, cc, cc])
    indices.append_array([base, base + 1, base + 2,
        base, base + 2, base + 3])


## Blob shadow (H1): ancora mae/filho/gato/visita no chao
## mesmo com a sombra do sol fraca/desligada (qualidade
## Baixa). 4 quads, shader radial, 1 draw call cada.
## Depois3 (2026-12-27): o veredito leu "sem sombra de
## contato" sob as botas no alcancar -- o blob existia, mas
## o falloff era smoothstep(1.0, 0.12, d), bordas invertidas:
## comportamento indefinido em GLSL e no driver do xvfb/Mesa
## o alpha zerava (blob invisivel na captura e em qualquer
## maquina com o mesmo driver). A forma portavel abaixo e a
## mesma curva pretendida. No alcancar_alto o blob ainda
## concentra sob os pes (ver _atualizar_blobs): bota sem pe
## modelado + lift de +2 cm so prova contato com a mancha
## escura colada embaixo dela.
func _criar_blobs() -> void:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float forca : hint_range(0.0, 1.0) = 0.42;
void fragment() {
    float d = distance(UV, vec2(0.5)) * 2.0;
    ALBEDO = vec3(0.05, 0.03, 0.09);
    ALPHA = (1.0 - smoothstep(0.12, 1.0, d)) * forca;
}
"""
    var tamanhos := {"mae": 0.78, "filho": 0.58,
        "gato": 0.44, "visita": 0.78}
    for nome in tamanhos:
        var mat := ShaderMaterial.new()
        mat.shader = shader
        mat.render_priority = 2
        var quad := QuadMesh.new()
        quad.size = Vector2.ONE * float(tamanhos[nome])
        quad.orientation = QuadMesh.FACE_Y
        var mi := MeshInstance3D.new()
        mi.name = "Blob_" + nome
        mi.mesh = quad
        mi.material_override = mat
        mi.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mi.layers = 1  # sempre: personagem nunca some (G5)
        mi.visible = nome != "visita"
        add_child(mi)
        _blobs[nome] = mi
    _stats["blobs"] = _blobs.size()
    _atualizar_blobs()


func _alvo_blob(nome: String) -> Node3D:
    match nome:
        "mae":
            return _main.get("_jogador")
        "filho":
            return _main.get("_filho")
        "gato":
            return _main.get("_gato")
        "visita":
            var visita = _main.get("_visita")
            if visita and visita.has_method("npc_no"):
                return visita.npc_no()
    return null


func _atualizar_blobs() -> void:
    for nome in _blobs:
        var mi := _blobs[nome] as MeshInstance3D
        var alvo := _alvo_blob(nome)
        if alvo == null or not alvo.is_visible_in_tree():
            # sem personagem em cena nao ha blob orfao no chao
            # (visita entre eventos, filho escondido)
            mi.visible = false
            continue
        mi.visible = true
        var p: Vector3 = alvo.global_position
        # Gato sobre movel: blob no movel; resto no piso.
        # Offset de 5 cm acima do apoio, nao 2,5: medido em
        # captura (mae_alcancando_alto, 2026-12-27) o blob em
        # y<=0,038 some inteiro na sala e em y=0,045 aparece
        # -- alguma superficie/profundidade do piso fundido
        # engole o quad baixo, e era metade do "sem sombra"
        # do depois3 (a outra metade era o smoothstep
        # invertido). 5 cm de mancha macia nao le flutuando;
        # o depth test continua cortando na mesa/moveis.
        var y := 0.05
        if nome == "gato" and p.y > 0.3:
            y = p.y + 0.05
        var centro := Vector3(p.x, y, p.z)
        # Alcancar_alto (mae/filho, mesmo mecanismo): o corpo
        # sobe na ponta do pe e a bota nao tem dedo p/ ler o
        # apoio, entao o blob acompanha a pose -- centro
        # desliza da origem do corpo p/ o meio dos pes, a
        # mancha encolhe (contato de ponta de pe e menor) e
        # escurece, tudo pelo corpo_fator da pose (0..1, ja
        # suavizado no envelope). Fora do alcancar volta ao
        # blob comum; gato/visita nao tem pose, alcance 0.
        var alcance := 0.0
        if nome in ["mae", "filho"]:
            var pose = alvo.get("_pose_bracos")
            if pose != null:
                var cf = pose.get("_corpo_fator")
                if cf != null:
                    alcance = clampf(float(cf), 0.0, 1.0)
                if alcance > 0.001 and pose.has_method(
                        "osso_posicao_modelo"):
                    var modelo: Node3D = alvo.get("modelo")
                    if modelo != null:
                        var meio: Vector3 = (
                            modelo.global_transform
                            * pose.osso_posicao_modelo(
                                "RightFoot")
                            + modelo.global_transform
                            * pose.osso_posicao_modelo(
                                "LeftFoot")) * 0.5
                        centro.x = lerpf(centro.x, meio.x,
                            alcance)
                        centro.z = lerpf(centro.z, meio.z,
                            alcance)
        mi.global_position = centro
        var escala := lerpf(1.0, 0.82, alcance)
        mi.scale = Vector3(escala, 1.0, escala)
        var mat := mi.material_override as ShaderMaterial
        var altura := clampf(p.y, 0.0, 1.2)
        mat.set_shader_parameter("forca",
            (0.42 + 0.16 * alcance)
            * clampf(1.0 - altura * 0.30, 0.45, 1.0))


# ---------- H5: glow, particulas, feixes ----------

func _criar_efeitos() -> void:
    var we := _main.get_node_or_null("WorldEnvironment") \
        as WorldEnvironment
    if we:
        _ambiente = we.environment
    _particulas["poeira"] = _emissor("PoeiraJanela", 14, 6.0,
        Vector3(3.05, 1.45, -0.75), 4,
        ParticleProcessMaterial.EMISSION_SHAPE_BOX,
        Vector3(0.85, 0.65, 0.45), Vector3(0.15, -1, 0.35),
        0.05, Vector3.ZERO, 0.022, Color(1, 0.92, 0.78, 0.32))
    _particulas["vapor"] = _emissor("VaporComida", 10, 1.7,
        Vector3(2.1, 1.05, -5.55), 8,
        ParticleProcessMaterial.EMISSION_SHAPE_SPHERE, Vector3(0.09, 0, 0),
        Vector3(0, 1, 0), 0.26, Vector3(0, 0.05, 0), 0.10,
        Color(1, 1, 1, 0.26))
    _particulas["respingo"] = _emissor("RespingoChuveiro", 20,
        0.55, Vector3(6.05, 1.92, -2.92), 32,
        ParticleProcessMaterial.EMISSION_SHAPE_BOX,
        Vector3(0.27, 0.02, 0.27), Vector3(0, -1, 0), 1.5,
        Vector3(0, -3.2, 0), 0.016, Color(0.75, 0.92, 1, 0.5))
    var total := 0
    for nome in _particulas:
        total += (_particulas[nome] as GPUParticles3D).amount
    _stats["particulas"] = total
    # feixe de luz falso das janelas (1-2, fracos): sala sul
    # e cozinha norte, alpha dirigido pela hora no _process
    _feixes.append(_feixe("FeixeSala",
        Vector3(3.15, 1.10, -0.80), Vector3(54, 0, 0),
        Vector2(1.55, 2.6), 4))
    _feixes.append(_feixe("FeixeCozinha",
        Vector3(1.65, 1.10, -5.20), Vector3(-54, 0, 0),
        Vector2(1.45, 2.6), 8))


func _emissor(nome: String, quantidade: int, vida: float,
        posicao: Vector3, camadas: int, forma: int,
        extents: Vector3, direcao: Vector3, velocidade: float,
        gravidade: Vector3, escala: float,
        cor: Color) -> GPUParticles3D:
    # GPU com quad em metros: CPUParticles + billboard ignorava
    # a escala e virava quadrado gigante (sonda Fase H). Fase I:
    # interior 44 (14+10+20) + exterior 12 folhas = 56, dentro
    # do teto de 60 compartilhado.
    var p := GPUParticles3D.new()
    p.name = nome
    p.amount = quantidade
    p.lifetime = vida
    p.visibility_aabb = AABB(Vector3(-2.5, -2.5, -2.5),
        Vector3(5, 5, 5))
    var pm := ParticleProcessMaterial.new()
    pm.emission_shape = forma
    pm.emission_box_extents = extents
    pm.emission_sphere_radius = extents.x
    pm.direction = direcao
    pm.spread = 14.0
    pm.initial_velocity_min = velocidade * 0.6
    pm.initial_velocity_max = velocidade
    pm.gravity = gravidade
    pm.scale_min = 0.7
    pm.scale_max = 1.4
    pm.color = cor
    p.process_material = pm
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE * escala
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    mat.vertex_color_use_as_albedo = true
    # alfa radial macio: sem textura o quad lia como quadrado
    # duro no vapor/respingo (correcao do avaliador da Fase H);
    # gradiente gerado em codigo, zero arquivo/VRAM nova
    mat.albedo_texture = _textura_particula()
    mat.render_priority = 3
    quad.material = mat
    p.draw_pass_1 = quad
    p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.layers = camadas
    p.position = posicao
    p.emitting = false
    add_child(p)
    return p


static var _tex_particula: Texture2D

static func _textura_particula() -> Texture2D:
    if _tex_particula:
        return _tex_particula
    var gradiente := Gradient.new()
    gradiente.set_color(0, Color(1, 1, 1, 1))
    gradiente.set_color(1, Color(1, 1, 1, 0))
    var tex := GradientTexture2D.new()
    tex.gradient = gradiente
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    tex.width = 64
    tex.height = 64
    _tex_particula = tex
    return tex


func _feixe(nome: String, posicao: Vector3, rotacao: Vector3,
        tamanho: Vector2, camadas: int) -> MeshInstance3D:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float forca : hint_range(0.0, 0.3) = 0.07;
uniform vec3 cor : source_color = vec3(1.0, 0.88, 0.66);
void fragment() {
    float borda = sin(UV.x * 3.14159) * sin(UV.y * 3.14159);
    ALBEDO = cor;
    ALPHA = borda * borda * forca;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.render_priority = 1
    var quad := QuadMesh.new()
    quad.size = tamanho
    var mi := MeshInstance3D.new()
    mi.name = nome
    mi.mesh = quad
    mi.material_override = mat
    mi.position = posicao
    mi.rotation_degrees = rotacao
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.layers = camadas
    add_child(mi)
    return mi


## Quais efeitos valem agora: forca de debug > interruptor >
## qualidade (auditoria: glow so na Alta; Baixa desliga tudo).
## Retorna "glow,particulas,feixes".
func _efeitos_ativos() -> String:
    if _forcar_efeitos == "off":
        return ""
    if _forcar_efeitos in ["glow", "particulas", "feixes"]:
        return _forcar_efeitos
    if _forcar_efeitos == "tudo":
        return "glow,particulas,feixes"
    if not efeitos_ligados():
        return ""
    if _main.has_method("_nivel_qualidade_escolhido"):
        var nivel := int(_main._nivel_qualidade_escolhido())
        if nivel >= 2:
            return ""
        if nivel >= 1:
            return "particulas,feixes"  # glow so na Alta
    return "glow,particulas,feixes"


func _aplicar_efeitos(forcar := false) -> void:
    var ativos := _efeitos_ativos()
    if ativos == _efeitos_aplicados and not forcar:
        return
    _efeitos_aplicados = ativos
    if _ambiente:
        var glow: bool = "glow" in ativos
        _ambiente.glow_enabled = glow
        if glow:
            # threshold alto: so emissivo forte floresce
            _ambiente.glow_hdr_threshold = 0.85
            _ambiente.glow_intensity = 0.35
            _ambiente.glow_strength = 0.9
            _ambiente.glow_bloom = 0.03
            _ambiente.glow_blend_mode = \
                Environment.GLOW_BLEND_MODE_SCREEN
        # fog NAO segue o interruptor: e da F5 (direcao_luz),
        # custa ~zero e desligar efeitos nao pode apagar o
        # exterior nem quebrar o check F5 com config salva
        # desligada (correcao do avaliador da Fase H)
    for feixe in _feixes:
        (feixe as MeshInstance3D).visible = "feixes" in ativos
    if "particulas" not in ativos:
        for nome in _particulas:
            (_particulas[nome] as GPUParticles3D).emitting = false


func _hora() -> float:
    var direcao = _main.get("_direcao_luz")
    if direcao and direcao.has_method("hora_atual"):
        return float(direcao.hora_atual())
    return 10.0


func _process(delta: float) -> void:
    _atualizar_blobs()
    # FOV por comodo com easing (H4)
    var camera: Camera3D = _main.get("_camera")
    if camera and not _modo_menu:
        var comodo: String = _main._comodo_atual()
        var alvo: float = float(FOV_COMODO.get(comodo, 68.0))
        camera.fov = lerpf(camera.fov, alvo,
            1.0 - exp(-2.6 * delta))
    # fade da pausa (dim acompanha o painel)
    if _dim_pausa:
        var pausa: PanelContainer = _main.get("_pausa")
        var alvo_a := 0.55 if pausa and pausa.visible else 0.0
        var c := _dim_pausa.color
        c.a = lerpf(c.a, alvo_a, 1.0 - exp(-9.0 * delta))
        _dim_pausa.color = c
    if _sem_hud:
        for nome in ["_ajuda", "_legenda", "_titulo", "_prompt"]:
            var rotulo: Label = _main.get(nome)
            if rotulo:
                rotulo.visible = false
        var fase_a = _main.get("_fase_a")
        if fase_a and fase_a.has_method("definir_celular_visivel"):
            fase_a.definir_celular_visivel(false)
    _tempo_poll += delta
    if _tempo_poll < 0.25:
        return
    _tempo_poll = 0.0
    _aplicar_efeitos()
    var ativos := _efeitos_aplicados
    var hora := _hora()
    var dia: float = clampf(sin(clampf((hora - 6.0) / 13.0,
        0.0, 1.0) * PI), 0.0, 1.0)
    # feixe segue o sol; vidro da janela acende azul a noite
    for feixe in _feixes:
        var mat := (feixe as MeshInstance3D).material_override \
            as ShaderMaterial
        mat.set_shader_parameter("forca", 0.060 * dia)
    if _vidro_janela:
        _vidro_janela.emission_energy_multiplier = \
            0.30 * (1.0 - dia)
    # bulbo de lampada: cheio a noite, discreto de dia (antes
    # brilhava igual ao meio-dia e a meia-noite)
    for id in _lampadas_emissivas:
        var item: Array = _lampadas_emissivas[id]
        (item[0] as BaseMaterial3D).emission_energy_multiplier = \
            float(item[1]) * lerpf(1.0, 0.35, dia)
    if "particulas" in ativos:
        var poeira := _particulas["poeira"] as GPUParticles3D
        poeira.emitting = dia > 0.12
        var vapor := _particulas["vapor"] as GPUParticles3D
        var rotina = _main.get("_rotina")
        var cozinhando: bool = rotina != null and \
            rotina.has_method("esta_cozinhando") and \
            bool(rotina.esta_cozinhando())
        vapor.emitting = cozinhando
        if cozinhando:
            var panela: Dictionary = rotina.item("panela_guardada")
            var no_panela: Node3D = panela.get("no")
            if no_panela:
                vapor.global_position = \
                    no_panela.global_position + Vector3(0, 0.22, 0)
        var respingo := _particulas["respingo"] as GPUParticles3D
        var casa = _main.get("_casa")
        respingo.emitting = casa != null and \
            casa.has_method("esta_ligado") and \
            bool(casa.esta_ligado("banheiro_chuveiro"))


## Suite: bakes/rim/emissivo aplicados, AO escureceu sem
## apagar, blobs e teto de particulas, interruptor funciona.
func testar() -> Dictionary:
    var ativos_antes := _efeitos_aplicados
    var forcado_antes := _forcar_efeitos
    _forcar_efeitos = "off"
    _aplicar_efeitos(true)
    var desligou: bool = _ambiente != null and \
        not _ambiente.glow_enabled and \
        not (_feixes[0] as MeshInstance3D).visible
    _forcar_efeitos = "tudo"
    _aplicar_efeitos(true)
    var ligou: bool = _ambiente != null and \
        _ambiente.glow_enabled and \
        _ambiente.glow_hdr_threshold >= 0.8 and \
        (_feixes[0] as MeshInstance3D).visible
    _forcar_efeitos = forcado_antes
    _aplicar_efeitos(true)
    var ao_media := 1.0
    if int(_stats["ao_vertices"]) > 0:
        ao_media = float(_stats["ao_soma"]) / \
            float(_stats["ao_vertices"])
    # blob nao pode voltar ao smoothstep de bordas
    # invertidas (indefinido em GLSL, zerava no Mesa/xvfb e
    # a bota lia levitando sem sombra -- depois3)
    var blob_shader_ok := false
    if _blobs.has("mae"):
        var mat_blob := (_blobs["mae"] as MeshInstance3D) \
            .material_override as ShaderMaterial
        blob_shader_ok = mat_blob != null \
            and mat_blob.shader != null \
            and "1.0 - smoothstep(0.12, 1.0, d)" \
                in mat_blob.shader.code
    return {
        "bakes": int(_stats["bakes"]),
        "rim": int(_stats["rim"]),
        "emissivos": int(_stats["emissivos"]),
        "ao_vertices": int(_stats["ao_vertices"]),
        "ao_escurecidos": int(_stats["ao_escurecidos"]),
        "ao_media": ao_media,
        "blobs": int(_stats["blobs"]),
        "blob_shader_ok": blob_shader_ok,
        "particulas": int(_stats["particulas"]),
        "interruptor": desligou and ligou,
        "ativos": ativos_antes,
    }
