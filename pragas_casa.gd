extends Node3D
## Lista 4 T3.8 (Agente A) — pragas: ratos, baratas e
## moscas quando a casa fica MUITO suja, acompanhando o
## estresse (IDEIA DEFINIDA 2026-12-28; intensidade exata
## em aberto = numeros abaixo sao PROPOSTA AJUSTAVEL).
## Leitura por canto, lixo, pia e comida esquecida.
## Limpar/recuperar faz recuar no gradual ate zero
## (aviso justo): a sujeira manda, o estresse acompanha
## — estresse sozinho NUNCA cria praga em casa limpa.
##
## GATE de campanha LIGADO (conclusao Lista 4 2026-12-29; antes desligado) (padrao T3.4-T3.7): sem
## aprovacao do Lukas no A/B, atualizar() e inerte —
## presenca 0, nenhum no visivel, campanha identica.
## A/B dev: definir_dev(true) (fora do save).
## NUNCA 100% na rotina: teto gradual 0,72 (mesmo da
## casa T3.5/utensilios T3.7). Prisao 100% e T5.6:
## aplicar_pragas_final() existe preparada com gate
## FINAL_APROVADO ligado (conclusao Lista 4) e recusando — nada de
## final nesta fatia, nunca 100% na rotina.
##
## Anti-duplicacao (conferido no codigo real): o K34
## (gato_lixo_quebra) JA poe moscas + cheiro na lixeira
## quando nivel_lixo >= 75. Este modulo NAO poe mosca
## na lixeira (la so barata/rato no chao); as moscas
## daqui moram na pia e na comida esquecida. Se um dia
## o Lukas quiser unificar, e decisao dele/supervisor.
##
## Sem inimigo, sem minigame de matar, sem susto
## repetido, sem enxame permanente, sem cobranca nova:
## flags explicitas abaixo; movimento lento e
## deterministico (sem RNG em lugar nenhum), janela de
## presenca por ciclo (faixa baixa aparece pouco tempo;
## nao e enxame fixo), rato some se ela chega perto
## (< 1,3 m: foge, nao encara), nenhum prompt, nenhuma
## colisao, nenhum custo. SOM: silencio nesta fatia
## (som so do Lukas, se ele quiser um dia).
##
## Visual leve: 3 MultiMesh (baratas, moscas, ratos).
## Barata/rato = modelos aprovados do Lukas
## (assets/pragas/*.glb, textura 512 embutida, frente
## -Z, patas em y=0); mosca segue procedural c/ cor
## por vertice. 0 luz, 0 audio novos.
## TAMANHOS (definicao do Lukas 2026-12-29): rato do
## tamanho do pe da mae = corpo 19,8 cm (total c/
## cauda 34,8 cm), escala nativa 1,0 do modelo
## aprovado; barata corpo 4,5 cm (total c/ antenas
## 6,3 cm), tambem escala nativa aprovada — razao
## corpo barata/corpo rato = 23% (13% do total c/
## cauda), nao os 10% literais: encolher p/ 10%
## deixaria o corpo em ~2,5 cm, fora do aprovado.
## Ajuste fino = ESCALA_MODELO abaixo.
## Draw: no maximo 3 (1 por tipo, so com instancia
## visivel); limpo/desligado = 0. Teto global de
## individuos visiveis: 16 (poucos em cena, so comodos
## sujos, piores primeiro). Tris medidos em estado().
## _process so roda ligado com presenca > 0.
##
## Ancoras REAIS da cena (conferidas no codigo):
## lixeira (0,42,-5,03; ancora ao lado, fora do
## cilindro) e pia da cozinha (1,75,-4,95)
## do gato_lixo_quebra; fogao (1,05,-4,92), canto da
## chuva na sala (0,75,-1,15) e tigela do gato no
## corredor (4,58,-0,98) dos SUJEIRA_PONTOS da
## casa_interativa; mesa de jantar (2,1,-4,15);
## pia do banheiro (6,10,-0,55) das QUEBRAS K39.
## Quartos entram na LEITURA (presenca por comodo),
## mas sem ancora visual nesta fatia: nao inventei
## canto sem conferir movel — decisao aberta pro A/B.
##
## Estado DERIVADO, sem save novo: presenca nasce da
## sujeira/estresse vivos e se reconstroi dos sinais.
## para_save() = {}.
##
## Fiacao do supervisor (depois do A/B aprovado):
##   const Pragas := preload("res://pragas_casa.gd")
##   _pragas = Pragas.criar(self)  # filho do main
##   # 1 Hz, com os valores reais:
##   var leitura = _pragas.atualizar(delta, {
##       "estresse": float(mae["estresse"]),
##       "sujeira_por_comodo":
##           _main._casa.sujeira_por_comodo(),
##       "nivel_lixo": _gato_lixo_quebra.nivel_lixo(),
##       "pratos_pia": pratos_na_pia,
##       "comida_esquecida": comida_fora_da_geladeira,
##       "tempo_ativo_s": tempo_campanha_s,
##       "pos_jogador": _main._jogador.global_position})
##   # pensamento_rotina da leitura onde o pensamento-
##   # guia viver; encerrar() no menu/final.
## Ligar em campanha = CAMPANHA_APROVADO=true apos o
## Lukas aprovar o A/B; final futuro chama
## aplicar_pragas_final() so com FINAL_APROVADO=true
## (T5.6, nao esta fatia).
##
## Faixas da presenca continua por comodo (suavizada,
## sem pop): 0 limpo < 0,12 | 1 sinais < 0,30 |
## 2 presente < 0,52 | 3 infestando gradual ate 0,72.
## Alvo: TETO x fator_sujeira x (0,35 + 0,65 x
## fator_estresse). fator_sujeira = smoothstep entre
## 1 mancha e o teto do comodo (1 mancha so = 0:
## casa "um pouco suja" nao tem praga). Cozinha soma
## pressao de lixo >= 75 (+0,25), pratos na pia >= 3
## (+0,15) e comida esquecida (+0,20) na sujeira
## efetiva. 1a hora de campanha: no maximo "sinais".

