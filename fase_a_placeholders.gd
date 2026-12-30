extends Node3D
## Fase A da lista aprovada pelo Lukas (2026-12-26): assets e
## placeholders leves, sem logica nova de jogo.
##
## A1 geladeira/freezer cheios de comida placeholder com ids
## estaveis; A2 panela/louca guardadas nos armarios (origem da
## rotina de cozinhar da Fase C); A3 pote/racao/tigela do gato;
## A4 estados visuais da comida (crua -> na panela -> pronta ->
## passada do ponto) SO na foto de validacao (Ajuste 3: a amostra
## saiu do jogo normal, era a panela solta duplicada da bancada;
## a unica panela e a panela_guardada, com conteudo/vapor da
## rotina); A5 cartoes de demanda do
## trabalho (cores/grupos) na tela do PC; A6 balao de fala
## reutilizavel (mae/filho/visitas); A7 moldura/icone do celular
## no HUD (tecla C mostra/esconde, sem numeros vivos ainda).
##
## Tudo procedural com caixas/cilindros/esferas de poucos
## triangulos e sem sombra propria (dentro de geladeira/armario
## sombra nao le nada e pesa no notebook fraco). Placeholder
## honesto: bloco colorido com rotulo, nao asset final. Os ids e
## origens ficam registrados em _itens e espelhados em
## assets/fase_a_placeholders.json para a Fase C pegar sem
## renomear nada.

signal fala_mostrada(texto: String)
signal celular_alternado(visivel: bool)

const ESTADOS_COMIDA := ["crua", "na_panela", "pronta", "passada"]
const DIR_COZINHA := "res://assets/cozinha_interativa/"
# K27 (Lista 3): planta termometro, modulo proprio adotando
# o vasinho da mesa de centro (casa_interativa ja criou)
const PlantaTermometro := preload("res://planta_termometro.gd")
# K13+K26+K23 (Lista 3, Onda 2): TV com programacao, dancar
# junto e desenho na geladeira, modulo proprio (le a logica
# pelos dicionarios publicos; logica_dia nao foi tocada)
const TvDancaDesenho := preload("res://tv_danca_desenho.gd")
# K4+K25+K10 (Lista 3, Onda 3): brinquedos, guardar com
# elogio e roupa do filho so se sujar, modulo proprio
const BrinquedosRoupa := preload("res://brinquedos_roupa.gd")

var _main
var _jogador: CharacterBody3D
var _camera: Camera3D
var _modo_menu := false
var _itens := {}       # id -> {no, rotulo, origem, categoria}
var _raizes: Array = []  # raizes p/ medir triangulos sem duplicar
var _mats := {}
var _tempo := 0.0

# A3: tigela do gato cheia/vazia
var _tigela_racao: MeshInstance3D
var _tigela_cheia := true
var _agua_disco: MeshInstance3D  # K11: nivel da agua do gato
var _planta  # K27: planta_termometro.gd
var _tv_danca  # K13+K26+K23: tv_danca_desenho.gd
var _brinquedos  # K4+K25+K10: brinquedos_roupa.gd
# A5: cartoes na tela do PC (visiveis com o PC ligado)
var _cartoes: Node3D
# A6: balao de fala unico, segue quem fala
var _balao: Node3D
var _balao_fundo: MeshInstance3D
var _balao_texto: Label3D
var _balao_alvo: Node3D
var _balao_altura := 1.85
var _balao_ate := 0.0
# A7: celular no HUD
var _celular: PanelContainer
var _celular_relogio: Label
var _celular_necessidades := 0
# Fase D: celular vivo (logica_dia.gd alimenta; A7 era moldura)
var _celular_subtitulo: Label
var _celular_barras := {}   # nome -> {preenchimento, valor}
var _celular_objetivos: Label
var _celular_saldo: Label
var _celular_rodape: VBoxContainer  # Fase E: save pelo celular


func B(x: float, y: float, altura: float = 0.0) -> Vector3:
    return Vector3(x, altura, -y)


func setup(main, jogador: CharacterBody3D, camera: Camera3D,
        modo_menu := false) -> void:
    _main = main
    _jogador = jogador
    _camera = camera
    _modo_menu = modo_menu
    _criar_geladeira_cheia()      # A1
    _criar_conteudo_armarios()    # A2
    _criar_comida_gato()          # A3
    # A4 sem item no jogo normal (Ajuste 3): estados da comida
    # so em preparar_foto_estados(), ferramenta de validacao
    _criar_cartoes_trabalho()     # A5
    _criar_balao_fala()           # A6
    _planta = PlantaTermometro.new()  # K27
    _planta.name = "PlantaTermometro"
    add_child(_planta)
    _planta.setup(main)
    _tv_danca = TvDancaDesenho.new()  # K13+K26+K23
    _tv_danca.name = "TvDancaDesenho"
    add_child(_tv_danca)
    _tv_danca.setup(main)
    _brinquedos = BrinquedosRoupa.new()  # K4+K25+K10
    _brinquedos.name = "BrinquedosRoupa"
    add_child(_brinquedos)
    _brinquedos.setup(main)
    # HUD nova: celular mora no hud_nova.gd (so tarefas);
    # esta API delega p/ la (menu nao mostra HUD)


## K27: acesso da logica (decair/regar) e dos testes.
func planta_termometro():
    return _planta


## K13+K26+K23: acesso dos testes/screenshots.
func tv_danca_desenho():
    return _tv_danca


## K4+K25+K10: acesso da logica (B/elogio/divida), dos
## pedidos (troca de roupa) e dos testes/screenshots.
func brinquedos_roupa():
    return _brinquedos


func _process(delta: float) -> void:
    _tempo += delta
    # cartoes so aparecem com o PC ligado (tabuleiro da D6)
    if _cartoes:
        var ligado: bool = _main._casa != null \
            and _main._casa.esta_ligado("escritorio_pc")
        if _cartoes.visible != ligado:
            _cartoes.visible = ligado
    # balao segue quem fala, virado p/ a camera, e some sozinho
    if _balao and _balao.visible:
        if _balao_alvo == null or not is_instance_valid(_balao_alvo):
            esconder_fala()
        else:
            _balao.global_position = _balao_alvo.global_position \
                + Vector3(0.0, _balao_altura, 0.0)
            var cam := _camera.global_position
            var d := cam - _balao.global_position
            _balao.rotation.y = atan2(d.x, d.z)
            if _balao_ate > 0.0 \
                    and Time.get_ticks_msec() / 1000.0 > _balao_ate:
                esconder_fala()


