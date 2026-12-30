extends Node3D
## Gato do Lukas (black_cat_3d_model__1.glb, Tripo preto de olho
## verde, textura original) rigado por codigo em
## ~/workspace/blender/scripts/gato_rig.py: esqueleto quadrupede
## de 26 ossos (coluna/pescoco/cabeca/orelhas, 4 patas com
## ombro-cotovelo-pata e coxa-canela-pata, cauda de 6 ossos),
## pesos por distancia e animacoes idle/andar/sentar/pular/deitar
## em assets/gato.glb. O arquivo dele NAO tinha esqueleto (nem o
## gato.obj, mesmo modelo sem textura): o rig foi feito aqui.
## Modelo em tamanho real (0,32 m na orelha), cabeca em +X local.
##
## 4 ROTINAS em ronda (pedido do Lukas 2026-12-26), em ciclo:
##   R1 senta na sala, senta no corredor, deita na sala
##   R2 sobe na mesa de jantar, sobe no sofa, sobe nas
##      bancadas da cozinha e desce (pulos com arco + animacao)
##   R3 segue a crianca
##   R4 segue a mae
## Anda por um grafo de pontos seguros da planta (sem atravessar
## parede/movel); portas fechadas bloqueiam o trecho — ele
## espera sentado ou escolhe outro ponto, nunca atravessa.
## Sem trajetoria embutida: quem move o gato e so esta rotina.
##
## K15 (onda 3 lista 3): sonecas longas de dia dentro das
## rotinas que ja existem (R1 sol da janela + cama, R2 sofa;
## cama/sofa inacessiveis caem pro sol da janela) e anti-preso
## de verdade: destino atras de porta fechada vira espera
## sentado no ponto alcancavel mais perto da porta (nunca
## fila de acoes impossiveis), porta que fecha no meio do
## caminho para o trecho (nunca atravessa), seguir sem rota
## por 6 s vira soneca onde esta, e um vigia de progresso
## replana se ele andar sem sair do lugar. Dormir le como
## gato: deitar lento, respiracao no corpo, Zzz subindo;
## filho chegando perto acorda (ponte pro K20).
##
## Bugfix bancada (playtest Lukas 2026-12-27): tigela cheia
## com o gato no alto (bancada/mesa/sofa) congelava ele la:
## o _descer entra na FRENTE do comer_tigela na fila, o
## vigia do quer_comer so olhava a cabeca da fila e chamava
## ir_comer de novo a cada frame, descartando o _descer
## antes do primeiro passo do pulo. Correcao: o vigia so
## rechama se nao houver comer_tigela em NENHUM lugar da
## fila, e o vigia de progresso agora cobre pular/andar_ate
## (pulo congelado pousa e avanca; andar_ate preso pula pra
## acao seguinte, que na bancada e o pulo de descer).

signal comeu  # Fase C: terminou de comer na tigela
signal desistiu_comer  # Correcao C2: porta fechada, tigela cheia
signal fucou_lixo  # K34: fucou o saco cheio (modulo cria a divida)
## K20 (filho x gato): desfechos legiveis sem texto. Quem
## chama e o modulo do filho/supervisor; o gato so reage.
signal carinho_recebido
signal brincadeira_terminou(completou: bool, pulos: int)
signal fugiu(ancora: String, chegou: bool)
signal acordou_por_filho(ficou: bool)
## T1.3 (Lista 4): gato encarando o vazio (desconforto
## A/B, aprovacao final do Lukas pendente; causa nao
## canonizada). terminou emite motivo "terminou" na saida
## natural ou o motivo do cancelamento/preempcao.
signal encarando_iniciou
signal encarando_terminou(motivo: String)
## T2.3 (Lista 4): gato como sensor — POSSIBILIDADE EM
## DISCUSSÃO, comportamento NAO aprovado pelo Lukas e
## causa NAO canonizada (nao e gato fantasma, nao prova
## que percebe/protege; leitura inocente completa: gato
## ouviu algo / quis ficar perto / desviou de algo).
## INERTE em campanha: nada chama iniciar_sensor na
## rotina; so o A/B dev (F4 em build debug, ou arg
## --gato-sensor-ab explicito) encena, ciclando as 3
## variantes p/ ele aprovar/rejeitar uma a uma.
signal sensor_iniciou(modo: String)
signal sensor_terminou(motivo: String)

const VELOCIDADE := 0.60
const VELOCIDADE_SEGUIR := 0.72
const DISTANCIA_SEGUIR := 0.55
const ACELERACAO := 2.0
const FREIO := 3.0
const GIRO_MAX := 3.4
## Velocidade natural do ciclo andar (passada ~0,31 m em 0,83 s):
## speed_scale acompanha a velocidade do corpo sem patinar.
const VEL_NATURAL := 0.37
## K20: fuga legivel (~2x o andar, sem virar teleporte) e
## brincadeira um pouco mais viva que seguir.
const VELOCIDADE_FUGA := 1.15
const VELOCIDADE_BRINCAR := 0.85
const TIPOS_K20 := ["carinho", "brincar", "fugir", "acordando"]
const ANIMACOES := [&"idle", &"andar", &"sentar", &"pular", &"deitar"]

## Pontos do grafo na planta do Blender (x, y, altura).
const PONTOS := {
    "sala_centro": Vector3(2.25, 3.05, 0.0),
    "sala_oeste": Vector3(1.02, 3.08, 0.0),
    "sala_sul": Vector3(2.25, 0.48, 0.0),
    "sala_leste": Vector3(3.52, 1.50, 0.0),
    "sala_norte": Vector3(3.35, 3.40, 0.0),
    "frente_sofa": Vector3(2.22, 1.50, 0.0),
    "cozinha_leste": Vector3(3.35, 4.80, 0.0),
    "cozinha_oeste": Vector3(0.85, 4.55, 0.0),
    "abertura": Vector3(4.15, 3.38, 0.0),
    "corredor": Vector3(5.00, 3.00, 0.0),
    "corredor_sul": Vector3(5.00, 1.60, 0.0),
    # K11: fim do corredor, em frente as tigelas (parede
    # oeste, ao lado da porta do banheiro)
    "corredor_fim": Vector3(5.10, 0.72, 0.0),
    "corredor_norte": Vector3(5.00, 4.30, 0.0),
    "banheiro": Vector3(6.05, 1.60, 0.0),
    "quarto_principal": Vector3(6.30, 4.30, 0.0),
    "qp_sul": Vector3(6.30, 3.55, 0.0),
    "qp_porta_q2": Vector3(8.40, 3.58, 0.0),
    "quarto_2": Vector3(8.40, 2.65, 0.0),
}
const LIGACOES := {
    "sala_centro": ["sala_oeste", "sala_sul", "sala_norte",
        "frente_sofa"],
    "sala_oeste": ["sala_centro", "cozinha_oeste"],
    "sala_sul": ["sala_centro", "frente_sofa"],
    "sala_leste": ["sala_norte"],
    "sala_norte": ["sala_centro", "sala_leste", "cozinha_leste",
        "abertura"],
    "frente_sofa": ["sala_centro", "sala_sul"],
    "cozinha_leste": ["sala_norte"],
    "cozinha_oeste": ["sala_oeste"],
    "abertura": ["sala_norte", "corredor"],
    "corredor": ["abertura", "corredor_sul", "corredor_norte"],
    "corredor_sul": ["corredor", "banheiro", "corredor_fim"],
    "corredor_fim": ["corredor_sul"],
    "corredor_norte": ["corredor", "quarto_principal"],
    "banheiro": ["corredor_sul"],
    "quarto_principal": ["corredor_norte", "qp_sul"],
    "qp_sul": ["quarto_principal", "qp_porta_q2"],
    "qp_porta_q2": ["qp_sul", "quarto_2"],
    "quarto_2": ["qp_porta_q2"],
}
## Trechos que so passam com a porta aberta: "a|b" -> id da porta.
const TRECHOS_PORTA := {
    "corredor_sul|banheiro": "banheiro",
    "corredor_norte|quarto_principal": "quarto_principal",
    "qp_porta_q2|quarto_2": "quarto_2",
}
## Topos fixos (bancada em L da cozinha, tampo a 0,96 m).
const BANCADA_OESTE := Vector3(1.55, 5.60, 0.98)
const BANCADA_LESTE := Vector3(3.55, 5.60, 0.98)

var ativo := true
var mae: Node3D
var filho: Node3D
var porta_aberta: Callable  # (id) -> bool, ligado pelo main.gd
var info_peca: Callable     # (id) -> {colocada, planta, yaw, base}
var rotina := 1
var estado := "parado"  # parado/andando/pulando/seguindo/esperando/comendo
var quer_comer := false  # Fase C: tigela cheia, intencao registrada
var comendo := false
var bebendo := false  # K11: depois de comer, bebe na tigela ao lado
var comer_esperando_porta := false  # desistiu/esperando a porta abrir
# K15: soneca de dia (estado "dormindo") + anti-preso
var dormindo := false
var soneca_local := ""       # sol da janela / sofa / cama / onde deu
var sonecas_feitas := 0
var acordadas_filho := 0
var desvios_preso := 0       # vigia de progresso replano
var esperas_porta := 0       # destino virou espera na porta

var _fila: Array = []
var _acao_iniciada := false
var _caminho: Array = []     # nomes de PONTOS ainda por andar
var _timer := 0.0
var _vel_atual := 0.0
var _yaw := 0.0
var _yaw_alvo := 0.0
var _pulo_de := Vector3.ZERO
var _pulo_para := Vector3.ZERO
var _pulo_t := 0.0
var _pulo_dur := 0.6
var _replanejar := 0.0
var _tigela_alvo := Vector3.ZERO  # Correcao C2: volta depois
var _tigela_tempo := 6.0
var _comer_cooldown := 0.0  # proxima checagem da porta
var _tocador: AnimationPlayer
var _anim_atual: StringName = &""
var _anim_manual := false  # tocar_animacao/posicionar seguram a pose
var _ultimo_ponto := ""    # K15: trecho atual do caminho (porta)
var _caminho_bloqueado := false
var _vigia_t := 0.0        # K15: progresso do andar (anti-preso)
var _vigia_pos := Vector3.ZERO
var _vigia_acao: Dictionary = {}  # acao vigiada (troca zera)
var _sem_progresso := 0.0
var _seguir_sem_rota_t := 0.0
var _interacao := ""  # K20: tipo em curso ("" = ronda/soneca)
var _sono_pesado := false  # K20: dormir junto nao acorda
var _k20_vigia_pos := Vector3.ZERO
var _k20_vigia_t := 0.0
var _respiracao_t := 0.0
var _zzz: Label3D
var _escala_base := Vector3.ONE
var _encarando := false  # T1.3: acao encarando na fila
var encaradas := 0       # T1.3: contador so p/ check/dev
var _sensor := false     # T2.3: acao sensor na fila
var _sensor_cooldown := 0.0  # T2.3: pausa entre reacoes
var _sensor_dev_indice := 0  # T2.3: ciclo de variantes F4
var sensores := 0        # T2.3: contador so p/ check/dev
## T2.3: variantes do A/B (ordem do ciclo dev F4).
const MODOS_SENSOR := ["ouviu_comodo", "perto_filho",
    "evita_ponto"]