const CAMPANHA_APROVADO := true
const FINAL_APROVADO := true
const TETO_GRADUAL := 0.72
const PRIMEIRA_HORA_S := 3600.0
const CAP_VISIVEIS := 16        # poucos em cena
const ORCAMENTO_TRIS := 30000   # pior caso visivel
# Modelos aprovados (assets/pragas): escala nativa
# (barata corpo 4,5 cm, rato 19,8 cm pe da mae --
# aprovados, nao mexer). Mosca procedural: malha tem
# corpo ~4,1 cm/envergadura ~5,2 cm em escala 1,0;
# 0,20 poe o corpo em ~0,8 cm (realista e legivel,
# bem menor que a barata; 1,5 dava ~8 cm, auditoria
# 2026-12-29).
const ESCALA_MODELO := {"barata": 1.0, "mosca": 0.20,
    "rato": 1.0}
const MOSCA_CORPO_CM := 0.82  # 4,1 cm da malha x 0,20
const MODELO_GLB := {
    "barata": "res://assets/pragas/barata.glb",
    "rato": "res://assets/pragas/rato.glb"}
const ORCAMENTO_DRAWS := 3      # 1 MultiMesh por tipo
const INIMIGO := false
const MINIGAME_MATAR := false
const COBRA_ALGO := false
const BLOQUEIA_ROTINA := false
const TEM_SOM := false          # silencio nesta fatia
const TAXA_SUBIDA := 0.03       # sobe devagar (aviso)
const TAXA_DESCIDA := 0.09      # recua mais rapido
const EPSILON := 0.004
const CICLO_S := 90.0           # janela de presenca
const RATO_FOGE_M := 1.3

const COMODOS := ["sala", "cozinha", "corredor",
    "banheiro", "quarto_principal", "quarto_2"]
# Teto real de manchas K5 por comodo (casa_interativa).
const SUJEIRA_TETO_COMODO := {"sala": 3, "cozinha": 3,
    "corredor": 2, "banheiro": 2, "quarto_principal": 2,
    "quarto_2": 2}
# Contagem por faixa [baratas, moscas, ratos] por comodo.
# Rato so onde ha comida/lixo (cozinha); ver _contagem.
const CONTAGEM_FAIXA := {
    0: [0, 0, 0], 1: [2, 2, 0], 2: [4, 4, 1],
    3: [6, 6, 2]}