# ---------- registro / materiais / primitivas leves ----------

func _registrar(id: String, no: Node3D, rotulo: String,
        origem: String, categoria: String) -> Node3D:
    no.name = "FaseA_" + id
    no.set_meta("fase_a_id", id)
    no.set_meta("fase_a_origem", origem)
    _itens[id] = {"no": no, "rotulo": rotulo, "origem": origem,
        "categoria": categoria}
    _raizes.append(no)
    return no


func ids() -> Array:
    return _itens.keys()


func tem_item(id: String) -> bool:
    return _itens.has(id)


func item(id: String) -> Dictionary:
    return _itens.get(id, {})


func ids_categoria(categoria: String) -> Array:
    var lista: Array = []
    for id in _itens:
        if _itens[id]["categoria"] == categoria:
            lista.append(id)
    return lista


func _mat(nome: String, cor: Color, rugosidade := 0.75) -> Material:
    if _mats.has(nome):
        return _mats[nome]
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = rugosidade
    if cor.a < 1.0:
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _mats[nome] = m
    return m


func _sem_sombra(mi: MeshInstance3D) -> MeshInstance3D:
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return mi


func _caixa(pai: Node, pos: Vector3, tamanho: Vector3,
        mat: Material, nome := "Caixa") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var caixa := BoxMesh.new()
    caixa.size = tamanho
    mi.mesh = caixa
    mi.position = pos
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return _sem_sombra(mi)


func _cilindro(pai: Node, pos: Vector3, raio: float, altura: float,
        mat: Material, nome := "Cilindro",
        raio_topo := -1.0) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cil := CylinderMesh.new()
    cil.top_radius = raio if raio_topo < 0.0 else raio_topo
    cil.bottom_radius = raio
    cil.height = altura
    cil.radial_segments = 8
    mi.mesh = cil
    mi.position = pos
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return _sem_sombra(mi)


func _esfera(pai: Node, pos: Vector3, raio: float, mat: Material,
        nome := "Esfera", escala := Vector3.ONE) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var esfera := SphereMesh.new()
    esfera.radius = raio
    esfera.height = raio * 2.0
    esfera.radial_segments = 8
    esfera.rings = 5
    mi.mesh = esfera
    mi.position = pos
    mi.scale = escala
    mi.material_override = mat
    mi.name = nome
    pai.add_child(mi)
    return _sem_sombra(mi)


## Ajuste 1 (pedido do Lukas): objeto NAO ganha rotulo
## flutuante -- leitura e forma/cor + prompt ao mirar.
## _rotulo so resta onde o texto e diegetico: tela do PC
## de trabalho (GRUPO/DEMANDAS) e foto de validacao dos
## estados da comida (fora do jogo normal).
func _rotulo(pai: Node, texto: String, pos: Vector3,
        tamanho := 0.045, cor := Color(0.16, 0.14, 0.12)) -> Label3D:
    var rotulo := Label3D.new()
    rotulo.text = texto
    rotulo.position = pos
    rotulo.pixel_size = tamanho / 64.0
    rotulo.font_size = 64
    rotulo.modulate = cor
    rotulo.outline_size = 8
    rotulo.outline_modulate = Color(1, 1, 1, 0.85)
    rotulo.name = "Rotulo"
    pai.add_child(rotulo)
    return rotulo


func _achar(raiz: Node, nome: String) -> Node3D:
    if raiz == null:
        return null
    if raiz.name == nome and raiz is Node3D:
        return raiz
    for filho in raiz.get_children():
        var achado := _achar(filho, nome)
        if achado:
            return achado
    return null


## Item simples: raiz Node3D no pai/posicao dados, registrado.
func _item(pai: Node, id: String, rotulo: String, origem: String,
        categoria: String, pos: Vector3) -> Node3D:
    var raiz := Node3D.new()
    raiz.position = pos
    pai.add_child(raiz)
    return _registrar(id, raiz, rotulo, origem, categoria)


# ---------- A1: geladeira e freezer cheios ----------

