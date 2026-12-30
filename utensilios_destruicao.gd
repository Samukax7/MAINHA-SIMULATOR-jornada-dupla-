extends Node3D
## Lista 4 T3.7 (Agente B) — destruicao dos utensilios
## acompanhando a casa aos poucos: prato/xicara trincados,
## panela queimada, copo rachado, talher gasto, por faixa
## de estresse/sujeira/uso. Leitura NO OBJETO, sem HUD,
## GRADUAL e reversivel (principios 9/14): recuperar e
## limpar fazem o desgaste recuar. NUNCA 100% na rotina:
## teto gradual 0,72 (mesmo da casa T3.5); 100% e so da
## prisao/revelacao (T5.6) via aplicar_destruicao_final(),
## com gate FINAL_APROVADO ligado (conclusao Lista 4) — nada de final aqui.
##
## NUNCA bloqueia cozinhar/comer no gradual, por
## construcao: este modulo e visual/estado, nao tem prompt,
## colisao, trava de receita nem sorteio — desgaste e
## deterministico (estresse + sujeira + uso contado).
## Flags explicitas BLOQUEIA_COZINHAR/COMER = false e
## pode_cozinhar()/pode_comer() sempre true, em qualquer
## faixa (check prova). Rota e receita intactas: nenhum
## no da cozinha e movido, renomeado ou reparentado.
##
## GATE de campanha LIGADO (conclusao Lista 4 2026-12-29; antes desligado) (padrao T2.5/T3.1/T3.5):
## sem aprovacao do Lukas no A/B, atualizar() e inerte —
## desgaste fica 0, nenhum overlay, campanha identica.
## A/B dev: definir_dev(true) (fora do save).
##
## Leitura visual: UM ShaderMaterial compartilhado como
## material_overlay das malhas registradas (mancha
## escurecendo + linha de trinca procedural por posicao
## local + queimado na panela), intensidade por malha via
## instance uniform. Overlay compoe POR CIMA do material
## da peca, entao nao briga com a louca suja marrom da
## cozinha (material_override dela) nem com o GLB: suja
## continua marrom, desgaste escurece/trinca por cima, e
## lavar nao apaga a trinca (quem apaga e recuperar).
## Sem textura nova (a trinca do atlas e T3.6, outro
## agente; quando aprovado, troca-se o shader pelo atlas
## sem mudar estado/API). Deformacao fisica (panela
## amassada, talher torto) NAO entra nesta fatia: escala/
## rotacao do no brigaria com pouso/mao da cozinha; fica
## especificada p/ peca variante/atlas futuro.
##
## Custo declarado: 0 textura nova, 0 luz, 0 _process.
## Draw: +1 por MeshInstance3D registrada QUANDO o
## utensilio entra na faixa gasto (>= 0,16; overlay, o
## MESMO draw em todas as faixas — sem draw novo por
## estado); integro/desligado = material_overlay null =
## 0 draw. Os 9
## utensilios da rotina (2 pratos, 2 copos, 2 xicaras,
## 2 talheres, 1 panela) somam as malhas contadas em
## estado()["malhas"] (medido no check com os GLB reais).
## Destaque da cozinha usa o mesmo material_overlay: se
## ele estiver ativo, o desgaste espera (nao stompa) e o
## tick seguinte reaplica quando o destaque limpa.
##
## Estado DERIVADO, sem save novo: desgaste nasce do
## estresse/sujeira vivos + uso de sessao (zera ao
## reabrir e se reconstroi dos sinais; piso da escalada
## T3.1 segura a leitura em escalada). para_save() = {}.
##
## Conversa com quebra/profissional/mercado: SO
## especificacao de estado (especificacao_conserto()):
## faixa alta sugere profissional/repor no mercado p/ o
## supervisor ligar nos sistemas existentes um dia. Sem
## inventario de sucata, sem conserto implementado, sem
## cobranca — e a sugestao nunca vira trava.
##
## Fiacao do supervisor (depois do A/B aprovado):
##   const Utensilios := preload(
##       "res://utensilios_destruicao.gd")
##   _utensilios = Utensilios.criar(self)  # filho do main
##   # registrar os nos reais da cozinha_rotina (id/tipo):
##   _utensilios.registrar("prato_mae", no, "prato") ...
##   # 1 Hz, com os valores reais:
##   _utensilios.atualizar(delta, {
##       "estresse": float(mae["estresse"]),
##       "sujeira": sujeira_0_a_1,
##       "faixa_escalada": _escalada.faixa})
##   _utensilios.registrar_uso("panela_guardada")
##   _utensilios.registrar_limpeza("prato_mae")  # lavou
##   _utensilios.encerrar()  # menu/final: restaura tudo
## Ligar em campanha = CAMPANHA_APROVADO=true apos o
## Lukas aprovar o A/B; final futuro chama
## aplicar_destruicao_final() so com FINAL_APROVADO=true
## (T5.6, nao esta fatia).
##
## Faixas do desgaste continuo por utensilio (suavizado,
## sem pop; mesmos limiares da casa T3.5):
##   0 integro          < 0,16  (sem overlay)
##   1 gasto            < 0,38  (mancha leve)
##   2 trincado         < 0,58  (mancha + trinca)
##   3 quebrado gradual ate o teto 0,72 (trinca forte,
##     queimado na panela) — aviso, ainda cozinha/come
## Alvo global: estresse 45->95 empurra ate 0,52, sujeira
## soma ate +0,20, piso da escalada (aviso 0,14 /
## escalada 0,30 / critico 0,46); por utensilio multiplica
## a sensibilidade do tipo e soma o uso contado (teto
## +0,16). Recuperar/limpar derruba o alvo: volta.