func _ready() -> void:
    add_to_group("gato_npc")
    _escala_base = scale
    _preparar_animacao()
    # K15: Zzz da soneca (so aparece dormindo; 0 tris)
    _zzz = Label3D.new()
    _zzz.name = "ZzzSoneca"
    _zzz.text = "z z z"
    _zzz.font_size = 64
    _zzz.pixel_size = 0.0022
    _zzz.modulate = Color(0.75, 0.85, 1.0, 0.9)
    _zzz.outline_size = 8
    _zzz.outline_modulate = Color(0.10, 0.10, 0.25, 0.8)
    _zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _zzz.position = Vector3(0.0, 0.42, 0.0)
    _zzz.visible = false
    add_child(_zzz)
    position = _ponto3d("sala_centro")
    _yaw = _yaw_para(Vector3(0.0, 0.0, -1.0))
    _yaw_alvo = _yaw
    rotation.y = _yaw
    _iniciar_ronda(1)

func definir_ativo(valor: bool) -> void:
    ativo = valor
    if valor:
        _anim_manual = false
    else:
        _vel_atual = 0.0
        # T1.3: desativar no meio (mercado/cutscene/teste)
        # encerra o encarar e restaura a fila, sem congelar
        encerrar_encarando("desativado")
        encerrar_sensor("desativado")

func iniciar_ronda(qual := 1) -> void:
    _anim_manual = false
    _iniciar_ronda(qual)

func _iniciar_ronda(qual: int) -> void:
    encerrar_encarando("ronda_reiniciada")
    encerrar_sensor("ronda_reiniciada")
    _interacao = ""
    _sono_pesado = false
    rotina = clampi(qual, 1, 4)
    _montar_fila()

## Fase C (C7): tigela cheia chama o gato. Interrompe a ronda
## (desce do movel se estiver no alto), vai ate a tigela pelo
## grafo, come olhando pra ela e retoma a ronda na rotina
## seguinte. Com o gato inativo (teste/screenshot), a intencao
## fica registrada na fila e ele vai quando ativar -- sem
## travar ronda nenhuma.
func ir_comer(pos_tigela: Vector3, tempo := 6.0) -> bool:
    # T1.3: tigela cheia preempta o encarar na hora (sinal
    # avisa o supervisor p/ cancelar o motor); quer_comer
    # nunca fica preso atras do desconforto
    encerrar_encarando("tigela")
    encerrar_sensor("tigela")
    quer_comer = true
    comer_esperando_porta = false
    _tigela_alvo = pos_tigela
    _tigela_tempo = tempo
    _anim_manual = false
    _interacao = ""
    _sono_pesado = false
    dormindo = false
    soneca_local = ""
    _fila = [{"tipo": "comer_tigela", "alvo": pos_tigela,
        "tempo": tempo, "tentativas": 0}]
    _acao_iniciada = false
    _caminho.clear()
    return true

## A rota ate a tigela esta livre agora? (aviso/prompt
## honestos da rotina, Correcao C5)
func rota_livre_para_tigela() -> bool:
    if not quer_comer:
        return false
    var frente := _frente_tigela(_tigela_alvo)
    if position.distance_to(frente) <= 1.5:
        return true
    return not _rota(_ponto_mais_perto(position),
        "corredor_fim").is_empty()


## K11: tigelas encostadas na parede oeste do corredor;
## o gato chega pelo leste, de frente p/ a parede.
func _frente_tigela(tigela: Vector3) -> Vector3:
    var frente := tigela + Vector3(0.34, 0.0, 0.0)
    frente.y = 0.0
    return frente

func esta_comendo() -> bool:
    return comendo


## K15: dormindo de dia agora? (soneca longa, nao pose solta)
func esta_dormindo() -> bool:
    return dormindo

# ---------- K20: API publica filho x gato ----------
## Contrato p/ o modulo do filho (Agente A) e o supervisor.
## Regras de fila (licao da bancada): chamar de novo a MESMA
## interacao em curso devolve false e NAO reinicia nem
## descarta a acao; fugir/acordar preemptam carinho/brincar/
## soneca; carinho/brincar nao interrompem comer nem fuga.
## Ao terminar, a ronda/soneca atras na fila retoma.
## Sem HUD, sem texto, sem som novo: so corpo (pose/rota).

## Fica onde esta, senta e depois deita olhando pra quem
## fez carinho. Dormindo, nao acorda (true, soneca segue e
## vira sono pesado: filho perto nao acorda mais).
func receber_carinho(duracao := 4.0,
        de_posicao := Vector3.INF) -> bool:
    if dormindo:
        _sono_pesado = true
        return true
    if comendo or _interacao in ["carinho", "fugir"]:
        return false
    var de := de_posicao
    if de == Vector3.INF:
        de = filho.global_position if filho else position \
            + Vector3(0.5, 0.0, 0.0)
    return _inserir_interacao({"tipo": "carinho",
        "tempo": maxf(duracao, 0.5), "de": de, "pose": "sentar"})

## Aproxima do alvo (Vector3 ou Node3D vivo, ex. o filho),
## pula curto ao lado, senta olhando e repete ate a duracao.
## Porta fechada no caminho: desiste suave (completou=false).
func brincar_com_filho(alvo: Variant, duracao := 7.0) -> bool:
    if comendo or dormindo or _interacao in ["brincar", "fugir"]:
        return false
    var acao := {"tipo": "brincar", "tempo": maxf(duracao, 1.0),
        "pulos": 0, "lado": 1.0, "tentativas": 0}
    if alvo is Node3D:
        acao["alvo_no"] = alvo
    elif alvo is Vector3:
        acao["alvo_pos"] = alvo
    else:
        return false
    return _inserir_interacao(acao)

## Corre pra ancora segura do grafo longe da ameaca (puxao
## de rabo etc.): so rota alcancavel com as portas como
## estao — porta fechada = ancora do mesmo lado, nunca
## atravessa parede nem teleporta. Vigia K15 + watchdog
## proprio: sem progresso, replaneja; persistindo, senta
## onde esta (chegou=false), nunca preso.
func fugir_de(posicao_ameaca: Vector3) -> bool:
    if _interacao == "fugir":
        return false
    return _inserir_interacao({"tipo": "fugir",
        "ameaca": posicao_ameaca, "ancora": "", "tentativas": 0})

## Soneca sob demanda (mesma acao K15 da ronda): ancora
## "sala_sul" (sol), "sofa_topo", "cama_topo", outro ponto
## do grafo, ou "" = sol da janela. Reserva K15 vale.
func iniciar_soneca(ancora := "", duracao := 30.0) -> bool:
    if comendo or dormindo or _interacao != "":
        return false
    encerrar_sensor("soneca")  # T2.3: soneca preempta
    var acao := {"tipo": "soneca", "espera": maxf(duracao, 2.0),
        "reserva": "sala_sul", "espera_reserva": 12.0}
    match ancora:
        "", "sala_sul":
            acao["ponto"] = "sala_sul"
            acao["local"] = "sol da janela"
        "sofa_topo", "frente_sofa":
            acao["ponto"] = "frente_sofa"
            acao["topo"] = "sofa_topo"
            acao["local"] = "sofá"
        "cama_topo", "quarto_principal":
            acao["ponto"] = "quarto_principal"
            acao["topo"] = "cama_topo"
            acao["local"] = "cama"
        _:
            if not PONTOS.has(ancora):
                return false
            acao["ponto"] = ancora
            acao["local"] = "onde deu"
    _anim_manual = false
    _fila.insert(1 if _pulando_agora() else 0, acao)
    if not _pulando_agora():
        _acao_iniciada = false
        _caminho.clear()
    return true

## Filho acordou o gato: senta (acordando, 1,2 s) e fica
## olhando pra ele (ficar=true, relacao boa) ou sai andando
## pra ancora longe (ficar=false). false se nao dormia.
## Encerra a soneca em curso (a ronda atras retoma).
func acordar_por_filho(ficar := true) -> bool:
    if not dormindo:
        return false
    var de := filho.global_position if filho else position
    acordadas_filho += 1
    return _inserir_interacao({"tipo": "acordando",
        "ficar": ficar, "de": de, "tempo": 1.2,
        "pose": "sentar"})

## Dormir junto: chamar ANTES de o filho chegar perto —
## sem isso a ponte K15 acorda a soneca a <0,75 m. Com
## sono pesado ele segue dormindo (Zzz/respiracao) ate a
## soneca acabar ou acordar_por_filho explicito.
func permitir_dormir_junto() -> bool:
    if not dormindo:
        return false
    _sono_pesado = true
    return true

## Onde dorme ("sol da janela"/"sofá"/"cama"/"onde deu")
## ou "" se acordado.
func onde_dorme() -> String:
    return soneca_local if dormindo else ""

## Dormindo com espaco livre ao lado pro filho deitar/
## sentar junto (chao, sofa ou cama; sem parede no meio).
func dormir_perto_ok() -> bool:
    return dormindo and espaco_ao_lado() != Vector3.INF

## Ponto livre ao lado do gato dormindo, na mesma altura
## (INF se nao ha). E onde o filho pode se ajeitar.
func espaco_ao_lado() -> Vector3:
    if not dormindo:
        return Vector3.INF
    var frente := Vector3(cos(_yaw), 0.0, -sin(_yaw))
    var lado := Vector3(-frente.z, 0.0, frente.x)
    for dir in [lado, -lado, frente, -frente]:
        var ponto: Vector3 = position + dir * 0.55
        ponto.y = position.y
        if _linha_livre(ponto):
            return ponto
    return Vector3.INF

## Estado consultavel num lugar so (sem o A fuçar internos).
func estado_k20() -> Dictionary:
    return {
        "estado": estado,
        "interacao": _interacao,
        "dormindo": dormindo,
        "onde_dorme": onde_dorme(),
        "dormir_perto_ok": dormir_perto_ok(),
        "espaco_ao_lado": espaco_ao_lado(),
        "sono_pesado": _sono_pesado,
        "posicao": position,
        "animacao": String(_anim_atual),
        "comendo": comendo,
    }

## Mae interveio (K21/K22) ou cena cancelada: encerra a
## interacao K20 em curso sem quebrar a fila e retoma a
## ronda. Nao acorda soneca da ronda (isso e acordar_*).
func cancelar_interacao() -> bool:
    if _interacao == "":
        return false
    for i in range(mini(_fila.size(), 2)):
        if String(_fila[i].get("tipo", "")) == _interacao:
            _fila.remove_at(i)
            break
    _interacao = ""
    _caminho.clear()
    _vel_atual = 0.0
    estado = "parado"
    if _fila.is_empty():
        _montar_fila()
    _acao_iniciada = not _fila.is_empty() \
        and _fila[0].has("fase")
    return true

