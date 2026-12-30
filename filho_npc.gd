extends CharacterBody3D
## Filho como NPC de presenca com 4 ROTINAS em ronda (pedido do
## Lukas 2026-12-26), repetindo em ciclo:
##   R1 ronda comum: passeia pelos pontos da sala
##   R2 vai ate a cozinha, fica um pouco e volta
##   R3 segue a mae por um tempo (manhoso, mantendo distancia)
##   R4 vai no corredor, para e olha o gato (surpreso), e repete
## Expressoes combinam: feliz/neutra andando, manhoso seguindo,
## surpreso olhando o gato. Vigia anti-sumico continua valendo.
## Modelo anime novo do Lukas (1,20 m, sueter mostarda combinando
## com a mae, rosto em textura): biblioteca com idle, walk,
## andar_preguicoso, pular, bravo, sentar_chao, sentar_cadeira,
## sentar_transicao (Stand_To_Sit dele), correr e gesto_feliz
## (da mae, via retarget Mixamo).
## Nas rotinas: volta da cozinha sonolento no andar preguicoso,
## pula ao olhar o gato, senta EM ASSENTO ALTO na pausa (sofa/
## cadeira, pernas balancando -- pedido do Lukas: a animacao
## sentar_cadeira nunca vai pro chao; sem assento livre, espera
## em pe) e faz birra (bravo) se a mae nao aparece pra seguir.
## API:
##   filho.tocar_animacao("pular") / parar_animacao()
##   filho.animacao_atual() / lista_animacoes()
## Bracos (item 2): camada procedural pose_bracos.gd sobre a
## arvore -- segurar brinquedo (duas maos, andando junto),
## alcancar alto pedindo brinquedo, pedir_colo (bracos pra
## cima manhoso perto da mae) e colo (segurando nela). Quem
## decide e _pose_do_contexto(); acao de corpo inteiro
## (bravo/pular/conversa/deitar) suprime, sentar nao.
const PoseBracos := preload("res://pose_bracos.gd")
const FilhoGato := preload("res://filho_gato.gd")  # K20
signal animacao_terminada(nome: StringName)
## Filho baguncou (birra hoje; evento de bagunca da logica
## depois chama fazer_bagunca). O main.gd liga a mae fazendo
## a pose de "nao" neste sinal.
signal baguncou(motivo: String)
## K20: cena filho x gato comecou/terminou/cancelou
## (carinho/brincar/puxar_rabo/dormir_junto x
## inicio/fim/cancelada). Puxar o rabo tambem emite
## baguncou("puxou_rabo_gato"): a mae intervem com o "nao"
## (K21) que ja existe; elogio (K22) corrige depois.
signal cena_gato(nome: String, fase: String)
##
## Andar natural (correcao do "andando estranho"): antes a
## velocidade ligava/desligava em ~0,1 s, a direcao do corpo
## trocava instantanea nos waypoints e a escala do ciclo walk
## tinha piso fixo (perna marchando rapido com o corpo lento =
## deslize de pes). Agora: rumo gira com taxa limitada, o corpo
## acelera/freia suave, desacelera chegando no destino (arrive)
## e a escala do ciclo segue a velocidade real do corpo.
## Animacoes idle/walk do Mixamo embutidas no filho.glb.
## Rosto em textura (expressao_facial.gd no no Filho/Expressao).

const VELOCIDADE_PASSEIO := 0.52
const VELOCIDADE_SEGUIR_MAX := 0.85
const DISTANCIA_SEGUIR := 0.85
const RAIO_PERCEPCAO := 2.4
const TEMPO_SEGUINDO := 6.0
const ESPERA_ENTRE_SEGUIR := 8.0
## Passada natural dos ciclos do filho anime (medido no FBX,
## escala 1,20 m): walk ~0,51 m por ciclo de 1,03 s; andar
## preguicoso viaja ~0,71 m em 4,6 s (detrend no import).
const VEL_NATURAL_WALK := 0.50
const VEL_NATURAL_PREGUICOSO := 0.15
## Corrida retargetada da mae: ciclo natural ~1,7 m/s na escala
## dele, bem acima do seguir (0,85) -- fica p/ API/cena futura,
## a ronda nao usa (correria em camera lenta seguindo a mae).
const VEL_NATURAL_CORRER := 1.70
const FATOR_PREGUICOSO := 0.45  # velocidade do corpo no modo lento
## Acoes em loop (ficam ate parar_animacao); pular e one-shot.
const ANIMACOES_LOOP := ["idle", "walk", "andar_preguicoso",
    "bravo", "sentar_chao", "sentar_cadeira", "correr", "deitar",
    "conversa"]
## Acoes que seguram o corpo no lugar (nao anda sentado/bravando).
const ACOES_PARADAS := [&"bravo", &"sentar_chao",
    &"sentar_cadeira", &"sentar_transicao", &"deitar",
    &"deitar_transicao", &"levantar_transicao", &"conversa"]
const ACELERACAO := 1.5      # m/s^2 saindo do lugar
const FREIO := 2.4           # m/s^2 parando
const GIRO_MAX := 2.8        # rad/s de giro do corpo

## Pontos seguros na planta do Blender (x, y); Godot = (x, h, -y).
## 7/8 sao a passagem e o corredor (abertura sem porta, y 2,4-3,6
## na divisoria x=4,5; a planta_1 ocupa ate y=3,12, entao a
## passagem vai por y=3,38). Nenhum trecho ligado atravessa movel
## do layout mobiliado (conferido nos testes).
const PONTOS := [
    Vector2(3.40, 2.80),  # 0 casa dele, canto da sala perto da planta
    Vector2(2.30, 2.85),  # 1 meio da sala, norte do sofa/mesa
    Vector2(1.05, 3.05),  # 2 oeste da sala, perto da estante
    Vector2(3.55, 1.55),  # 3 passagem entre mesa de centro e rack/TV
    Vector2(3.57, 0.55),  # 4 sul da sala, frente do rack
    Vector2(3.35, 3.55),  # 5 abertura sala/cozinha
    Vector2(3.35, 4.82),  # 6 cozinha, leste da mesa de jantar
    Vector2(4.12, 3.38),  # 7 passagem sala -> corredor
    Vector2(5.00, 3.00),  # 8 corredor, olhando o gato daqui
    Vector2(2.22, 2.03),  # 9 frente do sofa (sofa +0,25m) (ponta norte, assento dele)
    Vector2(5.00, 4.30),  # 10 corredor norte, frente a porta do quarto
    Vector2(6.15, 4.30),  # 11 quarto principal, oeste da cama
    Vector2(6.67, 4.89),  # 12 ao lado oeste da cama de casal
]
const LIGACOES := {
    0: [1, 3, 5], 1: [0, 2, 9], 2: [1], 3: [0, 4], 4: [3],
    5: [0, 6, 7], 6: [5], 7: [5, 8], 8: [7, 10], 9: [1],
    10: [8, 11], 11: [10, 12], 12: [11],
}
## Sentar em assento alto: na animacao sentar_cadeira o quadril
## fica a 0,315 m e a sola a ~0,245 m abaixo dele; elevar a
## origem de (altura_assento - 0,245) apoia o bumbum no tampo e
## deixa os pes danglando p/ balancar. A transicao Stand_To_Sit
## recua o quadril 0,27 m: ela comeca com a origem 0,27 m a
## frente do ponto final e o loop assume ja no ponto.
const SOLA_SENTADO := 0.245
const RECUO_TRANSICAO := 0.27
const DURACAO_SUBIR := 2.27   # sentar_transicao
const DURACAO_DESCER := 0.9
const CASA := 0

var estado := "parado"  # parado/andando/olhando_mae/seguindo/
                        # olhando_gato/voltando
var ativo := true
var mae: CharacterBody3D
var gato: Node3D
var rotina := 1         # rotina atual da ronda (1..4)
var sentado_em := ""    # id do movel onde esta sentado ("" = nao)
var dormindo := false   # deitado na cama de casal com a mae
## K21/K22/K29 (Onda 2): repreensao e incentivo sao presenca.
## _repreensoes conta o "nao" registrado numa janela (decai
## com o tempo e com incentivo); excesso muda o comportamento.
## _reacao_t segura a reacao dele sem a ronda atropelar.
var _repreensoes := 0
var _sem_repreensao_t := 0.0
var _reacao_t := 0.0
var _pesadelo := false  # K29: acordou chamando, esperando acolher
const DISTANCIA_PRESENCA := 2.3   # m p/ o "nao" registrar
const DISTANCIA_INCENTIVO := 3.2  # elogio alcanca um pouco mais
const DOT_FRENTE_FILHO := 0.30    # mae no hemisferio da frente dele
const DOT_FRENTE_MAE := 0.25      # mae encarando ele
const REPREENSOES_EXCESSO := 3    # a partir daqui cobra
## Correcao Fase D: solto do colo fora da area da ronda
## (quarto/banheiro/escritorio), ele ESPERA onde ficou --
## sem clamp/teleporte entre comodos. Mae pega no colo de
## novo p/ trazer; chamar nao atravessa parede.
var _esperando_mae := false
## K20: relacao filho x gato (filho_gato.gd, modulo puro) e
## a cena em andamento com o gato ({} = nenhuma). A cena so
## interrompe acao "ir" da ronda -- nunca colo, soneca da
## tarde, dormir, refeicao/assento, tarefa K4/K25, reacao
## K21/K22, pesadelo ou demanda urgente. porta_aberta: main
## liga igual ao do gato ((id) -> bool); sem ela, gato no
## quarto conta como porta fechada. bloqueio_externo_gato:
## supervisor trava quando sabe de demanda que o filho nao ve.
var filho_gato = FilhoGato.new()
var porta_aberta: Callable
var bloqueio_externo_gato := false
var _cena_gato: Dictionary = {}
var _gato_poll_t := 2.0
var _quarto_liberado := false  # K2: rota 11/12 libera clamp/vigia

var _em_ronda := true
var _fila: Array = []        # acoes da rotina atual
var _acao_iniciada := false
var _caminho: Array = []     # indices de PONTOS ainda por andar
var _timer := 2.0            # tempo no estado/acao atual
var _espera_seguir := 0.0
var _sem_visao := 0.0
var _vel_atual := 0.0        # velocidade escalar do corpo
var _yaw := 0.0
var _yaw_alvo := 0.0
var _yaw_base := 0.0
var _timer_olhar := 0.0
var _travado := 0.0
## Vigia anti-sumico: ancora de progresso + contagem de
## travamentos seguidos. Sem progresso querendo andar, replana;
## travando de novo, teleporta pra casa (canto visivel da sala).
var _ancora_progresso := Vector3.ZERO
var _sem_progresso := 0.0
var _travamentos := 0
var _tempo_fora := 0.0
var _arvore: AnimationTree
var _pose_bracos: Node3D     # pose_bracos.gd no Skeleton3D
var _pose_manual := &""      # API/screenshot; "" = contexto
var _irmaos_pose := {}       # modulos irmaos (sob demanda)
var _mistura := 0.0
var _escala_walk := 1.0
var _animacao_congelada := false
var _tocador: AnimationPlayer
var _acao_atual := &""
var _acao_mistura := 0.0
var _proxima_acao := &""        # sentar_cadeira apos a transicao
var _acao_alvo := 0.0
var _acao_tempo := -1.0       # resto do one-shot (-1 = loop)
var _acao_da_rotina := false  # rotina chamou: decidir continua
var _assento: Dictionary = {}  # assento escolhido (main.gd)
var _sentar_fase := ""   # andando/subindo/sentado/descendo/espera_pe
var _sentar_t := 0.0
var _sentar_de := Vector3.ZERO
var _modo_andar := &"walk"    # walk ou andar_preguicoso
var _dormir_fase := ""  # andando_cama/deitando/dormindo/levantando/voltando
var _cama_centro := Vector3.ZERO
var _cama_yaw := 0.0
var _dormir_timer := 0.0
## K17: soneca da tarde -- maquina propria, separada do sono
## da noite/pesadelo (flag e fases proprias, mesmas animacoes
## deitar/levantar e expressao sonolento). dormindo=true so
## na fase dormindo da soneca, p/ colo/chamar/dar objeto da
## logica recusarem igual a noite; quem distingue e
## esta_em_soneca_tarde().
var _soneca_fase := ""  # andando/deitando/dormindo/
                        # levantando/reacao/voltando
var _soneca_destino := Vector3.ZERO  # centro onde deita
var _soneca_yaw := 0.0
var _soneca_timer := 0.0
var _soneca_calmo := true  # como acordou (reacao/volta)
var _zzz_soneca: Label3D
var _zzz_t := 0.0
var _fator_velocidade := 1.0
var _roupa_indice := 0            # Fase J1: variante atual
var _mat_roupa: ShaderMaterial    # shader SO da surface Corpo
## K4/K25/K10 (Onda 3, modulo brinquedos_roupa.gd):
## alvo externo = tarefa curta fora da ronda (pegar/guardar
## brinquedo) andando pela fila de waypoints do grafo;
## sujeira da roupa mora no shader (0 tris, sem atlas novo).
var _alvo_fila: Array = []        # Vector3 ainda por andar
var _alvo_chegou := false
var _sujeira_roupa := 0.0         # 0 limpo .. 1 bem sujo
var _cor_sujeira := Color(0.42, 0.30, 0.16)