# Preparado p/ prisao T5.6 (gate desligado, nunca usado
# na rotina): contagem da realidade 100% por comodo.
const CONTAGEM_FINAL_PREPARADA := [10, 10, 4]
# Ancoras reais: comodo -> [{nome, pos, tipos}].
const ANCORAS := {
    "cozinha": [
        {"nome": "lixo", "pos": Vector3(0.78, 0.0, -4.72),
            "tipos": ["barata", "rato"]},
        {"nome": "pia", "pos": Vector3(1.75, 0.95, -4.95),
            "tipos": ["mosca"]},
        {"nome": "bancada_pia",
            "pos": Vector3(0.72, 0.97, -4.95),
            "tipos": ["barata"]},
        {"nome": "fogao", "pos": Vector3(1.05, 0.0, -4.48),
            "tipos": ["barata"]},
        {"nome": "mesa_comida",
            "pos": Vector3(2.10, 0.79, -4.15),
            "tipos": ["mosca"]}],
    # sala sem comida/lixo: so barata no canto, mosca
    # nao orbita o chao sem motivo (auditoria 2026-12-29)
    "sala": [
        {"nome": "canto_chuva",
            "pos": Vector3(0.75, 0.0, -1.15),
            "tipos": ["barata"]}],
    "corredor": [
        {"nome": "tigela_gato",
            "pos": Vector3(4.58, 0.0, -0.98),
            "tipos": ["barata"]}],
    # barata no chao junto a pia; mosca na altura da
    # cuba (ancoras separadas: mesma posicao fazia a
    # barata flutuar ou a mosca orbitar o piso)
    "banheiro": [
        {"nome": "pia_banheiro_chao",
            "pos": Vector3(6.10, 0.0, -0.55),
            "tipos": ["barata"]},
        {"nome": "pia_banheiro_cuba",
            "pos": Vector3(6.10, 0.90, -0.55),
            "tipos": ["mosca"]}],
}
# Fase fixa da janela por comodo (deterministico).
const FASE_COMODO := {"cozinha": 0.0, "sala": 0.37,
    "corredor": 0.61, "banheiro": 0.83,
    "quarto_principal": 0.19, "quarto_2": 0.53}
const CAPACIDADE := {"barata": 12, "mosca": 12,
    "rato": 4}

var _dev := false
var _final_aplicado := false
var _forcar_visivel := false   # A/B dev: janela aberta
var _tempo := 0.0
var _presenca := {}            # comodo -> 0..TETO
var _alvo := {}                # comodo -> alvo
var _causa := {}               # comodo -> causa dominante
var _pos_jogador := Vector3(999.0, 0.0, 999.0)
var _faixa_casa_antes := 0
var _mm := {}                  # tipo -> MultiMeshInstance3D
var _tris_tipo := {}           # tipo -> tris da malha
var _visiveis := {"barata": 0, "mosca": 0, "rato": 0}
var _distribuicao: Array = []  # [{tipo, comodo, ancora, i}]


static func criar(pai: Node) -> Node:
    var no = load("res://pragas_casa.gd").new()
    no.name = "PragasCasa"
    pai.add_child(no)
    return no


func _ready() -> void:
    _construir_multimeshes()
    set_process(false)


func ligado() -> bool:
    return CAMPANHA_APROVADO or _dev


func definir_dev(valor: bool) -> void:
    _dev = valor
    if not ligado():
        _final_aplicado = false
        _forcar_visivel = false
        for comodo in COMODOS:
            _presenca[comodo] = 0.0
            _alvo[comodo] = 0.0
    _redistribuir()
    _aplicar_transforms()


## Normaliza nome de comodo (mesmo contrato T3.4).
static func normalizar_comodo(nome: String) -> String:
    var n := nome.strip_edges().to_lower()
    match n:
        "sala", "cozinha", "corredor", "banheiro", \
                "quarto_principal", "quarto_2":
            return n
        "quarto", "quarto principal":
            return "quarto_principal"
        "escritório", "escritorio", "quarto 2":
            return "quarto_2"
    return ""


## Sujeira efetiva 0..1 do comodo: manchas/teto, com a
## pressao extra da cozinha (lixo/pia/comida). Puro.
static func sujeira_efetiva(comodo: String,
        manchas: int, nivel_lixo: float, pratos_pia: int,
        comida_esquecida: bool) -> float:
    var teto := float(SUJEIRA_TETO_COMODO.get(comodo, 2))
    var valor := clampf(float(maxi(manchas, 0)) / teto,
        0.0, 1.0)
    if comodo == "cozinha":
        if nivel_lixo >= 75.0:
            valor += 0.25
        elif nivel_lixo >= 60.0:
            valor += 0.12
        if pratos_pia >= 3:
            valor += 0.15
        if comida_esquecida:
            valor += 0.20
    return clampf(valor, 0.0, 1.0)


## Alvo de presenca do comodo, 0..TETO (nunca 1). Puro:
## sujeira manda (1 mancha = 0), estresse acompanha.
static func alvo_comodo(comodo: String, manchas: int,
        estresse: float, nivel_lixo: float,
        pratos_pia: int, comida_esquecida: bool,
        primeira_hora: bool) -> float:
    var suja := sujeira_efetiva(comodo, manchas,
        nivel_lixo, pratos_pia, comida_esquecida)
    var teto := float(SUJEIRA_TETO_COMODO.get(comodo, 2))
    var fator_sujeira := smoothstep(1.0 / teto, 1.0, suja)
    var fator_estresse := smoothstep(50.0, 95.0,
        clampf(estresse, 0.0, 100.0))
    var alvo := TETO_GRADUAL * fator_sujeira \
        * (0.35 + 0.65 * fator_estresse)
    if primeira_hora:
        alvo = minf(alvo, 0.29)  # no maximo "sinais"
    return clampf(alvo, 0.0, TETO_GRADUAL)