## Interior medido no geladeira.glb: prateleiras a 0,55/0,85/1,12,
## divisoria (piso do freezer) a 1,325, prateleira do freezer a
## 1,60, largura util x -0,38..0,38, frente local +Z. Itens sao
## filhos da peca: acompanham mover/girar a geladeira e somem
## com ela no inventario, como as portas articuladas.
func _criar_geladeira_cheia() -> void:
    if not _main._pecas.has("geladeira"):
        return
    var gel: Node3D = _main._pecas["geladeira"]["no"]
    # freezer: sobre a prateleira (1,608) e sobre a divisoria (1,34)
    var prot_cong := _item(gel, "proteina_congelada",
        "proteína congelada", "freezer_prateleira", "comida",
        Vector3(-0.20, 1.608, -0.08))
    _caixa(prot_cong, Vector3(0, 0.07, 0), Vector3(0.26, 0.14, 0.30),
        _mat("proteina_cong", Color(0.78, 0.38, 0.42)))
    _caixa(prot_cong, Vector3(0, 0.145, 0), Vector3(0.27, 0.015, 0.31),
        _mat("gelo", Color(0.85, 0.93, 0.98)))
    var leg_cong := _item(gel, "legume_congelado",
        "legumes congelados", "freezer_prateleira", "comida",
        Vector3(0.18, 1.608, -0.08))
    _caixa(leg_cong, Vector3(0, 0.09, 0), Vector3(0.24, 0.18, 0.26),
        _mat("legume_cong", Color(0.30, 0.62, 0.34)))
    _caixa(leg_cong, Vector3(0, 0.10, 0.132), Vector3(0.16, 0.08, 0.005),
        _mat("rotulo_branco", Color(0.96, 0.96, 0.92)))
    var sobra_cong := _item(gel, "sobra_congelada",
        "sobra congelada", "freezer_piso", "comida",
        Vector3(-0.18, 1.34, -0.06))
    _cilindro(sobra_cong, Vector3(0, 0.065, 0), 0.11, 0.13,
        _mat("pote", Color(0.92, 0.94, 0.96)))
    _cilindro(sobra_cong, Vector3(0, 0.138, 0), 0.115, 0.018,
        _mat("tampa_azul", Color(0.25, 0.50, 0.85)))
    var sorvete := _item(gel, "sorvete", "pote de sorvete",
        "freezer_piso", "comida", Vector3(0.17, 1.34, -0.06))
    _caixa(sorvete, Vector3(0, 0.06, 0), Vector3(0.26, 0.12, 0.20),
        _mat("sorvete", Color(0.95, 0.62, 0.72)))
    # prateleira de cima (1,128): leite, suco, iogurte, garrafa
    var leite := _item(gel, "leite", "caixa de leite",
        "geladeira_prateleira_3", "comida",
        Vector3(-0.25, 1.128, -0.06))
    _caixa(leite, Vector3(0, 0.11, 0), Vector3(0.13, 0.22, 0.13),
        _mat("leite", Color(0.97, 0.97, 0.95)))
    _caixa(leite, Vector3(0, 0.15, 0.066), Vector3(0.13, 0.07, 0.004),
        _mat("leite_faixa", Color(0.25, 0.50, 0.90)))
    _cilindro(leite, Vector3(0.035, 0.235, 0.035), 0.018, 0.03,
        _mat("tampa_azul", Color(0.25, 0.50, 0.85)))
    var suco := _item(gel, "suco", "garrafa de suco",
        "geladeira_prateleira_3", "comida",
        Vector3(-0.05, 1.128, -0.06))
    _cilindro(suco, Vector3(0, 0.11, 0), 0.055, 0.22,
        _mat("suco", Color(0.98, 0.58, 0.16)))
    _cilindro(suco, Vector3(0, 0.235, 0), 0.022, 0.035,
        _mat("tampa_verde", Color(0.20, 0.62, 0.32)))
    var iogurte := _item(gel, "iogurte", "potes de iogurte",
        "geladeira_prateleira_3", "comida",
        Vector3(0.12, 1.128, -0.06))
    for i in 2:
        _cilindro(iogurte, Vector3(-0.04 + i * 0.085, 0.04, 0),
            0.038, 0.08, _mat("iogurte", Color(0.96, 0.82, 0.88)),
            "PoteIogurte", 0.044)
    var garrafa := _item(gel, "garrafa", "garrafa",
        "geladeira_prateleira_3", "comida",
        Vector3(0.28, 1.128, -0.08))
    _cilindro(garrafa, Vector3(0, 0.13, 0), 0.045, 0.26,
        _mat("garrafa_verde", Color(0.22, 0.55, 0.36)))
    _cilindro(garrafa, Vector3(0, 0.285, 0), 0.016, 0.05,
        _mat("garrafa_verde", Color(0.22, 0.55, 0.36)))
    # prateleira do meio (0,858): ovos, queijo, sobra
    var ovo := _item(gel, "ovo", "caixa de ovos",
        "geladeira_prateleira_2", "comida",
        Vector3(-0.20, 0.858, -0.06))
    _caixa(ovo, Vector3(0, 0.035, 0), Vector3(0.30, 0.07, 0.20),
        _mat("caixa_ovo", Color(0.82, 0.72, 0.58)))
    for i in 6:
        _esfera(ovo, Vector3(-0.10 + (i % 3) * 0.10, 0.085,
            -0.045 + (i / 3) * 0.09), 0.032,
            _mat("ovo", Color(0.98, 0.94, 0.86)), "Ovo",
            Vector3(0.9, 1.15, 0.9))
    var queijo := _item(gel, "queijo", "queijo",
        "geladeira_prateleira_2", "comida",
        Vector3(0.10, 0.858, -0.06))
    _caixa(queijo, Vector3(0, 0.045, 0), Vector3(0.20, 0.09, 0.16),
        _mat("queijo", Color(0.98, 0.80, 0.28)))
    var sobra := _item(gel, "sobra", "pote de sobra",
        "geladeira_prateleira_2", "comida",
        Vector3(0.28, 0.858, -0.06))
    _cilindro(sobra, Vector3(0, 0.05, 0), 0.07, 0.10,
        _mat("pote", Color(0.92, 0.94, 0.96)))
    _cilindro(sobra, Vector3(0, 0.108, 0), 0.074, 0.018,
        _mat("tampa_verde", Color(0.20, 0.62, 0.32)))
    # prateleira de baixo (0,558): proteina, legume, fruta
    var proteina := _item(gel, "proteina", "bandeja de proteína",
        "geladeira_prateleira_1", "comida",
        Vector3(-0.20, 0.558, -0.06))
    _caixa(proteina, Vector3(0, 0.025, 0), Vector3(0.30, 0.05, 0.24),
        _mat("bandeja", Color(0.94, 0.94, 0.92)))
    _caixa(proteina, Vector3(0, 0.065, 0), Vector3(0.26, 0.035, 0.20),
        _mat("proteina", Color(0.82, 0.30, 0.34)))
    var legume := _item(gel, "legume", "legumes",
        "geladeira_prateleira_1", "comida",
        Vector3(0.09, 0.558, -0.06))
    _cilindro(legume, Vector3(0, 0.03, 0), 0.085, 0.06,
        _mat("tigela_legume", Color(0.35, 0.65, 0.45)),
        "TigelaLegume", 0.105)
    for i in 3:
        var cenoura := _cilindro(legume,
            Vector3(-0.04 + i * 0.04, 0.10, 0), 0.016, 0.14,
            _mat("cenoura", Color(0.96, 0.52, 0.16)), "Cenoura", 0.004)
        cenoura.rotation.z = deg_to_rad(-14.0 + i * 14.0)
        _esfera(legume, Vector3(-0.055 + i * 0.045, 0.175, 0), 0.022,
            _mat("folha", Color(0.25, 0.62, 0.30)), "Folha")
    var fruta := _item(gel, "fruta", "frutas",
        "geladeira_prateleira_1", "comida",
        Vector3(0.28, 0.558, -0.06))
    _cilindro(fruta, Vector3(0, 0.028, 0), 0.065, 0.055,
        _mat("fruteira", Color(0.55, 0.38, 0.72)), "Fruteira", 0.09)
    _esfera(fruta, Vector3(-0.035, 0.085, 0.01), 0.036,
        _mat("maca", Color(0.85, 0.20, 0.22)), "Maca")
    _esfera(fruta, Vector3(0.04, 0.085, -0.015), 0.036,
        _mat("laranja", Color(0.98, 0.60, 0.14)), "Laranja")
    _esfera(fruta, Vector3(0.0, 0.12, 0.02), 0.034,
        _mat("maca", Color(0.85, 0.20, 0.22)), "Maca")
    # gaveta de verduras (tampo a 0,37): tomates e cebolas
    var gaveta := _item(gel, "verdura_gaveta", "verduras da gaveta",
        "geladeira_gaveta", "comida", Vector3(0.0, 0.372, -0.04))
    for i in 5:
        _esfera(gaveta, Vector3(-0.24 + i * 0.12, 0.04,
            -0.06 + (i % 2) * 0.11), 0.042,
            _mat("tomate" if i % 2 == 0 else "cebola",
                Color(0.88, 0.24, 0.20) if i % 2 == 0
                else Color(0.92, 0.84, 0.70)), "Verdura")
    # compartimentos da porta: filhos do pivo, andam com a folha
    var pivo := _achar(gel, "Pivo_Porta_Geladeira")
    if pivo:
        var agua := _item(pivo, "garrafa_agua", "garrafa de água",
            "geladeira_porta_bin_1", "comida",
            Vector3(-0.62, -0.25, -0.065))
        _cilindro(agua, Vector3(0, 0.10, 0), 0.038, 0.20,
            _mat("agua", Color(0.55, 0.80, 0.98, 0.75)))
        _cilindro(agua, Vector3(0, 0.215, 0), 0.016, 0.03,
            _mat("tampa_azul", Color(0.25, 0.50, 0.85)))
        var molho := _item(pivo, "molho", "molhos",
            "geladeira_porta_bin_1", "comida",
            Vector3(-0.44, -0.25, -0.065))
        _cilindro(molho, Vector3(-0.035, 0.075, 0), 0.030, 0.15,
            _mat("molho_vermelho", Color(0.85, 0.22, 0.18)))
        _cilindro(molho, Vector3(0.04, 0.065, 0), 0.028, 0.13,
            _mat("molho_amarelo", Color(0.98, 0.78, 0.20)))
        var manteiga := _item(pivo, "manteiga", "manteiga",
            "geladeira_porta_bin_1", "comida",
            Vector3(-0.22, -0.25, -0.065))
        _caixa(manteiga, Vector3(0, 0.035, 0),
            Vector3(0.13, 0.07, 0.06),
            _mat("manteiga", Color(0.99, 0.88, 0.45)))
        var leite_porta := _item(pivo, "leite_porta",
            "caixa de leite da porta", "geladeira_porta_bin_2",
            "comida", Vector3(-0.55, 0.13, -0.065))
        _caixa(leite_porta, Vector3(0, 0.09, 0),
            Vector3(0.11, 0.18, 0.07),
            _mat("leite", Color(0.97, 0.97, 0.95)))
        _caixa(leite_porta, Vector3(0, 0.12, -0.037),
            Vector3(0.11, 0.05, 0.004),
            _mat("leite_faixa", Color(0.25, 0.50, 0.90)))
        var tempero := _item(pivo, "tempero_porta", "temperos",
            "geladeira_porta_bin_2", "comida",
            Vector3(-0.30, 0.13, -0.065))
        for i in 3:
            _cilindro(tempero, Vector3(-0.06 + i * 0.06, 0.05, 0),
                0.024, 0.10,
                _mat("tempero_%d" % i,
                    [Color(0.80, 0.35, 0.20), Color(0.35, 0.60, 0.30),
                     Color(0.90, 0.70, 0.25)][i]), "Tempero")


