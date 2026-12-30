extends Node
## Expressao facial por textura (atlas modular) da mae e do filho
## do MAINHA SIMULATOR. O rosto nao e mais peca geometrica: a
## surface "Rosto_Textura" do GLB carrega um atlas de celulas
## de 256 px (mae 11 desde a K22, filho 10; manifestos
## assets/mae-rosto-atlas.json e assets/filho-rosto-atlas.json)
## e a expressao troca deslizando o UV do material -- sem osso
## de rosto, troca seca (sem interpolacao entre celulas).
##
## O UV ja vem assado na malha ocupando a primeira celula de
## um atlas de 10 (u em 0..0,1). Com N celulas no atlas atual,
## uv1_scale.x = 10/N e uv1_offset.x = coluna/N: a celula nova
## entra no fim sem reassar a malha (filho N=10, escala 1).
##
## Padrao = atlas da mae (enum Expressao + COLUNAS_MAE). O filho
## usa o mesmo componente com mapa_colunas/sem_piscar proprios
## exportados na cena (neutra, feliz, rindo, chorando, manhoso,
## sonolento, surpreso, bravo, aliviado, piscando).
##
## Uso (loop do MVP chama no jogador/filho ou direto aqui):
##   jogador.set_expressao("cansada")
##   jogador.set_expressao_por_exaustao(0.8)  # neutra/cansada/exausta
##   filho.set_expressao("manhoso")
## O piscar e automatico (timer aleatorio) e volta para a
## expressao atual; nao pisca sobre as expressoes de sem_piscar
## (olho ja fechado/quase). Limite conhecido: a celula
## "piscando" tem boca/sobrancelha neutras, entao piscar sobre
## outra expressao troca o rosto inteiro por ~0,12 s.
signal expressao_mudou(nome: StringName)

enum Expressao {
    NEUTRA, CANSADA, EXAUSTA, PREOCUPADA, TRISTE,
    BRAVA_CONTIDA, ALIVIADA, SURPRESA, PISCANDO, FELIZ,
    INCENTIVO,
}

## Nome -> coluna no atlas da mae (ordem do manifesto
## assets/mae-rosto-atlas.json). Nao reordenar sem regenerar o atlas.
const COLUNAS_MAE := {
    &"neutra": 0,
    &"cansada": 1,
    &"exausta": 2,
    &"preocupada": 3,
    &"triste": 4,
    &"brava_contida": 5,
    &"aliviada": 6,
    &"surpresa": 7,
    &"piscando": 8,
    &"feliz": 9,
    # K22: incentivo/compreensao, contraponto do "nao"
    # (sobrancelha interna erguida, olho aberto, sorriso
    # fechado largo -- diferente de feliz generica)
    &"incentivo": 10,
}
## Celulas do atlas em que o UV da malha foi assado (u 0..0,1).
const COLUNAS_ASSADAS := 10
const NOME_SURFACE := "Rosto_Textura"

## Mapa nome->coluna deste personagem. Vazio = atlas da mae.
## O filho define o dele na cena (main.tscn, Filho/Expressao).
@export var mapa_colunas: Dictionary = {}
## Expressoes sobre as quais o piscar automatico nao entra
## (olho ja fechado/quase). Mae: piscando/exausta.
@export var sem_piscar: Array[StringName] = [&"piscando", &"exausta"]
@export var caminho_modelo: NodePath = NodePath("../Modelo")
@export var piscar_ativo := true
@export var intervalo_piscar_min := 2.4   # s entre piscadas
@export var intervalo_piscar_max := 5.5
@export var duracao_piscar := 0.12        # s de olho fechado

var _material: BaseMaterial3D  # duplicado por instancia
var _colunas: Dictionary = {}  # nome (StringName) -> coluna (int)
var _atual: StringName = &"neutra"
var _piscando_agora := false
var _tempo_para_piscar := 0.0
var _tempo_piscando := 0.0

func _ready() -> void:
    # normaliza o mapa exportado (chaves String na cena) ou usa o da mae
    var fonte: Dictionary = mapa_colunas if not mapa_colunas.is_empty() \
        else COLUNAS_MAE
    for nome in fonte:
        _colunas[StringName(nome)] = int(fonte[nome])
    _tempo_para_piscar = randf_range(intervalo_piscar_min,
        intervalo_piscar_max)
    if not _preparar_material():
        push_warning("Expressao: surface %s nao encontrada no modelo"
            % NOME_SURFACE)
        return
    _aplicar(_atual)