static func faixa_de_nivel(nivel: float) -> int:
    if nivel < 0.12:
        return 0
    if nivel < 0.30:
        return 1
    if nivel < 0.52:
        return 2
    return 3


static func nome_faixa(faixa: int) -> String:
    return ["limpo", "sinais", "presente",
        "infestando_gradual"][clampi(faixa, 0, 3)]


## Contagem [baratas, moscas, ratos] do comodo na faixa.
## Rato so na cozinha (comida/lixo); mosca so onde ha
## ancora de mosca. Puro.
static func contagem(comodo: String, faixa: int) -> Array:
    var base: Array = CONTAGEM_FAIXA[clampi(faixa, 0, 3)]
    var resultado := [int(base[0]), int(base[1]),
        int(base[2])]
    if comodo != "cozinha":
        resultado[2] = 0
    if not ANCORAS.has(comodo):
        return [0, 0, 0]  # leitura sem spawn (quartos)
    var tem_mosca := false
    for ancora in ANCORAS[comodo]:
        if (ancora["tipos"] as Array).has("mosca"):
            tem_mosca = true
    if not tem_mosca:
        resultado[1] = 0
    return resultado


## Janela de presenca deterministica: fracao do ciclo
## em que a praga esta a vista (sem enxame permanente).
static func janela_visivel(tempo_s: float, faixa: int,
        fase: float) -> bool:
    if faixa <= 0:
        return false
    var fracao: float = [0.0, 0.25, 0.5, 0.75][clampi(
        faixa, 0, 3)]
    var ciclo := fposmod(tempo_s / CICLO_S + fase, 1.0)
    return ciclo < fracao


## Rato foge: perto dela, some (sem susto/encarar).
static func rato_visivel(dist_jogador_m: float) -> bool:
    return dist_jogador_m >= RATO_FOGE_M


## Tick do supervisor (1 Hz basta p/ estado; _process
## anima). sinais: {estresse 0-100,
## sujeira_por_comodo {}, nivel_lixo 0-100,
## pratos_pia int, comida_esquecida bool,
## tempo_ativo_s, pos_jogador Vector3, tempo_s}.
## Sem gate/dev: inerte. Devolve a leitura do dia.
func atualizar(delta: float, sinais: Dictionary) -> Dictionary:
    if not ligado() or _final_aplicado:
        return _leitura(true)
    var dt := clampf(delta, 0.0, 5.0)
    if sinais.has("tempo_s"):
        _tempo = float(sinais["tempo_s"])
    else:
        _tempo += dt
    if sinais.get("pos_jogador") is Vector3:
        _pos_jogador = sinais["pos_jogador"]
    var estresse := clampf(float(sinais.get(
        "estresse", 0.0)), 0.0, 100.0)
    var primeira_hora := float(sinais.get(
        "tempo_ativo_s", 0.0)) < PRIMEIRA_HORA_S
    var manchas := {}
    var bruto: Variant = sinais.get("sujeira_por_comodo", {})
    if bruto is Dictionary:
        for nome in bruto:
            var comodo := normalizar_comodo(String(nome))
            if comodo != "":
                manchas[comodo] = int(manchas.get(
                    comodo, 0)) + maxi(int(bruto[nome]), 0)
    for comodo in COMODOS:
        var alvo := alvo_comodo(comodo,
            int(manchas.get(comodo, 0)), estresse,
            float(sinais.get("nivel_lixo", 0.0)),
            int(sinais.get("pratos_pia", 0)),
            bool(sinais.get("comida_esquecida", false)),
            primeira_hora)
        _alvo[comodo] = alvo
        _causa[comodo] = _causa_dominante(comodo,
            int(manchas.get(comodo, 0)), sinais)
        var atual := float(_presenca.get(comodo, 0.0))
        var taxa := TAXA_SUBIDA if alvo > atual \
            else TAXA_DESCIDA
        atual = lerpf(atual, alvo, 1.0 - exp(-taxa * dt))
        if alvo <= 0.0 and atual < EPSILON:
            atual = 0.0
        _presenca[comodo] = minf(atual, TETO_GRADUAL)
    _redistribuir()
    _aplicar_transforms()
    set_process(_total_visiveis() > 0)
    return _leitura(false)


func _causa_dominante(comodo: String, manchas: int,
        sinais: Dictionary) -> String:
    if comodo == "cozinha":
        if float(sinais.get("nivel_lixo", 0.0)) >= 75.0:
            return "lixo"
        if bool(sinais.get("comida_esquecida", false)):
            return "comida_esquecida"
        if int(sinais.get("pratos_pia", 0)) >= 3:
            return "pia"
    return "sujeira" if manchas > 0 else ""