# ---------- A2: conteudo dos armarios ----------

## Panela guardada no armario baixo; pratos/talheres/copos no
## alto; talheres tambem na gaveta de cima. Os utensilios que ja
## nascem na mesa/fogao sao o conjunto EM USO; estes sao a
## reserva/origem registrada p/ a Fase C tirar do armario sem
## duplicar id (panela_guardada != panela do fogao).
func _criar_conteudo_armarios() -> void:
    var baixo := _achar(_main._cozinha, "Modulo_armario_baixo")
    var alto := _achar(_main._cozinha, "Modulo_armario_alto")
    var gaveteiro := _achar(_main._cozinha, "Modulo_gaveteiro")
    if baixo:
        # prateleira do armario baixo: tampo local a 0,481
        var panela := _item(baixo, "panela_guardada",
            "panela guardada", "armario_baixo_prateleira",
            "armario", Vector3(-0.30, 0.481, -0.04))
        var cena_panela: PackedScene = load(DIR_COZINHA + "panela.glb")
        if cena_panela:
            var no_panela: Node3D = cena_panela.instantiate()
            no_panela.scale = Vector3.ONE * 0.92
            panela.add_child(no_panela)
            _sem_sombra_recursivo(no_panela)
        var forma := _item(baixo, "forma_guardada", "forma de forno",
            "armario_baixo_prateleira", "armario",
            Vector3(0.22, 0.481, -0.04))
        _caixa(forma, Vector3(0, 0.03, 0), Vector3(0.38, 0.06, 0.28),
            _mat("forma", Color(0.42, 0.44, 0.50), 0.45))
        _caixa(forma, Vector3(0, 0.065, 0), Vector3(0.34, 0.012, 0.24),
            _mat("forma_dentro", Color(0.30, 0.31, 0.36), 0.45))
        # piso do armario baixo (0,108): potes e oleo
        var potes := _item(baixo, "potes_guardados", "potes",
            "armario_baixo_piso", "armario",
            Vector3(-0.32, 0.108, -0.04))
        for i in 3:
            _cilindro(potes, Vector3(-0.14 + i * 0.14, 0.09, 0),
                0.055, 0.18, _mat("pote", Color(0.92, 0.94, 0.96)),
                "Pote")
            _cilindro(potes, Vector3(-0.14 + i * 0.14, 0.19, 0),
                0.058, 0.02,
                _mat("tampa_verde", Color(0.20, 0.62, 0.32)), "Tampa")
        var oleo := _item(baixo, "oleo_guardado", "óleo e vinagre",
            "armario_baixo_piso", "armario",
            Vector3(0.28, 0.108, -0.04))
        _cilindro(oleo, Vector3(-0.07, 0.13, 0), 0.042, 0.26,
            _mat("oleo", Color(0.92, 0.76, 0.30)))
        _cilindro(oleo, Vector3(0.07, 0.12, 0), 0.040, 0.24,
            _mat("vinagre", Color(0.55, 0.30, 0.22)))
    if alto:
        # piso do armario alto (local 0,028): pratos, copos, xicaras
        var pratos := _item(alto, "pratos_guardados",
            "pilha de pratos", "armario_alto_piso", "armario",
            Vector3(-0.48, 0.028, -0.03))
        var cena_prato: PackedScene = load(DIR_COZINHA + "prato.glb")
        if cena_prato:
            for i in 4:
                var prato: Node3D = cena_prato.instantiate()
                prato.position.y = i * 0.024
                pratos.add_child(prato)
                _sem_sombra_recursivo(prato)
        var copos := _item(alto, "copos_guardados", "copos",
            "armario_alto_piso", "armario",
            Vector3(-0.02, 0.028, -0.03))
        var cena_copo: PackedScene = load(DIR_COZINHA + "copo.glb")
        if cena_copo:
            for i in 3:
                var copo: Node3D = cena_copo.instantiate()
                copo.position.x = -0.11 + i * 0.11
                copos.add_child(copo)
                _sem_sombra_recursivo(copo)
        var xicaras := _item(alto, "xicaras_guardadas", "xícaras",
            "armario_alto_piso", "armario",
            Vector3(0.42, 0.028, -0.03))
        var cena_xicara: PackedScene = load(DIR_COZINHA + "xicara.glb")
        if cena_xicara:
            for i in 3:
                var xicara: Node3D = cena_xicara.instantiate()
                xicara.position.x = -0.13 + i * 0.13
                xicaras.add_child(xicara)
                _sem_sombra_recursivo(xicara)
        # prateleira do alto (local 0,411): talheres, tigelas, tempero
        var talheres := _item(alto, "talheres_guardados",
            "talheres guardados", "armario_alto_prateleira",
            "armario", Vector3(-0.42, 0.411, -0.03))
        _caixa(talheres, Vector3(0, 0.025, 0),
            Vector3(0.42, 0.05, 0.18),
            _mat("porta_talheres", Color(0.62, 0.45, 0.30)))
        for i in 4:
            _caixa(talheres, Vector3(-0.15 + i * 0.10, 0.062, 0),
                Vector3(0.018, 0.012, 0.15),
                _mat("talher_metal", Color(0.82, 0.84, 0.88), 0.3))
        var tigelas := _item(alto, "tigelas_guardadas", "tigelas",
            "armario_alto_prateleira", "armario",
            Vector3(0.18, 0.411, -0.03))
        var cena_tigela: PackedScene = load(DIR_COZINHA + "tigela.glb")
        if cena_tigela:
            for i in 2:
                var tigela: Node3D = cena_tigela.instantiate()
                tigela.position = Vector3(-0.10 + i * 0.20, i * 0.035, 0)
                tigelas.add_child(tigela)
                _sem_sombra_recursivo(tigela)
        var temperos := _item(alto, "temperos_guardados", "temperos",
            "armario_alto_prateleira", "armario",
            Vector3(0.60, 0.411, -0.03))
        for i in 3:
            _cilindro(temperos, Vector3(-0.07 + i * 0.07, 0.055, 0),
                0.028, 0.11,
                _mat("tempero_%d" % i,
                    [Color(0.80, 0.35, 0.20), Color(0.35, 0.60, 0.30),
                     Color(0.90, 0.70, 0.25)][i]), "Tempero")
    if gaveteiro:
        # gaveta de cima: filho do pivo, desliza junto
        var pivo_gaveta := _achar(gaveteiro, "Pivo_Gaveta_1")
        if pivo_gaveta:
            var tal_gaveta := _item(pivo_gaveta, "talheres_gaveta",
                "talheres da gaveta", "gaveteiro_gaveta_1",
                "armario", Vector3(0.0, -0.038, -0.27))
            _caixa(tal_gaveta, Vector3(0, 0.012, 0),
                Vector3(0.44, 0.024, 0.40),
                _mat("porta_talheres", Color(0.62, 0.45, 0.30)))
            for i in 4:
                _caixa(tal_gaveta, Vector3(-0.16 + i * 0.105, 0.032, 0),
                    Vector3(0.02, 0.012, 0.34),
                    _mat("talher_metal", Color(0.82, 0.84, 0.88), 0.3))