# ---------- T1.3: gato encarando o vazio (A/B) ----------
## Contrato p/ o supervisor ligar no motor_inconsistencia
## (logica_dia): evento iniciou gato_encarando ->
## iniciar_encarando(duracao_s do evento); terminou/
## cancelou -> encerrar_encarando(motivo) (idempotente:
## false = ja tinha encerrado sozinho, nao e erro).
## Se iniciar devolver false (gato indisponivel), o
## supervisor cancela o motor com motivo
## "gato_indisponivel" p/ um-por-vez nao dessincronizar.
## Sem HUD/prompt/som novo, sem punicao, sem colisao nova:
## ele para onde esta (so chao, nunca bancada/mesa/sofa),
## senta relaxado e encara um ponto vazio; nos ultimos
## 0,8 s sai com idle (alongar/bocejo reusando animacao
## existente) e a rotina atras na fila retoma replanda
## a rota de onde ele esta. Cancelar sai na hora, sem a
## fase de saida. Tigela/lixo/interacao K20/ronda nova/
## desativar preemptam com sinal encarando_terminou.

## Pode encenar agora? (supervisor pode usar p/ montar o
## bloqueado do contexto; tigela vazia quem sabe e a
## logica, nao o gato)
func pode_encarar() -> bool:
    return ativo and not _encarando and not _sensor \
        and not comendo \
        and not bebendo and not dormindo \
        and not quer_comer and _interacao == "" \
        and not _pulando_agora() and position.y <= 0.25

func esta_encarando() -> bool:
    return _encarando

func tempo_restante_encarando() -> float:
    if not _encarando or _fila.is_empty():
        return 0.0
    return maxf(float(_fila[0].get("restante", 0.0)), 0.0)

## duracao clampada 0,5-6,0 s (ficha: max 6 s; intensidade
## 0,5 do motor ja chega como 3 s). alvo INF = ponto vazio
## deterministico a frente-lado do olhar atual (sem RNG).
func iniciar_encarando(duracao := 5.0,
        alvo := Vector3.INF) -> bool:
    if not pode_encarar():
        return false
    var ponto := alvo
    if ponto == Vector3.INF:
        var dir := Vector3(cos(_yaw), 0.0, -sin(_yaw)) \
            .rotated(Vector3.UP, deg_to_rad(50.0))
        ponto = position + dir * 2.0
    ponto.y = position.y
    # acao interrompida replana ao retomar (fase apagada:
    # rota recalculada de onde ele parou, sem caminho velho)
    if not _fila.is_empty():
        _fila[0].erase("fase")
    _anim_manual = false
    _fila.insert(0, {"tipo": "encarando",
        "tempo": clampf(duracao, 0.5, 6.0),
        "restante": clampf(duracao, 0.5, 6.0),
        "alvo": ponto})
    _acao_iniciada = false
    _caminho.clear()
    _vel_atual = 0.0
    _encarando = true
    encaradas += 1
    estado = "encarando"
    encarando_iniciou.emit()
    return true

## Saida limpa imediata (cancelou do motor, preempcao ou
## fim natural via _acao_encarando). Restaura a fila:
## rotina atras retoma; fila vazia remonta a ronda.
func encerrar_encarando(motivo := "cancelou") -> bool:
    if not _encarando:
        return false
    _encarando = false
    for i in range(_fila.size()):
        if String(_fila[i].get("tipo", "")) == "encarando":
            _fila.remove_at(i)
            break
    _caminho.clear()
    _vel_atual = 0.0
    estado = "parado"
    if _fila.is_empty():
        _montar_fila()
    _acao_iniciada = not _fila.is_empty() \
        and _fila[0].has("fase")
    encarando_terminou.emit(motivo)
    return true

# ---------- T2.3: gato como sensor (A/B dev) ----------
## Reage ANTES da mae a um estimulo domestico ambiguo,
## em pe (idle/andar reusados, distinto do encarando
## sentado da T1.3), sem HUD/prompt/som novo/miaudo:
##  ouviu_comodo: para onde esta e gira pro ponto do
##    grafo vizinho mais fora do eixo do olhar (comodo
##    ao lado), segura ~1,6 s e volta pra rotina.
##    Leitura inocente: ouviu algo no outro comodo.
##  perto_filho: gira pro filho e, se houver linha
##    livre, da passinhos curtos (<=0,65 m, para a
##    >=0,85 m dele) e fica olhando. Sem filho/linha,
##    recusa limpa. Leitura: quis ficar perto.
##  evita_ponto: desvia em arco curto (<=0,55 m, so com
##    linha livre; senao so gira) de um ponto a frente
##    e olha de volta pra ele. Leitura: desviou de
##    algo — gato sendo gato.
## Duracao total clampada 1,5-4,5 s, cooldown 60 s apos
## fim natural (10 s apos preempcao) na API de campanha;
## o A/B dev ignora o cooldown p/ comparar variantes,
## mas nunca as recusas/preempcoes. Tigela/lixo/K20/
## soneca/ronda nova/desativar/posicionar preemptam com
## sinal, igual T1.3. NENHUMA chamada em campanha: se o
## Lukas aprovar uma variante, o supervisor liga o
## gatilho de contexto na logica_dia (linhas no
## relatorio T2.3); ate la, so F4 dev encena.

func pode_sensor() -> bool:
    return ativo and not _sensor and not _encarando \
        and not comendo and not bebendo and not dormindo \
        and not quer_comer and _interacao == "" \
        and not _pulando_agora() and position.y <= 0.25

func esta_sensor() -> bool:
    return _sensor

func tempo_restante_sensor() -> float:
    if not _sensor or _fila.is_empty():
        return 0.0
    return maxf(float(_fila[0].get("restante", 0.0)), 0.0)

func modo_sensor_atual() -> String:
    if not _sensor or _fila.is_empty():
        return ""
    return String(_fila[0].get("modo", ""))

func estado_sensor() -> Dictionary:
    return {"ativo": _sensor, "modo": modo_sensor_atual(),
        "restante": tempo_restante_sensor(),
        "cooldown": maxf(_sensor_cooldown, 0.0),
        "sensores": sensores, "pode": pode_sensor()}

## modo "" = ouviu_comodo. forcar_dev ignora so o
## cooldown (A/B); recusas de estado valem sempre.
func iniciar_sensor(modo := "ouviu_comodo",
        duracao := 0.0, forcar_dev := false) -> bool:
    if modo not in MODOS_SENSOR or not pode_sensor():
        return false
    if _sensor_cooldown > 0.0 and not forcar_dev:
        return false
    var frente := Vector3(cos(_yaw), 0.0, -sin(_yaw))
    var alvo := Vector3.INF
    var destino := Vector3.INF
    var tempo_padrao := 2.2
    match modo:
        "ouviu_comodo":
            alvo = _alvo_comodo_vizinho(frente)
        "perto_filho":
            if filho == null:
                return false
            alvo = filho.global_position
            alvo.y = position.y
            var d := alvo - position
            var dist := Vector2(d.x, d.z).length()
            if dist > 0.95:
                var passo := minf(0.65, dist - 0.85)
                var cand := position + d.normalized() * passo
                cand.y = position.y
                if _linha_livre(cand):
                    destino = cand
            tempo_padrao = 3.6
        "evita_ponto":
            alvo = position + frente * 0.9
            alvo.y = position.y
            for ang in [75.0, -75.0]:
                var cand2 := position + frente.rotated(
                    Vector3.UP, deg_to_rad(ang)) * 0.55
                cand2.y = position.y
                if _linha_livre(cand2):
                    destino = cand2
                    break
            if destino == Vector3.INF:
                # sem espaco p/ desviar: so gira pra longe
                alvo = position + frente.rotated(
                    Vector3.UP, deg_to_rad(110.0)) * 1.5
            tempo_padrao = 3.2
    var tempo := clampf(
        duracao if duracao > 0.0 else tempo_padrao,
        1.5, 4.5)
    if not _fila.is_empty():
        _fila[0].erase("fase")  # rotina replana ao retomar
    _anim_manual = false
    _fila.insert(0, {"tipo": "sensor", "modo": modo,
        "tempo": tempo, "restante": tempo,
        "alvo": alvo, "destino": destino, "chegou": false})
    _acao_iniciada = false
    _caminho.clear()
    _vel_atual = 0.0
    _sensor = true
    sensores += 1
    estado = "sensor"
    sensor_iniciou.emit(modo)
    return true

## Ponto do grafo vizinho (trecho livre) com direcao
## mais perto de ~110 graus do olhar atual (lado, nao
## costas: girar 180 leria como bug); sem vizinho,
## direcao lateral deterministica a 110 graus (sem RNG).
func _alvo_comodo_vizinho(frente: Vector3) -> Vector3:
    var de := _ponto_mais_perto(position)
    var melhor := Vector3.INF
    var melhor_erro := 99.0
    for viz in LIGACOES[de]:
        if not _trecho_livre(de, viz):
            continue
        var p := _ponto3d(viz)
        var d := p - position
        d.y = 0.0
        if d.length() < 0.3:
            continue
        var ang := frente.angle_to(d.normalized())
        var erro := absf(ang - deg_to_rad(110.0))
        if erro < melhor_erro:
            melhor_erro = erro
            melhor = p
    if melhor == Vector3.INF:
        melhor = position + frente.rotated(
            Vector3.UP, deg_to_rad(110.0)) * 2.0
    melhor.y = position.y
    return melhor

## Saida limpa imediata (preempcao/cancelamento/fim
## natural via _acao_sensor). Restaura a fila igual
## T1.3; cooldown longo so no fim natural.
func encerrar_sensor(motivo := "cancelou") -> bool:
    if not _sensor:
        return false
    _sensor = false
    for i in range(_fila.size()):
        if String(_fila[i].get("tipo", "")) == "sensor":
            _fila.remove_at(i)
            break
    _caminho.clear()
    _vel_atual = 0.0
    estado = "parado"
    _sensor_cooldown = 60.0 if motivo == "terminou" \
        else maxf(_sensor_cooldown, 10.0)
    if _fila.is_empty():
        _montar_fila()
    _acao_iniciada = not _fila.is_empty() \
        and _fila[0].has("fase")
    sensor_terminou.emit(motivo)
    return true