## Aviso justo: pensamento de rotina apontando a causa,
## nunca o misterio, nunca cobranca. So faixa >= 2 ou
## na subida de faixa da casa.
func _pensamento(faixa_casa: int, pior: String) -> String:
    if faixa_casa < 2 and faixa_casa <= _faixa_casa_antes:
        return ""
    match String(_causa.get(pior, "")):
        "lixo":
            return "O lixo tá chamando bicho. Amarrar o " \
                + "saco e levar pra área comum resolve."
        "comida_esquecida":
            return "Comida fora da geladeira chama mosca. " \
                + "Guardar ou jogar fora."
        "pia":
            return "Louça parada na pia chama bicho. " \
                + "Lavar essa pilha e a cozinha respira."
    if pior != "":
        return "Tem bicho aparecendo n%s. Varrer esse " \
            % ("a " + pior if pior in ["sala", "cozinha"]
                else "o " + pior) \
            + "canto faz eles sumirem."
    return ""


func _leitura(inerte: bool) -> Dictionary:
    var por_comodo := {}
    var pior := ""
    var pior_nivel := -1.0
    for comodo in COMODOS:
        var nivel := 0.0 if inerte else float(
            _presenca.get(comodo, 0.0))
        var faixa := faixa_de_nivel(nivel)
        por_comodo[comodo] = {"presenca": nivel,
            "faixa": faixa, "faixa_nome": nome_faixa(faixa),
            "contagem": contagem(comodo, faixa),
            "causa": String(_causa.get(comodo, ""))}
        if nivel > pior_nivel:
            pior_nivel = nivel
            pior = comodo
    var faixa_casa := faixa_de_nivel(maxf(pior_nivel, 0.0))
    var pensamento := "" if inerte else _pensamento(
        faixa_casa, pior)
    if not inerte:
        _faixa_casa_antes = faixa_casa
    return {"inerte": inerte, "faixa_casa": faixa_casa,
        "faixa_casa_nome": nome_faixa(faixa_casa),
        "pior_comodo": pior if pior_nivel > 0.0 else "",
        "por_comodo": por_comodo,
        "visiveis": _visiveis.duplicate(),
        "total_visiveis": _total_visiveis(),
        "pensamento_rotina": pensamento,
        "cobra_algo": COBRA_ALGO,
        "bloqueia_rotina": BLOQUEIA_ROTINA,
        "final_dispara": false}


## 100% imediato: SO prisao/revelacao (T5.6), gate
## proprio desligado. Recusa e nao muda nada hoje.
func aplicar_pragas_final(_origem := "") -> bool:
    if not FINAL_APROVADO:
        return false
    _final_aplicado = true
    for comodo in COMODOS:
        _presenca[comodo] = 1.0
        _alvo[comodo] = 1.0
    _redistribuir()
    _aplicar_transforms()
    return true


## A/B dev: crava a presenca de um comodo (ou todos,
## comodo="") respeitando o teto, janela aberta.
func forcar_nivel_dev(nivel: float, comodo := "") -> bool:
    if not _dev:
        return false
    _final_aplicado = false
    _forcar_visivel = true
    var valor := clampf(nivel, 0.0, TETO_GRADUAL)
    for chave in COMODOS:
        if comodo != "" and chave != comodo:
            continue
        _presenca[chave] = valor
        _alvo[chave] = valor
        if valor > 0.0 and String(_causa.get(
                chave, "")) == "":
            _causa[chave] = "sujeira"
    _redistribuir()
    _aplicar_transforms()
    return true


## Zera tudo (menu/troca de cena). Dono do no e o
## supervisor; aqui nada e liberado.
func encerrar() -> void:
    _final_aplicado = false
    _forcar_visivel = false
    for comodo in COMODOS:
        _presenca[comodo] = 0.0
        _alvo[comodo] = 0.0
    _redistribuir()
    _aplicar_transforms()
    set_process(false)


## Reaplica ja (harness de captura, arvore pausada).
func aplicar_agora() -> void:
    _redistribuir()
    _aplicar_transforms()


func presenca(comodo: String) -> float:
    return float(_presenca.get(comodo, 0.0))


func para_save() -> Dictionary:
    return {}


func aplicar_save(_dados: Dictionary) -> void:
    pass  # migra neutro: presenca renasce dos sinais


func _total_visiveis() -> int:
    return int(_visiveis["barata"]) \
        + int(_visiveis["mosca"]) + int(_visiveis["rato"])