func _sem_sombra_recursivo(raiz: Node) -> void:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            _sem_sombra(no)
        pilha.append_array(no.get_children())


# ---------- A3: comida do gato ----------

## K11 (Lista 3): pote e tigelas sairam da cozinha p/ o fim
## do corredor, encostados na parede oeste (x 4,58) ao lado
## da porta do banheiro (vao y 1,2-2,0 na parede leste).
## Fileira sul->norte: pote (y 0,30), tigela (y 0,72), agua
## (y 1,04), frentes viradas p/ leste (quem chega pelo
## corredor). Borda leste das tigelas ~x 4,95: sobra
## ~0,47 m de passagem ate a parede leste (x 5,42) — rota
## da mae e do gato sem armadilha, cozinha livre. Tigela
## com estado cheio/vazio por API; encher/comer e logica
## da Fase C/D, nao daqui.
func _criar_comida_gato() -> void:
    var pote := _item(self, "pote_racao", "pote de ração",
        "corredor_fim_banheiro", "gato", B(4.80, 0.30, 0.0))
    pote.rotation.y = PI / 2.0  # frente p/ leste (corredor)
    _cilindro(pote, Vector3(0, 0.21, 0), 0.17, 0.42,
        _mat("pote_racao", Color(0.20, 0.55, 0.62)), "PoteRacao", 0.15)
    _cilindro(pote, Vector3(0, 0.435, 0), 0.165, 0.03,
        _mat("tampa_racao", Color(0.95, 0.62, 0.20)), "TampaRacao")
    _caixa(pote, Vector3(0, 0.22, 0.168), Vector3(0.20, 0.16, 0.005),
        _mat("rotulo_branco", Color(0.96, 0.96, 0.92)))
    _esfera(pote, Vector3(0, 0.13, 0.175), 0.035,
        _mat("pote_racao", Color(0.20, 0.55, 0.62)), "DesenhoGato",
        Vector3(1.0, 0.9, 0.3))
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 1
    corpo.collision_mask = 0
    corpo.name = "CorpoPoteRacao"
    pote.add_child(corpo)
    var forma := CollisionShape3D.new()
    var cilindro := CylinderShape3D.new()
    cilindro.radius = 0.17
    cilindro.height = 0.42
    forma.shape = cilindro
    forma.position.y = 0.21
    corpo.add_child(forma)
    var tigela := _item(self, "tigela_gato", "tigela do gato",
        "corredor_fim_banheiro", "gato", B(4.80, 0.72, 0.0))
    tigela.rotation.y = PI / 2.0
    _cilindro(tigela, Vector3(0, 0.035, 0), 0.10, 0.07,
        _mat("tigela_gato", Color(0.92, 0.45, 0.55)),
        "TigelaGato", 0.14)
    _tigela_racao = _cilindro(tigela, Vector3(0, 0.062, 0), 0.115,
        0.022, _mat("racao", Color(0.45, 0.30, 0.16)), "Racao")
    for i in 7:
        _esfera(_tigela_racao,
            Vector3(-0.06 + (i % 4) * 0.04, 0.014,
                -0.03 + (i / 4) * 0.055), 0.013,
            _mat("racao_grao", Color(0.55, 0.38, 0.20)), "Grao")
    var agua := _item(self, "tigela_agua_gato", "água do gato",
        "corredor_fim_banheiro", "gato", B(4.80, 1.04, 0.0))
    agua.rotation.y = PI / 2.0
    _cilindro(agua, Vector3(0, 0.035, 0), 0.10, 0.07,
        _mat("tigela_agua", Color(0.30, 0.60, 0.90)),
        "TigelaAgua", 0.14)
    _agua_disco = _cilindro(agua, Vector3(0, 0.060, 0), 0.115,
        0.016, _mat("agua", Color(0.55, 0.80, 0.98, 0.75)),
        "Agua")