const CAMPANHA_APROVADO := true
const FINAL_APROVADO := true
const TETO_GRADUAL := 0.72
const BLOQUEIA_COZINHAR := false
const BLOQUEIA_COMER := false
const PISOS_ESCALADA := [0.0, 0.14, 0.30, 0.46]
const USO_TETO := 0.16
const USO_DECAIMENTO_S := 1200.0  # uso esfria ao recuperar
const TAXA_SUBIDA := 0.045   # ~95% do alvo em ~66 s
const TAXA_DESCIDA := 0.09   # volta mais rapido
const EPSILON := 0.004

## tipo -> {sensibilidade, uso_por_vez, queimado}.
## eletro/movel_pequeno: registrados so se o supervisor
## passar o no real um dia — nenhum nasce aqui (sem
## inventar sistema); a faixa/leitura e a mesma.
const TIPOS := {
    "prato": {"sens": 1.0, "uso": 0.02, "queimado": 0.0},
    "xicara": {"sens": 0.9, "uso": 0.02, "queimado": 0.0},
    "copo": {"sens": 0.85, "uso": 0.015, "queimado": 0.0},
    "panela": {"sens": 1.1, "uso": 0.03, "queimado": 1.0},
    "talher": {"sens": 0.7, "uso": 0.01, "queimado": 0.0},
    "eletro": {"sens": 0.6, "uso": 0.01, "queimado": 0.3},
    "movel_pequeno": {"sens": 0.6, "uso": 0.005,
        "queimado": 0.0},
}

var _dev := false
var _final_aplicado := false
var _estresse := 0.0
var _sujeira := 0.0
var _faixa_escalada := 0
var _itens := {}  # id -> {no, tipo, desgaste, alvo, uso,
                  #        malhas: [{mi, overlay_anterior}]}
var _material: ShaderMaterial


## Cria, anexa ao pai (main) e devolve pronto (inerte ate
## o gate/dev ligar e o supervisor registrar/atualizar).
static func criar(pai: Node) -> Node:
    var no = load("res://utensilios_destruicao.gd").new()
    no.name = "UtensiliosDestruicao"
    pai.add_child(no)
    return no


func _ready() -> void:
    _material = _criar_material()


func ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


## A/B dev fora do save (padrao T2.5/T3.1/T3.5).
## Desligar restaura os overlays na hora.
func definir_dev(valor: bool) -> void:
    _dev = valor
    if not ligado():
        _final_aplicado = false
        for id in _itens:
            _itens[id]["desgaste"] = 0.0
            _itens[id]["alvo"] = 0.0
    _aplicar_todos()