## Fase J1 (pedido das filhas): variantes de roupa do filho no
## mesmo espirito das 6 da mae (cores/padroes por shader, zero
## textura nova). A malha dele tem surface unica "Corpo" pintada
## por cor de vertice (sueter mostarda, bermuda escura, meias/
## sapato pretos, pele, cabelo castanho-claro) + "Rosto_Textura"
## separada. O shader entra SO na Corpo e guarda pela paleta
## de cada peca: cabelo, pele e rosto nunca repintam
## (mesmo cuidado da separacao da mae, aqui por guarda, porque
## nao ha surface Roupa separada no filho.glb).
const ROUPAS := [
    {"nome": "mostarda original", "modo": 0,
     "a": Color(0.84, 0.57, 0.17), "b": Color(0.70, 0.45, 0.11),
     "meia": Color(0.07, 0.03, 0.02)},
    {"nome": "azul liso", "modo": 1,
     "a": Color(0.25, 0.45, 0.80), "b": Color(0.18, 0.34, 0.64),
     "meia": Color(0.16, 0.22, 0.38)},
    {"nome": "xadrez vermelho", "modo": 2,
     "a": Color(0.78, 0.25, 0.28), "b": Color(0.94, 0.88, 0.76),
     "meia": Color(0.30, 0.16, 0.12)},
    {"nome": "listrado verde", "modo": 3,
     "a": Color(0.30, 0.62, 0.42), "b": Color(0.94, 0.95, 0.97),
     "meia": Color(0.24, 0.18, 0.12)},
    {"nome": "bolinhas rosa", "modo": 5,
     "a": Color(0.92, 0.62, 0.70), "b": Color(0.98, 0.92, 0.90),
     "meia": Color(0.55, 0.35, 0.38)},
    {"nome": "roxo liso", "modo": 1,
     "a": Color(0.48, 0.30, 0.72), "b": Color(0.38, 0.22, 0.58),
     "meia": Color(0.10, 0.10, 0.14)},
]
const SHADER_ROUPA := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform int modo = 0;
uniform vec3 cor_a : source_color = vec3(0.84, 0.57, 0.17);
uniform vec3 cor_b : source_color = vec3(0.70, 0.45, 0.11);
uniform vec3 cor_meia : source_color = vec3(0.07, 0.03, 0.02);
uniform float base_y = 0.0;
uniform float sujeira = 0.0;
uniform vec3 cor_sujeira : source_color = vec3(0.42, 0.30, 0.16);
varying vec3 pos_local;
varying float altura_mundo;
void vertex() {
    pos_local = VERTEX;
    // VERTEX local do GLB nao e altura (eixo do rig); altura
    // real vem do mundo menos a base do filho
    altura_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - base_y;
}
void fragment() {
    vec3 base = COLOR.rgb;
    vec3 resultado = base;
    float fator = 0.72 + 0.48 * max(base.r, max(base.g, base.b));
    // malha local do GLB: Y = altura (0 pes..1,20 topo)
    float altura = altura_mundo;
    // guarda SO pela paleta (avaliacao J: faixa de altura-mundo
    // falhava em pose -- punho baixo/sentado/deitado voltava
    // mostarda). Paleta separa: cabelo mais perto fica a 0,164
    // do sueter, sapato a 0,146 do escuro (medido no filho.glb)
    bool sueter = distance(base, vec3(0.84, 0.56, 0.17)) < 0.16
        || distance(base, vec3(0.70, 0.45, 0.11)) < 0.16;
    bool bermuda = distance(base, vec3(0.07, 0.03, 0.02)) < 0.08;
    bool meia = distance(base, vec3(0.09, 0.01, 0.01)) < 0.08;
    if (modo > 0 && sueter) {
        vec3 padrao = cor_a;
        if (modo == 2) {
            float xadrez = mod(floor(pos_local.x * 14.0)
                + floor(altura * 14.0), 2.0);
            padrao = mix(cor_a, cor_b, xadrez);
        } else if (modo == 3) {
            float listra = mod(floor(altura * 22.0), 2.0);
            padrao = mix(cor_a, cor_b, listra);
        } else if (modo == 5) {
            vec2 grade = vec2(pos_local.x * 18.0,
                altura * 18.0);
            vec2 centro = floor(grade) + 0.5;
            float dist = length(grade - centro);
            padrao = mix(cor_b, cor_a, smoothstep(0.14, 0.20, dist));
        }
        resultado = padrao * fator;
    } else if (modo > 0 && (bermuda || meia)) {
        resultado = cor_meia * (0.8 + 0.4 * base.r);
    }
    // K10: sujeira visivel so na roupa (sueter/bermuda),
    // manchas grandes p/ ler de longe; pele/cabelo intactos
    if (sujeira > 0.01 && (sueter || bermuda)) {
        float n = sin(pos_local.x * 34.0 + altura * 19.0)
            * sin(altura * 43.0 - pos_local.x * 15.0)
            + 0.55 * sin(altura * 71.0 + pos_local.x * 57.0);
        float mancha = smoothstep(1.30 - sujeira * 1.15,
            1.70 - sujeira * 1.15, n);
        // barra da bermuda e punhos sujam primeiro
        float barra = bermuda ? 0.22 : 0.0;
        float forca = clamp(sujeira * (0.22 + 0.68 * mancha)
            + barra * sujeira * mancha, 0.0, 0.88);
        resultado = mix(resultado, cor_sujeira, forca);
    }
    ALBEDO = resultado;
    ROUGHNESS = 0.85;
}
"""
var _gravidade: float = ProjectSettings.get_setting(
    "physics/3d/default_gravity")

@onready var modelo: Node3D = $Modelo
@onready var expressao: Node = $Expressao  # expressao_facial.gd

## Expressao facial por textura (atlas de crianca): neutra, feliz,
## rindo, chorando, manhoso, sonolento, surpreso, bravo, aliviado,
## piscando. O piscar e automatico. API para o loop do MVP:
##   filho.set_expressao("manhoso")
func set_expressao(nome: StringName) -> bool:
    return expressao.set_expressao(nome)

func expressao_atual() -> StringName:
    return expressao.expressao_atual()

## Evento de bagunca p/ a logica (hoje so a birra da ronda
## emite; derrubar/mexer em objeto entra aqui depois). Emite o
## sinal -- a mae faz "nao" -- e ele fica bravo por ~2 s sem
## travar a ronda.
func fazer_bagunca(motivo := "bagunca") -> bool:
    if dormindo or sentado_em != "" or _soneca_fase != "":
        return false
    baguncou.emit(motivo)
    _definir_expressao(&"bravo")
    if _tocar_animacao(&"bravo", false):
        _acao_tempo = 2.0  # loop com prazo: nao pausa a ronda
    return true

# ---------- K20: API da relacao filho x gato ----------
## K21/K22 alimentam a relacao de dentro de
## registrar_repreensao/registrar_incentivo (so quando
## registra de verdade). Supervisor liga so K17
## (registrar_atencao_filho -> registrar_atencao_gato(tipo,
## pontos)) e K19 (registrar_leitura -> registrar_livro_gato).
## Sem HUD: a faixa so aparece no comportamento dos dois.
func registrar_atencao_gato(tipo := "colo",
        pontos := 0.0) -> float:
    return filho_gato.registrar_atencao(tipo, pontos)

func registrar_livro_gato(cor := "") -> float:
    return filho_gato.registrar_livro(cor)

func relacao_gato() -> String:
    return filho_gato.faixa()

func cena_gato_atual() -> String:
    return String(_cena_gato.get("nome", ""))

## Save: supervisor guarda em estado_save()["filho_gato"] e
## devolve aqui no aplicar; save antigo sem a chave migra
## pro neutro (restaurar devolve false, sem quebrar).
func filho_gato_serializar() -> Dictionary:
    return filho_gato.serializar()

func filho_gato_restaurar(dados: Variant) -> bool:
    return filho_gato.restaurar(dados)

func filho_gato_novo_dia() -> void:
    filho_gato.novo_dia()

## Forca uma cena agora (teste/encenacao do supervisor):
## ignora cooldown e faixa, mas NAO ignora porta fechada,
## gato dormindo/acordado errado, gato ocupado/no alto nem
## filho ocupado (colo/soneca/assento/tarefa/esperando).
func forcar_cena_gato(nome: String) -> bool:
    if nome not in ["carinho", "brincar", "puxar_rabo",
            "dormir_junto"] or not _cena_gato.is_empty():
        return false
    var ctx := _contexto_gato()
    if not bool(ctx["filho_livre"]) \
            or not bool(ctx["gato_presente"]) \
            or not bool(ctx["rota_livre"]) \
            or bool(ctx["gato_ocupado"]):
        return false
    if nome == "dormir_junto" and not bool(ctx["gato_dormindo"]):
        return false
    if nome != "dormir_junto" and bool(ctx["gato_dormindo"]):
        return false
    return _comecar_cena_gato(nome)

func _definir_expressao(nome: StringName,
        forcar := false) -> void:
    # reacao ao nao/incentivo/pesadelo nao e atropelada pela
    # ronda trocando a expressao no meio (K21/K22)
    if _reacao_t > 0.0 and not forcar:
        return
    if expressao and expressao.expressao_atual() != nome:
        expressao.set_expressao(nome)


# ---------- K21/K22: nao e incentivo sao presenca ----------
## A mae esta NA FRENTE dele p/ repreender? Perto, no
## hemisferio frontal dele e encarando ele. De costas (ele
## virado ou ela virada) e de longe NAO registra: repreensao
## e presenca, nao grito de outro comodo.
## Retorna {presente, motivo, distancia}.
func mae_na_frente() -> Dictionary:
    if mae == null or dormindo or esta_em_soneca_tarde():
        return {"presente": false, "motivo": "dormindo",
            "distancia": 99.0}
    var para_mae := mae.global_position - global_position
    para_mae.y = 0.0
    var dist := para_mae.length()
    if dist > DISTANCIA_PRESENCA:
        return {"presente": false, "motivo": "longe",
            "distancia": dist}
    var frente_filho := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
    if dist > 0.05 and frente_filho.dot(
            para_mae.normalized()) <= DOT_FRENTE_FILHO:
        return {"presente": false, "motivo": "de_costas",
            "distancia": dist}
    var frente_mae := -mae.global_transform.basis.z
    frente_mae.y = 0.0
    if dist > 0.05 and frente_mae.length() > 0.05 \
            and frente_mae.normalized().dot(
                -para_mae.normalized()) <= DOT_FRENTE_MAE:
        return {"presente": false, "motivo": "mae_de_costas",
            "distancia": dist}
    return {"presente": true, "motivo": "", "distancia": dist}


func repreensoes() -> int:
    return _repreensoes


## Mae fez o "nao" (pose+rosto dela quem chama e a logica/
## main). So registra com ela na frente; ele para, olha pra
## ela e murcha (manhoso). Uso demais cobra: bravo, se afasta
## pro canto dele e demora a querer seguir a mae de novo.
func registrar_repreensao() -> Dictionary:
    var presenca := mae_na_frente()
    if not presenca["presente"]:
        return {"registrou": false,
            "motivo": presenca["motivo"], "vezes": _repreensoes,
            "excesso": false}
    _repreensoes += 1
    _sem_repreensao_t = 0.0
    filho_gato.registrar_repreensao()  # K20: corrige ou frustra
    if mae:
        _olhar_para(mae.global_position)
    var excesso := _repreensoes >= REPREENSOES_EXCESSO
    if excesso:
        _cancelar_cena_gato("repreensao_excesso", false)
        _definir_expressao(&"bravo", true)
        if sentado_em == "" and _tocar_animacao(&"bravo", false):
            _acao_tempo = 1.6
        _espera_seguir = 30.0  # nao quer seguir tao cedo
        if sentado_em == "" and _dormir_fase == "":
            _em_ronda = false
            _fila.clear()
            _voltar_para_casa()  # se afasta pro canto dele
    else:
        _definir_expressao(&"manhoso", true)
    _reacao_t = 2.6
    return {"registrou": true, "motivo": "",
        "vezes": _repreensoes, "excesso": excesso}


## Mae incentivou/elogiou/acolheu (rosto incentivo dela).
## Alcanca um pouco mais longe que o "nao" e ele vira pra ela
## mesmo de costas -- acolher chama. Responde aliviado (se
## estava manhoso/chorando/pesadelo) ou feliz com gesto, e
## repara uma repreensao da janela.
func registrar_incentivo() -> Dictionary:
    if mae == null or dormindo or esta_em_soneca_tarde():
        return {"registrou": false, "motivo": "dormindo",
            "vezes": _repreensoes}
    var para_mae := mae.global_position - global_position
    para_mae.y = 0.0
    var dist := para_mae.length()
    if dist > DISTANCIA_INCENTIVO:
        return {"registrou": false, "motivo": "longe",
            "vezes": _repreensoes}
    var frente_mae := -mae.global_transform.basis.z
    frente_mae.y = 0.0
    if dist > 0.05 and frente_mae.length() > 0.05 \
            and frente_mae.normalized().dot(
                -para_mae.normalized()) <= DOT_FRENTE_MAE:
        return {"registrou": false, "motivo": "mae_de_costas",
            "vezes": _repreensoes}
    _repreensoes = maxi(0, _repreensoes - 1)
    filho_gato.registrar_elogio()  # K20: reforca a gentileza
    _espera_seguir = 0.0  # volta a querer estar perto
    _olhar_para(mae.global_position)
    var estava_mal := _pesadelo or expressao_atual() in [
        &"manhoso", &"chorando", &"bravo"]
    if estava_mal:
        _definir_expressao(&"aliviado", true)
    else:
        _definir_expressao(&"feliz", true)
        if sentado_em == "" and _dormir_fase == "":
            _tocar_animacao(&"gesto_feliz", false)
    _reacao_t = 2.6
    return {"registrou": true, "motivo": "",
        "vezes": _repreensoes}

## Fase C (C9): senta numa cadeira especifica (a dele na mesa
## de jantar) p/ comer, interrompendo a ronda; ao descer, a
## ronda retoma na rotina seguinte. Retorna false se a cadeira
## nao esta livre/alcançavel agora (a logica tenta de novo).
## Assento que ele esta usando/a caminho (sentado, andando,
## subindo ou chamado na fila), ou "". Guardas de mover
## movel, visita e layout leem daqui (Correcoes B4/C1/C3).
func assento_alvo() -> String:
    if sentado_em != "":
        return sentado_em
    if not _assento.is_empty():
        return String(_assento.get("id", ""))
    if not _fila.is_empty() \
            and String(_fila[0].get("tipo", "")) == "sentar" \
            and _fila[0].has("assento_id"):
        return String(_fila[0]["assento_id"])
    return ""

func fase_sentar() -> String:
    return _sentar_fase

## P0.2: teleporte/rechamada nao herda travamento de outra
## secao -- contador vazado encurtava o pavio do vigia e ele
## cancelava a acao nova (o sentar do check de descida).
func _resetar_vigia() -> void:
    _travado = 0.0
    _sem_progresso = 0.0
    _travamentos = 0
    _ancora_progresso = global_position

func sentar_em(cadeira_id: String, tempo := 30.0) -> bool:
    if dormindo or _dormir_fase != "" or _soneca_fase != "":
        return false
    cancelar_alvo()
    if sentado_em == cadeira_id:
        return true
    # rechamada enquanto ja desce p/ essa cadeira: nao reinicia
    # a descida nem duplica a acao na fila
    if _sentar_fase == "descendo" and _fila.size() >= 2 \
            and String(_fila[1].get("assento_id", "")) \
            == cadeira_id:
        return true
    var casa := get_parent()
    var opcoes: Array = casa.assentos_para_filho(true) \
        if casa and casa.has_method("assentos_para_filho") else []
    var livre := false
    for opcao in opcoes:
        if String(opcao["id"]) == cadeira_id:
            livre = true
    if not livre:
        return false
    var nova := {"tipo": "sentar", "tempo": tempo,
        "expressao": &"feliz", "assento_id": cadeira_id}
    # Fechamento B/C: sentado/subindo/descendo em OUTRO
    # assento, desce pela fase normal (deslize ate a
    # aproximacao) antes de ir pra cadeira -- sem o snap de
    # _sair_do_assento (origem caia pro chao dentro do movel).
    if _sentar_fase in ["subindo", "sentado", "descendo"] \
            and not _assento.is_empty() \
            and not _fila.is_empty() \
            and String(_fila[0].get("tipo", "")) == "sentar":
        var atual: Dictionary = _fila[0]
        if _sentar_fase != "descendo":
            atual["fase"] = "descendo"
            _sentar_fase = "descendo"
            _sentar_t = 0.0
            _sentar_de = global_position
            parar_animacao()
        _cancelar_cena_gato("assento", false)
        _fila = [atual, nova]
        _acao_iniciada = true  # fase descendo continua
        _em_ronda = true
        _caminho.clear()
        _resetar_vigia()  # acao nova, pavio novo (P0.2)
        return true
    _cancelar_cena_gato("assento", false)
    _sair_do_assento()
    parar_animacao()
    _definir_modo_andar(&"walk")
    _em_ronda = true
    _fila = [nova]
    _acao_iniciada = false
    _caminho.clear()
    _resetar_vigia()  # acao nova, pavio novo (P0.2)
    return true

## Levanta do assento agora (terminou de comer): desce pela
## animacao normal e a ronda retoma. Andando/subindo, cancela
## a acao sem travar a fila.
func encerrar_sentar() -> bool:
    if _sentar_fase == "sentado":
        _timer = minf(_timer, 0.01)
        return true
    if _sentar_fase in ["andando", "subindo", "espera_pe"]:
        _avancar_acao()
        return true
    return false

func _ready() -> void:
    add_to_group("filho_npc")
    # pose deitada sai do AABB de repouso: sem margem a malha
    # some por culling quando a camera olha a cama de cima
    var pilha_cull: Array = [modelo]
    while not pilha_cull.is_empty():
        var no_cull: Node = pilha_cull.pop_back()
        if no_cull is MeshInstance3D:
            (no_cull as MeshInstance3D).extra_cull_margin = 2.0
        pilha_cull.append_array(no_cull.get_children())
    _preparar_material_corpo()
    _montar_animacoes()
    _montar_pose_bracos()
    # K17: Zzz da soneca, mesmo padrao do gato (Label3D
    # billboard, 0 tris, 1 draw so visivel dormindo; nome
    # ZzzSoneca ja e mantido na limpeza de foto do main.gd)
    _zzz_soneca = Label3D.new()
    _zzz_soneca.name = "ZzzSoneca"
    _zzz_soneca.text = "z z z"
    _zzz_soneca.font_size = 64
    _zzz_soneca.pixel_size = 0.0022
    _zzz_soneca.modulate = Color(0.75, 0.85, 1.0, 0.9)
    _zzz_soneca.outline_size = 8
    _zzz_soneca.outline_modulate = Color(0.10, 0.10, 0.25, 0.8)
    _zzz_soneca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _zzz_soneca.position = Vector3(0.0, 0.85, 0.0)
    _zzz_soneca.visible = false
    add_child(_zzz_soneca)
    global_position = _ponto3d(CASA)
    _ancora_progresso = global_position
    _yaw = atan2(-(2.3 - 3.4), -(-2.85 + 2.8))  # olhando p/ a sala
    _yaw_alvo = _yaw
    _yaw_base = _yaw
    rotation.y = _yaw
    _iniciar_ronda(1)

func _ponto3d(indice: int) -> Vector3:
    var p: Vector2 = PONTOS[indice]
    return Vector3(p.x, 0.02, -p.y)

func esperando_mae() -> bool:
    return _esperando_mae


func esperar_no_lugar() -> void:
    _cancelar_cena_gato("esperando_mae", false)
    cancelar_alvo()
    _cancelar_soneca()  # solto do colo: soneca nao sobrevive
    _esperando_mae = true
    _em_ronda = false
    _fila.clear()
    _caminho.clear()
    estado = "parado"
    velocity = Vector3.ZERO
    _vel_atual = 0.0
    parar_animacao()
    _definir_expressao(&"manhoso")


func sair_da_espera() -> void:
    _esperando_mae = false


# ---------- K4/K25: alvo externo (tarefa curta) ----------
## Modulo brinquedos_roupa manda ele ate um ponto da sala/
## cozinha/corredor (pegar brinquedo, levar pra caixa) sem
## conhecer o grafo: a rota sai pelos PONTOS seguros da
## ronda (ponto mais perto -> BFS -> ponto perto do alvo ->
## alvo), entao nenhum trecho novo atravessa movel. A ronda
## pausa durante a tarefa e retoma ao cancelar/chegar e o
## modulo soltar (iniciar_ronda). Interrupcoes de verdade
## (sentar, dormir, colo/espera, ronda nova) cancelam o alvo.
func ir_ate_alvo(alvo: Vector3) -> bool:
    if dormindo or _dormir_fase != "" or sentado_em != "" \
            or _sentar_fase != "" or _esperando_mae \
            or _soneca_fase != "" or not ativo:
        return false
    alvo.y = 0.02
    var de := _ponto_mais_perto()
    var para := _ponto_mais_perto_de(alvo)
    _alvo_fila.clear()
    if global_position.distance_to(_ponto3d(de)) > 0.35:
        _alvo_fila.append(_ponto3d(de))
    for indice in _rota(de, para):
        var ponto := _ponto3d(int(indice))
        if _alvo_fila.is_empty() \
                or (_alvo_fila[-1] as Vector3) \
                    .distance_to(ponto) > 0.05:
            _alvo_fila.append(ponto)
    if (_alvo_fila[-1] as Vector3).distance_to(alvo) > 0.05:
        _alvo_fila.append(alvo)
    _cancelar_cena_gato("tarefa", false)
    _alvo_chegou = false
    _em_ronda = false
    _fila.clear()
    _caminho.clear()
    parar_animacao()
    _definir_modo_andar(&"walk")
    estado = "tarefa"
    _timer = 30.0
    return true


func cancelar_alvo() -> void:
    _alvo_fila.clear()
    _alvo_chegou = false
    if estado == "tarefa":
        estado = "parado"
        _timer = 1.0


func alvo_externo_ativo() -> bool:
    return not _alvo_fila.is_empty()


func chegou_ao_alvo() -> bool:
    return _alvo_chegou


## Olha p/ um ponto do mundo (pedir brinquedo p/ mae etc).
func olhar_para_ponto(alvo: Vector3) -> void:
    _olhar_para(alvo)


## Ponto a frente do peito dele (brinquedo carregado le
## nas maos sem osso novo; modulo posiciona o objeto aqui).
## Casa com segurar_duas_maos do pose_bracos (maos a
## (+/-0,10, 0,73, z 0,22)): origem do brinquedo e a base,
## entao base a 0,66/frente 0,24 poe o corpo dele entre as
## maos -- antes 0,34/0,62 flutuava 12 cm a frente delas.
func posicao_frente(distancia := 0.24,
        altura := 0.66) -> Vector3:
    var frente := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
    return global_position + frente * distancia \
        + Vector3(0.0, altura, 0.0)


func definir_ativo(valor: bool) -> void:
    ativo = valor
    # zera nos dois sentidos: religar nao herda velocidade
    # velha (colo longo soltava ele com velocity.y enorme)
    velocity = Vector3.ZERO
    _vel_atual = 0.0


## Yaw imposto de fora (colo: ele encara a mae enquanto ela
## anda/gira). Sincroniza o estado interno p/ a fisica nao
## girar de volta p/ um yaw velho ao soltar do colo.
func definir_yaw(yaw: float) -> void:
    _yaw = yaw
    _yaw_alvo = yaw
    rotation.y = yaw

## Teleporta p/ um ponto da planta olhando p/ outro (screenshots/
## testes). Sai da ronda; nao e usado pelo comportamento normal.
func ir_para_ponto(pos_planta: Vector2, alvo_planta: Vector2) -> void:
    _cancelar_cena_gato("encenacao", false)
    cancelar_alvo()
    _cancelar_soneca()
    _esperando_mae = false
    _quarto_liberado = false
    _sair_do_dormir()
    _sair_do_assento()
    parar_animacao()
    _definir_modo_andar(&"walk")
    global_position = Vector3(pos_planta.x, 0.02, -pos_planta.y)
    velocity = Vector3.ZERO
    _vel_atual = 0.0
    var d := alvo_planta - pos_planta
    _yaw = atan2(-d.x, d.y)  # planta y vira -z na Godot
    _yaw_alvo = _yaw
    _yaw_base = _yaw
    rotation.y = _yaw
    estado = "parado"
    _em_ronda = false
    _caminho.clear()
    _fila.clear()
    _timer = 999.0
    _resetar_vigia()  # teleporte nao herda travamento (P0.2)
    _reacao_t = 0.0

## Comeca um passeio agora (testes); sai da ronda.
func forcar_passeio(destino := -1) -> void:
    _cancelar_cena_gato("encenacao", false)
    _cancelar_soneca()
    _sair_do_dormir()
    _sair_do_assento()
    parar_animacao()
    _definir_modo_andar(&"walk")
    if destino < 0:
        destino = [2, 4, 6, 1, 3, 5][randi() % 6]
    _em_ronda = false
    _fila.clear()
    _caminho = _rota(_ponto_mais_perto(), destino)
    estado = "andando"
    _timer = 30.0

## (Re)comeca a ronda de rotinas na rotina dada (testes/jogo).
func iniciar_ronda(qual := 1) -> void:
    _iniciar_ronda(qual)

func _iniciar_ronda(qual: int) -> void:
    _cancelar_cena_gato("ronda", false)
    if _esperando_mae:
        return  # espera onde ficou ate a mae buscar
    cancelar_alvo()  # ronda nova encerra a tarefa K4/K25
    # ronda nova (ex.: mae chamou na ida) encerra a soneca
    # sem teleporte: ele desiste e segue a ronda de onde esta
    _cancelar_soneca()
    rotina = clampi(qual, 1, 4)
    _em_ronda = true
    _montar_fila()

func congelar_animacao(mistura: float, tempo_walk: float) -> void:
    _animacao_congelada = true
    if _arvore:
        _arvore.process_callback = \
            AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    _mistura = clampf(mistura, 0.0, 1.0)
    _escala_walk = 1.0
    _aplicar_animacao()
    if _arvore:
        _arvore.set("parameters/busca_walk/seek_request", tempo_walk)
        _arvore.advance(0.0)

func soltar_animacao() -> void:
    _animacao_congelada = false
    if _pose_bracos:
        _pose_bracos.soltar_congelamento()
    if _arvore:
        _arvore.process_callback = \
            AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
    if _arvore:
        _arvore.active = true

# ---------- animacoes (biblioteca do filho.glb) ----------
## Corpo pintado por cor de vertice (sueter/bermuda/meias/cabelo
## da referencia): Fase J1 troca o material da surface "Corpo"
## pelo shader de roupa (guarda por paleta/altura nao repinta
## cabelo/pele; rosto e surface separada e fica intacto).
func _preparar_material_corpo() -> void:
    var shader := Shader.new()
    shader.code = SHADER_ROUPA
    _mat_roupa = ShaderMaterial.new()
    _mat_roupa.shader = shader
    _mat_roupa.resource_name = "Corpo"
    _aplicar_roupa()
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for i in mi.mesh.get_surface_count():
                    var mat := mi.mesh.surface_get_material(i)
                    if mat and mat.resource_name == "Corpo":
                        mi.set_surface_override_material(i,
                            _mat_roupa)
        pilha.append_array(no.get_children())


func _aplicar_roupa() -> void:
    if _mat_roupa == null:
        return
    var roupa: Dictionary = ROUPAS[_roupa_indice]
    _mat_roupa.set_shader_parameter("modo", int(roupa["modo"]))
    _mat_roupa.set_shader_parameter("cor_a", roupa["a"])
    _mat_roupa.set_shader_parameter("cor_b", roupa["b"])
    _mat_roupa.set_shader_parameter("cor_meia", roupa["meia"])
    _mat_roupa.set_shader_parameter("sujeira", _sujeira_roupa)
    _mat_roupa.set_shader_parameter("cor_sujeira", _cor_sujeira)


## API Fase J1 (pedidos_filhas.gd): troca cor/padrao do sueter,
## bermuda e meias. Retorna o nome da roupa atual.
func trocar_roupa(indice: int) -> String:
    _roupa_indice = wrapi(indice, 0, ROUPAS.size())
    _aplicar_roupa()
    return roupa_atual()


func trocar_roupa_proxima() -> String:
    return trocar_roupa(_roupa_indice + 1)


func roupa_atual() -> String:
    return String(ROUPAS[_roupa_indice]["nome"])


func roupa_indice() -> int:
    return _roupa_indice


func material_roupa() -> ShaderMaterial:
    return _mat_roupa


## K10: sujeira da roupa (0..1) + cor da fonte (comida
## laranja, brincadeira marrom, pelo do gato cinza). So
## shader na surface Corpo: 0 tris novos, atlas existente.
func definir_sujeira_roupa(nivel: float,
        cor := Color(0.42, 0.30, 0.16)) -> void:
    _sujeira_roupa = clampf(nivel, 0.0, 1.0)
    _cor_sujeira = cor
    if _mat_roupa:
        _mat_roupa.set_shader_parameter("sujeira",
            _sujeira_roupa)
        _mat_roupa.set_shader_parameter("cor_sujeira",
            _cor_sujeira)


func sujeira_roupa() -> float:
    return _sujeira_roupa


## Nomes dos materiais das surfaces (teste da separacao:
## Corpo x Rosto_Textura).
func materiais_modelo() -> Array:
    var nomes: Array = []
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.mesh:
                for i in mi.mesh.get_surface_count():
                    var mat := mi.mesh.surface_get_material(i)
                    nomes.append(mat.resource_name if mat else "?")
        pilha.append_array(no.get_children())
    return nomes

func _montar_animacoes() -> void:
    var tocador: AnimationPlayer = null
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            tocador = no
        pilha.append_array(no.get_children())
    if tocador == null:
        push_warning("filho.glb sem AnimationPlayer: sem animacao")
        return
    _tocador = tocador
    for nome in tocador.get_animation_list():
        tocador.get_animation(nome).loop_mode = \
            Animation.LOOP_LINEAR if nome in ANIMACOES_LOOP \
            else Animation.LOOP_NONE
    var grafo := AnimationNodeBlendTree.new()
    var no_idle := AnimationNodeAnimation.new()
    no_idle.animation = &"idle"
    var no_walk := AnimationNodeAnimation.new()
    no_walk.animation = &"walk"
    grafo.add_node("idle", no_idle, Vector2(-420, -80))
    grafo.add_node("walk", no_walk, Vector2(-420, 120))
    grafo.add_node("busca_walk", AnimationNodeTimeSeek.new(),
        Vector2(-240, 120))
    grafo.add_node("velocidade_walk", AnimationNodeTimeScale.new(),
        Vector2(-80, 120))
    grafo.add_node("mistura", AnimationNodeBlend2.new(), Vector2(80, 0))
    grafo.connect_node("busca_walk", 0, "walk")
    grafo.connect_node("velocidade_walk", 0, "busca_walk")
    grafo.connect_node("mistura", 0, "idle")
    grafo.connect_node("mistura", 1, "velocidade_walk")
    # acao por cima: pular/bravo/sentar misturado sobre a base
    var no_acao := AnimationNodeAnimation.new()
    no_acao.animation = &"pular"
    grafo.add_node("acao", no_acao, Vector2(-420, 320))
    grafo.add_node("busca_acao", AnimationNodeTimeSeek.new(),
        Vector2(-240, 320))
    grafo.add_node("mistura_acao", AnimationNodeBlend2.new(),
        Vector2(260, 0))
    grafo.connect_node("busca_acao", 0, "acao")
    grafo.connect_node("mistura_acao", 0, "mistura")
    grafo.connect_node("mistura_acao", 1, "busca_acao")
    grafo.connect_node("output", 0, "mistura_acao")
    _arvore = AnimationTree.new()
    _arvore.name = "ArvoreAnimacao"
    _arvore.tree_root = grafo
    modelo.add_child(_arvore)
    _arvore.anim_player = _arvore.get_path_to(tocador)
    _arvore.active = true
    _aplicar_animacao()

func _aplicar_animacao() -> void:
    if _arvore:
        _arvore.set("parameters/mistura/blend_amount", _mistura)
        _arvore.set("parameters/velocidade_walk/scale", _escala_walk)
        _arvore.set("parameters/mistura_acao/blend_amount",
            _acao_mistura)

## Biblioteca completa (idle, walk, andar_preguicoso, pular,
## bravo, sentar_chao, sentar_cadeira, sentar_transicao, correr,
## gesto_feliz), na ordem do filho.glb.
func lista_animacoes() -> PackedStringArray:
    return _tocador.get_animation_list() if _tocador \
        else PackedStringArray()

func animacao_atual() -> StringName:
    return _acao_atual

func esta_em_animacao() -> bool:
    return _acao_atual != &""

## Toca uma acao por cima do idle/walk, com mistura suave (mesma
## API da mae). Loop (bravo, sentar_*) fica ate parar_animacao;
## pular toca uma vez e volta sozinho. Acao parada (sentar/
## bravo) segura o corpo no lugar; chamada de fora da rotina,
## ela pausa a ronda ate terminar/parar. Retorna false se o
## nome nao existe ou e idle/walk (base do blend).
func tocar_animacao(nome: StringName) -> bool:
    return _tocar_animacao(nome, false)

func _tocar_animacao(nome: StringName, da_rotina: bool,
        encadear := true) -> bool:
    if _tocador == null or not _tocador.has_animation(nome) \
            or nome in [&"idle", &"walk", &"andar_preguicoso",
                &"correr"]:
        return false
    # sentar na cadeira entra pela transicao de pe -> sentado;
    # deitar idem (de pe ao lado oeste -> deitado, filho_deitar.py)
    if encadear and nome in [&"sentar_cadeira", &"deitar"]:
        var transicao := &"sentar_transicao" \
            if nome == &"sentar_cadeira" else &"deitar_transicao"
        if _tocador.has_animation(transicao):
            var ok := _tocar_animacao(transicao, da_rotina, false)
            _proxima_acao = nome if ok else &""
            return ok
    _proxima_acao = &""
    _acao_atual = nome
    _acao_da_rotina = da_rotina
    if _pose_bracos and nome not in [&"sentar_cadeira",
            &"sentar_chao"]:
        _pose_bracos.cancelar_alcancar()
    _acao_alvo = 1.0
    _acao_tempo = -1.0 if String(nome) in ANIMACOES_LOOP \
        else _tocador.get_animation(nome).length
    if _arvore:
        var grafo := _arvore.tree_root as AnimationNodeBlendTree
        (grafo.get_node("acao") as AnimationNodeAnimation) \
            .animation = nome
        _arvore.set("parameters/busca_acao/seek_request", 0.0)
        _arvore.advance(0.0)
    return true

func parar_animacao() -> void:
    if _acao_atual == &"":
        return
    _proxima_acao = &""
    var nome := _acao_atual
    _acao_alvo = 0.0
    _acao_tempo = -1.0
    _acao_da_rotina = false
    animacao_terminada.emit(nome)

## Segura uma acao num instante (screenshot/teste).
func congelar_acao(nome: StringName, tempo: float) -> void:
    if _tocar_animacao(nome, true, false):
        _animacao_congelada = true
        if _arvore:
            _arvore.process_callback = \
                AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        _acao_mistura = 1.0
        _acao_tempo = -1.0
        _aplicar_animacao()
        if _arvore:
            _arvore.set("parameters/busca_acao/seek_request", tempo)
            _arvore.advance(0.0)
            # nao desativar a arvore: a skin volta p/ o repouso
            # (filho sumia deitado na cama)

## Modo de andar da base: walk normal ou andar_preguicoso
## (sonolento, corpo mais lento p/ o pe nao patinar).
## ---------- bracos: segurar / alcancar / pedir colo ----------

func _montar_pose_bracos() -> void:
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            _pose_bracos = PoseBracos.new()
            _pose_bracos.name = "PoseBracos"
            no.add_child(_pose_bracos)
            _pose_bracos.setup(modelo, "filho")
            return
        pilha.append_array(no.get_children())


## Pose manual (teste/screenshot/API): segurar_uma_mao,
## segurar_duas_maos, alcancar_alto, pedir_colo, colo;
## "" devolve pro contexto automatico.
func definir_pose_bracos(nome: StringName) -> bool:
    if _pose_bracos == null:
        return false
    if nome != &"" and not _pose_bracos.definir_pose(nome):
        return false
    _pose_manual = nome
    _atualizar_pose_bracos()
    return true


## Levanta o braco direito one-shot (alcancar objeto alto).
func alcancar_alto() -> bool:
    if _pose_bracos == null or dormindo:
        return false
    _pose_bracos.tocar_alcancar()
    return true


func congelar_pose_bracos(nome: StringName) -> bool:
    if _pose_bracos == null \
            or not _pose_bracos.congelar_pose(nome):
        return false
    _pose_manual = nome
    return true


func pose_bracos_estado() -> Dictionary:
    return _pose_bracos.estado() if _pose_bracos else {}


func _irmao_pose(nome: String) -> Node:
    if _irmaos_pose.get(nome) == null and get_parent():
        _irmaos_pose[nome] = get_parent().get_node_or_null(nome)
    return _irmaos_pose.get(nome)


## O que os bracos dele estao fazendo, lido dos donos do
## estado: colo > brinquedo na mao (duas maos, casa com o
## posicao_frente que posiciona o brinquedo) > pedindo
## brinquedo (braco levantado p/ mae) > manhoso perto dela
## esperando/seguindo parado (pedir colo, bracos pra cima).
func _pose_do_contexto() -> StringName:
    if dormindo or _dormir_fase != "" or _soneca_fase in [
            "deitando", "dormindo", "levantando"]:
        return &""
    var logica := _irmao_pose("LogicaDia")
    if logica and logica.has_method("no_colo") \
            and logica.no_colo():
        return &"colo"
    var fase_a := _irmao_pose("FaseAPlaceholders")
    var brinq = fase_a.brinquedos_roupa() \
        if fase_a and fase_a.has_method("brinquedos_roupa") \
        else null
    if brinq and brinq.filho_com_brinquedo():
        return &"segurar_duas_maos"
    var mae_no: Node3D = mae if mae else _irmao_pose("Jogador")
    var dist_mae := 99.0
    if mae_no:
        var d := mae_no.global_position - global_position
        d.y = 0.0
        dist_mae = d.length()
    if brinq and brinq.has_method("pedido_brinquedo_ativo") \
            and brinq.pedido_brinquedo_ativo() \
            and dist_mae < 3.5:
        return &"alcancar_alto"
    if sentado_em == "" and _vel_atual < 0.30 \
            and dist_mae < 1.40 and (_esperando_mae \
                or estado in ["seguindo", "olhando_mae"]):
        return &"pedir_colo"
    return &""


func _atualizar_pose_bracos() -> void:
    if _pose_bracos == null:
        return
    _pose_bracos.definir_pose(_pose_manual \
        if _pose_manual != &"" else _pose_do_contexto())
    _pose_bracos.definir_suprimido(dormindo \
        or _dormir_fase != "" or _soneca_fase in ["deitando",
            "dormindo", "levantando"] or (_acao_atual != &"" \
            and _acao_alvo > 0.0 \
            and _acao_atual not in [&"sentar_cadeira",
                &"sentar_chao"]))
    _pose_bracos.definir_velocidade(_vel_atual)


func _definir_modo_andar(modo: StringName) -> void:
    if _modo_andar == modo:
        return
    _modo_andar = modo
    _fator_velocidade = FATOR_PREGUICOSO \
        if modo == &"andar_preguicoso" else 1.0
    if _arvore:
        var grafo := _arvore.tree_root as AnimationNodeBlendTree
        (grafo.get_node("walk") as AnimationNodeAnimation) \
            .animation = modo
        _arvore.set("parameters/busca_walk/seek_request", 0.0)

func _process(delta: float) -> void:
    _atualizar_pose_bracos()
    if _zzz_soneca:
        var mostrar := _soneca_fase == "dormindo" and ativo
        _zzz_soneca.visible = mostrar
        if mostrar:
            _zzz_t += delta
            var sobe := fmod(_zzz_t, 2.4) / 2.4
            _zzz_soneca.position.y = 0.85 + sobe * 0.22
            _zzz_soneca.modulate.a = 0.9 * sin(sobe * PI)
    if _reacao_t > 0.0:
        _reacao_t -= delta
    if _repreensoes > 0:
        # janela do excesso: ~1 min sem "nao" apaga uma
        _sem_repreensao_t += delta
        if _sem_repreensao_t >= 60.0:
            _sem_repreensao_t = 0.0
            _repreensoes -= 1
    if _mat_roupa:
        _mat_roupa.set_shader_parameter("base_y",
            global_position.y)
    if _animacao_congelada:
        return
    if not is_equal_approx(_acao_mistura, _acao_alvo):
        _acao_mistura = move_toward(_acao_mistura, _acao_alvo,
            4.0 * delta)
        _aplicar_animacao()
    # fora do if da mistura (mesmo travamento da mae)
    if _acao_alvo == 0.0 and _acao_mistura < 0.01:
        _acao_atual = &""
    if _acao_tempo > 0.0:
        _acao_tempo -= delta
        if _acao_tempo <= 0.0:
            if _proxima_acao != &"":
                var proxima := _proxima_acao
                var da_rotina := _acao_da_rotina
                _proxima_acao = &""
                _tocar_animacao(proxima, da_rotina, false)
            else:
                parar_animacao()

## Blend e escala do ciclo seguem a velocidade REAL do corpo:
## parado = idle, andando devagar = passo devagar (sem deslize).
func _atualizar_animacao(delta: float, vel_h: float) -> void:
    if _animacao_congelada:
        return
    var alvo := smoothstep(0.03, 0.30, vel_h)
    _mistura = move_toward(_mistura, alvo, 3.5 * delta)
    var natural := VEL_NATURAL_PREGUICOSO \
        if _modo_andar == &"andar_preguicoso" \
        else VEL_NATURAL_CORRER if _modo_andar == &"correr" \
        else VEL_NATURAL_WALK
    _escala_walk = clampf(vel_h / natural, 0.45, 2.6)
    _aplicar_animacao()

# ---------- rotas entre waypoints ----------
func _ponto_mais_perto() -> int:
    var melhor := 0
    var menor := 1e9
    for i in PONTOS.size():
        var d := global_position.distance_to(_ponto3d(i))
        if d < menor:
            menor = d
            melhor = i
    return melhor

## BFS no grafo pequeno; devolve os indices a andar (sem o inicial).
func _rota(de: int, para: int) -> Array:
    if de == para:
        return [para]
    var anterior := {de: -1}
    var fila: Array = [de]
    while not fila.is_empty():
        var atual: int = fila.pop_front()
        if atual == para:
            break
        for viz in LIGACOES[atual]:
            if not anterior.has(viz):
                anterior[viz] = atual
                fila.append(viz)
    var caminho: Array = []
    var passo := para
    while passo != -1 and passo != de:
        caminho.push_front(passo)
        passo = int(anterior.get(passo, -1))
    return caminho

func _voltar_para_casa() -> void:
    cancelar_alvo()
    _cancelar_soneca()
    _caminho = _rota(_ponto_mais_perto(), CASA)
    estado = "voltando"
    _timer = 30.0

func _parar(tempo: float) -> void:
    estado = "parado"
    _caminho.clear()
    _timer = tempo
    _yaw_base = _yaw
    _timer_olhar = randf_range(1.2, 2.2)

# ---------- as 4 rotinas em ronda ----------
## Cada acao: ir a um ponto e esperar la / seguir a mae /
## olhar o gato. Fila vazia = proxima rotina (4 volta pra 1).
func _montar_fila() -> void:
    _acao_iniciada = false
    _caminho.clear()
    match rotina:
        1:  # ronda comum pela sala
            _fila = [
                {"tipo": "ir", "ponto": 1, "espera": 2.0,
                 "expressao": &"feliz"},
                {"tipo": "ir", "ponto": 2, "espera": 2.5,
                 "expressao": &"neutra"},
                {"tipo": "ir", "ponto": 1, "espera": 1.0,
                 "expressao": &"feliz"},
                {"tipo": "ir", "ponto": 3, "espera": 1.5,
                 "expressao": &"feliz"},
                {"tipo": "ir", "ponto": 4, "espera": 2.5,
                 "expressao": &"neutra"},
                {"tipo": "ir", "ponto": 3, "espera": 1.0,
                 "expressao": &"feliz"},
                {"tipo": "ir", "ponto": 0, "espera": 1.0,
                 "expressao": &"feliz"},
                {"tipo": "sentar", "tempo": 4.5,
                 "expressao": &"feliz"},
            ]
        2:  # vai ate a cozinha e volta
            _fila = [
                {"tipo": "ir", "ponto": 5, "espera": 1.0,
                 "expressao": &"neutra"},
                {"tipo": "ir", "ponto": 6, "espera": 3.5,
                 "expressao": &"feliz"},
                {"tipo": "ir", "ponto": 5, "espera": 0.5,
                 "expressao": &"sonolento"},
                {"tipo": "ir", "ponto": 0, "espera": 1.0,
                 "expressao": &"sonolento",
                 "andar": &"andar_preguicoso"},
                {"tipo": "sentar", "tempo": 3.5,
                 "expressao": &"sonolento"},
            ]
        3:  # segue a mae um tempo, manhoso
            _fila = [
                {"tipo": "seguir_mae", "tempo": 9.0,
                 "expressao": &"manhoso"},
                {"tipo": "ir", "ponto": 0, "espera": 2.0,
                 "expressao": &"neutra"},
            ]
        _:  # 4: corredor, olha o gato, e o ciclo recomeca
            _fila = [
                {"tipo": "ir", "ponto": 5, "espera": 0.5,
                 "expressao": &"neutra"},
                {"tipo": "ir", "ponto": 7, "espera": 0.5,
                 "expressao": &"neutra"},
                {"tipo": "ir", "ponto": 8, "espera": 0.0,
                 "expressao": &"neutra"},
                {"tipo": "olhar_gato", "tempo": 3.5,
                 "expressao": &"surpreso"},
                {"tipo": "ir", "ponto": 7, "espera": 0.5,
                 "expressao": &"feliz"},
                {"tipo": "ir", "ponto": 0, "espera": 1.0,
                 "expressao": &"feliz"},
                {"tipo": "sentar", "tempo": 3.5,
                 "expressao": &"feliz"},
            ]

func _avancar_acao() -> void:
    if _sentar_fase in ["subindo", "sentado", "descendo"]:
        _sair_do_assento()
    _sentar_fase = ""
    if _acao_da_rotina:
        parar_animacao()
    _definir_modo_andar(&"walk")
    if not _fila.is_empty():
        _fila.pop_front()
    _acao_iniciada = false
    _caminho.clear()
    if _fila.is_empty():
        rotina = rotina % 4 + 1
        _montar_fila()

func _decidir_ronda(delta: float) -> Vector3:
    if _fila.is_empty():
        _montar_fila()
    var acao: Dictionary = _fila[0]
    if not _acao_iniciada:
        _acao_iniciada = true
        acao["fase"] = "inicio"
        _definir_expressao(acao.get("expressao", &"neutra"))
    match acao["tipo"]:
        "ir":
            return _acao_ir(delta, acao)
        "seguir_mae":
            return _acao_seguir_mae(delta, acao)
        "sentar":
            return _acao_sentar(delta, acao)
        "olhar_gato":
            estado = "olhando_gato"
            if gato:
                _olhar_para(gato.global_position)
            if acao["fase"] == "inicio":
                acao["fase"] = "olhando"
                _timer = float(acao["tempo"])
                _tocar_animacao(&"pular", true)  # pulinho de alegria
            _timer -= delta
            if _timer <= 0.0:
                _avancar_acao()
            return Vector3.ZERO
    return Vector3.ZERO

func _acao_ir(delta: float, acao: Dictionary) -> Vector3:
    if acao["fase"] == "inicio":
        acao["fase"] = "andando"
        _definir_modo_andar(acao.get("andar", &"walk"))
        _caminho = _rota(_ponto_mais_perto(), int(acao["ponto"]))
        estado = "andando"
    if acao["fase"] == "andando":
        var desejo := _andar_caminho()
        if _caminho.is_empty():  # chegou
            if float(acao["espera"]) > 0.0:
                acao["fase"] = "esperando"
                estado = "parado"
                _definir_modo_andar(&"walk")
                if acao.has("acao_espera"):
                    _tocar_animacao(acao["acao_espera"], true)
                _timer = float(acao["espera"])
                _yaw_base = _yaw
                _timer_olhar = randf_range(1.2, 2.2)
            else:
                _avancar_acao()
            return Vector3.ZERO
        return desejo
    # esperando no ponto: olha ao redor de leve
    estado = "parado"
    _timer_olhar -= delta
    if _timer_olhar <= 0.0:
        _timer_olhar = randf_range(1.4, 2.6)
        _yaw_alvo = _yaw_base + randf_range(-0.7, 0.7)
    _timer -= delta
    if _timer <= 0.0:
        _avancar_acao()
    return Vector3.ZERO

## Sentar em assento alto (sofa/cadeira/poltrona/banqueta):
## anda ate a frente do assento, sobe com a transicao
## Stand_To_Sit elevando a origem p/ o bumbum apoiar no tampo
## e as pernas danglarem balancando, fica o tempo da acao e
## desce de volta. Sem assento livre (movido, ocupado, casa
## vazia): espera em pe no canto -- NUNCA senta no chao com
## essa animacao (pedido do Lukas).
func _acao_sentar(delta: float, acao: Dictionary) -> Vector3:
    if acao["fase"] == "inicio":
        var casa := get_parent()
        var opcoes: Array = casa.assentos_para_filho(
            acao.has("assento_id")) \
            if casa and casa.has_method("assentos_para_filho") else []
        # Fase C: cadeira especifica (comer na mesa); se ela
        # ocupou no caminho, desiste sem esperar em pe travado
        # (a rechamada da rotina tenta de novo, Correcao C1)
        if acao.has("assento_id"):
            opcoes = opcoes.filter(func(opcao: Dictionary) -> bool:
                return String(opcao["id"]) \
                    == String(acao["assento_id"]))
            if opcoes.is_empty():
                _avancar_acao()
                return Vector3.ZERO
        if opcoes.is_empty():
            acao["fase"] = "espera_pe"
            _sentar_fase = "espera_pe"
            estado = "parado"
            _timer = float(acao["tempo"])
            _yaw_base = _yaw
            _timer_olhar = randf_range(1.2, 2.2)
            return Vector3.ZERO
        _assento = opcoes[0]
        acao["fase"] = "andando"
        _sentar_fase = "andando"
        _sentar_t = 0.0
        estado = "andando"
        var aprox := _aproximacao_assento()
        _caminho = _rota(_ponto_mais_perto(),
            _ponto_mais_perto_de(aprox))
    match acao["fase"]:
        "andando":
            _sentar_t += delta
            if _sentar_t > 14.0:
                # nao alcancou (movel no caminho): espera em pe
                acao["fase"] = "espera_pe"
                _sentar_fase = "espera_pe"
                estado = "parado"
                _timer = float(acao["tempo"])
                _assento = {}
                return Vector3.ZERO
            if not _caminho.is_empty():
                return _andar_caminho()
            var aprox := _aproximacao_assento()
            var d := aprox - global_position
            d.y = 0.0
            if d.length() > 0.13:
                var vel := VELOCIDADE_PASSEIO \
                    * clampf(d.length() / 0.55, 0.35, 1.0)
                return d.normalized() * vel
            # chegou na frente do assento: sobe
            acao["fase"] = "subindo"
            _sentar_fase = "subindo"
            _sentar_t = 0.0
            _sentar_de = global_position
            estado = "sentando"
            sentado_em = String(_assento["id"])
            (get_node("Colisao") as CollisionShape3D).disabled = true
            _tocar_animacao(&"sentar_cadeira", true)
            return Vector3.ZERO
        "subindo":
            _sentar_t += delta
            var t := clampf(_sentar_t / DURACAO_SUBIR, 0.0, 1.0)
            var frente: Vector3 = _assento["frente"]
            var ponto: Vector3 = _assento["posicao"]
            var origem_transicao := ponto + frente * RECUO_TRANSICAO
            var deslize := smoothstep(0.0, 0.35, t)
            var elevacao := smoothstep(0.30, 1.0, t) \
                * _altura_origem_assento()
            global_position = _sentar_de.lerp(
                origem_transicao, deslize) \
                + Vector3(0.0, elevacao, 0.0)
            _olhar_para(ponto + frente * 2.0)
            if t >= 1.0:
                # loop sentar_cadeira assume: origem no ponto final
                global_position = ponto \
                    + Vector3(0.0, _altura_origem_assento(), 0.0)
                acao["fase"] = "sentado"
                _sentar_fase = "sentado"
                estado = "sentado"
                _timer = float(acao["tempo"])
            return Vector3.ZERO
        "sentado":
            var frente2: Vector3 = _assento["frente"]
            _olhar_para(global_position + frente2 * 2.0)
            _timer -= delta
            if _timer <= 0.0:
                acao["fase"] = "descendo"
                _sentar_fase = "descendo"
                _sentar_t = 0.0
                _sentar_de = global_position
                parar_animacao()
            return Vector3.ZERO
        "descendo":
            _sentar_t += delta
            var t2 := clampf(_sentar_t / DURACAO_DESCER, 0.0, 1.0)
            var suave := t2 * t2 * (3.0 - 2.0 * t2)
            global_position = _sentar_de.lerp(
                _aproximacao_assento(), suave)
            if t2 >= 1.0:
                _sair_do_assento()
                _avancar_acao()
            return Vector3.ZERO
        _:  # espera_pe: sem assento, fica em pe olhando ao redor
            estado = "parado"
            _timer_olhar -= delta
            if _timer_olhar <= 0.0:
                _timer_olhar = randf_range(1.4, 2.6)
                _yaw_alvo = _yaw_base + randf_range(-0.7, 0.7)
            _timer -= delta
            if _timer <= 0.0:
                _sentar_fase = ""
                _avancar_acao()
            return Vector3.ZERO

func _aproximacao_assento() -> Vector3:
    # main.gd pode mandar o ponto de aproximacao (cadeira de
    # jantar: chega por tras, a frente e a mesa -- Fase C)
    if _assento.has("aproximacao"):
        var pronta: Vector3 = _assento["aproximacao"]
        pronta.y = 0.02
        return pronta
    var aprox: Vector3 = (_assento["posicao"] as Vector3) \
        + (_assento["frente"] as Vector3) * 0.62
    aprox.y = 0.02
    return aprox

## Quanto elevar a origem p/ o bumbum apoiar no tampo do
## assento e os pes danglarem (balancar as pernas).
func _altura_origem_assento() -> float:
    return maxf(float(_assento["altura_assento"]) - SOLA_SENTADO,
        0.05)

func _ponto_mais_perto_de(alvo: Vector3) -> int:
    var melhor := 0
    var menor := 1e9
    for i in PONTOS.size():
        var d := alvo.distance_to(_ponto3d(i))
        if d < menor:
            menor = d
            melhor = i
    return melhor

## Sai do assento de uma vez (fim da descida ou interrupcao):
## capsula religada, origem no chao, sem dono de assento.
func _sair_do_assento() -> void:
    sentado_em = ""
    _assento = {}
    _sentar_fase = ""
    (get_node("Colisao") as CollisionShape3D).disabled = false
    if global_position.y > 0.05:
        global_position.y = 0.02

# ---------- dormir com a mae na cama de casal ----------
## Refino 2026-12-26: segundo quarto vira escritorio e o filho
## dorme com a mae. ir_dormir anda pelo grafo (sala -> corredor
## -> quarto, se a porta estiver aberta; fechada, espera manhoso
## no caminho), senta na borda oeste e deita ao lado dela
## (animacoes geradas em filho_deitar.py, origem no centro da
## cama). acordar levanta pelo lado oeste e volta pra sala.
func ir_dormir(centro_cama: Vector3, yaw_cama: float) -> void:
    if _dormir_fase in ["andando_cama", "deitando", "dormindo"]:
        return
    _cancelar_cena_gato("dormir", false)
    _cancelar_soneca()  # noite vence a soneca, sem misturar
    cancelar_alvo()
    _sair_do_assento()
    parar_animacao()
    _definir_modo_andar(&"andar_preguicoso")
    _cama_centro = centro_cama
    _cama_centro.y = 0.0
    _cama_yaw = yaw_cama
    _dormir_fase = "andando_cama"
    _em_ronda = false
    _fila.clear()
    _caminho = _rota(_ponto_mais_perto(), 12)
    estado = "andando_dormir"
    _definir_expressao(&"sonolento")
    _timer = 60.0

func acordar() -> void:
    _pesadelo = false  # acordar_pesadelo religa depois
    _esperando_mae = false
    if _dormir_fase not in ["deitando", "dormindo"]:
        # K17: acordar() generico na soneca acorda calmo em
        # vez de nao fazer nada (a logica distingue pela
        # esta_em_soneca_tarde e usa encerrar_soneca_tarde)
        if _soneca_fase in ["deitando", "dormindo"]:
            encerrar_soneca_tarde(true)
        return
    _dormir_fase = "levantando"
    dormindo = false
    _dormir_timer = 2.4
    estado = "levantando_cama"
    _definir_expressao(&"sonolento")
    _tocar_animacao(&"levantar_transicao", true, false)

func esta_dormindo() -> bool:
    return dormindo


# ---------- K29: pesadelo ocasional (ponte, sem terror) ----------
func em_pesadelo() -> bool:
    return _pesadelo


## Acorda do sono chamando: levanta pelo lado da cama e fica
## ali chorando/conversando ate acolherem (colo/incentivo na
## logica). Nada sobrenatural: e so uma crianca assustada.
func acordar_pesadelo() -> bool:
    if not dormindo:
        return false
    acordar()
    _pesadelo = true
    return true


## Acolhido: aliviado e volta pra cama sozinho (ir_dormir).
func acalmar_pesadelo(centro_cama: Vector3,
        yaw_cama: float) -> bool:
    if not _pesadelo:
        return false
    _pesadelo = false
    parar_animacao()
    _definir_expressao(&"aliviado", true)
    _reacao_t = 2.0
    ir_dormir(centro_cama, yaw_cama)
    return true


## No colo ele relaxa (a logica chama apos uns segundos de
## colo); quem manda de volta pra cama e acalmar_pesadelo
## ao soltar, pra nao teleportar do colo pra cama.
func pesadelo_relaxou_no_colo() -> void:
    if _pesadelo:
        parar_animacao()
        _definir_expressao(&"aliviado", true)
        _reacao_t = 2.0

func fase_dormir() -> String:
    return _dormir_fase

## Deita direto (screenshot/teste/logica de abertura do dia).
func forcar_dormindo(centro_cama: Vector3, yaw_cama: float) -> void:
    _cancelar_cena_gato("dormir", false)
    _cancelar_soneca()
    _esperando_mae = false
    _sair_do_assento()
    _cama_centro = centro_cama
    _cama_centro.y = 0.0
    _cama_yaw = yaw_cama
    _dormir_fase = "dormindo"
    dormindo = true
    _em_ronda = false
    _fila.clear()
    _caminho.clear()
    global_position = _cama_centro
    velocity = Vector3.ZERO
    _vel_atual = 0.0
    # modelo sem o PI de frente: cabeca p/ oeste,
    # quadril p/ o lado sul da cama (provado na foto da cama)
    modelo.rotation.y = 0.0
    _yaw = _cama_yaw + 0.17
    _yaw_alvo = _yaw
    rotation.y = _yaw
    estado = "dormindo"
    (get_node("Colisao") as CollisionShape3D).disabled = true
    _definir_expressao(&"sonolento")
    _tocar_animacao(&"deitar", true, false)

func _sair_do_dormir() -> void:
    _pesadelo = false
    if _dormir_fase == "":
        return
    modelo.rotation.y = PI
    _dormir_fase = ""
    dormindo = false
    (get_node("Colisao") as CollisionShape3D).disabled = false
    if global_position.y > 0.05:
        global_position.y = 0.02

func _lado_cama() -> Vector3:
    var lado: Vector3 = _cama_centro + Basis(Vector3.UP, _cama_yaw) \
        * Vector3(-0.98, 0.0, 0.08)
    lado.y = 0.02
    return lado

func _decidir_dormir(delta: float) -> Vector3:
    match _dormir_fase:
        "andando_cama":
            if not _caminho.is_empty():
                return _andar_caminho()
            var lado := _lado_cama()
            var d := lado - global_position
            d.y = 0.0
            if d.length() > 0.16:
                return d.normalized() * VELOCIDADE_PASSEIO \
                    * FATOR_PREGUICOSO
            _dormir_fase = "deitando"
            _dormir_timer = 2.4
            estado = "deitando"
            global_position = _cama_centro
            velocity = Vector3.ZERO
            _vel_atual = 0.0
            modelo.rotation.y = 0.0
            _yaw = _cama_yaw + 0.17
            _yaw_alvo = _yaw
            rotation.y = _yaw
            (get_node("Colisao") as CollisionShape3D).disabled = true
            _tocar_animacao(&"deitar", true)
            return Vector3.ZERO
        "deitando":
            _dormir_timer -= delta
            if _dormir_timer <= 0.0:
                _dormir_fase = "dormindo"
                dormindo = true
                estado = "dormindo"
            return Vector3.ZERO
        "dormindo":
            return Vector3.ZERO
        "levantando":
            _dormir_timer -= delta
            if _dormir_timer <= 0.0:
                global_position = _lado_cama()
                velocity = Vector3.ZERO
                _vel_atual = 0.0
                modelo.rotation.y = PI
                _yaw = _cama_yaw - PI / 2.0  # encarando a cama
                _yaw_alvo = _yaw
                rotation.y = _yaw
                (get_node("Colisao") as CollisionShape3D) \
                    .disabled = false
                parar_animacao()
                _definir_modo_andar(&"andar_preguicoso")
                if _pesadelo:
                    # K29: fica ao lado da cama chamando
                    _dormir_fase = "pesadelo"
                    estado = "pesadelo"
                    _definir_expressao(&"chorando", true)
                    _tocar_animacao(&"conversa", true)
                    if mae:
                        _olhar_para(mae.global_position)
                else:
                    _definir_expressao(&"neutra")
                    _dormir_fase = "voltando"
                    estado = "voltando"
                    _caminho = _rota(12, CASA)
            return Vector3.ZERO
        "voltando":
            if not _caminho.is_empty():
                return _andar_caminho()
            _dormir_fase = ""
            _definir_modo_andar(&"walk")
            _iniciar_ronda(1)
            estado = "parado"
            return Vector3.ZERO
        "pesadelo":
            # parado ao lado da cama, olhando pra mae
            if mae:
                _olhar_para(mae.global_position)
            return Vector3.ZERO
    return Vector3.ZERO

# ---------- K17: soneca da tarde ----------
## Contrato com a logica (Agente A): ela decide QUANDO e a
## economia de atencao; aqui so o corpo. destino = centro
## onde ele deita, na MESMA convencao do ir_dormir: origem
## da animacao deitar (cama de casal: centro da peca com
## y=0, yaw da peca -- pose e aproximacao pelo lado oeste
## ja provadas a noite). destino.y e a altura da ORIGEM:
## cama y=0; sofa, y ~= altura_assento - altura do colchao
## embutida na animacao (calibrar no visual, ~0,0-0,1).
## A aproximacao e destino + Basis(UP,yaw)*(-0,98,0,0,08)
## no chao: esse lado precisa estar livre e alcancavel pelo
## grafo da ronda (cama: lado oeste; sofa: passar
## yaw = yaw_do_sofa + PI p/ aproximar pela frente dele).
## Rota: grafo de PONTOS ate o ponto perto da aproximacao +
## trecho final reto curto -- destino longe do grafo pode
## cruzar movel no trecho final, entao destino bom e cama
## de casal ou sofa da sala perto da ronda.
## Retorna false sem mudar nada se: ja em soneca, dormindo/
## indo dormir a noite, pesadelo, no colo (ativo=false),
## esperando a mae fora da ronda, ou sentado/subindo/
## descendo de assento (comendo nao interrompe; a logica
## encerra o sentar ou tenta de novo depois).
func iniciar_soneca_tarde(destino: Vector3, yaw: float) -> bool:
    if _soneca_fase != "" or dormindo or _dormir_fase != "" \
            or _pesadelo or _esperando_mae or not ativo \
            or sentado_em != "" \
            or _sentar_fase in ["subindo", "sentado", "descendo"]:
        return false
    _cancelar_cena_gato("soneca", false)
    cancelar_alvo()  # tarefa de brinquedo cede pra soneca
    _sair_do_assento()  # andando p/ assento/espera em pe: solta
    parar_animacao()
    _reacao_t = 0.0
    _soneca_destino = destino
    _soneca_yaw = yaw
    _soneca_calmo = true
    _soneca_fase = "andando"
    _soneca_timer = 0.0
    _em_ronda = false
    _fila.clear()
    var aprox := _aproximacao_soneca()
    _caminho = _rota(_ponto_mais_perto(),
        _ponto_mais_perto_de(aprox)) \
        if global_position.distance_to(aprox) > 0.35 else []
    estado = "andando_soneca"
    _definir_modo_andar(&"andar_preguicoso")
    _definir_expressao(&"sonolento", true)
    _resetar_vigia()
    return true


## Acorda e levanta. calmo: aliviado -> gesto_feliz/feliz,
## corpo relaxado, volta pra ronda andando normal.
## calmo=false: manhoso -> birra curta (bravo ~2,4 s, sem
## emitir baguncou -- a cobranca de atencao e da logica,
## nao duplicar aqui), nao quer seguir a mae por um tempo
## e volta arrastando no andar preguicoso. Chamado na ida
## (andando), ele so desiste e reage no lugar. No colo
## (ativo=false) nao ha levantar: encerra o estado e so a
## expressao conta a historia.
func encerrar_soneca_tarde(calmo: bool) -> void:
    if _soneca_fase in ["", "levantando", "reacao", "voltando"]:
        return
    _soneca_calmo = calmo
    dormindo = false
    _pesadelo = false
    if not ativo:
        _soneca_fase = ""
        _definir_expressao(&"aliviado" if calmo else &"manhoso",
            true)
        _reacao_t = 2.0
        return
    if _soneca_fase == "andando":
        _soneca_fase = "reacao"
        _soneca_timer = 2.4
        estado = "acordando_soneca"
        _caminho.clear()
        _reagir_acordar_soneca()
        return
    _soneca_fase = "levantando"
    _soneca_timer = 2.4
    estado = "levantando_soneca"
    _definir_expressao(&"sonolento" if calmo else &"manhoso",
        true)
    _tocar_animacao(&"levantar_transicao", true, false)


## True da ida ate acordar (andando/deitando/dormindo).
## Levantando/reacao/voltando ja e "acordado" pra logica.
func esta_em_soneca_tarde() -> bool:
    return _soneca_fase in ["andando", "deitando", "dormindo"]


## Fase crua p/ teste/debug da logica ("" = sem soneca).
func fase_soneca_tarde() -> String:
    return _soneca_fase


func _aproximacao_soneca() -> Vector3:
    var lado: Vector3 = _soneca_destino \
        + Basis(Vector3.UP, _soneca_yaw) \
        * Vector3(-0.98, 0.0, 0.08)
    lado.y = 0.02
    return lado


## Expressao + gesto do acordar, legivel de longe: calmo
## alivia e comemora; manhoso faz birra de corpo inteiro.
func _reagir_acordar_soneca() -> void:
    if mae:
        _olhar_para(mae.global_position)
    if _soneca_calmo:
        _definir_expressao(&"aliviado", true)
        _tocar_animacao(&"gesto_feliz", true)
        _espera_seguir = 0.0
    else:
        _definir_expressao(&"bravo", true)
        _tocar_animacao(&"bravo", true)
        _espera_seguir = 20.0  # nao quer seguir tao cedo
    _reacao_t = 0.0  # a fase reacao segura o corpo, nao isto


## Interrupcao externa (ronda nova/chamar, colo, noite,
## teleporte, vigia): limpa a soneca sem teleporte entre
## comodos. Deitado, pousa no lado de aproximacao (onde o
## levantar terminaria); no colo, quem manda na posicao e
## a logica e aqui so o estado limpa.
func _cancelar_soneca() -> void:
    if _soneca_fase == "":
        return
    var estava_deitado := _soneca_fase in ["deitando",
        "dormindo", "levantando"]
    _soneca_fase = ""
    dormindo = false
    modelo.rotation.y = PI
    (get_node("Colisao") as CollisionShape3D).disabled = false
    if estava_deitado and ativo:
        global_position = _aproximacao_soneca()
        velocity = Vector3.ZERO
        _vel_atual = 0.0
    elif global_position.y > 0.05 and ativo:
        global_position.y = 0.02
    _definir_modo_andar(&"walk")


func _decidir_soneca(delta: float) -> Vector3:
    match _soneca_fase:
        "andando":
            _soneca_timer += delta
            if _soneca_timer > 35.0:
                # porta fechada/movel no caminho: desiste
                # manhoso em vez de travar a logica pra sempre
                _cancelar_soneca()
                _definir_expressao(&"manhoso", true)
                _reacao_t = 2.0
                _voltar_para_casa()
                return Vector3.ZERO
            if not _caminho.is_empty():
                return _andar_caminho()
            var aprox := _aproximacao_soneca()
            var d := aprox - global_position
            d.y = 0.0
            if d.length() > 0.16:
                return d.normalized() * VELOCIDADE_PASSEIO \
                    * FATOR_PREGUICOSO
            _soneca_fase = "deitando"
            _soneca_timer = 2.4
            estado = "deitando_soneca"
            global_position = _soneca_destino
            velocity = Vector3.ZERO
            _vel_atual = 0.0
            modelo.rotation.y = 0.0
            _yaw = _soneca_yaw + 0.17
            _yaw_alvo = _yaw
            rotation.y = _yaw
            (get_node("Colisao") as CollisionShape3D).disabled = true
            _definir_expressao(&"sonolento", true)
            _tocar_animacao(&"deitar", true)
            return Vector3.ZERO
        "deitando":
            _soneca_timer -= delta
            if _soneca_timer <= 0.0:
                _soneca_fase = "dormindo"
                dormindo = true
                estado = "dormindo_soneca"
            return Vector3.ZERO
        "dormindo":
            # respiracao ja vem no loop deitar; Zzz no _process
            return Vector3.ZERO
        "levantando":
            _soneca_timer -= delta
            if _soneca_timer <= 0.0:
                global_position = _aproximacao_soneca()
                velocity = Vector3.ZERO
                _vel_atual = 0.0
                modelo.rotation.y = PI
                _yaw = _soneca_yaw - PI / 2.0  # encarando o movel
                _yaw_alvo = _yaw
                rotation.y = _yaw
                (get_node("Colisao") as CollisionShape3D) \
                    .disabled = false
                parar_animacao()
                _soneca_fase = "reacao"
                _soneca_timer = 2.4
                estado = "acordando_soneca"
                _reagir_acordar_soneca()
            return Vector3.ZERO
        "reacao":
            if mae:
                _olhar_para(mae.global_position)
            _soneca_timer -= delta
            if _soneca_timer <= 0.0:
                parar_animacao()
                if _soneca_calmo:
                    _definir_expressao(&"feliz", true)
                else:
                    _definir_expressao(&"manhoso", true)
                # destino fora da area da ronda (cama no
                # quarto): volta pelo grafo; na sala, ronda
                # retoma de onde ele esta
                var planta := Vector2(global_position.x,
                    -global_position.z)
                if planta.x > 5.35 or planta.y > 5.88:
                    _soneca_fase = "voltando"
                    estado = "voltando_soneca"
                    _definir_modo_andar(&"walk" if _soneca_calmo
                        else &"andar_preguicoso")
                    _caminho = _rota(_ponto_mais_perto(), CASA)
                else:
                    _soneca_fase = ""
                    _definir_modo_andar(&"walk")
                    _iniciar_ronda(1)
                    estado = "parado"
            return Vector3.ZERO
        "voltando":
            if not _caminho.is_empty():
                return _andar_caminho()
            _soneca_fase = ""
            _definir_modo_andar(&"walk")
            _iniciar_ronda(1)
            estado = "parado"
            return Vector3.ZERO
    return Vector3.ZERO

func _mae_disponivel() -> bool:
    if mae == null:
        return false
    var p := mae.global_position
    # dentro de casa e nao alem do corredor (ele nao abre portas)
    return p.x > 0.05 and p.x < 5.45 and -p.z > 0.05 and -p.z < 5.95

func _acao_seguir_mae(delta: float, acao: Dictionary) -> Vector3:
    if acao["fase"] == "inicio":
        if _mae_disponivel():
            acao["fase"] = "olhando"
            estado = "olhando_mae"
            _timer = 1.0
        else:
            # mae fora/alem do corredor: espera no meio da sala
            # olhando pra porta, manhoso, e segue a ronda
            acao["fase"] = "esperando_mae"
            _caminho = _rota(_ponto_mais_perto(), 1)
            estado = "andando"
            _timer = 6.0
    match acao["fase"]:
        "olhando":
            if mae:
                _olhar_para(mae.global_position)
            _timer -= delta
            if _timer <= 0.0:
                acao["fase"] = "seguindo"
                estado = "seguindo"
                _timer = float(acao["tempo"])
                _sem_visao = 0.0
            return Vector3.ZERO
        "seguindo":
            _timer -= delta
            if _timer <= 0.0 or not _mae_disponivel():
                _espera_seguir = ESPERA_ENTRE_SEGUIR
                _avancar_acao()
                return Vector3.ZERO
            return _seguir_mae(delta, false)
        "esperando_mae":
            _timer -= delta
            if _mae_disponivel():
                acao["fase"] = "olhando"
                estado = "olhando_mae"
                _timer = 0.8
                return Vector3.ZERO
            if not _caminho.is_empty():
                return _andar_caminho()
            estado = "parado"
            _olhar_para(Vector3(0.1, 0.0, -1.05))  # porta de entrada
            if _timer <= 0.0:
                # mae nao apareceu: birra curta e segue a ronda
                acao["fase"] = "birra"
                estado = "birra"
                _timer = 4.0
                _definir_expressao(&"bravo")
                _tocar_animacao(&"bravo", true)
                baguncou.emit("birra")
            return Vector3.ZERO
        "birra":
            _timer -= delta
            if _timer <= 0.0:
                _avancar_acao()
            return Vector3.ZERO
    return Vector3.ZERO

# ---------- K20: cenas com o gato ----------
## Carinho/brincar/puxar rabo/dormir junto, legiveis sem
## texto: gesto + expressao + pose_bracos existentes
## (sentar_chao com mao estendida, pedir_colo chamando,
## rindo/sonolento/surpreso; Zzz e do gato K15). Nenhum
## balao novo. O gato responde pela API dele (Agente B):
## receber_carinho/brincar_com_filho/fugir_de/
## permitir_dormir_junto/espaco_ao_lado/cancelar_interacao,
## tudo via has_method -- sem ela, a cena do filho roda e
## termina suave do mesmo jeito. Filho nao abre portas:
## gato fora do alcance (banheiro/escritorio/quarto 2, ou
## quarto principal com porta fechada) = cancela suave e
## tenta depois. Relacao/ escolha/cooldown: filho_gato.gd.
const DISTANCIA_CENA_GATO := {"carinho": 0.52, "brincar": 1.15,
    "puxar_rabo": 0.48, "dormir_junto": 0.78}
const TIMEOUT_APROXIMAR_GATO := 16.0

func _gato_dormindo() -> bool:
    if gato == null or not is_instance_valid(gato):
        return false
    if gato.has_method("esta_dormindo"):
        return bool(gato.esta_dormindo())
    return bool(gato.get("dormindo"))

func _gato_ocupado() -> bool:
    if gato == null or not is_instance_valid(gato):
        return true
    if gato.has_method("estado_k20"):
        var e: Dictionary = gato.estado_k20()
        if bool(e.get("comendo", false)) \
                or String(e.get("interacao", "")) == "fugir":
            return true
        if bool(e.get("dormindo", false)):
            # dormindo no sofa/cama vale dormir junto ao lado;
            # sem espaco livre ao lado, nao perturba
            return not bool(e.get("dormir_perto_ok", false))
    if gato.has_method("esta_comendo") \
            and bool(gato.esta_comendo()):
        return true
    if String(gato.get("estado")) in ["comendo", "pulando"]:
        return true
    # acordado no alto (bancada/sofa/mesa): fora do alcance
    return gato.global_position.y > 0.45 \
        and not _gato_dormindo()

## Gato ao alcance sem atravessar porta fechada: area da
## ronda (sala/cozinha/corredor) sempre; quarto principal
## (pontos 11/12, K2) so com a porta aberta -- quem liga
## porta_aberta e o main, igual ao gato. Sem o Callable,
## quarto conta como fechado (conservador). Banheiro/
## escritorio/quarto 2 nao tem ponto dele: nunca vai la.
func _rota_gato_livre() -> bool:
    if gato == null or not is_instance_valid(gato):
        return false
    var p := gato.global_position
    var y := -p.z
    if p.x >= 0.12 and p.x <= 5.35 and y >= 0.12 and y <= 5.88:
        return true
    if p.x > 5.35 and p.x <= 7.5 and y > 3.2 and y <= 5.88:
        return porta_aberta.is_valid() \
            and bool(porta_aberta.call("quarto_principal"))
    return false

func _filho_livre_gato() -> bool:
    if not ativo or _esperando_mae or _dormir_fase != "" \
            or _soneca_fase != "" or dormindo \
            or sentado_em != "" or _sentar_fase != "" \
            or not _alvo_fila.is_empty() or _reacao_t > 0.0 \
            or _pesadelo or bloqueio_externo_gato \
            or not _em_ronda:
        return false
    if _fila.is_empty() \
            or String(_fila[0].get("tipo", "")) != "ir":
        return false  # sentar/refeicao, seguir mae, olhar gato
    return true

func _contexto_gato() -> Dictionary:
    return {
        "filho_livre": _filho_livre_gato(),
        # demanda urgente aparece como choro (logica); o
        # supervisor pode travar antes via bloqueio_externo_gato
        "demanda_urgente": expressao \
            and expressao.expressao_atual() == &"chorando",
        "gato_presente": gato != null \
            and is_instance_valid(gato),
        "gato_dormindo": _gato_dormindo(),
        "gato_ocupado": _gato_ocupado(),
        "rota_livre": _rota_gato_livre(),
    }

## Poll raro (a cada 2 s): o modulo decide se ha cena agora.
func _poll_cena_gato(delta: float) -> void:
    _gato_poll_t -= delta
    if _gato_poll_t > 0.0:
        return
    _gato_poll_t = 2.0
    var escolha: String = filho_gato.escolher_cena(
        _contexto_gato())
    if escolha != "":
        _comecar_cena_gato(escolha)

func _comecar_cena_gato(nome: String) -> bool:
    if not _cena_gato.is_empty() or gato == null:
        return false
    if nome == "dormir_junto":
        # ANTES de aproximar: sem sono pesado a ponte K15
        # acorda a soneca quando ele chega a <0,75 m (B)
        if gato.has_method("permitir_dormir_junto"):
            gato.permitir_dormir_junto()
    filho_gato.iniciar_cena(nome)
    _cena_gato = {"nome": nome, "fase": "aproximando",
        "t": 0.0, "passo": 0}
    estado = "gato_" + nome
    _caminho = _rota(_ponto_mais_perto(),
        _ponto_mais_perto_de(gato.global_position))
    _definir_expressao(&"sonolento" if nome == "dormir_junto"
        else &"feliz")
    cena_gato.emit(nome, "inicio")
    return true

## Fim bom: registra na relacao e a ronda retoma a acao "ir"
## de onde estava (fase reinicia, expressao da acao volta).
func _terminar_cena_gato() -> void:
    var nome := cena_gato_atual()
    if nome == "":
        return
    _cena_gato = {}
    parar_animacao()
    definir_pose_bracos(&"")
    filho_gato.registrar_cena(nome)
    cena_gato.emit(nome, "fim")
    _retomar_ronda_pos_gato()

## Cancelamento suave (porta fechada, gato fugiu/subiu, mae
## pegou no colo, assento/soneca/tarefa chamou): sem
## penalidade, tenta de novo depois do retry do modulo.
## retomar=false quando quem interrompeu ja mandou na
## fila/estado (colo, dormir, ronda nova...). A interacao
## do gato encerra junto, menos a fuga do puxao.
func _cancelar_cena_gato(_motivo: String,
        retomar := true) -> void:
    var nome := cena_gato_atual()
    if nome == "":
        return
    _cena_gato = {}
    parar_animacao()
    definir_pose_bracos(&"")
    if nome in ["carinho", "brincar"] and gato \
            and is_instance_valid(gato) \
            and gato.has_method("cancelar_interacao"):
        gato.cancelar_interacao()
    filho_gato.cancelar_cena(nome)
    cena_gato.emit(nome, "cancelada")
    if retomar:
        _retomar_ronda_pos_gato()

func _retomar_ronda_pos_gato() -> void:
    _caminho.clear()
    estado = "parado"
    if _em_ronda and not _fila.is_empty():
        _acao_iniciada = false  # acao "ir" recomeca limpa

func _decidir_cena_gato(delta: float) -> Vector3:
    var nome := cena_gato_atual()
    if gato == null or not is_instance_valid(gato):
        _cancelar_cena_gato("sem_gato")
        return Vector3.ZERO
    _cena_gato["t"] = float(_cena_gato["t"]) + delta
    var t := float(_cena_gato["t"])
    var dist := global_position.distance_to(
        gato.global_position)
    match String(_cena_gato["fase"]):
        "aproximando":
            if not _rota_gato_livre() or _gato_ocupado():
                _cancelar_cena_gato("porta_fechada")
                return Vector3.ZERO
            if nome != "dormir_junto" and _gato_dormindo():
                _cancelar_cena_gato("gato_dormiu")
                return Vector3.ZERO
            if nome == "dormir_junto" and not _gato_dormindo():
                _cancelar_cena_gato("gato_acordou")
                return Vector3.ZERO
            if t > TIMEOUT_APROXIMAR_GATO:
                _cancelar_cena_gato("nao_alcancou")
                return Vector3.ZERO
            # dormir junto mira o espaco livre ao lado (B);
            # as outras cenas param a distancia do gato
            var alvo := gato.global_position
            var alvo_dist := float(DISTANCIA_CENA_GATO[nome])
            if nome == "dormir_junto" \
                    and gato.has_method("espaco_ao_lado"):
                var espaco: Vector3 = gato.espaco_ao_lado()
                if espaco != Vector3.INF:
                    alvo = espaco
                    alvo.y = 0.02
                    alvo_dist = 0.0
            var dist_alvo := global_position.distance_to(alvo)
            if dist_alvo <= alvo_dist + 0.12:
                _cena_gato["fase"] = "gesto"
                _cena_gato["t"] = 0.0
                _cena_gato["passo"] = 0
                _caminho.clear()
                return Vector3.ZERO
            _olhar_para(gato.global_position)
            if dist_alvo > 1.45 and not _caminho.is_empty():
                return _andar_caminho()
            var d := alvo - global_position
            d.y = 0.0
            var vel := VELOCIDADE_PASSEIO * clampf(
                (dist_alvo - alvo_dist) / 0.55, 0.35, 1.0)
            return d.normalized() * vel
        "gesto":
            _olhar_para(gato.global_position)
            return _gesto_cena_gato(nome, t, dist)
        "seguindo_gato":  # brincar: acompanha mantendo folga
            if t > 7.0 or _gato_dormindo() or _gato_ocupado() \
                    or not _rota_gato_livre():
                _cena_gato["fase"] = "gesto"
                _cena_gato["t"] = 0.0
                _cena_gato["passo"] = 2
                return Vector3.ZERO
            _olhar_para(gato.global_position)
            if int(_cena_gato["passo"]) == 1 and t > 3.5:
                _cena_gato["passo"] = 2
                if dist < 1.3:
                    _tocar_animacao(&"pular", true)
            if dist <= 0.85:
                return Vector3.ZERO
            var d2 := gato.global_position - global_position
            d2.y = 0.0
            return d2.normalized() * clampf(
                (dist - 0.85) * 0.9, 0.18, VELOCIDADE_SEGUIR_MAX)
        "recuando":  # susto depois do puxao
            if t > 0.7:
                _terminar_cena_gato()
                return Vector3.ZERO
            var longe := global_position - gato.global_position
            longe.y = 0.0
            if longe.length() < 0.05:
                longe = Vector3(0.0, 0.0, 1.0)
            return longe.normalized() * 0.55
    return Vector3.ZERO

## Gestos por cena (passo avanca uma vez por marco de tempo).
func _gesto_cena_gato(nome: String, t: float,
        dist: float) -> Vector3:
    var passo := int(_cena_gato["passo"])
    match nome:
        "carinho":
            if passo == 0:
                _cena_gato["passo"] = 1
                _definir_expressao(&"feliz")
                _tocar_animacao(&"sentar_chao", true)
                # mao estendida pro gato (pose_bracos)
                definir_pose_bracos(&"segurar_uma_mao")
                if gato.has_method("receber_carinho") \
                        and not bool(gato.receber_carinho(
                            4.0, global_position)):
                    _cancelar_cena_gato("gato_recusou")
            elif passo == 1 and t > 3.2:
                _cena_gato["passo"] = 2
                parar_animacao()
                definir_pose_bracos(&"")
                _definir_expressao(&"rindo")
                _tocar_animacao(&"gesto_feliz", true)
            elif passo == 2 and t > 4.4:
                _terminar_cena_gato()
        "brincar":
            if passo == 0:
                _cena_gato["passo"] = 1
                _definir_expressao(&"rindo")
                _tocar_animacao(&"pular", true)  # chama o gato
                definir_pose_bracos(&"pedir_colo")
                if gato.has_method("brincar_com_filho") \
                        and not bool(gato.brincar_com_filho(
                            self, 7.0)):
                    _cancelar_cena_gato("gato_recusou")
            elif passo == 1 and t > 1.0:
                definir_pose_bracos(&"")
                _cena_gato["fase"] = "seguindo_gato"
                _cena_gato["t"] = 0.0
                _cena_gato["passo"] = 1
            elif passo == 2:
                # voltou do seguindo: fecha com gesto feliz
                _cena_gato["passo"] = 3
                _definir_expressao(&"rindo")
                _tocar_animacao(&"gesto_feliz", true)
            elif passo == 3 and t > 1.2:
                _terminar_cena_gato()
        "puxar_rabo":
            if passo == 0:
                _cena_gato["passo"] = 1
                _definir_expressao(&"neutra")
                # mao estendida p/ tras do gato, curto
                definir_pose_bracos(&"segurar_uma_mao")
            elif passo == 1 and t > 0.9:
                _cena_gato["passo"] = 2
                definir_pose_bracos(&"")
                _definir_expressao(&"surpreso")
                if gato.has_method("fugir_de"):
                    gato.fugir_de(global_position)
                # mae intervem: "nao" (K21) pelo canal que ja
                # existe; elogio (K22) depois corrige pelo
                # registrar_incentivo, que ja alimenta a relacao
                baguncou.emit("puxou_rabo_gato")
                _cena_gato["fase"] = "recuando"
                _cena_gato["t"] = 0.0
        "dormir_junto":
            if passo == 0:
                _cena_gato["passo"] = 1
                _definir_expressao(&"sonolento")
                _tocar_animacao(&"sentar_chao", true)
            elif passo == 1:
                if not _gato_dormindo() and t > 2.0:
                    # gato acordou: companhia curta ja valeu
                    if t > 4.0:
                        _terminar_cena_gato()
                    else:
                        _cancelar_cena_gato("gato_acordou")
                elif t > 9.0:
                    _definir_expressao(&"feliz")
                    _terminar_cena_gato()
    # gato fugiu no meio do gesto gentil: encerra suave
    if nome in ["carinho", "dormir_junto"] and dist > 1.8 \
            and not _cena_gato.is_empty():
        _cancelar_cena_gato("gato_fugiu")
    return Vector3.ZERO

# ---------- percepcao da mae ----------
func _mae_visivel() -> bool:
    if mae == null:
        return false
    var dist := global_position.distance_to(mae.global_position)
    if dist > RAIO_PERCEPCAO:
        return false
    var de := global_position + Vector3(0.0, 0.98, 0.0)
    var para := mae.global_position + Vector3(0.0, 1.05, 0.0)
    var consulta := PhysicsRayQueryParameters3D.create(de, para)
    consulta.collision_mask = 5  # mundo + interativo (moveis/paredes)
    consulta.exclude = [get_rid(), mae.get_rid()]
    return get_world_3d().direct_space_state \
        .intersect_ray(consulta).is_empty()

func _olhar_para(alvo: Vector3) -> void:
    var d := alvo - global_position
    d.y = 0.0
    if d.length() > 0.05:
        _yaw_alvo = atan2(-d.x, -d.z)

# ---------- movimento ----------
func _physics_process(delta: float) -> void:
    if mae == null and get_parent():
        mae = get_parent().get_node_or_null("Jogador")
    if gato == null and get_parent():
        gato = get_parent().get_node_or_null("GatoPreto")
    _espera_seguir = maxf(0.0, _espera_seguir - delta)
    if not _animacao_congelada:
        filho_gato.avancar(delta)  # cooldowns/atencao do K20
    if not _cena_gato.is_empty() and (not ativo
            or _esperando_mae or _dormir_fase != ""
            or _soneca_fase != "" or sentado_em != ""):
        # colo/soneca/assento no meio da cena: cancela suave
        # sem mexer na fila (quem interrompeu ja mandou nela)
        _cancelar_cena_gato("interrompido", false)
    if not ativo:
        # Colo/foto/teste/mercado: quem manda na posicao e
        # quem desligou (logica poe ele no peito dela). Sem
        # este retorno a gravidade acumulava sem chao
        # (velocity.y -> -100+), o move_and_slide afundava
        # ele entre um _process e outro ate cruzar y < -2,
        # o _recuperar_para_casa religava a capsula e a
        # logica recolocava ele no colo COM colisao, sobre-
        # posto a capsula dela (0,29 < 0,22+0,17): ela nao
        # conseguia mais andar (relato do Lukas 2026-12-28).
        velocity = Vector3.ZERO
        _vel_atual = 0.0
        _atualizar_animacao(delta, 0.0)
        return
    if _esperando_mae:
        # parado onde a mae soltou: sem gravidade/clamp que
        # teleporte entre comodos
        velocity = Vector3.ZERO
        _vel_atual = 0.0
        _atualizar_animacao(delta, 0.0)
        return
    var desejo := Vector3.ZERO
    var acao_segura := _acao_atual in ACOES_PARADAS
    if ativo and not (acao_segura and not _acao_da_rotina):
        desejo = _decidir(delta)
    if acao_segura:
        desejo = Vector3.ZERO
    if _dormir_fase in ["deitando", "dormindo", "levantando"] \
            or _soneca_fase in ["deitando", "dormindo",
                "levantando"]:
        # na cama: posicao mandada pela animacao de deitar
        velocity = Vector3.ZERO
        _vel_atual = 0.0
        rotation.y = _yaw
        _atualizar_animacao(delta, 0.0)
        return
    if _sentar_fase in ["subindo", "sentado", "descendo"]:
        # no assento: posicao mandada pela acao de sentar,
        # sem gravidade nem move_and_slide expulsando do movel
        velocity = Vector3.ZERO
        _vel_atual = 0.0
        _yaw = _girar_para(_yaw, _yaw_alvo, GIRO_MAX * delta)
        rotation.y = _yaw
        _atualizar_animacao(delta, 0.0)
        return
    # rumo gira com taxa limitada; corpo acelera/freia suave e
    # anda pra onde esta virado (nada de deslizar de lado)
    if desejo.length() > 0.05:
        _olhar_para(global_position + desejo)
    _yaw = _girar_para(_yaw, _yaw_alvo, GIRO_MAX * delta)
    rotation.y = _yaw
    var vel_alvo := desejo.length()
    var taxa := ACELERACAO if vel_alvo > _vel_atual else FREIO
    _vel_atual = move_toward(_vel_atual, vel_alvo, taxa * delta)
    var frente := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
    velocity.x = frente.x * _vel_atual
    velocity.z = frente.z * _vel_atual
    if is_on_floor():
        velocity.y = -0.5
    else:
        velocity.y -= _gravidade * delta
    move_and_slide()
    # K2 (varredura 2026-12-28): o clamp antigo x<=5,25
    # prendia o filho na porta do quarto principal -- os
    # pontos 11/12 da ronda ficam em x 6,15/6,67 e ele
    # travava fisicamente em (5,25, -4,29) com a porta
    # aberta (reproduzido 3x). Com rota p/ o quarto (ou ja
    # dentro dele), o limite vira o do apartamento; sem
    # rota, continua sala/cozinha + corredor.
    if _caminho.has(11) or _caminho.has(12):
        _quarto_liberado = true
    elif global_position.x <= 5.25:
        _quarto_liberado = false
    var rota_quarto := _quarto_liberado
    if ativo and _dormir_fase == "" and _soneca_fase == "" \
            and not rota_quarto:
        global_position.x = clampf(global_position.x, 0.25, 5.25)
        global_position.z = clampf(global_position.z, -5.75, -0.25)
    elif ativo:
        # indo dormir/voltando: pode estar no quarto principal
        global_position.x = clampf(global_position.x, 0.25, 9.75)
        global_position.z = clampf(global_position.z, -5.85, -0.25)
    if global_position.y < -2.0:
        _recuperar_para_casa()
    if ativo:
        _vigiar_sumico(delta, desejo)
    var vel_h := Vector2(velocity.x, velocity.z).length()
    _atualizar_animacao(delta, vel_h)
    if ativo and is_on_floor():
        Audio.passo("filho", vel_h, delta, 0.42, -7.0)
    _detectar_travado(delta, desejo)

func _girar_para(atual: float, alvo: float, max_passo: float) -> float:
    var dif := wrapf(alvo - atual, -PI, PI)
    return atual + clampf(dif, -max_passo, max_passo)

func _decidir(delta: float) -> Vector3:
    if _dormir_fase != "":
        return _decidir_dormir(delta)
    if _soneca_fase != "":
        return _decidir_soneca(delta)
    if _reacao_t > 0.0:
        # reagindo ao nao/incentivo: para e olha pra mae
        if mae:
            _olhar_para(mae.global_position)
        return Vector3.ZERO
    if not _cena_gato.is_empty():
        return _decidir_cena_gato(delta)
    if not _alvo_fila.is_empty():
        # tarefa K4/K25: anda a fila; chegou = para e espera
        # o modulo (pegar/largar/guardar e dele)
        var destino: Vector3 = _alvo_fila[0]
        var d_alvo := destino - global_position
        d_alvo.y = 0.0
        var raio_alvo := 0.16 if _alvo_fila.size() == 1 \
            else 0.26
        if d_alvo.length() < raio_alvo:
            _alvo_fila.pop_front()
            if _alvo_fila.is_empty():
                _alvo_chegou = true
                estado = "tarefa_chegou"
                _timer = 30.0
            return Vector3.ZERO
        var vel_alvo := VELOCIDADE_PASSEIO
        if _alvo_fila.size() == 1:
            vel_alvo *= clampf(d_alvo.length() / 0.55,
                0.35, 1.0)
        return d_alvo.normalized() * vel_alvo
    if _em_ronda:
        _poll_cena_gato(delta)
        if not _cena_gato.is_empty():
            return _decidir_cena_gato(delta)
        return _decidir_ronda(delta)
    # fora da ronda (testes/interrupcao): mae perto e visivel
    # interrompe passeio/espera p/ olhar e seguir, como antes
    if _espera_seguir <= 0.0 and estado in ["parado", "andando",
            "voltando"] and _mae_visivel():
        estado = "olhando_mae"
        _timer = 1.1
        _caminho.clear()
        _definir_expressao(&"manhoso")
    _timer -= delta
    match estado:
        "parado":
            _timer_olhar -= delta
            if _timer_olhar <= 0.0:
                _timer_olhar = randf_range(1.4, 2.6)
                _yaw_alvo = _yaw_base + randf_range(-0.7, 0.7)
            if _timer <= 0.0:
                _iniciar_ronda(1)  # volta pra ronda
            return Vector3.ZERO
        "olhando_mae":
            if mae:
                _olhar_para(mae.global_position)
            if _timer <= 0.0:
                if _mae_visivel() or (mae and global_position
                        .distance_to(mae.global_position) < 3.0):
                    estado = "seguindo"
                    _timer = TEMPO_SEGUINDO
                    _sem_visao = 0.0
                else:
                    _espera_seguir = ESPERA_ENTRE_SEGUIR
                    _voltar_para_casa()
            return Vector3.ZERO
        "seguindo":
            return _seguir_mae(delta, true)
        _:  # andando / voltando: segue o caminho de waypoints
            var desejo := _andar_caminho()
            if _caminho.is_empty():
                _parar(3.0)
                return Vector3.ZERO
            return desejo

## Segue a mae mantendo distancia, com arrive (desacelera
## chegando). encerrar=true: fim do seguimento volta pra casa
## (interrupcao fora da ronda); na ronda quem encerra e a acao.
func _seguir_mae(delta: float, encerrar: bool) -> Vector3:
    if mae == null:
        if encerrar:
            _voltar_para_casa()
        return Vector3.ZERO
    var dist := global_position.distance_to(mae.global_position)
    _sem_visao = 0.0 if _mae_visivel() else _sem_visao + delta
    if encerrar and (_timer <= 0.0 or dist > 3.4 or _sem_visao > 1.5
            or not _mae_disponivel()):
        _espera_seguir = ESPERA_ENTRE_SEGUIR
        _voltar_para_casa()
        return Vector3.ZERO
    _olhar_para(mae.global_position)
    if dist <= DISTANCIA_SEGUIR:
        return Vector3.ZERO
    var dir := mae.global_position - global_position
    dir.y = 0.0
    dir = dir.normalized()
    var vel := clampf((dist - DISTANCIA_SEGUIR) * 0.9,
        0.18, VELOCIDADE_SEGUIR_MAX)
    return dir * vel

## Anda pelo caminho de waypoints; desacelera chegando no
## destino final (arrive), mantem o passo nos intermediarios.
## Devolve desejo zero e esvazia o caminho ao chegar.
func _andar_caminho() -> Vector3:
    if _caminho.is_empty():
        return Vector3.ZERO
    var alvo := _ponto3d(int(_caminho[0]))
    var d := alvo - global_position
    d.y = 0.0
    var raio := 0.14 if _caminho.size() == 1 else 0.24
    if d.length() < raio:
        _caminho.pop_front()
        if _caminho.is_empty():
            return Vector3.ZERO
        alvo = _ponto3d(int(_caminho[0]))
        d = alvo - global_position
        d.y = 0.0
    var vel := VELOCIDADE_PASSEIO * _fator_velocidade
    if _caminho.size() == 1:
        vel *= clampf(d.length() / 0.55, 0.35, 1.0)
    return d.normalized() * vel

## Se quer andar mas nao sai do lugar (movel movido, mae na
## frente), desiste do trecho: na ronda pula pra proxima acao;
## fora dela, para um pouco e replana a volta pra casa.
func _detectar_travado(delta: float, desejo: Vector3) -> void:
    if _dormir_fase != "" or _soneca_fase != "":
        # porta fechada no caminho da cama: espera, nao desiste
        # (na soneca quem desiste e o timeout de 35 s)
        _travado = 0.0
        if desejo.length() > 0.1:
            _definir_expressao(&"manhoso")
        return
    if not ativo or desejo.length() < 0.1:
        _travado = 0.0
        return
    var vel_real := Vector2(velocity.x, velocity.z).length()
    if vel_real < 0.08:
        _travado += delta
        if _travado > 0.9:
            _travado = 0.0
            if not _cena_gato.is_empty():
                _cancelar_cena_gato("travado")
            elif not _alvo_fila.is_empty():
                cancelar_alvo()  # tarefa travou: modulo decide
            elif _em_ronda:
                _avancar_acao()
            else:
                if estado == "seguindo":
                    _espera_seguir = ESPERA_ENTRE_SEGUIR
                _voltar_para_casa()
                _timer = 1.0
                estado = "parado"
    else:
        _travado = 0.0

## Volta pro canto dele na sala (ponto livre e visivel), zerando
## o estado e recomecando a ronda. Usado pelo vigia quando ele
## sai da area, cai, sobe em movel ou trava repetido.
func _recuperar_para_casa() -> void:
    cancelar_alvo()
    _cancelar_soneca()
    _sair_do_dormir()
    _sair_do_assento()
    parar_animacao()
    _definir_modo_andar(&"walk")
    global_position = _ponto3d(CASA)
    velocity = Vector3.ZERO
    _vel_atual = 0.0
    _resetar_vigia()  # inclui _travado, que faltava (P0.2)
    _tempo_fora = 0.0
    _espera_seguir = ESPERA_ENTRE_SEGUIR
    _iniciar_ronda(1)
    estado = "parado"

## Vigia anti-sumico (o "filho sumiu" do Lukas): fora da
## sala/cozinha/corredor ou altura anormal por >1 s teleporta
## pra casa; querendo andar sem sair do lugar por 5 s replana,
## e travando uma segunda vez teleporta. Parado de proposito
## (esperando, olhando o gato ou seguindo de perto a mae
## parada) nao conta como travado.
func _vigiar_sumico(delta: float, desejo: Vector3) -> void:
    if _dormir_fase != "" or _soneca_fase != "":
        # dormindo/indo p/ cama no quarto e legitimo, nao sumico
        _tempo_fora = 0.0
        _ancora_progresso = global_position
        _sem_progresso = 0.0
        return
    var planta := Vector2(global_position.x, -global_position.z)
    # K2: com rota p/ o quarto (pontos 11/12) x>5,35 e legitimo;
    # sem isso o vigia teleportava ele pra casa 1 s depois de
    # cruzar a porta, mesmo com o clamp liberado.
    var limite_x := 9.85 if (_quarto_liberado \
        or _caminho.has(11) or _caminho.has(12)) else 5.35
    var fora := planta.x < 0.12 or planta.x > limite_x \
        or planta.y < 0.12 or planta.y > 5.88 \
        or global_position.y > 1.0 or global_position.y < -0.5
    _tempo_fora = _tempo_fora + delta if fora else 0.0
    if _tempo_fora > 1.0:
        _recuperar_para_casa()
        return
    var quer_andar := desejo.length() > 0.1 and not (
        estado == "seguindo" and mae != null and global_position
            .distance_to(mae.global_position) <= DISTANCIA_SEGUIR + 0.1)
    if global_position.distance_to(_ancora_progresso) > 0.2:
        _ancora_progresso = global_position
        _sem_progresso = 0.0
        return
    if not quer_andar:
        _sem_progresso = 0.0
        _ancora_progresso = global_position
        return
    _sem_progresso += delta
    if _sem_progresso > 5.0:
        _sem_progresso = 0.0
        _ancora_progresso = global_position
        _travamentos += 1
        if _travamentos >= 2:
            _recuperar_para_casa()
        elif not _cena_gato.is_empty():
            _cancelar_cena_gato("sem_progresso")
        elif _em_ronda:
            _avancar_acao()
        else:
            if estado == "seguindo":
                _espera_seguir = ESPERA_ENTRE_SEGUIR
            _voltar_para_casa()
            _timer = 1.0
            estado = "parado"