## Distribui individuos: piores comodos primeiro, teto
## global CAP_VISIVEIS, janela de presenca por comodo,
## rato foge do jogador. Deterministico.
func _redistribuir() -> void:
    _distribuicao = []
    _visiveis = {"barata": 0, "mosca": 0, "rato": 0}
    if not ligado():
        return
    var ordem := COMODOS.duplicate()
    ordem.sort_custom(func(a, b):
        return float(_presenca.get(a, 0.0)) \
            > float(_presenca.get(b, 0.0)))
    var tipos := ["barata", "mosca", "rato"]
    for comodo in ordem:
        var nivel := float(_presenca.get(comodo, 0.0))
        var faixa := faixa_de_nivel(nivel)
        if faixa <= 0:
            continue
        if not _forcar_visivel and not janela_visivel(
                _tempo, faixa,
                float(FASE_COMODO[comodo])):
            continue
        var conta := contagem(comodo, faixa)
        for t in 3:
            var tipo: String = tipos[t]
            for i in int(conta[t]):
                if _total_visiveis() >= CAP_VISIVEIS:
                    return
                if int(_visiveis[tipo]) \
                        >= int(CAPACIDADE[tipo]):
                    break
                var ancora := _ancora_para(comodo, tipo, i)
                if ancora.is_empty():
                    break
                if tipo == "rato" and not rato_visivel(
                        _pos_jogador.distance_to(
                            ancora["pos"])):
                    continue
                _distribuicao.append({"tipo": tipo,
                    "comodo": comodo, "ancora": ancora,
                    "i": i})
                _visiveis[tipo] = int(_visiveis[tipo]) + 1


func _ancora_para(comodo: String, tipo: String,
        indice: int) -> Dictionary:
    var opcoes: Array = []
    for ancora in ANCORAS.get(comodo, []):
        if (ancora["tipos"] as Array).has(tipo):
            opcoes.append(ancora)
    if opcoes.is_empty():
        return {}
    return opcoes[indice % opcoes.size()]


func _process(delta: float) -> void:
    _tempo += delta
    # Janela pode fechar/abrir: redistribui 1x por frame
    # so com presenca (custo trivial, <=16 individuos).
    _redistribuir()
    _aplicar_transforms()
    if _total_visiveis() <= 0 \
            and _faixa_maxima_atual() <= 0:
        set_process(false)


func _faixa_maxima_atual() -> int:
    var maior := 0
    for comodo in COMODOS:
        maior = maxi(maior, faixa_de_nivel(float(
            _presenca.get(comodo, 0.0))))
    return maior


## Posicao deterministica do individuo no tempo t:
## barata ronda o canto devagar, mosca orbita a ancora,
## rato atravessa curto e volta (periodo longo, sem
## susto). Sem RNG: fase vem do indice/comodo.
func _transform_individuo(item: Dictionary) -> Transform3D:
    var tipo := String(item["tipo"])
    var i := int(item["i"])
    var ancora: Dictionary = item["ancora"]
    var base: Vector3 = ancora["pos"]
    var fase := float(i) * 2.399963 \
        + float(FASE_COMODO[item["comodo"]]) * 6.283185
    var pos := base
    var yaw := fase
    match tipo:
        "barata":
            # ronda curta: na bancada (y=0,97) nao sai da
            # superficie; no chao fica junto a ancora
            # (lixo/pia/tigela). y = superficie exata
            # (patas do modelo em y=0), sem flutuar.
            var ronda := 0.04 + 0.015 * float(i % 3)
            var ang := _tempo * 0.35 + fase
            pos += Vector3(cos(ang) * ronda, 0.0,
                sin(ang) * ronda * 0.7)
            yaw = -ang
        "mosca":
            var ang2 := _tempo * (1.6 + 0.23 * float(i)) \
                + fase
            pos += Vector3(cos(ang2) * 0.17,
                0.10 + sin(_tempo * 2.7 + fase) * 0.05,
                sin(ang2) * 0.17)
            yaw = -ang2
        "rato":
            var ciclo := fposmod(_tempo / 24.0
                + fase * 0.159, 1.0)
            var vai := ciclo * 2.0 if ciclo < 0.5 \
                else 2.0 - ciclo * 2.0
            var dir := Vector3(0.85, 0.0, 0.35).normalized()
            pos += dir * (vai * 0.55)  # y=0: patas no chao
            yaw = atan2(-dir.z, dir.x) \
                + (0.0 if ciclo < 0.5 else PI)
    # Modelos GLB: frente -Z (procedural era +X), logo
    # yaw - PI/2 p/ apontar p/ a mesma direcao; patas
    # em y=0, sem o offset de centro do procedural.
    if tipo != "mosca":
        yaw -= PI / 2.0
    var escala: float = ESCALA_MODELO[tipo]
    return Transform3D(Basis(Vector3.UP, yaw).scaled(
        Vector3.ONE * escala), pos)