## Registra um utensilio real (no da cozinha_rotina).
## Captura as MeshInstance3D de agora, pulando conteudo
## (Conteudo*/Vapor: comida nao trinca). Registrar de
## novo o mesmo id substitui a captura. Nao move o no.
func registrar(id: String, no: Node3D,
        tipo: String) -> bool:
    if no == null or not TIPOS.has(tipo):
        return false
    if _material == null:
        _material = _criar_material()
    var malhas: Array = []
    var pilha: Array = [no]
    while not pilha.is_empty():
        var parte: Node = pilha.pop_back()
        var nome := String(parte.name)
        if nome.begins_with("Conteudo") or nome == "Vapor":
            continue
        if parte is MeshInstance3D:
            var mi := parte as MeshInstance3D
            malhas.append({"mi": mi,
                "overlay_anterior": mi.material_overlay})
        pilha.append_array(parte.get_children())
    _itens[id] = {"no": no, "tipo": tipo, "desgaste": 0.0,
        "alvo": 0.0, "uso": 0.0, "malhas": malhas}
    _aplicar_item(id)
    return true


## Alvo global 0..TETO (nunca 1): estresse + sujeira +
## piso da escalada T3.1. Puro, p/ check.
static func alvo_global(estresse: float, sujeira: float,
        faixa_escalada: int) -> float:
    var e := clampf(estresse, 0.0, 100.0)
    var base := 0.52 * smoothstep(45.0, 95.0, e) \
        + 0.20 * clampf(sujeira, 0.0, 1.0)
    var piso: float = PISOS_ESCALADA[clampi(
        faixa_escalada, 0, 3)]
    return minf(TETO_GRADUAL, maxf(piso, base))


## Alvo de um utensilio: global x sensibilidade do tipo
## + uso contado, sempre <= teto gradual. Puro, p/ check.
static func alvo_item(tipo: String, global: float,
        uso: float) -> float:
    var dados: Dictionary = TIPOS.get(tipo, {})
    var sens := float(dados.get("sens", 1.0))
    return clampf(global * sens
        + clampf(uso, 0.0, USO_TETO), 0.0, TETO_GRADUAL)


static func faixa_de_nivel(nivel: float) -> int:
    if nivel < 0.16:
        return 0
    if nivel < 0.38:
        return 1
    if nivel < 0.58:
        return 2
    return 3


static func nome_faixa(faixa: int) -> String:
    return ["integro", "gasto", "trincado",
        "quebrado_gradual"][clampi(faixa, 0, 3)]


## Tick do supervisor (1 Hz basta). sinais: {estresse
## 0-100, sujeira 0-1, faixa_escalada 0-3 (T3.1)}.
## Sem gate/dev: inerte (desgaste 0, sem overlay).
func atualizar(delta: float, sinais: Dictionary) -> void:
    if not ligado() or _final_aplicado:
        return
    var dt := clampf(delta, 0.0, 1.0)
    _estresse = clampf(float(sinais.get("estresse", 0.0)),
        0.0, 100.0)
    _sujeira = clampf(float(sinais.get("sujeira", 0.0)),
        0.0, 1.0)
    _faixa_escalada = clampi(
        int(sinais.get("faixa_escalada", 0)), 0, 3)
    var global := alvo_global(_estresse, _sujeira,
        _faixa_escalada)
    for id in _itens:
        var item: Dictionary = _itens[id]
        if _estresse < 55.0:
            item["uso"] = clampf(float(item["uso"])
                - USO_TETO * dt / USO_DECAIMENTO_S,
                0.0, USO_TETO)
        item["alvo"] = alvo_item(String(item["tipo"]),
            global, float(item["uso"]))
        var atual := float(item["desgaste"])
        var taxa := TAXA_SUBIDA \
            if float(item["alvo"]) > atual else TAXA_DESCIDA
        atual = lerpf(atual, float(item["alvo"]),
            1.0 - exp(-taxa * dt))
        if float(item["alvo"]) <= 0.0 and atual < EPSILON:
            atual = 0.0
        item["desgaste"] = minf(atual, TETO_GRADUAL)
        _aplicar_item(id)


## Uso contado, deterministico (sem sorteio): cozinhar/
## servir/comer com a peca soma o incremento do tipo.
## So leitura futura — nunca trava a acao que chamou.
func registrar_uso(id: String) -> void:
    if not ligado() or not _itens.has(id):
        return
    var item: Dictionary = _itens[id]
    var dados: Dictionary = TIPOS[String(item["tipo"])]
    item["uso"] = clampf(float(item["uso"])
        + float(dados["uso"]), 0.0, USO_TETO)