func definir_tigela_gato(cheia: bool) -> void:
    _tigela_cheia = cheia
    if _tigela_racao:
        _tigela_racao.visible = cheia


func tigela_gato_cheia() -> bool:
    return _tigela_cheia


## K11: nivel da agua na tigela (0..1, logica_dia alimenta
## com gato_nec["agua"]/100). Disco encolhe e some no seco:
## leitura sem HUD de que precisa repor.
func definir_agua_gato(nivel: float) -> void:
    if _agua_disco == null:
        return
    var n := clampf(nivel, 0.0, 1.0)
    _agua_disco.visible = n > 0.04
    var escala := lerpf(0.45, 1.0, n)
    _agua_disco.scale = Vector3(escala, 1.0, escala)
    _agua_disco.position.y = lerpf(0.030, 0.060, n)


# ---------- A4: estados visuais da comida (so foto) ----------

## Ajuste 3 (2026-12-27): a amostra A4 que morava na bancada
## norte B(3.82, 5.58, 0.97) era a "panela solta duplicada"
## das filhas -- saiu do jogo normal (sem item comida_estado,
## sem no, sem save). O canto da bancada fica livre p/ o cafe
## (item 4) e p/ o pouso do gato. _montar_amostra_comida so
## e chamado por preparar_foto_estados() (validacao visual
## dos 4 estados, fora do jogo normal); no jogo, conteudo e
## vapor moram na panela_guardada (cozinha_rotina.gd).
func _montar_amostra_comida(raiz: Node3D, estado: String) -> Dictionary:
    var cena_panela: PackedScene = load(DIR_COZINHA + "panela.glb")
    if cena_panela:
        var panela: Node3D = cena_panela.instantiate()
        raiz.add_child(panela)
        _sem_sombra_recursivo(panela)
        # sem tampa: o conteudo precisa ser lido de relance
        for nome in ["Panela_Tampa", "Panela_Pegador"]:
            var parte := _achar(panela, nome)
            if parte:
                parte.visible = false
    var conteudo := Node3D.new()
    conteudo.name = "Conteudo"
    raiz.add_child(conteudo)
    var disco := _cilindro(conteudo, Vector3(0, 0.088, 0), 0.088,
        0.03, _mat("comida_crua", Color(0.92, 0.72, 0.62)),
        "DiscoComida")
    var pedacos: Array = []
    var posicoes := [Vector2(-0.045, -0.03), Vector2(0.0, -0.05),
        Vector2(0.05, -0.025), Vector2(-0.055, 0.025),
        Vector2(-0.005, 0.01), Vector2(0.055, 0.035),
        Vector2(0.01, 0.06)]
    for i in posicoes.size():
        var pedaco := _esfera(conteudo,
            Vector3(posicoes[i].x, 0.108, posicoes[i].y), 0.024,
            _mat("comida_crua", Color(0.92, 0.72, 0.62)),
            "Pedaco", Vector3(1.0, 0.65, 1.0))
        pedacos.append(pedaco)
    var vapor := Node3D.new()
    vapor.name = "Vapor"
    vapor.position.y = 0.16
    raiz.add_child(vapor)
    var fumacas: Array = []
    for i in 3:
        var fumaca := _esfera(vapor,
            Vector3(-0.04 + i * 0.04, i * 0.055, 0), 0.030,
            _mat("vapor", Color(1, 1, 1, 0.45)), "Fumaca",
            Vector3(0.8, 1.5, 0.8))
        fumacas.append(fumaca)
    var amostra := {"raiz": raiz, "conteudo": conteudo,
        "disco": disco, "pedacos": pedacos, "vapor": vapor,
        "fumacas": fumacas}
    _aplicar_estado_amostra(amostra, estado)
    return amostra