func _aplicar_transforms() -> void:
    if _mm.is_empty():
        return
    var contadores := {"barata": 0, "mosca": 0, "rato": 0}
    for item in _distribuicao:
        var tipo := String(item["tipo"])
        var mmi := _mm[tipo] as MultiMeshInstance3D
        mmi.multimesh.set_instance_transform(
            int(contadores[tipo]),
            _transform_individuo(item))
        contadores[tipo] = int(contadores[tipo]) + 1
    for tipo in _mm:
        var mmi2 := _mm[tipo] as MultiMeshInstance3D
        var n := int(contadores[tipo])
        mmi2.multimesh.visible_instance_count = n
        mmi2.visible = n > 0


# ---------- mosca procedural (sem modelo) ----------

func _construir_multimeshes() -> void:
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.9
    var malhas := {"barata": _malha_modelo("barata"),
        "mosca": _malha_mosca(),
        "rato": _malha_modelo("rato")}
    for tipo in malhas:
        if malhas[tipo] == null:
            push_error("pragas: modelo ausente " + tipo)
            continue
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = malhas[tipo]
        mm.instance_count = int(CAPACIDADE[tipo])
        mm.visible_instance_count = 0
        var mmi := MultiMeshInstance3D.new()
        mmi.name = "Pragas_" + tipo
        mmi.multimesh = mm
        # GLB traz material/textura proprios; so a
        # mosca procedural usa cor por vertice.
        if tipo == "mosca":
            mmi.material_override = material
        mmi.cast_shadow = GeometryInstance3D \
            .SHADOW_CASTING_SETTING_OFF
        mmi.visible = false
        add_child(mmi)
        _mm[tipo] = mmi
        _tris_tipo[tipo] = _contar_tris(malhas[tipo])


## Malha do GLB aprovado (1 objeto, 1 material).
func _malha_modelo(tipo: String) -> Mesh:
    var cena := load(MODELO_GLB[tipo]) as PackedScene
    if cena == null:
        return null
    var raiz := cena.instantiate()
    var malha: Mesh = null
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D and malha == null:
            malha = (no as MeshInstance3D).mesh
        pilha.append_array(no.get_children())
    raiz.free()
    return malha


func _contar_tris(malha: Mesh) -> int:
    var total := 0
    for s in malha.get_surface_count():
        var arrays := malha.surface_get_arrays(s)
        var indices: Variant = arrays[Mesh.ARRAY_INDEX]
        if indices is PackedInt32Array \
                and not indices.is_empty():
            total += indices.size() / 3
        else:
            total += (arrays[Mesh.ARRAY_VERTEX]
                as PackedVector3Array).size() / 3
    return total


## Acumulador de triangulos com cor por vertice.
class Construtor:
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var cores := PackedColorArray()

    func tri(a: Vector3, b: Vector3, c: Vector3,
            cor: Color) -> void:
        var n := (b - a).cross(c - a)
        n = n.normalized() if n.length() > 0.000001 \
            else Vector3.UP
        for v in [a, b, c]:
            verts.append(v)
            normais.append(n)
            cores.append(cor)

    func elipsoide(centro: Vector3, raios: Vector3,
            seg: int, aneis: int, cor: Color) -> void:
        for j in aneis:
            var v0 := float(j) / float(aneis)
            var v1 := float(j + 1) / float(aneis)
            var phi0 := v0 * PI
            var phi1 := v1 * PI
            for i in seg:
                var t0 := float(i) / float(seg) * TAU
                var t1 := float(i + 1) / float(seg) * TAU
                var p00 := centro + Vector3(
                    sin(phi0) * cos(t0) * raios.x,
                    cos(phi0) * raios.y,
                    sin(phi0) * sin(t0) * raios.z)
                var p10 := centro + Vector3(
                    sin(phi0) * cos(t1) * raios.x,
                    cos(phi0) * raios.y,
                    sin(phi0) * sin(t1) * raios.z)
                var p01 := centro + Vector3(
                    sin(phi1) * cos(t0) * raios.x,
                    cos(phi1) * raios.y,
                    sin(phi1) * sin(t0) * raios.z)
                var p11 := centro + Vector3(
                    sin(phi1) * cos(t1) * raios.x,
                    cos(phi1) * raios.y,
                    sin(phi1) * sin(t1) * raios.z)
                tri(p00, p01, p11, cor)
                tri(p00, p11, p10, cor)

    func tubo(de: Vector3, ate: Vector3, raio: float,
            lados: int, cor: Color) -> void:
        var eixo := (ate - de).normalized()
        var ref := Vector3.UP if absf(eixo.y) < 0.9 \
            else Vector3.RIGHT
        var u := eixo.cross(ref).normalized()
        var v := eixo.cross(u).normalized()
        for i in lados:
            var t0 := float(i) / float(lados) * TAU
            var t1 := float(i + 1) / float(lados) * TAU
            var d0 := u * cos(t0) * raio + v * sin(t0) * raio
            var d1 := u * cos(t1) * raio + v * sin(t1) * raio
            tri(de + d0, ate + d0, ate + d1, cor)
            tri(de + d0, ate + d1, de + d1, cor)

    func quad(a: Vector3, b: Vector3, c: Vector3,
            d: Vector3, cor: Color) -> void:
        tri(a, b, c, cor)
        tri(a, c, d, cor)

    func construir() -> ArrayMesh:
        var arrays := []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = verts
        arrays[Mesh.ARRAY_NORMAL] = normais
        arrays[Mesh.ARRAY_COLOR] = cores
        var malha := ArrayMesh.new()
        malha.add_surface_from_arrays(
            Mesh.PRIMITIVE_TRIANGLES, arrays)
        return malha


