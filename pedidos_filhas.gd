extends Node3D
## Fase J da Lista 2 — Pedidos das filhas do Lukas (2026-12-27):
## J1 trocar a roupa do filho, J2 espelhos funcionais por copia
## espelhada, J3 mercado "Mercadao 2 Irmaos" de taxi com fade.
## Portada pra integracao F-I sobre a logica final (lista 1).
##
## Ligacao com as APIs finais (decisoes do porte):
## - Dinheiro: logica_dia.saldo (inteiro, em dinheiros). Precos
##   placeholder com centavos debitam arredondados pro inteiro
##   mais perto (10,97 -> 11); balanceamento/preco final depois,
##   trocar so a tabela CATALOGO.
## - Estoque: NAO ha API de estoque na logica final. Menor
##   adaptacao honesta: id que ja existe na cozinha_rotina
##   (leite/suco/iogurte/queijo/ovo/fruta/proteina/legume) repovoa
##   o item de verdade — porcoes += 2 por unidade comprada (o
##   item nasce com 2 porcoes) e item "consumida"/escondido volta
##   pra geladeira na origem, cru e visivel. Quantidade lida =
##   unidades equivalentes (ceil(porcoes/2), 0 se consumida).
##   Id novo sem item visual/rotina (refrigerante, pao_frances,
##   arroz, feijao) fica num ledger minimo _estoque_extra, que
##   persiste no save; quando ganhar item, migra pra rotina.
## - Save: padrao estado_save()/aplicar_estado_save(dados) da
##   campanha (save_campanha monta a chave "pedidos": roupa do
##   filho + _estoque_extra). Estoque da rotina e saldo ja
##   persistem pelas chaves rotina/logica. Save antigo sem a
##   chave "pedidos" carrega normal (roupa original, extra vazio).
##   Salvar no meio da ida e recusado com motivo (save_campanha);
##   carregar/novo dia cancela a ida presa (cancelar_ida).
## - Tempo: o relogio do dia PAUSA a ida inteira
##   (logica.set_process(false) em tempo_ida_comecou, restaura em
##   tempo_ida_terminou); filho/gato ficam em casa parados e a
##   casa sai de cena (oculta). Cobrar minutos da ida NAO e
##   decisao deste porte: se um dia custar, cobrar em
##   tempo_ida_terminou() via logica.avancar_minutos_jogo(min).
## Precos sao PLACEHOLDER documentados, nao balanceamento: os 5
## dos cartazes da referencia (leite 4,99, pao 0,99, refrigerante
## 6,99, arroz 19,99, feijao 7,99) e os demais inventados como
## placeholder de leitura.
## Lista 6 C3 (2026-12-29): +4 ingredientes de despensa
## (farinha_trigo, farinha_mandioca, chocolate_po, fermento)
## nas costas da gondola (frente pintada z=-7,12), destino
## despensa. Preco/estoque e PROPOSTA declarada (decisao
## aberta do Lukas), valores vizinhos aos existentes:
## farinha de trigo 5,99 (= legumes), farinha de mandioca
## 6,49 (= frutas), chocolate em po 8,99 (= ovos; pacote
## de despensa, nao a barra do alivio T3.9 proposta a
## 4,99 em alivios_estresse), fermento 3,99 (= iogurte).
## Estoque inicial: 1 pacote de cada na despensa da casa
## (2 porcoes, igual item da geladeira); compra repoe
## +2 porcoes/unidade pelo item fisico da rotina.

signal roupa_filho_trocou(nome: String)
signal mercado_entrou
signal mercado_saiu(compras: Dictionary)

const BackdropPlano := preload(
    "res://backdrop_plano_prototipo.gd")
const MercadoFundo := preload(
    "res://assets/mercado/mercado_fundo.gd")
const ORIGEM_MERCADO := Vector3(60.0, 0.0, 60.0)
const INTERIOR_OFFSET := Vector3(0.0, 0.0, -1.3)
## Espelhos (J2 + bug do Lukas: o do quarto tambem reflete).
## Banheiro: face do armario deslizante (casa_interativa.gd)
## em (6,10, 1,50, -0,206), 0,80 x 0,82, plano z = -0,21,
## pessoa ao norte do plano (lado -1). Quarto principal:
## espelho de corpo inteiro na parede norte (face criada em
## casa_interativa.gd sobre o GLB fixo), x 5,70-6,40, altura
## 0,50-2,20, plano z = -5,90, pessoa ao sul (lado +1).
## Mesmo metodo de copia espelhada nos dois, zero render
## target; so UM espelho ativo por vez (o mais perto da
## camera) e copia so com camera no comodo + pessoa perto:
## orcamento igual ao de antes (mae, ~5 draw calls, fundo 1
## por espelho visivel).
## T2.2 (decisao do Lukas, 2026-12-28: "deixa desligado"):
## o reflexo do FILHO fica suprimido de proposito nos dois
## espelhos; o da mae segue normal. Sem texto no jogo
## explicando e sem fechar significado/canon. Reversivel:
## virar a constante pra true religa a copia do filho
## (codigo de criacao/sincronia intacto, so nao roda).
const REFLEXO_FILHO_LIGADO := false
const ESPELHOS := {
    "banheiro": {
        "centro": Vector3(6.10, 1.50, -0.21),
        "rect": Rect2(5.70, 1.09, 0.80, 0.82),  # x, y
        "lado": -1.0, "alcance": 1.7,
        "cam_min": Vector2(5.2, -3.4),
        "cam_max": Vector2(7.8, 0.2),
        "face": "FaceEspelho",
        "fundo_pos": Vector3(6.10, 1.50, -0.125),
        "fundo_tam": Vector3(0.80, 0.82, 0.01),
    },
    "quarto": {
        "centro": Vector3(6.05, 1.35, -5.90),
        "rect": Rect2(5.70, 0.50, 0.70, 1.70),
        "lado": 1.0, "alcance": 2.2,
        "cam_min": Vector2(4.4, -6.2),
        "cam_max": Vector2(10.2, -2.9),
        "face": "FaceEspelhoQuarto",
        "fundo_pos": Vector3(6.05, 1.35, -5.912),
        "fundo_tam": Vector3(0.70, 1.70, 0.008),
    },
}
const TAXI_RUA := Vector3(-3.4, 0.0, 8.6)  # rua sul (I4)
const PLACA_TAXI := Vector3(-3.4, 0.0, 6.45)  # muro sul/area comum

## Catalogo placeholder: [id, nome, preco, destino, estoque_id,
## cor da embalagem, posicao local no mercado (alvo da mira),
## celula do atlas produtos.png ou null]
const CATALOGO := [
    ["leite", "Leite 1L", 4.99, "geladeira", "leite",
        Color(0.25, 0.50, 0.90), Vector3(-3.6, 1.30, -10.0),
        Rect2(128, 0, 128, 256)],
    ["refrigerante", "Refrigerante 2L", 6.99, "geladeira",
        "refrigerante", Color(0.85, 0.20, 0.22),
        Vector3(-1.8, 1.30, -10.0), null],
    ["suco", "Suco", 5.49, "geladeira", "suco",
        Color(0.98, 0.58, 0.16), Vector3(0.0, 1.30, -10.0), null],
    ["queijo", "Queijo", 9.99, "geladeira", "queijo",
        Color(0.98, 0.80, 0.28), Vector3(1.8, 1.30, -10.0), null],
    ["iogurte", "Iogurte", 3.99, "geladeira", "iogurte",
        Color(0.96, 0.62, 0.72), Vector3(3.6, 1.30, -10.0), null],
    ["pao_frances", "Pão francês", 0.99, "despensa", "pao_frances",
        Color(0.92, 0.72, 0.42), Vector3(-3.6, 1.25, -6.15), null],
    ["arroz", "Arroz 5kg", 19.99, "despensa", "arroz",
        Color(0.95, 0.80, 0.25), Vector3(-2.4, 1.25, -6.15),
        Rect2(384, 0, 128, 256)],
    ["feijao", "Feijão 1kg", 7.99, "despensa", "feijao",
        Color(0.62, 0.42, 0.85), Vector3(-1.2, 1.25, -6.15),
        Rect2(256, 0, 128, 256)],
    ["ovo", "Ovos", 8.99, "geladeira", "ovo",
        Color(0.82, 0.72, 0.58), Vector3(0.2, 1.25, -6.15), null],
    ["fruta", "Frutas", 6.49, "geladeira", "fruta",
        Color(0.85, 0.25, 0.30), Vector3(1.4, 1.25, -6.15), null],
    ["proteina", "Proteína", 14.99, "geladeira", "proteina",
        Color(0.82, 0.30, 0.34), Vector3(2.6, 1.25, -6.15), null],
    ["legume", "Legumes", 5.99, "geladeira", "legume",
        Color(0.35, 0.65, 0.45), Vector3(-5.85, 1.25, -7.5), null],
    # Lista 6 C3: costas da gondola (z=-7,30, frente
    # pintada em z=-7,12); sem GLB ainda, alvo+rotulo
    # como os demais sem produto 3D (fallback K6)
    ["farinha_trigo", "Farinha de trigo", 5.99, "despensa",
        "farinha_trigo", Color(0.97, 0.94, 0.86),
        Vector3(-3.6, 1.25, -7.30), null],
    ["farinha_mandioca", "Farinha de mandioca", 6.49,
        "despensa", "farinha_mandioca",
        Color(0.94, 0.82, 0.58), Vector3(-2.4, 1.25, -7.30),
        null],
    ["chocolate_po", "Chocolate em pó", 8.99, "despensa",
        "chocolate_po", Color(0.42, 0.26, 0.18),
        Vector3(-1.2, 1.25, -7.30), null],
    ["fermento", "Fermento", 3.99, "despensa", "fermento",
        Color(0.96, 0.62, 0.72), Vector3(0.2, 1.25, -7.30),
        null],
]

## K6: produto 3D lowpoly onde a mao pega (GLB do Agente A em
## res://assets/produtos/<id>.glb, origem na base, frente +Z,
## escala real). Sem o GLB, nada muda: alvo + rotulo sobre a
## pintura, como hoje (fallback suave, sem erro).
## Pouso medido nas frentes pintadas do mercado_fundo (o que
## o olho ve no B padrao): tabua da gondola y=1,27 no plano
## z=-5,98; tabua do chiller y=1,25 no plano z=-10,24; tabua
## da parede oeste y=1,08 no plano x=-5,72. A posicao do
## catalogo da gondola (z=-6,15) e do legume (x=-5,85) fica
## ATRAS da pintura — produto ali sumia. Entao x/z do
## catalogo manda no lugar da fileira, mas as costas do
## produto encostam na frente pintada (+1 cm) pela
## profundidade real do AABB, e a base pousa na tabua
## pintada. No A (F11, pintura fora) a base fica ~22 cm
## acima da tabua real do interior (1,05): limite conhecido,
## ajustar aqui se o A virar padrao.
const PRODUTO_DIR := "res://assets/produtos/"
const PRODUTO_POUSO := {
    # fileira: [y da base, plano da pintura, eixo do plano]
    "geladeira": [1.25, -10.24, "z"],
    "gondola": [1.27, -5.98, "z"],
    "parede": [1.08, -5.72, "x"],
    # Lista 6 C3: costas da gondola, frente p/ o norte
    "costas": [1.27, -7.12, "z"],
}

var escala_tempo := 1.0  # testes/screenshots aceleram fade/taxi
var espelho_habilitado := true  # --espelho-off p/ medir custo

var _main
var pracinha  # K9: pracinha.gd (main liga apos setup)
var _jogador: CharacterBody3D
var _filho: CharacterBody3D
var _camera: Camera3D
var _estoque_extra := {}  # id novo sem item na rotina -> qtd
var _carrinho := {}  # catalogo id -> quantidade (cestinha)
var _pago := false
var _estado := "casa"  # casa/taxi_chamado/mercado/fora_mercado
var _ocupado := false  # fade em curso (input do main espera)
var _taxi: Node3D
var _taxi_alvo_x := 0.0
var _taxi_chegou := false
var _mercado: Node3D  # ambiente a parte (so existe na ida)
var _npcs_mercado: Array = []  # {no, tocador, papel, timer}
var _produtos_mercado := {}  # K6: id -> Node3D do GLB (filho
                            # do _mercado; some com ele)
var _casa_oculta: Array = []  # [no, visible] p/ restaurar
var _filho_ativo_antes := true
var _gato_ativo_antes := true
var _logica_processava := false
var _ultimo_aviso := ""
var _tempo := 0.0
var _liberar_threaded: Array = []  # dispensou: soltar o preload
# UI compra/caixa + fade
var _camada: CanvasLayer
var _fade: ColorRect
var _painel: PanelContainer
var _ui_titulo: Label
var _ui_imagem: TextureRect
var _ui_imagem_rotulo: Label
var _ui_info: Label
var _ui_qtd: Label
var _btn_menos: Button
var _btn_mais: Button
var _btn_nao: Button
var _btn_sim: Button
var _ui_produto := ""  # id do catalogo aberto ("" = caixa)
var _ui_quantidade := 1
var _ui_modo := ""  # produto/caixa
# espelho (J2)
var _copias := {}  # "espelho:mae"/"espelho:filho" -> copia
var _espelho_fundos := {}  # espelho -> MeshInstance3D


func setup(main) -> void:
    _main = main
    _jogador = main._jogador
    _filho = main._filho
    _camera = main._camera
    for a in OS.get_cmdline_user_args():
        if a == "--espelho-off":
            espelho_habilitado = false
    # K9: placa do taxi agora e a alta na calcada, do modulo
    # pracinha (mesmo pedido_id); nao criar a antiga no muro
    _preparar_espelho()
    _criar_ui()
    # mercado NAO carrega aqui: preload custava +11,2 MB de
    # VRAM permanentes na casa (auditoria de leveza). Lazy:
    # threaded so ao chamar o taxi, CACHE_MODE_IGNORE p/
    # liberar de verdade ao voltar.
    set_process(true)