## A/B dev T2.3: F4 cicla as 3 variantes (F6 lente,
## F7 encarando, F8 hora — F4 livre no projeto). So em
## build debug ou com --gato-sensor-ab explicito; em
## campanha/release sem arg, a tecla nao faz nada.
## Perto_filho sem filho/linha cai pra ouviu_comodo
## (modo real em estado_sensor()/sinal).
func _input(evento: InputEvent) -> void:
    if not (evento is InputEventKey):
        return
    var tecla := evento as InputEventKey
    if not tecla.pressed or tecla.echo \
            or tecla.keycode != KEY_F4:
        return
    if get_tree() and get_tree().paused:
        return
    # N13/N14: so modo dev explicito ou a flag do A/B
    var dev: bool = preload("res://modo_dev.gd").explicito() \
        or OS.get_cmdline_user_args().has("--gato-sensor-ab")
    if not dev or _sensor:
        return
    var modo: String = MODOS_SENSOR[
        _sensor_dev_indice % MODOS_SENSOR.size()]
    _sensor_dev_indice += 1
    if not iniciar_sensor(modo, 0.0, true) \
            and modo != "ouviu_comodo":
        iniciar_sensor("ouviu_comodo", 0.0, true)

func _pulando_agora() -> bool:
    return not _fila.is_empty() \
        and String(_fila[0].get("tipo", "")) == "pular" \
        and String(_fila[0].get("fase", "")) == "pulando"

## Insere na frente da fila preservando ronda/soneca atras.
## Pulando: entra atras do pulo (nao congela no ar).
## Preempta so a interacao/soneca ATIVA da frente (fugir e
## acordar encerram a soneca; soneca esperando na fila nao
## e descartada). Comer interrompido mantem quer_comer:
## ele volta pra tigela depois (padrao Correcao C2).
func _inserir_interacao(acao: Dictionary) -> bool:
    # T1.3: carinho/brincar/fugir/acordar preemptam o
    # encarar (filho chamou = saida limpa da ficha)
    encerrar_encarando("interacao")
    encerrar_sensor("interacao")
    _anim_manual = false
    var tipo := String(acao["tipo"])
    if _interacao != "" or tipo in ["fugir", "acordando"]:
        for i in range(mini(_fila.size(), 2)):
            var t := String(_fila[i].get("tipo", ""))
            if t == _interacao or (t == "soneca" and dormindo):
                _fila.remove_at(i)
                break
    if comendo:
        comendo = false
        bebendo = false
        estado = "parado"
    if tipo in ["fugir", "acordando"]:
        dormindo = false
        soneca_local = ""
        _sono_pesado = false
    var indice := 1 if _pulando_agora() else 0
    _fila.insert(indice, acao)
    _interacao = tipo
    if indice == 0:
        _acao_iniciada = false
        _caminho.clear()
    _k20_vigia_pos = position
    _k20_vigia_t = 0.0
    return true

## Watchdog K20: true se ficou 2,5 s sem sair do lugar
## numa fase que devia andar (quem chama replaneja/desiste).
func _k20_sem_progresso(delta: float) -> bool:
    if position.distance_to(_k20_vigia_pos) > 0.05:
        _k20_vigia_pos = position
        _k20_vigia_t = 0.0
        return false
    _k20_vigia_t += delta
    return _k20_vigia_t >= 2.5


## K34: saco de lixo cheio chama o gato pra fucar. Mesma
## regra do comer: interrompe a ronda/soneca, vai pelo grafo
## ate a frente da lixeira, senta olhando/fucando e emite
## fucou_lixo; rota impossivel = desiste sem travar a ronda.
func ir_fucar_lixo(pos_lixeira: Vector3, tempo := 6.0) -> bool:
    encerrar_encarando("lixo")
    encerrar_sensor("lixo")
    _anim_manual = false
    _interacao = ""
    _sono_pesado = false
    dormindo = false
    _fila = [{"tipo": "fucar_lixo", "alvo": pos_lixeira,
        "tempo": tempo}]
    _acao_iniciada = false
    _caminho.clear()
    return true

## Encenacao p/ screenshot/teste: planta (x, y), altura, olhar
## p/ e pose congelada (sentar/deitar/idle/andar/pular).
func posicionar(planta: Vector2, altura: float,
        alvo_planta: Vector2, pose: StringName = &"sentar",
        tempo := 1.0) -> void:
    encerrar_encarando("posicionar")
    encerrar_sensor("posicionar")
    position = Vector3(planta.x, altura, -planta.y)
    var d := alvo_planta - planta
    _yaw = _yaw_para(Vector3(d.x, 0.0, -d.y))
    _yaw_alvo = _yaw
    rotation.y = _yaw
    _vel_atual = 0.0
    estado = "parado"
    dormindo = false
    soneca_local = ""
    _interacao = ""
    _sono_pesado = false
    _anim_manual = true
    _tocar(pose, 0.0)
    if _tocador:
        _tocador.seek(tempo, true)
        _tocador.speed_scale = 0.0

# ---------- animacao do rig (idle/andar/sentar/pular/deitar) ----------
func _preparar_animacao() -> void:
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            _tocador = no
        pilha.append_array(no.get_children())
    if _tocador == null:
        return
    for nome in _tocador.get_animation_list():
        var anim := _tocador.get_animation(nome)
        anim.loop_mode = Animation.LOOP_NONE if nome == &"pular" \
            else Animation.LOOP_LINEAR
    _tocar(&"sentar", 0.0)

func _tocar(nome: StringName, mistura := 0.25) -> void:
    if _tocador == null or not _tocador.has_animation(nome):
        return
    if _anim_atual != nome or not _tocador.is_playing():
        _tocador.play(nome, mistura)
        _anim_atual = nome
    _tocador.speed_scale = 1.0

## API espelhando mae/filho: a logica do loop pode disparar pose;
## a rotina retoma no proximo iniciar_ronda/definir_ativo(true).
func tocar_animacao(nome: StringName) -> bool:
    if _tocador == null or not _tocador.has_animation(nome):
        return false
    _anim_manual = true
    _tocar(nome)
    return true

func parar_animacao() -> void:
    _anim_manual = false

func animacao_atual() -> StringName:
    return _anim_atual

func lista_animacoes() -> Array:
    return _tocador.get_animation_list() if _tocador else []

func ossos() -> int:
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            return (no as Skeleton3D).get_bone_count()
        pilha.append_array(no.get_children())
    return 0

## Escolhe a animacao pelo estado da rotina: pulando sincroniza
## com a duracao do arco, andando casa o ciclo com a velocidade,
## parado/esperando senta (ou deita, se a acao pede), seguindo
## parado fica em idle olhando.
func _atualizar_animacao() -> void:
    if _tocador == null or _anim_manual:
        return
    match estado:
        "pulando":
            _tocar(&"pular", 0.12)
            var dur := _tocador.get_animation(&"pular").length
            _tocador.speed_scale = dur / maxf(_pulo_dur, 0.1)
        "comendo":
            _tocar(&"idle")
        "dormindo":
            # deitar bem lento: corpo de gato dormindo, nao
            # NPC desligado (respiracao/Zzz no physics)
            _tocar(&"deitar", 0.4)
            _tocador.speed_scale = 0.35
        "encarando":
            # sentado relaxado, loop lento (micro-movimento
            # da animacao existente; nada de pose travada)
            if not _fila.is_empty() and String(
                    _fila[0].get("fase", "")) == "saindo":
                _tocar(&"idle", 0.3)
            else:
                _tocar(&"sentar", 0.35)
                _tocador.speed_scale = 0.6
        "sensor":
            # T2.3: em pe, alerta (idle) ou passinhos
            # curtos (andar) — distinto do sentar T1.3
            if _vel_atual > 0.05:
                _tocar(&"andar")
                _tocador.speed_scale = clampf(
                    _vel_atual / VEL_NATURAL, 0.5, 2.4)
            else:
                _tocar(&"idle")
        "carinho", "acordando":
            var pose_k20: StringName = &"sentar"
            if not _fila.is_empty():
                pose_k20 = StringName(
                    _fila[0].get("pose", "sentar"))
            _tocar(pose_k20)
        "andando", "seguindo", "fugindo", "brincando":
            if _vel_atual > 0.05:
                _tocar(&"andar")
                _tocador.speed_scale = clampf(
                    _vel_atual / VEL_NATURAL, 0.5, 2.4)
            else:
                _tocar(&"idle")
        _:  # parado / esperando
            var pose: StringName = &"sentar"
            if not _fila.is_empty():
                pose = StringName(_fila[0].get("pose", "sentar"))
            _tocar(pose)

# ---------- grafo ----------
func _ponto3d(nome: String) -> Vector3:
    var p: Vector3 = PONTOS[nome]
    return Vector3(p.x, p.z, -p.y)

func _porta_do_trecho(a: String, b: String) -> String:
    if TRECHOS_PORTA.has(a + "|" + b):
        return TRECHOS_PORTA[a + "|" + b]
    if TRECHOS_PORTA.has(b + "|" + a):
        return TRECHOS_PORTA[b + "|" + a]
    return ""

func _trecho_livre(a: String, b: String) -> bool:
    var porta := _porta_do_trecho(a, b)
    if porta == "":
        return true
    return porta_aberta.is_valid() and bool(porta_aberta.call(porta))

func _ponto_mais_perto(pos: Vector3) -> String:
    var melhor := "sala_centro"
    var menor := 1e9
    for nome in PONTOS:
        var d := pos.distance_to(_ponto3d(nome))
        if d < menor:
            menor = d
            melhor = nome
    return melhor

## K15: componente alcancavel a partir de um ponto (portas
## fechadas cortam). Base do anti-preso: ele sempre tem
## onde ficar/esperar/dormir sem atravessar porta.
func _alcancaveis(de: String) -> Dictionary:
    var vistos := {de: true}
    var fila: Array = [de]
    while not fila.is_empty():
        var atual: String = fila.pop_front()
        for viz in LIGACOES[atual]:
            if not vistos.has(viz) \
                    and _trecho_livre(atual, viz):
                vistos[viz] = true
                fila.append(viz)
    return vistos


## K15: ponto alcancavel mais perto (na planta) de um
## destino impossivel: ele espera sentado na frente da
## porta que barrou, em vez de repetir acao impossivel.
func _espera_perto_de(destino: String) -> String:
    var de := _ponto_mais_perto(position)
    var alc := _alcancaveis(de)
    if alc.has(destino):
        return destino
    var alvo: Vector3 = PONTOS[destino]
    var melhor := de
    var menor := 1e9
    for nome in alc:
        var p: Vector3 = PONTOS[nome]
        var d := Vector2(p.x, p.y).distance_to(
            Vector2(alvo.x, alvo.y))
        if d < menor:
            menor = d
            melhor = nome
    return melhor


## BFS respeitando portas fechadas; [] se nao alcanca.
func _rota(de: String, para: String) -> Array:
    if de == para:
        return [para]
    var anterior := {de: ""}
    var fila: Array = [de]
    while not fila.is_empty():
        var atual: String = fila.pop_front()
        if atual == para:
            break
        for viz in LIGACOES[atual]:
            if not anterior.has(viz) and _trecho_livre(atual, viz):
                anterior[viz] = atual
                fila.append(viz)
    if not anterior.has(para):
        return []
    var caminho: Array = []
    var passo := para
    while passo != "" and passo != de:
        caminho.push_front(passo)
        passo = anterior[passo]
    return caminho