## Acha a surface do rosto no modelo, duplica o material (para a
## troca de UV nao vazar para outra instancia que compartilhe o
## GLB) e aplica como override. Retorna false se nao achar.
func _preparar_material() -> bool:
    var modelo := get_node_or_null(caminho_modelo)
    if modelo == null:
        return false
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var mat := mi.mesh.surface_get_material(s)
                    if mat and mat.resource_name == NOME_SURFACE:
                        _material = mat.duplicate() as BaseMaterial3D
                        mi.set_surface_override_material(s, _material)
                        return true
        pilha.append_array(no.get_children())
    return false

func _aplicar(nome: StringName) -> void:
    if _material == null:
        return
    var coluna: int = _colunas[nome]
    var total := float(_colunas.size())
    _material.uv1_scale = Vector3(
        float(COLUNAS_ASSADAS) / total, 1.0, 1.0)
    _material.uv1_offset = Vector3(
        float(coluna) / total, 0.0, 0.0)

## Troca a expressao pelo nome (os nomes do mapa deste
## personagem). Nome invalido avisa e mantem a atual.
func set_expressao(nome: StringName) -> bool:
    if not _colunas.has(nome):
        push_warning("Expressao desconhecida: %s" % nome)
        return false
    _atual = nome
    _piscando_agora = false
    _aplicar(_atual)
    expressao_mudou.emit(_atual)
    return true

func set_expressao_por_indice(indice: Expressao) -> bool:
    for nome in _colunas:
        if _colunas[nome] == int(indice):
            return set_expressao(nome)
    return false

## Atalho para o loop do MVP: exaustao 0..1 vira
## neutra -> cansada -> exausta. Outras expressoes (preocupada,
## brava_contida...) o loop chama direto pelo nome.
func set_expressao_por_exaustao(nivel: float) -> bool:
    if nivel < 0.35:
        return set_expressao(&"neutra")
    if nivel < 0.7:
        return set_expressao(&"cansada")
    return set_expressao(&"exausta")

func expressao_atual() -> StringName:
    return _atual

## Nomes validos neste personagem, na ordem das colunas do atlas.
func expressoes_disponiveis() -> Array:
    var nomes := _colunas.keys()
    nomes.sort_custom(func(a, b): return _colunas[a] < _colunas[b])
    return nomes

func esta_piscando() -> bool:
    return _piscando_agora

## Offset UV aplicado agora (testes/screenshots conferem a celula).
func uv_offset_atual() -> Vector3:
    return _material.uv1_offset if _material else Vector3.ZERO

## Escala UV aplicada agora (espelho em pedidos_filhas.gd
## amostra o atlas com UV*escala+offset, igual ao material).
func uv_scale_atual() -> Vector3:
    return _material.uv1_scale if _material else Vector3.ONE

func material_rosto() -> BaseMaterial3D:
    return _material

func definir_piscar_ativo(ativo: bool) -> void:
    piscar_ativo = ativo
    set_process(ativo)  # G2: ocioso nao acorda todo frame
    if not ativo and _piscando_agora:
        _piscando_agora = false
        _aplicar(_atual)

## Pisca uma vez agora (se a expressao atual permitir) e volta.
func piscar_agora() -> void:
    if _material == null or _piscando_agora or _atual in sem_piscar:
        return
    _piscando_agora = true
    _tempo_piscando = duracao_piscar
    _aplicar(&"piscando")
    # G2 desliga o _process sem piscar automatico; a piscada
    # manual precisa dele pra voltar (senao o olho fica fechado)
    set_process(true)

func _process(delta: float) -> void:
    if _material == null:
        return
    if _piscando_agora:
        _tempo_piscando -= delta
        if _tempo_piscando <= 0.0:
            _piscando_agora = false
            _aplicar(_atual)
            _tempo_para_piscar = randf_range(intervalo_piscar_min,
                intervalo_piscar_max)
            if not piscar_ativo:
                set_process(false)
        return
    if not piscar_ativo or _atual in sem_piscar:
        return
    _tempo_para_piscar -= delta
    if _tempo_para_piscar <= 0.0:
        piscar_agora()