## Lavou/limpou a peca: zera a parcela de uso (a trinca
## do estresse recua ao recuperar, nao na esponja).
func registrar_limpeza(id: String) -> void:
    if not _itens.has(id):
        return
    _itens[id]["uso"] = 0.0


## 100% imediato: SO prisao/revelacao (T5.6), com gate
## proprio desligado nesta fatia. Retorna false e nao
## muda nada enquanto FINAL_APROVADO=false.
func aplicar_destruicao_final(_origem := "") -> bool:
    if not FINAL_APROVADO:
        return false
    _final_aplicado = true
    for id in _itens:
        _itens[id]["desgaste"] = 1.0
        _itens[id]["alvo"] = 1.0
        _aplicar_item(id)
    return true


## A/B dev: crava o desgaste de um utensilio (ou de
## todos, id="") respeitando o teto, p/ captura/check.
func forcar_nivel_dev(nivel: float, id := "") -> bool:
    if not _dev:
        return false
    _final_aplicado = false
    var valor := clampf(nivel, 0.0, TETO_GRADUAL)
    for chave in _itens:
        if id != "" and chave != id:
            continue
        _itens[chave]["desgaste"] = valor
        _itens[chave]["alvo"] = valor
        _aplicar_item(chave)
    return true


## Zera e restaura overlays (menu/troca de cena). Nao se
## libera: o supervisor e dono do no e dos utensilios.
func encerrar() -> void:
    _final_aplicado = false
    for id in _itens:
        _itens[id]["desgaste"] = 0.0
        _itens[id]["alvo"] = 0.0
        _itens[id]["uso"] = 0.0
        _aplicar_item(id)


## Reaplica ja (harness de captura com arvore pausada).
func aplicar_agora() -> void:
    _aplicar_todos()


## Nunca bloqueia: flags por construcao, qualquer faixa.
func pode_cozinhar() -> bool:
    return not BLOQUEIA_COZINHAR


func pode_comer() -> bool:
    return not BLOQUEIA_COMER


func ids_registrados() -> Array:
    return _itens.keys()


func entrada(id: String) -> Dictionary:
    return _itens.get(id, {})


func desgaste(id: String) -> float:
    return float(_itens.get(id, {}).get("desgaste", 0.0))


func faixa(id: String) -> int:
    return faixa_de_nivel(desgaste(id))


## Especificacao de estado p/ quebra/profissional/
## mercado (sem implementar conserto nem sucata): o
## supervisor decide um dia se liga; nunca e trava.
func especificacao_conserto(id: String) -> Dictionary:
    var f := faixa(id)
    var sugestao := "nenhuma"
    if f == 2:
        sugestao = "profissional"
    elif f >= 3:
        sugestao = "repor_mercado"
    return {"id": id, "faixa": f,
        "faixa_nome": nome_faixa(f), "sugestao": sugestao,
        "bloqueia_cozinhar": BLOQUEIA_COZINHAR,
        "bloqueia_comer": BLOQUEIA_COMER,
        "implementado": false}


## Estado derivado: nada p/ salvar (ver cabecalho).
func para_save() -> Dictionary:
    return {}


func aplicar_save(_dados: Dictionary) -> void:
    pass  # migra neutro: desgaste renasce dos sinais


func _criar_material() -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never,
    cull_disabled, diffuse_lambert, specular_disabled;