func _aplicar_estado_amostra(amostra: Dictionary,
        estado: String) -> void:
    var cores := {
        "crua": Color(0.92, 0.72, 0.62),
        "na_panela": Color(0.94, 0.55, 0.30),
        "pronta": Color(0.96, 0.72, 0.28),
        "passada": Color(0.24, 0.16, 0.11),
    }
    var mat := _mat("comida_" + estado, cores[estado])
    (amostra["disco"] as MeshInstance3D).material_override = mat
    for pedaco in amostra["pedacos"]:
        (pedaco as MeshInstance3D).material_override = mat
    var vapor: Node3D = amostra["vapor"]
    vapor.visible = estado in ["pronta", "passada"]
    var mat_vapor := _mat("vapor_pronta", Color(1, 1, 1, 0.45)) \
        if estado == "pronta" \
        else _mat("fumaca_passada", Color(0.35, 0.33, 0.32, 0.55))
    for fumaca in amostra["fumacas"]:
        (fumaca as MeshInstance3D).material_override = mat_vapor
        var s := 1.35 if estado == "passada" else 1.0
        (fumaca as MeshInstance3D).scale = Vector3(0.8, 1.5, 0.8) * s
    # crua fica mais baixa/quieta; na panela borbulha um pouco
    (amostra["conteudo"] as Node3D).position.y = \
        0.012 if estado == "na_panela" else 0.0


## Foto dos 4 estados lado a lado sobre a mesa de jantar.
## FERRAMENTA DE VALIDACAO (Ajuste 3, registrado): so o
## screenshot fase_a_estados chama; nao entra no jogo normal
## nem no save, e as 4 panelas da foto nao sao itens.
func preparar_foto_estados() -> int:
    var rotulos := {"crua": "CRUA", "na_panela": "NA PANELA",
        "pronta": "PRONTA", "passada": "PASSOU"}
    for i in ESTADOS_COMIDA.size():
        var estado: String = ESTADOS_COMIDA[i]
        var raiz := Node3D.new()
        raiz.name = "FotoEstado_" + estado
        raiz.position = B(1.56 + i * 0.36, 4.15, 0.79)
        add_child(raiz)
        _montar_amostra_comida(raiz, estado)
        var rotulo := _rotulo(raiz, rotulos[estado],
            Vector3(0, 0.34, 0), 0.055, Color(0.20, 0.12, 0.08))
        rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    return ESTADOS_COMIDA.size()


# ---------- A5: cartoes de demanda do trabalho ----------

## Tabuleiro na tela do PC: 6 cartoes coloridos de demanda a
## esquerda, 3 grupos a direita. So aparece com o PC ligado e
## nada paga/cobra ainda -- a logica e a D6. Tela local da
## escrivaninha: centro (0,20, 1,08, 0,092), frente p/ -Z.
func _criar_cartoes_trabalho() -> void:
    if not _main._pecas.has("escrivaninha"):
        return
    var mesa: Node3D = _main._pecas["escrivaninha"]["no"]
    _cartoes = Node3D.new()
    _cartoes.name = "CartoesTrabalho"
    _cartoes.visible = false
    mesa.add_child(_cartoes)
    _raizes.append(_cartoes)
    var cores := [Color(0.90, 0.30, 0.30), Color(0.30, 0.55, 0.95),
        Color(0.35, 0.78, 0.42), Color(0.98, 0.80, 0.25),
        Color(0.62, 0.42, 0.90), Color(0.98, 0.55, 0.20)]
    var nomes := ["vermelha", "azul", "verde", "amarela", "roxa",
        "laranja"]
    for i in 6:
        var coluna := i % 2
        var linha := i / 2
        var cartao := _item(_cartoes, "demanda_%d" % (i + 1),
            "demanda " + nomes[i], "pc_escritorio", "trabalho",
            Vector3(0.035 + coluna * 0.095, 1.175 - linha * 0.085,
                0.076))
        _caixa(cartao, Vector3.ZERO, Vector3(0.082, 0.068, 0.006),
            _mat("demanda_" + nomes[i], cores[i]))
        _caixa(cartao, Vector3(0, 0.018, -0.004),
            Vector3(0.062, 0.012, 0.002),
            _mat("rotulo_branco", Color(0.96, 0.96, 0.92)))
        _caixa(cartao, Vector3(-0.008, -0.012, -0.004),
            Vector3(0.046, 0.010, 0.002),
            _mat("rotulo_branco", Color(0.96, 0.96, 0.92)))
    for g in 3:
        var grupo := _item(_cartoes, "grupo_%s" % "abc"[g],
            "grupo " + "ABC"[g], "pc_escritorio", "trabalho",
            Vector3(0.335, 1.175 - g * 0.085, 0.078))
        _caixa(grupo, Vector3.ZERO, Vector3(0.20, 0.072, 0.004),
            _mat("grupo_fundo", Color(1, 1, 1, 0.16)))
        _caixa(grupo, Vector3(0, 0.036, -0.002),
            Vector3(0.20, 0.006, 0.003),
            _mat("grupo_borda", Color(0.95, 0.97, 1.0)))
        _caixa(grupo, Vector3(0, -0.036, -0.002),
            Vector3(0.20, 0.006, 0.003),
            _mat("grupo_borda", Color(0.95, 0.97, 1.0)))
        var rotulo := _rotulo(grupo, "GRUPO " + "ABC"[g],
            Vector3(0, 0.0, -0.008), 0.034, Color(0.95, 0.97, 1.0))
        rotulo.rotation.y = PI  # frente da tela e -Z local
    var titulo := _rotulo(_cartoes, "DEMANDAS",
        Vector3(0.085, 1.228, 0.074), 0.030, Color(0.95, 0.97, 1.0))
    titulo.rotation.y = PI


func cartoes_visiveis() -> bool:
    return _cartoes != null and _cartoes.visible


# ---------- A6: balao de fala placeholder ----------