# ---------- as 4 rotinas em ronda ----------
func _montar_fila() -> void:
    _acao_iniciada = false
    _caminho.clear()
    match rotina:
        1:  # sala, corredor, soneca no sol, soneca na cama
            _fila = [
                {"tipo": "ir", "ponto": "sala_centro", "espera": 4.0,
                    "pose": "sentar"},
                {"tipo": "ir", "ponto": "corredor", "espera": 4.0,
                    "pose": "sentar"},
                # K15: sol da janela da sala (sala_sul e a
                # faixa de sol do peitoril), soneca longa
                {"tipo": "soneca", "ponto": "sala_sul",
                    "local": "sol da janela", "espera": 22.0},
                # K15: cama do quarto principal; porta
                # fechada cai de volta pro sol (mais curta)
                {"tipo": "soneca", "ponto": "quarto_principal",
                    "topo": "cama_topo", "local": "cama",
                    "espera": 22.0, "reserva": "sala_sul",
                    "espera_reserva": 12.0},
            ]
        2:  # mesa, sofa, bancadas, desce
            _fila = []
            if _peca_colocada("mesa_jantar"):
                _fila.append({"tipo": "ir", "ponto": "cozinha_oeste",
                    "espera": 0.5})
                _fila.append({"tipo": "pular", "alvo": "mesa_borda",
                    "espera": 0.0})
                _fila.append({"tipo": "andar_ate", "alvo": "mesa_topo",
                    "espera": 3.0})
                _fila.append({"tipo": "pular", "alvo": "cozinha_leste",
                    "espera": 0.5})
            if _peca_colocada("sofa"):
                # K15: no sofa ele nao so senta — dorme
                _fila.append({"tipo": "soneca",
                    "ponto": "frente_sofa", "topo": "sofa_topo",
                    "local": "sofá", "espera": 20.0,
                    "reserva": "sala_sul",
                    "espera_reserva": 12.0})
            _fila.append({"tipo": "ir", "ponto": "cozinha_oeste",
                "espera": 0.5})
            _fila.append({"tipo": "pular", "alvo": "bancada_oeste",
                "espera": 0.0})
            _fila.append({"tipo": "andar_ate", "alvo": "bancada_leste",
                "espera": 3.0})
            _fila.append({"tipo": "pular", "alvo": "cozinha_leste",
                "espera": 1.0})
        3:  # segue a crianca
            _fila = [{"tipo": "seguir", "quem": "filho", "tempo": 10.0}]
        _:  # 4: segue a mae
            _fila = [{"tipo": "seguir", "quem": "mae", "tempo": 10.0}]

func _peca_colocada(id: String) -> bool:
    return info_peca.is_valid() \
        and bool(info_peca.call(id).get("colocada", false))

## Destino de pulo/andar_ate em coordenadas Godot. Topos de
## movel acompanham a peca se o jogador moveu sofa/mesa.
func _alvo3d(nome: String) -> Vector3:
    match nome:
        "bancada_oeste":
            return Vector3(BANCADA_OESTE.x, BANCADA_OESTE.z,
                -BANCADA_OESTE.y)
        "bancada_leste":
            return Vector3(BANCADA_LESTE.x, BANCADA_LESTE.z,
                -BANCADA_LESTE.y)
        "mesa_borda", "mesa_topo":
            var info: Dictionary = info_peca.call("mesa_jantar")
            var planta: Vector2 = info["planta"]
            var desloc := Vector2(-0.55, 0.0) if nome == "mesa_borda" \
                else Vector2.ZERO
            var p := planta + desloc.rotated(-float(info["yaw"]))
            return Vector3(p.x, float(info["base"]) + 0.78, -p.y)
        "cama_topo":
            var info_cama: Dictionary = info_peca.call(
                "cama_casal")
            var planta_cama: Vector2 = info_cama["planta"]
            var pc := planta_cama + Vector2(0.25, 0.10).rotated(
                -float(info_cama["yaw"]))
            return Vector3(pc.x,
                float(info_cama["base"]) + 0.60, -pc.y)
        "sofa_topo":
            var info: Dictionary = info_peca.call("sofa")
            var planta: Vector2 = info["planta"]
            var p := planta + Vector2(0.20, 0.0).rotated(
                -float(info["yaw"]))
            return Vector3(p.x, float(info["base"]) + 0.56, -p.y)
        _:  # nome de ponto do grafo
            return _ponto3d(nome)

func _avancar_acao() -> void:
    dormindo = false
    soneca_local = ""
    _sono_pesado = false
    if not _fila.is_empty():
        var saindo: Dictionary = _fila.pop_front()
        if String(saindo.get("tipo", "")) in TIPOS_K20:
            _interacao = ""
    # acao ja com fase (seguir retomado apos descer do movel)
    # nao reinicia o cronometro
    _acao_iniciada = not _fila.is_empty() and _fila[0].has("fase")
    _caminho.clear()
    if _fila.is_empty():
        rotina = rotina % 4 + 1
        _montar_fila()

## Ha uma acao deste tipo em qualquer lugar da fila? (o
## _descer temporario entra na frente da acao de verdade)
func _fila_tem(tipo: String) -> bool:
    for acao in _fila:
        if String(acao.get("tipo", "")) == tipo:
            return true
    return false

# Movimento no _physics_process (nao no _process): delta de render
# num engasgo de frame fazia o pulo completar num quadro so e o gato
# "teleportar"/piscar; o passo fisico e fixo e acompanha o filho.
func _physics_process(delta: float) -> void:
    if not ativo:
        return
    delta = minf(delta, 0.1)
    if _sensor_cooldown > 0.0:
        _sensor_cooldown = maxf(_sensor_cooldown - delta, 0.0)
    if _fila.is_empty():
        _montar_fila()
    # Correcao C2: desistiu com a tigela cheia e a porta
    # abriu (ou a ronda trouxe ele pra perto): volta a comer
    # sem esperar a mae encher de novo. Bugfix bancada: o
    # comer_tigela pode estar ATRAS do _descer na fila (gato
    # no alto descendo pra comer) — olhar so a cabeca fazia
    # ir_comer rechamar a cada frame e descartar o _descer,
    # congelando o gato na bancada pra sempre
    if quer_comer and not comendo \
            and not _fila_tem("comer_tigela"):
        _comer_cooldown -= delta
        if _comer_cooldown <= 0.0:
            if rota_livre_para_tigela():
                ir_comer(_tigela_alvo, _tigela_tempo)
            else:
                _comer_cooldown = 2.0
    var acao: Dictionary = _fila[0]
    if not _acao_iniciada:
        _acao_iniciada = true
        acao["fase"] = "inicio"
    match acao["tipo"]:
        "ir":
            _acao_ir(delta, acao)
        "pular":
            _acao_pular(delta, acao)
        "andar_ate":
            _acao_andar_ate(delta, acao)
        "seguir":
            _acao_seguir(delta, acao)
        "comer_tigela":
            _acao_comer_tigela(delta, acao)
        "soneca":
            _acao_soneca(delta, acao)
        "fucar_lixo":
            _acao_fucar_lixo(delta, acao)
        "carinho":
            _acao_carinho(delta, acao)
        "brincar":
            _acao_brincar(delta, acao)
        "fugir":
            _acao_fugir(delta, acao)
        "acordando":
            _acao_acordando(delta, acao)
        "encarando":
            _acao_encarando(delta, acao)
        "sensor":
            _acao_sensor(delta, acao)
    _yaw = _girar_para(_yaw, _yaw_alvo, GIRO_MAX * delta)
    rotation.y = _yaw
    _vigia_progresso(delta, acao)
    _atualizar_soneca_visual(delta)
    _atualizar_animacao()


## K15 vigia anti-preso: andando/seguindo sem sair do lugar
## por 4 s (movel movido no caminho, yaw travado) replana a
## acao do inicio a partir de onde esta — nunca fica preso
## andando contra o mesmo ponto o dia inteiro.
## Bugfix bancada: o vigia tambem cobre pulando (pulo dura
## no maximo 1,1 s; congelado por 4 s = fila sequestrada,
## pousa no destino e avanca) e andar_ate (preso no topo
## pula pra acao seguinte — na bancada, o pulo de descer).
## A acao vigiada e a cabeca ATUAL da fila; trocar de acao
## zera o contador (nunca pune a acao que acabou de entrar).
func _vigia_progresso(delta: float, _acao: Dictionary) -> void:
    var acao: Dictionary = _fila[0] if not _fila.is_empty() \
        else {}
    if not is_same(acao, _vigia_acao):
        _vigia_acao = acao
        _sem_progresso = 0.0
        _vigia_t = 0.0
        _vigia_pos = position
    if estado not in ["andando", "seguindo", "pulando",
            "fugindo", "brincando"]:
        _sem_progresso = 0.0
        _vigia_pos = position
        return
    _vigia_t += delta
    if _vigia_t < 1.0:
        return
    _vigia_t = 0.0
    if position.distance_to(_vigia_pos) < 0.06:
        _sem_progresso += 1.0
    else:
        _sem_progresso = 0.0
    _vigia_pos = position
    if _sem_progresso >= 4.0:
        _sem_progresso = 0.0
        desvios_preso += 1
        _caminho.clear()
        _vel_atual = 0.0
        var tipo := String(acao.get("tipo", ""))
        if tipo == "pular":
            position = _pulo_para  # pousa e segue a fila
            estado = "parado"
            _avancar_acao()
        elif tipo == "andar_ate":
            estado = "parado"
            _avancar_acao()  # proxima acao desce do topo
        elif tipo in ["ir", "soneca", "comer_tigela",
                "fucar_lixo", "fugir", "brincar"]:
            acao["fase"] = "inicio"
            acao["tentativas"] = int(
                acao.get("tentativas", 0)) + 1
            estado = "parado"
        else:
            estado = "parado"


## K15: dormir le como gato — respiracao lenta no corpo e
## Zzz flutuando; acordado, escala volta ao normal.
func _atualizar_soneca_visual(delta: float) -> void:
    if dormindo:
        _respiracao_t += delta
        var resp := 1.0 + sin(_respiracao_t * 1.7) * 0.035
        scale = Vector3(_escala_base.x,
            _escala_base.y * resp, _escala_base.z)
        if _zzz:
            _zzz.visible = true
            _zzz.position.y = 0.42 \
                + sin(_respiracao_t * 1.1) * 0.045
            var alfa := 0.55 + 0.35 \
                * (0.5 + 0.5 * sin(_respiracao_t * 1.1))
            _zzz.modulate.a = alfa
    else:
        scale = _escala_base
        if _zzz:
            _zzz.visible = false


## K15: filho chegando perto acorda a soneca (ponte K20:
## ele pode acordar o gato; relacao/brincadeira e do K20).
func _filho_acordou() -> bool:
    if _sono_pesado:
        return false  # K20: dormir junto, nao acorda
    if not dormindo or filho == null:
        return false
    var d := Vector2(position.x, position.z).distance_to(
        Vector2(filho.global_position.x,
            filho.global_position.z))
    if d < 0.75 and filho.global_position.y < 1.2:
        acordadas_filho += 1
        _olhar_para(filho.global_position)
        return true
    return false