instance uniform float desgaste = 0.0;
instance uniform float queimado = 0.0;
varying vec3 local;
float hash(vec3 p) {
    return fract(sin(dot(p,
        vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float ruido(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
            mix(hash(i + vec3(0, 1, 0)),
                hash(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(hash(i + vec3(0, 0, 1)),
                hash(i + vec3(1, 0, 1)), f.x),
            mix(hash(i + vec3(0, 1, 1)),
                hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
    local = VERTEX;
    VERTEX += NORMAL * 0.0015;
}
void fragment() {
    float d = clamp(desgaste, 0.0, 1.0);
    float base = smoothstep(0.08, 0.55, d);
    float mancha = ruido(local * 55.0) * 0.65
        + ruido(local * 140.0) * 0.35;
    float contorno = abs(ruido(local * 34.0
        + vec3(7.3)) - 0.5);
    float linha = smoothstep(0.045, 0.0, contorno);
    float trinca = smoothstep(0.38, 0.65, d);
    float alfa = base * (0.22 + 0.45 * mancha)
        + trinca * linha * 0.45;
    vec3 cor = mix(vec3(0.36, 0.25, 0.16),
        vec3(0.10, 0.08, 0.07), queimado);
    cor = mix(cor, vec3(0.16, 0.12, 0.09),
        trinca * linha);
    ALBEDO = cor;
    ALPHA = clamp(alfa, 0.0, 0.85);
    ROUGHNESS = 1.0;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.render_priority = 3  # depois da sujeira da casa
    return mat


func _aplicar_todos() -> void:
    for id in _itens:
        _aplicar_item(id)


## Overlay so com desgaste > 0 e ligado; integro/
## desligado devolve o overlay anterior exato (null na
## pratica). Destaque da cozinha ativo: nao stompa —
## reaplica no tick em que o destaque tiver limpado.
func _aplicar_item(id: String) -> void:
    if not _itens.has(id):
        return
    var item: Dictionary = _itens[id]
    var nivel := float(item["desgaste"]) if ligado() \
        else 0.0
    var dados: Dictionary = TIPOS[String(item["tipo"])]
    for registro in item["malhas"]:
        var mi := registro["mi"] as MeshInstance3D
        if mi == null or not is_instance_valid(mi):
            continue
        if nivel >= 0.16:  # faixa gasto em diante
            if mi.material_overlay != null \
                    and mi.material_overlay != _material:
                continue  # destaque da cozinha em cena
            mi.material_overlay = _material
            mi.set_instance_shader_parameter(
                "desgaste", nivel)
            mi.set_instance_shader_parameter(
                "queimado", float(dados["queimado"]))
        elif mi.material_overlay == _material:
            mi.material_overlay = \
                registro["overlay_anterior"]


## Leitura p/ check/debug (sem efeito colateral).
func estado() -> Dictionary:
    var malhas := 0
    var com_overlay := 0
    var por_id := {}
    for id in _itens:
        var item: Dictionary = _itens[id]
        malhas += (item["malhas"] as Array).size()
        for registro in item["malhas"]:
            var mi := registro["mi"] as MeshInstance3D
            if mi != null and is_instance_valid(mi) \
                    and mi.material_overlay == _material:
                com_overlay += 1
        por_id[id] = {
            "tipo": item["tipo"],
            "desgaste": item["desgaste"],
            "alvo": item["alvo"],
            "uso": item["uso"],
            "faixa": faixa(id),
            "faixa_nome": nome_faixa(faixa(id)),
            "malhas": (item["malhas"] as Array).size(),
        }
    return {
        "ligado": ligado(),
        "dev": _dev,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "final_aprovado": FINAL_APROVADO,
        "final_aplicado": _final_aplicado,
        "teto_gradual": TETO_GRADUAL,
        "bloqueia_cozinhar": BLOQUEIA_COZINHAR,
        "bloqueia_comer": BLOQUEIA_COMER,
        "estresse": _estresse,
        "sujeira": _sujeira,
        "faixa_escalada": _faixa_escalada,
        "utensilios": _itens.size(),
        "malhas": malhas,
        "malhas_com_overlay": com_overlay,
        "draw_calls_extra": com_overlay,
        "texturas_novas": 0,
        "por_id": por_id,
    }


## Suite (padrao casa_colapso_gradual.testar): tabela pura.
func testar() -> Dictionary:
    return {
        "alvo_calmo": alvo_global(30.0, 0.0, 0),
        "alvo_estresse100": alvo_global(100.0, 0.0, 0),
        "alvo_maximo": alvo_global(100.0, 1.0, 3),
        "alvo_panela_maximo": alvo_item("panela",
            alvo_global(100.0, 1.0, 3), USO_TETO),
        "teto_gradual": TETO_GRADUAL,
        "bloqueia_cozinhar": BLOQUEIA_COZINHAR,
        "bloqueia_comer": BLOQUEIA_COMER,
        "texturas_novas": 0,
    }