## Balao unico reutilizavel: mostrar_fala(personagem, texto)
## poe o balao sobre a cabeca, virado p/ a camera, e some
## sozinho. Ligar falas ao evento da campainha e a D7; aqui e
## so o asset + API, sem texto definitivo.
func _criar_balao_fala() -> void:
    _balao = Node3D.new()
    _balao.name = "BalaoFala"
    _balao.visible = false
    add_child(_balao)
    _raizes.append(_balao)
    _balao_fundo = _caixa(_balao, Vector3.ZERO,
        Vector3(0.72, 0.26, 0.02),
        _mat("balao_fundo", Color(1.0, 0.99, 0.96, 0.96)),
        "FundoBalao")
    _caixa(_balao, Vector3(0, -0.155, 0), Vector3(0.07, 0.07, 0.018),
        _mat("balao_fundo", Color(1.0, 0.99, 0.96, 0.96)),
        "RabinhoBalao").rotation.z = deg_to_rad(45.0)
    _balao_texto = Label3D.new()
    _balao_texto.name = "TextoBalao"
    _balao_texto.position = Vector3(0, 0, 0.016)
    _balao_texto.pixel_size = 0.068 / 64.0
    _balao_texto.font_size = 64
    _balao_texto.modulate = Color(0.16, 0.12, 0.10)
    _balao_texto.width = 360.0
    _balao_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _balao_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _balao_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _balao.add_child(_balao_texto)


func mostrar_fala(personagem: Node3D, texto: String,
        duracao := 3.0, altura := 1.85) -> bool:
    if personagem == null or _balao == null:
        return false
    _balao_alvo = personagem
    _balao_altura = altura
    _balao_texto.text = texto
    # fundo acompanha o texto (curto = balao curto)
    var largura := clampf(0.36 + texto.length() * 0.020, 0.50, 1.10)
    _balao_fundo.scale.x = largura / 0.72
    _balao.global_position = personagem.global_position \
        + Vector3(0.0, altura, 0.0)
    _balao.visible = true
    _balao.scale = Vector3.ONE * 0.6
    var tween := create_tween()
    tween.tween_property(_balao, "scale", Vector3.ONE, 0.16) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    _balao_ate = Time.get_ticks_msec() / 1000.0 + duracao \
        if duracao > 0.0 else 0.0
    fala_mostrada.emit(texto)
    return true


func esconder_fala() -> void:
    if _balao:
        _balao.visible = false
    _balao_alvo = null
    _balao_ate = 0.0


func fala_visivel() -> bool:
    return _balao != null and _balao.visible


func fala_texto() -> String:
    return _balao_texto.text if _balao_texto else ""


# ---------- A7: celular (HUD nova, so tarefas) ----------

## O celular visual mora no hud_nova.gd: moldura de vidro,
## lista do que fazer (trabalho + casa) com checkboxes, sem
## barras e sem save (barras = painel Status; save = pausa).
## Esta API e o contrato que logica_dia/main ja usavam.

func _hud():
    return _main.get("_hud_nova") if _main else null


func definir_celular_visivel(visivel: bool) -> void:
    var hud = _hud()
    if hud:
        hud.definir_celular_visivel(visivel)
        celular_alternado.emit(visivel)


func alternar_celular() -> bool:
    var hud = _hud()
    if hud == null:
        return false
    definir_celular_visivel(not hud.celular_visivel())
    return hud.celular_visivel()


## Save saiu do celular (D1): sem rodape aqui.
func celular_rodape() -> VBoxContainer:
    return null


func celular_visivel() -> bool:
    var hud = _hud()
    return hud != null and hud.celular_visivel()


func celular_relogio_texto() -> String:
    var hud = _hud()
    return hud.relogio_texto() if hud else ""


## As 9 barras reais vivem no painel Status da HUD nova.
func celular_necessidades() -> int:
    var hud = _hud()
    return hud.barras_status() if hud else 0


## Dados vivos: pilula de relogio, tarefas do celular,
## barras do Status e badge de critica (hud_nova decide).
func definir_celular_dados(hora: String, subtitulo: String,
        valores: Dictionary, objetivos: Array,
        saldo: String) -> void:
    var hud = _hud()
    if hud:
        hud.definir_dados(hora, subtitulo, valores, objetivos,
            saldo)


# ---------- medidas ----------

## Triangulos dos placeholders (raizes registradas; cartoes e
## balao contam uma vez). Peso de arquivo e ~zero: tudo
## procedural, nenhum GLB/textura novo.
func medidas() -> Dictionary:
    var tris := 0
    var meshes := 0
    for raiz in _raizes:
        if not is_instance_valid(raiz):
            continue
        var pilha: Array = [raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D and (no as MeshInstance3D).mesh:
                meshes += 1
                var mi := no as MeshInstance3D
                for s in mi.mesh.get_surface_count():
                    var arr := mi.mesh.surface_get_arrays(s)
                    var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
                    var verts: PackedVector3Array = \
                        arr[Mesh.ARRAY_VERTEX]
                    tris += (idx.size() if idx.size() > 0
                        else verts.size()) / 3
            pilha.append_array(no.get_children())
    return {"itens": _itens.size(), "meshes": meshes,
        "triangulos": tris}

# ---------- Fase E: estado p/ save da campanha ----------
## Tigela do gato cheia/vazia. O resto dos placeholders e
## estatico ou adotado pela rotina (que salva os itens dela).
## Ajuste 3: comida_amostra nao e mais gravado.
func estado_save() -> Dictionary:
    return {"tigela_gato_cheia": _tigela_cheia,
        "planta_termometro": _planta.estado_save()
            if _planta else {},
        "tv_danca_desenho": _tv_danca.estado_save()
            if _tv_danca else {},
        "brinquedos_roupa": _brinquedos.estado_save()
            if _brinquedos else {}}


func aplicar_estado_save(dados: Dictionary) -> void:
    definir_tigela_gato(bool(dados.get(
        "tigela_gato_cheia", true)))
    # save antigo (pre-Ajuste 3) traz comida_amostra: a
    # panela-amostra nao existe mais -- ignora com aviso,
    # sem erro e sem item fantasma, qualquer que seja o valor
    if dados.has("comida_amostra"):
        print("AVISO save antigo: comida_amostra=",
            dados["comida_amostra"],
            " ignorado (panela duplicada removida, Ajuste 3)")
    if _planta and dados.has("planta_termometro"):
        _planta.aplicar_estado_save(
            dados["planta_termometro"])
    if _tv_danca and dados.has("tv_danca_desenho"):
        _tv_danca.aplicar_estado_save(
            dados["tv_danca_desenho"])
    if _brinquedos and dados.has("brinquedos_roupa"):
        _brinquedos.aplicar_estado_save(
            dados["brinquedos_roupa"])