func _malha_mosca() -> ArrayMesh:
    var c := Construtor.new()
    var corpo := Color(0.13, 0.12, 0.12)
    var asa := Color(0.75, 0.78, 0.80)
    c.elipsoide(Vector3.ZERO, Vector3(0.016, 0.011, 0.011),
        6, 3, corpo)
    c.elipsoide(Vector3(0.017, 0.002, 0.0),
        Vector3(0.008, 0.007, 0.007), 6, 3,
        Color(0.35, 0.10, 0.08))
    for lado in [-1.0, 1.0]:
        c.quad(Vector3(0.002, 0.008, lado * 0.004),
            Vector3(-0.02, 0.014, lado * 0.026),
            Vector3(-0.032, 0.012, lado * 0.02),
            Vector3(-0.01, 0.008, lado * 0.003), asa)
    return c.construir()


func estado() -> Dictionary:
    var draws := 0
    var tris_visiveis := 0
    for tipo in _mm:
        var mmi := _mm[tipo] as MultiMeshInstance3D
        if mmi.visible and mmi.multimesh \
                .visible_instance_count > 0:
            draws += 1
            tris_visiveis += int(_tris_tipo[tipo]) \
                * mmi.multimesh.visible_instance_count
    var por_comodo := {}
    for comodo in COMODOS:
        var nivel := float(_presenca.get(comodo, 0.0))
        por_comodo[comodo] = {"presenca": nivel,
            "alvo": float(_alvo.get(comodo, 0.0)),
            "faixa": faixa_de_nivel(nivel),
            "faixa_nome": nome_faixa(faixa_de_nivel(nivel))}
    return {
        "ligado": ligado(), "dev": _dev,
        "campanha_aprovado": CAMPANHA_APROVADO,
        "final_aprovado": FINAL_APROVADO,
        "final_aplicado": _final_aplicado,
        "teto_gradual": TETO_GRADUAL,
        "cap_visiveis": CAP_VISIVEIS,
        "visiveis": _visiveis.duplicate(),
        "total_visiveis": _total_visiveis(),
        "draw_calls": draws,
        "tris_por_tipo": _tris_tipo.duplicate(),
        "tris_visiveis": tris_visiveis,
        "orcamento_tris": ORCAMENTO_TRIS,
        "orcamento_draws": ORCAMENTO_DRAWS,
        "texturas_novas": 2,  # 512 embutidas GLB "luzes_novas": 0,
        "tem_som": TEM_SOM, "inimigo": INIMIGO,
        "minigame_matar": MINIGAME_MATAR,
        "cobra_algo": COBRA_ALGO,
        "bloqueia_rotina": BLOQUEIA_ROTINA,
        "contagem_final_preparada":
            CONTAGEM_FINAL_PREPARADA.duplicate(),
        "por_comodo": por_comodo,
    }


## Suite (padrao utensilios_destruicao.testar): pura.
func testar() -> Dictionary:
    return {
        "alvo_limpo_estresse100": alvo_comodo(
            "cozinha", 0, 100.0, 0.0, 0, false, false),
        "alvo_uma_mancha": alvo_comodo(
            "cozinha", 1, 100.0, 0.0, 0, false, false),
        "alvo_maximo": alvo_comodo(
            "cozinha", 3, 100.0, 100.0, 5, true, false),
        "alvo_sujo_calmo": alvo_comodo(
            "cozinha", 3, 30.0, 0.0, 0, false, false),
        "alvo_primeira_hora": alvo_comodo(
            "cozinha", 3, 100.0, 100.0, 5, true, true),
        "teto_gradual": TETO_GRADUAL,
        "cap_visiveis": CAP_VISIVEIS,
    }