func estado() -> String:
    return _estado


func ocupado() -> bool:
    return _ocupado


func ui_aberta() -> bool:
    return _painel != null and _painel.visible


func ultimo_aviso() -> String:
    return _ultimo_aviso


func carrinho() -> Dictionary:
    return _carrinho.duplicate()


func total_carrinho() -> float:
    var total := 0.0
    for id in _carrinho:
        total += preco(id) * int(_carrinho[id])
    return snappedf(total, 0.01)


## Catalogo em dicionarios p/ a lista de compras do
## celular (K31, chuva_lista_tempo.gd): id/nome/destino
## sem expor a tabela interna inteira.
func catalogo() -> Array:
    var lista: Array = []
    for item in CATALOGO:
        lista.append({"id": String(item[0]),
            "nome": String(item[1]),
            "destino": String(item[3])})
    return lista


## Marca K31 de um produto: "☐ na lista do celular" /
## "✓ na cestinha" / "" (fora da lista). A lista e
## derivada do estoque no modulo da onda 2.
func _marca_lista(id: String) -> String:
    if _main and _main._logica \
            and _main._logica.has_method("modulo_onda2"):
        var onda2 = _main._logica.modulo_onda2()
        if onda2:
            return onda2.marca_lista(id, _carrinho)
    return ""


func preco(id: String) -> float:
    for item in CATALOGO:
        if item[0] == id:
            return float(item[2])
    return 0.0


func _item_catalogo(id: String) -> Array:
    for item in CATALOGO:
        if item[0] == id:
            return item
    return []


# ---------- dinheiro/estoque/save/tempo (APIs finais) ----------
## Saldo final: logica_dia.saldo, inteiro em dinheiros.
func saldo_disponivel() -> float:
    if _main and _main._logica:
        return float(_main._logica.saldo)
    return 0.0


## Debita do saldo final. Preco placeholder tem centavos e o
## saldo e inteiro: arredonda pro inteiro mais perto (registrado
## no cabecalho; preco jogavel sai do balanceamento).
func debitar(total: float) -> bool:
    if total > saldo_disponivel() + 0.001:
        return false
    if _main and _main._logica:
        _main._logica.saldo -= int(round(total))
        _main._logica._atualizar_celular(true)
    return true


## Quantidade atual do id. Item da rotina: unidades equivalentes
## pelas porcoes (0 se consumida). Id novo: ledger _estoque_extra.
func estoque_quantidade(id: String) -> int:
    var rotina = _main._rotina if _main else null
    if rotina and rotina.tem_item(id):
        if rotina.local_item(id) == "consumida":
            return 0
        var porcoes := int(rotina.item(id).get("porcoes", 0))
        return int(ceil(float(porcoes) / 2.0))
    return int(_estoque_extra.get(id, 0))


## Item comprado entra na despensa/geladeira. Id da rotina repovoa
## o item de verdade (porcoes += 2/unidade; consumida volta pra
## origem na geladeira, crua e visivel — mesmo no do placeholder
## da Fase A, adotado pela rotina). Id novo sem item: ledger.
func estoque_adicionar(id: String, qtd: int,
        destino: String) -> void:
    var rotina = _main._rotina if _main else null
    if rotina == null or not rotina.tem_item(id):
        _estoque_extra[id] = estoque_quantidade(id) + qtd
        return
    var item: Dictionary = rotina.item(id)
    if String(item["local"]) == "consumida":
        var no: Node3D = item["no"]
        var pai: Node = item["origem_pai"]
        if no.get_parent() != pai:
            no.get_parent().remove_child(no)
            pai.add_child(no)
        no.transform = item["origem_transform"]
        no.visible = true
        (item["forma"] as CollisionShape3D).disabled = false
        # Lista 6 C3: despensa volta pra bancada do canto,
        # nao pra geladeira (origem ja e a despensa)
        item["local"] = "bancada" \
            if destino == "despensa" else "geladeira"
        item["estado"] = "crua"
        item["tempo"] = 0.0
        item["comida_id"] = ""
        item["progresso"] = 0.0
        item["porcoes"] = 2 * qtd
    else:
        item["porcoes"] = int(item["porcoes"]) + 2 * qtd
        if String(item["estado"]) == "vazia":
            item["estado"] = "crua"


## Save da campanha (padrao estado_save/aplicar_estado_save):
## roupa do filho + ledger dos ids novos. Porcoes da rotina e
## saldo persistem pelas chaves rotina/logica do save_campanha.
func estado_save() -> Dictionary:
    return {
        "roupa_filho": _filho.roupa_indice() if _filho else 0,
        "estoque_extra": _estoque_extra.duplicate(),
    }


func aplicar_estado_save(dados: Dictionary) -> void:
    _estoque_extra.clear()
    var extra = dados.get("estoque_extra", {})
    if extra is Dictionary:
        for id in extra:
            _estoque_extra[id] = int(extra[id])
    if _filho and dados.has("roupa_filho"):
        _filho.trocar_roupa(int(dados["roupa_filho"]))


## Compatibilidade do fluxo: persistencia de verdade e o save da
## campanha (celular); aqui nao grava arquivo paralelo.
func salvar_gancho() -> bool:
    return true


## Relogio do dia pausa a ida inteira (ver cabecalho). Cobrar
## minutos nao e decisao deste porte.
func tempo_ida_comecou() -> void:
    if _main._logica:
        _logica_processava = _main._logica.is_processing()
        _main._logica.set_process(false)


func tempo_ida_terminou() -> void:
    if _main._logica and _logica_processava:
        _main._logica.set_process(true)
    _logica_processava = false


## Cancela ida/espelho presos (carregar save, novo dia): mercado
## some, casa volta, limites restauram, relogio destrava, UI e
## fade fecham. Nao move a mae — quem chama posiciona (load) ou
## a abertura do dia poe na cama.
func cancelar_ida() -> void:
    if _estado == "casa" and not _ocupado and not ui_aberta():
        return
    if _mercado and is_instance_valid(_mercado):
        _mercado.queue_free()
    _mercado = null
    _npcs_mercado.clear()
    _produtos_mercado.clear()
    if _taxi and is_instance_valid(_taxi):
        _taxi.queue_free()
    _taxi = null
    _mostrar_casa()
    _jogador.limites_mundo = Rect2(-9.35, -6.25, 19.5, 12.7)
    _jogador.fator_velocidade = 1.0
    _jogador.inventario_aberto = false
    _carrinho.clear()
    _pago = false
    _estado = "casa"
    _ocupado = false
    Audio.taxi_carro(false)
    Audio.mercado_burburinho(false)  # nao vaza p/ casa/menu
    if _painel:
        _painel.visible = false
    _ui_modo = ""
    _ui_produto = ""
    if _fade:
        _fade.color.a = 0.0
        _fade.visible = false
    _liberar_threaded = _caminhos_threaded()
    tempo_ida_terminou()


## Esc com painel de compra/caixa aberto fecha o painel (o main
## chama antes de abrir a pausa modal).
func fechar_ui() -> void:
    # Esc so fecha o painel: no caixa, _ui_cancelar e o botao
    # vermelho "Devolver tudo" -- Esc nao pode esvaziar a
    # cestinha sem querer (avaliacao J)
    if ui_aberta():
        _fechar_ui()


# ---------- J1 + K10: trocar a roupa do filho ----------
## K10 (Onda 3): troca SO no quarto e SO quando ele se
## sujou (comer/brincar/gato, modulo brinquedos_roupa).
## Limpo ou fora do quarto nao gira variante: o aviso
## ensina o caminho (colo ate o quarto). A roupa suja
## fica pendente p/ a cesta do K33. Sem o modulo (build
## antiga), volta o comportamento J1 original.
func _brinquedos_roupa():
    if _main and _main._fase_a \
            and _main._fase_a.has_method("brinquedos_roupa"):
        return _main._fase_a.brinquedos_roupa()
    return null


func trocar_roupa_filho() -> String:
    if _filho == null or _filho.dormindo:
        return ""
    var modulo = _brinquedos_roupa()
    if modulo:
        var nome_k10: String = modulo.trocar_roupa_filho()
        if nome_k10 == "":
            return ""
        salvar_gancho()
        roupa_filho_trocou.emit(nome_k10)
        return nome_k10
    var nome: String = _filho.trocar_roupa_proxima()
    var hora := 12.0
    if _main._logica and _main._logica.ativo:
        hora = float(_main._logica.hora_min) / 60.0
    if hora >= 18.0 or hora < 7.0:
        _filho.set_expressao(&"manhoso")
    else:
        _filho.set_expressao(&"feliz")
        if "gesto_feliz" in _filho.lista_animacoes():
            _filho.tocar_animacao(&"gesto_feliz")
    salvar_gancho()
    roupa_filho_trocou.emit(nome)
    _avisar("Roupa do filho: %s" % nome)
    return nome


func prompt_proximidade() -> String:
    if _ocupado or ui_aberta() or _estado != "casa":
        return ""
    if _filho and not _filho.dormindo \
            and _jogador.global_position.distance_to(
                _filho.global_position) < 1.6:
        var modulo = _brinquedos_roupa()
        if modulo:
            if modulo.pode_trocar_roupa():
                return "E — trocar a roupa suja dele " \
                    + "(agora: %s)" % _filho.roupa_atual()
            if modulo.esta_sujo():
                # E aqui so ensina: troca e no quarto
                return "Roupa dele suja — troca só no " \
                    + "quarto (colo até lá)"
            return ""
        return "E — trocar a roupa do filho (agora: %s)" \
            % _filho.roupa_atual()
    return ""


func _avisar(texto: String) -> void:
    _ultimo_aviso = texto
    if _main:
        _main._avisar(texto)


# ---------- J2: espelho por copia espelhada ----------
## Copia espelhada atras do vidro, SEM render target: a copia e
## o modelo duplicado com transform refletido no plano do
## espelho, comprimido p/ caber na profundidade do armario
## (ancora no olho: direcao/tamanho angulares iguais aos da
## imagem virtual) e recortado no retangulo do espelho por
## discard no shader (fragmento fora do retangulo some). Pose
## copiada osso a osso do esqueleto fonte a cada frame ativo;
## expressao pelo uv do atlas e roupa pelos parametros do
## shader fonte, sincronizados. So ativa com o espelho
## (banheiro ou quarto) visivel: camera no comodo,
## personagem perto e, no banheiro, armario fechado
## (G5); fora disso a copia
## some e nao custa draw call nem CPU.
const SHADER_ESPELHO := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx,
    cull_disabled;
uniform int modo = 0;  // 0 cor vertice, 1 textura, 2 roupa mae,
                       // 3 roupa filho
uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform vec2 uv_offset = vec2(0.0);
uniform float uv_escala = 1.0;  // K22: atlas da mae tem 11 celulas
uniform int padrao = 0;
uniform vec3 cor_a : source_color = vec3(0.84, 0.57, 0.17);
uniform vec3 cor_b : source_color = vec3(0.70, 0.45, 0.11);
uniform vec3 cor_meia : source_color = vec3(0.16, 0.10, 0.08);
uniform float base_y = 0.0;
uniform float escala_copia = 1.0;
uniform vec4 rect_espelho = vec4(5.70, 1.09, 6.50, 1.91);
varying vec3 pos_local;
varying vec3 pos_mundo;
void vertex() {
    pos_local = VERTEX;
    pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    if (pos_mundo.x < rect_espelho.x
            || pos_mundo.x > rect_espelho.z
            || pos_mundo.y < rect_espelho.y
            || pos_mundo.y > rect_espelho.w) {
        discard;
    }
    vec3 base = COLOR.rgb;
    vec3 resultado = base;
    if (modo == 1) {
        resultado = texture(textura, UV * vec2(uv_escala, 1.0)
            + uv_offset).rgb;
    } else if (modo == 2 || modo == 3) {
        float fator = 0.72 + 0.48 * max(base.r,
            max(base.g, base.b));
        float altura = (pos_mundo.y - base_y) / max(escala_copia, 0.01);
        bool sueter = distance(base, vec3(0.84, 0.56, 0.17)) < 0.16
            || distance(base, vec3(0.70, 0.45, 0.11)) < 0.16;
        // mesma guarda so-paleta da fonte (filho_npc.gd):
        // altura-mundo falhava em pose e divergia do original
        bool meia = distance(base, vec3(0.09, 0.01, 0.01))
            < (modo == 3 ? 0.08 : 0.10);
        bool bermuda = modo == 3
            && distance(base, vec3(0.07, 0.03, 0.02)) < 0.08;
        if (padrao > 0 && sueter) {
            vec3 pad = cor_a;
            if (padrao == 2) {
                float xadrez = mod(floor(pos_local.x * 14.0)
                    + floor(altura * 14.0), 2.0);
                pad = mix(cor_a, cor_b, xadrez);
            } else if (padrao == 3) {
                float listra = mod(floor(altura * 22.0), 2.0);
                pad = mix(cor_a, cor_b, listra);
            } else if (padrao == 4) {
                vec2 grade = vec2(pos_local.x * 14.0,
                    altura * 14.0);
                vec2 centro = floor(grade) + 0.5;
                float dist = length(grade - centro);
                pad = mix(cor_b, cor_a,
                    smoothstep(0.16, 0.24, dist));
                if (dist < 0.09) {
                    pad = vec3(0.95, 0.75, 0.30);
                }
            } else if (padrao == 5) {
                vec2 grade = vec2(pos_local.x * 18.0,
                    altura * 18.0);
                vec2 centro = floor(grade) + 0.5;
                float dist = length(grade - centro);
                pad = mix(cor_b, cor_a,
                    smoothstep(0.14, 0.20, dist));
            }
            resultado = pad * fator;
        } else if (padrao > 0 && (meia || bermuda)) {
            resultado = cor_meia * (0.8 + 0.4 * base.r);
        }
    }
    ALBEDO = resultado * 0.94;
    ROUGHNESS = 0.85;
}
"""


func _preparar_espelho() -> void:
    # faces viram vidro translucido; fundo escuro atras p/ a
    # copia ler como reflexo e nao como boneco dentro do
    # armario/parede. Banheiro aberto, fundo some e o interior
    # original (gate G5) volta a aparecer.
    var faces := {}
    var pilha: Array = [_main]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            for nome_espelho in ESPELHOS:
                if no.name == ESPELHOS[nome_espelho]["face"]:
                    faces[nome_espelho] = no
        pilha.append_array(no.get_children())
    var vidro := StandardMaterial3D.new()
    vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    vidro.albedo_color = Color(0.72, 0.84, 0.94, 0.22)
    vidro.roughness = 0.08
    vidro.metallic = 0.6
    var fundo_mat := StandardMaterial3D.new()
    fundo_mat.albedo_color = Color(0.16, 0.22, 0.30)
    fundo_mat.roughness = 0.25
    fundo_mat.metallic = 0.4
    for nome_espelho in ESPELHOS:
        var cfg: Dictionary = ESPELHOS[nome_espelho]
        if faces.has(nome_espelho):
            var face: MeshInstance3D = faces[nome_espelho]
            face.set_surface_override_material(0, vidro)
            face.cast_shadow = \
                GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var fundo := MeshInstance3D.new()
        fundo.name = "EspelhoFundoReflexo_" + nome_espelho
        var caixa := BoxMesh.new()
        caixa.size = cfg["fundo_tam"]
        fundo.mesh = caixa
        fundo.material_override = fundo_mat
        fundo.position = cfg["fundo_pos"]
        fundo.layers = 1  # BIT_SEMPRE da G5 (gate e o visible)
        fundo.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        fundo.visible = false
        add_child(fundo)
        _espelho_fundos[nome_espelho] = fundo


## Banheiro so reflete com o armario fechado; o do quarto e
## fixo na parede, sempre "fechado".
func _espelho_fechado(nome_espelho: String) -> bool:
    if nome_espelho != "banheiro":
        return true
    return _main._casa == null \
        or not _main._casa.esta_ligado("banheiro_espelho")


func _criar_copia(nome_espelho: String, chave: String,
        fonte: CharacterBody3D) -> Dictionary:
    var modelo_fonte: Node3D = fonte.modelo
    var raiz: Node3D = modelo_fonte.duplicate()
    raiz.name = "Reflexo_" + nome_espelho + "_" + chave
    # sem AnimationTree/Player proprios: a pose vem do esqueleto
    # fonte osso a osso (sincroniza blend, gesto e expressao)
    var pilha: Array = [raiz]
    var esqueleto: Skeleton3D = null
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationTree or no is AnimationPlayer:
            no.get_parent().remove_child(no)
            no.queue_free()
            continue
        if no is Skeleton3D:
            esqueleto = no
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            mi.layers = 1
            mi.cast_shadow = \
                GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            mi.extra_cull_margin = 2.0
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var original: Material = mi \
                        .get_surface_override_material(s)
                    if original == null:
                        original = mi.mesh.surface_get_material(s)
                    mi.set_surface_override_material(s,
                        _material_reflexo(nome_espelho, chave,
                            original))
        pilha.append_array(no.get_children())
    raiz.visible = false
    add_child(raiz)
    var copia := {"raiz": raiz, "esqueleto": esqueleto,
        "fonte": fonte}
    _copias[nome_espelho + ":" + chave] = copia
    return copia


func _material_reflexo(nome_espelho: String, chave: String,
        original: Material) -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = SHADER_ESPELHO
    var mat := ShaderMaterial.new()
    mat.shader = shader
    var rect: Rect2 = ESPELHOS[nome_espelho]["rect"]
    mat.set_shader_parameter("rect_espelho", Vector4(
        rect.position.x, rect.position.y,
        rect.position.x + rect.size.x,
        rect.position.y + rect.size.y))
    var nome := original.resource_name if original else ""
    if nome == "Rosto_Textura":
        mat.set_shader_parameter("modo", 1)
        if original is BaseMaterial3D \
                and (original as BaseMaterial3D).albedo_texture:
            mat.set_shader_parameter("textura",
                (original as BaseMaterial3D).albedo_texture)
    elif nome == "Roupa":
        mat.set_shader_parameter("modo", 2)
    elif nome == "Corpo":
        mat.set_shader_parameter("modo", 3)
    else:
        mat.set_shader_parameter("modo", 0)
    mat.set_meta("reflexo_chave", chave)
    mat.set_meta("reflexo_surface", nome)
    return mat


func _esqueleto_de(raiz: Node) -> Skeleton3D:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            return no
        pilha.append_array(no.get_children())
    return null


## Sincroniza uma copia: transform refletido+comprimido, pose
## osso a osso, expressao (uv) e roupa (parametros do shader).
func _sincronizar_copia(nome_espelho: String,
        copia: Dictionary) -> void:
    var cfg: Dictionary = ESPELHOS[nome_espelho]
    var centro: Vector3 = cfg["centro"]
    var fonte: CharacterBody3D = copia["fonte"]
    var raiz: Node3D = copia["raiz"]
    var modelo_fonte: Node3D = fonte.modelo
    var plano_z := centro.z
    var virtual := modelo_fonte.global_transform
    virtual.origin.z = 2.0 * plano_z - virtual.origin.z
    var reflexo := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0),
        Vector3(0, 0, -1))
    virtual.basis = reflexo * virtual.basis
    # comprime p/ atras do vidro ancorando no olho: a copia
    # pousa 5 cm atras do plano com o mesmo tamanho angular
    # da imagem virtual (que estaria atras da parede)
    var olho := _camera.global_position
    var alvo_z := plano_z - float(cfg["lado"]) * 0.05
    var denom := virtual.origin.z - olho.z
    var k := 1.0
    if absf(denom) > 0.01:
        k = clampf((alvo_z - olho.z) / denom, 0.2, 1.0)
    var pos := olho + (virtual.origin - olho) * k
    raiz.global_transform = Transform3D(
        virtual.basis.scaled(Vector3.ONE * k), pos)
    # pose osso a osso
    var esq_fonte := _esqueleto_de(modelo_fonte)
    var esq_copia: Skeleton3D = copia["esqueleto"]
    if esq_fonte and esq_copia:
        var n := mini(esq_fonte.get_bone_count(),
            esq_copia.get_bone_count())
        for i in n:
            # rotacao/escala da fonte + posicao de REPOUSO
            # (avaliacao J: o duplicate() congela a posicao da
            # pose do instante da copia e a cabeca flutuava
            # separada do tronco; pose global/local completa
            # tambem separa neste rig -- repouso conecta)
            esq_copia.set_bone_pose_position(i,
                esq_copia.get_bone_rest(i).origin)
            esq_copia.set_bone_pose_rotation(i,
                esq_fonte.get_bone_pose_rotation(i))
            esq_copia.set_bone_pose_scale(i,
                esq_fonte.get_bone_pose_scale(i))
    # expressao + roupa pelos materiais fonte
    var expressao: Node = fonte.get_node_or_null("Expressao")
    var uv := Vector3.ZERO
    var uv_escala := 1.0
    if expressao and expressao.has_method("uv_offset_atual"):
        uv = expressao.uv_offset_atual()
        if expressao.has_method("uv_scale_atual"):
            uv_escala = expressao.uv_scale_atual().x
    var mat_roupa: ShaderMaterial = null
    if fonte.has_method("material_roupa"):
        mat_roupa = fonte.material_roupa()
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for s in mi.mesh.get_surface_count():
                    var mat := mi.get_surface_override_material(s) \
                        as ShaderMaterial
                    if mat == null:
                        continue
                    var surface: String = mat.get_meta(
                        "reflexo_surface", "")
                    mat.set_shader_parameter("base_y", pos.y)
                    mat.set_shader_parameter("escala_copia", k)
                    if surface == "Rosto_Textura":
                        mat.set_shader_parameter("uv_offset",
                            Vector2(uv.x, uv.y))
                        mat.set_shader_parameter("uv_escala",
                            uv_escala)
                    elif surface in ["Roupa", "Corpo"] \
                            and mat_roupa:
                        for param in ["modo", "cor_a", "cor_b",
                                "cor_meia"]:
                            var valor = mat_roupa \
                                .get_shader_parameter(param)
                            if param == "modo":
                                mat.set_shader_parameter("padrao",
                                    int(valor))
                            else:
                                mat.set_shader_parameter(param, valor)
        pilha.append_array(no.get_children())


func _atualizar_espelho() -> void:
    # espelho visivel = camera no comodo dele; com os dois
    # alcancaveis (corredor), so o mais perto da camera
    # reflete -- orcamento de copias igual ao de um espelho so
    var ativo := ""
    var menor_dist := 1e9
    if espelho_habilitado and _estado == "casa" and _camera:
        var cam := _camera.global_position
        for nome_espelho in ESPELHOS:
            var cfg: Dictionary = ESPELHOS[nome_espelho]
            var cam_min: Vector2 = cfg["cam_min"]
            var cam_max: Vector2 = cfg["cam_max"]
            if cam.x < cam_min.x or cam.x > cam_max.x \
                    or cam.z < cam_min.y or cam.z > cam_max.y:
                continue
            var dist := cam.distance_to(cfg["centro"])
            if dist < menor_dist:
                menor_dist = dist
                ativo = nome_espelho
    for nome_espelho in ESPELHOS:
        var fundo: MeshInstance3D = \
            _espelho_fundos.get(nome_espelho)
        if fundo:
            # fundo = superficie do espelho: aparece com a
            # camera no comodo (mesmo sem ninguem refletindo,
            # le como espelho escuro, nao como painel de
            # madeira/armario aberto)
            fundo.visible = nome_espelho == ativo \
                and _espelho_fechado(nome_espelho)
    for nome_espelho in ESPELHOS:
        var cfg: Dictionary = ESPELHOS[nome_espelho]
        var centro: Vector3 = cfg["centro"]
        var lado := float(cfg["lado"])
        for dados in [["mae", _jogador], ["filho", _filho]]:
            var chave: String = dados[0]
            var fonte: CharacterBody3D = dados[1]
            var id_copia: String = nome_espelho + ":" + chave
            if chave == "filho" and not REFLEXO_FILHO_LIGADO:
                # T2.2: filho nao reflete (decisao do Lukas);
                # a copia nunca e criada/desenhada (custo
                # negativo) e, se alguma existir de antes,
                # fica escondida. Mae segue no fluxo normal.
                if _copias.has(id_copia):
                    (_copias[id_copia]["raiz"] as Node3D) \
                        .visible = false
                continue
            if fonte == null:
                continue
            var perto: bool = nome_espelho == ativo \
                and _espelho_fechado(nome_espelho) \
                and (fonte.global_position.z - centro.z) * lado \
                    > 0.15 \
                and Vector2(fonte.global_position.x - centro.x,
                    fonte.global_position.z - centro.z) \
                    .length() < float(cfg["alcance"])
            if chave == "mae" and not _jogador.modelo.visible:
                # 1a pessoa: o modelo some p/ nao tampar a mira,
                # mas o reflexo e justamente o que ela ve
                perto = perto and not _jogador.deitada
            if perto:
                var copia: Dictionary = _copias.get(id_copia, {})
                if copia.is_empty():
                    copia = _criar_copia(nome_espelho, chave,
                        fonte)
                (copia["raiz"] as Node3D).visible = true
                _sincronizar_copia(nome_espelho, copia)
            elif _copias.has(id_copia):
                (_copias[id_copia]["raiz"] as Node3D).visible = \
                    false


## Reflexo da personagem visivel em algum espelho (suite J2).
func espelho_ativo(chave: String) -> bool:
    for nome_espelho in ESPELHOS:
        if espelho_ativo_em(nome_espelho, chave):
            return true
    return false


func espelho_ativo_em(nome_espelho: String, chave: String) -> bool:
    if chave == "filho" and not REFLEXO_FILHO_LIGADO:
        return false  # T2.2: suprimido de proposito
    var id_copia: String = nome_espelho + ":" + chave
    return _copias.has(id_copia) \
        and (_copias[id_copia]["raiz"] as Node3D).visible


# ---------- J3: taxi, mercado, compra, caixa, volta ----------
func _mat(cor: Color, roughness := 0.8) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = roughness
    return m


func _caixa_visual(pai: Node, centro: Vector3, tamanho: Vector3,
        cor: Color, nome := "Caixa") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = nome
    var caixa := BoxMesh.new()
    caixa.size = tamanho
    mi.mesh = caixa
    mi.material_override = _mat(cor)
    mi.position = centro
    mi.layers = 1
    pai.add_child(mi)
    return mi


## Alvo da mira do main (meta pedido_id, camada interativo).
func _alvo(pai: Node, id: String, centro: Vector3,
        tamanho: Vector3) -> StaticBody3D:
    var corpo := StaticBody3D.new()
    corpo.name = "Alvo_" + id.replace(":", "_")
    corpo.collision_layer = 4
    corpo.collision_mask = 0
    corpo.set_meta("pedido_id", id)
    corpo.position = centro
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = tamanho
    forma.shape = caixa
    corpo.add_child(forma)
    pai.add_child(corpo)
    return corpo


func _colisao(pai: Node, centro: Vector3,
        tamanho: Vector3) -> void:
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 1
    corpo.collision_mask = 0
    corpo.position = centro
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = tamanho
    forma.shape = caixa
    corpo.add_child(forma)
    pai.add_child(corpo)


func _rotulo(pai: Node, texto: String, pos: Vector3,
        cor := Color(1, 1, 1), yaw := 0.0) -> Label3D:
    var rotulo := Label3D.new()
    rotulo.text = texto
    rotulo.font_size = 64  # fonte unica (atlas, correcao da I)
    rotulo.pixel_size = 0.0018
    rotulo.modulate = cor
    rotulo.outline_size = 8
    rotulo.outline_modulate = Color(0.05, 0.03, 0.09, 0.9)
    rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    rotulo.position = pos
    rotulo.rotation.y = yaw
    rotulo.layers = 1
    pai.add_child(rotulo)
    return rotulo


func _criar_placa_taxi() -> void:
    var placa := Node3D.new()
    placa.name = "PontoTaxi"
    placa.position = PLACA_TAXI
    add_child(placa)
    _caixa_visual(placa, Vector3(0, 0.75, 0),
        Vector3(0.07, 1.5, 0.07), Color(0.35, 0.35, 0.38), "Poste")
    _caixa_visual(placa, Vector3(0, 1.62, 0),
        Vector3(0.72, 0.42, 0.05), Color(0.98, 0.80, 0.15),
        "PlacaTaxi")
    _rotulo(placa, "TÁXI", Vector3(0, 1.62, -0.05),
        Color(0.08, 0.06, 0.05))
    # K2: alvo era 0,8x1,1x0,4 -- parede invisivel maior que
    # a placa visual (0,72x0,42x0,05) bloqueando o jogador
    # (mascara 7 inclui a layer de mira). Fino como a placa.
    _alvo(placa, "placa_taxi", Vector3(0, 1.3, 0),
        Vector3(0.72, 0.9, 0.18))


## Recurso do mercado sem cache permanente: usa o threaded
## pedido ao chamar o taxi; sem pedido, carrega ignorando o
## cache p/ a VRAM liberar quando o mercado sai de cena.
func _obter_recurso(caminho: String) -> Resource:
    var status := ResourceLoader.load_threaded_get_status(caminho)
    if status == ResourceLoader.THREAD_LOAD_LOADED \
            or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        return ResourceLoader.load_threaded_get(caminho)
    return ResourceLoader.load(caminho, "",
        ResourceLoader.CACHE_MODE_IGNORE)


func _criar_taxi(pos: Vector3) -> Node3D:
    if _taxi and is_instance_valid(_taxi):
        _taxi.queue_free()
    var cena: PackedScene = _obter_recurso(
        "res://assets/mercado/taxi.glb")
    _taxi = cena.instantiate()
    _taxi.name = "Taxi"
    _taxi.position = pos
    add_child(_taxi)
    # vidro sem sombra projetada (MANIFESTO dos assets)
    var pilha: Array = [_taxi]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            mi.layers = 1
            if mi.name == "Taxi_CabineVidro":
                mi.cast_shadow = \
                    GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pilha.append_array(no.get_children())
    _alvo(_taxi, "taxi", Vector3(0, 0.8, 0),
        Vector3(4.4, 1.6, 1.9))
    _colisao(_taxi, Vector3(0, 0.6, 0), Vector3(4.4, 1.2, 1.8))
    return _taxi


func chamar_taxi() -> bool:
    if _estado != "casa" or _ocupado:
        return false
    if _main._visita and _main._visita.ativo():
        _avisar("Tem visita no condomínio — espera ela ir embora "
            + "pra chamar o táxi")
        return false
    if _main._diretor and _main._diretor.rodando():
        return false
    if _main._modal_aberto():
        return false
    if _main._logica and (_main._logica.no_colo()
            or not _main._logica._telefone.is_empty()
            or not _main._logica._escolha.is_empty()
            or not _main._logica._canal.is_empty()):
        _avisar("Resolve o que tá acontecendo em casa antes "
            + "de chamar o táxi")
        return false
    if _main._item_na_mao() != "":
        _avisar("Mãos ocupadas com %s — pouse ou devolva (F) "
            % _main._item_na_mao() + "antes de chamar o táxi")
        return false
    _liberar_threaded.clear()
    for caminho in _caminhos_threaded():
        ResourceLoader.load_threaded_request(caminho, "",
            false, ResourceLoader.CACHE_MODE_IGNORE)
    _estado = "taxi_chamado"
    _taxi_chegou = false
    _taxi_alvo_x = TAXI_RUA.x
    _criar_taxi(Vector3(TAXI_RUA.x - 22.0, 0.0, TAXI_RUA.z))
    Audio.taxi_carro(true)  # carro vindo pela rua (som do Lukas)
    _avisar("Táxi chamado — ele vem pela rua")
    return true


func _caminhos_threaded() -> Array:
    return ["res://assets/mercado/mercado-fachada.glb",
        "res://assets/mercado/mercado-interior.glb",
        "res://assets/mercado/produtos.png"]


func dispensar_taxi() -> bool:
    if _estado != "taxi_chamado":
        return false
    Audio.taxi_carro(false)
    _estado = "casa"
    if _taxi and is_instance_valid(_taxi):
        _taxi.queue_free()
    _taxi = null
    # preload threaded sem get segura a VRAM do mercado em
    # casa (+1,7 MB medido); _process solta quando carregar
    _liberar_threaded = _caminhos_threaded()
    _avisar("Táxi dispensado")
    return true


func taxi_chegou() -> bool:
    return _estado == "taxi_chamado" and _taxi_chegou


## Ambiente a parte: fachada + interior dos assets prontos,
## colisao por caixas, NPCs do elenco G7. So existe durante a
## ida; a casa fica oculta (fora de cena) enquanto isso.
func _construir_mercado() -> void:
    if _mercado and is_instance_valid(_mercado):
        return
    _mercado = Node3D.new()
    _mercado.name = "Mercado"
    _mercado.position = ORIGEM_MERCADO
    add_child(_mercado)
    var fachada: Node3D = _obter_recurso(
        "res://assets/mercado/mercado-fachada.glb").instantiate()
    fachada.name = "Fachada"
    _mercado.add_child(fachada)
    # prototipo P1.2 plano+relevo da fachada (desligado por
    # padrao; F9 alterna A/B, --backdrop-plano nasce ligado)
    var backdrop = BackdropPlano.new()
    backdrop.name = "BackdropPlanoPrototipo"
    _mercado.add_child(backdrop)
    backdrop.setup(fachada)
    var interior: Node3D = _obter_recurso(
        "res://assets/mercado/mercado-interior.glb").instantiate()
    interior.name = "Interior"
    interior.position = INTERIOR_OFFSET
    _mercado.add_child(interior)
    _girar_registradora(interior)
    # fundo pintado + cara de mercado (sequencia 28, Agente A):
    # rua ao redor, interior pintado com preco, A/B no F11 ou
    # --mercado-fundo-off (assets/mercado/mercado_fundo.gd)
    var fundo = MercadoFundo.new()
    fundo.name = "MercadoFundo"
    _mercado.add_child(fundo)
    fundo.setup(_main, interior)
    for raiz in [fachada, interior]:
        var pilha: Array = [raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D:
                var mi := no as MeshInstance3D
                mi.layers = 1
                if mi.name in ["Mercado_PortasVidro",
                        "Mercado_EntradaVidro"]:
                    mi.cast_shadow = GeometryInstance3D \
                        .SHADOW_CASTING_SETTING_OFF
            pilha.append_array(no.get_children())
    # chao da frente/rua do mercado + luzes proprias (a casa e
    # as omni dela estao ocultas; sol continua valendo fora)
    _caixa_visual(_mercado, Vector3(0, -0.03, 5.5),
        Vector3(26.0, 0.06, 7.0), Color(0.62, 0.62, 0.64), "Rua")
    _caixa_visual(_mercado, Vector3(0, -0.02, 3.4),
        Vector3(18.0, 0.05, 1.6), Color(0.78, 0.76, 0.72),
        "Calcada")
    for pos in [Vector3(-4.0, 3.4, -5.5), Vector3(4.0, 3.4, -5.5),
            Vector3(0.0, 3.4, -9.5)]:
        var luz := OmniLight3D.new()
        luz.position = pos
        luz.light_energy = 1.1
        luz.light_color = Color(1.0, 0.96, 0.88)
        luz.omni_range = 9.0
        luz.light_cull_mask = 1
        luz.shadow_enabled = false
        _mercado.add_child(luz)
    _colisao(_mercado, Vector3(0, -0.25, -1.0),
        Vector3(21.0, 0.5, 20.0))
    _colisoes_mercado()
    _alvos_mercado()
    _npcs_do_mercado()


## Ajuste pre-Lista4 (Lukas): a registradora (superficie
## escura do Mercado_Caixa fundido no GLB) gira 180 graus
## em torno do proprio centro -- frente virada pro lado
## norte, onde o operador esta; balcao/frente texturada e
## colisao/alvo do caixa nao mudam. Reconstroi o ArrayMesh
## com as mesmas superficies/materiais (0 tris novos).
func _girar_registradora(interior: Node3D) -> void:
    var caixa := interior.find_child("Mercado_Caixa", true,
        false) as MeshInstance3D
    if caixa == null or caixa.mesh == null:
        return
    var malha := caixa.mesh
    var nova := ArrayMesh.new()
    for i in malha.get_surface_count():
        var arrays := malha.surface_get_arrays(i)
        var mat := malha.surface_get_material(i)
        if mat and String(mat.resource_name).contains(
                "Escuro"):
            var verts: PackedVector3Array = \
                arrays[Mesh.ARRAY_VERTEX]
            # a superficie escura junta esteira (oeste) +
            # registradora (leste, base+tela): gira so a
            # registradora no proprio centro, esteira fica
            var min_x := verts[0].x
            var max_x := verts[0].x
            for v in verts:
                min_x = minf(min_x, v.x)
                max_x = maxf(max_x, v.x)
            var corte := min_x + (max_x - min_x) * 0.7
            var min_v := Vector3(1e9, 0, 1e9)
            var max_v := Vector3(-1e9, 0, -1e9)
            for v in verts:
                if v.x > corte:
                    min_v = min_v.min(v)
                    max_v = max_v.max(v)
            var centro := (min_v + max_v) * 0.5
            var normais: PackedVector3Array = \
                arrays[Mesh.ARRAY_NORMAL]
            var tangentes: PackedFloat32Array = \
                arrays[Mesh.ARRAY_TANGENT]
            for j in verts.size():
                if verts[j].x <= corte:
                    continue
                verts[j] = Vector3(2.0 * centro.x - verts[j].x,
                    verts[j].y, 2.0 * centro.z - verts[j].z)
                if j < normais.size():
                    normais[j] = Vector3(-normais[j].x,
                        normais[j].y, -normais[j].z)
                if tangentes.size() >= (j + 1) * 4:
                    tangentes[j * 4] = -tangentes[j * 4]
                    tangentes[j * 4 + 2] = \
                        -tangentes[j * 4 + 2]
            arrays[Mesh.ARRAY_VERTEX] = verts
            arrays[Mesh.ARRAY_NORMAL] = normais
            if tangentes.size() >= 4:
                arrays[Mesh.ARRAY_TANGENT] = tangentes
        nova.add_surface_from_arrays(
            malha.surface_get_primitive_type(i), arrays)
        nova.surface_set_material(i, mat)
    caixa.mesh = nova


func _colisoes_mercado() -> void:
    var z := INTERIOR_OFFSET.z
    # fachada com vao central da porta (x -1,65..1,65)
    _colisao(_mercado, Vector3(-4.6, 1.6, 0.0),
        Vector3(5.9, 3.2, 0.9))
    _colisao(_mercado, Vector3(4.6, 1.6, 0.0),
        Vector3(5.9, 3.2, 0.9))
    # paredes do interior (entrada pelo vao da fachada)
    _colisao(_mercado, Vector3(-7.15, 1.6, z - 5.0),
        Vector3(0.35, 3.2, 10.4))
    _colisao(_mercado, Vector3(7.15, 1.6, z - 5.0),
        Vector3(0.35, 3.2, 10.4))
    _colisao(_mercado, Vector3(0.0, 1.6, z - 10.15),
        Vector3(14.6, 3.2, 0.35))
    _colisao(_mercado, Vector3(-4.45, 1.6, z - 0.05),
        Vector3(5.6, 3.2, 0.35))
    _colisao(_mercado, Vector3(4.45, 1.6, z - 0.05),
        Vector3(5.6, 3.2, 0.35))
    # porta de vidro FECHADA: sem este bloqueio dava pra sair
    # andando pelo vao sem pagar (avaliacao J); entrar/sair e
    # pelo E na porta, que teleporta dos dois lados
    _colisao(_mercado, Vector3(0.0, 1.6, -0.65),
        Vector3(3.3, 3.2, 1.7))
    # gondolas, prateleiras de parede, geladeiras, caixa, cesta
    _colisao(_mercado, Vector3(-2.75, 0.85, z - 5.25),
        Vector3(3.6, 1.7, 0.75))
    _colisao(_mercado, Vector3(1.25, 0.85, z - 5.25),
        Vector3(3.6, 1.7, 0.75))
    _colisao(_mercado, Vector3(-6.25, 0.85, z - 5.9),
        Vector3(0.75, 1.7, 5.4))
    _colisao(_mercado, Vector3(6.25, 0.85, z - 6.8),
        Vector3(0.75, 1.7, 3.6))
    _colisao(_mercado, Vector3(0.0, 1.15, z - 9.45),
        Vector3(12.2, 2.3, 0.95))
    _colisao(_mercado, Vector3(4.9, 0.58, z - 1.9),
        Vector3(2.75, 1.16, 1.15))
    _colisao(_mercado, Vector3(-5.9, 0.5, z - 1.2),
        Vector3(0.75, 1.0, 0.55))
    # limites do ambiente a parte (nao sai andando pro vazio)
    _colisao(_mercado, Vector3(0.0, 1.6, 8.6),
        Vector3(26.0, 3.2, 0.4))
    _colisao(_mercado, Vector3(-10.5, 1.6, -1.0),
        Vector3(0.4, 3.2, 20.0))
    _colisao(_mercado, Vector3(10.5, 1.6, -1.0),
        Vector3(0.4, 3.2, 20.0))


func _alvos_mercado() -> void:
    _produtos_mercado.clear()
    for item in CATALOGO:
        var id: String = item[0]
        var pos: Vector3 = item[6]
        _alvo(_mercado, "produto:" + id, pos,
            Vector3(0.85, 0.95, 0.55))
        var rotulo_dz := -0.18 if pos.z < -6.8 \
            and pos.z > -9.0 else 0.18
        _rotulo(_mercado, "%s\nR$ %s" % [item[1],
            _preco_texto(float(item[2]))],
            pos + Vector3(0, 0.72, rotulo_dz),
            Color(1.0, 0.95, 0.75))
        _produto_visual(id, pos)
    _alvo(_mercado, "caixa", Vector3(4.9, 1.05, -3.2),
        Vector3(2.6, 1.1, 0.7))
    _rotulo(_mercado, "CAIXA", Vector3(4.9, 2.05, -3.1),
        Color(1.0, 0.85, 0.30))
    _alvo(_mercado, "porta_mercado", Vector3(0, 1.4, -0.6),
        Vector3(3.0, 2.6, 0.8))


## K6: instancia o GLB do produto assentado na prateleira
## (ver PRODUTO_POUSO). Filho do _mercado: a liberacao da
## ida cobre, e CACHE_MODE_IGNORE solta a VRAM ao voltar,
## igual ao interior/fachada. Sem GLB (ou GLB que nao
## carrega), retorna sem produto visual e sem erro — o
## alvo de mira e o rotulo ja estao de pe. Sem colisao nova
## (o alvo ja existe), layer 1 igual aos NPCs, sem sombra
## projetada (orcamento: +1 draw/produto, zero shadow draw).
func _produto_visual(id: String, pos: Vector3) -> void:
    var caminho := PRODUTO_DIR + id + ".glb"
    if not ResourceLoader.exists(caminho):
        return
    var cena := ResourceLoader.load(caminho, "PackedScene",
        ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
    if cena == null:
        return
    var produto := cena.instantiate() as Node3D
    if produto == null:
        return
    produto.name = "Produto_" + id
    # fileira pela posicao do catalogo: fundo = geladeira,
    # parede oeste = legume, resto = gondola central
    var fileira := "gondola"
    if pos.z < -9.0:
        fileira = "geladeira"
    elif pos.x < -5.0:
        fileira = "parede"
    elif pos.z < -6.8:
        fileira = "costas"
    var pouso: Array = PRODUTO_POUSO[fileira]
    var base_y := float(pouso[0])
    # costas encostadas na pintura; nas costas da gondola
    # o produto fica ao norte do plano (frente -Z)
    var plano := float(pouso[1]) + 0.01 \
        if fileira != "costas" else float(pouso[1]) - 0.01
    # frente +Z do contrato; parede oeste frente +X (yaw
    # 90), costas da gondola frente -Z (yaw 180)
    var yaw := PI / 2.0 if fileira == "parede" \
        else PI if fileira == "costas" else 0.0
    var caixa := _aabb_local(produto)
    var profundidade := caixa.size.z \
        if caixa.size.z > 0.001 else 0.12
    var centro := Vector3(pos.x, base_y, pos.z)
    if String(pouso[2]) == "z":
        centro.z = plano - profundidade / 2.0 \
            if fileira == "costas" \
            else plano + profundidade / 2.0
    else:
        centro.x = plano + profundidade / 2.0
    # posicao a partir do AABB real: centro x/z no lugar
    # pedido e fundo do AABB exatamente na tabua, mesmo se
    # a origem do GLB fugir um pouco do contrato
    var giro := Basis(Vector3.UP, yaw)
    var centro_aabb := caixa.position + caixa.size / 2.0
    produto.rotation.y = yaw
    produto.position = centro \
        - giro * Vector3(centro_aabb.x, 0.0, centro_aabb.z)
    produto.position.y = base_y - caixa.position.y
    var pilha: Array = [produto]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            mi.layers = 1
            mi.cast_shadow = GeometryInstance3D \
                .SHADOW_CASTING_SETTING_OFF
        pilha.append_array(no.get_children())
    _mercado.add_child(produto)
    _produtos_mercado[id] = produto


## AABB de todas as malhas no espaco local da raiz (antes de
## entrar em cena). Vazio se nao houver malha.
func _aabb_local(raiz: Node3D) -> AABB:
    var resultado := AABB()
    var tem := false
    var pilha: Array = [[raiz, Transform3D.IDENTITY]]
    while not pilha.is_empty():
        var dados: Array = pilha.pop_back()
        var no: Node = dados[0]
        var transf: Transform3D = dados[1]
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                var caixa: AABB = transf * mi.get_aabb()
                resultado = caixa if not tem \
                    else resultado.merge(caixa)
                tem = true
        for filho in no.get_children():
            var local := Transform3D.IDENTITY
            if filho is Node3D:
                local = (filho as Node3D).transform
            pilha.append([filho, transf * local])
    return resultado


## K6: pagou no caixa, o produto sai da prateleira (foi pra
## sacola). So apos pagar: devolver tudo no caixa nao
## esconde nada, e produto pago ja nao abre painel
## (abrir_produto recusa com _pago), entao a mira nao
## aponta pra um vazio compravel.
func _esconder_produtos_comprados() -> void:
    for id in _carrinho:
        var produto = _produtos_mercado.get(id)
        if produto and is_instance_valid(produto):
            (produto as Node3D).visible = false


func _preco_texto(valor: float) -> String:
    return ("%.2f" % valor).replace(".", ",")


## NPCs de ambiente do elenco existente (G7): clientes cheios
## nas gondolas/geladeiras (idle/conversa), operador SENTADO e
## empacotador EM PE no caixa. Biblioteca compartilhada via
## visita_evento.preparar_npc.
func _npcs_do_mercado() -> void:
    _npcs_mercado.clear()
    var elenco := [
        # [id, pos local, alvo do olhar, papel]
        ["visita_f1", Vector3(-2.75, 0, -5.35),
            Vector3(-2.75, 0, -7.0), "cliente"],
        ["visita_m1", Vector3(1.25, 0, -7.65),
            Vector3(1.25, 0, -6.0), "cliente"],
        ["visita_f2", Vector3(-5.35, 0, -6.2),
            Vector3(-7.0, 0, -6.2), "cliente"],
        ["visita_m2", Vector3(5.35, 0, -8.0),
            Vector3(7.0, 0, -8.0), "cliente"],
        # Ajuste pre-Lista4 (Lukas): operador sentado de
        # costas pra parede (sul/entrada), olhando p/ dentro
        # do mercado (-Z); registradora invertida junto
        # (_girar_registradora), fluxo do caixa intacto
        ["faztudo_m", Vector3(5.6, 0, -4.05),
            Vector3(5.6, 0, -6.0), "operador"],
        ["visita_m2", Vector3(3.85, 0, -2.35),
            Vector3(4.9, 0, -3.2), "empacotador"],
    ]
    # banquinho do operador atras do balcao
    _caixa_visual(_mercado, Vector3(5.6, 0.24, -4.05),
        Vector3(0.46, 0.48, 0.46), Color(0.45, 0.32, 0.22),
        "BancoOperador")
    for i in elenco.size():
        var dados: Array = elenco[i]
        var id: String = dados[0]
        var cena: PackedScene = load(
            "res://assets/npcs/" + id + ".glb")
        if cena == null:
            continue
        var npc: Node3D = cena.instantiate()
        npc.name = "MercadoNPC_" + String(dados[3]) + "_" + str(i)
        npc.position = dados[1]
        var olhar: Vector3 = dados[2]
        var d := olhar - (dados[1] as Vector3)
        npc.rotation.y = atan2(d.x, d.z)  # frente +Z do elenco
        _mercado.add_child(npc)
        var pilha: Array = [npc]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D:
                (no as MeshInstance3D).layers = 1
            pilha.append_array(no.get_children())
        var tocador: AnimationPlayer = null
        if _main._visita:
            tocador = _main._visita.preparar_npc(npc, id)
        var papel: String = dados[3]
        if tocador:
            if papel == "operador":
                # sentado atras do balcao (contato do sentar do
                # elenco: 0,285 x altura/1,60; banco a 0,48)
                npc.position.y = 0.48 - 0.285 * 1.72 / 1.60
                _tocar_npc(tocador, &"sentar")
            elif papel == "empacotador":
                _tocar_npc(tocador, &"conversa")
            else:
                _tocar_npc(tocador,
                    &"conversa" if i % 2 == 0 else &"idle_visita")
        _npcs_mercado.append({"no": npc, "tocador": tocador,
            "papel": papel, "id": id,
            "timer": 4.0 + float(i) * 1.7})


func _tocar_npc(tocador: AnimationPlayer, nome: StringName) -> void:
    if tocador == null or not tocador.has_animation(nome):
        return
    tocador.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
    tocador.speed_scale = 1.0
    tocador.play(nome, 0.25)


func _ocultar_casa() -> void:
    _casa_oculta.clear()
    for filho in _main.get_children():
        if filho == _jogador or filho == self:
            continue
        if filho is CanvasLayer or filho is WorldEnvironment \
                or filho is DirectionalLight3D:
            continue
        if filho is Node3D:
            _casa_oculta.append([filho, filho.visible])
            filho.visible = false
    _filho_ativo_antes = _filho.ativo
    _filho.definir_ativo(false)
    if _main._gato:
        _gato_ativo_antes = _main._gato.ativo \
            if "ativo" in _main._gato else true
        if _main._gato.has_method("definir_ativo"):
            _main._gato.definir_ativo(false)


func _mostrar_casa() -> void:
    for dados in _casa_oculta:
        if is_instance_valid(dados[0]):
            (dados[0] as Node3D).visible = bool(dados[1])
    _casa_oculta.clear()
    _filho.definir_ativo(_filho_ativo_antes)
    if _main._gato and _main._gato.has_method("definir_ativo"):
        _main._gato.definir_ativo(_gato_ativo_antes)


func _fade_para(alpha: float) -> void:
    # visivel so durante o fade: alpha 0 em tela cheia era
    # overdraw + 1 draw permanentes (avaliacao J, leveza)
    _fade.visible = true
    var tween := create_tween()
    tween.tween_property(_fade, "color:a", alpha,
        0.55 / escala_tempo)
    await tween.finished
    if alpha <= 0.0:
        _fade.visible = false


## Mae entra no taxi (rua ou frente do mercado): fade, troca de
## ambiente, fade de volta. O mesmo taxi espera do outro lado.
func entrar_taxi() -> bool:
    if _ocupado or ui_aberta():
        return false
    if _estado == "taxi_chamado" and _taxi_chegou:
        _ocupado = true
        Audio.taxi_carro(true)  # partida da rua
        _ir_ao_mercado()
        return true
    if _estado == "fora_mercado":
        _ocupado = true
        Audio.taxi_carro(true)  # partida da frente do mercado
        _voltar_para_casa()
        return true
    return false


func _ir_ao_mercado() -> void:
    tempo_ida_comecou()
    if _main._fase_a:
        _main._fase_a.definir_celular_visivel(false)
    _jogador.fator_velocidade = 0.0
    await _fade_para(1.0)
    _construir_mercado()
    _ocultar_casa()
    _carrinho.clear()
    _pago = false
    # mesmo carro, agora na frente do mercado
    _taxi.position = ORIGEM_MERCADO + Vector3(4.6, 0.0, 5.6)
    _taxi.rotation.y = 0.0
    # Lista 6 C1: rua do centro comercial inteira andavel
    # (fachadas de x -22,65 a +31,3; proposta reversivel)
    _jogador.limites_mundo = Rect2(ORIGEM_MERCADO.x - 24.0,
        ORIGEM_MERCADO.z - 11.8, 57.0, 20.0)
    _jogador.ir_para(ORIGEM_MERCADO + Vector3(0.0, 0.05, 4.6),
        ORIGEM_MERCADO + Vector3(0.0, 1.6, 0.0))
    _estado = "fora_mercado"
    await _fade_para(0.0)
    _jogador.fator_velocidade = 1.0
    _ocupado = false
    Audio.taxi_carro(false)
    Audio.taxi_buzina()  # chegou na frente do mercado (1x)
    _avisar("Mercadão 2 Irmãos — E na porta entra; "
            + "o resto da rua é fachada fechada")
    mercado_entrou.emit()


func _voltar_para_casa() -> void:
    _jogador.fator_velocidade = 0.0
    Audio.mercado_burburinho(false)
    await _fade_para(1.0)
    var compras := _carrinho.duplicate() if _pago else {}
    if _mercado and is_instance_valid(_mercado):
        _mercado.queue_free()
    _mercado = null
    _npcs_mercado.clear()
    _produtos_mercado.clear()
    _mostrar_casa()
    _jogador.limites_mundo = Rect2(-9.35, -6.25, 19.5, 12.7)
    # entrada de casa, com os itens ja guardados + aviso
    _jogador.ir_para(Vector3(-0.85, 0.05, -1.05),
        Vector3(0.6, 1.2, -1.05))
    _taxi.position = TAXI_RUA
    _taxi.rotation.y = 0.0
    _estado = "casa"
    _carrinho.clear()
    _pago = false
    tempo_ida_terminou()
    await _fade_para(0.0)
    _jogador.fator_velocidade = 1.0
    _ocupado = false
    if compras.is_empty():
        _avisar("Voltou pra casa sem compras — táxi dispensado")
    else:
        var partes: Array = []
        for id in compras:
            var item := _item_catalogo(id)
            estoque_adicionar(String(item[4]), int(compras[id]),
                String(item[3]))
            partes.append("%dx %s (%s)" % [int(compras[id]),
                String(item[1]).to_lower(),
                "geladeira" if item[3] == "geladeira"
                else "despensa"])
        salvar_gancho()
        _avisar("Compras guardadas: " + ", ".join(partes))
    # o taxi vai embora pela rua e some
    _estado = "taxi_indo"
    _taxi_alvo_x = TAXI_RUA.x + 26.0
    Audio.taxi_carro(true)  # partida na rua de casa
    mercado_saiu.emit(compras)


## Porta do mercado: entrar/sair. Sair com cestinha sem pagar
## recusa gentil (passa no caixa ou devolve); sem compras sai
## livre (cancelar/voltar sem comprar funciona).
func alternar_porta_mercado() -> bool:
    if _estado == "fora_mercado":
        _estado = "mercado"
        Audio.mercado_burburinho(true)  # ambiente dentro do Mercadao
        _jogador.ir_para(ORIGEM_MERCADO + Vector3(0.0, 0.05, -2.6),
            ORIGEM_MERCADO + Vector3(0.0, 1.3, -8.0))
        _avisar("Mercadão 2 Irmãos — E num produto pra escolher; "
            + "caixa à direita")
        return true
    if _estado == "mercado":
        if not _carrinho.is_empty() and not _pago:
            _avisar("Antes de sair, passa no caixa — ou devolve "
                + "os itens da cestinha no caixa")
            return false
        _estado = "fora_mercado"
        Audio.mercado_burburinho(false)  # saiu: burburinho para
        _jogador.ir_para(ORIGEM_MERCADO + Vector3(0.0, 0.05, 3.2),
            ORIGEM_MERCADO + Vector3(4.6, 1.0, 5.6))
        _avisar("O mesmo táxi esperando — E nele pra voltar")
        return true
    return false


# ---------- UI de compra/caixa ----------
## Imagem do produto: celula do atlas dos assets quando existe
## (leite/arroz/feijao), senao embalagem gerada na cor do item
## com rotulo (placeholder honesto, zero arquivo novo).
func _imagem_produto(item: Array) -> Texture2D:
    if item[7] != null:
        var atlas := AtlasTexture.new()
        atlas.atlas = _obter_recurso(
            "res://assets/mercado/produtos.png")
        atlas.region = item[7]
        return atlas
    var img := Image.create(128, 192, false, Image.FORMAT_RGBA8)
    img.fill(item[5])
    img.fill_rect(Rect2i(0, 0, 128, 26),
        (item[5] as Color).darkened(0.25))
    img.fill_rect(Rect2i(24, 52, 80, 80), Color(0.97, 0.97, 0.95))
    img.fill_rect(Rect2i(14, 160, 100, 12), Color(0.97, 0.97, 0.95))
    return ImageTexture.create_from_image(img)


func _criar_ui() -> void:
    _camada = CanvasLayer.new()
    _camada.name = "PedidosFilhasUI"
    _camada.layer = 15
    add_child(_camada)
    _painel = PanelContainer.new()
    _painel.set_anchors_preset(Control.PRESET_CENTER)
    _painel.position = Vector2(-210, -240)
    _painel.size = Vector2(420, 480)
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.07, 0.05, 0.13, 0.96)
    estilo.border_color = Color(0.62, 0.35, 0.95)
    estilo.set_border_width_all(2)
    estilo.set_corner_radius_all(14)
    estilo.set_content_margin_all(18)
    _painel.add_theme_stylebox_override("panel", estilo)
    _camada.add_child(_painel)
    var coluna := VBoxContainer.new()
    coluna.add_theme_constant_override("separation", 10)
    _painel.add_child(coluna)
    _ui_titulo = Label.new()
    _ui_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ui_titulo.add_theme_font_size_override("font_size", 30)
    coluna.add_child(_ui_titulo)
    var moldura := CenterContainer.new()
    coluna.add_child(moldura)
    _ui_imagem = TextureRect.new()
    _ui_imagem.custom_minimum_size = Vector2(150, 190)
    _ui_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _ui_imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    moldura.add_child(_ui_imagem)
    _ui_imagem_rotulo = Label.new()
    _ui_imagem_rotulo.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _ui_imagem_rotulo.add_theme_font_size_override("font_size", 20)
    coluna.add_child(_ui_imagem_rotulo)
    _ui_info = Label.new()
    _ui_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ui_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _ui_info.add_theme_font_size_override("font_size", 19)
    coluna.add_child(_ui_info)
    var linha_qtd := HBoxContainer.new()
    linha_qtd.alignment = BoxContainer.ALIGNMENT_CENTER
    linha_qtd.add_theme_constant_override("separation", 14)
    coluna.add_child(linha_qtd)
    _btn_menos = Button.new()
    _btn_menos.text = "−"
    _btn_menos.custom_minimum_size = Vector2(56, 48)
    _btn_menos.add_theme_font_size_override("font_size", 28)
    _btn_menos.pressed.connect(func() -> void:
        _ui_quantidade = maxi(1, _ui_quantidade - 1)
        _atualizar_ui())
    linha_qtd.add_child(_btn_menos)
    _ui_qtd = Label.new()
    _ui_qtd.add_theme_font_size_override("font_size", 30)
    linha_qtd.add_child(_ui_qtd)
    _btn_mais = Button.new()
    _btn_mais.text = "+"
    _btn_mais.custom_minimum_size = Vector2(56, 48)
    _btn_mais.add_theme_font_size_override("font_size", 28)
    _btn_mais.pressed.connect(func() -> void:
        _ui_quantidade = mini(9, _ui_quantidade + 1)
        _atualizar_ui())
    linha_qtd.add_child(_btn_mais)
    var linha_botoes := HBoxContainer.new()
    linha_botoes.add_theme_constant_override("separation", 14)
    coluna.add_child(linha_botoes)
    _btn_nao = Button.new()
    _btn_nao.text = "✕ Não"
    _btn_nao.custom_minimum_size = Vector2(170, 56)
    _btn_nao.add_theme_font_size_override("font_size", 24)
    _btn_nao.add_theme_stylebox_override("normal",
        _estilo_botao(Color(0.78, 0.18, 0.20)))
    _btn_nao.pressed.connect(_ui_cancelar)
    linha_botoes.add_child(_btn_nao)
    _btn_sim = Button.new()
    _btn_sim.text = "✓ Sim"
    _btn_sim.custom_minimum_size = Vector2(170, 56)
    _btn_sim.add_theme_font_size_override("font_size", 24)
    _btn_sim.add_theme_stylebox_override("normal",
        _estilo_botao(Color(0.20, 0.68, 0.32)))
    _btn_sim.add_theme_stylebox_override("disabled",
        _estilo_botao(Color(0.32, 0.36, 0.34)))
    _btn_sim.pressed.connect(_ui_confirmar)
    linha_botoes.add_child(_btn_sim)
    _painel.visible = false
    _fade = ColorRect.new()
    _fade.name = "FadeTaxi"
    _fade.color = Color(0.03, 0.02, 0.06, 0.0)
    _fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _fade.visible = false
    _camada.add_child(_fade)


func _estilo_botao(cor: Color) -> StyleBoxFlat:
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = cor
    estilo.set_corner_radius_all(12)
    estilo.set_content_margin_all(10)
    return estilo


func abrir_produto(id: String) -> bool:
    if _estado != "mercado" or _pago:
        return false
    var item := _item_catalogo(id)
    if item.is_empty():
        return false
    _ui_modo = "produto"
    _ui_produto = id
    _ui_quantidade = 1
    _ui_titulo.text = String(item[1])
    _ui_imagem.texture = _imagem_produto(item)
    _ui_imagem_rotulo.text = String(item[1])
    _painel.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _jogador.inventario_aberto = true
    _atualizar_ui()
    return true


func abrir_caixa() -> bool:
    if _estado != "mercado":
        return false
    # passar a compra no caixa (cooldown: reabrir nao repete)
    if not _carrinho.is_empty() and not _pago:
        Audio.efeito_cooldown("mercado_passando_compra", 4.0)
    _ui_modo = "caixa"
    _ui_produto = ""
    _ui_titulo.text = "Caixa — Mercadão 2 Irmãos"
    _ui_imagem.texture = _imagem_produto(_item_catalogo("leite"))
    _ui_imagem_rotulo.text = "cestinha"
    _painel.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _jogador.inventario_aberto = true
    _atualizar_ui()
    return true


func _fechar_ui() -> void:
    _painel.visible = false
    _ui_modo = ""
    _ui_produto = ""
    # solta o atlas produtos.png: segurado aqui, a VRAM dele
    # ficava retida em casa depois da volta (avaliacao J)
    _ui_imagem.texture = null
    _jogador.inventario_aberto = false
    var em_teste := false
    for a in OS.get_cmdline_user_args():
        em_teste = em_teste or a.begins_with("--teste") \
            or a.begins_with("--validar") \
            or a.begins_with("--screenshot") \
            or a.begins_with("--medir")
    if not em_teste and not _main._modal_aberto():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _atualizar_ui() -> void:
    var saldo := saldo_disponivel()
    if _ui_modo == "produto":
        var item := _item_catalogo(_ui_produto)
        var unitario := float(item[2])
        var subtotal := unitario * _ui_quantidade
        var total := total_carrinho() + subtotal
        _ui_qtd.text = str(_ui_quantidade)
        _btn_menos.visible = true
        _btn_mais.visible = true
        _ui_qtd.visible = true
        _btn_sim.text = "✓ Sim, põe na cestinha"
        _btn_nao.text = "✕ Não"
        var sem_saldo := total > saldo + 0.001
        _btn_sim.disabled = sem_saldo
        var info := "R$ %s cada · %d = R$ %s\n" % [
            _preco_texto(unitario), _ui_quantidade,
            _preco_texto(subtotal)]
        info += "Cestinha: R$ %s · Saldo: R$ %s" % [
            _preco_texto(total), _preco_texto(saldo)]
        if sem_saldo:
            info += "\nSem saldo pra isso agora — tira um item " \
                + "ou volta outro dia."
        var marca := _marca_lista(_ui_produto)
        if marca != "":
            info += "\nLista do celular: " + marca
        _ui_info.text = info
    elif _ui_modo == "caixa":
        _btn_menos.visible = false
        _btn_mais.visible = false
        _ui_qtd.visible = false
        if _pago:
            _ui_info.text = ("Já pagou: R$ %s. Pode sair — "
                + "o táxi tá esperando lá fora.") \
                % _preco_texto(total_carrinho())
            _btn_sim.text = "✓ Fechar"
            _btn_sim.disabled = false
            _btn_nao.text = "✕ Voltar"
        elif _carrinho.is_empty():
            _ui_info.text = "Cestinha vazia. Escolhe um " \
                + "produto na prateleira ou sai sem comprar."
            _btn_sim.text = "✓ Fechar"
            _btn_sim.disabled = false
            _btn_nao.text = "✕ Voltar"
        else:
            var linhas: Array = []
            for id in _carrinho:
                var item := _item_catalogo(id)
                linhas.append("%dx %s — R$ %s" % [
                    int(_carrinho[id]), String(item[1]),
                    _preco_texto(float(item[2])
                        * int(_carrinho[id]))])
            var total := total_carrinho()
            var sem_saldo := total > saldo + 0.001
            var info_caixa := "\n".join(linhas)
            if _main and _main._logica \
                    and _main._logica.has_method(
                        "modulo_onda2"):
                var onda2 = _main._logica.modulo_onda2()
                if onda2:
                    var resumo: String = onda2 \
                        .texto_lista_mercado(_carrinho)
                    if resumo != "":
                        info_caixa += "\n" + resumo
            info_caixa += "\nTotal: R$ %s · Saldo: R$ %s" % [
                _preco_texto(total), _preco_texto(saldo)]
            if sem_saldo:
                info_caixa += "\nSem saldo pra pagar tudo — " \
                    + "devolve algum item com o botão vermelho."
            _ui_info.text = info_caixa
            _btn_sim.text = "✓ Sim, pagar"
            _btn_sim.disabled = sem_saldo
            _btn_nao.text = "✕ Devolver tudo"


func _ui_confirmar() -> void:
    if _ui_modo == "produto":
        var total := total_carrinho() \
            + preco(_ui_produto) * _ui_quantidade
        if total > saldo_disponivel() + 0.001:
            _atualizar_ui()  # verde bloqueado + aviso gentil
            return
        _carrinho[_ui_produto] = int(_carrinho.get(_ui_produto, 0)) \
            + _ui_quantidade
        var item := _item_catalogo(_ui_produto)
        _avisar("Na cestinha: %dx %s (total R$ %s)" % [
            _ui_quantidade, String(item[1]).to_lower(),
            _preco_texto(total_carrinho())])
        _fechar_ui()
    elif _ui_modo == "caixa":
        if _pago or _carrinho.is_empty():
            _fechar_ui()
            return
        var total := total_carrinho()
        if not debitar(total):
            _atualizar_ui()
            return
        _pago = true
        _esconder_produtos_comprados()  # K6: saiu da prateleira
        Audio.efeito("caixa_registradora")  # pagamento confirmado
        _avisar("Pagou R$ %s no caixa — saldo R$ %s" % [
            _preco_texto(total),
            _preco_texto(saldo_disponivel())])
        _fechar_ui()


func _ui_cancelar() -> void:
    if _ui_modo == "caixa" and not _pago \
            and not _carrinho.is_empty():
        _carrinho.clear()
        _avisar("Devolveu tudo — cestinha vazia")
    _fechar_ui()


# ---------- mira/prompt/E (main liga aqui) ----------
func prompt(id: String) -> String:
    if id.begins_with("pracinha:") and pracinha:
        return pracinha.prompt(id.trim_prefix("pracinha:"))
    if _ocupado:
        return ""
    if ui_aberta():
        return "Escolhe no painel — verde sim, vermelho não"
    match id:
        "placa_taxi":
            if _estado == "casa":
                return "E — chamar táxi pro Mercadão 2 Irmãos"
            if _estado == "taxi_chamado":
                # taxi para na rua atras do muro sul (invisivel
                # da area comum): entrar e pela placa mesmo
                return "E — entrar no táxi (esperando na rua)" \
                    if _taxi_chegou else \
                    "Táxi a caminho pela rua · E de novo dispensa"
        "taxi":
            if _estado == "taxi_chamado":
                return "E — entrar no táxi" if _taxi_chegou \
                    else "O táxi ainda tá chegando…"
            if _estado == "fora_mercado":
                return "E — entrar no táxi e voltar pra casa"
        "porta_mercado":
            if _estado == "fora_mercado":
                return "E — entrar no Mercadão 2 Irmãos"
            if _estado == "mercado":
                if not _carrinho.is_empty() and not _pago:
                    return "Passa no caixa antes de sair"
                return "E — sair do mercado"
        "caixa":
            if _estado == "mercado":
                return "E — passar no caixa (cestinha R$ %s)" \
                    % _preco_texto(total_carrinho())
    if id.begins_with("produto:") and _estado == "mercado":
        var item := _item_catalogo(id.trim_prefix("produto:"))
        if not item.is_empty():
            var marca := _marca_lista(
                id.trim_prefix("produto:"))
            return "E — %s · R$ %s%s" % [String(item[1]),
                _preco_texto(float(item[2])),
                " · " + marca if marca != "" else ""]
    return ""


func interagir(id: String) -> bool:
    if id.begins_with("pracinha:") and pracinha:
        return bool(pracinha.interagir(
            id.trim_prefix("pracinha:")).get("ok", false))
    if _ocupado or ui_aberta():
        return false
    match id:
        "placa_taxi":
            if _estado == "casa":
                return chamar_taxi()
            if _estado == "taxi_chamado":
                return entrar_taxi() if _taxi_chegou \
                    else dispensar_taxi()
        "taxi":
            return entrar_taxi()
        "porta_mercado":
            return alternar_porta_mercado()
        "caixa":
            return abrir_caixa()
    if id.begins_with("produto:"):
        return abrir_produto(id.trim_prefix("produto:"))
    return false


func _unhandled_input(event: InputEvent) -> void:
    if ui_aberta() and event.is_action_pressed("ui_cancel"):
        # Esc so fecha o painel (ver fechar_ui)
        _fechar_ui()
        get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
    _tempo += delta
    _atualizar_espelho()
    if not _liberar_threaded.is_empty():
        var restantes: Array = []
        for caminho in _liberar_threaded:
            var status := ResourceLoader \
                .load_threaded_get_status(caminho)
            if status == ResourceLoader.THREAD_LOAD_LOADED:
                ResourceLoader.load_threaded_get(caminho)
            elif status == ResourceLoader \
                    .THREAD_LOAD_IN_PROGRESS:
                restantes.append(caminho)
        _liberar_threaded = restantes
    # taxi andando na rua (chegando ou indo embora)
    if _taxi and is_instance_valid(_taxi) \
            and _estado in ["taxi_chamado", "taxi_indo"]:
        var velocidade := 7.0 * escala_tempo
        var dx := _taxi_alvo_x - _taxi.position.x
        if absf(dx) < 0.08:
            _taxi.position.x = _taxi_alvo_x
            if _estado == "taxi_chamado" and not _taxi_chegou:
                _taxi_chegou = true
                Audio.taxi_carro(false)
                Audio.taxi_buzina()  # chegou na rua (1x, sem spam)
                _avisar("O táxi chegou na rua — E na placa "
                    + "pra entrar")
            elif _estado == "taxi_indo":
                _taxi.queue_free()
                _taxi = null
                _estado = "casa"
                Audio.taxi_carro(false)
        else:
            _taxi.position.x += clampf(dx,
                -velocidade * delta, velocidade * delta)
    # NPCs do mercado alternam idle/conversa (operador sentado
    # e empacotador em pe ficam no papel deles)
    if _estado in ["mercado", "fora_mercado"]:
        for npc in _npcs_mercado:
            if npc["papel"] != "cliente":
                continue
            npc["timer"] = float(npc["timer"]) - delta
            if float(npc["timer"]) <= 0.0:
                npc["timer"] = randf_range(5.0, 9.0)
                var tocador: AnimationPlayer = npc["tocador"]
                if tocador:
                    _tocar_npc(tocador, &"idle_visita"
                        if tocador.current_animation == &"conversa"
                        else &"conversa")


# ---------- vistas de screenshot/medicao ----------
func preparar_vista(vista: String) -> void:
    for hud in [_main._ajuda, _main._legenda, _main._titulo]:
        if hud:
            hud.visible = false
    if _main._fase_a:
        _main._fase_a.definir_celular_visivel(false)
    _jogador.definir_visao(false, true)
    var variantes := {"fase_j_roupa_azul": 1,
        "fase_j_roupa_xadrez": 2, "fase_j_roupa_listrado": 3,
        "fase_j_roupa_bolinhas": 4, "fase_j_roupa_roxo": 5}
    if variantes.has(vista):
        _filho.trocar_roupa(variantes[vista])
        vista = "fase_j_roupa_filho"
    match vista:
        "fase_j_roupa_filho":
            _main._alternar_porta("entrada")
            _filho.ir_para_ponto(Vector2(2.30, 1.55),
                Vector2(2.30, 3.10))
            _filho.set_expressao(&"feliz")
            _filho.congelar_acao(&"gesto_feliz", 0.8)
            _jogador.ir_para(Vector3(2.30, 0.05, -3.05),
                Vector3(2.30, 0.75, -1.55))
        "fase_j_espelho":
            _main._alternar_porta("banheiro")
            _jogador.ir_para(Vector3(5.88, 0.05, -1.25),
                Vector3(6.10, 1.40, -0.21))
            _filho.ir_para_ponto(Vector2(6.38, 1.10),
                Vector2(6.38, 0.20))
            _filho.set_expressao(&"feliz")
            _jogador.set_expressao(&"feliz")
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            _filho.get_node("Expressao") \
                .definir_piscar_ativo(false)
        "fase_j_espelho_quarto":
            # espelho de corpo inteiro do quarto: mae de frente
            # (1a pessoa, reflexo e o que ela ve) + filho ao lado
            if not _main._portas["quarto_principal"]["aberta"]:
                _main._alternar_porta("quarto_principal")
            _jogador.ir_para(Vector3(6.05, 0.05, -4.50),
                Vector3(6.05, 1.20, -5.90))
            _filho.ir_para_ponto(Vector2(6.62, 4.95),
                Vector2(6.62, 5.90))
            _filho.set_expressao(&"feliz")
            _jogador.set_expressao(&"feliz")
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            _filho.get_node("Expressao") \
                .definir_piscar_ativo(false)
        "t21_banheiro_filho_eixo", \
        "t21_banheiro_dois_rotina", \
        "t21_quarto_filho_eixo", "t21_quarto_dois_3a":
            # T2.1 auditoria fotografica do reflexo do filho:
            # posicoes reais de jogo, sem corrigir nada (o
            # significado e decisao T2.2 do Lukas)
            _filho.set_expressao(&"feliz")
            _jogador.set_expressao(&"feliz")
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            _filho.get_node("Expressao") \
                .definir_piscar_ativo(false)
            match vista:
                "t21_banheiro_filho_eixo":
                    _main._alternar_porta("banheiro")
                    _jogador.ir_para(
                        Vector3(5.82, 0.05, -0.95),
                        Vector3(6.10, 1.30, -0.21))
                    _filho.ir_para_ponto(
                        Vector2(6.10, 1.10),
                        Vector2(6.10, 0.20))
                "t21_banheiro_dois_rotina":
                    _main._alternar_porta("banheiro")
                    _jogador.ir_para(
                        Vector3(5.88, 0.05, -0.95),
                        Vector3(6.10, 1.30, -0.21))
                    _filho.ir_para_ponto(
                        Vector2(6.45, 1.15),
                        Vector2(5.88, 0.95))
                "t21_quarto_filho_eixo":
                    if not _main._portas[
                            "quarto_principal"]["aberta"]:
                        _main._alternar_porta(
                            "quarto_principal")
                    _jogador.ir_para(
                        Vector3(6.05, 0.05, -4.20),
                        Vector3(6.05, 1.10, -5.90))
                    _filho.ir_para_ponto(
                        Vector2(6.05, 5.00),
                        Vector2(6.05, 5.90))
                "t21_quarto_dois_3a":
                    if not _main._portas[
                            "quarto_principal"]["aberta"]:
                        _main._alternar_porta(
                            "quarto_principal")
                    _jogador.definir_visao(true, true)
                    _jogador.ir_para(
                        Vector3(6.05, 0.05, -4.50),
                        Vector3(6.05, 1.20, -5.90))
                    _filho.ir_para_ponto(
                        Vector2(6.62, 4.95),
                        Vector2(6.62, 5.90))
        "fase_j_box_fechado", "fase_j_box_aberto":
            # K12: mae DENTRO do box, porta deslizante fechada
            # (prova de que nao prende: o check da suite reabre
            # de dentro) e aberta com os paineis empilhados
            if not _main._portas["banheiro"]["aberta"]:
                _main._alternar_porta("banheiro")
            if _main._casa.esta_ligado("banheiro_porta_box") \
                    != (vista == "fase_j_box_aberto"):
                _main._casa.alternar("banheiro_porta_box", true)
            _jogador.definir_visao(false, true)
            _jogador.ir_para(Vector3(6.28, 0.05, -2.78),
                Vector3(5.95, 1.05, -2.15))
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.30, 2.85))
        "fase_j_guarda_roupa":
            # K12: folhas do guarda-roupa abrindo p/ o quarto
            # (antes giravam p/ dentro do movel)
            if not _main._portas["quarto_principal"]["aberta"]:
                _main._alternar_porta("quarto_principal")
            for id_guarda in ["guarda_roupa_porta_norte",
                    "guarda_roupa_porta_sul"]:
                if not _main._casa.esta_ligado(id_guarda):
                    _main._casa.alternar(id_guarda, true)
            _jogador.ir_para(Vector3(7.55, 0.05, -4.55),
                Vector3(9.30, 1.25, -4.60))
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.30, 2.85))
        "fase_j_taxi_rua":
            _main._alternar_porta("entrada")
            chamar_taxi()
            if _taxi:
                _taxi.position.x = TAXI_RUA.x
            _taxi_chegou = true
            _jogador.ir_para(Vector3(-7.2, 0.05, 1.2),
                Vector3(-3.4, 0.8, 8.6))
        "fase_j_mercado_fachada", "fase_j_mercado_interior", \
        "fase_j_mercado_compra", "fase_j_mercado_caixa":
            _entrar_mercado_foto()
            if vista == "fase_j_mercado_interior":
                _estado = "mercado"
                _jogador.ir_para(
                    ORIGEM_MERCADO + Vector3(-4.6, 0.05, -2.4),
                    ORIGEM_MERCADO + Vector3(2.0, 1.1, -8.5))
            elif vista == "fase_j_mercado_compra":
                _estado = "mercado"
                _jogador.ir_para(
                    ORIGEM_MERCADO + Vector3(-2.4, 0.05, -4.9),
                    ORIGEM_MERCADO + Vector3(-2.4, 1.2, -6.15))
                abrir_produto("arroz")
            elif vista == "fase_j_mercado_caixa":
                _estado = "mercado"
                _carrinho = {"leite": 2, "pao_frances": 1}
                _jogador.ir_para(
                    ORIGEM_MERCADO + Vector3(4.9, 0.05, -1.7),
                    ORIGEM_MERCADO + Vector3(5.2, 1.1, -3.4))
                abrir_caixa()
            # fotos A/B do fundo (sequencia 28): mesmos angulos
            # com/sem --mercado-fundo-off; main.gd nao muda, o
            # angulo vem de --mercado-foto=chegada|rua|entrada|
            # gondola|caixa sobre qualquer vista fase_j_mercado_*
            for a in OS.get_cmdline_user_args():
                if a.begins_with("--mercado-foto="):
                    _foto_mercado(a.trim_prefix(
                        "--mercado-foto="))


## Angulos fixos das fotos A/B do fundo do mercado.
func _foto_mercado(angulo: String) -> void:
    if _painel:
        _painel.visible = false
    match angulo:
        "chegada":
            _estado = "fora_mercado"
            _jogador.ir_para(
                ORIGEM_MERCADO + Vector3(-6.5, 0.05, 7.5),
                ORIGEM_MERCADO + Vector3(1.0, 2.2, 0.0))
        "rua":
            _estado = "fora_mercado"
            _jogador.ir_para(
                ORIGEM_MERCADO + Vector3(0.0, 0.05, 3.0),
                ORIGEM_MERCADO + Vector3(5.5, 1.4, 10.0))
        "entrada":
            _estado = "mercado"
            _jogador.ir_para(
                ORIGEM_MERCADO + Vector3(1.4, 0.05, -2.2),
                ORIGEM_MERCADO + Vector3(-2.8, 1.05, -5.5))
        "gondola":
            _estado = "mercado"
            _jogador.ir_para(
                ORIGEM_MERCADO + Vector3(-3.7, 0.05, -4.4),
                ORIGEM_MERCADO + Vector3(-2.3, 1.05, -6.6))
        "caixa":
            _estado = "mercado"
            _jogador.ir_para(
                ORIGEM_MERCADO + Vector3(4.0, 0.05, -1.95),
                ORIGEM_MERCADO + Vector3(5.3, 0.95, -3.6))


## Atalho de foto/medicao: monta o mercado e pousa a mae na
## frente sem passar pelo fade (o fluxo jogavel e entrar_taxi).
func _entrar_mercado_foto() -> void:
    tempo_ida_comecou()
    _construir_mercado()
    _ocultar_casa()
    _criar_taxi(ORIGEM_MERCADO + Vector3(4.6, 0.0, 5.6))
    # Lista 6 C1: rua do centro comercial inteira andavel
    # (fachadas de x -22,65 a +31,3; proposta reversivel)
    _jogador.limites_mundo = Rect2(ORIGEM_MERCADO.x - 24.0,
        ORIGEM_MERCADO.z - 11.8, 57.0, 20.0)
    _estado = "fora_mercado"
    _jogador.ir_para(ORIGEM_MERCADO + Vector3(-3.4, 0.05, 6.4),
        ORIGEM_MERCADO + Vector3(0.5, 2.2, 0.0))


func preparar_medicao(cena: String) -> void:
    if cena == "mercado":
        preparar_vista("fase_j_mercado_interior")
    elif cena in ["espelho", "espelho_sem"]:
        preparar_vista("fase_j_espelho")
        if cena == "espelho_sem":
            espelho_habilitado = false


# ---------- checks reais da Fase J (suite) ----------
## Roda o ciclo de verdade com fade/taxi acelerados e restaura
## saldo/estoque/roupa/posicao no fim. Chamado pelo main so no
## --validar/--teste-fase-j (nunca em screenshot/medicao).
func testar() -> Dictionary:
    var r := {}
    var escala_antes := escala_tempo
    escala_tempo = 30.0
    var saldo_antes: int = _main._logica.saldo
    var estoque_antes := _estoque_extra.duplicate()
    var leite_porcoes_antes := int(_main._rotina.item("leite").get("porcoes", 0)) if _main._rotina and _main._rotina.tem_item("leite") else 0
    var roupa_antes: int = _filho.roupa_indice()
    var pos_antes: Vector3 = _jogador.global_position
    var hora_antes: float = _main._logica.hora_min
    # J1: variantes giram, material so da roupa, persiste
    var nomes: Array = []
    for i in 6:
        nomes.append(_filho.trocar_roupa(i))
    var materiais: Array = _filho.materiais_modelo()
    var salvo: Dictionary = estado_save()
    _filho.trocar_roupa(0)
    aplicar_estado_save(salvo)
    var nomes_unicos := {}
    for nome_roupa in nomes:
        nomes_unicos[nome_roupa] = true
    r["roupa_variantes"] = nomes.size() == 6 \
        and nomes_unicos.size() == 6 \
        and "Corpo" in materiais and "Rosto_Textura" in materiais \
        and _filho.material_roupa() != null
    r["roupa_persiste"] = int(salvo.get("roupa_filho", -1)) == 5 \
        and _filho.roupa_indice() == 5
    r["roupa_nomes"] = ",".join(nomes)
    _filho.trocar_roupa(roupa_antes)
    # J2: espelho sincroniza (pose/expressao/roupa) e desliga
    _main._alternar_porta("banheiro")
    if _main._casa.esta_ligado("banheiro_espelho"):
        _main._casa.alternar("banheiro_espelho", true)
    _jogador.definir_visao(false, true)
    _jogador.ir_para(Vector3(6.10, 0.05, -0.95),
        Vector3(6.10, 1.45, -0.21))
    _filho.ir_para_ponto(Vector2(6.62, 0.95), Vector2(6.62, 0.20))
    _jogador.set_expressao(&"feliz")
    _filho.set_expressao(&"feliz")
    await get_tree().process_frame
    await get_tree().process_frame
    var copia_mae: Dictionary = _copias.get("banheiro:mae", {})
    var osso_ok := false
    if not copia_mae.is_empty():
        var esq_fonte := _esqueleto_de(_jogador.modelo)
        var esq_copia: Skeleton3D = copia_mae["esqueleto"]
        if esq_fonte and esq_copia \
                and esq_fonte.get_bone_count() > 10:
            osso_ok = esq_fonte.get_bone_pose_rotation(5) \
                .is_equal_approx(esq_copia.get_bone_pose_rotation(5))
    # T2.2: mae reflete; filho, mesmo encostado no espelho,
    # NAO reflete (suprimido de proposito, decisao do Lukas)
    r["espelho_liga"] = espelho_ativo("mae") \
        and not espelho_ativo("filho")
    r["espelho_filho_desligado"] = \
        not espelho_ativo_em("banheiro", "filho") \
        and not _copias.has("banheiro:filho")
    r["espelho_sincroniza"] = osso_ok
    _jogador.ir_para(Vector3(2.30, 0.05, -1.55),
        Vector3(3.50, 1.0, -1.55))
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    await get_tree().process_frame
    await get_tree().process_frame
    r["espelho_desliga"] = not espelho_ativo("mae") \
        and not espelho_ativo("filho")
    # J2b: espelho do quarto reflete a mae (filho suprimido,
    # T2.2) e desliga longe; o do banheiro nao acende junto
    # (um por vez)
    if not _main._portas["quarto_principal"]["aberta"]:
        _main._alternar_porta("quarto_principal")
    _jogador.ir_para(Vector3(6.05, 0.05, -4.95),
        Vector3(6.05, 1.25, -5.90))
    _filho.ir_para_ponto(Vector2(6.62, 5.12),
        Vector2(6.62, 5.90))
    await get_tree().process_frame
    await get_tree().process_frame
    r["espelho_quarto_liga"] = \
        espelho_ativo_em("quarto", "mae") \
        and not espelho_ativo_em("quarto", "filho") \
        and not espelho_ativo_em("banheiro", "mae")
    r["espelho_filho_desligado"] = \
        r["espelho_filho_desligado"] \
        and not espelho_ativo_em("quarto", "filho") \
        and not _copias.has("quarto:filho")
    _jogador.ir_para(Vector3(2.30, 0.05, -1.55),
        Vector3(3.50, 1.0, -1.55))
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    await get_tree().process_frame
    await get_tree().process_frame
    r["espelho_quarto_desliga"] = \
        not espelho_ativo_em("quarto", "mae") \
        and not espelho_ativo_em("quarto", "filho")
    print("TESTE_ESPELHO_QUARTO liga=",
        r["espelho_quarto_liga"], " desliga_longe=",
        r["espelho_quarto_desliga"], " ",
        "OK" if r["espelho_quarto_liga"]
            and r["espelho_quarto_desliga"] else "FALHOU")
    print("TESTE_ESPELHO_FILHO_T22 suprimido_banheiro_quarto=",
        r["espelho_filho_desligado"], " mae_reflete=",
        r["espelho_liga"] and r["espelho_quarto_liga"], " ",
        "OK" if r["espelho_filho_desligado"]
            and r["espelho_liga"]
            and r["espelho_quarto_liga"] else "FALHOU")
    # K12 box: abre de fora, entra, fecha de dentro, REABRE
    # de dentro (a armadilha do Lukas), fecha e reabre do
    # canto, sai e fecha de fora -- tudo pelo alternar real
    # (sem instantaneo, com a checagem de caminho ligada)
    var casa = _main._casa
    if casa.esta_ligado("banheiro_porta_box"):
        casa.alternar("banheiro_porta_box", true)
    _jogador.ir_para(Vector3(6.20, 0.05, -1.88),
        Vector3(6.38, 1.10, -2.20))
    var box_abre_fora: bool = casa.alternar(
        "banheiro_porta_box")
    await get_tree().create_timer(0.65).timeout
    _jogador.ir_para(Vector3(6.20, 0.05, -2.62),
        Vector3(6.20, 1.10, -2.20))
    var box_fecha_dentro: bool = casa.alternar(
        "banheiro_porta_box") \
        and not casa.esta_ligado("banheiro_porta_box")
    await get_tree().create_timer(0.65).timeout
    var box_reabre_dentro: bool = casa.alternar(
        "banheiro_porta_box") \
        and casa.esta_ligado("banheiro_porta_box")
    await get_tree().create_timer(0.65).timeout
    var box_refecha_dentro: bool = casa.alternar(
        "banheiro_porta_box")
    await get_tree().create_timer(0.65).timeout
    _jogador.ir_para(Vector3(6.24, 0.05, -2.86),
        Vector3(6.20, 1.10, -2.20))
    var box_reabre_canto: bool = casa.alternar(
        "banheiro_porta_box")
    await get_tree().create_timer(0.65).timeout
    _jogador.ir_para(Vector3(6.20, 0.05, -1.88),
        Vector3(6.38, 1.10, -2.20))
    var box_fecha_fora: bool = casa.alternar(
        "banheiro_porta_box") \
        and not casa.esta_ligado("banheiro_porta_box")
    await get_tree().create_timer(0.65).timeout
    r["box_sem_armadilha"] = box_abre_fora \
        and box_fecha_dentro and box_reabre_dentro \
        and box_refecha_dentro and box_reabre_canto \
        and box_fecha_fora
    print("TESTE_PORTAS_K12_BOX abre_fora=", box_abre_fora,
        " fecha_dentro=", box_fecha_dentro,
        " reabre_dentro=", box_reabre_dentro,
        " refecha_dentro=", box_refecha_dentro,
        " reabre_canto=", box_reabre_canto,
        " fecha_fora=", box_fecha_fora, " ",
        "OK" if r["box_sem_armadilha"] else "FALHOU")
    # J3 ida 1: chamar, dispensar, chamar, entrar, cancelar
    # produto, sair sem comprar, voltar (estoque intacto)
    _main._logica.saldo = 100
    var leite_antes := estoque_quantidade("leite")
    var chamou: bool = chamar_taxi()
    var dispensou: bool = dispensar_taxi() and _estado == "casa"
    chamou = chamou and chamar_taxi()
    var espera := 0.0
    while not taxi_chegou() and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    var taxi_ok: bool = chamou and dispensou and taxi_chegou()
    entrar_taxi()
    espera = 0.0
    while _ocupado and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    var casa_oculta_ok: bool = _estado == "fora_mercado" \
        and not _filho.is_visible_in_tree() \
        and _mercado != null
    # fundo pintado (sequencia 28): liga/desliga A/B, produtos
    # 3D somem no B e voltam no A, orcamento de tris/draws
    var fundo_no = _mercado.get_node_or_null("MercadoFundo") \
        if _mercado else null
    var fundo_t: Dictionary = fundo_no.testar() \
        if fundo_no else {}
    var fundo_ok: bool = bool(fundo_t.get("liga", false)) \
        and bool(fundo_t.get("desliga", false)) \
        and int(fundo_t.get("draws", 99)) <= 6 \
        and int(fundo_t.get("tris", 9999)) <= 400
    print("TESTE_MERCADO_FUNDO ", JSON.stringify(fundo_t),
        " ", "OK" if fundo_ok else "FALHOU")
    r["mercado_fundo_ab"] = fundo_ok
    var npcs_ok: bool = _npcs_mercado.size() == 6
    var operador_ok := false
    var empacotador_ok := false
    for npc in _npcs_mercado:
        var tocador: AnimationPlayer = npc["tocador"]
        if npc["papel"] == "operador":
            operador_ok = tocador != null \
                and tocador.current_animation == &"sentar" \
                and (npc["no"] as Node3D).position.y > 0.05
        if npc["papel"] == "empacotador":
            empacotador_ok = tocador != null \
                and tocador.current_animation == &"conversa" \
                and is_zero_approx(
                    (npc["no"] as Node3D).position.y)
    alternar_porta_mercado()
    abrir_produto("leite")
    _ui_cancelar()
    var cancelou: bool = _carrinho.is_empty() and not ui_aberta()
    var saiu_sem_comprar: bool = alternar_porta_mercado() \
        and _estado == "fora_mercado"
    entrar_taxi()
    espera = 0.0
    while _ocupado and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    # taxi indo embora some sozinho
    espera = 0.0
    while _estado != "casa" and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    var voltou_sem: bool = _estado == "casa" \
        and estoque_quantidade("leite") == leite_antes \
        and _filho.is_visible_in_tree()
    # J3 ida 2: sem saldo bloqueia verde; com saldo compra,
    # caixa deduz, sair sem pagar recusa, volta e guarda
    _main._logica.saldo = 3
    chamar_taxi()
    espera = 0.0
    while not taxi_chegou() and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    entrar_taxi()
    espera = 0.0
    while _ocupado and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    alternar_porta_mercado()
    abrir_produto("leite")
    var sem_saldo_ok: bool = _btn_sim.disabled \
        and "Sem saldo" in _ui_info.text
    _ui_confirmar()  # nao pode por na cestinha
    sem_saldo_ok = sem_saldo_ok and _carrinho.is_empty()
    _ui_cancelar()
    _main._logica.saldo = 100
    abrir_produto("leite")
    _ui_quantidade = 2
    _atualizar_ui()
    _ui_confirmar()
    abrir_produto("pao_frances")
    _ui_confirmar()
    var cestinha_ok: bool = int(_carrinho.get("leite", 0)) == 2 \
        and int(_carrinho.get("pao_frances", 0)) == 1 \
        and is_equal_approx(total_carrinho(), 10.97)
    var sair_sem_pagar_recusa: bool = \
        not alternar_porta_mercado() and _estado == "mercado"
    abrir_caixa()
    _ui_confirmar()
    var pagou_ok: bool = _pago \
        and _main._logica.saldo == 100 - 11
    var relogio_ok: bool = is_equal_approx(
        float(_main._logica.hora_min), hora_antes)
    alternar_porta_mercado()
    entrar_taxi()
    espera = 0.0
    while _ocupado and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    espera = 0.0
    while _estado != "casa" and espera < 5.0:
        await get_tree().process_frame
        espera += 0.05
    var guardou_ok: bool = estoque_quantidade("leite") \
        == leite_antes + 2 \
        and "Compras guardadas" in _ultimo_aviso \
        and "geladeira" in _ultimo_aviso \
        and "despensa" in _ultimo_aviso
    r["taxi_chama_dispensa_chega"] = taxi_ok
    r["casa_oculta_mercado"] = casa_oculta_ok
    r["npcs_mercado"] = npcs_ok and operador_ok and empacotador_ok
    r["cancelar_sem_comprar"] = cancelou and saiu_sem_comprar \
        and voltou_sem
    r["sem_saldo_bloqueia"] = sem_saldo_ok
    r["compra_caixa_deduz"] = cestinha_ok \
        and sair_sem_pagar_recusa and pagou_ok
    r["volta_estoque_aviso"] = guardou_ok
    r["relogio_pausado_ida"] = relogio_ok
    # restaura tudo
    _main._logica.saldo = saldo_antes
    _estoque_extra = estoque_antes
    if _main._rotina and _main._rotina.tem_item("leite"):
        _main._rotina.item("leite")["porcoes"] = \
            leite_porcoes_antes
    _filho.trocar_roupa(roupa_antes)
    _jogador.global_position = pos_antes
    escala_tempo = escala_antes
    return r