func _acao_ir(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        var de := _ponto_mais_perto(position)
        var rota := _rota(de, acao["ponto"])
        if rota.is_empty():
            # K15 anti-preso: destino atras de porta fechada
            # nao repete acao impossivel — ele vai esperar
            # sentado no ponto alcancavel mais perto da
            # porta (le como gato esperando abrirem) e a
            # ronda segue; se abrir no meio, a proxima
            # acao ja alcanca
            var espera := _espera_perto_de(acao["ponto"])
            esperas_porta += 1
            acao["ponto"] = espera
            acao["espera"] = maxf(float(acao["espera"]), 6.0)
            acao["pose"] = "sentar"
            rota = _rota(de, espera)
        _ultimo_ponto = de
        acao["fase"] = "andando"
        _caminho = rota
        estado = "andando"
    match acao["fase"]:
        "andando":
            var chegou := _andar_caminho(delta)
            if _caminho_bloqueado:
                # porta fechou no meio: para e replana (a
                # espera na porta assume), nunca atravessa
                _caminho_bloqueado = false
                acao["fase"] = "inicio"
                estado = "esperando"
                _vel_atual = 0.0
                return
            if chegou:
                if float(acao["espera"]) > 0.0:
                    acao["fase"] = "esperando"
                    estado = "parado"
                    _timer = float(acao["espera"])
                else:
                    _avancar_acao()
        _:  # esperando no ponto (sentado)
            estado = "parado"
            _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
            _timer -= delta
            if _timer <= 0.0:
                _avancar_acao()

func _acao_comer_tigela(delta: float, acao: Dictionary) -> void:
    var tigela: Vector3 = acao["alvo"]
    # K11: chega pelo leste (pote ao sul, agua ao norte,
    # parede oeste atras das tigelas)
    var frente_tigela := _frente_tigela(tigela)
    if acao["fase"] == "inicio":
        if position.y > 0.25:
            _pular_para(_ponto3d(_ponto_mais_perto(position)))
            return
        _ultimo_ponto = _ponto_mais_perto(position)
        _caminho = _rota(_ultimo_ponto, "corredor_fim")
        if _caminho.is_empty() and position.distance_to(
                frente_tigela) > 1.5:
            # porta fechada no caminho: espera e tenta de novo
            # (Correcao C2: no maximo 3 tentativas, depois
            # desiste pra ronda com a tigela cheia)
            acao["tentativas"] = int(
                acao.get("tentativas", 0)) + 1
            acao["fase"] = "esperando_porta"
            comer_esperando_porta = true
            estado = "esperando"
            _timer = 3.0
            _vel_atual = 0.0
            return
        comer_esperando_porta = false
        acao["fase"] = "andando"
        estado = "andando"
    if acao["fase"] == "esperando_porta":
        estado = "esperando"
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        _timer -= delta
        if _timer <= 0.0:
            if int(acao.get("tentativas", 0)) >= 3:
                # desiste sem travar a ronda: quer_comer fica,
                # tigela continua cheia, volta quando a porta
                # abrir ou a ronda aproximar (physics acima)
                _comer_cooldown = 5.0
                estado = "parado"
                desistiu_comer.emit()
                _avancar_acao()
            else:
                acao["fase"] = "inicio"
        return
    match acao["fase"]:
        "andando":
            if not _caminho.is_empty():
                _andar_caminho(delta)
                if _caminho_bloqueado:
                    # K15: porta fechou no meio do caminho
                    _caminho_bloqueado = false
                    acao["fase"] = "inicio"
                    estado = "esperando"
                    _vel_atual = 0.0
                return
            if _mover_para(frente_tigela, VELOCIDADE * 0.8,
                    delta, 0.08):
                acao["fase"] = "comendo"
                estado = "comendo"
                comendo = true
                _timer = float(acao["tempo"])
                _vel_atual = 0.0
        "comendo":  # olhando pra tigela de racao
            estado = "comendo"
            _olhar_para(tigela)
            _vel_atual = move_toward(_vel_atual, 0.0,
                FREIO * delta)
            _timer -= delta
            if _timer <= 0.0:
                # K11: anda 0,32 m ao norte e bebe na agua
                acao["fase"] = "indo_beber"
                estado = "andando"
        "indo_beber":
            estado = "andando"
            var frente_agua := frente_tigela \
                + Vector3(0.0, 0.0, -0.32)
            if _mover_para(frente_agua, VELOCIDADE * 0.55,
                    delta, 0.05):
                acao["fase"] = "bebendo"
                estado = "comendo"
                bebendo = true
                _timer = 2.2
                _vel_atual = 0.0
        _:  # bebendo, olhando pra tigela de agua
            estado = "comendo"
            _olhar_para(tigela + Vector3(0.0, 0.0, -0.32))
            _vel_atual = move_toward(_vel_atual, 0.0,
                FREIO * delta)
            _timer -= delta
            if _timer <= 0.0:
                comendo = false
                bebendo = false
                quer_comer = false
                comer_esperando_porta = false
                estado = "parado"
                comeu.emit()
                _avancar_acao()

func _acao_pular(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        acao["fase"] = "pulando"
        estado = "pulando"
        _pulo_de = position
        _pulo_para = _alvo3d(acao["alvo"])
        var dist := _pulo_de.distance_to(_pulo_para)
        _pulo_dur = clampf(dist / 1.1, 0.55, 1.10)
        _pulo_t = 0.0
        _vel_atual = 0.0
    if acao["fase"] == "pulando":
        _pulo_t += delta / _pulo_dur
        var t := clampf(_pulo_t, 0.0, 1.0)
        var suave := t * t * (3.0 - 2.0 * t)  # pouso sem mergulho
        var arco := sin(t * PI) * (0.18
            + _pulo_de.distance_to(_pulo_para) * 0.06)
        position = _pulo_de.lerp(_pulo_para, suave) \
            + Vector3(0.0, arco, 0.0)
        _olhar_para(_pulo_para)
        if _pulo_t >= 1.0:
            position = _pulo_para
            if float(acao["espera"]) > 0.0:
                acao["fase"] = "esperando"
                estado = "parado"
                _timer = float(acao["espera"])
            else:
                _avancar_acao()
    else:  # esperando no topo (sentado)
        estado = "parado"
        _timer -= delta
        if _timer <= 0.0:
            _avancar_acao()

func _acao_andar_ate(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        acao["fase"] = "andando"
        estado = "andando"
    if acao["fase"] == "andando":
        if _mover_para(_alvo3d(acao["alvo"]), VELOCIDADE * 0.7, delta):
            if float(acao["espera"]) > 0.0:
                acao["fase"] = "esperando"
                estado = "parado"
                _timer = float(acao["espera"])
            else:
                _avancar_acao()
    else:
        estado = "parado"
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        _timer -= delta
        if _timer <= 0.0:
            _avancar_acao()

func _acao_seguir(delta: float, acao: Dictionary) -> void:
    var alvo: Node3D = filho if acao["quem"] == "filho" else mae
    if acao["fase"] == "inicio":
        acao["fase"] = "seguindo"
        estado = "seguindo"
        _timer = float(acao["tempo"])
        _replanejar = 0.0
        _caminho.clear()
    _timer -= delta
    if _timer <= 0.0 or alvo == null:
        _seguir_sem_rota_t = 0.0
        _avancar_acao()
        return
    if dormindo:
        # K15: desistiu de seguir (porta fechada) e dormiu
        # onde estava; filho perto acorda, timer encerra
        estado = "dormindo"
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        if _filho_acordou():
            dormindo = false
            soneca_local = ""
            _seguir_sem_rota_t = 0.0
            estado = "parado"
        return
    var destino := alvo.global_position
    destino.y = 0.0
    var dist := Vector2(position.x, position.z).distance_to(
        Vector2(destino.x, destino.z))
    _olhar_para(destino)
    # no alto de um movel: desce primeiro pro ponto mais perto
    if position.y > 0.25:
        _pular_para(_ponto3d(_ponto_mais_perto(position)))
        return
    if dist <= DISTANCIA_SEGUIR:
        estado = "parado"
        _seguir_sem_rota_t = 0.0
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        _caminho.clear()
        return
    estado = "seguindo"
    if _linha_livre(destino):
        _seguir_sem_rota_t = 0.0
        _caminho.clear()
        _mover_para(destino, VELOCIDADE_SEGUIR, delta,
            DISTANCIA_SEGUIR)
        return
    # sem linha direta: rota pelo grafo ate perto do alvo;
    # porta fechada = espera sentado onde esta
    _replanejar -= delta
    if _caminho.is_empty() and _replanejar <= 0.0:
        _replanejar = 1.0
        _ultimo_ponto = _ponto_mais_perto(position)
        _caminho = _rota(_ultimo_ponto,
            _ponto_mais_perto(destino))
        if _caminho.is_empty():
            # porta fechada entre ele e quem segue: espera
            # sentado; persistindo 6 s, dorme onde esta
            # (gato desiste, nao fica preso na porta)
            _seguir_sem_rota_t += 1.0
            if _seguir_sem_rota_t >= 6.0:
                dormindo = true
                soneca_local = "onde deu"
                sonecas_feitas += 1
                estado = "dormindo"
            else:
                estado = "esperando"
            _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
            return
    if not _caminho.is_empty():
        _seguir_sem_rota_t = 0.0
        _andar_caminho(delta)
        if _caminho_bloqueado:
            _caminho_bloqueado = false
            _caminho.clear()
            _replanejar = 0.0
            estado = "esperando"
            _vel_atual = 0.0

# ---------- K20: acoes filho x gato ----------
func _acao_carinho(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        acao["fase"] = "recebendo"
        acao["restante"] = float(acao["tempo"])
    estado = "carinho"
    _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
    _olhar_para(acao["de"])
    acao["restante"] = float(acao["restante"]) - delta
    # senta primeiro, deita na segunda metade (relaxou)
    acao["pose"] = "deitar" if float(acao["restante"]) \
        < float(acao["tempo"]) * 0.5 else "sentar"
    if float(acao["restante"]) <= 0.0:
        if position.y > 0.25 and acao["fase"] != "descendo":
            # carinho foi no sofa/cama: desce antes da ronda
            acao["fase"] = "descendo"
            _pular_para(_ponto3d(_ponto_mais_perto(position)))
            return
        estado = "parado"
        carinho_recebido.emit()
        _avancar_acao()

func _alvo_brincar(acao: Dictionary) -> Vector3:
    if acao.has("alvo_no") and is_instance_valid(acao["alvo_no"]):
        var p: Vector3 = (acao["alvo_no"] as Node3D).global_position
        p.y = 0.0
        return p
    var q: Vector3 = acao.get("alvo_pos", position)
    q.y = 0.0
    return q

func _acao_brincar(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        if int(acao.get("tentativas", 0)) >= 2:
            estado = "parado"
            brincadeira_terminou.emit(false, int(acao["pulos"]))
            _avancar_acao()
            return
        if position.y > 0.25:
            _pular_para(_ponto3d(_ponto_mais_perto(position)))
            return
        acao["fase"] = "aproximando"
        if not acao.has("restante"):
            acao["restante"] = float(acao["tempo"])
        _caminho.clear()
        _replanejar = 0.0
        _k20_vigia_pos = position
        _k20_vigia_t = 0.0
    acao["restante"] = float(acao["restante"]) - delta
    var alvo := _alvo_brincar(acao)
    match acao["fase"]:
        "aproximando":
            estado = "brincando"
            _olhar_para(alvo)
            var dist := Vector2(position.x, position.z).distance_to(
                Vector2(alvo.x, alvo.z))
            if dist <= 0.52:
                # pulo curto ao lado do filho (alterna o lado)
                var dir := (alvo - position)
                dir.y = 0.0
                dir = dir.normalized() if dir.length() > 0.01 \
                    else Vector3.RIGHT
                var lado := Vector3(-dir.z, 0.0, dir.x) \
                    * float(acao["lado"])
                acao["lado"] = -float(acao["lado"])
                var destino := position + lado * 0.38 \
                    + dir * 0.10
                destino.y = 0.0
                if not _linha_livre(destino):
                    destino = position + dir * 0.22
                    destino.y = 0.0
                acao["fase"] = "pulando_curto"
                estado = "pulando"
                _pulo_de = position
                _pulo_para = destino
                _pulo_dur = 0.45
                _pulo_t = 0.0
                _vel_atual = 0.0
                return
            if _linha_livre(alvo):
                _caminho.clear()
                _mover_para(alvo, VELOCIDADE_BRINCAR, delta, 0.45)
            else:
                _replanejar -= delta
                if _caminho.is_empty() and _replanejar <= 0.0:
                    _replanejar = 1.0
                    _ultimo_ponto = _ponto_mais_perto(position)
                    _caminho = _rota(_ultimo_ponto,
                        _ponto_mais_perto(alvo))
                    if _caminho.is_empty():
                        # porta fechada: desiste sem travar
                        estado = "parado"
                        brincadeira_terminou.emit(false,
                            int(acao["pulos"]))
                        _avancar_acao()
                        return
                if not _caminho.is_empty():
                    _andar_caminho(delta, VELOCIDADE_BRINCAR)
                    if _caminho_bloqueado:
                        _caminho_bloqueado = false
                        _caminho.clear()
                        _replanejar = 0.0
            if _k20_sem_progresso(delta) \
                    or float(acao["restante"]) < -6.0:
                estado = "parado"
                brincadeira_terminou.emit(false, int(acao["pulos"]))
                _avancar_acao()
        "pulando_curto":
            estado = "pulando"
            _pulo_t += delta / _pulo_dur
            var t := clampf(_pulo_t, 0.0, 1.0)
            var suave := t * t * (3.0 - 2.0 * t)
            position = _pulo_de.lerp(_pulo_para, suave) \
                + Vector3(0.0, sin(t * PI) * 0.13, 0.0)
            _olhar_para(alvo)
            if _pulo_t >= 1.0:
                position = _pulo_para
                acao["pulos"] = int(acao["pulos"]) + 1
                acao["fase"] = "pausa"
                acao["pausa"] = 0.9
                estado = "parado"
        _:  # pausa sentado olhando (convite pra continuar)
            estado = "parado"
            _olhar_para(alvo)
            _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
            acao["pausa"] = float(acao["pausa"]) - delta
            if float(acao["pausa"]) <= 0.0:
                if float(acao["restante"]) <= 0.0:
                    brincadeira_terminou.emit(true,
                        int(acao["pulos"]))
                    _avancar_acao()
                else:
                    acao["fase"] = "aproximando"
                    _k20_vigia_pos = position
                    _k20_vigia_t = 0.0

## Ancora de fuga: alcancavel com as portas como estao
## (componente K15), longe da ameaca, sem andar a casa
## inteira. Beco (banheiro/corredor_fim) so sem outra.
func _ancora_fuga(ameaca: Vector3) -> String:
    var aqui := _ponto_mais_perto(position)
    var alc := _alcancaveis(aqui)
    var dist_ameaca_agora := position.distance_to(ameaca)
    var melhor := aqui
    var melhor_nota := -1e9
    for nome in alc:
        var p := _ponto3d(nome)
        # teto no beneficio: fugir nao atravessa a casa
        # inteira so pra ficar 1 m mais longe da ameaca
        var nota := minf(p.distance_to(ameaca), 2.2) \
            - position.distance_to(p) * 0.35
        if nome in ["banheiro", "corredor_fim"]:
            nota -= 2.0
        if nome == aqui:
            nota -= 0.8  # ficar so se ja estiver longe
        if p.distance_to(ameaca) <= dist_ameaca_agora + 0.4 \
                and nome != aqui:
            nota -= 1.5  # fugir pra perto da ameaca, nao
        if nota > melhor_nota:
            melhor_nota = nota
            melhor = nome
    return melhor

func _acao_fugir(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        if int(acao.get("tentativas", 0)) >= 3:
            estado = "parado"
            fugiu.emit(String(acao.get("ancora", "")), false)
            _avancar_acao()
            return
        if position.y > 0.25:
            _pular_para(_ponto3d(_ponto_mais_perto(position)))
            return
        var ancora := _ancora_fuga(acao["ameaca"])
        acao["ancora"] = ancora
        if not acao.has("total"):
            acao["total"] = 0.0
        _k20_vigia_pos = position
        _k20_vigia_t = 0.0
        if ancora == _ponto_mais_perto(position) \
                and position.distance_to(_ponto3d(ancora)) < 0.35:
            acao["fase"] = "descansando"
            acao["pausa"] = 2.0
            estado = "parado"
            return
        _ultimo_ponto = _ponto_mais_perto(position)
        _caminho = _rota(_ultimo_ponto, ancora)
        acao["fase"] = "correndo"
        estado = "fugindo"
    acao["total"] = float(acao.get("total", 0.0)) + delta
    match acao["fase"]:
        "correndo":
            estado = "fugindo"
            var chegou := _andar_caminho(delta, VELOCIDADE_FUGA)
            if _caminho_bloqueado:
                # porta fechou no meio: replana do mesmo lado
                _caminho_bloqueado = false
                acao["fase"] = "inicio"
                acao["tentativas"] = int(acao["tentativas"]) + 1
                estado = "esperando"
                _vel_atual = 0.0
                return
            if chegou:
                acao["fase"] = "descansando"
                acao["pausa"] = 2.5
                estado = "parado"
                _vel_atual = 0.0
                return
            if _k20_sem_progresso(delta) \
                    or float(acao["total"]) > 14.0:
                acao["tentativas"] = int(acao["tentativas"]) + 1
                if int(acao["tentativas"]) >= 2 \
                        or float(acao["total"]) > 14.0:
                    # watchdog: senta onde esta, nunca preso
                    estado = "parado"
                    _vel_atual = 0.0
                    fugiu.emit(String(acao["ancora"]), false)
                    _avancar_acao()
                    return
                acao["fase"] = "inicio"
        _:  # descansando na ancora, olhando de onde fugiu
            estado = "parado"
            _olhar_para(acao["ameaca"])
            _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
            acao["pausa"] = float(acao["pausa"]) - delta
            if float(acao["pausa"]) <= 0.0:
                fugiu.emit(String(acao["ancora"]), true)
                _avancar_acao()

## Saida do acordar: ancora PERTO, so longe o bastante do
## filho (>=1,2 m) — sair da soneca nao e fuga pela casa.
func _ancora_saida(de: Vector3) -> String:
    var aqui := _ponto_mais_perto(position)
    var alc := _alcancaveis(aqui)
    var melhor := aqui
    var menor := 1e9
    for nome in alc:
        var p := _ponto3d(nome)
        if p.distance_to(de) < 1.2:
            continue
        var d := position.distance_to(p)
        if d < menor:
            menor = d
            melhor = nome
    return melhor

func _acao_acordando(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        acao["fase"] = "acordando"
        acao["restante"] = float(acao["tempo"])
        estado = "acordando"
        dormindo = false
        soneca_local = ""
    if acao["fase"] == "acordando":
        estado = "acordando"
        _olhar_para(acao["de"])
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        acao["restante"] = float(acao["restante"]) - delta
        if float(acao["restante"]) > 0.0:
            return
        acordou_por_filho.emit(bool(acao["ficar"]))
        if bool(acao["ficar"]):
            # fica sentado olhando o filho (no sofa/cama se
            # dormia la), depois a ronda volta
            acao["fase"] = "ficando"
            acao["restante"] = 3.0
            estado = "parado"
        else:
            # sai andando (sem panico: nao e fuga) pra longe
            acao["ancora"] = _ancora_saida(acao["de"])
            acao["fase"] = "saindo"
            if position.y > 0.25:
                _pular_para(_ponto3d(_ponto_mais_perto(position)))
            else:
                _ultimo_ponto = _ponto_mais_perto(position)
                _caminho = _rota(_ultimo_ponto,
                    String(acao["ancora"]))
                acao["rota_feita"] = true
                estado = "andando"
            _k20_vigia_pos = position
            _k20_vigia_t = 0.0
        return
    if acao["fase"] == "ficando":
        estado = "parado"
        _olhar_para(acao["de"])
        acao["restante"] = float(acao["restante"]) - delta
        if float(acao["restante"]) <= 0.0:
            if position.y > 0.25:
                # ficou no sofa/cama: desce antes da ronda
                acao["fase"] = "descendo"
                _pular_para(_ponto3d(
                    _ponto_mais_perto(position)))
            else:
                _avancar_acao()
        return
    if acao["fase"] == "descendo":
        estado = "parado"
        _avancar_acao()
        return
    # saindo (pulo de descida pode estar na frente da fila)
    estado = "andando"
    if not acao.has("rota_feita"):
        acao["rota_feita"] = true
        _ultimo_ponto = _ponto_mais_perto(position)
        _caminho = _rota(_ultimo_ponto,
            String(acao.get("ancora", "sala_centro")))
    var chegou := _andar_caminho(delta, VELOCIDADE * 1.3)
    if _caminho_bloqueado:
        _caminho_bloqueado = false
        estado = "parado"
        _avancar_acao()
        return
    if chegou or _k20_sem_progresso(delta):
        estado = "parado"
        _avancar_acao()

## T1.3: parado onde esta, sentado encarando o ponto
## vazio; ultimos 0,8 s em idle olhando de volta pra
## direcao da rotina (mae, se houver) e encerra sozinho
## com motivo "terminou". Nao anda, nao mia, nao bloqueia
## passagem alem do corpo que ja estava ali.
func _acao_encarando(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        acao["fase"] = "encarando"
    estado = "encarando"
    _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
    acao["restante"] = float(acao["restante"]) - delta
    var restante := float(acao["restante"])
    var saida := minf(0.8, float(acao["tempo"]) * 0.2)
    if restante > saida:
        acao["fase"] = "encarando"
        _olhar_para(acao["alvo"])
    elif restante > 0.0:
        acao["fase"] = "saindo"
        if mae:
            _olhar_para(mae.global_position)
    else:
        encerrar_encarando("terminou")

## T2.3: reacao curta em pe. Andando (perto_filho/
## evita_ponto com destino), vai devagar ate o destino
## e segura olhando o alvo (filho, ou o ponto evitado);
## parado (ouviu_comodo/sem linha), so gira e segura.
## Ultimos 0,6 s: idle olhando pra mae (saida limpa,
## igual T1.3) e encerra sozinho "terminou".
func _acao_sensor(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        acao["fase"] = "reagindo"
    estado = "sensor"
    acao["restante"] = float(acao["restante"]) - delta
    var restante := float(acao["restante"])
    var saida := minf(0.6, float(acao["tempo"]) * 0.2)
    if restante > saida:
        acao["fase"] = "reagindo"
        var destino: Vector3 = acao.get("destino",
            Vector3.INF)
        if destino != Vector3.INF \
                and not bool(acao.get("chegou", false)):
            if _mover_para(destino, 0.45, delta, 0.08):
                acao["chegou"] = true
                _vel_atual = 0.0
        else:
            _vel_atual = move_toward(_vel_atual, 0.0,
                FREIO * delta)
            _olhar_para(acao["alvo"])
    elif restante > 0.0:
        acao["fase"] = "saindo"
        _vel_atual = move_toward(_vel_atual, 0.0,
            FREIO * delta)
        if mae:
            _olhar_para(mae.global_position)
    else:
        encerrar_sensor("terminou")

func _pular_para(destino: Vector3) -> void:
    # desce do movel com um pulinho (reusa a maquina de pulo
    # via acao temporaria na frente da fila)
    _fila.push_front({"tipo": "pular", "alvo": "_descer",
        "espera": 0.0, "fase": "pulando"})
    _acao_iniciada = true
    estado = "pulando"
    _pulo_de = position
    _pulo_para = destino
    _pulo_dur = clampf(position.distance_to(destino) / 1.1,
        0.55, 1.10)
    _pulo_t = 0.0
    _vel_atual = 0.0

func _linha_livre(destino: Vector3) -> bool:
    var de := position + Vector3(0.0, 0.22, 0.0)
    var para := destino + Vector3(0.0, 0.22, 0.0)
    var consulta := PhysicsRayQueryParameters3D.create(de, para)
    consulta.collision_mask = 5  # mundo + interativo
    return get_world_3d().direct_space_state \
        .intersect_ray(consulta).is_empty()

# ---------- movimento suave ----------
## Modelo olha pra +X local (cabeca no +X, cauda no -X).
func _yaw_para(dir: Vector3) -> float:
    return atan2(-dir.z, dir.x)

func _olhar_para(alvo: Vector3) -> void:
    var d := alvo - position
    d.y = 0.0
    if d.length() > 0.05:
        _yaw_alvo = _yaw_para(d)

func _girar_para(atual: float, alvo: float, max_passo: float) -> float:
    var dif := wrapf(alvo - atual, -PI, PI)
    return atual + clampf(dif, -max_passo, max_passo)

## Anda em direcao ao alvo com aceleracao/freio e arrive;
## devolve true ao chegar (dentro de `parar_a` do alvo).
func _mover_para(alvo: Vector3, vel_max: float, delta: float,
        parar_a := 0.10) -> bool:
    var d := alvo - position
    var dist_h := Vector2(d.x, d.z).length()
    if dist_h <= parar_a and absf(d.y) < 0.05:
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        return true
    _olhar_para(alvo)
    var vel_alvo := vel_max * clampf(
        (dist_h - parar_a) / 0.45, 0.30, 1.0)
    var taxa := ACELERACAO if vel_alvo > _vel_atual else FREIO
    _vel_atual = move_toward(_vel_atual, vel_alvo, taxa * delta)
    var frente := Vector3(cos(_yaw), 0.0, -sin(_yaw))
    position += frente * _vel_atual * delta
    position.y = move_toward(position.y, alvo.y, 1.2 * delta)
    return false

## Segue o caminho do grafo; true quando o caminho acaba.
## K15: se a porta do trecho atual fechou depois do plano,
## para ANTES de atravessar e marca _caminho_bloqueado —
## quem chamou replana (espera na porta/reserva/soneca).
func _andar_caminho(delta: float, vel := VELOCIDADE) -> bool:
    if _caminho.is_empty():
        return true
    if _ultimo_ponto != "" and _ultimo_ponto != _caminho[0] \
            and not _trecho_livre(_ultimo_ponto, _caminho[0]):
        _caminho_bloqueado = true
        _vel_atual = move_toward(_vel_atual, 0.0, FREIO * delta)
        return false
    var alvo := _ponto3d(_caminho[0])
    var ultimo := _caminho.size() == 1
    if _mover_para(alvo, vel, delta,
            0.10 if ultimo else 0.22):
        _ultimo_ponto = _caminho[0]
        _caminho.pop_front()
    return _caminho.is_empty()


# ---------- K15: soneca longa (sol/sofa/cama) ----------
## Acao atomica: rota ate o ponto-base (reserva se porta
## fechada/peca fora), pulo pro topo se houver, dorme o
## tempo todo (respiracao/Zzz), desce e segue a ronda.
## Filho perto acorda. Nunca dorme atras de porta fechada
## nem pula atraves de parede pra cama inacessivel.
func _acao_soneca(delta: float, acao: Dictionary) -> void:
    if acao["fase"] == "inicio":
        if position.y > 0.25:
            _pular_para(_ponto3d(_ponto_mais_perto(position)))
            return
        var ponto := String(acao["ponto"])
        var topo := String(acao.get("topo", ""))
        var de := _ponto_mais_perto(position)
        var rota := _rota(de, ponto)
        var peca_ok := true
        if topo == "sofa_topo":
            peca_ok = _peca_colocada("sofa")
        elif topo == "cama_topo":
            peca_ok = _peca_colocada("cama_casal")
        if rota.is_empty() or not peca_ok:
            # reserva alcancavel (sol da janela); se nem ela
            # alcanca, dorme no ponto alcancavel mais perto
            var reserva := String(acao.get("reserva",
                "sala_sul"))
            rota = _rota(de, reserva)
            if rota.is_empty():
                reserva = _espera_perto_de(reserva)
                rota = _rota(de, reserva)
            acao["ponto"] = reserva
            acao["topo"] = ""
            acao["local"] = "sol da janela" \
                if reserva == "sala_sul" else "onde deu"
            acao["espera"] = float(acao.get(
                "espera_reserva", acao["espera"]))
        _ultimo_ponto = de
        _caminho = rota
        acao["fase"] = "andando"
        estado = "andando"
    match acao["fase"]:
        "andando":
            var chegou := _andar_caminho(delta)
            if _caminho_bloqueado:
                _caminho_bloqueado = false
                acao["fase"] = "inicio"
                estado = "esperando"
                _vel_atual = 0.0
                return
            if chegou:
                if String(acao.get("topo", "")) != "":
                    acao["fase"] = "subindo"
                    estado = "pulando"
                    _pulo_de = position
                    _pulo_para = _alvo3d(acao["topo"])
                    _pulo_dur = clampf(
                        _pulo_de.distance_to(_pulo_para) / 1.1,
                        0.55, 1.10)
                    _pulo_t = 0.0
                    _vel_atual = 0.0
                else:
                    _comecar_dormir(acao)
        "subindo", "descendo":
            _pulo_t += delta / _pulo_dur
            var t := clampf(_pulo_t, 0.0, 1.0)
            var suave := t * t * (3.0 - 2.0 * t)
            var arco := sin(t * PI) * (0.18
                + _pulo_de.distance_to(_pulo_para) * 0.06)
            position = _pulo_de.lerp(_pulo_para, suave) \
                + Vector3(0.0, arco, 0.0)
            _olhar_para(_pulo_para)
            if _pulo_t >= 1.0:
                position = _pulo_para
                if acao["fase"] == "subindo":
                    _comecar_dormir(acao)
                else:
                    _avancar_acao()
        "dormindo":
            estado = "dormindo"
            _vel_atual = move_toward(_vel_atual, 0.0,
                FREIO * delta)
            _timer -= delta
            if _timer <= 0.0 or _filho_acordou():
                dormindo = false
                soneca_local = ""
                if String(acao.get("topo", "")) != "":
                    acao["fase"] = "descendo"
                    estado = "pulando"
                    _pulo_de = position
                    _pulo_para = _ponto3d(acao["ponto"])
                    _pulo_dur = clampf(
                        _pulo_de.distance_to(_pulo_para) / 1.1,
                        0.55, 1.10)
                    _pulo_t = 0.0
                else:
                    estado = "parado"
                    _avancar_acao()


func _comecar_dormir(acao: Dictionary) -> void:
    acao["fase"] = "dormindo"
    estado = "dormindo"
    dormindo = true
    soneca_local = String(acao.get("local", "onde deu"))
    sonecas_feitas += 1
    _timer = float(acao["espera"])
    _vel_atual = 0.0
    _respiracao_t = 0.0


# ---------- K34: fucar o saco de lixo cheio ----------
func _acao_fucar_lixo(delta: float, acao: Dictionary) -> void:
    var lixeira: Vector3 = acao["alvo"]
    var frente := lixeira + Vector3(0.45, 0.0, 0.0)
    frente.y = 0.0
    if acao["fase"] == "inicio":
        if position.y > 0.25:
            _pular_para(_ponto3d(_ponto_mais_perto(position)))
            return
        _ultimo_ponto = _ponto_mais_perto(position)
        _caminho = _rota(_ultimo_ponto, "cozinha_oeste")
        if _caminho.is_empty() \
                and position.distance_to(frente) > 1.5:
            _avancar_acao()  # desiste sem travar a ronda
            return
        acao["fase"] = "andando"
        estado = "andando"
    match acao["fase"]:
        "andando":
            if not _caminho.is_empty():
                _andar_caminho(delta)
                if _caminho_bloqueado:
                    _caminho_bloqueado = false
                    _avancar_acao()
                return
            if _mover_para(frente, VELOCIDADE * 0.8, delta,
                    0.08):
                acao["fase"] = "fucando"
                estado = "parado"
                _timer = float(acao["tempo"])
                _vel_atual = 0.0
        _:  # fucando: sentado olhando o saco, rabo no idle
            estado = "parado"
            _olhar_para(lixeira)
            _vel_atual = move_toward(_vel_atual, 0.0,
                FREIO * delta)
            _timer -= delta
            if _timer <= 0.0:
                fucou_lixo.emit()
                _avancar_acao()
